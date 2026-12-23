extends "res://scripts/missions/wall/wall_land.gd"
## Castle Black. The yard, the tower roof and the top of the Wall are one
## place seen from three heights; the rooms are built apart, at the origin.

const NIGHT := ["0b1122", "2a3550", "8596ae", "4d5768", "1f2940", 0.006, 0.45, -40.0, 0.85]
const ROOM := ["4a4238", "857058", "4a3a2c", "4a4038", "1a1410", 0.004, 0.0, -40.0, 1.2]
const CASTLE := {
	"patio": ["7188a6", "cfd8e2", "b9c4d2", "78828f", "c0ccd9", 0.006, 0.6, -28.0, 0.65],
	"aurora": ["22325c", "c79a8c", "8d99b3", "57607a", "5c5f7d", 0.004, 0.4, -10.0, 0.85],
}
const OUTSIDE := ["patio", "castelo", "fogueira", "torre", "aurora", "alto"]
const TOWER := Vector3(-11, 0, -10)
const ROOF := 13.0
const WALL_Z := -30.0
const WALL_TOP := 60.0
const STEP := Vector3(-6.75, 0.0, -10)
const JON_DOOR := Vector3(5.5, 0, -12)
const BOOKS_DOOR := Vector3(-8.9, 0, 4)
const TOWER_DOOR := Vector3(-5.9, 0, -10)
const CAGE := Vector3(0, 0, -18)
const WELL := Vector3(6.5, 0, -5)
const PERCH := Vector3(5.2, 0, 3)
const DESK := Vector3(0, 0, -2.4)
const HEARTH := Vector3(-4.1, 0, -0.6)
const READING := Vector3(0, 0, -1.5)


func mood_of(id: String) -> Array:
	return CASTLE.get(id, NIGHT if id in OUTSIDE else ROOM)


func reach() -> float:
	return 64.0


func breadth() -> float:
	return {"gabinete": 4.5, "biblioteca": 4.0, "quarto": 3.2, "escada": 3.0}.get(kind, 15.0)


func indoors() -> bool:
	return kind not in OUTSIDE


func moonlit() -> bool:
	return kind in ["castelo", "fogueira", "torre", "alto"]


func flurry() -> float:
	return {"patio": 0.6, "castelo": 0.35, "fogueira": 0.3}.get(kind, 0.0)


func ground(at: Vector3) -> String:
	if indoors():
		return "pedra" if kind == "escada" else "madeira"
	# The tower roof is swept; the yard and the top of the Wall are not.
	return "pedra" if absf(at.y - ROOF) < 3 else "neve"


## Builds one room or the yard.
func place(id: String) -> void:
	match id:
		"gabinete": _office()
		"biblioteca": _library()
		"quarto": _chamber()
		"escada": _stair()
		_:
			_yard()
			if id != "patio":
				_stars()
			batch()


# --- outside --------------------------------------------------------------


