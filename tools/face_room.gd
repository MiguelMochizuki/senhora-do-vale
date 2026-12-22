extends SceneTree
## The face room: Eleonora's head and the sliders that sculpt it, live, in the
## game's own light. What is changed is kept in data/characters/rosto.json and
## worn by her in the game.
## Opens with: godot --script tools/face_room.gd
## After --: "foto" takes build/atelie.png and leaves without keeping anything,
## "folha" does the same with every expression in build/expressoes.png.

const Actor = preload("res://scripts/characters/actor.gd")
const Face = preload("res://scripts/characters/face.gd")
const SHEET := "res://assets/concept/eleonora_expressoes.png"
const INK := Color("f1e6d2")
const GOLD := Color("d9b877")

## Features: uniform of face.gdshader, name, lowest, highest, as she is.
const FEATURES := {
	"Rosto": [
		["face_wide", "Largura do rosto", -0.18, 0.18, 0.0], ["face_long", "Comprimento", -0.20, 0.18, 0.0],
		["jaw_wide", "Largura da mandíbula", -0.16, 0.16, 0.0], ["chin_wide", "Largura do queixo", -0.30, 0.30, 0.0],
		["chin_long", "Altura do queixo", -16.0, 14.0, 0.0], ["chin_out", "Queixo para a frente", -12.0, 13.0, 0.0],
		["cheek_out", "Maçãs do rosto", -11.0, 12.0, 0.0], ["cheek_hollow", "Bochecha mais funda", -12.0, 10.0, 0.0]
	],
	"Olhos": [
		["eye_size", "Tamanho", 0.82, 1.22, 1.0], ["eye_tall", "Abertura", 0.75, 1.40, 1.10],
		["eye_apart", "Distância entre eles", -6.0, 7.0, 0.0], ["eye_high", "Altura", -11.0, 9.0, 0.0],
		["eye_tilt", "Canto puxado", -4.0, 5.0, 0.0], ["iris_size", "Tamanho da íris", 0.85, 1.35, 1.10],
		["iris", "Cor dos olhos", null, null, "698aa1"]
	],
	"Sobrancelhas": [
		["brow_high", "Altura", -5.0, 7.0, 0.0], ["brow_curve", "Arco", -6.0, 8.0, 0.0],
		["brow_thick", "Grossura", 0.45, 1.50, 1.0], ["brow_long", "Comprimento", -14.0, 10.0, 0.0],
		["brow_dark", "Força", 0.40, 1.0, 1.0], ["brow_dye", "Cor", null, null, "3c1d14"]
	],
	"Nariz": [
		["nose_out", "Projeção", -9.0, 9.0, 0.0], ["nose_wide", "Largura", -7.0, 9.0, 0.0],
		["nose_bridge", "Osso do nariz", -5.0, 7.0, 0.0], ["nose_lift", "Ponta para cima", -6.0, 7.0, 0.0]
	],
	"Boca": [
		["mouth_wide", "Largura", -8.0, 9.0, 0.0], ["mouth_high", "Altura", -5.0, 5.0, 0.0],
		["lip_upper", "Lábio de cima", 0.55, 1.45, 1.0], ["lip_lower", "Lábio de baixo", 0.55, 1.40, 1.0],
		["mouth_curve", "Cantos", -0.35, 0.40, 0.0], ["lips_out", "Volume", -4.0, 6.0, 0.0]
	]
}
## Movements of a feeling: key of Face.NEUTRAL, name, lowest, highest.
const MOVEMENTS := {
	"Sobrancelhas": [
		["inner", "Parte de dentro", -9.0, 14.0], ["arch", "Meio", -6.0, 11.0], ["tail", "Ponta de fora", -5.0, 6.0],
		["squeeze", "Franzir", 0.0, 2.0], ["uneven", "Uma mais alta", -8.0, 8.0]
	],
	"Olhos": [
		["open", "Abertura", 0.0, 1.4], ["squint", "Pálpebra de baixo", 0.0, 1.0], ["droop", "Canto caído", 0.0, 1.5],
		["frown_lid", "Pálpebra fechada", 0.0, 1.2], ["look_x", "Olhar para o lado", -9.0, 9.0], ["look_y", "Olhar para cima", -7.0, 6.0],
		["wet", "Lágrimas", 0.0, 1.0]
	],
	"Boca": [
		["smile", "Sorriso", -0.3, 1.3], ["corner", "Cantos", -0.8, 0.5], ["gap", "Abrir", 0.0, 12.0],
		["press", "Apertar", 0.0, 1.0], ["pout", "Bico", 0.0, 1.5], ["round_lips", "Arredondar", 0.0, 1.0],
		["skew", "Um canto mais alto", -0.6, 0.6]
	],
	"Bochechas e queixo": [
		["cheek", "Subir as bochechas", 0.0, 1.5], ["puff", "Encher as bochechas", 0.0, 1.0], ["sneer", "Franzir o nariz", 0.0, 1.2],
		["jaw_side", "Queixo para o lado", -6.0, 6.0], ["blush", "Corar", 0.0, 0.5]
	]
}
const MOODS := {
	"neutral": "Neutra", "feliz": "Alegre", "discreto": "Sorriso discreto", "sorridente": "Sorridente", "surpresa": "Surpresa",
	"triste": "Tristeza", "decepcionada": "Decepcionada", "medo": "Medo", "irritada": "Irritada", "raiva": "Raiva",
	"nojo": "Nojo", "determinada": "Determinada", "desconfiada": "Desconfiada", "terna": "Ternura"
}

