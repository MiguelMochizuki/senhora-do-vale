extends "road_test.gd"
## The fight with the Stone Crows, played with the keyboard. Standing still
## loses, a careful player wins, and mashing the attack is worse than parrying.
## --shots keeps pictures of the poses (needs a window).

const Melee = preload("res://scripts/combat/melee.gd")
const Fighter = preload("res://scripts/combat/fighter.gd")


## Starts the road with this escort, ready to fight.
func setup(escort: Array) -> void:
	game.close_mission()
	game.restore(State.fresh())
	game.save_path = SLOT
	game.playing = true
	game.state.result = "plena"
	game.eyrie.leave(escort, true)
	game.enter("road")
	game.mission.r.talked = true
	game.mission.r.chase = "corvos"
	game.state["desafio_frio"] = true
	game.mission.arrive("montanhas")
	check(pick("Lutar"), "começar a luta")
	await physics_frame


func run() -> void:
	shots = "--shots" in OS.get_cmdline_user_args()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	var only := ""
	for word in OS.get_cmdline_user_args():
		if word.begins_with("--style="):
			only = word.get_slice("=", 1)
	if only:
		await rounds(only)
		return
	await setup([])
	if shots:
		print("fotos ", await duel("cuidadosa"))
		for pair in [["estalagem", "salteadores"], ["fosso", "desertores"]]:
			await setup(["Mya"])
			game.mission.r.chase = pair[1]
			game.mission.arrive(pair[0])
			pick("Lutar")
			for i in 200:
				await physics_frame
				if i in [5, 110, 190]:
					await snap(pair[1] + str(i))
		quit()
		return
	check(await duel("parada") == "lost", "parada perde")
	check(int(game.mission.r.falls) == 1 and State.read(SLOT).road.chase == "corvos", "derrota não encerra a missão")
	pick("Lutar de novo")
	check(pick("Lutar"), "nova luta")
	check(game.mission.fight.hero.armor > Melee.HER_ARMOR, "mais proteção depois da derrota")
	formula()
	check(await duel("cuidadosa") == "won", "cuidadosa vence")
	check("corvos" in game.mission.r.won and game.state.get("clas_respeito", false), "respeito dos clãs")
	check(not game.hero.stance.is_valid() and game.hero.rotation.x == 0, "espada guardada")
	pick("Seguir viagem")
	check(pick("Cavalgar") and pick("Dormir") and game.mission.r.stop == "estalagem" and game.mission.mounted, "segue viagem")
	check(game.view.shoulder == 0.0, "câmera volta ao centro")
	# The two ambushes, and who scares them off.
	game.mission.r.talked = true
	game.mission.travel()
	check(game.mission.r.chase == "salteadores" and State.read(SLOT).road.chase == "salteadores", "emboscada depois da estalagem")
	pick("Lutar")
	check(await duel("cuidadosa") == "won", "vence os salteadores")
	check(pick("Seguir viagem") and pick("Cavalgar") and pick("Dormir") and game.mission.r.stop != "estalagem", "sai da estalagem")
	await setup(["Mya", "Lothor", "Harry"])
	game.mission.r.stop = "estalagem"
	check(game.mission.ambush() == "", "escolta grande afasta os salteadores")
	game.mission.r.stop = "fosso"
	check(game.mission.ambush() == "desertores", "desertores depois do Fosso")
	await ground()
	await setup(["Mya"])
	game.menu()
	check(not game.hero.stance.is_valid() and game.hero.rotation.x == 0, "menu no meio da luta")
	finish()


## Beside the inn: nobody walks through its walls or stands in front of the
## camera, the fight stays where it began, and they change opponents.
func ground() -> void:
	await setup(["Mya", "Royce"])
	game.mission.r.chase = "salteadores"
	game.mission.arrive("estalagem")
	pick("Lutar")
	var fight: Node = game.mission.fight
	fight.rng.seed = 1
	fight.hero.armor = 100000.0
	var inside := 0
	var far := 0.0
	var hidden := 0
	var aims := {}
	for i in 60 * 20:
		for foe: Fighter in fight.foes:
			foe.health = Fighter.FULL
		await physics_frame
		for who: Fighter in fight.foes + fight.allies:
			var at: Vector3 = who.actor.global_position
			inside += int(at.x > 3.0 and at.z < -8.5 and at.z > -17.5)
			far = minf(far, at.z)
			aims[[who, who.aim]] = true
			var line: Vector3 = Vector3(sin(game.view.yaw), 0, cos(game.view.yaw))
			var offset: Vector3 = (at - game.body.global_position) * Vector3(1, 0, 1)
			hidden += int(offset.dot(line) > 0.8 and offset.dot(line) < game.view.zoom and (offset - line * offset.dot(line)).length() < 0.4)
	check(inside == 0, "alguém atravessou a estalagem: %d quadros" % inside)
	check(hidden < 60, "gente entre a câmera e ela: %d quadros" % hidden)
	check(aims.size() > 8, "ninguém troca de alvo: %d pares" % aims.size())
	check(far > -9.0, "a luta escorregou pelo campo até %.1f m" % far)


## The damage rule: never linear, never zero, and an open foe pays more.
func formula() -> void:
	var by_armor := [0.0, 10.0, 20.0, 30.0].map(func(shield: float) -> int: return Fighter.damage(36.0, shield))
	for i in 3:
		check(by_armor[i] > by_armor[i + 1], "proteção diminui o dano")
	check(by_armor[0] - by_armor[1] > by_armor[2] - by_armor[3], "proteção rende cada vez menos")
	check(Fighter.damage(72.0, 15.0) > 2 * Fighter.damage(36.0, 15.0), "golpe forte rende mais que a força")
	check(Fighter.damage(1.0, 900.0) == 1, "ninguém é invulnerável")


## Ten fights in one style; run one process per style.
func rounds(style: String) -> void:
	if style:
		for escort in [[], ["Lothor"]]:
			var tally := {"won": 0, "lost": 0, "": 0}
			var left := 0
			var time := 0
			for round in 5:
				await setup(escort)
				game.mission.fight.rng.seed = round + 1
				var from := Engine.get_physics_frames()
				var fight: Node = game.mission.fight
				tally[await duel(style)] += 1
				left += maxi(0, fight.hero.health)
				time += Engine.get_physics_frames() - from
				print("  luta ", round + 1, " ", (Engine.get_physics_frames() - from) / 60, " s")
			print("%-10s %s vitórias %d/5, sem fim %d, vida média %.1f, %.0f s" % [style, escort, tally.won, tally[""], left / 5.0, time / 300.0])
			check(tally[""] == 0, "luta sem fim")
			if style == "cuidadosa":
				check(tally.won >= 4, "cuidadosa deve vencer")
	finish()


func finish() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	print("Combate | falhas ", failures)
	quit(int(failures > 0))
