extends SceneTree
## Run twice with --headless --fixed-fps 60 --script tests/acceptance.gd,
## adding -- --read on the second invocation. Never use the player's save.

const SAVE := "user://acceptance-vale.json"
const EXPECTED := SAVE + ".expected"

var game: Node
var failed := false


class MouseFilter extends Node:
	func _input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok and not failed:
		failed = true
		printerr("FAIL ", detail, " @ ", game.body.position, "  ", game.state)
		quit(1)


func find(caption: String) -> Button:
	for child in game.ui.box.get_children():
		if child is Button and child.text.begins_with(caption) and child.is_visible_in_tree() and not child.disabled:
			return child
	return null


## Clicks a button at its centre, having checked that it is on the screen.
func press(child: Button) -> String:
	var message: String = game.ui.box.get_child(1).text
	for frame in 3:
		await process_frame
	var rect: Rect2 = child.get_global_rect()
	check(Rect2(0, 0, 1280, 720).encloses(rect), "Botão fora da tela " + child.text)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = rect.get_center()
		event.global_position = event.position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	return message


## Clicks the button whose text starts with the caption, once it appears.
func button(caption: String) -> String:
	for tick in 240:
		await process_frame
		var child := find(caption)
		if child:
			return await press(child)
	check(false, "Botão ausente: " + caption)
	return ""


## Reads a conversation line by line, choosing options by their first words,
## and returns every text shown. Ends when the dialogue card closes.
func converse(picks: Array) -> Array:
	var shown := []
	var queue := picks.duplicate()
	for tick in 4000:
		await process_frame
		if not game.ui.card.visible:
			break
		var child := find(queue[0]) if not queue.is_empty() else null
		if child:
			shown.append(game.ui.box.get_child(1).text)
			await press(child)
			queue.pop_front()
			await process_frame
			continue
		child = find("Continuar")
		if child:
			shown.append(game.ui.box.get_child(1).text)
			await press(child)
		elif game.eyrie.beat_options.is_empty() and game.eyrie.beat_lines.is_empty() and game.ui.box.get_child_count() > 2 and game.ui.box.get_child(2) is Button:
			break
	check(queue.is_empty(), "Opções não oferecidas: " + str(queue))
	return shown


func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(code: Key) -> void:
	key(code, true)
	await process_frame
	key(code, false)
	await process_frame


func walk(code: Key, target: float) -> void:
	var axis := "x" if code in [KEY_A, KEY_D] else "z"
	key(code, true)
	for tick in 660:
		await physics_frame
		if absf(game.body.position[axis] - target) < 0.08:
			break
	key(code, false)
	await physics_frame
	check(absf(game.body.position[axis] - target) < 0.2, "Caminho bloqueado: %s %s" % [axis, target])


func speak(place: String) -> void:
	check(game.eyrie.nearby() == place, "Esperava " + place)
	await tap(KEY_E)
	check(game.ui.card.visible, "Interação indisponível")


func audience(picks: Array, result: String) -> void:
	# From her bedside to the carpet, and out.
	await walk(KEY_D, 0)
	await walk(KEY_W, -11)
	await speak("Mindinho")
	var shown := await converse(picks)
	check(game.state.result == result, "Esperava " + result)
	# He answers what she said, in the tone she chose (book lines 1.2-003/004).
	if picks[0] == "As duas coisas":
		check(game.duel.book.lines["1.2-004"].text in shown, "Resposta ao tom firme")


func new_game() -> void:
	await button("Novo jogo")
	for frame in 4:
		await process_frame
	check(game.face_room != null and not game.playing, "o ateliê abre antes da história")
	for child: Button in game.face_room.find_children("*", "Button", true, false):
		if child.text == "Começar":
			await press(child)
			break
	await converse(["Foi o vento"])
	await physics_frame
	check(game.playing and not game.state.departed and not game.ui.card.visible, "Nova partida")


