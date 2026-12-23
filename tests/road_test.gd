extends SceneTree
## Mission 2. Part 1 walks every choice path of every stop under every escort,
## banner and flight, against the dialogue book. Part 2 plays three journeys
## in the real game: riding, talking, the gorge chase, saving and reloading
## mid-road, and arriving in Winterfell with the road's consequences.

const Story = preload("res://scripts/missions/road/road_story.gd")
const State = preload("res://scripts/persistence/world_state.gd")
const SLOT := "user://road-test.json"

var game: Node
var failures := 0
var lines: Dictionary
var paths := 0
var prefer: Array = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", what)


# --- part 1 -----------------------------------------------------------------


func world_for(result: String, escort: Array, banner: bool) -> Dictionary:
	var world := State.fresh()
	world.result = result
	world.escort = escort
	world.banner = banner
	world.lothor_na_escolta = "Lothor" in escort
	world.departed = true
	return world


## Replays a stop with the answers so far, then branches on each new choice.
func explore(world: Dictionary, stop: String, picks: Array) -> void:
	var story := Story.new()
	var copy := world.duplicate(true)
	story.bind(copy)
	story.open(stop)
	var depth := 0
	while true:
		var id := story.next()
		if id:
			check(lines.has(id), "fala " + id)
			continue
		if story.choices.is_empty():
			paths += 1
			check(story.r.chase in Story.CHASES, "perseguição " + stop)
			return
		if depth == picks.size():
			for label: String in story.choices:
				explore(world, stop, picks + [label])
			return
		check(picks[depth] in story.choices, "escolha " + stop)
		story.choose(picks[depth])
		depth += 1
		if depth > 12:
			check(false, "laço em " + stop)
			return


## Every stop under every escort, banner and way of leaving.
func graph() -> void:
	var configs := []
	for banner in [true, false]:
		for escort in [[], ["Mya"], ["Royce"], ["Mya", "Royce"], ["Lothor"], ["Mya", "Lothor", "Harry"], ["Royce", "Lothor", "Harry"]]:
			configs.append(world_for("vigiada" if "Lothor" in escort else "plena", escort, banner))
	configs.append(world_for("fuga", [], false))
	configs.append(world_for("fuga", ["Mya"], false))
	for world: Dictionary in configs:
		var story := Story.new()
		story.bind(world.duplicate(true))
		var stops := story.stops()
		check(stops[0] == "portoes" and stops.back() == "estrada", "ordem")
		check(("gemeas" in stops) == world.banner and ("gargalo" in stops) != world.banner, "paradas")
		check(("corvo" in stops) == world.lothor_na_escolta, "corvo")
		for stop: String in stops:
			explore(world, stop, [])
	print("Grafo da estrada | ", configs.size(), " configurações, ", paths, " caminhos")


# --- part 2 -----------------------------------------------------------------