## The yard at the foot of the Wall, its towers, stairs and forge.
func _yard() -> void:
	_cliff()
	# The maester's tower: Miguel's steps, and the roof where he counts.
	var stone := ["6f757e", "666c75", "767c85"]
	for k in 6:
		post(TOWER + Vector3(0, k * ROOF / 6, 0), 3.4 - k * 0.04, ROOF / 6, stone[k % 3], k == 0)
	post(TOWER + Vector3(0, ROOF - 0.25, 0), 4.0, 0.25, "59606a")
	_block(TOWER + Vector3(0, ROOF - 0.15, 0), Vector3(8, 0.3, 8))
	for k in 20:
		var a := k * TAU / 20
		var out := Vector3(sin(a), 0, cos(a))
		box(TOWER + Vector3(0, ROOF + 0.35, 0) + out * 3.85, Vector3(1.28, 0.7, 0.34), "6b717a", false, Vector3(0, a, 0))
		if k % 2 == 0:
			box(TOWER + Vector3(0, ROOF + 0.8, 0) + out * 3.85, Vector3(0.66, 0.3, 0.36), "aeb9c8", false, Vector3(0, a, 0))
	for side in [[Vector3(3.5, 0, 0), Vector3(0.4, 3, 8)], [Vector3(-3.5, 0, 0), Vector3(0.4, 3, 8)], [Vector3(0, 0, 3.5), Vector3(8, 3, 0.4)], [Vector3(0, 0, -3.5), Vector3(8, 3, 0.4)]]:
		_block(TOWER + Vector3(0, ROOF + 1.5, 0) + side[0], side[1])
	box(Vector3(-7.62, 1.75, -10), Vector3(0.3, 2.3, 1.3), "3d2e24")
	for k in 3:
		box(Vector3(-7.35 + k * 0.55, 0.3 - k * 0.1, -10), Vector3(0.62 if k else 0.9, 0.6 - k * 0.2, 3.0), stone[k], k == 0)
	for z in [-7.4, -12.6]:
		box(Vector3(-7.95, 5.4, -10 + (z + 10) * 0.4), Vector3(0.2, 1.1, 0.4), "e2b065").material_override = paint("ffbf73", 0.6, 1.4)
	if kind in ["torre", "aurora"]:
		_roof()
	_commander()
	# The common hall, long and low, with light in every window.
	box(Vector3(12, 1.9, 7), Vector3(5.6, 3.8, 11), "5a4a3d", true)
	for s in [-1.0, 1.0]:
		box(Vector3(12 + s * 1.65, 4.5, 7), Vector3(4.1, 0.26, 11.8), "b9c5d6", false, Vector3(0, 0, -s * 0.52))
	box(Vector3(12, 4.4, 12.4), Vector3(2.9, 1.6, 0.2), "4d3f34")
	box(Vector3(12, 4.4, 1.6), Vector3(2.9, 1.6, 0.2), "4d3f34")
	post(Vector3(13.4, 3.6, 3.5), 0.45, 3.0, "5f656e")
	for k in 4:
		box(Vector3(9.16, 2.0, 3.2 + k * 2.5), Vector3(0.1, 0.9, 0.7), "e2b065").material_override = paint("ffb765", 0.6, 1.6)
		for s in [-1.0, 1.0]:
			box(Vector3(9.12, 2.0, 3.2 + k * 2.5 + s * 0.42), Vector3(0.14, 1.1, 0.12), "3a2d24")
	# Down to the books: a stone hood over a stair.
	box(Vector3(-11.6, 1.3, 4), Vector3(4, 2.6, 4.4), "666c75", true)
	box(Vector3(-11.6, 2.75, 4), Vector3(4.5, 0.35, 4.9), "b9c5d6")
	box(Vector3(-9.56, 1.05, 4), Vector3(0.12, 2.1, 1.5), "241c17")
	for s in [-1.0, 1.0]:
		box(Vector3(-9.5, 1.1, 4 + s * 0.85), Vector3(0.24, 2.2, 0.24), "4d3f34")
	box(Vector3(-9.5, 2.25, 4), Vector3(0.24, 0.24, 2.0), "4d3f34")
	# The cage that goes up the ice.
	for x in [-1.3, 1.3]:
		for z in [-19.0, -21.4]:
			post(Vector3(x, 0, z), 0.11, 3.4, "4a3a2e")
			post(Vector3(x * 0.75, 3.4, z), 0.03, WALL_TOP - 3, "2c2723")
	for y in [0.12, 3.3]:
		box(Vector3(0, y, -20.2), Vector3(2.9, 0.18, 2.8), "54443a")
	for x in [-1.3, 1.3]:
		for y in [0.7, 1.2]:
			box(Vector3(x, y, -20.2), Vector3(0.09, 0.12, 2.6), "4a3a2e")
	_block(Vector3(0, 3, -21.6), Vector3(32, 6, 0.6))
	# Well, targets, fire and logs.
	for k in 12:
		var a := k * TAU / 12
		box(WELL + Vector3(sin(a) * 0.85, 0.42, cos(a) * 0.85), Vector3(0.47, 0.84, 0.26), stone[k % 3], false, Vector3(0, a, 0))
	_block(WELL + Vector3(0, 0.5, 0), Vector3(1.8, 1, 1.8))
	for s in [-1.0, 1.0]:
		post(WELL + Vector3(s * 0.95, 0, 0), 0.07, 2.2, "4a3a2e")
	box(WELL + Vector3(0, 2.2, 0), Vector3(2.3, 0.14, 0.14), "4a3a2e")
	for k in 3:
		var at := Vector3(-12.6, 0, 9.5 + k * 2.2)
		for s in [-1.0, 1.0]:
			post(at + Vector3(0, 0, s * 0.4), 0.05, 1.9, "4a3a2e")
		var disc := post(at + Vector3(0.1, 1.05, 0), 0.55, 0.16, "a58f5e")
		disc.rotation.z = PI / 2
		disc.position.y = 1.25
		var eye := post(at + Vector3(0.2, 1.05, 0), 0.18, 0.05, "8d3338")
		eye.rotation.z = PI / 2
		eye.position.y = 1.25
	_fire(FIRE)
	_block(FIRE + Vector3(0, 0.4, 0), Vector3(1.1, 0.8, 1.1))
	for spot in [[Vector3(1.6, 0, 0.2), 1.3], [Vector3(-1.6, 0, 0.2), 1.3]]:
		_seat(FIRE + spot[0], spot[1])
	box(FIRE + Vector3(0, 0.23, -1.9), Vector3(2.6, 0.46, 0.42), "5b4433")
	# A raven's perch.
	post(PERCH, 0.06, 1.5, "4a3a2e")
	box(PERCH + Vector3(0, 1.5, 0), Vector3(0.7, 0.07, 0.07), "4a3a2e")
	_raven(PERCH + Vector3(0, 1.54, 0))
	# Palisade and gate to the south, crates against it.
	for k in 50:
		var x := -15 + k * 0.62
		if absf(x) > 1.7:
			post(Vector3(x, 0, 16.2), 0.29, rng.randf_range(3.6, 4.3), ["4a3b30", "53443a", "443529"][k % 3])
	_block(Vector3(0, 3, 15.6), Vector3(32, 6, 0.6))
	for s in [-1.0, 1.0]:
		post(Vector3(s * 1.75, 0, 16), 0.3, 5.4, "3a2d24")
	box(Vector3(0, 5.2, 16), Vector3(4.6, 0.4, 0.5), "3a2d24")
	for k in 9:
		box(Vector3(-1.5 + k * 0.375, 1.9, 16.1), Vector3(0.34, 3.8, 0.16), "4d3e33")
	for at in [Vector3(4, 0, 14.2), Vector3(5.2, 0, 14.5), Vector3(4.6, 0.9, 14.3), Vector3(-7, 0, 13.9)]:
		box(at + Vector3(0, 0.45, 0), Vector3(0.95, 0.9, 0.9), "5b4838", true, Vector3(0, rng.randf_range(-0.3, 0.3), 0))
	for spot in [Vector3(-7.5, 2.5, -7.9), Vector3(6.2, 2.6, -10.2), Vector3(-9.4, 2.5, 5.6), Vector3(2.0, 3.0, 15.6), Vector3(-2.0, 3.0, 15.6)]:
		flame(spot, 7.5, 1.3)
	soften()
	# North of the ice there is only forest.
	if kind == "alto":
		_wall_top()
		for k in 150:
			pine(Vector3(rng.randf_range(-32, 32), 0, rng.randf_range(-70, -38)), rng.randf_range(7, 13), true)


