extends SceneTree
## Walk, run, jump and landing without jolts; --frames writes a film.

const FRAMES := "res://build/motion/"

var errors := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	if not ok:
		printerr(label)
		errors += 1


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func run() -> void:
	var render := "--frames" in OS.get_cmdline_user_args()
	if render:
		DirAccess.make_dir_recursive_absolute(FRAMES)
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.start()
	game.resume()
	game.set_process_input(false)
	var actor: Node = game.hero
	check(actor.woven_cape != null and actor.cloth.skeleton != null and actor.limbs.skeleton != null, "GLB e esqueletos")
	var peak := 0.0
	var landing := 0.0
	var stride_angle := 0.0
	var gesture := 0.0
	for frame in 360:
		match frame:
			0:
				game.body.position = Vector3(0, 0, 6)
				game.view.yaw = 0
				game.view.pitch = -0.11
				game.view.zoom = 3.2
			12: key(KEY_W, true)
			47: key(KEY_SHIFT, true)
			57: key(KEY_SPACE, true)
			60: key(KEY_SPACE, false)
			93: key(KEY_SHIFT, false)
			129: key(KEY_W, false)
			144:
				check(game.eyrie.nearest() == "Mindinho", "Percurso " + str(game.body.position))
				game.eyrie.interact("Mindinho")
			216:
				game.eyrie.timing = false
				game.eyrie.beat_lines = []
				game.eyrie.advance()
			232: game.eyrie.pick(0)
		await process_frame
		peak = maxf(peak, game.body.position.y)
		landing = maxf(landing, actor.impact)
		stride_angle = maxf(stride_angle, actor.knees[0].rotation.x)
		if frame > 216 and frame < 288:
			gesture = maxf(gesture, -actor.elbows[1].rotation.x)
		if render:
			await RenderingServer.frame_post_draw
			var code := root.get_texture().get_image().save_jpg(FRAMES + "%04d.jpg" % frame, 0.96)
			check(code == OK, "Gravação do quadro")
	check(peak > 0.55 and landing > 0.5, "Salto e aterrissagem")
	check(stride_angle > 1.0 and gesture > 1.5, "Flexão e gesto")
	check(actor.gait < 0.01 and actor.flight < 0.01, "Repouso")
	print("Movimento | altura %.2f, impacto %.2f, joelho %.2f, cotovelo %.2f, falhas %d" % [peak, landing, stride_angle, gesture, errors])
	quit(int(errors > 0))
