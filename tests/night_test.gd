extends SceneTree
## Her nights: how many the act has, what the clock allows, what staying
## awake costs, and that no chapter opens before she sleeps.

const Nights = preload("res://scripts/persistence/nights.gd")
const State = preload("res://scripts/persistence/world_state.gd")
const RoadStory = preload("res://scripts/missions/road/road_story.gd")
const WallStory = preload("res://scripts/missions/wall/wall_story.gd")
const WinterStory = preload("res://scripts/missions/winterfell/winter_story.gd")
const CastleStory = preload("res://scripts/missions/castle_black/castle_story.gd")
const SLOT := "user://night-test.json"

var game: Node
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", what)


func buttons() -> Array:
	return game.ui.box.get_children().filter(func(n: Node) -> bool: return n is Button).map(func(b: Button) -> String: return b.text)


func pick(text: String) -> void:
	for node: Node in game.ui.box.get_children():
		if node is Button and node.text == text:
			node.pressed.emit()
			return
	check(false, "botão %s em %s" % [text, buttons()])


func world(escort: Array = ["Mya"], banner: bool = true) -> Dictionary:
	var state := State.fresh()
	state.result = "plena"
	State.depart(state, escort, banner)
	return state


## However she travels, the act lasts the same number of nights.
func count() -> void:
	for escort: Array in [["Mya"], ["Mya", "Lothor"], []]:
		for banner: bool in [true, false]:
			for fate: String in ["redimido", "ficou", "partiu"]:
				var state := world(escort, banner)
				var beds := ["portao"]
				var road := RoadStory.new()
				road.bind(state)
				beds += road.stops().map(func(id: String) -> String: return "estrada_" + id)
				beds += Nights.WINTER_BEDS
				state["winter"] = {"name": 50}
				state["theon_final"] = "ficou" if fate == "ficou" else "redimido"
				var wall := WallStory.new()
				wall.bind(state)
				if fate == "partiu":
					state.theon_final = "partiu"
				beds += wall.stops().map(func(id: String) -> String: return "muralha_" + id)
				beds.append("castelo")
				var total := 0
				for bed: String in beds:
					total += Nights.length(state, bed)
				check(total == Nights.TOTAL, "noites %d com %s %s %s" % [total, escort, banner, fate])


## The clock, the bed, the tiredness and the saved games.
func rules() -> void:
	var state := State.fresh()
	var night := Nights.of(state)
	check(night.dia == 1 and night.cansaco == 0, "começa descansada no primeiro dia")
	check(not Nights.may_sleep(state), "de manhã não se dorme")
	Nights.pass_time(state, 60.0, Nights.DAY)
	check(is_equal_approx(night.hora, Nights.WAKE + 1.0), "um minuto por segundo")
	Nights.pass_time(state, 1e6, Nights.DAY)
	check(night.hora == Nights.DAY.y, "o dia espera por ela")
	Nights.dusk(state)
	check(Nights.may_sleep(state), "às nove da noite pode dormir")
	Nights.stay_up(state)
	Nights.stay_up(state)
	Nights.sleep(state, 1)
	check(night.cansaco == 1 and night.dia == 2 and night.hora == Nights.WAKE, "dormir às três cansa")
	Nights.dusk(state)
	Nights.sleep(state, 1)
	check(night.cansaco == 0, "uma noite inteira descansa")
	for i in 3:
		Nights.vigil(state, 1)
	check(night.cansaco == Nights.WORST and night.em_claro == 3, "noites em claro somam até o limite")
	check(not Nights.may_stay_up(state), "no limite o corpo decide")
	# What it costs.
	check(Nights.gain(state, 12) < 12 and Nights.gain(state, 1) == 1 and Nights.gain(state, -8) == -8, "paciência menor, nunca nula")
	check(Nights.breath(state) < 100 and Nights.breath(state) >= 40, "menos fôlego, mas ainda luta")
	check(Nights.notice(state) > 1.0, "mais fácil de notar")
	var rested := State.fresh()
	check(Nights.gain(rested, 12) == 12 and Nights.breath(rested) == 100 and Nights.notice(rested) == 1.0 and Nights.poise(rested) == 0, "descansada, nada muda")
	# Old saves have no nights; broken ones are refused.
	check(Nights.valid(State.fresh()), "partida antiga vale")
	for wrong: Variant in [3, {}, {"dia": 1}, {"dia": 1, "hora": 8.0, "cansaco": 9, "dormidas": 0, "em_claro": 0, "sonhos": 0}]:
		check(not Nights.valid({"noites": wrong}), "recusa " + str(wrong))
	check(Nights.of({"winter": {}, "road": {}}).dia > 14, "partida antiga acorda no dia certo")


## Each story feels it.
func consequences() -> void:
	for tired: int in [0, 3]:
		var state := world()
		Nights.of(state).cansaco = tired
		var road := RoadStory.new()
		road.bind(state)
		road.open("gemeas")
		road.open("gemeas")
		check(int(road.r.comp) == Nights.poise(state), "compostura começa em %d" % Nights.poise(state))
		var winter := WinterStory.new()
		winter.bind(state)
		winter.effect("name:12")
		check(int(winter.w.name) == Nights.gain(state, 12), "Nome sobe conforme a paciência")
		state["theon_nome"] = 50
		var castle := CastleStory.new()
		castle.bind(state)
		check(int(castle.r.trust) == 40 + Nights.poise(state), "Jon percebe")


## In the game: the chapter waits for the bed, and dreams come only asleep.
func played() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = SLOT
	root.add_child(game)
	await physics_frame
	game.restore(world())
	game.playing = true
	game.dreams = [{"texto": ["Primeira frase.", "Segunda frase."]}]
	game.eyrie.ending()
	pick("Seguir viagem")
	await physics_frame
	check(not game.state.has("road"), "o capítulo não abre antes de dormir")
	check(buttons() == ["Esperar a noite cair"], "de dia, só esperar " + str(buttons()))
	pick("Esperar a noite cair")
	check(buttons() == ["Dormir", "Ficar acordada"], "à noite, a cama " + str(buttons()))
	pick("Ficar acordada")
	pick("Ficar acordada")
	check(buttons() == ["Dormir"], "sem dormir o capítulo não abre")
	pick("Dormir")
	check(not game.state.has("road"), "o sonho vem primeiro")
	pick("Continuar")
	pick("Acordar")
	await physics_frame
	check(game.state.has("road") and game.state.noites.dia == 2 and game.state.noites.cansaco == 1, "acordou na estrada, cansada")
	check(game.state.noites.sonhos == 1, "sonho contado")
	# A leg of the road can be spent awake, and brings no dream.
	game.dreams = [{"texto": ["a"]}, {"texto": ["b"]}]
	game.state.road.talked = true
	game.mission.travel()
	pick("Cavalgar")
	for i in 3:
		pick("Ficar acordada")
	await physics_frame
	check(game.mission.r.stop == "montanhas" and game.state.noites.sonhos == 1, "noite em claro, sem sonho")
	check(game.state.noites.cansaco == 2, "mais cansada")
	var kept := State.read(SLOT)
	check(kept.noites.cansaco == 2 and kept.noites.dia == game.state.noites.dia, "o save guarda as noites")
	game.ui.close()
	var before: float = game.state.noites.hora
	for i in 30:
		await physics_frame
	check(game.state.noites.hora > before and "Dia " in game.ui.clock.text, "o relógio anda " + game.ui.clock.text)


func run() -> void:
	count()
	rules()
	consequences()
	await played()
	print("Noites | ", Nights.TOTAL, " no ato | falhas ", failures)
	quit(1 if failures else 0)
