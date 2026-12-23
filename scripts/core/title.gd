extends Node
## The living picture behind the title and the pages around it: Eleonora on
## the bridge of the Eyrie at dusk, and the hall while the household goes on.

const FaceRoom = preload("res://scripts/ui/face_room.gd")
const BRIDGE := Vector3(0, 0, 28)
## Page to where the camera stands, where it looks, its lens and how far it
## travels while the page is open. Other pages stay where the last one was.
const VIEWS := {
	"A Senhora do Vale": [Vector3(-1.85, 1.60, 29.9), Vector3(-0.43, 1.42, 27.63), 38.0, Vector3(0.22, 0.04, -0.16)],
	"Configurações": [Vector3(-3, 2, 5), Vector3(-3, 2, -9), 60.0, Vector3(1.6, 0.25, -2.4)],
	"Partidas salvas": [Vector3(-7.4, 2.3, -5.6), Vector3(1.0, 1.7, -13.5), 55.0, Vector3(1.8, -0.2, -1.2)],
	"Para Bebel": [Vector3(3.6, 2.4, 33.5), Vector3(-6, 5.4, 10), 50.0, Vector3(-1.4, 0.5, -1.0)],
}
const DRIFT := 26.0
const NEARING := 1.7

var on := false
var _game: Node
var _where := ""
var _clock := 0.0
var _nearing: Tween
var _snow := CPUParticles3D.new()


## Takes over the camera of [param game] while the title is open.
func setup(game: Node) -> void:
	_game = game
	game.ui.turned.connect(look)
	_snow.amount = 260
	_snow.lifetime = 7.0
	_snow.preprocess = 7.0
	_snow.position = BRIDGE + Vector3(-1, 5, -2)
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(7, 1, 7)
	_snow.direction = Vector3(1, -0.4, 0)
	_snow.gravity = Vector3(0.12, -0.16, 0)
	_snow.initial_velocity_min = 0.3
	_snow.initial_velocity_max = 0.7
	var flake := QuadMesh.new()
	flake.size = Vector2.ONE * 0.03
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	white.albedo_color = Color("fff2e2")
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_texture = _soft_dot()
	flake.material = white
	_snow.mesh = flake
	_snow.emitting = false
	add_child(_snow)


## A flake: white in the middle, nothing at the edge.
func _soft_dot() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var dot := GradientTexture2D.new()
	dot.gradient = ramp
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	return dot


## Dusk falls and she waits on the bridge, as she is in the last journey.
func enter() -> void:
	on = true
	_where = ""
	_game.eyrie.vale.dawn()
	_game.eyrie.vale.dusk()
	_snow.emitting = true
	_snow.show()
	var last: Dictionary = _game.State.read(_game.library.latest() if _game.library.managed(_game.save_path) else _game.save_path)
	_game.body.dress(last if last else {"penteado": _game.FIRST_HAIR})
	_game.body.position = BRIDGE
	_game.body.velocity = Vector3.ZERO
	_game.hero.position = Vector3.ZERO
	_game.hero.rotation.y = -0.55
	_game.hero.expression("neutral")


## Gives the Eyrie its day back.
func leave() -> void:
	if not on:
		return
	on = false
	if _nearing:
		_nearing.kill()
	_snow.emitting = false
	_snow.hide()
	_game.view.h_offset = 0.0
	_game.eyrie.vale.dawn()


## Moves to the view of a page.
func look(page: String) -> void:
	if not on or not VIEWS.has(page) or page == _where:
		return
	if _where:
		_game.ui.veil.cross(0.8)
	_where = page
	_clock = 0.0
	if _nearing:
		_nearing.kill()
		_nearing = null
	_game.view.h_offset = 0.0
	_place()


## The camera comes to her face, to the exact shot that opens the face room.
## [param arrived] then receives the picture of the place without her.
func approach(arrived: Callable) -> void:
	if not on or _game.ui.veil.still:
		arrived.call(null)
		return
	if _nearing:
		return
	_game.ui.fade_out(0.4)
	var near := _portrait()
	_travel(near.position, near.quaternion, FaceRoom.LENS, near.offset)
	await _nearing.finished
	_game.hero.hide()
	await RenderingServer.frame_post_draw
	var place := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	_game.hero.show()
	await RenderingServer.frame_post_draw
	_game.ui.veil.cross(0.5)
	arrived.call(place)


## The way back, from her face to the title.
func withdraw() -> void:
	if not on or not _nearing:
		return
	var v: Array = VIEWS[_where]
	_clock = 0.0
	_travel(v[0], Quaternion(Basis.looking_at(v[1] - v[0])), v[2], 0.0)
	_nearing.finished.connect(func() -> void: _nearing = null)


## Where the face room's camera would be in this world. Its picture is
## narrower than the screen, so she is as far to the left as half the panel.
func _portrait() -> Dictionary:
	var hero: Node3D = _game.hero
	var tall := 2.0 * FaceRoom.AWAY * tan(deg_to_rad(FaceRoom.LENS) / 2.0)
	return {
		"position": hero.global_position + hero.global_basis.z * FaceRoom.AWAY + Vector3.UP * FaceRoom.EYES,
		"quaternion": Quaternion(hero.global_basis.orthonormalized()),
		"offset": FaceRoom.PANEL / 2.0 * tall / get_viewport().get_visible_rect().size.y}


func _travel(place: Vector3, turn: Quaternion, lens: float, offset: float) -> void:
	if _nearing:
		_nearing.kill()
	_nearing = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_nearing.tween_property(_game.view, "position", place, NEARING)
	_nearing.tween_property(_game.view, "quaternion", turn, NEARING)
	_nearing.tween_property(_game.view, "fov", lens, NEARING)
	_nearing.tween_property(_game.view, "h_offset", offset, NEARING)


func _place() -> void:
	var v: Array = VIEWS[_where]
	var gone := sin(_clock / DRIFT * TAU) * 0.5
	_game.view.position = v[0] + v[3] * gone
	_game.view.look_at(v[1])
	_game.view.fov = v[2]


func _physics_process(delta: float) -> void:
	if not on:
		return
	_clock += delta
	_game.hero.animate(0, delta)
	_game.eyrie.step(delta)
	if _where and not _nearing:
		_place()