## The lord commander's tower, seen from the yard.
func _commander() -> void:
	box(Vector3(10, 4.5, -12), Vector3(7, 9, 7), "5f656e", true)
	box(Vector3(10, 6.6, -12), Vector3(7.7, 0.3, 7.7), "4a3a2e")
	box(Vector3(10, 8.0, -12), Vector3(7.5, 2.6, 7.5), "54443a")
	for s in [-1.0, 1.0]:
		box(Vector3(10 + s * 2.1, 10.6, -12), Vector3(5.4, 0.3, 8.6), "b9c5d6", false, Vector3(0, 0, -s * 0.65))
	box(Vector3(10, 10.1, -8.3), Vector3(4.2, 1.9, 0.2), "4d3f34")
	box(Vector3(6.45, 1.15, -12), Vector3(0.14, 2.3, 1.4), "33271f")
	for s in [-1.0, 1.0]:
		box(Vector3(6.4, 1.2, -12 + s * 0.82), Vector3(0.24, 2.4, 0.22), "4a3a2e")
	box(Vector3(6.4, 2.45, -12), Vector3(0.24, 0.24, 2.0), "4a3a2e")
	# The window they are all looking at.
	box(Vector3(6.2, 8.0, -11), Vector3(0.1, 1.0, 0.8), "e2b065").material_override = paint("ffbf73", 0.6, 2.0)
	box(Vector3(6.16, 8.0, -11), Vector3(0.1, 1.1, 0.08), "3a2d24")


