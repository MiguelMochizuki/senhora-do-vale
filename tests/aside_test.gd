extends "road_test.gd"
## What the road offers beside the story, and the map in the corner: the signs
## at the inn, the cart on the King's Road, both free to ignore, and the
## footprints of the walls. --shots keeps pictures (needs a window).

const Aside = preload("res://scripts/missions/road/aside.gd")


func enter(escort: Array, stop: String, danger: String = "") -> void:
	game.close_mission()
	game.restore(State.fresh())
	game.save_path = SLOT
	game.playing = true
	game.state.result = "plena"
	game.eyrie.leave(escort, true)
	game.enter("road")
	game.mission.r.talked = true
	game.mission.r.chase = danger
	game.mission.arrive(stop)
	game.resume()
	await physics_frame


func labels() -> Array:
	return game.mission.marks().map(func(row: Dictionary) -> String: return row.label)


## Walks up to a circle and uses it.
func use(label: String) -> void:
	for row: Dictionary in game.mission.marks():
		if row.label == label:
			game.body.position = row.at + Vector3(0, 0.05, 0)
	await physics_frame
	check(game.mission.nearby() == label, "círculo de " + label)
	game.mission.command("interact")
	await physics_frame


func run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.veil.still = true
	game.set_process_input(false)
	apart()
	await signs()
	await cart()
	await corner()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	print("Paralelas | falhas ", failures)
	quit(int(failures > 0))


## The road knows only the contract: no aside is named in it, so a new one is
## written without touching the controller.
func apart() -> void:
	var road := FileAccess.get_file_as_string("res://scripts/missions/road/road.gd")
	for word: String in ["carroca", "carroça", "\"campo\"", "sinais", "CLUES", "CART", "RIDDLE"]:
		check(word not in road, "road.gd não cita " + word)
	for id: String in Aside.FIGHTS:
		check(Story.valid({"departed": true, "road": {"stop": "estrada", "talked": true, "comp": 0, "chase": id, "won": [], "passed": []}}), "luta paralela aceita em partidas: " + id)
		check(Aside.FIGHTS[id].has_all(["title", "foe", "role", "land", "intro", "lost", "won", "leave", "back"]), "luta completa: " + id)


## The riddle of the inn, right and wrong, kept by a save halfway.
func signs() -> void:
	await enter(["Mya", "Lothor", "Harry"], "estalagem")
	check(labels() == ["Seguir viagem"], "sem emboscada não há sinais")
	for right: bool in [true, false]:
		await enter(["Mya"], "estalagem")
		check(labels().size() == 4, "três sinais e a estrada " + str(labels()))
		await picture("sinais")
		await use("Olhar a forca")
		pick("Continuar")
		game.reload_game()
		game.resume()
		check(labels().size() == 3, "a partida guarda o sinal lido")
		await use("Olhar os rastros")
		await picture("rastros")
		pick("Continuar")
		await use("Olhar o degrau")
		check(buttons().size() == 3, "três respostas")
		await picture("enigma")
		pick("No campo queimado" if right else "Dentro da estalagem")
		pick("Continuar")
		check(labels() == ["Seguir viagem"], "só uma tentativa")
		game.mission.travel()
		check(game.mission.fight.foes.size() == (2 if right else 3), "acertar tira um homem da luta")
	await enter(["Mya"], "estalagem")
	game.mission.travel()
	check(game.mission.fight.foes.size() == 3, "ignorar não muda nada")


## The cart: won, lost and left, and always a way on to Winterfell.
func cart() -> void:
	await enter(["Mya"], "estrada")
	game.state["olhos_bolton"] = 2
	await picture("carroca")
	await use("Defender a carroça")
	check(game.mission.r.chase == "carroca" and State.read(SLOT).road.chase == "carroca", "a luta fica na partida")
	game.reload_game()
	check(game.mission.fight != null, "reabre na luta")
	pick("Lutar")
	await picture("carroca_luta")
	for attempt in 4:
		if await duel("cuidadosa") == "won" or "Voltar à estrada" in buttons():
			break
		pick("Lutar de novo")
		pick("Lutar")
	check(int(game.state.olhos_bolton) == 1, "um olho a menos")
	check(pick("Voltar à estrada"), "volta à estrada")
	pick("Continuar")
	check(labels() == ["Entrar em Winterfell"], "a carroça não se repete")
	await picture("carroca_salva")
	await enter(["Mya"], "estrada", "carroca")
	game.mission.beaten()
	check("Deixar a carroça" in buttons(), "pode desistir")
	pick("Deixar a carroça")
	pick("Continuar")
	check(labels() == ["Entrar em Winterfell"] and game.mission.fight == null, "segue sem a carroça")
	game.mission.journal()
	check(not buttons().is_empty(), "diário")


## The map: walls in place, gone over a page and when not wanted.
func corner() -> void:
	await enter([], "estalagem")
	game.body.position = Vector3(1, 0.05, -12)
	for i in 30:
		await physics_frame
	var map: Control = game.ui.minimap
	check(map.visible and map.walls.size() >= 2, "paredes no mapa: %d" % map.walls.size())
	check(map.walls.any(func(wall: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(6.5, -13), wall)), "a estalagem está onde deve")
	check(map.place(Vector2(1, -15)).rotated(-game.view.yaw).y < 0, "o norte em cima")
	game.view.yaw = PI / 2
	await physics_frame
	check(map.place(Vector2(-4, -12)).y < -10, "o mapa gira com a câmera")
	game.pause_game()
	check(not map.visible, "some sob a página")
	game.settings._toggle_minimap()
	game.settings.save()
	game.resume()
	await physics_frame
	check(map.walls.is_empty(), "desligado não mede paredes")
	var prefs := ConfigFile.new()
	prefs.load(game.settings.FILE)
	check(prefs.get_value("game", "minimap") == false, "a escolha é guardada")
	game.settings._toggle_minimap()
	game.settings.save()


func picture(id: String) -> void:
	if not shots:
		return
	for i in 50:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/paralela_%s.png" % id)
