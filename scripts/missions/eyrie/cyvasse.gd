extends Node3D
## Mindinho's board: the table, the two chairs, the pieces and what is done
## around them during his scenes. Each step follows a narration of the book.

const OAK := Color("#60382c")
const BLUE := Color("#234972")
const IVORY := Color("#d9d3c6")
const IRON := Color("#293344")
const GOLD := Color("#c69245")
const SQUARE := 0.1
const TOP := 0.76
## The middle of the table, the seats of the two and where each one stands.
const TABLE := Vector3(3.0, 0, -12.5)
const HIS_SEAT := Vector3(3.0, 0, -13.27)
const HER_SEAT := Vector3(3.0, 0, -11.73)
const HIS_SIDE := Vector3(2.45, 0, -13.75)
const HER_SIDE := Vector3(3.55, 0, -11.2)
## From where he looks at the mountains, his back to her.
const VIEWPOINT := [Vector3(4.9, 0, -13.7), Vector3(6.4, 0, -12.9)]
const AWAY := 1.9
## The table seen from the side, and the board from close by.
const WIDE := [Vector3(0.35, 1.75, -10.0), Vector3(3.1, 0.95, -12.7), 44.0]
const ACROSS := [Vector3(3.68, 1.40, -11.66), Vector3(2.98, 0.95, -12.98), 50.0]
const HER_BOARD := [Vector3(2.28, 1.42, -13.32), Vector3(3.02, 0.95, -12.02), 50.0]

var director: Node
var him: Node3D
var her: Node3D
var pieces := {}
var _things: Array[Node3D] = []


func _ready() -> void:
	_furniture()
	set_up()


# --- the scene ------------------------------------------------------------


## Takes them to the board. She stays standing if [param guest] is false.
func open(owner_director: Node, host: Node3D, hero: Node3D, guest: bool) -> void:
	director = owner_director
	him = host
	her = hero
	set_up()
	director.blocking.sit(him, HIS_SEAT, 0.0, true)
	if guest:
		director.blocking.sit(her, HER_SEAT, PI, true)
	else:
		director.blocking.place(her, HER_SIDE, PI)


## Whether the narration [param id] happens around the board. Then it is
## staged, camera included, and the caller has nothing else to do.
func play(id: String) -> bool:
	if not him:
		return false
	# Hands left on the board by the line before.
	him.acting.ask("")
	her.acting.ask("")
	match id:
		"1.2-000", "1.3-000", "1.9d-000": _look(WIDE)
		"1.2-012":
			_look(WIDE)
			him.acting.ask("oferece")
			director.blocking.sit(her, HER_SEAT, PI)
		"1.2-015", "1.8-004": _take(him, "dragão", Vector2i(4, 2), ACROSS)
		"1.4-000":
			_look(WIDE)
			director.blocking.rise(him, HIS_SIDE + Vector3(1.4, 0, 0), VIEWPOINT, AWAY)
			him.acting.ask("maos")
		"1.4-013":
			_take(her, "cavalo", Vector2i(3, 5), HER_BOARD)
			_topple("peão branco 4", 0.75)
		"1.6-000":
			_look(WIDE)
			if not him.resting:
				director.blocking.walk(him, [VIEWPOINT[0], HIS_SEAT + Vector3(0, 0, -0.25)], 0.0)
				_later(3.6, func() -> void: director.blocking.sit(him, HIS_SEAT, 0.0))
		"1.6-008":
			_take(him, "rei", Vector2i(-1, -1), ACROSS)
			_topple("rei", 0.7)
		"1.6-012":
			director.blocking.rise(her, HER_SIDE, [Vector3(1.6, 0, -10.6)], -2.4)
			return false
		"1.6-017":
			_look(ACROSS)
			_collect()
		"1.7-002": _take(him, "dragão", Vector2i(-1, -1), ACROSS)
		"1.7-012":
			_look(WIDE)
			director.blocking.rise(her, HER_SIDE)
			director.blocking.rise(him, HIS_SIDE)
		"1.9d-007": _put(her, Vector3(0.26, 0.012, 0.17), Color("#e9dfc6"), HER_BOARD)
		"1.9d-019": _put(her, Vector3(0.045, 0.012, 0.045), GOLD, HER_BOARD)
		_: return false
	return true


## The scene is over and the board waits for the next one.
func close() -> void:
	if him:
		director.blocking.strike()
	him = null
	her = null


func _look(shot: Array) -> void:
	director.establish(shot[0], shot[1], shot[2])


func _later(seconds: float, action: Callable) -> void:
	var wait := create_tween()
	wait.tween_interval(seconds)
	wait.tween_callback(func() -> void:
		if him:
			action.call())


## A hand goes to a piece and takes it to [param to]; off the board, it only
## rests there.
func _take(who: Node3D, piece: String, to: Vector2i, shot: Array) -> void:
	_look(shot)
	var thing: Node3D = pieces[piece]
	who.acting.take(thing)
	if to.x < 0:
		return
	var move := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	move.tween_interval(0.75)
	move.tween_property(thing, "position", _square(to) + Vector3.UP * 0.06, 0.35)
	move.tween_property(thing, "position", _square(to), 0.2)


func _topple(piece: String, wait: float) -> void:
	var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_interval(wait)
	fall.tween_property(pieces[piece], "rotation:z", PI / 2, 0.35)
	fall.parallel().tween_property(pieces[piece], "position:y", TOP + 0.042, 0.35)


## The white ones first, one by one.
func _collect() -> void:
	him.acting.ask("mesa")
	var order := create_tween()
	for piece: String in pieces:
		if "branco" in piece or piece == "cavalo":
			order.tween_property(pieces[piece], "position", TABLE + Vector3(-0.75, TOP - TABLE.y + 0.02, -0.2), 0.28)
			order.tween_callback(pieces[piece].hide)


