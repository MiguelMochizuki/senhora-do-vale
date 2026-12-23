extends CanvasLayer
## The face room: Eleonora's head and the sliders that sculpt it, live. Works
## over any place of the game, in a small world of its own, like the wardrobe.
## Whoever opens it receives every change and decides where to keep it.

signal changed(face: Dictionary)
signal closed
signal cancelled

const Controls = preload("res://scripts/core/controls.gd")
const Actor = preload("res://scripts/characters/actor.gd")
const Face = preload("res://scripts/characters/face.gd")
const Features = preload("res://scripts/characters/features.gd")
const INK := Color("f3eddf")
const GOLD := Color("eac98b")
const PANEL := 470.0
## The first shot: how far the camera is, at what height, and its lens. The
## title brings its own camera to the same place (title.gd).
const AWAY := 2.2
const EYES := 1.60
const LENS := 13.0

var she: Node3D
var camera := Camera3D.new()
var turn := 0.0
var away := AWAY
var mood := "neutral"
var form := Features.plain()
var outfit := ["corte", "vale"]
## Label of the button that leaves, and an optional picture to compare with.
var leave_text := "Pronto"
## What the changes are for, always on show.
var note := "Tudo fica guardado sozinho."
var sheet_path := ""
## Label of a button that gives up, and a face made before, offered anew.
var back_text := ""
## The place she was in, kept behind her. Without one, a plain wall.
var backdrop: Texture2D
var last: Variant
var said := Label.new()

var _first := {}
var _past: Array[Dictionary] = []
var _sliders := {}
var _moves := {}
var _buttons := {}
var _strength: HSlider
var _amount: HSlider
var _second := OptionButton.new()
var _sheet: TextureRect
var _tabs := TabContainer.new()
## Region to its style buttons, and to the colours' swatches.
var _styles := {}
## Where the mouse can take hold of her: name to point on the head, in m.
var _holds := {}
var _held: Array = []
var _grip := Label.new()
var _model: SubViewport
var _sitter: Node3D
var _painting := 0
var _panel: CanvasLayer
var _unsaved := 0.0
var _filling := false
var _pinned := false


## Shows [param face]. "Original" goes back to [param first].
func open(panel: CanvasLayer, face: Dictionary, first: Dictionary) -> void:
	_panel = panel
	_first = first
	layer = 6
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_stage()
	_controls()
	_show(face)
	_portraits()
	panel.sleep(true)
	_tabs.get_tab_bar().grab_focus()


## The face as it is now, ready to be kept.
func result() -> Dictionary:
	return Features.clean({"forma": form, "expressoes": she.visage.poses})


## Head, light and camera, to the left of the panel.
func _stage() -> void:
	if backdrop:
		var place := TextureRect.new()
		place.texture = backdrop
		place.set_anchors_preset(Control.PRESET_FULL_RECT)
		place.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(place)
	var glass := SubViewportContainer.new()
	glass.stretch = true
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.offset_right = -PANEL
	glass.gui_input.connect(_drag)
	add_child(glass)
	var room := SubViewport.new()
	room.own_world_3d = true
	room.transparent_bg = backdrop != null
	room.msaa_3d = Viewport.MSAA_4X
	room.handle_input_locally = false
	glass.add_child(room)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR if backdrop else Environment.BG_COLOR
	air.environment.background_color = Color("b9b3a8")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	room.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 1.1
	room.add_child(sun)
	she = Actor.new("Eleonora")
	room.add_child(she)
	she.wear(outfit[0], outfit[1])
	room.add_child(camera)
	camera.current = true
	_find_holds()
	_frame()


func _frame() -> void:
	camera.position = Vector3(0, EYES, away)
	camera.fov = LENS


func _physics_process(delta: float) -> void:
	var gaze := Controls.gaze()
	turn = wrapf(turn + gaze.x * 1.8 * delta, -PI, PI)
	if gaze.y:
		away = clampf(away + gaze.y * 1.5 * delta, 1.1, 4.0)
		_frame()
	she.rotation.y = turn
	she.animate(0, delta)
	if _unsaved > 0:
		_unsaved -= delta
		if _unsaved <= 0:
			_tell()