## Seven hundred feet of ice: tiers that lean back, seams, a zigzag stair.
func _cliff() -> void:
	var tints := ["7ea3c6", "6f96bb", "8bb0d0", "6388ae"]
	for tier in 6:
		for k in 13:
			var x := (k - 6) * 8.0 + (4.0 if tier % 2 else 0.0)
			box(Vector3(x, 5 + tier * 10.0, WALL_Z - 4 + rng.randf_range(-0.7, 0.7) - tier * 0.1), Vector3(8.05, 10.05, 9), tints[rng.randi() % 4])
	for k in 26:
		var tall := rng.randf_range(8, 34)
		box(Vector3(rng.randf_range(-44, 44), rng.randf_range(tall / 2, WALL_TOP - tall / 2), WALL_Z + 1.0), Vector3(rng.randf_range(0.3, 1.1), tall, 0.8), "a9c6de")
	box(Vector3(0, WALL_TOP + 0.05, WALL_Z - 4.4), Vector3(110, 0.4, 9.6), "d5e2ee")
	for k in 12:
		box(Vector3(10 + (2.5 if k % 2 else -2.5), 2.6 + k * 4.6, WALL_Z + 1.7), Vector3(6.2, 0.16, 0.9), "4a3a2e", false, Vector3(0, 0, (1 if k % 2 else -1) * 0.66))
	for k in 14:
		var x := -40 + k * 6 + rng.randf() * 3
		var wide := rng.randf_range(1.2, 2.4)
		var tall := rng.randf_range(1.2, 2.8)
		# The foot of the stair is kept clear.
		if absf(x - 10) > 5.4 + wide:
			cone(Vector3(x, 0, WALL_Z + 2.4), wide, tall, "b3c8de")


func _roof() -> void:
	var at := TOWER + Vector3(0, ROOF, 0)
	_seat(at + Vector3(0, 0, 0), 2.0)
	# Astrolabe on its stand, a chart, one mug.
	post(at + Vector3(1.6, 0, -1.5), 0.05, 1.0, "4a3a2e")
	_astrolabe(at + Vector3(1.6, 1.3, -1.5), 0.28)
	box(at + Vector3(-1.7, 0.42, -1.4), Vector3(1.0, 0.84, 0.7), "5b4838", true)
	box(at + Vector3(-1.7, 0.86, -1.4), Vector3(0.7, 0.02, 0.5), "d9ccaa", false, Vector3(0, 0.15, 0))
	_candle(at + Vector3(-2.05, 0.85, -1.2), 3.5, 0.9)
	post(at + Vector3(-0.1, 0, 1.25), 0.05, 0.13, "8d8a84")
	box(at + Vector3(0, 0.02, 0), Vector3(2.4, 0.03, 2.8), "46536f")


## The walk on top of the Wall, between two parapets.
func _wall_top() -> void:
	var y := WALL_TOP + 0.25
	_block(Vector3(0, y - 0.25, WALL_Z - 4), Vector3(60, 0.5, 9))
	for z in [WALL_Z - 0.4, WALL_Z - 7.8]:
		_block(Vector3(0, y + 1.5, z), Vector3(60, 3, 0.5))
		for k in 30:
			var tall := 1.0 if k % 2 else 0.55
			box(Vector3(-29 + k * 2.0, y + tall / 2, z), Vector3(1.96, tall, 0.7), "a9c6de" if k % 2 else "9ab9d5")
	for s in [-1.0, 1.0]:
		_block(Vector3(s * 14, y + 1.5, WALL_Z - 4), Vector3(0.5, 3, 9))
	for k in 9:
		box(Vector3(-12 + k * 3 + rng.randf(), y + 0.02, WALL_Z - 4 + rng.randf_range(-0.6, 0.6)), Vector3(2.2, 0.04, 1.3), "8f9bab")
	for s in [-1.0, 1.0]:
		post(Vector3(s * 7, y, WALL_Z - 1.3), 0.16, 0.9, "4a4a50")
		flame(Vector3(s * 7, y + 0.9, WALL_Z - 1.3), 8, 1.6)
	soften()