var she: Node3D
var camera := Camera3D.new()
var turn := 0.0
var away := 2.2
var mood := "neutral"
var form := {}
var past: Array[Dictionary] = []

var _sliders := {}
var _moves := {}
var _buttons := {}
var _said := Label.new()
var _sheet: TextureRect
var _unsaved := 0.0
var _filling := false
var _keep := true
var _pinned := false


func _initialize() -> void:
	_build.call_deferred()


func _build() -> void:
	var asked := OS.get_cmdline_user_args()
	_keep = asked.is_empty()
	root.title = "O rosto de Eleonora"
	root.size = Vector2i(1500, 860)
	root.content_scale_size = Vector2i(1500, 860)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	if _keep:
		root.move_to_center()
	for group: Array in FEATURES.values():
		for one: Array in group:
			form[one[0]] = one[4]
	if FileAccess.file_exists(Face.SAVED):
		form.merge(JSON.parse_string(FileAccess.get_file_as_string(Face.SAVED)).get("forma", {}), true)
	_stage()
	if "folha" in asked:
		await _all_moods()
		return
	_controls()
	_choose("neutral")
	physics_frame.connect(_tick)
	if "foto" in asked:
		for i in 40:
			await process_frame
		root.get_texture().get_image().save_png("res://build/atelie.png")
		quit()


## Head, light and camera.
func _stage() -> void:
	root.msaa_3d = Viewport.MSAA_4X
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("b9b3a8")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	root.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 1.1
	root.add_child(sun)
	root.add_child(camera)
	she = Actor.new("Eleonora")
	she.wear("corte", "vale")
	root.add_child(she)
	she.expression("neutral")
	_frame()


func _frame() -> void:
	# She stands to the left of the panel.
	camera.position = Vector3(0.058 * away, 1.60, away)
	camera.fov = 13.0


func _tick() -> void:
	she.rotation.y = turn
	she.animate(0, 1.0 / Engine.physics_ticks_per_second)
	if _unsaved > 0:
		_unsaved -= 1.0 / Engine.physics_ticks_per_second
		if _unsaved <= 0:
			_save()