## Builds the panel on the right: a tab for each region and the buttons.
func _controls() -> void:
	var bar := HFlowContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_left = 16
	bar.offset_right = -PANEL - 16
	bar.offset_bottom = -14
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(bar)
	for view: Array in [["De frente", 0.0], ["Três quartos", 0.62], ["De perfil", 1.5]]:
		_button(bar, view[0], func() -> void: turn = view[1])
	_button(bar, "Prender o cabelo", _hair)
	_button(bar, "Piscar", func() -> void: she.visage.restless = not she.visage.restless)
	if last:
		_button(bar, "Meu último rosto", bring_last)
	if sheet_path:
		_button(bar, "Ver a folha", func() -> void: _sheet.visible = not _sheet.visible)
		_sheet = TextureRect.new()
		_sheet.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(sheet_path)))
		_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		_sheet.position = Vector2(12, 12)
		_sheet.size = Vector2(330, 302)
		_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sheet.visible = false
		add_child(_sheet)

	var side := PanelContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = -PANEL
	var back := StyleBoxFlat.new()
	back.bg_color = Color("0a1b2e")
	back.set_content_margin_all(14)
	side.add_theme_stylebox_override("panel", back)
	add_child(side)
	if backdrop and not _panel.veil.still:
		var slide := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		slide.tween_property(side, "offset_left", -PANEL, 0.6).from(0.0)
		slide.tween_property(side, "offset_right", 0.0, 0.6).from(PANEL)
		slide.tween_property(bar, "modulate:a", 1.0, 0.6).from(0.0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	side.add_child(column)
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_font_override("font", _panel.serif)
	_tabs.add_theme_font_size_override("font_size", 14)
	_tabs.add_theme_constant_override("side_margin", 0)
	column.add_child(_tabs)
	var page: VBoxContainer
	for title: String in Features.FEATURES:
		if title in Features.STYLES:
			page = _page(_tabs, title)
			_styles_of(page, title)
		_heading(page, title if title not in Features.STYLES else "Ajustar")
		_features(page, title)
	_moods_tab(_page(_tabs, "Expressões"))
	_tabs.tab_changed.connect(func(_i: int) -> void: _portraits())
	_ink(_grip, 17, INK)
	_grip.add_theme_constant_override("outline_size", 6)
	_grip.add_theme_color_override("font_outline_color", Color("0a1b2e"))
	_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_grip)
	said.text = note
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink(said, 15, GOLD)
	column.add_child(said)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	column.add_child(foot)
	var choices := [["Desfazer", undo], ["Sortear", shuffle], ["Original", reset], [leave_text, leave]]
	if back_text:
		choices.insert(3, [back_text, cancel])
	for choice: Array in choices:
		var button := _button(foot, choice[0], choice[1])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 15)


func _ink(item: Control, size_px: int, colour: Color) -> void:
	item.add_theme_font_override("font", _panel.serif)
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", colour)


## A tab with a list that scrolls to whatever has the focus.
func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var edge := MarginContainer.new()
	edge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edge.add_theme_constant_override("margin_right", 14)
	scroll.add_child(edge)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 4)
	edge.add_child(page)
	return page


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	_ink(button, 16, INK)
	button.add_theme_stylebox_override("normal", _panel.style("20374b", 5))
	button.add_theme_stylebox_override("hover", _panel.style("415e71", 5))
	button.add_theme_stylebox_override("pressed", _panel.style("415e71", 5))
	button.add_theme_stylebox_override("focus", _panel.ring(5))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _heading(page: Node, text: String) -> void:
	var title := Label.new()
	title.text = text
	_ink(title, 19, GOLD)
	page.add_child(title)


