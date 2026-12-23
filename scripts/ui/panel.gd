extends CanvasLayer
## The game's one page of text and buttons, and the HUD line.

const Controls = preload("res://scripts/core/controls.gd")
## Answers that only leave a page: Esc, or B on a controller, picks them.
const WAYS_OUT := ["Voltar", "Retomar"]

var box := VBoxContainer.new()
var card := PanelContainer.new()
var hud := Label.new()
## The circles over what she can use, gone while a page is open.
var markers := preload("res://scripts/ui/markers.gd").new()
var font_size := 20
var gallery := Control.new()
var serif := SystemFont.new()


func _ready() -> void:
	# Space is the jump key: it must never pick a dialogue option by accident.
	# Enter and the mouse still choose.
	for event in InputMap.action_get_events("ui_accept"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_NONE] and (event as InputEventKey).keycode in [KEY_SPACE, KEY_NONE]:
			InputMap.action_erase_event("ui_accept", event)
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	add_child(gallery)
	gallery.size = Vector2(1280, 720)
	var paper := ColorRect.new()
	paper.color = Color("fff6e5")
	paper.size = gallery.size
	gallery.add_child(paper)
	var picture := TextureRect.new()
	var portrait := AtlasTexture.new()
	portrait.atlas = load("res://assets/concept/eleonora.png")
	portrait.region = Rect2(793, 0, 350, 497)
	picture.texture = portrait
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.size = Vector2(507, 720)
	picture.position.x = 723
	gallery.add_child(picture)
	gallery.hide()
	markers.font = serif
	markers.hide()
	add_child(markers)
	hud.visibility_changed.connect(func() -> void: markers.visible = hud.visible)
	add_child(hud)
	hud.position = Vector2(32, 26)
	hud.add_theme_font_size_override("font_size", 21)
	hud.add_theme_constant_override("outline_size", 6)
	add_child(card)
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.position.x = 48
	card.add_theme_stylebox_override("panel", style("0a1b2ef9", 28))
	card.add_child(box)
	box.custom_minimum_size.x = 620
	box.add_theme_constant_override("separation", 9)


func style(color: String, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.border_color = Color("c9aa6d")
	s.set_border_width_all(1)
	s.set_content_margin_all(pad)
	return s


## The gold ring around whatever the keyboard or the controller is on.
func ring(pad: int) -> StyleBoxFlat:
	var s := style("ffffff14", pad)
	s.border_color = Color("ffe2a8")
	s.set_border_width_all(2)
	return s


## Keeps the page out of reach while a room is open over it.
func sleep(on: bool) -> void:
	card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED


func _unhandled_input(event: InputEvent) -> void:
	if not card.visible or not event.is_action_pressed("ui_cancel"):
		return
	for child in box.get_children():
		if child is Button and child.text in WAYS_OUT:
			get_viewport().set_input_as_handled()
			child.pressed.emit()
			return


func label(value: String, size_px: int, color: String) -> void:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = value
	l.add_theme_font_override("font", serif)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color(color))
	box.add_child(l)


## Replaces the page. [param choices] maps each button to its Callable.
func page(title: String, body: String, choices: Dictionary) -> void:
	gallery.visible = title == "A Senhora do Vale"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	sleep(false)
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	# Spoken options are whole sentences: give them the width of the screen.
	var longest := 0
	for key: String in choices:
		longest = maxi(longest, key.length())
	var wide := longest > 56
	box.custom_minimum_size.x = 1080 if wide else 620
	# Wide choices sit low, like subtitles, so the speaker's face stays clear.
	card.anchor_top = 1.0 if wide else 0.5
	card.anchor_bottom = card.anchor_top
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN if wide else Control.GROW_DIRECTION_BOTH
	card.offset_top = -24 if wide else 0
	card.offset_bottom = card.offset_top
	label(title, 43 if gallery.visible else 31, "eac98b")
	label(body, font_size, "f3eddf")
	for key: String in choices:
		var b := Button.new()
		b.text = key
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_override("font", serif)
		b.add_theme_font_size_override("font_size", font_size)
		b.add_theme_stylebox_override("normal", style("20374b", 8))
		b.add_theme_stylebox_override("hover", style("415e71", 8))
		b.add_theme_stylebox_override("focus", ring(8))
		b.pressed.connect(choices[key])
		box.add_child(b)
	card.show()
	card.reset_size()
	card.reset_size.call_deferred()
	if box.get_child_count() > 2:
		box.get_child(2).grab_focus()


## Hides the page and gives the mouse back to the camera.
func close() -> void:
	gallery.hide()
	card.hide()
	hud.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Controls.settle()
