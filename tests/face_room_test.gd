extends SceneTree
## The face room inside the game: every control changes her and can be undone,
## the mouse reaches them, odd files do no harm, and each journey keeps its own
## face. Run again with -- --read: a second process must find the same faces.

const Features = preload("res://scripts/characters/features.gd")
const Face = preload("res://scripts/characters/face.gd")
const ONE := "user://partidas/1.json"
const TWO := "user://partidas/2.json"

var failures := 0
var game: Node3D


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", context)


func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if "--read" in OS.get_cmdline_user_args():
		await reopened()
	else:
		odd_files()
		await controls()
		await journeys()
	game.free()
	print("ateliê: ", failures, " falhas")
	quit(1 if failures else 0)


func painted(actor: Node3D, key: String) -> Variant:
	return actor.visage._paint.get_shader_parameter(key)


## Broken or tampered files must give a plain face, never an error.
func odd_files() -> void:
	var empty := Features.clean(null)
	for odd: Variant in [7, [], {}, {"forma": 3, "expressoes": []}, {"forma": {"eye_size": "x", "iris": 4, "nada": 1.0, "brow_dye": "zzz"}},
			{"expressoes": {"triste": 5, "inventada": {"inner": 1}}}, {"forma": {"eye_size": NAN, "nose_out": INF}}]:
		check(Features.clean(odd) == empty, "rosto estranho " + str(odd))
	var far := Features.clean({"forma": {"face_wide": 90, "iris": "2e8b3c"}, "expressoes": {"triste": {"inner": -500}}})
	check(far.forma.face_wide == 0.08 and far.forma.iris == "2e8b3c" and far.expressoes.triste.inner == -9.0, "limites")
	check(Features.clean(Features.official()) == Features.official(), "rosto oficial dentro dos limites")
	for region: String in Features.STYLES:
		for style: String in Features.STYLES[region]:
			var form := Features.styled(Features.plain(), region, style)
			check(Features.STYLES[region][style].keys().all(func(key: String) -> bool: return key in form), "traço que não existe em " + style)
			var kept: Dictionary = Features.clean({"forma": form}).forma
			check(form.keys().all(func(key: String) -> bool: return kept.get(key, Features.plain()[key]) == form[key]), "estilo fora dos limites: " + style)
			check(Features.style_of(form, region) == style, "estilo repetido: " + style)
	for id: String in Face.POSES:
		var same := Features.clean({"expressoes": {id: Face.POSES[id]}})
		check(same.expressoes.is_empty(), "expressão de fábrica fora dos limites: " + id)


## Every slider, colour, feeling and button, from the title page.
func controls() -> void:
	game.create()
	await physics_frame
	var room: CanvasLayer = game.face_room
	var start: Dictionary = room.result()
	check(start == Features.official(), "abre com o rosto oficial")
	for key: String in room._sliders:
		var item: Control = room._sliders[key]
		if item is ColorPickerButton:
			item.color_changed.emit(Color("2e8b3c"))
			check(room.she.visage.colour(key) == Color("2e8b3c"), "cor sem efeito " + key)
		else:
			for end: float in [item.min_value, item.max_value]:
				item.value = end
				check(is_equal_approx(painted(room.she, key), end), "sem efeito " + key)
				room.undo()
				check(room.result() == start, "desfazer " + key)
			continue
		room.undo()
		check(room.result() == start, "desfazer " + key)
	check(room._sliders.size() + room._moves.size() == 80, "quantidade de controles")
	for id: String in Features.MOODS:
		room._buttons[id].pressed.emit()
		check(room.she.feeling == id, "expressão " + id)
		for key: String in room._moves:
			var item: HSlider = room._moves[key]
			var goal: float = item.min_value if item.value > (item.min_value + item.max_value) / 2 else item.max_value
			item.value = goal
			check(is_equal_approx(room.result().expressoes[id][key], snappedf(goal, 0.001)), "%s sem efeito em %s" % [key, id])
			room.undo()
			check(room.result() == start and room.mood == id, "desfazer %s em %s" % [key, id])
	room.choose("feliz")
	room._strength.value = 0.4
	check(absf(room.she.visage.strength - 0.4) < 0.01, "intensidade")
	room._second.item_selected.emit(6)
	check(room.she.visage.also == Features.MOODS.keys()[6] and room.she.visage.also_strength == 0.5, "misturar")
	room._amount.value = 0.9
	check(is_equal_approx(room.she.visage.also_strength, 0.9), "quanto da outra")
	room._second.item_selected.emit(0)
	check(room.she.visage.also == "", "parar de misturar")
	check(room.result() == start, "experimentar não altera o rosto")
	await buttons(room, start)
	await styles(room, start)
	await holding(room, start)
	room._sliders.eye_size.value = 1.1
	room.cancel()
	await process_frame
	await process_frame
	check(not is_instance_valid(room) and not game.playing, "Menu desiste do novo jogo")
	var last: Dictionary = Features.read(Features.LAST)
	check(last and is_equal_approx(last.forma.eye_size, 1.1), "sair guarda o que acabou de mudar")