## The night sky as one mesh of points.
func _stars() -> void:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ink.billboard_keep_scale = true
	ink.vertex_color_use_as_albedo = true
	ink.disable_fog = true
	mesh.material = ink
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.use_colors = true
	field.mesh = mesh
	field.instance_count = 700
	for i in 700:
		var up := rng.randf_range(0.08, 1.0)
		var a := rng.randf() * TAU
		var way := Vector3(sqrt(1 - up * up) * cos(a), up, sqrt(1 - up * up) * sin(a))
		var size := 0.35 + 0.75 * pow(rng.randf(), 5)
		var dye := Color("dfe8ff").darkened(rng.randf() * 0.5)
		if i == 0:
			# The one that wanders.
			way = Vector3(-0.42, 0.36, 0.83).normalized()
			size = 2.2
			dye = Color("ffc48a")
		field.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), way * 240))
		field.set_instance_color(i, dye)
	var sky := MultiMeshInstance3D.new()
	sky.multimesh = field
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)


# --- things ---------------------------------------------------------------


func _raven(at: Vector3) -> void:
	ball(at + Vector3(0, 0.13, 0), Vector3(0.17, 0.2, 0.3), "17171c")
	ball(at + Vector3(0, 0.28, 0.11), Vector3(0.13, 0.13, 0.14), "17171c")
	cone(at + Vector3(0, 0.25, 0.2), 0.025, 0.1, "2c2a2c").rotation.x = PI / 2
	box(at + Vector3(0, 0.08, -0.2), Vector3(0.1, 0.03, 0.2), "17171c")


func _astrolabe(at: Vector3, size: float) -> void:
	for tilt in [Vector3(PI / 2, 0, 0), Vector3(PI / 2, 0, 0.9), Vector3(0.4, 0, 0.3)]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.88
		ring.outer_radius = 1.0
		var hoop := piece(ring, at, Vector3.ONE * size, "b9c3cf", false, tilt)
		hoop.material_override = paint("b9c3cf", 0.3)
	ball(at, Vector3.ONE * size * 0.3, "c69245")


func _candle(at: Vector3, wide: float, energy: float) -> void:
	post(at, 0.035, 0.16, "e8dfc8")
	ball(at + Vector3(0, 0.21, 0), Vector3(0.04, 0.09, 0.04), "ffd08a").material_override = paint("ffcf8a", 0.5, 3.0)
	var lamp := OmniLight3D.new()
	lamp.position = at + Vector3(0, 0.45, 0)
	lamp.omni_range = wide
	lamp.light_energy = energy
	lamp.set_meta("base", energy)
	fires.append(lamp)
	add_child(lamp)


func _shell(w: float, d: float, h: float, wall: String, floor_dye: String, wood: String) -> void:
	box(Vector3(0, -0.03, 0), Vector3(w, 0.06, d), wood)
	var boards := int(w / 0.6)
	for k in boards:
		box(Vector3((k - (boards - 1) / 2.0) * w / boards, 0.01, 0), Vector3(w / boards - 0.03, 0.02, d - 0.1), floor_dye if k % 2 else Color(floor_dye).darkened(0.08).to_html(false))
	for s in [-1.0, 1.0]:
		box(Vector3(s * (w / 2 + 0.15), h / 2, 0), Vector3(0.3, h, d + 0.6), wall, true)
		box(Vector3(0, h / 2, s * (d / 2 + 0.15)), Vector3(w, h, 0.3), wall, true)
	box(Vector3(0, h + 0.1, 0), Vector3(w + 0.6, 0.2, d + 0.6), wood)
	for k in range(int(d / 2.2) + 1):
		box(Vector3(0, h - 0.12, -d / 2 + 0.3 + k * 2.2), Vector3(w, 0.24, 0.24), wood)


## A bookcase filled at random.
func _shelf(at: Vector3, wide: float, tall: float, turn: float) -> void:
	var hold := Basis(Vector3.UP, turn)
	var dyes := ["6b3a34", "3d4a63", "6e5a3a", "45543f", "54404f", "7c6a4c"]
	for s in [-1.0, 1.0]:
		box(at + hold * Vector3(s * wide / 2, tall / 2, 0), Vector3(0.06, tall, 0.36), "4a3627", false, Vector3(0, turn, 0))
	box(at + hold * Vector3(0, tall / 2, -0.16), Vector3(wide, tall, 0.04), "33261c", false, Vector3(0, turn, 0))
	var rows := int(tall / 0.45)
	for row in rows + 1:
		box(at + hold * Vector3(0, 0.05 + row * 0.45, 0), Vector3(wide, 0.04, 0.36), "4a3627", false, Vector3(0, turn, 0))
		if row == rows:
			break
		var x := -wide / 2 + 0.08
		while x < wide / 2 - 0.1:
			var thick := rng.randf_range(0.04, 0.09)
			var up := rng.randf_range(0.24, 0.36)
			if rng.randf() < 0.87:
				box(at + hold * Vector3(x + thick / 2, 0.07 + row * 0.45 + up / 2, 0.02), Vector3(thick, up, 0.24), dyes[rng.randi() % 6], false, Vector3(0, turn, 0))
			x += thick + 0.006