## Lays something of hers on the table.
func _put(who: Node3D, size: Vector3, colour: Color, shot: Array) -> void:
	_look(shot)
	var thing := _box(TABLE + Vector3(0.12 * _things.size() - 0.1, TOP + 0.03 + 0.012 * _things.size(), 0.33), size, colour)
	_things.append(thing)
	who.acting.take(thing)
	thing.hide()
	_later(0.45, thing.show)


# --- the objects ----------------------------------------------------------


## Puts every piece back, in the middle of a game that black is winning.
func set_up() -> void:
	for thing in _things:
		thing.queue_free()
	_things.clear()
	for piece: String in pieces:
		var thing: Node3D = pieces[piece]
		thing.position = thing.get_meta("home")
		thing.rotation = Vector3.ZERO
		thing.show()


func _square(at: Vector2i) -> Vector3:
	return TABLE + Vector3((at.x - 3.5) * SQUARE, TOP + 0.02, (at.y - 3.5) * SQUARE)


## Table, chairs, cups and the game as it stands.
func _furniture() -> void:
	_box(TABLE + Vector3(0, TOP - 0.04, 0), Vector3(2.1, 0.08, 1.06), OAK)
	_box(TABLE + Vector3(0, TOP - 0.012, 0), Vector3(2.14, 0.02, 1.10), GOLD)
	for side: int in [-1, 1]:
		_box(TABLE + Vector3(side * 0.9, TOP / 2 - 0.04, 0), Vector3(0.12, TOP - 0.08, 0.8), OAK)
	_solid(TABLE + Vector3(0, 0.45, 0), Vector3(2.1, 0.9, 1.06))
	for z in 8:
		for x in 8:
			_box(_square(Vector2i(x, z)) - Vector3.UP * 0.01, Vector3(SQUARE, 0.02, SQUARE), IVORY if (x + z) % 2 else IRON)
	for seat: Vector3 in [HIS_SEAT, HER_SEAT]:
		var back := signf(seat.z - TABLE.z)
		_box(seat + Vector3(0, 0.46, 0), Vector3(0.52, 0.07, 0.48), BLUE)
		# Hers has no back: the cape needs the room.
		if seat == HIS_SEAT:
			_box(seat + Vector3(0, 0.82, back * 0.30), Vector3(0.52, 0.80, 0.05), OAK)
		for x: int in [-1, 1]:
			for z: int in [-1, 1]:
				_box(seat + Vector3(x * 0.23, 0.22, z * 0.21), Vector3(0.05, 0.44, 0.05), OAK)
		_solid(seat + Vector3(0, 0.45, back * 0.06), Vector3(0.52, 0.9, 0.52))
	_goblet(TABLE + Vector3(0.72, TOP, -0.22))
	_goblet(TABLE + Vector3(-0.72, TOP, 0.24))
	for x in 8:
		_piece("peão preto %d" % x, "peão", Vector2i(x, 1 if x % 3 else 3), IRON)
		if x not in [1, 6]:
			_piece("peão branco %d" % x, "peão", Vector2i(x, 6 if x % 2 else 5), IVORY)
	_piece("rei", "rei", Vector2i(4, 0), IRON)
	_piece("dragão", "dragão", Vector2i(3, 2), IRON)
	_piece("torre preta", "torre", Vector2i(1, 0), IRON)
	_piece("rei branco", "rei", Vector2i(3, 7), IVORY)
	_piece("cavalo", "dragão", Vector2i(2, 6), IVORY)


## A piece turned on a lathe: foot, waist and a head that tells it apart.
func _piece(name_of: String, kind: String, at: Vector2i, colour: Color) -> void:
	var tall: float = {"peão": 0.06, "torre": 0.075, "dragão": 0.09, "rei": 0.115}[kind]
	var thing := Node3D.new()
	add_child(thing)
	thing.position = _square(at)
	thing.set_meta("home", thing.position)
	pieces[name_of] = thing
	_turned(thing, 0.006, 0.012, 0.030, 0.026, colour)
	_turned(thing, tall * 0.5, tall * 0.9, 0.021, 0.011, colour)
	var head := MeshInstance3D.new()
	if kind == "dragão":
		head.mesh = PrismMesh.new()
		head.mesh.size = Vector3(0.05, 0.035, 0.02)
	else:
		head.mesh = SphereMesh.new()
		head.mesh.radius = 0.016
		head.mesh.height = 0.032
	head.material_override = _paint(GOLD if kind == "rei" else colour)
	head.position.y = tall
	thing.add_child(head)


func _turned(parent: Node3D, y: float, tall: float, foot: float, top: float, colour: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.height = tall
	mesh.bottom_radius = foot
	mesh.top_radius = top
	mesh.radial_segments = 14
	mesh.rings = 1
	part.mesh = mesh
	part.position.y = y
	part.material_override = _paint(colour)
	parent.add_child(part)


func _goblet(at: Vector3) -> void:
	var cup := Node3D.new()
	add_child(cup)
	cup.position = at
	_turned(cup, 0.006, 0.012, 0.04, 0.035, GOLD)
	_turned(cup, 0.05, 0.08, 0.009, 0.009, GOLD)
	_turned(cup, 0.12, 0.08, 0.018, 0.042, GOLD)


func _box(at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.mesh.size = size
	part.position = at
	part.material_override = _paint(colour)
	add_child(part)
	return part


func _solid(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.position = at
	body.add_child(shape)
	add_child(body)


func _paint(colour: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.6
	return paint
