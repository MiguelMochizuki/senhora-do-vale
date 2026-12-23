extends CanvasLayer
## The game's pages. page() is a column of text and choices at the left, over
## the living picture; speech() is a line of dialogue at the bottom of a wide
## screen. Also the HUD line.

## A line began; the lips move for [param seconds].
signal spoken(seconds: float)
## A page of the column opened.
signal turned(title: String)

const Controls = preload("res://scripts/core/controls.gd")
## Answers that only leave a page: Esc, or B on a controller, picks them.
const WAYS_OUT := ["Voltar", "Retomar"]
const TITLE := "Senhora do Vale"
const INK := Color("f3eddf")
const GOLD := Color("eac98b")
const NIGHT := Color("0a1b2e")
## Column and speech, in the 1280 x 720 of the interface.
const COLUMN := 560.0
const SPEECH := 1040.0
const BAR := 46.0
## Letters written per second.
const PACE := 52.0

var box := VBoxContainer.new()
var card := PanelContainer.new()
var hud := Label.new()
## The day, the hour and how rested she is, in the corner.
var clock := Label.new()
## The dark of a night, over the picture; a dream has nothing else.
var night := ColorRect.new()
## The circles over what she can use, gone while a page is open.
var markers := preload("res://scripts/ui/markers.gd").new()
## The map in the corner, gone with them.
var minimap := preload("res://scripts/ui/minimap.gd").new()
var veil := preload("res://scripts/ui/veil.gd").new()
var font_size := 20
## Whether speech is written little by little.
var gradual := true
var serif := SystemFont.new()

var _shade := TextureRect.new()
var _floor := TextureRect.new()
var _bar := ColorRect.new()
var _talking := false
var _title := ""
var _writing: Tween
var _entry: Tween


func _ready() -> void:
	# Space is the jump key: it must never pick a dialogue option by accident.
	# Enter and the mouse still choose.
	for event in InputMap.action_get_events("ui_accept"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode in [KEY_SPACE, KEY_NONE] and (event as InputEventKey).keycode in [KEY_SPACE, KEY_NONE]:
			InputMap.action_erase_event("ui_accept", event)
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	_shade.texture = _gradient(Vector2(0, 0), Vector2(1, 0), [0.0, 0.62, 1.0], [0.95, 0.80, 0.0])
	_shade.size = Vector2(900, 720)
	_floor.texture = _gradient(Vector2(0, 0), Vector2(0, 1), [0.0, 0.34, 1.0], [0.0, 0.78, 0.96])
	_bar.color = NIGHT
	_bar.size = Vector2(1280, BAR)
	night.color = Color("050b14")
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	for part: Control in [night, _shade, _floor, _bar]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.hide()
		add_child(part)
	for layer: Control in [markers, minimap]:
		layer.font = serif
		layer.hide()
		add_child(layer)
		hud.visibility_changed.connect(func() -> void: layer.visible = hud.visible)
	add_child(clock)
	clock.position = Vector2(1040, 26)
	clock.size = Vector2(214, 50)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_font_override("font", serif)
	clock.add_theme_font_size_override("font_size", 17)
	clock.add_theme_constant_override("outline_size", 6)
	clock.hide()
	hud.visibility_changed.connect(func() -> void: clock.visible = hud.visible)
	add_child(hud)
	hud.position = Vector2(32, 26)
	hud.add_theme_font_size_override("font_size", 21)
	hud.add_theme_constant_override("outline_size", 6)
	add_child(card)
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	card.add_child(box)
	add_child(veil)
	veil.set_font(serif)


func _gradient(from: Vector2, to: Vector2, offsets: Array, strengths: Array) -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(offsets)
	ramp.colors = PackedColorArray(strengths.map(func(a: float) -> Color: return Color(NIGHT, a)))
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.fill_from = from
	picture.fill_to = to
	return picture


# --- looks shared by every page and room ----------------------------------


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


## A choice of a page: a line of text that a gold edge marks when chosen.
func paint(button: Button, size_px: int, pad: int) -> void:
	button.add_theme_font_override("font", serif)
	button.add_theme_font_size_override("font_size", size_px)
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.set_content_margin_all(pad)
		s.content_margin_left = pad + 8
		s.bg_color = Color("ffffff0a") if state == "normal" else Color("eac98b2e" if state == "focus" else "eac98b1c")
		s.border_color = GOLD
		s.border_width_left = 3 if state == "focus" else 0
		button.add_theme_stylebox_override(state, s)
	button.add_theme_color_override("font_color", INK)
	for state: String in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("fff3d6"))
	# One mark only: the mouse and the keys move the same one.
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and not button.has_focus():
			button.grab_focus())


