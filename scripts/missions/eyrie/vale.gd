extends Node3D
## The Eyrie: hall, doors, hearth, sky and the Gates of the Moon.

const IVORY := Color("#b9b6b0")
const WHITE := Color("#d1ccc1")
const BLUE := Color("#234972")
const GOLD := Color("#c69245")
const OAK := Color("#60382c")
const IRON := Color("#293344")

var sun := DirectionalLight3D.new()
var gate_motion: Tween
var sky := ProceduralSkyMaterial.new()
var air := Environment.new()
var materials: Dictionary = {}
var cube := BoxMesh.new()
var cylinder := CylinderMesh.new()
var stone := StaticBody3D.new()
var hinges: Array[Node3D] = []
var flames: Array[MeshInstance3D] = []
var hearth := OmniLight3D.new()
var stars := MultiMeshInstance3D.new()
## Mindinho's table and what happens around it.
var board := preload("res://scripts/missions/eyrie/cyvasse.gd").new()
var elapsed := 0.0
var departed := false


func _ready() -> void:
	add_child(stone)
	_lighting()
	_gallery()
	_starlight()
	_box(Vector3(0, -0.25, 0), Vector3(24, 0.5, 32), IVORY, true)
	for step in 22:
		_box(Vector3(0, -0.23, 16.5 + step), Vector3(4.6, 0.45, 0.985), IVORY)
	for side in [-1, 1]:
		_box(Vector3(side * 2.35, 0.3, 27), Vector3(0.25, 0.9, 22), WHITE)
	for i in range(-5, 6):
		_box(Vector3(i * 2, 0.001, 0), Vector3(0.02, 0.002, 32), Color("#a7a7aa"))
	for i in range(-7, 8):
		_box(Vector3(0, 0.001, i * 2), Vector3(24, 0.002, 0.02), Color("#a7a7aa"))
	_box(Vector3(0, 0.006, 0), Vector3(3.8, 0.01, 31.8), BLUE)
	for s in [-1.0, 1.0]:
		for x in [1.57, 1.74]:
			_box(Vector3(s * x, 0.014, 0), Vector3(0.045, 0.008, 31.8), GOLD)
		_box(Vector3(12 * s, 0.6, 0), Vector3(0.45, 1.2, 32), IVORY, true)
		_box(Vector3(12 * s, 1.24, 0), Vector3(0.62, 0.12, 32), WHITE)
		for z in range(-16, 17, 4):
			_pillar(11.75 * s, z)
		for end in [-1.0, 1.0]:
			_box(Vector3(s * 7.2, 2.4, end * 8), Vector3(9.6, 4.8, 0.44), IVORY, true)
			_box(Vector3(s * 7.2, 0.22, end * 8), Vector3(9.6, 0.44, 0.66), WHITE)
			_pillar(s * 2.4, end * 8)
			_banner(s * 4, end * 7.73)
			_pillar(s * 6, end * 3.7)
			_box(Vector3(s * 8, 0.65, end * 16), Vector3(8, 1.3, 0.45), IVORY, true)
			_pillar(s * 4, end * 16)
		if s < 0:
			_box(Vector3(0, 3.2, -16), Vector3(8, 6.4, 0.35), IVORY, true)
		else:
			_box(Vector3(0, 5.4, 16), Vector3(8, 2, 0.35), IVORY, true)
			_box(Vector3(0, -0.14, 20), Vector3(4.5, 0.27, 8), IVORY)
		_box(Vector3(0, 5.2, s * 8), Vector3(24, 0.8, 0.6), WHITE, true)
		_box(Vector3(0, 5.3, s * 8), Vector3(24, 0.06, 0.62), GOLD)
		_box(Vector3(s * 11.75, 5.2, 0), Vector3(0.7, 0.8, 32), WHITE)
		_banner(s * 2.85, -15.77)
		_gate_leaf(s)
		_pillar(s * 2.45, 15.6)
		_box(Vector3(8 * s, 0.29, 3.0), Vector3(3, 0.58, 0.7), WHITE, true)
		_box(Vector3(8 * s, 0.62, 3.0), Vector3(3, 0.1, 0.72), BLUE)
	_chambers()
	_moon()
	_batch_stone()


