extends "wall_test.gd"
## Mission 5. --viagem=0 walks the whole graph; 1..5 play one evening each
## with the keyboard, saving and reopening in every place; 6 talks to everybody
## in the yard. The graph is slow: --partida=0..9 walks one of its ten ways of
## arriving and keeps what it saw, and --soma checks the ten together.

const CastleStory = preload("res://scripts/missions/castle_black/castle_story.gd")
const PART := "res://build/castelo_partida_%d.json"
const STARTS := 10
const NIGHT := "user://castle_test.json"

var reached := {}
var evenings := {}
var walked := 0
var night_count := 0


func arrived(final: String, name_of: int, secret: String = "", extra: Dictionary = {}) -> Dictionary:
	# He can only leave for Pyke later, on the road north.
	var world := seeded("fragil" if final == "partiu" else final, name_of)
	world["theon_final"] = final
	world["wall"] = {"stop": "fim", "talked": true, "route": "pao", "passed": [], "falls": 0, "bits": 0, "caught": false}
	world["roose"] = "inimigo"
	if secret:
		world["segredo_meninos"] = secret
	world.merge(extra, true)
	return world


func note(key: String, value: String) -> void:
	reached[key + "=" + value] = true


## Every way through one scene; each returned world is an independent copy.
func ways(world: Dictionary, scene: String) -> Array:
	var ends := []
	var pending := [[]]
	while pending:
		var picks: Array = pending.pop_back()
		var copy := world.duplicate(true)
		var teller := CastleStory.new()
		teller.bind(copy)
		teller.open(scene)
		var at := 0
		while true:
			var id := teller.next()
			if id:
				check(lines.has(id), "fala " + id)
				texts[id] = true
				check(not lines[id].who.begins_with("THEON") or teller.together(), "Theon ausente fala " + id)
				check(not lines[id].who == "HARRY" or teller.harry_here(), "Harry ausente fala " + id)
				continue
			if teller.choices.is_empty():
				teller.finish(scene)
				check(int(copy.castle.trust) in range(0, 101), "confiança")
				check(copy.castle.used.size() <= 3, "abordagens")
				ends.append(copy)
				break
			if at < picks.size():
				teller.choose(picks[at])
				at += 1
				continue
			for label: String in teller.choices:
				pending.append(picks + [label])
			break
	walked += ends.size()
	return ends


func mark(world: Dictionary) -> String:
	var keep := world.duplicate(true)
	keep.castle.used = []
	keep.castle.done.sort()
	return JSON.stringify(keep, "", true)


## Every scene on offer is either played, with each answer, or left unsaid.
func evening(world: Dictionary, unsaid: Array = []) -> void:
	var id := mark(world) + str(unsaid)
	if evenings.has(id):
		return
	evenings[id] = true
	var story := CastleStory.new()
	story.bind(world)
	for corner in ["biblioteca", "torre", "gabinete", "alto", "miguel", "harry", "corvo", "theon"]:
		var scene: String = story.offered(corner)
		if scene and scene not in unsaid:
			for after: Dictionary in ways(world, scene):
				evening(after, unsaid)
			# Scenes without an answer change nothing that could be skipped.
			if scene not in ["distante", "ciume_miguel", "ciume_harry", "harry_jon", "theon_observa"]:
				evening(world, unsaid + [scene])
			return
	# Or she sits by the fire now.
	var tail := world.duplicate(true)
	for scene in ["fogueira", "ninguem", "corvo", "circulo", "carta_pai"]:
		if scene == "ninguem" and tail.coracao_eleonora != "":
			continue
		tail = ways(tail, scene)[0]
	var closing := CastleStory.new()
	closing.bind(tail)
	check(("alto" in closing.stops()) == (tail.coracao_eleonora == ""), "cena de ninguém")
	closing.close_act()
	for key in CastleStory.FATES:
		var value: String = tail.get(key, "guardado")
		check(CastleStory.FATES[key][1].has(value), "desfecho " + key + " " + value)
		note(key, value)
	check(closing.fates().count("\n") == 6, "sete desfechos")
	check(tail.miguel != "amado" or tail.coracao_eleonora == "miguel", "amado sem coração")


