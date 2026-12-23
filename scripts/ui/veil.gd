extends CanvasLayer
## Passages between two pictures. Each one starts from a photograph of the
## last frame, so whatever changes underneath may change at once.

## Above every page, room and memory.
const LAYER := 90
const NIGHT := Color("050b14")

## True while a new place waits behind the dark.
var covering := false
## Tests that do not look at the picture have no use for the wait.
var still := DisplayServer.get_name() == "headless"

var _photo := TextureRect.new()
var _dark := ColorRect.new()
var _name := Label.new()
var _move: Tween
var _until := 0.0


func _ready() -> void:
	layer = LAYER
	_dark.color = NIGHT
	for part: Control in [_dark, _photo, _name]:
		add_child(part)
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 46)
	_name.add_theme_color_override("font_color", Color("eac98b"))
	hide()


func set_font(font: Font) -> void:
	_name.add_theme_font_override("font", font)


## Dissolves the last picture into the next one.
func cross(seconds: float = 0.35) -> void:
	if still or covering:
		return
	_photograph()
	_dark.modulate.a = 0.0
	_name.modulate.a = 0.0
	await _settle()
	if covering or _move:
		return
	_until = Time.get_ticks_msec() / 1000.0 + seconds
	_move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(_photo, "modulate:a", 0.0, seconds)
	_move.tween_callback(lift)


## Goes through the dark to a new place, with its [param title] if any.
func scene(title: String = "") -> void:
	if still:
		return
	# Opening a mission and its first stop are one passage.
	if covering:
		if title:
			_name.text = title
		return
	covering = true
	_name.text = title
	_photograph()
	_dark.modulate.a = 1.0
	_name.modulate.a = 0.0
	await _settle()
	if not covering or _move:
		return
	var hold := 1.0 if _name.text else 0.1
	_until = Time.get_ticks_msec() / 1000.0 + 1.9 + hold
	_move = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_move.tween_property(_photo, "modulate:a", 0.0, 0.5)
	_move.tween_property(_name, "modulate:a", 1.0, 0.5)
	_move.tween_interval(hold)
	_move.tween_property(_name, "modulate:a", 0.0, 0.35)
	_move.parallel().tween_property(_dark, "modulate:a", 0.0, 0.9)
	_move.tween_callback(lift)


## Seconds left until the picture is clear.
func left() -> float:
	return maxf(0.0, _until - Time.get_ticks_msec() / 1000.0) if visible else 0.0


## Clears the picture at once.
func lift() -> void:
	if _move:
		_move.kill()
		_move = null
	covering = false
	_until = 0.0
	hide()


## Building a place takes a long frame. The fade waits for it to be over, or
## it would be spent before anybody saw it.
func _settle() -> void:
	for i in 3:
		await get_tree().process_frame


func _photograph() -> void:
	if _move:
		_move.kill()
		_move = null
	_photo.texture = ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	_photo.modulate.a = 1.0
	show()