func _window(at: Vector3, wide: float, dye: String) -> void:
	box(at, Vector3(wide, 1.2, 0.05), dye).material_override = paint(dye, 0.5, 0.5)
	for x in [-wide / 2, 0.0, wide / 2]:
		box(at + Vector3(x, 0, 0.03), Vector3(0.08, 1.3, 0.08), "33271f")
	for y in [-0.62, 0.0, 0.62]:
		box(at + Vector3(0, y, 0.03), Vector3(wide + 0.1, 0.07, 0.08), "33271f")


func _table(at: Vector3, size: Vector3) -> void:
	box(at + Vector3(0, size.y - 0.04, 0), Vector3(size.x, 0.08, size.z), "6b4d36", true)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			box(at + Vector3(x * (size.x / 2 - 0.08), (size.y - 0.08) / 2, z * (size.z / 2 - 0.08)), Vector3(0.09, size.y - 0.08, 0.09), "4f3827")


# --- rooms ----------------------------------------------------------------


## The lord commander's room.
func _office() -> void:
	_shell(9, 9, 3.1, "5b5d62", "5a4736", "33271f")
	_table(DESK, Vector3(2.4, 0.86, 1.0))
	box(DESK + Vector3(-0.2, 0.87, 0), Vector3(1.4, 0.015, 0.75), "cdbf9a", false, Vector3(0, 0.06, 0))
	for k in 5:
		box(DESK + Vector3(-0.6 + k * 0.22, 0.885, rng.randf_range(-0.2, 0.2)), Vector3(0.14, 0.006, 0.03), "6d7f8d", false, Vector3(0, rng.randf() * 3, 0))
	_candle(DESK + Vector3(0.9, 0.86, 0.2), 6, 1.5)
	_window(Vector3(1.6, 1.75, -4.47), 1.3, "5d7ba3")
	_shelf(Vector3(4.2, 0, -1.2), 2.6, 2.3, -PI / 2)
	# Hearth, low fire.
	var at := HEARTH
	for s in [-1.0, 1.0]:
		box(at + Vector3(0, 0.75, s * 0.95), Vector3(0.8, 1.5, 0.4), "6a6c70", true)
	box(at + Vector3(0, 1.65, 0), Vector3(0.95, 0.3, 2.5), "75777b")
	box(at + Vector3(-0.1, 2.4, 0), Vector3(0.6, 1.3, 1.7), "62646a")
	box(at + Vector3(-0.3, 0.7, 0), Vector3(0.1, 1.4, 1.6), "241d1a")
	for k in 5:
		box(at + Vector3(-0.05, 0.1, -0.4 + k * 0.2), Vector3(0.5, 0.1, 0.1), "3d2a1f", false, Vector3(0, rng.randf_range(-0.6, 0.6), 0))
		flame(at + Vector3(-0.05, 0.08, -0.4 + k * 0.2), 0.5, 0.0)
	flame(at + Vector3(0.1, 0.1, 0), 8, 1.9)
	for z in [-1.5, 0.4]:
		_seat(HEARTH + Vector3(1.75, 0, z + 0.55), 0.8)
	box(Vector3(0, 1.1, 4.44), Vector3(1.3, 2.2, 0.1), "3d2e24")
	post(Vector3(3.9, 0, 2.9), 0.3, 0.8, "5a4030", true)
	box(Vector3(0, 0.03, 1.4), Vector3(2.6, 0.02, 3.6), "3b3f49")
	soften()