## The ways of arriving at Castle Black.
func arrivals() -> Array:
	var starts := []
	for name_of in [20, 55, 90]:
		for secret in ["theon", "guardado"]:
			starts.append(arrived("fragil", name_of, secret, {"carta": true}))
	starts.append(arrived("partiu", 60, "theon", {"mindinho": "aliado_temeroso"}))
	starts.append(arrived("ficou", 10, "", {"mindinho": "inimigo_declarado", "roose": "aliado_politico"}))
	starts.append(arrived("redimido", 90, "theon", {"escort": ["Harry"], "afeto_harry": 25}))
	starts.append(arrived("ficou", 10, "", {"afeto_harry": 15}))
	return starts


## Walks every scene from the given arrivals.
func every_night(starts: Array) -> void:
	for start: Dictionary in starts:
		CastleStory.new().bind(start)
		var probe := CastleStory.new()
		probe.bind(start)
		var after := {}
		for met: Dictionary in ways(start, "patio"):
			for climbed: Dictionary in ways(met, "escada"):
				after[mark(climbed)] = climbed
		var judged := {}
		# The duel only looks at whether Miguel would help: one of each will do.
		var kinds := {}
		for world: Dictionary in after.values():
			var teller := CastleStory.new()
			teller.bind(world)
			var kind := "%s %s" % [teller.test("miguel_ajuda"), world.afeto_miguel]
			if not kinds.has(kind):
				kinds[kind] = world
		for world: Dictionary in kinds.values():
			for heard: Dictionary in ways(world, "gabinete" if probe.together() else "sem_theon"):
				# Same verdict and warmth, same evening.
				var id := "%s %s %s %s" % [heard.jon, int(heard.castle.trust) >= 50, heard.afeto_miguel, heard.get("segredo_meninos", "")]
				judged[id] = heard
		for world: Dictionary in judged.values():
			evening(world)


## What one arrival saw, kept for the sum.
func keep(part: int) -> void:
	FileAccess.open(PART % part, FileAccess.WRITE).store_string(JSON.stringify({"falas": texts, "desfechos": reached, "caminhos": walked, "noites": evenings.size()}))


## Joins the ten parts. A part that did not run is a failure.
func gather() -> void:
	for part in STARTS:
		check(FileAccess.file_exists(PART % part), "falta a partida %d" % part)
		if FileAccess.file_exists(PART % part):
			var seen: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PART % part))
			texts.merge(seen.falas)
			reached.merge(seen.desfechos)
			walked += int(seen.caminhos)
			night_count += int(seen.noites)


## Every line of the mission is said somewhere and every ending is reached.
func complete() -> void:
	var missing := []
	for id: String in lines:
		if (id.begins_with("5.") or id.begins_with("R.")) and not texts.has(id) and not id.ends_with("-000"):
			missing.append(id)
	# 5.4-003 and 5.4c-001 are the same sentence, said once.
	check(missing == ["5.4-003"], "falas da Missão 5 nunca ditas: " + str(missing))
	for key in CastleStory.FATES:
		for value in CastleStory.FATES[key][1]:
			check(reached.has(key + "=" + value), "desfecho inalcançável " + key + " " + value)
	print("Grafo da Missão 5 | caminhos ", walked, ", noites ", night_count + evenings.size(), ", falas ", texts.size(), ", desfechos ", reached.size())


## The routes and the locks on them.
func romance() -> void:
	var story := CastleStory.new()
	var world := arrived("ficou", 0)
	story.bind(world)
	for who in ["theon", "mindinho", "ramsay", "robin", ""]:
		story.effect("coracao:" + who)
		check(world.coracao_eleonora == "", "coração travado para " + who)
	story.effect("afeto_jon:10")
	story.effect("afeto_jon:-5")
	check(world.afeto_jon == 5, "afeto sobe e desce")
	story.effect("atracao:jon:10")
	world["jon"] = "confia"
	world.afeto_miguel = 30
	check(story.offered("miguel") == "ciume_miguel", "ciúme de Miguel")
	story.effect("atracao:jon:-10")
	check(story.offered("miguel") == "", "sem ciúme")
	story.effect("coracao:harry")
	story.effect("coracao:miguel")
	check(world.coracao_eleonora == "harry", "um coração só")
	# Saves: the castle needs a finished Mission 4 and a decision from Jon.
	var bad := world.duplicate(true)
	bad.wall.stop = "sal"
	State.save(bad, NIGHT)
	check(State.read(NIGHT).is_empty(), "castelo sem a Missão 4")
	bad = world.duplicate(true)
	bad.castle.stop = "castelo"
	bad.erase("jon")
	State.save(bad, NIGHT)
	check(State.read(NIGHT).is_empty(), "noite sem audiência")


