extends SceneTree
## Winterfell's guards: suspicion that grows with sight and distance, ears,
## the search and the way back to work. With --shots and a window, pictures go
## to build/guardas_*.png.

const State = preload("res://scripts/persistence/world_state.gd")

var failures := 0
var game: Node3D
var level: Node3D
var guard: Node3D
var sense: RefCounted


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FALHA: ", what)


func wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func snap(id: String) -> void:
	if "--shots" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/guardas_%s.png" % id)


## Puts the sentinel at [param from], facing [param yaw], and her at
## [param her]. The others are sent where they cannot see.
func scene(from: Vector3, yaw: float, her: Vector3, stage: String = "canil") -> void:
	for action in ["run", "sneak", "move_forward"]:
		Input.action_release(action)
	level.w["stage"] = stage
	level.w["eyes"] = 1
	level.quiet = 0
	level.household.calm()
	for role: String in level.household.POSTS:
		level.household.paths.erase(role)
		var job: Dictionary = level.household.state[role]
		job.x = from.x if role == "Sentinela" else 13.0
		job.z = from.z if role == "Sentinela" else (-14.0 if role == "Ramsay" else -16.0)
		job.yaw = yaw if role == "Sentinela" else PI / 2
		job.at = 0
		job.goal = 0
		job.idle = 999.0
		level.household.restore(role)
	# At his post he turns to the post's heading: match it.
	game.body.position = her
	game.body.velocity = Vector3.ZERO
	await wait(2)


## Seconds until the guard tells on her, or -1.
func caught(limit: float) -> float:
	var before: int = level.w.eyes
	for i in int(limit * 60):
		await physics_frame
		if level.w.eyes > before:
			return i / 60.0
	return -1.0


func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path = "user://guard_test.json"
	game.eyrie.timing = false
	await physics_frame
	game.playing = true
	game.state.result = "plena"
	game.eyrie.leave(["Mya"], true)
	game.enter("winter")
	game.resume()
	level = game.mission
	guard = level.cast.Sentinela
	sense = level.household.senses.Sentinela
	await wait(30)
	# The sentinel's first post is (-8, -5), looking west; she runs in place
	# against his back, his front, near and far.
	var post := Vector3(-8, 0, -5)
	await scene(post, -PI / 2, Vector3(-11, 0.02, -2.6))
	await wait(120)
	check(level.watch and sense.level < 0.05, "Andar à vista não é crime: %.2f" % sense.level)
	Input.action_press("run")
	Input.action_press("move_forward")
	game.view.yaw = PI / 2
	var near: float = await caught(4)
	await scene(Vector3(-9.2, 0, 7), -PI / 2, Vector3(-13.6, 0.02, 7))
	Input.action_press("run")
	Input.action_press("move_forward")
	game.view.yaw = PI / 2
	var far: float = await caught(6)
	print("Correndo à vista: %.1f s perto, %.1f s longe" % [near, far])
	check(near > 0.7 and far > near + 0.3 and far < 4, "Longe devia demorar mais")
	# Behind him: running is heard, sneaking is not, and he turns.
	await scene(post, -PI / 2, Vector3(-3.5, 0.02, -5))
	Input.action_press("sneak")
	Input.action_press("move_forward")
	game.view.yaw = 0
	await wait(60)
	check(sense.level == 0, "Ouviu o passo leve: %.2f" % sense.level)
	await scene(post, -PI / 2, Vector3(-3.5, 0.02, 2))
	Input.action_press("run")
	Input.action_press("move_forward")
	game.view.yaw = 0
	await wait(80)
	await snap("ouviu")
	var turned: float = guard.basis.z.dot((game.body.position - guard.position).normalized())
	check(sense.level > 0.3 and turned > 0.3, "Não se virou para a corrida: %.2f %.2f" % [sense.level, turned])
	# Noise alone never convicts.
	for i in 40:
		sense.hear(game.body.position, 0.2)
	check(sense.level <= 0.71 and level.w.eyes == 1, "Só o som a denunciou")
	for spot: Array in [[Vector3(0, 0, 3), "pedra"], [Vector3(6, 0, -6), "pedra"], [Vector3(6, 0, 2), "neve"], [Vector3(0, 0, -15), "tapete"], [Vector3(5, 0, -13), "madeira"]]:
		check(level.ground(spot[0]) == spot[1], "Chão errado em " + str(spot))
	await search()
	await escape()
	game.queue_free()
	await wait(3)
	print("Guardas: %d falhas" % failures)
	quit(failures)


## He sees her misbehave, loses her, goes to the place, looks and returns.
func search() -> void:
	await scene(Vector3(-8, 0, -5), -PI / 2, Vector3(6, 0.02, 12))
	var spot := Vector3(-3, 0, 2)
	sense.level = 0.66
	sense.mode = "atento"
	sense.place = spot
	var arrived := -1.0
	var home := -1.0
	var modes := {}
	for i in 60 * 40:
		await physics_frame
		modes[sense.mode] = true
		if i == 40:
			game.view.yaw = 0.5
		if arrived < 0 and guard.position.distance_to(spot) < 1.6:
			arrived = i / 60.0
			await snap("procura")
			var kept: Dictionary = level.household.state.Sentinela
			check(kept.at != kept.goal, "Um save durante a procura o deixaria fora do posto")
		if arrived >= 0 and sense.mode == "calmo" and guard.position.distance_to(Vector3(-8, 0, -5)) < 0.1:
			home = i / 60.0
			break
	print("Procura: chega em %.1f s, volta ao posto em %.1f s" % [arrived, home])
	check(modes.has("procura") and arrived > 0 and home > arrived + 3, "Procura incompleta " + str(modes))
	# Somewhere nobody can walk to: he tries, gives up and goes back to work.
	sense.level = 0.66
	sense.mode = "atento"
	sense.place = Vector3(-40, 0, 40)
	for i in 60 * 25:
		await physics_frame
	check(sense.mode == "calmo", "Preso procurando o impossível")
	# Roose never leaves his seat for it.
	var roose: RefCounted = level.household.senses.Roose
	roose.level = 0.66
	roose.mode = "atento"
	for i in 60 * 8:
		await physics_frame
		check(roose.mode != "procura", "Roose saiu procurando")
	check(roose.mode == "calmo", "Roose não se acalmou")


## At the last gate: standing gives her away, crawling buys time.
func escape() -> void:
	await scene(Vector3(8, 0, 7), PI / 2, Vector3(13.2, 0.02, 7), "guarda")
	level.household.state.Sentinela.at = 2
	level.household.state.Sentinela.goal = 2
	var up: float = await caught(5)
	await scene(Vector3(8, 0, 7), PI / 2, Vector3(11.5, 0.02, 7), "guarda")
	level.household.state.Sentinela.at = 2
	level.household.state.Sentinela.goal = 2
	Input.action_press("sneak")
	await wait(70)
	game.view.yaw = 0.9
	await wait(5)
	await snap("fuga")
	var low: float = await caught(12)
	Input.action_release("sneak")
	print("Na fuga: %.1f s em pé, %.1f s agachada" % [up, low])
	check(up > 0 and (low < 0 or low > up * 1.8), "Agachar não ajuda na fuga")
