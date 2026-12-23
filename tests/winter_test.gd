extends SceneTree
## Mission 3's graph against the book, and each way out of it.

const State = preload("res://scripts/persistence/world_state.gd")
const Story = preload("res://scripts/missions/winterfell/winter_story.gd")
const PATH := "user://winter_test.json"

var game: Node
var failures := 0
var shots := false
var lines := {}
var visited := {}
var branches := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok:
		printerr("FAIL " + why)
		failures += 1


func validate(items: Array, prefix: String) -> void:
	for item: Variant in items:
		if item is Dictionary:
			for branch: Array in item.values():
				branches += 1
				validate(branch, prefix)
		elif not item is String:
			var id := "%s-%03d" % [prefix, int(item)]
			check(lines.has(id), id)
			visited[id] = true


func pick(text: String) -> bool:
	for button in game.ui.box.get_children():
		if button is Button and button.text == text:
			button.pressed.emit()
			return true
	check(false, "Botão " + text)
	return false


func through(answers: Array = []) -> void:
	for step in 55:
		if not game.ui.card.visible or game.state.winter.exit:
			return
		var opts: Dictionary = game.mission.story.choices
		if opts.size():
			if not pick(answers.pop_front() if answers else opts.keys()[0]):
				return
		elif game.ui.box.get_children().any(func(node: Node) -> bool: return node is Button and node.text == "Dormir"):
			pick("Dormir")
		elif not pick("Continuar"):
			return
	check(false, "Diálogo sem fim")


func shot(label: String) -> void:
	if shots:
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/" + label + ".png")


## Stands at a place, without the walk, and acts there.
func at(label: String, action: String) -> void:
	var level: Node = game.mission
	level.watch = false
	if level.room and level.room.kind != label:
		game.body.position = level.Room.SITE + Vector3(0, 0, level.Room.DOOR)
		level.command("interact")
		check(not level.room, "Porta de saída")
	if not level.room:
		game.body.position = level.SPOTS[label] + Vector3(0, 0, 1.35)
		level.command("interact")
	if label in level.Room.ALL:
		check(level.room != null and level.room.kind == label, "Entrar em " + label)
		game.body.position = level.Room.SITE + level.Room.HEART + Vector3(0, 0, 1.35)
		level.command("interact")
	pick(action)


func run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	game.save_path = PATH
	root.add_child(game)
	game.set_process_input(false)
	game.eyrie.timing = false
	lines = game.duel.book.lines
	var story := Story.new()
	for row: Array in story.graph.values():
		validate(row.slice(1), row[0])
	print("Livro | ", visited.size(), " IDs, ", branches, " opções")
	await physics_frame
	game.playing = true
	game.state.result = "vigiada"
	game.state["luva_arqueira"] = true
	game.eyrie.leave(["Mya"], true)
	check(pick("Seguir viagem"), "estrada")
	game.enter("winter")
	await physics_frame
	check(game.state.winter.eyes == 1, "corvo")
	await shot("norte")
	for place in game.mission.READINGS:
		var page: String = game.mission.READINGS[place]
		at(place, "Ler   •   " + game.reader.texts[page].title)
		check(page in game.state.lidos, "Livro " + page)
		game.mission.resume()
	at("Grande Salão", "A taça")
	pick("Continuar")
	await shot("roose")
	through(["Derrubar a taça"])
	at("Grande Salão", "Uma aliança")
	through()
	at("Galeria", "A maçã")
	through()
	check(game.state.winter.stage == "canil", "acesso")
	game.state.winter["eyes"] = 3
	at("Canil", "Falar com o menino")
	through()
	check(game.state.winter.dogs == 1, "acesso sob vigilância")
	at("Canil", "A cadela velha")
	pick("Continuar")
	pick("Continuar")
	await shot("theon")
	through(["Perguntar pela cadela", "Deixar a luva de arqueira"])
	var saved := State.read(PATH)
	check(saved.winter.name == 37, "luva")
	game.menu()
	game.reload_game()
	check(game.state.winter == saved.winter, "carregar no Norte")
	game.mission.w["eyes"] = 4
	game.mission.suspicion()
	through()
	check(game.state.winter.stage == "pedra", "captura")
	at("Quarto das crianças", "Terceira pedra")
	through()
	check(game.state.winter.stage == "cozinha" and game.state.winter.eyes == 2, "fuga da prisão")
	await cross_passage("pedra")
	game.mission.recall("arco")
	await shot("arco")
	game.mission.mini.finish(true)
	through()
	at("Cozinha", "O pão")
	through(["Partilhar o pão"])
	at("Bosque Sagrado", "A árvore-coração")
	through()
	check(game.state.winter.stage == "escolha" and game.state.winter.name >= 70, "nome")
	var snapshot: Dictionary = game.state.duplicate(true)
	for route in ["barganha", "criptas", "muralha", "fragil", "ficou"]:
		var w: Dictionary = game.state.winter
		w.merge(snapshot.winter.duplicate(true), true)
		match route:
			"barganha": at("Grande Salão", "Negociar com Roose")
			"criptas": at("Criptas", "Descer com Theon")
			_: at("Muralha", "Subir à muralha")
		through()
		if route == "fragil": w["name"] = 40
		if route == "ficou": w["name"] = 0
		check(w.stage == "guarda", "sentinela")
		if game.mission.passage:
			await cross_passage(w.route)
		at("Muralha", "O último portão")
		through()
		check(w.exit == (route if route in ["ficou", "fragil"] else "redimido"), "desfecho " + route)
		check(State.read(PATH).theon_final == w.exit, "save final")
		await shot("final_" + route)
	game.menu()
	game.reload_game()
	check(game.state.winter.exit == "ficou", "retomada final")
	game.menu()
	game.start()
	check(game.mission == game.eyrie and game.eyrie.vale.is_inside_tree(), "volta ao Vale")
	await physics_frame
	print("Winterfell | falhas ", failures)
	game.queue_free()
	for i in 5:
		await process_frame
	quit(int(failures > 0))


func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func travel(key: Key, axis: String, value: float) -> void:
	press(key, true)
	for i in 300:
		await physics_frame
		if absf(game.body.position[axis] - value) < 0.11:
			break
	press(key, false)
	await physics_frame
	check(absf(game.body.position[axis] - value) < 0.24, "Travessia " + str(game.body.position) + " destino " + str(value))


## Crosses a hidden passage on foot.
func cross_passage(kind: String) -> void:
	var level: Node = game.mission
	check(level.passage != null and level.passage.kind == kind, "Entrada " + kind)
	await physics_frame
	await shot("via_" + kind)
	press(KEY_SHIFT, true)
	await travel(KEY_W, "z", 2)
	if kind != "muralha":
		var right := kind == "criptas"
		await travel(KEY_D if right else KEY_A, "x", 97.35 if right else 94.65)
		level.command("interact")
		check(level.passage.open, "Alavanca " + kind)
		await travel(KEY_A if right else KEY_D, "x", 96)
		for i in 45:
			await physics_frame
	else:
		press(KEY_SPACE, true)
	await travel(KEY_W, "z", -8)
	press(KEY_SHIFT, false)
	press(KEY_SPACE, false)
	for i in 45:
		await physics_frame
	level.command("interact")
	check(not level.passage, "Saída " + kind + " " + str(level.cast.Theon.position))