func _controls() -> void:
	var stage := Control.new()
	stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage.gui_input.connect(_drag)
	root.add_child(stage)
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 800)
	bar.add_theme_constant_override("separation", 8)
	stage.add_child(bar)
	for view: Array in [["De frente", 0.0], ["Três quartos", 0.62], ["De perfil", 1.5]]:
		_button(bar, view[0], func() -> void: turn = view[1])
	_button(bar, "Prender o cabelo", _hair)
	_button(bar, "Piscar", func() -> void: she.visage.restless = not she.visage.restless)
	_button(bar, "Ver a folha", func() -> void: _sheet.visible = not _sheet.visible)
	_sheet = TextureRect.new()
	_sheet.texture = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(SHEET)))
	_sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_sheet.position = Vector2(12, 12)
	_sheet.size = Vector2(400, 366)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.visible = false
	stage.add_child(_sheet)

	var side := PanelContainer.new()
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_bottom = 1.0
	side.offset_left = -470
	var back := StyleBoxFlat.new()
	back.bg_color = Color("1f2f3e")
	back.set_content_margin_all(16)
	side.add_theme_stylebox_override("panel", back)
	root.add_child(side)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	side.add_child(column)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(tabs)
	_features_tab(_page(tabs, "Traços"))
	_moods_tab(_page(tabs, "Expressões"))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	column.add_child(foot)
	_button(foot, "Desfazer", _undo)
	_button(foot, "Voltar ao começo", _reset)
	_said.text = "Tudo fica guardado sozinho."
	_said.add_theme_color_override("font_color", GOLD)
	foot.add_child(_said)


func _page(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 4)
	scroll.add_child(page)
	return page


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _heading(page: Node, text: String) -> void:
	var title := Label.new()
	title.text = text
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", GOLD)
	page.add_child(title)


func _slider(page: Node, text: String, low: float, high: float, change: Callable) -> HSlider:
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_of := Label.new()
	name_of.text = text
	name_of.custom_minimum_size.x = 185
	name_of.add_theme_color_override("font_color", INK)
	row.add_child(name_of)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 200.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.scrollable = false
	slider.drag_started.connect(_remember)
	slider.value_changed.connect(
		func(value: float) -> void:
			if not _filling:
				change.call(value)
	)
	row.add_child(slider)
	return slider


func _features_tab(page: VBoxContainer) -> void:
	for title: String in FEATURES:
		_heading(page, title)
		for one: Array in FEATURES[title]:
			var key: String = one[0]
			if one[2] == null:
				_colour(page, key, one[1])
			else:
				_sliders[key] = _slider(page, one[1], one[2], one[3], func(value: float) -> void: _shape(key, value))
	_show_form()


func _colour(page: Node, key: String, text: String) -> void:
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_of := Label.new()
	name_of.text = text
	name_of.custom_minimum_size.x = 185
	name_of.add_theme_color_override("font_color", INK)
	row.add_child(name_of)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(90, 28)
	picker.edit_alpha = false
	picker.pressed.connect(_remember)
	picker.color_changed.connect(func(colour: Color) -> void: _shape(key, colour.to_html(false)))
	row.add_child(picker)
	_sliders[key] = picker


func _moods_tab(page: VBoxContainer) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	page.add_child(grid)
	for id: String in MOODS:
		var button := _button(grid, MOODS[id], func() -> void: _choose(id))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_buttons[id] = button
	_heading(page, "Quanto ela sente")
	_slider(page, "Intensidade", 0.0, 1.3, func(value: float) -> void: she.visage.strength = value).set_value_no_signal(1.0)
	var row := HBoxContainer.new()
	page.add_child(row)
	var name_of := Label.new()
	name_of.text = "Misturar com"
	name_of.custom_minimum_size.x = 185
	name_of.add_theme_color_override("font_color", INK)
	row.add_child(name_of)
	var second := OptionButton.new()
	second.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	second.add_item("nada")
	for id: String in MOODS:
		if id != "neutral":
			second.add_item(MOODS[id])
	row.add_child(second)
	var amount := _slider(page, "Quanto da outra", 0.0, 1.0, func(value: float) -> void: she.visage.also_strength = value)
	second.item_selected.connect(
		func(i: int) -> void:
			she.visage.also = "" if i == 0 else MOODS.keys()[i]
			amount.value = 0.0 if i == 0 else 0.5
	)
	for title: String in MOVEMENTS:
		_heading(page, title)
		for one: Array in MOVEMENTS[title]:
			var key: String = one[0]
			_moves[key] = _slider(page, one[1], one[2], one[3], func(value: float) -> void: _pose(key, value))


