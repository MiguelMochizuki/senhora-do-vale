extends SceneTree
## Screenshots of every stop of the road, on the ground and in conversation.
## Run with a window: --script tests/road_shots.gd

const State = preload("res://scripts/persistence/world_state.gd")

var game: Node


func _initialize() -> void:
	run.call_deferred()


func shot(id: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/estrada_%s.png" % id)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.ui.veil.still = true
	game.save_path = "user://road-shots.json"
	game.playing = true
	game.state.result = "vigiada"
	game.state["harry_na_escolta"] = true
	game.eyrie.leave(["Mya"], true)
	game.enter("road")
	for id: String in ["portoes", "montanhas", "estalagem", "corvo", "gemeas", "gargalo", "fosso", "estrada"]:
		game.mission.r.talked = false
		game.state.banner = id != "gargalo"
		game.mission.arrive(id)
		game.resume()
		for i in 30:
			await physics_frame
		await shot(id)
		var from := Time.get_ticks_usec()
		for i in 90:
			await process_frame
		print("%-10s %.1f FPS" % [id, 90e6 / (Time.get_ticks_usec() - from)])
		if game.mission.host:
			game.body.position = game.mission.host.position + Vector3(0, 0, 1.7)
			await physics_frame
			game.mission.command("interact")
			for i in 6:
				if game.duel.line(game.mission.story.graph[id][0] + "-001").who and game.director.performer == game.mission.host:
					break
				game.mission.advance()
			await shot(id + "_fala")
	game.mission.r.stop = "montanhas"
	game.mission.r.talked = true
	game.mission.r.chase = "corvos"
	game.mission.arrive("montanhas")
	game.resume()
	for rider in game.mission.hunters:
		rider.position.z -= 18
	game.view.yaw = 0.7
	await shot("fuga")
	game.view.pitch = -0.1
	game.view.yaw = PI
	await shot("fuga_atras")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://road-shots.json"))
	quit()