func _row(page: Node, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_of := Label.new()
	name_of.text = text
	name_of.custom_minimum_size.x = 185
	_ink(name_of, 16, INK)
	row.add_child(name_of)
	return row


## A named bar that shapes her as it moves.
func _slider(page: Node, text: String, low: float, high: float, change: Callable) -> HSlider:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 200.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The wheel scrolls the page; it must not change her on the way.
	slider.scrollable = false
	slider.value_changed.connect(
		func(value: float) -> void:
			if not _filling:
				change.call(value)
	)
	_row(page, text).add_child(slider)
	return slider


## The ready-made shapes of a region, each shown on her own face.
func _styles_of(page: VBoxContainer, region: String) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	page.add_child(grid)
	_styles[region] = {}
	for style: String in ["Original"] + Features.STYLES[region].keys():
		var button := _button(grid, style, wear_style.bind(region, style))
		button.add_theme_font_size_override("font_size", 14)
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = true
		button.custom_minimum_size = Vector2(134, 118)
		_styles[region][style] = button


## A page of a region: its styles, then its sliders and colours.
func _features(page: VBoxContainer, title: String) -> void:
	for one: Array in Features.FEATURES[title]:
		var key: String = one[0]
		if one[2] != null:
			_sliders[key] = _slider(page, one[1], one[2], one[3], func(value: float) -> void: _shape(key, value))
			continue
		var row := _row(page, one[1])
		var picker := ColorPickerButton.new()
		picker.custom_minimum_size = Vector2(50, 28)
		picker.edit_alpha = false
		picker.color_changed.connect(func(colour: Color) -> void: _shape(key, colour.to_html(false)))
		row.add_child(picker)
		_sliders[key] = picker
		for colour: String in Features.COLOURS[key]:
			var swatch := ColorRect.new()
			swatch.color = Color.html(colour) if colour else GOLD
			swatch.tooltip_text = "" if colour else "A cor que combina com o vestido"
			swatch.custom_minimum_size = Vector2(20, 28)
			swatch.focus_mode = Control.FOCUS_ALL
			swatch.draw.connect(
				func() -> void:
					if swatch.has_focus():
						swatch.draw_rect(Rect2(Vector2.ZERO, swatch.size), INK, false, 4)
			)
			swatch.gui_input.connect(
				func(event: InputEvent) -> void:
					if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
						_shape(key, colour)
						picker.color = she.visage.colour(key)
			)
			row.add_child(swatch)


## "Original" is how that region was in the original face.
func with_style(region: String, style: String) -> Dictionary:
	if style != "Original":
		return Features.styled(form, region, style)
	var result := Features.styled(form, region, "")
	for one: Array in Features.FEATURES[region]:
		if one[2] != null and _first.get("forma", {}).has(one[0]):
			result[one[0]] = _first.forma[one[0]]
	return result


func wear_style(region: String, style: String) -> void:
	_unsaved = 0.0
	_remember("estilo " + region)
	_show({"forma": with_style(region, style), "expressoes": she.visage.poses})
	_touched()


## One style of every region, by chance.
func shuffle() -> void:
	_unsaved = 0.0
	_remember("sorteio")
	var face := form
	for region: String in Features.STYLES:
		face = Features.styled(face, region, Features.STYLES[region].keys().pick_random())
	_show({"forma": face, "expressoes": she.visage.poses})
	_touched()
	_portraits()


func _mark_styles() -> void:
	for region: String in _styles:
		var worn := Features.style_of(form, region)
		for style: String in _styles[region]:
			_styles[region][style].add_theme_color_override("font_color", GOLD if style == worn else INK)


## Photographs the styles of the open page, on her face as it is now. A page
## turned meanwhile stops the pictures of the one before.
func _portraits() -> void:
	_painting += 1
	var turn_of := _painting
	var region := _tabs.get_current_tab_control().name
	if region not in _styles or DisplayServer.get_name() == "headless":
		return
	if not _model:
		_model = SubViewport.new()
		_model.size = Vector2i(248, 168)
		_model.own_world_3d = true
		_model.msaa_3d = Viewport.MSAA_4X
		_model.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(_model)
		for one: Node in she.get_parent().get_children():
			if one is WorldEnvironment or one is DirectionalLight3D:
				_model.add_child(one.duplicate())
		_sitter = Actor.new("Eleonora")
		_model.add_child(_sitter)
		_sitter.wear(outfit[0], "ninguem")
		_sitter.visage.restless = false
		_model.add_child(Camera3D.new())
	var eye: Camera3D = _model.get_child(-1)
	# Turn of the head, where the camera is, how much it takes in.
	var views := {
		"Rosto": [0.25, Vector2(0.01, 1.555), 7.2],
		"Olhos": [0.0, Vector2(0, 1.588), 3.2],
		"Sobrancelhas": [0.0, Vector2(0, 1.600), 3.6],
		"Nariz": [1.0, Vector2(0.075, 1.552), 2.9],
		"Boca": [0.2, Vector2(0.02, 1.503), 2.9]
	}
	var view: Array = views[region]
	eye.position = Vector3(view[1].x, view[1].y, 2.2)
	eye.fov = view[2]
	_sitter.rotation.y = view[0]
	for style: String in _styles[region]:
		_sitter.visage.sculpt({"forma": with_style(region, style)})
		# Always the same moment of her breathing, so only the style differs.
		_sitter.clock = 0.0
		_sitter.animate(0, 0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if turn_of != _painting or not is_inside_tree():
			return
		_styles[region][style].icon = ImageTexture.create_from_image(_model.get_texture().get_image())


## The page of feelings: which one, and the movements it is made of.
func _moods_tab(page: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	page.add_child(grid)
	for id: String in Features.MOODS:
		var button := _button(grid, Features.MOODS[id], choose.bind(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons[id] = button
	_heading(page, "Experimentar")
	_strength = _slider(page, "Intensidade", 0.0, 1.3, func(value: float) -> void: she.visage.strength = value)
	_second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_second.add_item("nada")
	for id: String in Features.MOODS:
		if id != "neutral":
			_second.add_item(Features.MOODS[id])
	_row(page, "Misturar com").add_child(_second)
	_amount = _slider(page, "Quanto da outra", 0.0, 1.0, func(value: float) -> void: she.visage.also_strength = value)
	_second.item_selected.connect(mix)
	_filling = true
	_strength.value = 1.0
	_filling = false
	for title: String in Features.MOVEMENTS:
		_heading(page, title)
		for one: Array in Features.MOVEMENTS[title]:
			var key: String = one[0]
			_moves[key] = _slider(page, one[1], one[2], one[3], func(value: float) -> void: _pose(key, value))


## Mixes in the feeling at [param i] of the list; 0 is none.
func mix(i: int) -> void:
	_second.selected = i
	she.visage.also = "" if i == 0 else Features.MOODS.keys()[i]
	_amount.value = 0.0 if i == 0 else 0.5


## Shows a feeling, and its movements on the sliders.
func choose(id: String) -> void:
	mood = id
	she.expression(id)
	for other: String in _buttons:
		_buttons[other].add_theme_color_override("font_color", GOLD if other == id else INK)
	var poses: Dictionary = she.visage.poses
	_filling = true
	for key: String in _moves:
		_moves[key].value = poses[mood].get(key, poses.neutral.get(key, Face.NEUTRAL[key]))
	_filling = false


func _shape(key: String, value: Variant) -> void:
	_remember("forma " + key)
	form[key] = value
	she.visage.shape(key, value)
	_mark_styles()
	_touched()


func _pose(key: String, value: float) -> void:
	_remember(mood + " " + key)
	she.visage.poses[mood][key] = snappedf(value, 0.001)
	_touched()


func _touched() -> void:
	_unsaved = 0.6
	said.text = "Guardando…"


func _tell() -> void:
	_unsaved = 0.0
	said.text = "Guardado. " + note
	changed.emit(result())


## One step of undo for each control moved in a row, not for each pixel.
func _remember(what: String) -> void:
	if _unsaved > 0 and not _past.is_empty() and _past.back().what == what:
		return
	_past.append({"what": what, "mood": mood, "forma": form.duplicate(), "expressoes": she.visage.poses.duplicate(true)})
	if _past.size() > 200:
		_past.pop_front()


func undo() -> void:
	if _past.is_empty():
		said.text = "Nada para desfazer."
		return
	var state: Dictionary = _past.pop_back()
	mood = state.mood
	_show(state)
	_touched()


## The original face, feelings included. Can be undone.
func reset() -> void:
	_unsaved = 0.0
	_remember("original")
	_strength.value = 1.0
	mix(0)
	_show(_first)
	_touched()


func _show(face: Dictionary) -> void:
	form = Features.plain()
	form.merge(face.get("forma", {}), true)
	she.visage.sculpt({"forma": form, "expressoes": face.get("expressoes", {})})
	_filling = true
	for key: String in _sliders:
		if _sliders[key] is ColorPickerButton:
			_sliders[key].color = she.visage.colour(key)
		else:
			_sliders[key].value = form[key]
	_filling = false
	_mark_styles()
	choose(mood)


func bring_last() -> void:
	_unsaved = 0.0
	_remember("último")
	_show(last)
	_touched()


## Leaves without going on. What was made stays as "Meu último rosto".
func cancel() -> void:
	if _unsaved > 0:
		_tell()
	cancelled.emit()
	queue_free()


func _hair() -> void:
	_pinned = not _pinned
	she.wear(outfit[0], "ninguem" if _pinned else outfit[1])


func leave() -> void:
	if _unsaved > 0:
		_tell()
	closed.emit()
	queue_free()


## Finds on the skin the points of Features.HANDLES.
func _find_holds() -> void:
	var nearest := {}
	for mesh: MeshInstance3D in she._portrait.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			if mesh.get_surface_override_material(i) != she.visage._paint:
				continue
			var skin := mesh.mesh.surface_get_arrays(i)
			for k in skin[Mesh.ARRAY_VERTEX].size():
				if skin[Mesh.ARRAY_TEX_UV2][k].x < 0.3:
					continue
				var p: Vector2 = (skin[Mesh.ARRAY_TEX_UV][k] - Vector2(0.5, 0.5)) * 400.0
				for one: Array in Features.HANDLES:
					for side: float in [-1.0, 1.0]:
						var far := p.distance_to(one[1] * Vector2(side, 1))
						var id := [one, side]
						if far < nearest.get(id, INF):
							nearest[id] = far
							_holds[id] = she.head.global_transform.affine_inverse() * (mesh.global_transform * skin[Mesh.ARRAY_VERTEX][k])


## The region under the pointer: [handle, side], or [] outside her face.
func hold_at(at: Vector2) -> Array:
	var best: Array = []
	var closest := 1.0
	var size: Vector2 = camera.get_viewport().get_visible_rect().size
	for id: Array in _holds:
		var point: Vector3 = she.head.global_transform * _holds[id]
		# The far side of her face, when she is turned.
		if (she.global_basis * Vector3(id[1] * 0.7 * signf(id[0][1].x), 0, 1)).z < (0.15 if id[0][1].x > 0 else -0.2):
			continue
		var reach: float = id[0][2] * 0.001 * size.y / (2.0 * camera.position.distance_to(point) * tan(deg_to_rad(camera.fov) / 2.0))
		var far := camera.unproject_position(point).distance_to(at) / reach
		if far < closest:
			closest = far
			best = id
	return best


## B leaves and the shoulder buttons turn the pages.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if back_text:
			cancel()
		else:
			leave()
	elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
		_tabs.current_tab = posmod(_tabs.current_tab + step, _tabs.get_tab_count())
		_tabs.get_tab_bar().grab_focus()


## On her face the mouse shapes what it holds; outside, it turns her.
func _drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if _held:
				_pull(event.relative)
			else:
				turn = wrapf(turn + event.relative.x * 0.008, -PI, PI)
		else:
			var under := hold_at(event.position)
			_grip.text = under[0][0] if under else ""
		_grip.position = event.position + Vector2(18, 14)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = hold_at(event.position) if event.pressed else []
		if _held:
			_unsaved = 0.0
			var region: String = Features.PAGE_OF.get(_held[0][0], _held[0][0])
			for i in _tabs.get_tab_count():
				if _tabs.get_tab_control(i).name == region:
					_tabs.current_tab = i
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			away = maxf(1.1, away - 0.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			away = minf(4.0, away + 0.12)
		_frame()


## Moves what is held; a whole range takes a quarter of the window.
func _pull(by: Vector2) -> void:
	var handle: Array = _held[0]
	var aside := absf(sin(turn)) > 0.75
	var keys: Array = handle[4] if aside else handle[3]
	var outwards: float = signf(turn) if aside else (_held[1] if handle[1].x > 0 else 1.0)
	_grip.text = handle[0]
	for i in 2:
		var key: String = keys[i].trim_prefix("-")
		var amount: float = by.x * outwards if i == 0 else -by.y
		if amount == 0:
			continue
		var slider: HSlider = _sliders[key]
		var goal: float = form[key] + amount * (-1.0 if keys[i].begins_with("-") else 1.0) * (slider.max_value - slider.min_value) / 180.0
		var value := clampf(goal, slider.min_value, slider.max_value)
		if value != goal:
			_grip.text = handle[0] + ": no limite"
		if value != form[key]:
			_remember("puxar " + handle[0])
			form[key] = value
			she.visage.shape(key, value)
			_filling = true
			slider.value = value
			_filling = false
			_touched()
	_mark_styles()