## Each ready-made shape by its button, then colours and chance.
func styles(room: CanvasLayer, start: Dictionary) -> void:
	for region: String in room._styles:
		check(room._styles[region].size() == 9, "estilos de " + region)
		for style: String in room._styles[region]:
			var others: Dictionary = room.form.duplicate()
			room._styles[region][style].pressed.emit()
			check(style == "Original" or Features.style_of(room.form, region) == style, "estilo " + style)
			for title: String in Features.FEATURES:
				for one: Array in Features.FEATURES[title]:
					if title != region or one[2] == null:
						check(room.form[one[0]] == others[one[0]], "%s mexe em %s" % [style, one[0]])
					elif one[2] != null:
						check(is_equal_approx(painted(room.she, one[0]), room.form[one[0]]) and absf(room._sliders[one[0]].value - room.form[one[0]]) <= room._sliders[one[0]].step, "barra de " + one[0])
			room.undo()
			check(room.result() == start, "desfazer estilo " + style)
	room.shuffle()
	for region: String in Features.STYLES:
		check(Features.style_of(room.form, region) != "", "sortear " + region)
	room.undo()
	check(room.result() == start, "desfazer sorteio")
	room._tabs.current_tab = 1
	await process_frame
	var scroll: ScrollContainer = room._tabs.get_current_tab_control()
	scroll.scroll_vertical = 9999
	await process_frame
	await process_frame
	var swatch: ColorRect = room._sliders.iris.get_parent().get_child(4)
	await click(swatch)
	check(room.form.iris == Features.COLOURS.iris[2] and painted(room.she, "iris") == swatch.color, "amostra de cor")
	room.undo()
	room._tabs.current_tab = 0


## Taking hold of the face itself, from the front and from the side.
func holding(room: CanvasLayer, start: Dictionary) -> void:
	room.set_physics_process(false)
	for side: float in [0.0, 1.5]:
		room.turn = side
		room.she.rotation.y = side
		await process_frame
		var found := {}
		for id: Array in room._holds:
			var at: Vector2 = room.camera.unproject_position(room.she.head.global_transform * room._holds[id])
			var under: Array = room.hold_at(at)
			if under != id:
				continue
			found[id[0][0]] = true
			await drag(at, at + Vector2(14, -14))
			check(room.result() != start, "arrastar " + id[0][0])
			check(room._tabs.get_current_tab_control().name == Features.PAGE_OF.get(id[0][0], id[0][0]), "página de " + id[0][0])
			room.undo()
			check(room.result() == start, "desfazer arrasto de %s %s" % [id[0][0], room._past.size()])
		check(found.size() == Features.HANDLES.size(), "pontos do rosto %s: %s" % [side, found.keys()])
	room.turn = 0.0
	room.she.rotation.y = 0.0
	await drag(Vector2(60, 300), Vector2(160, 300))
	check(room.turn > 0.5 and room.result() == start, "fora do rosto o mouse gira a cabeça")
	var eye: Vector2 = Vector2.INF
	room.she.rotation.y = 1.5
	room.turn = 1.5
	await process_frame
	for id: Array in room._holds:
		if id[0][0] == "Olhos" and id[1] < 0:
			eye = room.camera.unproject_position(room.she.head.global_transform * room._holds[id])
	await drag(eye, eye - Vector2(20, 0))
	check(room.form.eye_deep > 0.5, "de perfil, empurrar o olho para dentro o aprofunda")
	room.undo()
	await drag(eye, eye - Vector2(700, 0))
	check(room.form.eye_deep == 12.0 and "limite" in room._grip.text, "aviso de limite")
	room.undo()
	check(room.result() == start, "desfazer profundidade")
	room.set_physics_process(true)


## Holds and pulls the face with the mouse, from the front and from the side.
func drag(from: Vector2, to: Vector2) -> void:
	for step: Array in [[from, true], [to, true], [to, false]]:
		if step[0] == to and step[1]:
			var move := InputEventMouseMotion.new()
			move.position = to
			move.global_position = to
			move.relative = to - from
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(move, true)
		else:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if step[1] else 0
			event.pressed = step[1]
			event.position = step[0]
			event.global_position = step[0]
			root.push_input(event, true)
		await process_frame


