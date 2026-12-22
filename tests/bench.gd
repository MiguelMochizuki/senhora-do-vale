extends SceneTree
## Time actual simulation callbacks, excluding rendering, boot and scene import.


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	for i in 4:
		await physics_frame
	game.playing = true
	game.resume()
	for z: float in [11.0, 0.0, -11.0]:
		game.body.position = Vector3(0, 0, z)
		var timings: Array[float] = []
		for i in 100:
			var start := Time.get_ticks_usec()
			game._physics_process(1.0 / 60.0)
			if i >= 10:
				timings.append(float(Time.get_ticks_usec() - start) / 1000)
		timings.sort()
		print("z %.0f | CPU ms/tick median %.2f p95 %.2f" % [z, timings[45], timings[85]])
	quit()
