extends CanvasLayer
## The wardrobe: Eleonora before a mirror, in a room of her own, so it works
## from any place in the game. Dresses and hairstyles combine freely
## (scripts/characters/wardrobe.gd). Nothing changes until "Vestir".

signal chosen(dress: String, hair: String)
signal closed
## Asks for the face room, over this one.
signal face_wanted

const Wardrobe = preload("res://scripts/characters/wardrobe.gd")
const Controls = preload("res://scripts/core/controls.gd")
const Actor = preload("res://scripts/characters/actor.gd")
const FULL := {"height": 0.93, "away": 4.3, "fov": 31.0}
const FACE := {"height": 1.50, "away": 1.75, "fov": 24.0}
const INK := Color("f3eddf")

var dress := "costume"
var hair := "vale"
var look: Node3D
var camera := Camera3D.new()
var turn := 0.25
var near := false
var phrase := Label.new()
var dresses := {}
var hairs := {}
var _panel: CanvasLayer
var _list := VBoxContainer.new()


## Shows the wardrobe with what she wears now.
func open(panel: CanvasLayer, worn: String, combed: String) -> void:
	_panel = panel
	dress = worn
	hair = combed
	layer = 5
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var paper := ColorRect.new()
	paper.color = Color("0a1b2e")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	_mirror()
	panel.sleep(true)
	var list := _list
	list.position = Vector2(36, 20)
	list.size = Vector2(590, 680)
	list.add_theme_constant_override("separation", 8)
	add_child(list)
	_label(list, "Guarda-roupa", 30, Color("eac98b"))
	list.add_child(phrase)
	_dress(phrase, 16, INK)
	phrase.custom_minimum_size = Vector2(590, 46)
	phrase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	list.add_child(columns)
	for part: Array in [["Vestidos", Wardrobe.DRESSES, dresses, wear_dress], ["Penteados", Wardrobe.HAIRS, hairs, wear_hair]]:
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 288
		column.add_theme_constant_override("separation", 4)
		columns.add_child(column)
		_label(column, part[0], 18, Color("eac98b"))
		for id: String in part[1]:
			var entry: Variant = part[1][id]
			part[2][id] = _button(column, entry.nome if entry is Dictionary else entry, part[3].bind(id), 15, 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	for choice: Array in [["Vestir", accept], ["Ver de perto", closer], ["Rosto", face_wanted.emit], ["Voltar", leave]]:
		_button(row, choice[0], choice[1], 18, 8).custom_minimum_size.x = 137
	refresh()
	(dresses[dress] as Button).grab_focus()


func _dress(label: Label, size_px: int, colour: Color) -> void:
	label.add_theme_font_override("font", _panel.serif)
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", colour)


func _label(parent: Control, text: String, size_px: int, colour: Color) -> void:
	var label := Label.new()
	label.text = text
	_dress(label, size_px, colour)
	parent.add_child(label)


func _button(parent: Control, text: String, action: Callable, size_px: int, pad: int) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", _panel.serif)
	button.add_theme_font_size_override("font_size", size_px)
	button.add_theme_stylebox_override("normal", _panel.style("20374b", pad))
	button.add_theme_stylebox_override("hover", _panel.style("415e71", pad))
	button.add_theme_stylebox_override("pressed", _panel.style("415e71", pad))
	button.add_theme_stylebox_override("focus", _panel.ring(pad))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


## The small world behind the glass: figure, lights and camera.
func _mirror() -> void:
	var glass := SubViewportContainer.new()
	glass.stretch = true
	glass.position = Vector2(650, 0)
	glass.size = Vector2(630, 720)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glass)
	var room := SubViewport.new()
	room.own_world_3d = true
	room.msaa_3d = Viewport.MSAA_4X
	glass.add_child(room)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("c8c1b4")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	room.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 1.1
	room.add_child(sun)
	look = Actor.new("Eleonora")
	room.add_child(look)
	room.add_child(camera)
	camera.current = true


func wear_dress(id: String) -> void:
	# The suggested hairstyle follows the dress until she picks another.
	if hair == Wardrobe.DRESSES[dress].par:
		hair = Wardrobe.DRESSES[id].par
	dress = id
	refresh()


func wear_hair(id: String) -> void:
	hair = id
	refresh()


## Dresses the figure in the mirror and marks both choices.
func refresh() -> void:
	look.wear(dress, hair)
	var said: String = Wardrobe.DRESSES[dress].frase
	phrase.text = "“" + said + "”" if said else ""
	for group: Array in [[dresses, dress], [hairs, hair]]:
		for id: String in group[0]:
			group[0][id].add_theme_color_override("font_color", Color("eac98b") if id == group[1] else INK)


func closer() -> void:
	near = not near


## Keeps the lists out of reach while the face room is open over them.
func sleep(on: bool) -> void:
	_list.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
	if not on:
		(dresses[dress] as Button).grab_focus()


func accept() -> void:
	chosen.emit(dress, hair)
	queue_free()


func leave() -> void:
	closed.emit()
	queue_free()


func _physics_process(delta: float) -> void:
	# On a controller the left stick walks the lists; the right one turns her.
	turn += (Controls.gaze().x if Controls.with_pad else Controls.direction().x) * 1.8 * delta
	look.rotation.y = turn
	look.animate(0, delta)
	var frame: Dictionary = FACE if near else FULL
	var pace := 1.0 - exp(-delta * 8)
	camera.position = camera.position.lerp(Vector3(0, frame.height, frame.away), pace)
	camera.fov = lerpf(camera.fov, frame.fov, pace)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT and event.position.x > 650:
		turn += event.relative.x * 0.01
	elif event is InputEventMouseButton and event.pressed and event.position.x > 650 and event.button_index in [4, 5]:
		near = event.button_index == 4
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
