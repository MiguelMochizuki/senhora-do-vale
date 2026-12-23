extends "road_test.gd"
## Mission 4. The graph is walked over every answer; then whole trips are
## played with the keyboard. --viagem=1..4 plays one trip; --viagem=0 only
## walks the graph.

const WallStory = preload("res://scripts/missions/wall/wall_story.gd")
const TRIP := "user://wall_test.json"

var texts := {}


func seeded(final: String, name_of: int, route: String = "criptas", order: int = 0) -> Dictionary:
	var world := State.fresh()
	world.departed = true
	world.result = "plena"
	world["winter"] = {"stage": "guarda", "eyes": 2, "name": name_of, "exit": final, "route": route, "memories": [], "cost": "trigo" if route == "barganha" else "", "clock": 0.0, "captures": 0, "order": order}
	world["theon_nome"] = name_of
	world["theon_final"] = final
	world["saida_winterfell"] = route
	return world


## Every answer of every scene, from one starting state.
func explore_wall(world: Dictionary, at: String) -> int:
	var story := WallStory.new()
	story.bind(world)
	if at == "":
		return 1
	check(at in story.stops() or at == "passos", "parada " + at)
	var total := 0
	var scenes: Array = story.stretches(at) if at in ["trilha", "norte"] else ([at, "passos"] if at == "latidos" and not story.together() else [at])
	var states := [world]
	for scene: String in scenes:
		var after := []
		for start: Dictionary in states:
			var pending := [[start, []]]
			while pending:
				var job: Array = pending.pop_back()
				var copy: Dictionary = job[0].duplicate(true)
				var teller := WallStory.new()
				teller.bind(copy)
				teller.open(scene)
				var step := 0
				while true:
					var id := teller.next()
					if id:
						check(lines.has(id), "fala " + id)
						texts[id] = true
						var who: String = lines[id].who
						check(not who.begins_with("THEON") or teller.world.theon_final != "ficou", "Theon ausente fala " + id)
						continue
					if teller.choices.is_empty():
						after.append(copy)
						break
					if step < job[1].size():
						teller.choose(job[1][step])
						step += 1
						continue
					for label: String in teller.choices:
						pending.append([job[0], job[1] + [label]])
					break
		states = after
	# Same outcome, same future: keep one of each.
	var seen := {}
	for state: Dictionary in states:
		var id := "%s %s %s" % [state.theon_nome, state.theon_final, state.get("segredo_meninos", "")]
		if seen.has(id):
			total += 1
			continue
		seen[id] = true
		check(int(state.theon_nome) in range(0, 101), "Nome fora da faixa")
		var next_story := WallStory.new()
		next_story.bind(state)
		var next_stop := next_story.following(at)
		check(next_stop != "" or at == "toupeira", "sem saída em " + at)
		total += explore_wall(state, next_stop)
	return total


func graph() -> void:
	var paths := 0
	for final in ["ficou", "fragil", "redimido"]:
		for name_of in [0, 30, 45, 60, 80, 100]:
			for pair in [["barganha", 0], ["criptas", 1], ["muralha", 0]]:
				paths += explore_wall(seeded(final, name_of, pair[0], pair[1]), "latidos")
	var missing := []
	for id: String in lines:
		if id.begins_with("4.") and not texts.has(id) and not id.ends_with("-000"):
			missing.append(id)
	check(missing.is_empty(), "falas da Missão 4 nunca ditas: " + str(missing))
	print("Grafo da Missão 4 | caminhos ", paths, ", falas ", texts.size())


func offers(text: String) -> bool:
	return text in buttons()


## Pages until the game is hers again, or until one of these buttons.
func pages(stop_at: Array = []) -> void:
	for i in 300:
		await physics_frame
		var offered := buttons()
		if offered.is_empty():
			return
		for label in stop_at + ["Menu principal", "Seguir viagem", "Seguir"]:
			if label in offered:
				return
		var chosen: String = offered[0]
		for wanted: String in prefer:
			if wanted in offered:
				chosen = wanted
				prefer.erase(wanted)
				break
		pick(chosen)
	check(false, "páginas sem fim")


func hold(code: Key, on: bool) -> void:
	if down.get(code, false) != on:
		press(code, on)
		down[code] = on


var down := {}


func let_go() -> void:
	for code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		hold(code, false)


func steer(to: Vector3, run: bool = false) -> void:
	var gap: Vector3 = to - game.body.position
	hold(KEY_W, gap.z < -0.3)
	hold(KEY_S, gap.z > 0.3)
	hold(KEY_A, gap.x < -0.25)
	hold(KEY_D, gap.x > 0.25)
	hold(KEY_SHIFT, run)


## Walks to a place until E offers [param label].
func walk_to(to: Vector3, label: String, seconds: float = 40) -> bool:
	for i in int(seconds * 60):
		await physics_frame
		if buttons():
			let_go()
			await pages()
			continue
		if game.mission.nearby().begins_with(label):
			let_go()
			return true
		game.view.yaw = 0.0
		steer(to)
	let_go()
	check(false, "chegar a " + label + " em " + game.mission.r.stop + " " + str(game.body.position))
	return false


