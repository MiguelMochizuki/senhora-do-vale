extends "winter_test.gd"
## Only the previous mission is seeded. Every change in Winterfell comes
## through movement, interaction, dialogue or the memory controls.

const FLOW := "user://winter_flow.json"


## Leave by the door before heading anywhere in the courtyard.
func go(key: Key, to: float) -> void:
	if game.mission.room:
		await stride(KEY_S, game.mission.Room.DOOR - 0.5)
		game.mission.command("interact")
		check(not game.mission.room, "Sair pela porta")
		await physics_frame
	await stride(key, to)


func stride(key: Key, to: float) -> void:
	var axis := "x" if key in [KEY_A, KEY_D] else "z"
	# The mouse: she looks north, so the keys are compass points.
	game.view.yaw = 0.0
	press(key, true)
	for i in 850:
		await physics_frame
		if absf(game.body.position[axis] - to) < 0.09:
			break
	press(key, false)
	await physics_frame
	check(absf(game.body.position[axis] - to) < 0.21, "Caminho " + str(game.body.position) + " até " + str(to))


## Walks to a place, acts there, and answers whatever comes.
func act(label: String, answers: Array = []) -> void:
	for i in 2400:
		await physics_frame
		if not game.mission.watch or game.mission.nearby() == "Grande Salão":
			break
	if not game.mission.room:
		game.mission.command("interact")
	if game.mission.room:
		await physics_frame
		if game.body.position.z > 0.5:
			await stride(KEY_W, -0.4)
		game.mission.command("interact")
	if not pick(label):
		printerr(game.body.position, " ", game.mission.w.stage)
		quit(1)
		await process_frame
	if not label.begins_with("Lembrança"):
		through(answers)


func click_at(x: float, y: float) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.position = Vector2(x, y)
	button.pressed = true
	game.mission.mini._input(button)


## Plays a memory with the real controls.
func play_memory(title: String, id: String) -> void:
	await act("Lembrança   •   " + title)
	match id:
		"arco":
			for i in 130:
				await process_frame
				if absf(game.mission.mini.pointer() - 640) < 20:
					break
			press(KEY_SPACE, true)
			press(KEY_SPACE, false)
		"torta": click_at(663, 339)
		"robb":
			for x in [320, 800, 960]:
				click_at(x, 300)
		"portao":
			for key in [KEY_UP, KEY_RIGHT, KEY_RIGHT, KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT]:
				press(key, true)
				press(key, false)
	for i in 42:
		await process_frame
	check(id in game.mission.w.memories, "Lembrança " + id)
	through(["Deixar Robb falar por si"] if id == "robb" else [])


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path = FLOW
	game.eyrie.timing = false
	if "--read" in OS.get_cmdline_user_args():
		var saved := State.read(FLOW)
		game.reload_game()
		check(game.state.winter == saved.winter and game.state.winter.stage == "cozinha", "Reabrir")
		check(game.body.position.distance_to(Vector3(saved.pos[0], saved.pos[1], saved.pos[2])) < 0.01, "Posição")
		press(KEY_CTRL, true)
		await go(KEY_A, -10.5)
		await act("O pão", ["Partilhar o pão"])
		await play_memory("A torta na torre", "torta")
		await go(KEY_D, -6)
		await go(KEY_S, 8)
		await go(KEY_A, -10.5)
		await play_memory("O lugar de Robb", "robb")
		await act("A árvore-coração", ["Dividir a culpa"])
		await play_memory("O portão do bosque", "portao")
		await act("Dizer o nome dele")
		await go(KEY_D, 10.5)
		await act("Descer com Theon", ["Entregar a tocha"])
		press(KEY_CTRL, false)
		await cross_passage("criptas")
		await act("O último portão")
		var final := State.read(FLOW)
		check(final.theon_final == "redimido" and final.saida_winterfell == "criptas" and final.winter.memories.size() == 4, "Desfecho")
		print("Parte 2 | Nome ", final.theon_nome, " | ", final.theon_final)
	else:
		game.playing = true
		game.state.result = "plena"
		game.eyrie.leave(["Mya"], true)
		pick("Seguir viagem")
		game.enter("winter")
		press(KEY_SHIFT, true)
		await go(KEY_W, -15)
		press(KEY_SHIFT, false)
		await act("A taça", ["Derrubar a taça"])
		await act("Uma aliança")
		await go(KEY_S, -9)
		await act("A maçã")
		press(KEY_CTRL, true)
		await go(KEY_S, -6)
		await go(KEY_D, 10.5)
		await act("A cadela velha", ["Perguntar pela cadela", "Vim ver os cães"])
		await play_memory("O arco", "arco")
		press(KEY_CTRL, false)
		game.pause_game()
		pick("Salvar")
		check(State.read(FLOW).winter.name == 42, "Nome sem luva")
		print("Parte 1 | Nome ", game.mission.w.name)
	game.queue_free()
	for i in 5:
		await process_frame
	print("Winterfell contínuo | falhas ", failures)
	quit(int(failures > 0))
