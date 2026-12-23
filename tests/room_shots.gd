extends SceneTree
## Screenshots of the rooms and the courtyard snow, plus texture memory over
## repeated visits. Needs a window: --script tests/room_shots.gd

var game: Node


func _initialize() -> void:
	run.call_deferred()


func shot(id: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/sala_%s.png" % id)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.veil.still = true
	game.save_path = "user://room-shots.json"
	game.playing = true
	game.state.result = "plena"
	game.eyrie.leave(["Mya"], true)
	game.enter("winter")
	await shot("patio")
	game.body.position = Vector3(5, 0, 2)
	game.view.yaw = 2.2
	game.follow()
	await shot("neve")
	var level: Node = game.mission
	for pair in [["Canil", "canil"], ["Cozinha", "cozinha"], ["Quarto das crianças", "pedra"]]:
		level.w["stage"] = pair[1]
		level.enter_room(pair[0])
		game.resume()
		for i in 25:
			await physics_frame
		await shot(pair[1])
	level.close_room()
	level.converse("solar")
	await shot("solar")
	for i in 3:
		level.advance()
	await shot("solar_fala")
	level.close_room()
	level.converse("presa")
	await shot("presa")
	if "--quick" in OS.get_cmdline_user_args():
		quit()
		return
	level.close_room()
	level.w["stage"] = "canil"
	for turn in 4:
		for i in 10:
			for id in level.Room.ALL:
				level.enter_room(id)
				await process_frame
				level.close_room()
		for i in 10:
			await process_frame
		print("Visitas ", (turn + 1) * 40, " | texturas ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " MB, nós ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for turn in 4:
		game.close_mission()
		game.enter("winter")
		for i in 10:
			await process_frame
		print("Trocas ", turn + 1, " | texturas ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " MB, nós ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://room-shots.json"))
	quit()