## Joins the static boxes into one MultiMesh per material.
func _batch_stone() -> void:
	# Keep collisions, doors and flame transforms independent.
	var groups := {}
	for part in get_children():
		if not part is MeshInstance3D or part.mesh not in [cube, cylinder]:
			continue
		var key := [part.mesh, part.material_override, part.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for key: Array in groups:
		var parts: Array = groups[key]
		if parts.size() < 3:
			continue
		var batch := MultiMeshInstance3D.new()
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = key[0]
		instances.instance_count = parts.size()
		for i in parts.size():
			instances.set_instance_transform(i, parts[i].transform)
			parts[i].free()
		batch.multimesh = instances
		batch.material_override = key[1]
		batch.cast_shadow = key[2]
		add_child(batch)


## One leaf of the Gates of the Moon, on its hinge.
func _gate_leaf(side: float) -> void:
	_box(Vector3(side * 3.1, 2.2, 16), Vector3(1.8, 4.4, 0.35), IVORY, true)
	var pivot := Node3D.new()
	add_child(pivot)
	hinges.append(pivot)
	pivot.position = Vector3(side * 2.2, 0, 15.77)
	# Keep the exit boundary in place during the final cinematic.
	var leaf := _box(Vector3(side * 1.1, 2.2, 15.77), Vector3(2.19, 4.4, 0.18), BLUE, true)
	leaf.reparent(pivot)
	for h in [0.4, 2.0, 3.9]:
		_box(Vector3(side * 1.1, h, 15.64), Vector3(2.14, 0.11, 0.1), GOLD).reparent(pivot)
	for x in [0.1, 2.04]:
		_box(Vector3(side * x, 2.2, 15.64), Vector3(0.07, 4.32, 0.08), GOLD).reparent(pivot)
	for h in [1.2, 2.95]:
		var panel := _box(Vector3(side * 1.1, h, 15.63), Vector3(0.86, 0.86, 0.09), GOLD)
		panel.rotation.z = PI / 4
		panel.reparent(pivot)
		var inset := _box(Vector3(side * 1.1, h, 15.6), Vector3(0.71, 0.71, 0.09), IRON)
		inset.rotation.z = PI / 4
		inset.reparent(pivot)


## Opens the Gates of the Moon, once.
func open_gate() -> void:
	if departed:
		return
	departed = true
	gate_motion = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for pivot in hinges:
		gate_motion.tween_property(pivot, "rotation:y", signf(pivot.position.x) * 1.48, 1.75)


## Shuts the gates and brings the day back.
func dawn() -> void:
	if gate_motion:
		gate_motion.kill()
	departed = false
	for pivot in hinges:
		pivot.rotation.y = 0
	stars.hide()
	_daylight()


func _lighting() -> void:
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	air.background_mode = Environment.BG_SKY
	air.sky = Sky.new()
	air.sky.sky_material = sky
	add_child(sun)
	_daylight()


## The high, cold light of day.
func _daylight() -> void:
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.tonemap_exposure = 0.86
	sky.sky_top_color = Color("#386bad")
	sky.sky_horizon_color = Color("#ffefd7")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("#b6cdf4")
	air.ambient_light_energy = 0.56
	sky.sky_curve = 0.24
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("#91b2cf")
	sky.sun_angle_max = 7
	air.fog_enabled = true
	air.fog_density = 0.004
	air.fog_sky_affect = 1.0
	air.fog_light_color = Color("#d7e5ef")
	sun.rotation_degrees = Vector3(-42, -66, 0)
	sun.light_color = Color("#ffeacd")
	sun.light_energy = 0.58
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55


## The last sun on the mountains, behind the title.
func dusk() -> void:
	sky.sky_top_color = Color("#2b3a6b")
	sky.sky_horizon_color = Color("#f3a87c")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("#6d6f96")
	sky.sky_curve = 0.32
	air.ambient_light_color = Color("#8f9bd0")
	air.ambient_light_energy = 0.62
	air.fog_light_color = Color("#c9a3ae")
	air.fog_density = 0.006
	air.fog_sky_affect = 0.15
	sun.rotation_degrees = Vector3(-17, -52, 0)
	sun.light_color = Color("#ffb27a")
	sun.light_energy = 0.82


## Moonlight and stars, for the escape.
func night() -> void:
	stars.visible = true
	sky.ground_bottom_color = Color("#10152e")
	sun.light_energy = 0.28
	sun.light_color = Color("#7ca3f0")
	air.ambient_light_energy = 0.26
	air.fog_light_color = Color("#202645")
	sky.sky_top_color = Color("#06091e")
	sky.sky_horizon_color = Color("#323c69")
	sky.ground_horizon_color = sky.sky_horizon_color


## The stars, hidden until the escape.
func _starlight() -> void:
	var points := MultiMesh.new()
	points.transform_format = MultiMesh.TRANSFORM_3D
	var speck := QuadMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glow.disable_fog = true
	speck.material = glow
	speck.size = Vector2(0.22, 0.22)
	points.mesh = speck
	points.instance_count = 1300
	var rng := RandomNumberGenerator.new()
	rng.seed = 292
	for i in points.instance_count:
		var a := rng.randf_range(0, TAU)
		var v := Vector3(cos(a), rng.randf_range(0.02, 1.4), sin(a)).normalized()
		points.set_instance_transform(i, Transform3D(Basis.IDENTITY, v * 180))
	stars.multimesh = points
	stars.visible = false
	add_child(stars)


func _gallery() -> void:
	var gallery := (load("res://assets/environments/eyrie.glb") as PackedScene).instantiate()
	add_child(gallery)
	for part in gallery.get_children():
		if part is MeshInstance3D and (part.name.begins_with("Serra") or part.name.begins_with("Passadeira")):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Eleonora's and Mindinho's rooms, with what can be read in them.
func _chambers() -> void:
	_box(Vector3(-6, 0.34, 12), Vector3(3, 0.68, 4), OAK, true)
	_box(Vector3(-6, 0.76, 12), Vector3(3, 0.2, 4), WHITE)
	_box(Vector3(-6, 0.89, 11.5), Vector3(3.07, 0.12, 3), BLUE)
	for x in [-7.45, -4.55]:
		for z in [10.05, 13.95]:
			_box(Vector3(x, 1.6, z), Vector3(0.12, 3.2, 0.12), OAK, true)
	# Solid, so that the camera stays under or outside the canopy.
	_box(Vector3(-6, 3.2, 12), Vector3(3.3, 0.21, 4.3), BLUE, true)
	# Readable things (data/items/eyrie_items.json): the blue notebook on the
	# bed, a shelf of Vale poems, loose pages on the benches.
	_box(Vector3(-4.85, 0.98, 11.0), Vector3(0.2, 0.04, 0.27), Color("#2e4a78"))
	_box(Vector3(-11.53, 1.0, -6.0), Vector3(0.45, 2.0, 1.7), OAK, true)
	for shelf in 4:
		for book in 7:
			_box(Vector3(-11.31, 0.32 + shelf * 0.48, -6.62 + book * 0.2), Vector3(0.05, 0.3, 0.15), [BLUE, GOLD, WHITE, OAK][(book + shelf) % 4])
	for x in [8.9, -8.8]:
		_box(Vector3(x, 0.69, 3.0), Vector3(0.24, 0.01, 0.3), WHITE)
	# Her childhood chest beside the bed (scene 1.9b).
	_box(Vector3(-3.7, 0.27, 12.6), Vector3(0.6, 0.54, 0.95), OAK, true)
	_box(Vector3(-3.7, 0.56, 12.6), Vector3(0.64, 0.05, 0.99), GOLD)
	add_child(board)
	_box(Vector3(0, 1.2, -15.55), Vector3(3, 2.4, 0.65), IRON, true)
	_box(Vector3(0, 2.41, -15.45), Vector3(3.4, 0.22, 1), WHITE, true)
	for side in [-1, 1]:
		_box(Vector3(1.43 * side, 1.15, -15.14), Vector3(0.3, 2.3, 0.43), IVORY, true)
		_box(Vector3(1.43 * side, 1.15, -14.91), Vector3(0.05, 2.25, 0.04), GOLD)
		_box(Vector3(0, 0.22, -14.92 + 0.1 * side), Vector3(2.24, 0.15, 0.15), OAK).rotation.z = side * 0.14
	_box(Vector3(0, 2.21, -15.13), Vector3(3.1, 0.13, 0.39), GOLD)
	var tongue := CylinderMesh.new()
	tongue.top_radius = 0
	tongue.bottom_radius = 0.18
	tongue.height = 1
	tongue.radial_segments = 6
	for i in 16:
		var flame := _part(tongue, Vector3(i * 0.13 - 0.96, 0.4, -15.1 + 0.07 * (i % 2)), Vector3.ONE, Color("#ff8121") if i % 2 else Color("#ffcd53"))
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.append(flame)
		var fire := flame.material_override as StandardMaterial3D
		fire.emission_enabled = true
		fire.emission = fire.albedo_color
	hearth.position = Vector3(0, 1, -14.5)
	hearth.light_color = Color("#ff8b49")
	hearth.omni_range = 6
	add_child(hearth)
	var embers := CPUParticles3D.new()
	embers.position = Vector3(0, 0.42, -15)
	embers.amount = 42
	embers.lifetime = 1.4
	embers.direction = Vector3.UP
	embers.gravity = Vector3(0, 0.3, 0)
	embers.initial_velocity_min = 0.6
	embers.initial_velocity_max = 1.0
	embers.spread = 12
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.87, 0.13, 0.08)
	var coal := BoxMesh.new()
	coal.size = Vector3(0.02, 0.032, 0.02)
	coal.material = flames[0].material_override
	embers.mesh = coal
	add_child(embers)