## Keeps the page out of reach while a room is open over it.
func sleep(on: bool) -> void:
	card.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED


# --- keys -----------------------------------------------------------------


## The first press finishes what is still being written or uncovered; only
## the next one answers.
func _input(event: InputEvent) -> void:
	if not card.visible or not (is_writing() or veil.covering):
		return
	var click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if click or (event.is_action_pressed("ui_accept") and not event.is_echo()):
		get_viewport().set_input_as_handled()
		if veil.covering:
			veil.lift()
		finish()


func _unhandled_input(event: InputEvent) -> void:
	if not card.visible or not event.is_action_pressed("ui_cancel"):
		return
	for child in box.get_children():
		if child is Button and child.text in WAYS_OUT:
			get_viewport().set_input_as_handled()
			child.pressed.emit()
			return


# --- pages ----------------------------------------------------------------


func label(value: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = value
	l.visible = value != ""
	l.add_theme_font_override("font", serif)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


## How tall [param text] stands in the column of a page.
func height_of(text: String) -> float:
	return serif.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, COLUMN, font_size).y


## Replaces the page. [param choices] maps each button to its Callable. A
## tab inside a button's text sets what follows at the right, as a value.
func page(title: String, body: String, choices: Dictionary) -> void:
	# Spoken options are whole sentences: give them the width of the screen.
	for key: String in choices:
		if key.length() > 56:
			speech(title, body, choices)
			return
	if _talking and card.visible:
		veil.cross()
	var again := card.visible and not _talking and title == _title
	var chosen := _focused() if again else 0
	_open(title, false)
	box.custom_minimum_size.x = COLUMN
	box.add_theme_constant_override("separation", 7)
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.offset_top = 0
	card.offset_bottom = 0
	card.position.x = 64
	var line := StyleBoxFlat.new()
	line.bg_color = Color.TRANSPARENT
	line.border_color = Color(GOLD, 0.55)
	line.border_width_bottom = 1
	line.content_margin_bottom = 10
	label(title, 54 if title == TITLE else 32, GOLD).add_theme_stylebox_override("normal", line)
	label(body, font_size, INK)
	for key: String in choices:
		_choice(key, choices[key], font_size, 8)
	_settle(chosen)
	turned.emit(title)
	if not again:
		_enter(Vector2(-22, 0))


## A line said by [param who], or told, with the answers under it.
func speech(who: String, text: String, choices: Dictionary) -> void:
	if not (_talking and card.visible):
		veil.cross()
	_open(who, true)
	box.custom_minimum_size.x = SPEECH
	box.add_theme_constant_override("separation", 6)
	card.anchor_top = 1.0
	card.anchor_bottom = 1.0
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_top = -20
	card.offset_bottom = -20
	card.position.x = (1280 - SPEECH) / 2
	label(who, font_size + 3, GOLD)
	var words := label(text, font_size + 2, INK)
	words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	var answers: Array[Button] = []
	for key: String in choices:
		answers.append(_choice(key, choices[key], font_size, 7))
	if answers.size() == 1:
		answers[0].size_flags_horizontal = Control.SIZE_SHRINK_END
	_settle(0)
	_write(words, answers)


## Clears the last page and shows what the new one stands on.
func _open(title: String, talking: bool) -> void:
	if _writing:
		_writing.kill()
		_writing = null
	if _entry:
		_entry.kill()
	_talking = talking
	_title = title
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.hide()
	sleep(false)
	box.modulate.a = 1.0
	_shade.modulate.a = 1.0
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	_shade.visible = not talking
	_floor.visible = talking
	_bar.visible = talking


