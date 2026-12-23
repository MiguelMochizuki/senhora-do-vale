extends Node3D
## The places of the road, built from primitives and a noise heightfield.
## Every stop shares one layout: she arrives at START, the people of the
## place wait at HOST and the road goes on at EXIT. The pass of the chase
## is a long gorge instead.

const START := Vector3(0, 0, 12)
const HOST := Vector3(0, 0, -10)
const EXIT := Vector3(0, 0, -30)
const GORGE := 170.0
## Sky top, horizon, ground, rock, fog colour, fog density, sun energy, sun pitch, ambient.
const MOODS := {
	"portoes": ["5c7fae", "dfe7ee", "8d9296", "70767e", "c9d5e0", 0.006, 1.0, -38.0, 0.7],
	"montanhas": ["4d5e78", "c3ccd6", "7d7f82", "5d6168", "b8c2cc", 0.012, 0.75, -30.0, 0.5],
	"passagem": ["1b2236", "4d5872", "4c5058", "3d4149", "3f4a5e", 0.02, 0.5, -32.0, 0.8],
	"estalagem": ["5b5468", "d9a27a", "5e5144", "4f4842", "b49a86", 0.014, 0.6, -12.0, 0.55],
	"corvo": ["0b1020", "2a3450", "3b3a35", "34363a", "1f2638", 0.02, 0.4, -35.0, 0.9],
	"gemeas": ["6b5a4c", "b39a80", "3f3a35", "4a4540", "1a1614", 0.01, 0.0, -40.0, 0.75],
	"gargalo": ["5c6a66", "aab5a8", "4d5643", "3f463d", "9aa69a", 0.045, 0.4, -25.0, 0.55],
	"fosso": ["5a6170", "b5bcc4", "5b5d58", "50524f", "a3aab3", 0.03, 0.45, -22.0, 0.5],
	"estrada": ["64799c", "dde4ea", "dfe6ec", "7d8288", "d5dee6", 0.012, 0.7, -28.0, 0.65],
}

var kind := ""
var walls := StaticBody3D.new()
var fires: Array[OmniLight3D] = []
var flames: Array[MeshInstance3D] = []
var materials := {}
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var elapsed := 0.0
var air := Environment.new()


## Raises a stop: ground, sky, light and what belongs to the place.
func build(id: String) -> void:
	kind = id
	rng.seed = id.hash()
	noise.seed = id.hash()
	noise.frequency = 0.045
	add_child(walls)
	var mood := mood_of(id)
	_sky(mood)
	var length := reach()
	var half := breadth()
	if not indoors():
		_terrain(mood, half, length)
	_floor(half, length)
	place(id)
	# Measured: a gain on the long chases, none on the small stops.
	if length > 100:
		batch()
	var snow := flurry()
	if snow > 0:
		_snowfall(snow)


# What each place is like. wall_land.gd answers these for Mission 4.


func mood_of(id: String) -> Array:
	return MOODS[id]


func reach() -> float:
	return GORGE + 20 if kind == "passagem" else 64.0


func breadth() -> float:
	return 4.6 if kind == "passagem" else (7.0 if kind in ["gemeas", "montanhas"] else 11.0)


func indoors() -> bool:
	return kind == "gemeas"


func moonlit() -> bool:
	return kind in ["corvo", "passagem"]


func snowy() -> bool:
	return kind in ["portoes", "montanhas", "passagem", "estrada", "fosso"]


func white_floor() -> bool:
	return kind == "estrada"


func flurry() -> float:
	if kind == "estrada":
		return 0.7
	return 0.45 if kind in ["montanhas", "passagem", "portoes"] else 0.0


## What is under a foot at [param at], for the sound of steps.
func ground(at: Vector3) -> String:
	match kind:
		"estrada": return "neve"
		"gemeas": return "madeira"
		# Logs over black water.
		"gargalo": return "madeira" if absf(at.x) < 1.4 else "agua"
		"estalagem", "corvo", "fosso": return "terra"
	return "pedra"


## The buildings and people's places of a stop.
func place(id: String) -> void:
	match id:
		"portoes": _portoes()
		"montanhas": _montanhas()
		"passagem": _passagem()
		"estalagem": _estalagem()
		"corvo": _corvo()
		"gemeas": _gemeas()
		"gargalo": _gargalo()
		"fosso": _fosso()
		"estrada": _estrada()