## Goes to the Gates, says the farewells and leaves with an escort.
func gates(group: String, escort: Array, farewells: Array = []) -> void:
	await walk(KEY_S, 14)
	await speak("Portões da Lua")
	if game.state.result == "recusa" and game.eyrie.household.gate_watched(game.body):
		await button("Esperar a troca da guarda")
	for talk: Array in farewells:
		await button(talk[0])
		await converse(talk.slice(1))
		await speak("Portões da Lua")
	if group == "Fugir à noite":
		await button(group)
		await converse(["Vai me impedir?"])
	else:
		await button(group)
		await button("Erguer o falcão")
	check(game.state.departed and game.state.escort == escort, "Escolta incorreta " + str(game.state.escort))
	check(game.eyrie.companions.size() == escort.size(), "Comitiva em cena")
	check(game.state.lothor_na_escolta == ("Lothor" in escort), "Lothor")
	check(game.state.banner == (group != "Fugir à noite"), "Estandarte")
	check(game.state.result != "recusa", "Fuga não registrada")
	await button("Menu principal")


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = SAVE
	root.add_child(game)
	game.ui.font_size = 24
	game.eyrie.timing = false
	root.add_child(MouseFilter.new())
	await process_frame
	if "--read" not in OS.get_cmdline_user_args():
		await new_game()
		await audience(["As duas coisas", "Quero salvar o Theon", "Ele abriu um portão"], "recusa")
		await tap(KEY_ESCAPE)
		await button("Salvar")
		await button("Voltar")
		check(game.state.refused and game.state.duel.exposicao == 100, "Recusa")
		var expected := JSON.stringify(game.state, "", true, true)
		check(FileAccess.get_file_as_string(SAVE) == expected, "Gravação incompleta")
		var file := FileAccess.open(EXPECTED, FileAccess.WRITE)
		if file == null:
			check(false, "Erro ao gravar referência")
			return
		file.store_string(expected)
		file.close()
		print("OK | Nova partida, movimento, duelo, recusa, salvar")
		quit()
		return
	await button("Continuar")
	check(game.state == JSON.parse_string(FileAccess.get_file_as_string(EXPECTED)), "Estado ao reabrir")
	check(game.state.result == "recusa" and game.body.position.z < -10, "Checkpoint")
	await walk(KEY_S, 0)
	await walk(KEY_A, -8)
	await speak("Yohn Royce")
	await converse(["Não sei. Por isso"])
	check(game.state.royce and game.state.royce_escolta, "Apoio de Royce")
	await walk(KEY_D, 0)
	await walk(KEY_S, 12.6)
	await walk(KEY_A, -1.5)
	await speak("Baú")
	await converse(["Você confiou"])
	await button("Guardar")
	check(game.state.carta and game.state.luva_arqueira, "Baú")
	await walk(KEY_D, 0)
	await audience(["Amanhã, no conselho"], "plena")
	await gates("Mya Stone", ["Mya", "Royce", "Harry"], [["Falar com Robin", "Volto antes"], ["Falar com Harrold", "Venha comigo"]])
	check(game.state.cobertor_robin and game.state.afeto_harry == 10, "Despedidas")
	print("OK | Reabrir, Royce, baú, segunda subida, despedidas, escolta com Harry")
	await new_game()
	await audience(["Quero que você termine", "Você quer o Norte", "Roose Bolton tem o castelo", "Um Vale que me obedeça",
		"O Vale precisa", "Roose Bolton traiu", "Porque um emissário", "Seis anos", "Vou contar tudo"], "plena")
	await gates("Mya e os homens de Royce", ["Mya", "Royce"])
	print("OK | Permissão plena com contraproposta")
	await new_game()
	await audience(["As duas coisas", "Você quer o Norte", "Os senhores do Norte", "Um Vale que me obedeça",
		"Quero rezar", "Tem um lugar", "Robb", "Seis anos"], "vigiada")
	await gates("Mya Stone", ["Mya", "Lothor"])
	print("OK | Permissão vigiada")
	await new_game()
	await audience(["As duas coisas", "Quero salvar o Theon", "Ele é o último filho"], "recusa")
	await gates("Fugir à noite", ["Mya"])
	check(game.state.result == "fuga" and game.state.mindinho == "inimigo_declarado", "Fuga")
	await button("Carregar partida")
	await button("Carregar")
	check(game.state.departed and game.state.result == "fuga", "Salvamento automático")
	await button("Menu principal")
	print("OK | Fuga e leitura do salvamento automático")
	quit(int(failed))