func _choose(id: String) -> void:
	mood = id
	she.expression(id)
	for other: String in _buttons:
		_buttons[other].add_theme_color_override("font_color", GOLD if other == id else INK)
	_filling = true
	for key: String in _moves:
		_moves[key].value = she.visage.poses[mood].get(key, she.visage.poses.neutral.get(key, Face.NEUTRAL[key]))
	_filling = false


func _shape(key: String, value: Variant) -> void:
	form[key] = value
	she.visage.sculpt({"forma": {key: value}})
	_changed()


func _pose(key: String, value: float) -> void:
	she.visage.poses[mood][key] = snappedf(value, 0.001)
	_changed()


func _show_form() -> void:
	_filling = true
	for key: String in _sliders:
		if _sliders[key] is ColorPickerButton:
			_sliders[key].color = Color.html(form[key])
		else:
			_sliders[key].value = form[key]
	_filling = false


func _changed() -> void:
	_unsaved = 0.8
	_said.text = "Guardando…"


func _save() -> void:
	if not _keep:
		return
	var changed := {}
	for group: Array in FEATURES.values():
		for one: Array in group:
			if form[one[0]] is String and form[one[0]] != one[4] or form[one[0]] is float and not is_equal_approx(form[one[0]], one[4]):
				changed[one[0]] = form[one[0]]
	var moods := {}
	for id: String in Face.POSES:
		if she.visage.poses[id] != Face.POSES[id]:
			moods[id] = she.visage.poses[id]
	var file := FileAccess.open(Face.SAVED, FileAccess.WRITE)
	if file == null:
		_said.text = "Não consegui guardar."
		return
	file.store_string(JSON.stringify({"versao": 1, "forma": changed, "expressoes": moods}, "\t") + "\n")
	_said.text = "Guardado."


func _remember() -> void:
	past.append({"forma": form.duplicate(), "expressoes": she.visage.poses.duplicate(true)})
	if past.size() > 100:
		past.pop_front()


func _undo() -> void:
	if not past.is_empty():
		_restore(past.pop_back())


func _reset() -> void:
	_remember()
	var first := {}
	for group: Array in FEATURES.values():
		for one: Array in group:
			first[one[0]] = one[4]
	_restore({"forma": first, "expressoes": Face.POSES.duplicate(true)})


func _restore(state: Dictionary) -> void:
	form = state.forma
	she.visage.sculpt(state)
	_show_form()
	_choose(mood)
	_changed()


func _hair() -> void:
	_pinned = not _pinned
	she.wear("corte", "ninguem" if _pinned else "vale")


func _drag(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		turn = wrapf(turn + event.relative.x * 0.008, -PI, PI)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			away = maxf(1.1, away - 0.12)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			away = minf(4.0, away + 0.12)
		_frame()


## Every expression on one sheet, to compare with hers.
func _all_moods() -> void:
	root.size = Vector2i(500, 500)
	root.content_scale_size = Vector2i(500, 500)
	camera.position = Vector3(0, 1.60, 2.2)
	camera.fov = 11.5
	she.visage.restless = false
	var sheet := Image.create(2500, 1500, false, Image.FORMAT_RGB8)
	var i := 0
	for id: String in MOODS:
		she.expression(id)
		she.rotation.y = 0.0 if id == "neutral" else -0.25
		for k in 90:
			she.animate(0, 1 / 60.0)
			if k % 3 == 0:
				await physics_frame
		await process_frame
		await process_frame
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(0, 0, 500, 500), Vector2i(i % 5 * 500, i / 5 * 500))
		i += 1
	sheet.save_png("res://build/expressoes.png")
	quit()
