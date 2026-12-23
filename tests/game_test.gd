extends SceneTree
## Mission 1 played with the keyboard, saved, and read back with -- --read.

const State = preload("res://scripts/persistence/world_state.gd")
const PATH := "user://test-vale.json"

var game: Node
var failures := 0


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", detail)


func _initialize() -> void:
	run.call_deferred()


func shot(id: String) -> void:
	if "--shots" in OS.get_cmdline_user_args():
		for frame in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/" + id + ".png")


func walk(key: Key, axis: String, target: float) -> void:
	game.resume()
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	Input.parse_input_event(event)
	for tick in 550:
		await physics_frame
		if absf(game.body.position[axis] - target) < 0.1:
			break
	event.pressed = false
	Input.parse_input_event(event)
	check(absf(game.body.position[axis] - target) < 0.2, "walk " + str(game.body.position))


## Picks options of the open conversation by the start of their text,
## then closes the dialogue card.
func drive(picks: Array) -> void:
	for words: String in picks:
		var options: Array = game.duel.options(game.state)
		var index := -1
		for i in options.size():
			if options[i].text.begins_with(words):
				index = i
		check(index >= 0, "option " + words + " " + str(options))
		if index < 0:
			return
		game.duel.choose(game.state, index)
	game.eyrie.beat_lines = []
	game.eyrie.beat_options = []
	game.resume()


