extends "wall_test.gd"
## Pictures of Mission 4 in build/muro_*.png. Needs a window.


func shot(id: String, frames: int = 20) -> void:
	for i in frames:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/muro_%s.png" % id)


func at(stop: String, talked: bool = false) -> void:
	game.mission.r.stop = stop
	game.mission.r.talked = talked
	game.mission.r.bits = 0
	game.mission.arrive(stop)
	game.resume()


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.veil.still = true
	game.set_process_input(false)
	lines = game.duel.book.lines
	set_out(seeded("fragil", 80, "barganha", 1), ["Ir pelo riacho"])
	game.mission.r.route = "velocidade"
	if "--fps" in OS.get_cmdline_user_args():
		for stop in ["latidos", "fogueira", "segredo", "trilha", "sal", "norte", "toupeira"]:
			at(stop, stop == "latidos")
			press(KEY_W, true)
			for i in 40: await process_frame
			var from := Time.get_ticks_usec()
			for i in 150: await process_frame
			print("FPS ", stop, " ", int(150e6 / (Time.get_ticks_usec() - from)))
			press(KEY_W, false)
		quit()
		return
	game.mission.r.route = ""
	await shot("a1_abertura")
	await pages()
	var road: Node = game.mission
	press(KEY_W, true)
	await shot("a2_fuga", 150)
	game.view.yaw = PI
	road.hunters = game.body.position.z + 22
	await shot("a3_tochas", 6)
	press(KEY_W, false)
	game.view.yaw = 0.6
	road.fallen = true
	await shot("a4_queda", 30)
	game.view.yaw = 2.2
	await shot("a4_queda2", 60)
	road.r.caught = true
	road.arrive("latidos")
	game.resume()
	await shot("a5_luta", 100)
	for stop in ["fogueira", "segredo"]:
		at(stop)
		await shot("b1_" + stop)
		road.sit()
		road.converse(stop)
		await shot("b2_" + stop, 12)
		road.wide()
		game.ui.speech("...", "...", {"Continuar": game.resume})
		await shot("b3_" + stop, 30)
		road.story.choices = {}
	for stop in ["trilha", "norte"]:
		at(stop)
		press(KEY_W, true)
		await shot("c1_" + stop, 75)
		press(KEY_W, false)
		if buttons():
			await shot("c2_" + stop, 20)
	at("sal")
	await shot("d1_sal")
	game.body.position = road.Land.CROSS + Vector3(0.6, 0, 1.6)
	road.sit()
	road.converse("sal")
	await shot("d2_sal", 20)
	game.state["theon_final"] = "partiu"
	road.after("sal")
	game.resume()
	await shot("d3_parte", 90)
	game.state["theon_final"] = "fragil"
	at("toupeira")
	await shot("e1_toupeira")
	road.sit()
	road.wide()
	game.ui.speech("Vila Toupeira", "...", {"Continuar": game.resume})
	await shot("e2_mesa", 30)
	road.converse("toupeira")
	await shot("e3_theon", 30)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TRIP))
	quit()