## With the mouse, as a player would.
func buttons(room: CanvasLayer, start: Dictionary) -> void:
	var named := {}
	for item: Button in room.find_children("*", "Button", true, false):
		named[item.text] = item
	await click(named["De perfil"])
	check(is_equal_approx(room.turn, 1.5), "De perfil")
	await click(named["Três quartos"])
	check(is_equal_approx(room.turn, 0.62), "Três quartos")
	await click(named["De frente"])
	check(room.turn == 0.0, "De frente")
	await click(named["Piscar"])
	check(not room.she.visage.restless, "Piscar")
	await click(named["Prender o cabelo"])
	check(room._pinned and room.result() == start, "Prender o cabelo")
	await click(named["Prender o cabelo"])
	check(not room._pinned, "Soltar o cabelo")
	var slider: HSlider = room._sliders.face_wide
	await click(slider, 0.95)
	check(slider.value > 0.06 and is_equal_approx(painted(room.she, "face_wide"), slider.value), "barra com o mouse")
	await click(named["Original"])
	check(room.result() == Features.official(), "Original")
	await click(named["Desfazer"])
	check(is_equal_approx(room.form.face_wide, slider.value) and slider.value > 0.06, "Desfazer volta do original")
	await click(named["Desfazer"])
	check(room.result() == start, "Desfazer com o mouse")


func click(item: Control, across: float = 0.5) -> void:
	var box := item.get_global_rect()
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		event.position = box.position + box.size * Vector2(across, 0.5)
		event.global_position = event.position
		root.push_input(event, true)
		await process_frame


## Two journeys, each with a face of its own.
func journeys() -> void:
	DirAccess.make_dir_recursive_absolute("user://partidas")
	game.create()
	await physics_frame
	check(game.face_room.result() == Features.official(), "novo jogo abre com o rosto oficial")
	game.face_room.bring_last()
	check(is_equal_approx(game.face_room.form.eye_size, 1.1), "Meu último rosto")
	check(not game.playing, "a história espera")
	game.face_room.leave()
	await process_frame
	check(game.playing and game.eyrie.dreaming and game.body.worn[1] == game.FIRST_HAIR, "Começar abre a história")
	check(is_equal_approx(painted(game.hero, "eye_size"), 1.1), "a história começa com o rosto escolhido")
	game.resume()
	game.save_path = ONE
	game.pause_game()
	game.save_game()
	var before := FileAccess.get_file_as_string(ONE)
	game.body.position.x = 2.0
	game.open_wardrobe()
	await physics_frame
	game.dressing.face_wanted.emit()
	await physics_frame
	game.face_room._sliders.iris.color_changed.emit(Color("2e8b3c"))
	game.face_room.choose("triste")
	game.face_room._moves.inner.value = 2.0
	game.face_room.leave()
	check(painted(game.dressing.look, "iris") == Color("2e8b3c"), "espelho do guarda-roupa acompanha")
	check(painted(game.hero, "iris") == Color("2e8b3c"), "a personagem do jogo acompanha")
	check(is_equal_approx(game.hero.visage.poses.triste.inner, 1.955) or absf(game.hero.visage.poses.triste.inner - 2.0) < 0.1, "a expressão acompanha")
	var kept: Dictionary = game.State.read(ONE)
	check(kept.get("rosto", {}).get("forma", {}).get("iris") == "2e8b3c", "guardado sem salvar a partida")
	check(game.State.read(ONE).pos == JSON.parse_string(before).pos, "a posição guardada não muda")
	kept.rosto = JSON.parse_string(before).rosto
	check(JSON.stringify(kept, "", true, true) == JSON.stringify(JSON.parse_string(before), "", true, true), "só o rosto muda no arquivo")
	game.dressing.leave()
	await process_frame
	# A second journey, from a save of before there were faces.
	var old: Dictionary = game.State.fresh()
	check(game.State.save(old, TWO), "partida antiga")
	game.save_path = TWO
	game.reload_game()
	check(game.body.face(game.state) == Features.official() and painted(game.hero, "iris") != Color("2e8b3c"), "partida antiga com o rosto oficial")
	game.open_face_room()
	await physics_frame
	game.face_room._sliders.nose_lift.value = -6.0
	game.face_room.leave()
	await process_frame
	game.save_path = ONE
	game.reload_game()
	check(painted(game.hero, "iris") == Color("2e8b3c") and painted(game.hero, "nose_lift") != -6.0, "cada partida com o seu rosto")
	game.menu()
	check(game.library.archive(TWO) and game.library.recover(TWO), "lixeira")


## The same two journeys in another process.
func reopened() -> void:
	for row: Array in [[ONE, "iris", Color("2e8b3c")], [TWO, "nose_lift", -6.0]]:
		game.save_path = row[0]
		game.reload_game()
		await process_frame
		check(painted(game.hero, row[1]) == row[2], "reabrir " + row[0])
	game.save_path = ONE
	game.reload_game()
	check(absf(game.hero.visage.poses.triste.inner - 2.0) < 0.1, "reabrir a expressão")
	check(is_equal_approx(painted(game.hero, "eye_size"), 1.1), "reabrir os olhos")