func run() -> void:
	if "--read" in OS.get_cmdline_user_args():
		var saved := State.read(PATH)
		check(saved == JSON.parse_string(FileAccess.get_file_as_string(PATH + ".expected")), "reopen")
		print("Reopen failures ", failures)
		quit(failures)
		return
	game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	root.add_child(game)
	await physics_frame
	await shot("menu")
	game.start()
	await shot("dream")
	game.resume()
	await physics_frame
	await shot("walk")
	game.set_process_input(false)
	game.view.yaw = 0
	var w := InputEventKey.new()
	w.keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	for tick in 470:
		await physics_frame
		if game.eyrie.nearest() == "Mindinho":
			break
	w.pressed = false
	Input.parse_input_event(w)
	check(game.eyrie.nearest() == "Mindinho", "walk north " + str(game.body.position))
	game.eyrie.timing = false
	game.eyrie.interact("Mindinho")
	await shot("duel")
	if "--shots" in OS.get_cmdline_user_args():
		game.eyrie.beat_lines = []
		game.eyrie.advance()
		await shot("choice")
	for words: String in ["As duas coisas", "Quero salvar o Theon"]:
		var index: int = game.duel.options(game.state).map(func(o): return o.text.begins_with(words)).find(true)
		game.eyrie.play(game.duel.choose(game.state, index))
	game.eyrie.beat_lines = []
	game.eyrie.advance()
	check(game.eyrie.beat_options.size() == 4, "Verdade em quatro tons")
	game.eyrie.pick(0)
	await shot("hero")
	await create_timer(1.6).timeout
	check(game.state.duel.exposicao == 100 and game.state.result == "recusa", "refusal")
	if "--shots" not in OS.get_cmdline_user_args():
		await walk(KEY_S, "z", 0)
		await walk(KEY_D, "x", 8)
		game.eyrie.interact(game.eyrie.nearest())
		check(game.state.ouviu_corredor, "moon door")
		await walk(KEY_A, "x", -8)
		check(game.eyrie.nearest() == "Yohn Royce", "Royce")
	game.eyrie.interact("Yohn Royce")
	await shot("royce")
	drive(["Fui a luva"])
	check(game.state.royce, "Royce apoia")
	if "--shots" not in OS.get_cmdline_user_args():
		await walk(KEY_D, "x", 0)
		await walk(KEY_W, "z", -11)
	game.eyrie.interact("Mindinho")
	drive(["Amanhã, no conselho"])
	check(game.state.result == "plena" and game.state.royce_escolta, "second duel")
	if "--shots" not in OS.get_cmdline_user_args():
		await walk(KEY_S, "z", 14)
		check(game.eyrie.nearest() == "Portões da Lua", "gate")
	game.eyrie.interact("Portões da Lua")
	game.eyrie.standard(["Mya"])
	game.eyrie.leave(["Mya"], true)
	check(game.eyrie.companions.size() == 2, "Mya e os homens de Royce em cena")
	if "--shots" in OS.get_cmdline_user_args():
		for tick in 135:
			await process_frame
		await shot("escort")
	game.menu()
	game.reload_game()
	var data: Dictionary = game.state
	check(data.departed and "Royce" in data.escort and "Mya" in data.escort and not data.lothor_na_escolta, "watch")
	check(State.save(data, PATH) and State.save(data, PATH), "save twice")
	var expected := FileAccess.open(PATH + ".expected", FileAccess.WRITE)
	expected.store_string(JSON.stringify(data, "", true, true))
	expected.close()
	check(State.read(PATH) == JSON.parse_string(JSON.stringify(data, "", true, true)), "roundtrip")
	game.start()
	game.duel.open(game.state, "duelo")
	drive(["Quero que você termine", "Você quer o Norte", "Roose Bolton tem o castelo", "Um Vale que me obedeça",
		"O Vale precisa", "Roose Bolton traiu", "Porque um emissário", "Seis anos", "Vou contar tudo"])
	check(game.state.result == "plena" and game.state.reports, "reports")
	check(State.depart(game.state, ["Mya", "Royce"], true) and not game.state.lothor_na_escolta, "free")
	game.start()
	game.duel.open(game.state, "duelo")
	drive(["As duas coisas", "Quero salvar o Theon", "Ele é o último filho"])
	check(game.state.result == "recusa", "truth refused")
	check(State.depart(game.state, ["Mya"], true) and game.state.escort.is_empty() and not game.state.banner, "escape")
	game.eyrie.ending()
	check(game.eyrie.companions.is_empty(), "Fuga solitária após carregar escolta")
	if "--shots" in OS.get_cmdline_user_args():
		for tick in 130:
			await process_frame
	await shot("escape")
	game.menu()
	# Texts of the second book: every place holds known texts, and every page
	# of the longest fits the screen at the larger type size.
	game.ui.font_size = 24
	for place: String in game.eyrie.places:
		for id: String in game.eyrie.places[place].texts:
			check(id in game.reader.texts and game.reader.texts[id].text != "" or id == "D0", "Texto " + id)
	game.state = State.fresh()
	game.eyrie.interact("Caderno azul")
	check(game.state.lidos == ["D0", "D8", "D9", "D11", "D13", "D14"], "Caderno")
	game.state.lidos = []
	game.eyrie.interact("Baú")
	drive(["Você confiou"])
	game.eyrie.finish_talk()
	check("B9" in game.state.lidos and game.state.carta, "Baú com o conto dos nós")
	for id: String in game.reader.texts:
		for part in game.reader.pages(id).size():
			game.reader.show(id, part, game.resume)
			await process_frame
			await process_frame
			check(Rect2(0, 0, 1280, 720).encloses(game.ui.card.get_global_rect()), "Página fora da tela " + id + " " + str(part))
	game.ui.font_size = 20
	if "--shots" in OS.get_cmdline_user_args():
		game.reader.show("B3", 0, game.resume)
		await shot("texto")
	for id in ["miguel", "jon", "harry", "mindinho", "ramsay", "theon", "robin"]:
		check(not State.can_romance({"id": id, "is_minor": true, "age": 18}, true), id)
		check(State.can_romance({"id": id, "is_minor": false, "age": 18}, true) == (id in ["miguel", "jon", "harry"]), id)
	print("Integration failures ", failures)
	game.queue_free()
	for tick in 4:
		await process_frame
	quit(failures)
