extends "res://scripts/missions/road/road_land.gd"
## The snow between Winterfell and the Wall, on the same layout as the road.

const RUN := 150.0
const FIRE := Vector3(0, 0, -4)
const CROSS := Vector3(0, 0, -8)
const TABLE := Vector3(0, 0, 1)
const NORTH := {
	"latidos": ["0d1526", "34435f", "93a5bd", "566072", "2b3750", 0.018, 0.55, -34.0, 0.9],
	"fogueira": ["0b1122", "2a3550", "8596ae", "4d5768", "1f2940", 0.016, 0.45, -40.0, 0.8],
	"segredo": ["10182c", "36435f", "8b9cb4", "4d5768", "2b3650", 0.02, 0.45, -46.0, 0.8],
	"trilha": ["7188a6", "d3dbe4", "b9c4d2", "78828f", "c4ced9", 0.014, 0.6, -26.0, 0.6],
	"sal": ["574f69", "c9a292", "a9aebf", "6d7180", "ab9aa3", 0.014, 0.55, -14.0, 0.6],
	"norte": ["6b86a8", "dbe4ec", "b9c4d2", "78828f", "cbd6e1", 0.003, 0.65, -24.0, 0.6],
	"toupeira": ["4a3c30", "8f7154", "4a3a2c", "4a4038", "1a1410", 0.006, 0.0, -40.0, 1.25],
}


func mood_of(id: String) -> Array:
	return NORTH[id]


func reach() -> float:
	return RUN + 40 if kind == "latidos" else 64.0


func breadth() -> float:
	return {"latidos": 7.5, "toupeira": 5.0}.get(kind, 11.0)


func indoors() -> bool:
	return kind == "toupeira"


func moonlit() -> bool:
	return kind in ["latidos", "fogueira", "segredo"]


func snowy() -> bool:
	return true


func white_floor() -> bool:
	return true


func flurry() -> float:
	return {"latidos": 0.5, "fogueira": 0.3, "segredo": 1.0, "trilha": 0.5, "sal": 0.3, "norte": 0.4}.get(kind, 0.0)


func ground(at: Vector3) -> String:
	if kind == "toupeira":
		return "madeira"
	return "agua" if kind == "latidos" and absf(at.x - creek(at.z)) < 1.1 else "neve"


## The woods, barn, camp, track or tavern of a stop.
func place(id: String) -> void:
	match id:
		"latidos": _woods()
		"fogueira": _barn()
		"segredo": _camp()
		"trilha": _track(false)
		"norte": _track(true)
		"sal": _crossroads()
		"toupeira": _tavern()


## Where the creek runs, across the whole chase.
static func creek(z: float) -> float:
	return 3.4 * sin(z * 0.045 + 0.6)


## The wood of the flight, with the creek that hides a trail.
func _woods() -> void:
	var z := START.z + 4
	while z > START.z - RUN - 12:
		var bend := atan2(creek(z - 1.5) - creek(z + 1.5), 3.0)
		var water := box(Vector3(creek(z), 0.05, z), Vector3(2.1, 0.05, 3.3), "35506e", false, Vector3(0, -bend, 0))
		water.material_override = paint("48678a", 0.6)
		for s in [-1.0, 1.0]:
			box(Vector3(creek(z) + s * 1.25, 0.05, z), Vector3(0.4, 0.12, 3.3), "8c9db4", false, Vector3(0, -bend, 0))
		z -= 3.0
	# Trees and stones to steer around. The first stretch stays open.
	var row := START.z - 24
	while row > START.z - RUN:
		var x := rng.randf_range(-6.5, 6.5)
		if absf(x - creek(row)) > 2.0:
			if rng.randf() < 0.6:
				pine(Vector3(x, 0, row), rng.randf_range(6, 9), true)
				_block(Vector3(x, 1, row), Vector3(0.4, 2, 0.4))
			else:
				rock(Vector3(x, 0, row), rng.randf_range(1.0, 1.5), "6b7686")
		row -= 3.4
	for k in 90:
		pine(Vector3((8.5 + rng.randf() * 9) * (1 if k % 2 else -1), 0.4, START.z + 12 - rng.randf() * (RUN + 30)), rng.randf_range(6, 11), true)


func _fire(at: Vector3) -> void:
	for k in 9:
		var a := k * TAU / 9
		ball(at + Vector3(cos(a) * 0.55, 0.06, sin(a) * 0.55), Vector3(0.28, 0.2, 0.28), "55524c")
	for k in 4:
		box(at + Vector3(0, 0.12, 0), Vector3(0.9, 0.09, 0.09), "4a3121").rotation.y = k * PI / 4
	flame(at + Vector3(0, 0.1, 0), 11, 1.5)
	soften()
	for k in 5:
		flame(at + Vector3(cos(k * 1.26) * 0.2, 0, sin(k * 1.26) * 0.2), 0.5, 0.0)


