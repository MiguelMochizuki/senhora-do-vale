extends SceneTree
## Lookbook: build/look_<name>.png, front, side, back and a portrait.
## Arguments after --: names from scripts/characters/wardrobe.gd ("vestido+penteado").


func _initialize() -> void:
	run.call_deferred()


func lamp(turn: Vector3, energy: float, dye: String) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = turn
	sun.light_energy = energy
	sun.light_color = Color(dye)
	root.add_child(sun)


func run() -> void:
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("b9b3a8")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	root.add_child(air)
	lamp(Vector3(-35, -30, 0), 1.1, "fff1da")
	var looks := OS.get_cmdline_user_args()
	var pace := 0.0
	if "--andando" in looks:
		looks.remove_at(looks.find("--andando"))
		pace = 1.6
	if looks.is_empty():
		looks = PackedStringArray(["atual"])
	var camera := Camera3D.new()
	root.add_child(camera)
	for look in looks:
		var cast := []
		for i in 4:
			var actor: Node3D = load("res://scripts/characters/actor.gd").new("Eleonora")
			if look != "atual":
				actor.wear(look.get_slice("+", 0), look.get_slice("+", 1))
			root.add_child(actor)
			actor.position.x = [0.0, 1.35, 2.7, 20.0][i]
			actor.rotation.y = [0.25, PI / 2, PI - 0.35, 0.0][i]
			cast.append(actor)
		for i in 60:
			await physics_frame
			for actor in cast:
				actor.animate(pace, 1 / 60.0)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.position = Vector3(1.35, 1.05, 4.1)
		camera.rotation = Vector3.ZERO
		camera.fov = 29
		await snap("res://build/look_%s_%s.png" % [look, "passo" if pace else "corpo"])
		if pace:
			for actor in cast:
				actor.free()
			continue
		cast[1].position.x = 20.55
		cast[2].position.x = 21.1
		cast[3].rotation.y = 0.35
		for i in 30:
			await physics_frame
			for actor in cast:
				actor.animate(0, 1 / 60.0)
		camera.position = Vector3(20.55, 1.45, 2.4)
		camera.fov = 23
		await snap("res://build/look_%s_rosto.png" % look)
		for actor in cast:
			actor.free()
	quit()


func snap(path: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