func press(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func buttons() -> Array:
	var found := []
	if game.ui.card.visible:
		for node in game.ui.box.get_children():
			if node is Button:
				found.append(node.text)
	return found


func pick(text: String) -> bool:
	for node in game.ui.box.get_children():
		if node is Button and node.text == text:
			node.pressed.emit()
			return true
	check(false, "Botão " + text + " em " + str(buttons()))
	return false


## Click through pages; at a choice take the first preferred answer offered.
func talk() -> void:
	for i in 200:
		await physics_frame
		var offered := buttons()
		if offered.is_empty():
			return
		if "Continuar" in offered:
			pick("Continuar")
			continue
		if "Cavalgar" in offered or "Seguir viagem" in offered or "Tentar de novo" in offered:
			return
		var chosen: String = offered[0]
		for wanted: String in prefer:
			if wanted in offered:
				chosen = wanted
				prefer.erase(wanted)
				break
		pick(chosen)
	check(false, "conversa sem fim")


var shots := false


func snap(id: String) -> void:
	if shots:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/luta_%s.png" % id)


## Fight until it ends. Returns "won", "lost" or "" on timeout.
func duel(style: String, seconds: float = 80.0) -> String:
	var fight: Node = game.mission.fight
	var down := {KEY_E: false, KEY_Q: false, KEY_W: false}
	var seen := {}
	for i in int(seconds * 60):
		await physics_frame
		if fight.result != "":
			break
		var hero: Object = fight.hero
		var foe: Object = fight.target
		if shots:
			for pair in [[hero.state + str(hero.cut) if hero.state == "strike" else "ela_" + hero.state, hero.t > 0.05], ["foe_" + foe.state if foe else "fim", foe == null or foe.t > 0.35]]:
				if pair[1] and not seen.has(pair[0]):
					seen[pair[0]] = true
					await snap(pair[0])
		if style == "parada" or foe == null:
			continue
		var danger := false
		for one: Object in fight.foes:
			if one.state == "windup" and one.length - one.t < 0.17 or one.state == "strike" and not one.landed:
				danger = danger or fight.gap(game.body.position, one) < 2.6
		var want := {KEY_Q: style == "cuidadosa" and danger, KEY_W: fight.gap(game.body.position, foe) > 1.6, KEY_E: false}
		var threat: bool = foe.state == "windup" and style == "cuidadosa"
		want[KEY_E] = not want[KEY_Q] and not threat and fight.gap(game.body.position, foe) < 1.9 and i % 14 < 4
		for code in want:
			if want[code] != down[code]:
				press(code, want[code])
				down[code] = want[code]
	for code in down:
		press(code, false)
	await physics_frame
	return {"Lutar de novo": "lost", "Seguir viagem": "won"}.get(buttons()[0] if buttons() else "", "")


## Plays the chase with the keyboard, steering around boulders.
func gallop() -> bool:
	var road: Node = game.mission
	press(KEY_W, true)
	press(KEY_SHIFT, true)
	var steer := KEY_NONE
	var won := false
	for i in 60 * 40:
		await physics_frame
		if not road.chasing:
			won = "Seguir viagem" in buttons()
			break
		var p: Vector3 = game.body.position
		var space: PhysicsDirectSpaceState3D = game.get_world_3d().direct_space_state
		var want := KEY_NONE
		for dx in [-0.45, 0.0, 0.45]:
			var ray := PhysicsRayQueryParameters3D.create(p + Vector3(dx, 0.4, 0), p + Vector3(dx, 0.4, -4.5), 1, [game.body.get_rid()])
			var hit := space.intersect_ray(ray)
			if hit:
				# Choose a side once and hold it until the way is clear.
				var walls: StaticBody3D = hit.collider
				var stone: Node3D = walls.shape_owner_get_owner(walls.shape_find_owner(hit.shape))
				want = steer
				if want == KEY_NONE:
					want = KEY_A if (p.x < stone.position.x and stone.position.x > -1.5) or stone.position.x > 1.5 else KEY_D
				break
		if want != steer:
			if steer != KEY_NONE:
				press(steer, false)
			if want != KEY_NONE:
				press(want, true)
			steer = want
	for code in [KEY_W, KEY_SHIFT, KEY_A, KEY_D]:
		press(code, false)
	if not won:
		printerr("Fuga: posição ", game.body.position, " botões ", buttons())
	return won


func battle(stop: String) -> void:
	for attempt in 4:
		check(pick("Lutar"), "começa a luta em " + stop)
		if await duel("cuidadosa") == "won":
			pick("Seguir viagem")
			check(pick("Cavalgar") and pick("Dormir"), "viagem depois da luta em " + stop)
			await physics_frame
			return
		pick("Lutar de novo")
	check(false, "luta sem vitória em " + stop)


func riding() -> bool:
	return game.mission.heading() == "A Estrada"


## Lives one stop: greets, talks, fights if it must, and leaves.
func at_stop(stop: String) -> void:
	var road: Node = game.mission
	check(road.r.stop == stop, "chegou a " + stop + " (está em " + road.r.stop + ")")
	await talk()
	if not riding():
		return
	if road.host and not road.r.talked:
		game.body.position = road.host.position + Vector3(0, 0, 1.6)
		await physics_frame
		await physics_frame
		check(road.nearby().begins_with("Falar"), "perto de " + stop)
		road.command("interact")
		await talk()
	check(road.r.talked, "conversou em " + stop)
	if road.chasing:
		check(pick("Cavalgar"), "começa a fuga")
		# Standing still gets her caught; the retry starts the gorge again.
		for i in 60 * 20:
			await physics_frame
			if not road.chasing:
				break
		check(pick("Tentar de novo"), "alcançada")
		check(road.chasing and road.r.chase != "" and road.r.stop == stop, "nova tentativa")
		check(pick("Cavalgar"), "recomeça a fuga")
		var won := await gallop()
		check(won, "fuga em " + stop)
		if won:
			pick("Seguir viagem")
			await physics_frame
		return
	if road.fight:
		await battle(stop)
		return
	if stop == "estrada":
		return
	game.body.position = road.Land.EXIT + Vector3(0, 0, 1)
	await physics_frame
	await physics_frame
	check(road.nearby() == "Seguir viagem", "saída de " + stop)
	road.command("interact")
	if road.fight:
		await battle(stop)
		return
	check(pick("Cavalgar") and pick("Dormir"), "viagem de " + stop)
	await physics_frame


## Plays a whole trip. [param reload_at] is the stop where the save is reopened.
func journey(result: String, escort: Array, banner: bool, answers: Array, reload_at: String = "") -> Dictionary:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	game.close_mission()
	game.restore(State.fresh())
	game.save_path = SLOT
	game.playing = true
	game.state.result = result
	if result == "recusa":
		game.state["mya_na_fuga"] = "Mya" in escort
	game.eyrie.leave(escort, banner)
	prefer = answers.duplicate()
	check(pick("Seguir viagem") and pick("Esperar a noite cair") and pick("Dormir"), "dorme e segue viagem")
	await physics_frame
	check(riding(), "estrada aberta")
	var guard := 0
	while riding() and guard < 12:
		guard += 1
		var stop: String = game.mission.r.stop
		if stop == reload_at:
			await talk()
			game.mission.checkpoint()
			var saved: Dictionary = State.read(SLOT)
			check(saved.has("road") and saved.road.stop == stop, "salvo em " + stop)
			game.reload_game()
			await physics_frame
			check(riding() and game.mission.r.stop == stop, "recarregou em " + stop)
			reload_at = ""
		await at_stop(stop)
		if stop == "estrada":
			await talk()
			break
	check(game.mission.heading() == "Winterfell", "Winterfell depois da estrada")
	await physics_frame
	return game.state


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.eyrie.timing = false
	lines = game.duel.book.lines
	# One trip per process with --viagem=1..3; without it, the graph and all three.
	var only := 0
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--viagem="):
			only = int(word.get_slice("=", 1))
	if only == 0:
		graph()
	await physics_frame
	if only in [0, 1]:
		await watched()
	if only in [0, 2]:
		await night()
	if only in [0, 3]:
		await large()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	print("A Estrada | falhas ", failures)
	quit(int(failures > 0))


func watched() -> void:
	# The watched permission: Mya, Lothor, the banner. Everything held together.
	var world := await journey("vigiada", ["Mya"], true, ["Doce", "Pedir para ler", "Sentar em silêncio", "Comer e agradecer", "Frio", "Luto"])
	check(world.get("mya_shella", false), "Mya e Shella")
	check(world.get("corvo_interceptado", false) and world.get("ordens_lidas", false), "ordens")
	check(world.get("mesa_frey", false) and world.get("favor_walder", false), "Gêmeas")
	check(int(world.get("resposta_fosso_id", 0)) == 3, "registro do Fosso")
	check(world.has("winter") and int(world.winter.eyes) == 1, "olhos ao chegar: " + str(world.get("winter", {}).get("eyes")))
	print("Viagem vigiada | olhos ", world.winter.eyes, " compostura ", world.compostura_gemeas)


func night() -> void:
	# Flight by night: the Vale riders, the gorge, and a reload at the inn.
	var world := await journey("recusa", ["Mya"], false, ["Fugir pela passagem", "Pagar a sopa dos outros", "Calar", "Pedir silêncio", "Recusar-se"], "estalagem")
	check("cavaleiros" in world.road.won, "fuga dos cavaleiros")
	check("desertores" in world.road.won and "salteadores" in world.road.won, "lutas da estrada: " + str(world.road.won))
	check(world.get("cranogmanos_aliados", false), "cranogmanos")
	check(world.has("winter") and int(world.winter.eyes) == 2, "olhos da fuga: " + str(world.get("winter", {}).get("eyes")))
	print("Fuga | passou por ", world.road.passed)


func large() -> void:
	# A large escort in disguise, a wrong proof first, and temper at no table.
	var world := await journey("plena", ["Royce"], false, ["Perguntar pelos Bolton", "Grandiosa", "Calar", "Pequena", "Fingir", "Aliança"])
	check(not world.get("mesa_frey", false) and world.get("convenceu", false), "Gargalo sem Gêmeas")
	check(world.has("winter") and int(world.winter.eyes) == 0, "olhos com escolta grande")
	check(State.read(SLOT).has("winter"), "salvamento em Winterfell")