## Hundreds of boxes and cones become a few draws: one per shape, colour and
## stretch of road, so what is far behind her is still culled.
func batch() -> void:
	var groups := {}
	for node in get_children():
		var part := node as MeshInstance3D
		if not part or part in flames or not part.material_override in materials.values():
			continue
		var shape := part.mesh.get_class()
		if part.mesh is CylinderMesh:
			shape += "%s %s" % [part.mesh.top_radius, part.mesh.radial_segments]
		var key := "%s %d %d" % [shape, part.material_override.get_instance_id(), floori(part.position.z / 40)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for key: String in groups:
		var parts: Array = groups[key]
		if parts.size() < 2:
			continue
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = parts[0].mesh
		many.instance_count = parts.size()
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = parts[0].material_override
		for i in parts.size():
			many.set_instance_transform(i, parts[i].transform)
			parts[i].free()
		add_child(node)


# --- ground ---------------------------------------------------------------


## Height of the ground: flat within [param half] of the road, then rising.
func height(x: float, z: float, half: float) -> float:
	var side := absf(x) - half
	if side <= 0:
		return 0.035 * noise.get_noise_2d(x * 3, z * 3)
	var steep := 0.55 if kind in ["montanhas", "passagem"] else (0.08 if kind in ["gargalo", "estalagem"] else 0.22)
	var rise := pow(side, 1.25) * steep
	return rise + (3.2 if steep > 0.3 else 1.1) * noise.get_noise_2d(x, z) * clampf(side / 6, 0, 1)


## The ground as one mesh, coloured by height, with its collider.
func _terrain(mood: Array, half: float, length: float) -> void:
	var land := SurfaceTool.new()
	land.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 1.5
	var across := 44
	var along := int((length + 40) / cell)
	var low := Color(mood[2])
	var high := Color(mood[3])
	var white := white_floor()
	var peaks := snowy()
	for j in along:
		for i in across:
			var quad := []
			for corner in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var x: float = (i + corner.x - across / 2.0) * cell
				var z: float = START.z + 20 - (j + corner.y) * cell
				quad.append(Vector3(x, height(x, z, half), z))
			for index in [0, 2, 1, 0, 3, 2]:
				var p: Vector3 = quad[index]
				var t := clampf(p.y / 9.0, 0, 1)
				var tint := low.lerp(high, t)
				if peaks and (p.y > 4.0 + 2 * noise.get_noise_2d(p.z, p.x) or (white and p.y < 0.3)):
					# Drifts of blue shade, so sunlit snow keeps its shape.
					tint = Color("9fb0c8").lerp(Color("c9d4e2"), clampf(0.5 + 0.9 * noise.get_noise_2d(p.x * 2.1, p.z * 4.3), 0, 1))
				tint = tint.darkened(0.08 * noise.get_noise_2d(p.x * 2.3, p.z * 2.3) + 0.04)
				land.set_color(tint)
				land.add_vertex(p)
	land.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = land.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.95
	mesh.material_override = paint
	add_child(mesh)


func _floor(half: float, length: float) -> void:
	_block(Vector3(0, -0.25, START.z + 10 - length / 2), Vector3(half * 2 + 2, 0.5, length + 20))
	for s in [-1.0, 1.0]:
		_block(Vector3(s * (half + 0.6), 3, START.z + 10 - length / 2), Vector3(1, 6, length + 20))
	_block(Vector3(0, 3, START.z + 4), Vector3(half * 2 + 2, 6, 1))
	_block(Vector3(0, 3, START.z + 10 - length - 10.5), Vector3(half * 2 + 2, 6, 1))


func _block(center: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.position = center
	walls.add_child(hit)


## A material of this colour, shared by everything that asks for it.
func paint(color: String, rough: float = 0.85, glow: float = 0.0) -> StandardMaterial3D:
	var key := color + str(rough) + str(glow)
	if key not in materials:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.roughness = rough
		if glow > 0:
			m.emission_enabled = true
			m.emission = Color(color)
			m.emission_energy_multiplier = glow
		materials[key] = m
	return materials[key]


## Any mesh, placed and painted; [param solid] gives it a collider.
func piece(mesh: Mesh, pos: Vector3, size: Vector3, color: String, solid: bool = false, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.scale = size
	part.rotation = turn
	part.material_override = paint(color)
	add_child(part)
	if solid:
		var hit := CollisionShape3D.new()
		hit.position = pos
		hit.rotation = turn
		if mesh is SphereMesh:
			# Boulders are round, so a rider slides past them.
			var round := CylinderShape3D.new()
			round.radius = 0.4 * minf(size.x, size.z)
			round.height = maxf(size.y * 0.8, 1.0)
			hit.shape = round
			hit.position.y = round.height / 2 + 0.02
			hit.rotation = Vector3.ZERO
		else:
			var shape := BoxShape3D.new()
			shape.size = size
			hit.shape = shape
		walls.add_child(hit)
	return part


func box(pos: Vector3, size: Vector3, color: String, solid: bool = false, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return piece(BoxMesh.new(), pos, size, color, solid, turn)


func ball(pos: Vector3, size: Vector3, color: String, solid: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return piece(mesh, pos, size, color, solid)


## A cylinder standing on [param pos].
func post(pos: Vector3, radius: float, tall: float, color: String, solid: bool = false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 10
	return piece(mesh, pos + Vector3.UP * tall / 2, Vector3(radius * 2, tall, radius * 2), color, solid)


## A cone standing on [param pos].
func cone(pos: Vector3, radius: float, tall: float, color: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	return piece(mesh, pos + Vector3.UP * tall / 2, Vector3(radius * 2, tall, radius * 2), color)


func rock(pos: Vector3, size: float, color: String, solid: bool = true) -> void:
	# Stones too low to see from the saddle carry no collision: a horse steps over them.
	var tall := size * rng.randf_range(0.6, 0.9)
	var r := ball(pos + Vector3.UP * size * 0.25, Vector3(size * rng.randf_range(0.9, 1.4), tall, size * rng.randf_range(0.9, 1.3)), color, solid and tall > 0.6)
	r.rotation.y = rng.randf() * TAU


func pine(pos: Vector3, tall: float, snowy: bool = false) -> void:
	post(pos, 0.12 * tall / 6, tall * 0.3, "3b2a22")
	for k in 3:
		cone(pos + Vector3.UP * (tall * (0.18 + 0.22 * k)), tall * (0.24 - 0.06 * k), tall * 0.42, "2c3d33" if not snowy or k < 2 else "dfe6ea")


func dead_tree(pos: Vector3, tall: float) -> void:
	post(pos, 0.13, tall, "3a332d")
	for k in 3:
		var branch := box(pos + Vector3(0, tall * (0.55 + 0.15 * k), 0), Vector3(0.07, tall * 0.35, 0.07), "3a332d")
		branch.rotation = Vector3(0, rng.randf() * TAU, 0.9 * (1 if k % 2 == 0 else -1))


## A fire: light, flickering flame and its reach in metres.
func flame(pos: Vector3, radius: float, energy: float = 2.2) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3.UP * 0.4
	lamp.light_color = Color("ff8a45")
	lamp.omni_range = radius
	lamp.light_energy = energy
	lamp.set_meta("base", energy)
	fires.append(lamp)
	add_child(lamp)
	var glow := cone(pos, 0.16, 0.42, "ffb15a")
	glow.material_override = paint("ff9a40", 0.5, 3.0)
	flames.append(glow)


## A hanging cloth with a crossed mark.
func banner(pos: Vector3, color: String, mark: String, face: float = 0.0) -> void:
	var cloth := box(pos, Vector3(0.9, 1.8, 0.03), color)
	cloth.rotation.y = face
	var emblem := box(pos + Vector3(0, 0.1, 0).rotated(Vector3.UP, face) + Vector3(0, 0, 0.02).rotated(Vector3.UP, face), Vector3(0.3, 0.75, 0.02), mark)
	emblem.rotation.y = face
	for s in [-1.0, 1.0]:
		var arm := box(pos + Vector3(s * 0.17, 0.25, 0.025).rotated(Vector3.UP, face), Vector3(0.28, 0.06, 0.02), mark)
		arm.rotation = Vector3(0, face, s * 0.6)


func _process(delta: float) -> void:
	elapsed += delta
	for i in fires.size():
		fires[i].light_energy = fires[i].get_meta("base") * (1.0 + 0.08 * sin(elapsed * 9.1 + i) + 0.07 * sin(elapsed * 15.3 + i * 3.1))
	for i in flames.size():
		flames[i].scale.y = 0.42 * (1.0 + 0.12 * sin(elapsed * 11.0 + i * 1.7))


# --- light ----------------------------------------------------------------


## Sky, sun, fog and ambient light of the stop's mood.
func _sky(mood: Array) -> void:
	var world := WorldEnvironment.new()
	world.environment = air
	add_child(world)
	air.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(mood[0])
	sky.sky_horizon_color = Color(mood[1])
	sky.ground_horizon_color = Color(mood[1]).darkened(0.25)
	sky.ground_bottom_color = Color(mood[2]).darkened(0.4)
	air.sky.sky_material = sky
	air.background_mode = Environment.BG_SKY if not indoors() else Environment.BG_COLOR
	air.background_color = Color("0c0b0b")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(mood[1]).lerp(Color(mood[0]), 0.4)
	air.ambient_light_energy = mood[8]
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 0.8
	air.fog_enabled = true
	air.fog_light_color = Color(mood[4])
	air.fog_density = mood[5] * 0.55
	air.fog_sky_affect = 0.35
	air.glow_enabled = true
	air.glow_intensity = 0.4
	if mood[6] > 0:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(mood[7], 35, 0)
		sun.light_color = Color("fff1de") if kind != "estalagem" else Color("ffbf8a")
		if moonlit():
			sun.light_color = Color("9fb4e0")
		sun.light_energy = mood[6] * 0.6
		sun.shadow_enabled = true
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = 40
		add_child(sun)


func _snowfall(amount: float) -> void:
	var flakes := MultiMeshInstance3D.new()
	var field := MultiMesh.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.05, 0.05)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
	float phase = float(INSTANCE_ID);
	float t = TIME * (0.9 + fract(phase*0.283));
	vec3 p = MODEL_MATRIX[3].xyz;
	p.y = mod(p.y-t, 12.0);
	p.x += sin(t*0.9+phase)*0.8;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p,1.0) + vec4(VERTEX.xy,0.0,0.0));
}
void fragment(){
	ALBEDO=vec3(0.95,0.98,1.0);
	ALPHA=(1.0-smoothstep(0.14,0.5,length(UV-vec2(0.5))))*0.7;
}
"""
	mesh.material = material
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = mesh
	var span := reach() + 10 if reach() > 100 else 70.0
	field.instance_count = int(2400 * amount * span / 70.0)
	for i in field.instance_count:
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 12), START.z + 12 - rng.randf() * span)))
	flakes.multimesh = field
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)


# --- places ---------------------------------------------------------------


## The Bloody Gate, where the road begins.
func _portoes() -> void:
	# The Bloody Gate behind her: two towers and the arch she rode under.
	for s in [-1.0, 1.0]:
		box(Vector3(s * 5.5, 6, START.z + 6), Vector3(4, 12, 4), "a9a8a4", true)
		box(Vector3(s * 5.5, 12.3, START.z + 6), Vector3(4.5, 0.6, 4.5), "cfcac0")
		for k in 3:
			box(Vector3(s * 5.5 + (k - 1) * 1.4, 12.9, START.z + 7.9), Vector3(0.8, 0.8, 0.6), "cfcac0")
		banner(Vector3(s * 5.5, 8, START.z + 3.95), "234972", "dfe7ee")
	box(Vector3(0, 10, START.z + 6), Vector3(7, 3, 3), "a9a8a4")
	box(Vector3(0, 8.4, START.z + 4.4), Vector3(7, 0.25, 0.2), "c69245")
	for k in 16:
		rock(Vector3(rng.randf_range(3.5, 10.5) * (1 if k % 2 else -1), 0, rng.randf_range(-36, 6)), rng.randf_range(0.5, 1.2), "7d8189")
	for k in 14:
		pine(Vector3((9.5 + rng.randf() * 6) * (1 if k % 2 else -1), 0, rng.randf_range(-40, 4)), rng.randf_range(5, 8), true)
	_road_stones(0.9, "8f8c86")


func _road_stones(width: float, color: String) -> void:
	for k in 60:
		var z := START.z + 2 - k * 0.75
		box(Vector3(rng.randf_range(-width, width), 0.01, z), Vector3(rng.randf_range(0.4, 0.8), 0.04, rng.randf_range(0.3, 0.6)), color).rotation.y = rng.randf() * PI


func _montanhas() -> void:
	for k in 22:
		var side := 1.0 if k % 2 else -1.0
		rock(Vector3(side * rng.randf_range(4.5, 6.5), 0, rng.randf_range(-42, 8)), rng.randf_range(1.2, 2.6), "676b72")
	for k in 6:
		rock(Vector3(rng.randf_range(-3, 3), 0, rng.randf_range(-26, -2)), rng.randf_range(0.4, 0.7), "6d7178", false)
	# High ledges where the clansmen watch, and the goat track to the side.
	for k in 4:
		var side := 1.0 if k % 2 else -1.0
		box(Vector3(side * 9, 5.2 + k, -6 - k * 7), Vector3(3, 0.5, 4), "5d6168")
	_road_stones(0.6, "8a8b8c")


## The gorge of the chase.
func _passagem() -> void:
	# A goat track down a gorge: boulders to swerve around, torches behind.
	# One boulder per row, rows 3.6 m apart, in one of three lanes: there is
	# always at least one open side.
	for k in 44:
		var z := -(10.0 + k * 3.6 + rng.randf_range(-0.6, 0.6))
		var x: float = [-2.6, 0.0, 2.6][rng.randi() % 3] + rng.randf_range(-0.4, 0.4)
		rock(Vector3(x, 0, START.z + z), rng.randf_range(1.0, 1.6), "575c64")
	for k in 40:
		var side := 1.0 if k % 2 else -1.0
		rock(Vector3(side * rng.randf_range(4.8, 7), 0, START.z - rng.randf() * GORGE), rng.randf_range(1.5, 3), "494d55", false)
	for k in 18:
		pine(Vector3((6 + rng.randf() * 5) * (1 if k % 2 else -1), 2.5, START.z - rng.randf() * GORGE), rng.randf_range(5, 8), true)
	var mark := START + Vector3(0, 0, -GORGE)
	post(mark + Vector3(-1.6, 0, 0), 0.12, 2.4, "6b4d36")
	post(mark + Vector3(1.6, 0, 0), 0.12, 2.4, "6b4d36")
	box(mark + Vector3(0, 2.4, 0), Vector3(3.6, 0.18, 0.18), "6b4d36")
	flame(mark + Vector3(-1.6, 2.4, 0), 9, 2.6)
	flame(mark + Vector3(1.6, 2.4, 0), 9, 2.6)


## The inn at the crossroads.
func _estalagem() -> void:
	# The inn, the empty gallows with its new rope, a burnt field.
	var inn := Vector3(6.5, 0, -13)
	box(inn + Vector3(0, 1.8, 0), Vector3(7, 3.6, 9), "6b5644", true)
	for s in [-1.0, 1.0]:
		box(inn + Vector3(s * 1.9, 4.3, 0), Vector3(4.4, 0.25, 9.6), "3d2f27").rotation.z = -s * 0.62
	box(inn + Vector3(-3.52, 1.1, -1.4), Vector3(0.1, 2.2, 1.2), "2e231d")
	for z in [-3.0, 1.0, 3.0]:
		box(inn + Vector3(-3.52, 2.2, z), Vector3(0.08, 0.7, 0.8), "ffb56a").material_override = paint("ffb56a", 0.6, 1.6)
	flame(inn + Vector3(-4.2, 0.9, -2.6), 7, 1.8)
	box(inn + Vector3(-4.4, 2.6, -2.6), Vector3(0.9, 0.6, 0.06), "4a3b2e")
	var gallows := Vector3(-5, 0, 2)
	post(gallows + Vector3(-1, 0, 0), 0.12, 3.4, "3d322a")
	post(gallows + Vector3(1, 0, 0), 0.12, 3.4, "3d322a")
	box(gallows + Vector3(0, 3.3, 0), Vector3(2.4, 0.18, 0.18), "3d322a")
	box(gallows + Vector3(0, 2.75, 0), Vector3(0.03, 1.0, 0.03), "b8a77c")
	for k in 12:
		dead_tree(Vector3((8 + rng.randf() * 7) * (1 if k % 2 else -1), 0, rng.randf_range(-40, 8)), rng.randf_range(3, 6))
	for k in 30:
		box(Vector3(rng.randf_range(-10, 10), 0.02, rng.randf_range(-36, 8)), Vector3(rng.randf_range(0.6, 2), 0.03, rng.randf_range(0.3, 1)), "3c342d")


## A camp at night.
func _corvo() -> void:
	# A night camp. Brune stands apart, at the edge of the light.
	var fire := Vector3(0, 0, 1)
	for k in 8:
		var a := k * TAU / 8
		ball(fire + Vector3(cos(a) * 0.55, 0.05, sin(a) * 0.55), Vector3(0.3, 0.2, 0.3), "55524c")
	for k in 4:
		box(fire + Vector3(0, 0.12, 0), Vector3(0.9, 0.09, 0.09), "4a3121").rotation.y = k * PI / 4
	flame(fire, 12, 3.2)
	for s in [-1.0, 1.0]:
		var tent := Vector3(s * 4.5, 0, 2.5)
		var mesh := PrismMesh.new()
		piece(mesh, tent + Vector3(0, 0.9, 0), Vector3(2.4, 1.8, 3), "3f4d63" if s < 0 else "5a4c3c", true)
	for k in 16:
		pine(Vector3((5 + rng.randf() * 8) * (1 if k % 2 else -1), 0, rng.randf_range(-36, 4)), rng.randf_range(6, 9))
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-50, -130, 0)
	moon.light_color = Color("8ea6d8")
	moon.light_energy = 0.22
	add_child(moon)


## The Freys' hall.
func _gemeas() -> void:
	# The Frey hall: a long table, timid music, the one clean stretch of floor.
	box(Vector3(0, -0.02, -10), Vector3(14, 0.05, 48), "433a32")
	for s in [-1.0, 1.0]:
		box(Vector3(s * 7.3, 3, -10), Vector3(0.6, 6, 48), "4f4842", true)
		for z in range(-30, 10, 6):
			box(Vector3(s * 6.8, 3, z), Vector3(0.7, 6, 0.7), "5a524b")
			flame(Vector3(s * 6.4, 2.1, z + 3), 7, 1.6)
	box(Vector3(0, 6.1, -10), Vector3(15, 0.3, 48), "2a241f")
	for z in range(-30, 10, 4):
		box(Vector3(0, 5.6, z), Vector3(14, 0.4, 0.4), "3a2e25")
	box(Vector3(0, 3, -28), Vector3(14, 6, 0.6), "4f4842", true)
	# The long table across the hall, the high seat, and the empty chair.
	box(Vector3(0, 0.75, -14), Vector3(7, 0.12, 1.4), "5a3b26", true)
	for s in [-1.0, 1.0]:
		box(Vector3(s * 3.2, 0.37, -14), Vector3(0.2, 0.74, 1.2), "4a3020")
	box(Vector3(0, 0.75, -14.1), Vector3(0.6, 0.04, 0.4), "e3d7bf")
	ball(Vector3(-0.35, 0.86, -14), Vector3(0.22, 0.12, 0.18), "c79a5c")
	box(Vector3(0, 1.2, -15.6), Vector3(1.2, 2.4, 0.4), "3a2a20", true)
	box(Vector3(0, 0.5, -15.2), Vector3(1.2, 0.12, 0.8), "3a2a20")
	box(Vector3(1.6, 0.5, -12.8), Vector3(0.6, 0.08, 0.6), "3a2a20")
	box(Vector3(1.6, 0.95, -13.1), Vector3(0.6, 0.9, 0.08), "3a2a20")
	box(Vector3(-2.2, 0.003, -9), Vector3(2.4, 0.004, 1.8), "6a5f53")
	for s in [-1.0, 1.0]:
		banner(Vector3(s * 5, 3.6, -27.6), "8f8a80", "5d6c7f")
		banner(Vector3(s * 6.9, 3.6, -18), "8f8a80", "5d6c7f", -s * PI / 2)


## The causeway through the swamps of the Neck.
func _gargalo() -> void:
	# Knee-deep mist over black water, a causeway of logs, reeds that are men.
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 90)
	water.mesh = plane
	water.position = Vector3(0, 0.05, -15)
	var still := StandardMaterial3D.new()
	still.albedo_color = Color("27302c")
	still.roughness = 0.08
	still.metallic = 0.35
	water.material_override = still
	add_child(water)
	for k in 70:
		box(Vector3(rng.randf_range(-1.1, 1.1) * 0.2, 0.1, START.z + 2 - k * 0.7), Vector3(2.4, 0.14, 0.32), "4b3d2f").rotation.y = rng.randf_range(-0.06, 0.06)
	for k in 260:
		var x := rng.randf_range(-14, 14)
		if absf(x) < 1.6:
			x += 3.2 * signf(x + 0.01)
		box(Vector3(x, 0.6, rng.randf_range(-42, 10)), Vector3(0.04, rng.randf_range(0.8, 1.8), 0.04), "6f7353").rotation.z = rng.randf_range(-0.2, 0.2)
	for k in 10:
		dead_tree(Vector3((5 + rng.randf() * 8) * (1 if k % 2 else -1), 0, rng.randf_range(-40, 6)), rng.randf_range(4, 7))
	# Low sheets of mist. The Compatibility renderer has no volumetric fog.
	for k in 4:
		var sheet := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(80, 90)
		sheet.mesh = mesh
		sheet.position = Vector3(0, 0.2 + 0.16 * k, -15)
		var haze := StandardMaterial3D.new()
		haze.albedo_color = Color(0.73, 0.78, 0.72, 0.13)
		haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		haze.cull_mode = BaseMaterial3D.CULL_DISABLED
		sheet.material_override = haze
		add_child(sheet)


## Moat Cailin in ruins.
func _fosso() -> void:
	# Leaning towers in the bog. Flayed-man banners, and nothing else.
	for spot in [Vector3(-7, 0, -14), Vector3(7.5, 0, -6), Vector3(-6, 0, -26), Vector3(6, 0, -24)]:
		var tilt := rng.randf_range(-0.12, 0.12)
		box(spot + Vector3(0, 4, 0), Vector3(4.2, 8, 4.2), "5f625f", true, Vector3(tilt, 0, tilt * 0.6))
		box(spot + Vector3(0, 8.3, 0), Vector3(4.6, 0.5, 4.6), "6b6e6a", false, Vector3(tilt, 0, tilt * 0.6))
		banner(spot + Vector3(-signf(spot.x) * 2.15, 5.4, 0), "d8a9a6", "8c2f2c", -signf(spot.x) * PI / 2)
	box(Vector3(0, 1.6, -18), Vector3(8, 3.2, 0.8), "5f625f")
	box(Vector3(0, 0.9, -18), Vector3(3, 1.8, 0.9), "2a2826")
	box(Vector3(-2.6, 0.45, -15.5), Vector3(1.2, 0.9, 0.7), "4a3a2c", true)
	box(Vector3(-2.6, 0.91, -15.5), Vector3(0.5, 0.02, 0.35), "e3d7bf")
	flame(Vector3(-4, 0, -15), 8, 1.8)
	for k in 10:
		dead_tree(Vector3((9 + rng.randf() * 6) * (1 if k % 2 else -1), 0, rng.randf_range(-40, 6)), rng.randf_range(3, 5))


## The King's Road under snow, Winterfell far ahead.
func _estrada() -> void:
	# The King's Road in snow, and Winterfell's grey towers far ahead.
	for k in 22:
		pine(Vector3((6 + rng.randf() * 10) * (1 if k % 2 else -1), 0, rng.randf_range(-42, 8)), rng.randf_range(6, 10), true)
	var castle := Vector3(0, 0, -95)
	box(castle + Vector3(0, 6, 0), Vector3(60, 12, 4), "7f858c")
	for x in [-30, -15, 0, 15, 30]:
		box(castle + Vector3(x, 9, 0), Vector3(6, 18, 6), "767c83")
		cone(castle + Vector3(x, 18, 0), 4, 5, "5d636b")
	box(castle + Vector3(10, 15, -12), Vector3(8, 30, 8), "6f757c")
	for x in [-20, -5, 25]:
		var smoke := ball(castle + Vector3(x, 22, -6), Vector3(3, 6, 3), "c3c8cd")
		smoke.material_override = paint("c3c8cd", 1.0)
	_road_stones(1.2, "b7bcc2")
