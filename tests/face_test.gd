extends SceneTree
## Eleonora's expressions: every feeling in feicoes.json belongs to one of her
## lines and to a pose of face.gd, and every pose moves the paint.

const Face = preload("res://scripts/characters/face.gd")

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHOU: ", what)


func run() -> void:
	var duel = load("res://scripts/dialogue/duel.gd").new()
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues/feicoes.json"))
	var seen := {}
	for mood: String in table:
		if not table[mood] is Array:
			continue
		check(Face.POSES.has(mood), "pose " + mood)
		for id: String in table[mood]:
			check(not seen.has(id), "fala repetida " + id)
			seen[id] = true
			check(duel.book.lines.has(id) and duel.line(id).who.begins_with("ELEONORA"), "fala dela " + id)
			check(duel.feeling(duel.line(id)) == mood, "sentimento de " + id)
	check(duel.feeling({"id": "1.2-014"}) == "neutral", "fala sem sentimento")
	check(duel.feeling({}, "raiva") == "raiva", "fala de outra pessoa")
	var painted := []
	for uniform in Face.PAINT.get_shader_uniform_list():
		painted.append(uniform.name)
	var actor: Node3D = load("res://scripts/characters/actor.gd").new("Eleonora")
	root.add_child(actor)
	check(actor.visage != null, "rosto pintado")
	var poses := {}
	for mood: String in Face.POSES:
		for key: String in Face.POSES[mood]:
			check(Face.NEUTRAL.has(key), "medida %s em %s" % [key, mood])
		actor.expression(mood)
		for i in 240:
			actor.animate(0, 1 / 60.0)
		var paint: ShaderMaterial = actor.visage._paint
		var pose := ""
		for key in ["squint", "droop", "frown_lid", "squeeze", "smile", "corner", "wet"]:
			check(key in painted, "uniforme " + key)
			pose += "%.2f " % paint.get_shader_parameter(key)
		check(not poses.values().has(pose), "expressão igual a outra: " + mood)
		poses[mood] = pose
	# In ten seconds she blinks, and the eyes are open most of the time.
	var shut := 0
	for i in 600:
		actor.animate(0, 1 / 60.0)
		if actor.visage._paint.get_shader_parameter("lids").x < 0.3:
			shut += 1
	check(shut > 3 and shut < 90, "piscadas: %d quadros" % shut)
	for style: String in load("res://scripts/characters/wardrobe.gd").HAIRS:
		actor.wear("costume", style)
		var found := false
		for mesh: MeshInstance3D in actor.head.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				found = found or mesh.get_surface_override_material(i) == actor.visage._paint
		check(found, "rosto no penteado " + style)
	print("Rosto | %d falas com sentimento, %d expressões, %d falhas" % [seen.size(), poses.size(), failures])
	actor.free()
	quit(1 if failures else 0)