## Flees as a player would: rests Theon before he drops, helps him up,
## keeps to the creek when that is the plan.
func flee(style: String = "atenta") -> String:
	var road: Node = game.mission
	var rest := false
	for i in 60 * 90:
		await physics_frame
		if road.fight:
			let_go()
			return "luta"
		if not road.hunting:
			let_go()
			return "escapou" if offers("Seguir viagem") else "?"
		if style == "parada":
			continue
		var p: Vector3 = game.body.position
		game.view.yaw = 0.0
		if road.fallen and style == "atenta":
			steer(road.theon.position)
			if road.nearby():
				road.command("interact")
			continue
		if road.breath < 22: rest = true
		if road.breath > 70: rest = false
		var x: float = road.Land.creek(p.z - 2) if road.r.route == "cautela" else 0.0
		# Around trees: look ahead and sidestep to the open side.
		var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
		for dx in [-0.4, 0.0, 0.4]:
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(dx, 0.5, 0), p + Vector3(dx, 0.5, -4), 1, [game.body.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit:
				var tree: Node3D = hit.collider.shape_owner_get_owner(hit.collider.shape_find_owner(hit.shape))
				x = tree.position.x + (2.0 if tree.position.x < p.x or tree.position.x < -5 else -2.0)
				break
		steer(Vector3(x, 0, p.z - 5), not rest or style == "descuidada")
	let_go()
	return "sem fim"


func set_out(world: Dictionary, answers: Array) -> void:
	game.close_mission()
	game.restore(world)
	game.save_path = TRIP
	game.playing = true
	game.enter("wall")
	prefer = answers.duplicate()


func cross(label: String, from: String) -> void:
	if not offers(label):
		check(false, "botão " + label + " ao sair de " + from + " " + str(buttons()))
		return
	pick(label)
	if offers("Seguir"):
		pick("Seguir")
	if offers("Dormir"):
		pick("Dormir")
	await physics_frame


func reopen() -> void:
	game.mission.checkpoint()
	var before: Dictionary = State.read(TRIP)
	check(not before.is_empty(), "save válido em " + game.mission.r.stop)
	var stop: String = game.mission.r.stop
	var at: Vector3 = game.body.position
	game.reload_game()
	check(game.mission and game.mission.r.stop == stop and game.body.position.distance_to(at) < 0.5, "reabrir em " + stop)


## The whole way; returns the final world.
func trip(world: Dictionary, answers: Array, caught: bool = false) -> Dictionary:
	set_out(world, answers)
	await pages()
	var road: Node = game.mission
	if road.story.together():
		check(road.hunting, "fuga começa")
		var end := await flee("parada" if caught else "atenta")
		check(end == ("luta" if caught else "escapou"), "fuga: " + end + " rota " + road.r.route)
		if end == "luta":
			for attempt in 4:
				pick("Lutar")
				if await duel("cuidadosa") == "won":
					break
				pick("Lutar de novo")
	else:
		if await walk_to(road.Land.EXIT, "Seguir viagem"):
			road.command("interact")
		await pages()
	await cross("Seguir viagem" if offers("Seguir viagem") else "Seguir", "latidos")
	for guard in 8:
		var stop: String = road.r.stop
		await pages()
		if stop == "fim" or offers("Menu principal"):
			break
		reopen()
		road = game.mission
		await pages()
		match stop:
			"fogueira", "segredo":
				if await walk_to(road.Land.FIRE, "Sentar-se"):
					road.command("interact")
				await pages()
				await cross("Seguir viagem", stop)
			"sal":
				if await walk_to(road.Land.CROSS, "Falar"):
					road.command("interact")
				await pages()
				if await walk_to(road.Land.EXIT, "Seguir viagem"):
					road.command("interact")
				await cross("Seguir", stop)
			"trilha", "norte":
				if await walk_to(road.Land.EXIT, "Seguir viagem"):
					check(int(road.r.bits) == road.story.stretches(stop).size(), "conversas de " + stop)
					road.command("interact")
				await cross("Seguir", stop)
			"toupeira":
				if await walk_to(road.Land.TABLE + Vector3(0, 0, 2.4), "Sentar-se"):
					road.command("interact")
				await pages()
	check(offers("Menu principal") and game.mission.r.stop == "fim", "desfecho")
	var saved := State.read(TRIP)
	check(not saved.is_empty() and saved.wall.stop == "fim", "desfecho salvo")
	game.reload_game()
	check(offers("Menu principal"), "reabrir o desfecho")
	return saved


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
	if only in [-1, 0]:
		graph()
	if only in [-1, 1]:
		var world := await trip(seeded("redimido", 80, "barganha"), ["Perguntar a ele", "Chamar para perto", "Contar", "Deixá-lo escolher", "Começar pelos meninos"])
		check(world.escolha_theon == "propria" and world.theon_nome == 100 and world.segredo_meninos == "theon" and world.fuga_norte == "pao", "Theon escolhe a Muralha")
		check("norte" in world.wall.passed, "passa pela linha branca")
	if only in [-1, 2]:
		var world := await trip(seeded("fragil", 30, "criptas", 1), ["Ir pelo riacho", "Perguntar o que houve", "Desistir de contar", "Deixá-lo escolher"])
		check(world.theon_final == "partiu" and world.segredo_meninos == "guardado" and world.fuga_norte == "cautela", "Theon vai para o mar")
		check("norte" not in world.wall.passed, "ela segue sozinha")
	if only in [-1, 3]:
		var world := await trip(seeded("fragil", 45, "muralha", 1), ["Correr", "Puxar conversa", "Contar devagar", "Pedir", "Falar por ele"], true)
		check(world.escolha_theon == "pedido" and world.fuga_norte == "luta", "alcançada, luta e segue")
	if only in [-1, 4]:
		var world := await trip(seeded("ficou", 10), [])
		check(world.wall.passed == ["latidos", "toupeira"] and world.theon_final == "ficou", "sozinha")
		# Speed: careful wins, never resting drops him, walking is not enough to be safe.
		for style in ["atenta", "descuidada"]:
			set_out(seeded("fragil", 45), ["Correr"])
			await pages()
			print("Correr, ", style, " | ", await flee(style), ", distância ", snappedf(game.mission.lead() if game.mission.theon else 0.0, 0.1), ", caiu ", game.mission.fallen)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TRIP))
	print("Rumo à Muralha | falhas ", failures)
	quit(int(failures > 0))