func _choice(key: String, action: Callable, size_px: int, pad: int) -> Button:
	var b := Button.new()
	b.text = key
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if box.custom_minimum_size.x == SPEECH and key.length() > 30 else TextServer.AUTOWRAP_OFF
	paint(b, size_px, pad)
	if "\t" in key:
		_split(b, size_px, pad)
	elif key.length() > 40:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(action)
	box.add_child(b)
	return b


## Writes a choice as a name at the left and a value at the right.
func _split(b: Button, size_px: int, pad: int) -> void:
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Color.TRANSPARENT)
	for part in 2:
		var side := Label.new()
		side.text = b.text.get_slice("\t", part)
		side.set_anchors_preset(Control.PRESET_FULL_RECT)
		side.offset_left = pad + 8
		side.offset_right = -pad - 8
		side.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if part else HORIZONTAL_ALIGNMENT_LEFT
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_theme_font_override("font", serif)
		side.add_theme_font_size_override("font_size", size_px)
		side.add_theme_color_override("font_color", GOLD if part else INK)
		b.add_child(side)


## Which choice is marked, counted from 0.
func _focused() -> int:
	for i in range(2, box.get_child_count()):
		if (box.get_child(i) as Control).has_focus():
			return i - 2
	return 0


func _settle(chosen: int) -> void:
	card.show()
	card.reset_size()
	card.reset_size.call_deferred()
	if box.get_child_count() > 2:
		(box.get_child(mini(chosen + 2, box.get_child_count() - 1)) as Control).grab_focus()
	_stretch.call_deferred()


## The shade under a speech grows with it.
func _stretch() -> void:
	var tall := card.size.y + 120
	_floor.position = Vector2(0, 720 - tall)
	_floor.size = Vector2(1280, tall)


## A new page slides in from [param from], and its shade with it.
func _enter(from: Vector2) -> void:
	if _entry:
		_entry.kill()
	if veil.still:
		return
	_entry = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_entry.tween_property(box, "modulate:a", 1.0, 0.35).from(0.0)
	_entry.tween_property(_shade, "modulate:a", 1.0, 0.25).from(0.55)
	_entry.tween_property(card, "position:x", card.position.x, 0.4).from(card.position.x + from.x)


# --- writing --------------------------------------------------------------


func is_writing() -> bool:
	return _writing != null and _writing.is_running()


## Writes a line at the pace of speech, then offers the answers.
func _write(words: Label, answers: Array[Button]) -> void:
	if _entry:
		_entry.kill()
	var seconds := words.text.length() / PACE
	spoken.emit(maxf(0.6, seconds))
	if veil.still or not gradual:
		return
	words.visible_ratio = 0.0
	_writing = create_tween()
	_writing.tween_interval(maxf(0.12, veil.left()))
	_writing.tween_property(words, "visible_ratio", 1.0, seconds)
	for answer in answers:
		answer.modulate.a = 0.0
		_writing.tween_property(answer, "modulate:a", 1.0, 0.14)


## Shows the whole line and its answers at once.
func finish() -> void:
	if _writing:
		_writing.kill()
		_writing = null
	for i in box.get_child_count():
		(box.get_child(i) as Control).modulate.a = 1.0
		if box.get_child(i) is Label:
			(box.get_child(i) as Label).visible_ratio = 1.0


## Takes the page off the picture, while the camera goes somewhere.
func fade_out(seconds: float) -> void:
	sleep(true)
	if _entry:
		_entry.kill()
	_entry = create_tween().set_parallel()
	_entry.tween_property(box, "modulate:a", 0.0, seconds)
	_entry.tween_property(_shade, "modulate:a", 0.0, seconds)


## Hides the page and gives the mouse back to the camera.
func close() -> void:
	if _talking and card.visible:
		veil.cross()
	if _writing:
		_writing.kill()
		_writing = null
	for part: Control in [_shade, _floor, _bar]:
		part.hide()
	card.hide()
	hud.show()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Controls.settle()