func _process(delta: float) -> void:
	elapsed += delta
	hearth.light_energy = 2.3 + 0.21 * sin(elapsed * 13) + 0.1 * cos(elapsed * 29)
	for i in flames.size():
		var flame := flames[i]
		var rhythm := elapsed * (6 + i % 5) + i * 3.41
		flame.scale.y = 0.64 + 0.28 * sin(rhythm) + 0.15 * cos(1.74 * rhythm)
		flame.position.y = 0.17 + flame.scale.y * 0.5
		flame.rotation.z = 0.18 * sin(0.7 * rhythm)


func _moon() -> void:
	for r in [2.2, 1.95, 1.83]:
		var disc := _part(cylinder, Vector3(9, 0.023 + (2.2 - r) * 0.04, 0), Vector3(r * 2, 0.005, r * 2), IRON if r < 1.9 else GOLD if r < 2 else WHITE)
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _banner(x: float, z: float) -> void:
	_box(Vector3(x, 3, z), Vector3(1.45, 3.4, 0.06), BLUE)
	_box(Vector3(x, 4.72, z), Vector3(1.7, 0.08, 0.1), GOLD)


func _pillar(x: float, z: float) -> void:
	_box(Vector3(x, 0.33, z), Vector3(1, 0.66, 1), WHITE, true)
	var shaft := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.35
	shape.height = 4.4
	shaft.shape = shape
	shaft.position = Vector3(x, 2.72, z)
	stone.add_child(shaft)
	_part(cylinder, Vector3(x, 2.72, z), Vector3(0.7, 2.2, 0.7), IVORY)
	for y in [0.75, 4.65]:
		_part(cylinder, Vector3(x, y, z), Vector3(0.92, 0.09, 0.92), GOLD)


func _box(pos: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	if solid:
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		collider.position = pos
		stone.add_child(collider)
	return _part(cube, pos, size, color)


## A mesh with a material shared by colour.
func _part(mesh: Mesh, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	if not materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		if color == GOLD:
			material.metallic = 0.45
		materials[color] = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.scale = size
	part.material_override = materials[color]
	add_child(part)
	return part