## The vaults under the castle, lined with shelves.
func _library() -> void:
	_shell(8, 13, 2.9, "55575c", "4f4a46", "33271f")
	for k in 4:
		for s in [-1.0, 1.0]:
			_shelf(Vector3(s * 3.72, 0, -4.8 + k * 2.9), 2.6, 2.4, -s * PI / 2)
	for s in [-1.0, 1.0]:
		_shelf(Vector3(s * 1.7, 0, -6.25), 2.4, 2.4, 0)
	_table(READING, Vector3(1.1, 0.82, 1.7))
	for s in [-1.0, 1.0]:
		_seat(READING + Vector3(s * 1.05, 0, 0), 1.2)
	# The box of letters, open, in order.
	box(READING + Vector3(0.05, 0.93, -0.4), Vector3(0.44, 0.22, 0.32), "6e4a2c")
	for k in 9:
		box(READING + Vector3(-0.12 + k * 0.035, 1.0, -0.4), Vector3(0.012, 0.2, 0.26), "e6dcc0" if k % 3 else "cbbd98", false, Vector3(0, 0, rng.randf_range(-0.12, 0.12)))
	for k in 3:
		box(READING + Vector3(-0.1 + k * 0.16, 0.83, 0.1 + k * 0.14), Vector3(0.2, 0.008, 0.28), "e6dcc0", false, Vector3(0, k * 0.5 - 0.4, 0))
	_candle(READING + Vector3(-0.3, 0.82, 0.55), 6.5, 1.6)
	_table(Vector3(2.2, 0, 3.2), Vector3(1.6, 0.82, 0.8))
	for k in 5:
		box(Vector3(1.7 + k * 0.24, 0.9, 3.2), Vector3(0.2, 0.16, 0.28), ["6b3a34", "3d4a63", "6e5a3a"][k % 3], false, Vector3(0, rng.randf() * 0.6, 0))
	_candle(Vector3(2.8, 0.82, 3.3), 6, 1.4)
	box(Vector3(0, 1.1, 6.44), Vector3(1.3, 2.2, 0.1), "3d2e24")
	soften()


func _chamber() -> void:
	_shell(6.4, 6.4, 2.7, "5b5d62", "5a4736", "33271f")
	box(Vector3(-2.2, 0.3, -1.7), Vector3(1.6, 0.34, 2.6), "4f3827", true)
	box(Vector3(-2.2, 0.53, -1.7), Vector3(1.5, 0.18, 2.5), "a59c8c")
	box(Vector3(-2.2, 0.64, -1.2), Vector3(1.54, 0.1, 1.6), "3c4c6b")
	box(Vector3(-2.2, 0.68, -2.6), Vector3(1.0, 0.16, 0.5), "cfc7b5")
	_table(Vector3(0.7, 0, -0.6), Vector3(1.0, 0.8, 1.3))
	_seat(Vector3(1.75, 0, -0.6), 0.9)
	box(Vector3(0.95, 0.81, -0.55), Vector3(0.24, 0.008, 0.32), "e6dcc0", false, Vector3(0, 0.2, 0))
	ball(Vector3(1.0, 0.82, -0.42), Vector3(0.05, 0.02, 0.05), "8a2a30")
	_candle(Vector3(0.45, 0.8, -0.9), 6, 1.7)
	_window(Vector3(1.2, 1.6, -3.17), 1.1, "31456b")
	box(Vector3(0, 1.05, 3.14), Vector3(1.2, 2.1, 0.1), "3d2e24")


## Where step k of the spiral stair is, and which way it climbs.
static func stair(k: float) -> Transform3D:
	var a := k * 0.4
	return Transform3D(Basis(Vector3.UP, a + PI / 2), Vector3(sin(a) * 1.6, k * 0.2, cos(a) * 1.6))


func _stair() -> void:
	for k in 16:
		var a := k * TAU / 16
		for row in 7:
			box(Vector3(sin(a) * 2.75, 0.6 + row * 1.2, cos(a) * 2.75), Vector3(1.12, 1.18, 0.3), ["5f656e", "666c75", "585e67"][(k + row * 2) % 3], false, Vector3(0, a, 0))
	post(Vector3.ZERO, 0.32, 8.6, "6b717a")
	for k in 40:
		var at := stair(k)
		box(at.origin + Vector3(0, -0.1, 0), Vector3(0.74, 0.2, 2.3), "7a808a" if k % 2 else "737983").rotation.y = at.basis.get_euler().y
	for k in [2, 12]:
		var at := stair(k).origin
		flame(Vector3(at.x * 1.45, at.y + 1.7, at.z * 1.45), 6.5, 1.5)
	soften()
