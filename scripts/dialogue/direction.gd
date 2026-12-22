extends Node
## The camera in conversations: portraits, who is speaking, and the dream of
## Winterfell's gate that opens the game.

var lens: Camera3D
var performer: Node3D
var move: Tween
var speech := 0.0
var dream := Node3D.new()


## Takes over [param camera].
func setup(camera: Camera3D) -> void:
	lens = camera
	add_child(dream)
	dream.position = Vector3(200, 0, 0)
	dream.hide()


func _process(delta: float) -> void:
	if speech > 0:
		speech -= delta
		if speech <= 0 and performer:
			performer.speak(false)


## Back to the player's camera; whoever was speaking falls silent.
func reset() -> void:
	if move:
		move.kill()
	if performer:
		performer.speak(false)
		performer.expression("neutral")
		performer = null
	lens.fov = 70
	dream.hide()


## Frames [param actor] over the shoulder, with a face for the line.
func portrait(actor: Node3D, mood: String, talking: bool = true) -> void:
	reset()
	performer = actor
	actor.expression(mood)
	actor.speak(talking)
	speech = 2.2 if talking else 0.0
	var side := -1.0 if actor.name == "Eleonora" else 1.0
	var forward := actor.global_basis.z.normalized()
	var target := actor.global_position + Vector3.UP * (1.37 if actor.name == "Royce" else 1.39)
	if actor.name in ["Roose", "Ramsay", "Theon", "Sentinela", "Jon", "Miguel", "Harry", "Sam", "Irmao"]:
		target.y += 0.14
	var boom := forward.rotated(Vector3.UP, side * 0.37) * 1.52 + Vector3.UP * 0.13
	lens.position = target + boom
	lens.fov = 40
	lens.look_at(target)
	lens.rotate_y(0.29)
	move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_property(lens, "fov", 36.0, 3.5)


## The slow approach to the gate in the opening dream.
func winter() -> void:
	reset()
	dream.show()
	if dream.get_child_count() == 0:
		build_gate()
	lens.position = dream.position + Vector3(-1.2, 1.45, 7)
	lens.look_at(dream.position + Vector3(-1.3, 1.8, 0))
	lens.fov = 48
	move = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	move.tween_property(lens, "position", dream.position + Vector3(-0.75, 1.55, 4.3), 5.0)
	move.tween_property(dream.get_node("Hinge"), "rotation:y", -1.28, 3.4).from(0.0)


func block(parent: Node3D, pos: Vector3, size: Vector3, color: String) -> void:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.scale = size
	part.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	part.material_override = mat
	parent.add_child(part)


## The gate of the opening dream, in its own hidden corner of the world.
func build_gate() -> void:
	block(dream, Vector3(0, -0.2, 0), Vector3(55, 0.4, 50), "b7d2ee")
	for side in [-1, 1]:
		for row in 12:
			for i in 5:
				block(dream, Vector3(side * (2.6 + i * 2), row * 0.62 + 0.31, 0), Vector3(1.99, 0.61, 1), "34445b" if (i + row) % 2 else "29374f")
	block(dream, Vector3(0, 5, 0), Vector3(3.2, 2, 1), "233046")
	var hinge := Node3D.new()
	hinge.name = "Hinge"
	hinge.position.x = -1.6
	dream.add_child(hinge)
	for i in 12:
		block(hinge, Vector3(0.135 + i * 0.265, 2, 0), Vector3(0.26, 4, 0.15), "482f32")
	for y in [0.35, 1.7, 3.6]:
		block(hinge, Vector3(1.6, y, 0.12), Vector3(3.2, 0.15, 0.08), "152036")
	var glow := OmniLight3D.new()
	glow.position = Vector3(2, 2, 2)
	glow.light_color = Color("ff9a45")
	glow.light_energy = 5
	glow.omni_range = 5
	dream.add_child(glow)
	var snow := CPUParticles3D.new()
	snow.amount = 750
	snow.lifetime = 4
	snow.preprocess = 4
	snow.position.y = 5
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(6, 1, 6)
	snow.gravity = Vector3(0.36, -1, 0)
	var flake := BoxMesh.new()
	flake.size = Vector3.ONE * 0.023
	snow.mesh = flake
	dream.add_child(snow)
