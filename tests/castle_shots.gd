extends "castle_test.gd"
## Pictures of Mission 5 in build/castelo_*.png. Needs a window.
## With -- --fps, measures each place instead.


func shot(id: String, frames: int = 24) -> void:
	for i in frames:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/castelo_%s.png" % id)


func place(stop: String, room: String = "") -> void:
	game.mission.r.stop = stop
	game.mission.r.place = room
	game.mission.enter(room if room else stop)
	game.resume()


## The seated framing, with the words under it as in the game.
func framed(id: String) -> void:
	game.mission.wide()
	game.ui.speech(id, "...", {"Continuar": game.resume})
	await shot(id, 30)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.veil.still = true
	game.set_process_input(false)
	lines = game.duel.book.lines
	await physics_frame
	game.close_mission()
	var world := arrived("redimido", 90, "theon", {"carta": true, "escort": ["Harry"], "afeto_harry": 25})
	game.restore(world)
	game.save_path = NIGHT
	game.playing = true
	game.enter("castle")
	var road: Node = game.mission
	if "--fps" in OS.get_cmdline_user_args():
		game.state["jon"] = "confia"
		for room: Array in [["patio", ""], ["gabinete", ""], ["castelo", ""], ["castelo", "biblioteca"], ["castelo", "torre"], ["castelo", "alto"], ["fogueira", ""]]:
			place(room[0], room[1])
			for i in 40: await process_frame
			var from := Time.get_ticks_usec()
			for i in 150: await process_frame
			print("FPS ", room, " ", int(150e6 / (Time.get_ticks_usec() - from)))
		quit()
		return
	game.resume()
	await shot("a1_chegada")
	game.view.yaw = -0.9
	game.view.pitch = -0.1
	await shot("a2_lado")
	road.converse("patio")
	for i in 3:
		await shot("a3_miguel%d" % i, 14)
		road.advance()
	road.enter("escada")
	await framed("b1_escada")
	place("gabinete")
	await framed("b2_gabinete")
	road.converse("gabinete")
	for i in 4:
		await shot("b3_jon%d" % i, 14)
		road.advance()
	road.story.choices = {}
	game.state["jon"] = "confia"
	game.state["afeto_miguel"] = 60
	place("castelo")
	await shot("c1_noite")
	game.view.yaw = -2.4
	await shot("c2_patio")
	place("castelo", "biblioteca")
	await framed("d1_biblioteca")
	road.sit_with("cartas")
	await framed("d2_cartas")
	road.r.done.append("cartas")
	place("castelo", "torre")
	road.sit_with("errante")
	await framed("d3_errante")
	road.r.done.append("errante")
	place("castelo", "torre")
	road.sit_with("confissao")
	await framed("d4_confissao")
	place("castelo", "gabinete")
	road.sit_with("perto_do_fogo")
	await framed("e1_fogo")
	place("castelo", "alto")
	await framed("e2_muralha")
	for last in ["fogueira", "corvo", "alto", "quarto"]:
		road.r.stop = last
		road.r.place = ""
		road.enter("torre" if last == "corvo" else last)
		await framed("f_" + last)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(NIGHT))
	quit()