func reopen() -> void:
	game.mission.checkpoint()
	var stop: String = game.mission.r.stop
	var spot: String = game.mission.place
	var at: Vector3 = game.body.position
	check(not State.read(NIGHT).is_empty(), "save válido em " + spot)
	game.reload_game()
	check(game.mission and game.mission.r.stop == stop and game.mission.place == spot and game.body.position.distance_to(at) < 0.6, "reabrir em " + spot)
	await pages()


## Walks through the points to a spot, and checks what E offers there.
func go(label: String, by: Array) -> bool:
	for i in by.size():
		if i < by.size() - 1:
			for tick in 60 * 20:
				await physics_frame
				game.view.yaw = 0.0
				if (game.body.position - by[i]).length() < 1.2:
					break
				steer(by[i], true)
		elif await walk_to(by[i], label, 25):
			game.mission.command("interact")
			await pages()
			return true
	return false


## Plays one evening with the keyboard, reopening the save on the way.
func spend(world: Dictionary, answers: Array, plan: Array) -> Dictionary:
	game.close_mission()
	game.restore(world)
	game.save_path = NIGHT
	game.playing = true
	game.enter("castle")
	prefer = answers.duplicate()
	await pages()
	await reopen()
	var hub := Vector3(-3.4, 0, -6.5)
	if await go("Falar com Miguel", [Vector3(-3, 0, 0), Vector3(-5.6, 0, -10)]):
		check(game.mission.r.talked, "conversa com Miguel")
	await reopen()
	await go("Subir à torre do Senhor", [Vector3(0, 0, -9), Vector3(5.5, 0, -12)])
	check(game.mission.r.stop == "castelo" and game.state.has("jon"), "audiência " + str(game.mission.r.stop))
	for errand: Array in plan:
		await reopen()
		var L = game.mission.Land
		var routes := {"Descer à biblioteca": [hub, Vector3(-7, 0, 2), L.BOOKS_DOOR], "Subir à torre do meistre": [hub, L.TOWER_DOOR],
			"Subir à Muralha": [Vector3(0, 0, -12), L.CAGE], "Procurar Jon": [Vector3(2, 0, -11), L.JON_DOOR],
			"Falar com Miguel": [hub, Vector3(-4.6, 0, -7.4)], "Falar com Harry": [Vector3(3, 0, -8), Vector3(3, 0, 3), Vector3(6.2, 0, 6.2)],
			"Falar com Theon": [hub, Vector3(-5, 0, 8), Vector3(-8, 0, 11.6)], "Ler a carta": [Vector3(3, 0, -8), Vector3(3, 0, 2), L.PERCH]}
		if not await go(errand[0], routes[errand[0]]):
			continue
		if errand.size() > 1:
			await reopen()
			var spot := []
			for found: Array in game.mission.spots():
				if found[0].begins_with(errand[1]):
					spot = found
			check(not spot.is_empty(), "oferta " + errand[1] + " em " + game.mission.place)
			if spot:
				await go(errand[1], [spot[1]])
			for found: Array in game.mission.spots():
				if found[0] == "Sair" or found[0].begins_with("Voltar") or found[0].begins_with("Descer"):
					spot = found
			await go(spot[0], [spot[1]])
			check(game.mission.place == "castelo", "voltar ao pátio de " + errand[0])
	prefer.append("Sentar-se")
	await go("Sentar-se à fogueira", [Vector3(-3, 0, -2.5), Vector3(0, 0, -2.4)])
	check(game.mission.r.stop == "fim" and offers("Créditos"), "fim do ato " + str(game.mission.r.stop))
	var saved := State.read(NIGHT)
	check(not saved.is_empty() and saved.castle.stop == "fim" and saved.get("ato1", false), "ato salvo")
	game.reload_game()
	check(offers("Créditos"), "reabrir o fim")
	print(game.mission.story.fates().replace("\n", " | "))
	return saved


