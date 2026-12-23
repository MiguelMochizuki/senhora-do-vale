extends SceneTree
## Keys, buttons and the pages that change them. A pretended controller plays:
## it walks, answers, opens the rooms and solves the four memories.
## With --shots and a window, pictures go to build/controles_*.png.

const Controls = preload("res://scripts/core/controls.gd")
const ControlsPage = preload("res://scripts/ui/controls_page.gd")
const Memory = preload("res://scripts/missions/winterfell/memory.gd")

var failures := 0
var game: Node3D


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FALHA: ", what)


func send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	send(event)


func button(index: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	event.pressed = down
	send(event)


func tilt(axis: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	send(event)


func wait(frames: int = 3) -> void:
	for i in frames:
		await physics_frame
		await process_frame


func tap(code: Key) -> void:
	key(code, true)
	await wait()
	key(code, false)
	await wait()


func push(index: JoyButton) -> void:
	button(index, true)
	await wait()
	button(index, false)
	await wait()


func snap(id: String) -> void:
	if "--shots" in OS.get_cmdline_user_args():
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/controles_%s.png" % id)


## No two actions that can meet share a key, and none is without one.
func sound(when: String) -> void:
	for table: Dictionary in [Controls.keys, Controls.pads]:
		for action: String in Controls.ACTIONS:
			check(Controls._rival(table, action, table[action]) == "", when +": tecla repetida em " + action)
			check(table[action] != "" or Controls.STICK.has(action), when +": sem tecla " + action)


## Only controls.gd may name a key.
func strays(folder: String) -> void:
	for inner in DirAccess.get_directories_at(folder):
		strays(folder + "/" + inner)
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd") and file not in ["controls.gd", "panel.gd"]:
			check("KEY_" not in FileAccess.get_file_as_string(folder + "/" + file), "Tecla fixa em " + file)


## Trades, reserved keys and what is kept on disk.
func table() -> void:
	sound("original")
	check(Controls.bind("map", "key:%d" % KEY_E, false) == "interact", "Troca não avisou")
	check(Controls.keys.interact == "key:%d" % KEY_M and Controls.keys.strike == "key:%d" % KEY_E, "Troca do mapa")
	sound("mapa em E")
	Controls.reset()
	Controls.bind("run", "key:%d" % KEY_E, false)
	sound("correr em E")
	check(Controls.keys.interact == "key:%d" % KEY_SHIFT, "Correr em E")
	Controls.reset()
	# Every action on every other's key: always a whole table.
	for pad: bool in [false, true]:
		for action: String in Controls.ACTIONS:
			for other: String in Controls.ACTIONS:
				Controls.bind(action, (Controls.pads if pad else Controls.keys)[other], pad)
			sound("rodízio de " + action)
	Controls.reset()
	Controls.bind("run", "mouse:2", false)
	check(Input.is_action_pressed("guard") == false and InputMap.action_get_events("guard").size() == 2, "Botão direito em dois lugares")
	Controls.reset()
	check(Controls.bind("run", "key:%d" % KEY_ENTER, false) == "" and Controls.keys.run == "key:%d" % KEY_SHIFT, "Enter não pode")
	# Written, forgotten and read again; a broken file gives the original.
	Controls.bind("interact", "key:%d" % KEY_G, false)
	Controls.bind("jump", "pad:10", true)
	var file := ConfigFile.new()
	Controls.write(file)
	Controls.reset()
	Controls.read(file)
	check(Controls.keys.interact == "key:%d" % KEY_G and Controls.pads.jump == "pad:10", "Não ficou guardado")
	file.set_value("keys", "run", "key:%d" % KEY_G)
	file.set_value("pad", "map", 7)
	Controls.read(file)
	check(Controls.keys.run == "key:%d" % KEY_SHIFT and Controls.pads.map == "pad:4", "Arquivo estragado")
	Controls.reset()


## The world by controller: walking, pausing, jumping.
func play() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await wait()
	game.start()
	game.resume()
	await wait(10)
	check("WASD   Andar" in game.ui.hud.text, "Dica do teclado: " + game.ui.hud.text)
	# The controller: hints change, half a push walks slower.
	tilt(JOY_AXIS_LEFT_Y, 0.6)
	await wait(12)
	check("Alavanca esquerda   Andar" in game.ui.hud.text and "{" not in game.ui.hud.text, "Dica do controle: " + game.ui.hud.text)
	var slow: float = Vector2(game.body.velocity.x, game.body.velocity.z).length()
	tilt(JOY_AXIS_LEFT_Y, 1.0)
	await wait(6)
	var full: float = Vector2(game.body.velocity.x, game.body.velocity.z).length()
	check(slow > 0.3 and slow < 3.0 and absf(full - 3.4) < 0.1, "Passo pela alavanca %.2f %.2f" % [slow, full])
	tilt(JOY_AXIS_LEFT_Y, 0.0)
	await snap("jogo")
	await push(JOY_BUTTON_START)
	check(game.ui.card.visible, "Menu não pausou")
	await snap("pausa")
	# A picks "Retomar" and must not make her jump.
	await push(JOY_BUTTON_A)
	check(not game.ui.card.visible, "A não escolheu")
	check(game.body.velocity.y < 1, "Pulou ao fechar a página")
	# Nor does a key still down when a page closes.
	game.pause_game()
	key(KEY_SPACE, true)
	game.resume()
	await wait(4)
	check(game.body.velocity.y < 1, "Pulou com a tecla de antes")
	key(KEY_SPACE, false)
	await wait()
	button(JOY_BUTTON_A, true)
	await wait(2)
	check(game.body.velocity.y > 1, "A não pula")
	button(JOY_BUTTON_A, false)
	await wait(50)
	# Esc opens the pause and closes it; B too.
	await tap(KEY_ESCAPE)
	check(game.ui.card.visible, "Esc não pausou")
	await tap(KEY_ESCAPE)
	check(not game.ui.card.visible, "Esc não voltou")
	await push(JOY_BUTTON_START)
	await push(JOY_BUTTON_B)
	check(not game.ui.card.visible, "B não voltou")


## The controls page, then the wardrobe and the face room without a mouse.
func pages() -> void:
	game.pause_game()
	game.settings.page()
	await wait()
	await snap("configuracoes")
	game.settings.open_controls()
	await wait()
	var page: CanvasLayer = game.get_children().filter(func(one: Node) -> bool: return one is ControlsPage)[0]
	await tap(KEY_DOWN)
	check(page.is_ancestor_of(root.gui_get_focus_owner()), "O foco escapou da página de controles")
	page.ask("interact", false)
	await tap(KEY_G)
	check(Controls.keys.interact == "key:%d" % KEY_G and "Interagir agora é G" in page.said.text, "Página: " + page.said.text)
	page.ask("map", true)
	await push(JOY_BUTTON_Y)
	check(Controls.pads.map == "pad:3" and Controls.pads.mount == "pad:4", "Página: " + page.said.text)
	page.ask("run", false)
	await tap(KEY_ESCAPE)
	check(page.waiting.is_empty() and Controls.keys.run == "key:%d" % KEY_SHIFT and not page.is_queued_for_deletion(), "Esc não cancelou")
	await snap("pagina")
	var prefs := ConfigFile.new()
	check(prefs.load(game.settings.FILE) == OK and prefs.get_value("keys", "interact", "") == "key:%d" % KEY_G, "Não gravou")
	await tap(KEY_ESCAPE)
	check(not is_instance_valid(page), "Esc não fechou os controles")
	game.resume()
	await wait()
	# The new key works, the old one does not, and the hint tells.
	await tap(KEY_M)
	check(game.ui.card.visible, "Mapa não abriu")
	game.resume()
	check(InputMap.event_is_action(_key(KEY_G), "interact") and not InputMap.event_is_action(_key(KEY_E), "interact"), "A tecla antiga ainda interage")
	check(Controls.text("{interact}") == "G", "Dica da tecla nova")
	Controls.reset()
	# The rooms, by controller.
	game.pause_game()
	game.open_wardrobe()
	await wait()
	await push(JOY_BUTTON_DPAD_DOWN)
	check(game.dressing.is_ancestor_of(root.gui_get_focus_owner()), "O foco escapou do guarda-roupa")
	await push(JOY_BUTTON_A)
	check(game.dressing.dress != "costume", "A não escolheu o vestido")
	await snap("guarda")
	game.open_face_room()
	await wait()
	var tab: int = game.face_room._tabs.current_tab
	await push(JOY_BUTTON_RIGHT_SHOULDER)
	check(game.face_room._tabs.current_tab == tab + 1, "RB não troca de aba")
	for i in 3:
		await push(JOY_BUTTON_DPAD_DOWN)
	check(game.face_room.is_ancestor_of(root.gui_get_focus_owner()), "O foco escapou do ateliê")
	await snap("atelie")
	await push(JOY_BUTTON_B)
	check(not is_instance_valid(game.face_room) and is_instance_valid(game.dressing), "B não fechou só o ateliê")
	await push(JOY_BUTTON_DPAD_DOWN)
	check(root.gui_get_focus_owner() != null and game.dressing.is_ancestor_of(root.gui_get_focus_owner()), "O foco não voltou ao guarda-roupa")
	await push(JOY_BUTTON_B)
	check(not is_instance_valid(game.dressing) and game.ui.card.visible, "B não fechou o guarda-roupa")
	game.queue_free()
	await wait()


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	return event


## Each memory solved with buttons alone.
func memories() -> void:
	for id: String in Memory.TITLES:
		var outcome := []
		var scene := Memory.new()
		root.add_child(scene)
		scene.begin(id, func(ok: bool) -> void: outcome.append(ok))
		await wait()
		match id:
			"arco":
				scene.phase = PI / 2 - 0.1
				await push(JOY_BUTTON_A)
			"torta":
				tilt(JOY_AXIS_LEFT_X, 1.0)
				for i in 400:
					await process_frame
					if scene.cut > 660:
						break
				tilt(JOY_AXIS_LEFT_X, 0.0)
				await push(JOY_BUTTON_A)
			"robb":
				for steps in [1, 3, 1]:
					for i in steps:
						await push(JOY_BUTTON_DPAD_RIGHT)
					if steps == 3:
						await snap("robb")
					await push(JOY_BUTTON_A)
					if steps == 1 and scene.chosen == 0:
						continue
			"portao":
				await push(JOY_BUTTON_DPAD_UP)
				for way: JoyButton in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
					await push(way)
				# One long push of the stick is one step.
				for value in [0.6, 0.8, 1.0, 0.0, 0.7, 1.0, 0.0, 1.0, 0.0, 1.0]:
					tilt(JOY_AXIS_LEFT_X, value)
					await wait(1)
				tilt(JOY_AXIS_LEFT_X, 0.0)
		for i in 90:
			await process_frame
			if outcome:
				break
		check(outcome == [true], "Lembrança pelo controle: " + id)
		if is_instance_valid(scene):
			print(id, " cut ", scene.cut, " seats ", scene.seats, " rider ", scene.rider, " steps ", scene.steps, " failed ", scene.failed)
			scene.free()


func run() -> void:
	root.size = Vector2i(1280, 720)
	strays("res://scripts")
	table()
	await play()
	await pages()
	await memories()
	print("Controles: %d falhas" % failures)
	quit(failures)