## Firelight that leaves faces their own colour.
func soften() -> void:
	for light in fires:
		light.light_color = Color("ffbf8c")


func _seat(at: Vector3, wide: float = 1.0) -> void:
	box(at + Vector3(0, 0.23, 0), Vector3(0.42, 0.46, wide), "5b4433")


## The ruined barn of the first fire.
func _barn() -> void:
	# Roofless: three walls of old boards, and beams against the sky.
	for i in 23:
		var x := i * 0.46 - 5.06
		var tall := rng.randf_range(2.0, 3.4)
		box(Vector3(x, tall / 2, -9.5), Vector3(0.42, tall, 0.12), "54453a" if i % 3 else "4a3c32", false, Vector3(0, 0, rng.randf_range(-0.03, 0.03)))
	for s in [-1.0, 1.0]:
		for i in 22:
			if s > 0 and i in [7, 8, 9]:
				continue
			var tall := rng.randf_range(1.6, 3.3)
			box(Vector3(s * 5.2, tall / 2, -9.3 + i * 0.46), Vector3(0.12, tall, 0.42), "54453a" if i % 3 else "4a3c32")
		_block(Vector3(s * 5.2, 1.5, -4.3), Vector3(0.3, 3, 10.5))
		for z in [-9.4, -4.4, 0.6]:
			post(Vector3(s * 5.1, 0, z), 0.13, 4.2, "3f3229")
	_block(Vector3(0, 1.5, -9.5), Vector3(10.5, 3, 0.3))
	for z in [-9.4, -4.4, 0.6]:
		box(Vector3(0, 4.2, z), Vector3(10.6, 0.2, 0.2), "3f3229")
	box(Vector3(-3.2, 2.1, -7.4), Vector3(0.2, 4.6, 0.2), "3f3229", false, Vector3(0.5, 0, 0.4))
	_fire(FIRE)
	_seat(FIRE + Vector3(1.6, 0, 0.2))
	_seat(FIRE + Vector3(-2.5, 0, -2.6))
	for k in 14:
		box(Vector3(rng.randf_range(-4.6, -2), 0.1, rng.randf_range(-9, -6)), Vector3(0.7, 0.18, 0.5), "8a7a4e").rotation.y = rng.randf() * PI
	_pines(16)


func _pines(count: int) -> void:
	for k in count:
		pine(Vector3((8 + rng.randf() * 9) * (1 if k % 2 else -1), 0, rng.randf_range(-42, 10)), rng.randf_range(6, 10), true)


func _camp() -> void:
	_fire(FIRE)
	_seat(FIRE + Vector3(1.6, 0, 0.2))
	_seat(FIRE + Vector3(-1.6, 0, 0.2))
	post(FIRE + Vector3(-4.6, 0.35, -3.2), 0.0, 0.01, "3f3229")
	var trunk := box(FIRE + Vector3(-0.5, 0.4, -3.4), Vector3(6.5, 0.7, 0.7), "3d3129", true)
	trunk.rotation.y = 0.12
	box(FIRE + Vector3(-0.5, 0.8, -3.4), Vector3(6.3, 0.14, 0.62), "b3c0d2").rotation.y = 0.12
	_pines(34)
	for k in 6:
		pine(Vector3(rng.randf_range(-6, 6), 0, rng.randf_range(-30, -14)), rng.randf_range(7, 10), true)


func _track(wall_near: bool) -> void:
	_pines(20 if wall_near else 34)
	_road_stones(1.3, "8e9bad")
	for k in 12:
		var side := 1.0 if k % 2 else -1.0
		post(Vector3(side * 4.2, 0, 8 - k * 3.6), 0.07, 1.1, "4a3d33")
	if wall_near:
		_ice(-210)


## Seven hundred feet of ice, from one side of the sky to the other.
func _ice(z: float) -> void:
	for i in 17:
		var x := (i - 8) * 32.0
		var tint: String = ["6a92bb", "769dc4", "5f87b1"][i % 3]
		box(Vector3(x, 28, z + rng.randf_range(-1.5, 1.5)), Vector3(32.4, 56, 8), tint)
		box(Vector3(x, 56.5, z), Vector3(32.4, 1.4, 9), "d5e2ee")