## Whoever stands in the yard answers her, whatever was said before: first
## with the scene still to come, then with a greeting.
func company() -> void:
	for affection_now in [5, 10, 15, 25, 60]:
		for verdict in ["confia", "tolera", "rompe"]:
			var world := arrived("redimido", 90, "guardado", {"escort": ["Harry"], "afeto_miguel": affection_now, "jon": verdict})
			world["castle"] = {"stop": "castelo", "talked": false, "place": "", "trust": 60, "used": [], "done": ["patio", "escada", "gabinete"]}
			world.merge({"afeto_jon": 0, "afeto_harry": 0, "coracao_eleonora": ""})
			game.close_mission()
			game.restore(world)
			game.save_path = NIGHT
			game.playing = true
			game.enter("castle")
			await physics_frame
			var castle: Node3D = game.mission
			check(affection_now < 10 or castle.story.offered("biblioteca") == "cartas", "cartas fechadas com afeto %d" % affection_now)
			for spent in [false, true]:
				if spent:
					castle.r.done.append_array(["distante", "cartas", "errante", "confissao", "ciume_miguel", "theon_observa", "ciume_harry", "harry_jon", "proposta"])
					castle.enter("castelo")
				for who: String in castle.cast:
					game.resume()
					game.body.position = castle.cast[who].position + Vector3(0.9, 0.1, 0.9)
					check(castle.nearby() == "Falar com " + who, "%s mudo: afeto %d, Jon %s" % [who, affection_now, verdict])
					castle.act()
					check(game.ui.card.visible and (not spent or offers("Voltar")), "%s não respondeu" % who)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.eyrie.timing = false
	lines = game.duel.book.lines
	await physics_frame
	var only := -1
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--viagem="):
			only = int(word.get_slice("=", 1))
	var part := -1
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--partida="):
			part = int(word.get_slice("=", 1))
			only = 9
	if "--soma" in OS.get_cmdline_user_args():
		only = 9
		gather()
		complete()
	if part >= 0:
		every_night([arrivals()[part]])
		keep(part)
	if only in [-1, 0]:
		check(arrivals().size() == STARTS, "partidas")
		every_night(arrivals())
		complete()
	if only in [-1, 0, 7]:
		romance()
	if only in [-1, 1]:
		var world := await spend(arrived("redimido", 90, "theon", {"carta": true}),
			["Medir o atraso", "Agradecer a franqueza", "Dar um passo para o lado", "Contar de Bran e Rickon", "Pedir que olhe para ela", "Lembrar a lei de Ned", "Não dizer mais nada", "Ler em voz alta", "Perguntar do erro", "Declarar-se"],
			[["Falar com Theon"], ["Descer à biblioteca", "Sentar-se com Miguel"], ["Subir à torre do meistre", "Sentar-se com Miguel"], ["Subir à torre do meistre", "Sentar-se com Miguel"]])
		check(world.coracao_eleonora == "miguel" and world.miguel == "amado" and world.jon == "confia" and world.theon_final == "redimido", "rota de Miguel")
	if only in [-1, 2]:
		var world := await spend(arrived("partiu", 60, "theon"),
			["Medir o atraso", "Querer isso por carta", "Contar de Bran e Rickon", "Deixar a mão ficar", "Libertá-lo"],
			[["Procurar Jon", "Sentar-se com Jon"], ["Subir à Muralha", "Falar com Jon"]])
		check(world.coracao_eleonora == "jon" and world.segredo_meninos == "jon", "rota de Jon")
	if only in [-1, 3]:
		var world := await spend(arrived("fragil", 20, "guardado"),
			["Cobrar o cálculo", "Duvidar das cartas", "Não sair", "Contar de Bran e Rickon", "Falar de utilidade", "Não dizer mais nada"], [["Falar com Miguel"]])
		check(world.jon == "rompe" and world.coracao_eleonora == "ninguem" and world.miguel == "distante", "ruptura e ninguém")
	if only in [-1, 4]:
		var world := await spend(arrived("fragil", 55, "guardado", {"escort": ["Harry"], "afeto_harry": 25}),
			["Negociar", "Não sair", "Pedir a opinião de Miguel", "Não dizer mais nada", "Aceitar com condições"],
			[["Falar com Harry"], ["Falar com Harry"], ["Falar com Harry"]])
		check(world.coracao_eleonora == "harry" and world.jon == "tolera", "rota de Harry")
	if only in [-1, 5]:
		var world := await spend(arrived("ficou", 10, "", {"afeto_harry": 15, "mindinho": "inimigo_declarado"}),
			["Contar meia verdade", "Responder que não"], [["Ler a carta"]])
		check(world.coracao_eleonora == "ninguem" and world.jon == "confia", "carta recusada")
	if only in [-1, 6]:
		await company()
		game.close_mission()
		for i in 5:
			await physics_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NIGHT))
	print("Castelo Negro | falhas ", failures)
	quit(int(failures > 0))
