extends Node
## The camera in conversations: portraits, who is speaking, and the dream of
## Winterfell's gate that opens the game.

var lens: Camera3D
var performer: Node3D
var move: Tween
var speech := 0.0
var dream := Node3D.new()
## The shot in progress: a point in front of the face, the arm that holds the
## camera away from it, how long it has been running and its sway.
var _face := Vector3.ZERO
var _arm := Vector3.ZERO
var _held := 0.0
var _side := 1.0
var _framed := false
var _up := 1.39
var _cues := preload("res://scripts/dialogue/cues.gd").new()
## Who walks, sits and rises during a scene.
var blocking := preload("res://scripts/dialogue/blocking.gd").new()


## Takes over [param camera].
func setup(camera: Camera3D) -> void:
	lens = camera
	add_child(dream)
	dream.position = Vector3(200, 0, 0)
	dream.hide()


## Lips last as long as the line that [param panel] is writing.
func listen(panel: CanvasLayer) -> void:
	panel.spoken.connect(func(seconds: float) -> void:
		if performer and performer.talking:
			speech = seconds + panel.veil.left())


func _process(delta: float) -> void:
	if _framed and is_instance_valid(performer):
		_held += delta
		_hold()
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
		performer.acting.ask("")
		performer = null
	_framed = false
	lens.fov = 70
	dream.hide()


## Frames [param actor] over the shoulder, with a face for the line. While
## the same person goes on speaking the shot goes on too. [param said] is the
## line of the book, which decides the gesture.
func portrait(actor: Node3D, mood: String, talking: bool = true, said: Dictionary = {}) -> void:
	var side := -1.0 if actor.name == "Eleonora" else 1.0
	var goal: Array = blocking.goal(actor)
	var forward := Vector3.BACK.rotated(Vector3.UP, goal[1])
	var up := 1.37 if actor.name == "Royce" else 1.39
	if actor.name in ["Roose", "Ramsay", "Theon", "Sentinela", "Jon", "Miguel", "Harry", "Sam", "Irmao"]:
		up += 0.14
	elif actor.scale.y < 0.85:
		# A child is framed at his own height.
		up *= actor.scale.y
	var target: Vector3 = goal[0] + Vector3.UP * up
	var arm := forward.rotated(Vector3.UP, side * 0.37) * 1.62 + Vector3.UP * 0.13
	if not (_framed and performer == actor and _face.is_equal_approx(target) and _arm.is_equal_approx(arm)):
		reset()
		_face = target
		_up = up
		_arm = arm
		_side = side
		_held = 0.0
		_framed = true
	performer = actor
	actor.speak(talking)
	speech = 2.2 if talking else 0.0
	var cue := cue_of(said)
	if cue:
		_lead(actor, cue)
	elif said:
		actor.acting.ask(_cues.gesture(said) if talking else "quieta")
	# A feeling written for the line comes first; then the one of the gesture.
	actor.expression(_cues.face(actor.acting.wanted()) if said and mood == "neutral" else mood)
	_hold()


## Who a narrated line describes, and what they do; empty for speech.
func cue_of(said: Dictionary) -> Array:
	return [] if said.get("who", "") else _cues.direction(said.get("id", ""))


## Makes somebody do what the book says: the gesture, a few steps, a turn.
func _lead(actor: Node3D, cue: Array) -> void:
	actor.acting.ask(cue[1])
	if cue.size() < 3 or actor.name == "Eleonora":
		return
	var turn := actor.global_rotation.y + deg_to_rad(cue[3])
	blocking.walk(actor, [actor.global_position + actor.global_basis.z.normalized() * float(cue[2])], turn)


## A shot of the place, with a slow drift; nobody in particular speaks.
func establish(from: Vector3, at: Vector3, fov: float) -> void:
	reset()
	lens.position = from
	lens.look_at(at)
	lens.fov = fov
	move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	move.tween_property(lens, "position", from.lerp(at, 0.09), 7.0)


## One moment of the shot: the camera comes closer, slows down and never
## quite stops, as if somebody held it.
func _hold() -> void:
	_face = performer.global_position + Vector3.UP * _up
	var near := 1.0 - exp(-_held / 4.5)
	var sway := Vector3(sin(_held * 0.47) * 0.010, sin(_held * 0.71) * 0.006, 0)
	lens.position = _face + _arm.rotated(Vector3.UP, -_side * 0.10 * near) * (1.0 - 0.13 * near)
	lens.look_at(_face + Vector3.DOWN * 0.01)
	lens.position += lens.basis * sway
	# The face keeps to its own side, looking into the empty one.
	lens.rotate_y(_side * 0.11)
	lens.fov = 40.0 - 2.0 * near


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