## The parting of the roads, with its signpost.
func _crossroads() -> void:
	_road_stones(1.3, "8e93a6")
	for k in 40:
		box(Vector3(-2 - k * 0.7, 0.01, CROSS.z + rng.randf_range(-1, 1)), Vector3(rng.randf_range(0.3, 0.6), 0.04, rng.randf_range(0.4, 0.8)), "8e93a6").rotation.y = rng.randf() * PI
	post(CROSS + Vector3(1.9, 0, -1.2), 0.09, 2.9, "4a3a2e")
	for pair in [[Vector3(0, 2.5, 0), "A Muralha", 1.0, "d8cdb6"], [Vector3(-0.35, 1.95, 0), "Costa Oeste", 0.75, "8a7f70"]]:
		var at: Vector3 = CROSS + Vector3(1.9, 0, -1.1) + pair[0]
		box(at, Vector3(1.6, 0.38, 0.07), "5f4a38")
		var text := Label3D.new()
		text.text = pair[1]
		text.font_size = 56
		text.pixel_size = 0.0042
		text.modulate = Color(pair[3])
		text.outline_size = 0
		text.position = at + Vector3(0, 0, 0.045)
		add_child(text)
	for k in 12:
		pine(Vector3(8 + rng.randf() * 9, 0, rng.randf_range(-42, 8)), rng.randf_range(6, 10), true)
	for k in 8:
		dead_tree(Vector3(-8 - rng.randf() * 8, 0, rng.randf_range(-40, -14) if k % 2 else rng.randf_range(-3, 8)), rng.randf_range(3, 5))


## Mole's Town: a room half underground.
func _tavern() -> void:
	# Half underground: low beams, one fire, a bed, and two mugs' worth of table.
	box(Vector3(0, -0.02, 3), Vector3(11, 0.05, 22), "4a3a2c")
	for k in 11:
		box(Vector3(k - 5.0, 0.01, 3), Vector3(0.94, 0.02, 21.6), "5a4736" if k % 2 else "534131")
	for s in [-1.0, 1.0]:
		box(Vector3(s * 5.2, 1.6, 3), Vector3(0.4, 3.2, 22), "4a4038", true)
		for z in range(-6, 14, 4):
			post(Vector3(s * 4.8, 0, z), 0.14, 3.2, "3a2b20")
	box(Vector3(0, 1.6, -7.2), Vector3(11, 3.2, 0.4), "4a4038", true)
	box(Vector3(0, 1.6, 13.4), Vector3(11, 3.2, 0.4), "4a4038", true)
	box(Vector3(0, 3.25, 3), Vector3(11, 0.2, 22), "2c221a")
	for z in range(-6, 14, 4):
		box(Vector3(0, 3.0, z), Vector3(10.4, 0.28, 0.28), "3a2b20")
	# Hearth on the north wall.
	for s in [-1.0, 1.0]:
		box(Vector3(s * 1.0, 0.8, -6.5), Vector3(0.4, 1.6, 0.9), "5d564e", true)
	box(Vector3(0, 1.75, -6.5), Vector3(2.6, 0.35, 1.0), "6b635a")
	flame(Vector3(0, 0.1, -6.4), 12, 2.6)
	for k in 6:
		flame(Vector3((k - 2.5) * 0.2, 0.05, -6.45), 0.5, 0.0)
	# Their table, with two mugs.
	box(TABLE + Vector3(0, 0.78, 0), Vector3(1.0, 0.08, 1.7), "6b4d36", true)
	for s in [-1.0, 1.0]:
		box(TABLE + Vector3(0, 0.38, s * 0.7), Vector3(0.7, 0.76, 0.1), "4f3827")
		_seat(TABLE + Vector3(s * 1.0, 0, 0), 1.5)
		post(TABLE + Vector3(s * 0.25, 0.82, 0.25), 0.05, 0.14, "8d8a84")
	# The bed, its edge turned to the room.
	box(Vector3(-3.7, 0.3, -4), Vector3(1.5, 0.3, 2.3), "4f3827", true)
	box(Vector3(-3.7, 0.5, -4), Vector3(1.4, 0.18, 2.2), "a59c8c")
	box(Vector3(-3.7, 0.6, -3.6), Vector3(1.44, 0.1, 1.4), "5c6b80")
	# The counter.
	box(Vector3(3.4, 0.55, 4.5), Vector3(0.8, 1.1, 3.2), "5a4030", true)
	for k in 4:
		post(Vector3(3.4, 1.1, 3.4 + k * 0.7), 0.07, 0.24, "8d8a84")
	for k in 3:
		post(Vector3(4.4, 0, 1.2 - k * 0.9), 0.36, 0.9, "5a4030", true)
	for spot in [Vector3(-4.4, 1.7, 2), Vector3(4.4, 1.7, 6), Vector3(-4.4, 1.7, 8)]:
		flame(spot, 7, 1.1)
	soften()
