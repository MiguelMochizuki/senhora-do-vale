extends SceneTree
## Every gesture of acting.gd on one person, in build/gesto_*.png, to be looked
## at. Needs a window. Usage: -- Eleonora [gestos]

const Actor = preload("res://scripts/characters/actor.gd")
const Acting = preload("res://scripts/characters/acting.gd")


func _initialize() -> void:
	run()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var who: String = args[0] if args else "Eleonora"
	root.size = Vector2i(420, 480)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var room := WorldEnvironment.new()
	room.environment = Environment.new()
	room.environment.background_mode = Environment.BG_COLOR
	room.environment.background_color = Color("8d95a3")
	room.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	room.environment.ambient_light_color = Color("dfe3ee")
	room.environment.ambient_light_energy = 0.8
	root.add_child(room)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	root.add_child(sun)
	var actor := Actor.new(who)
	root.add_child(actor)
	if who == "Eleonora":
		actor.wear("costume", "folha")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 30
	camera.position = Vector3(0.75, 1.45, 2.3)
	await process_frame
	camera.look_at(Vector3(0, 1.25, 0))
	for gesture: String in args.slice(1) if args.size() > 1 else Acting.all():
		actor.acting.ask(gesture)
		for tick in 110 if Acting.Musing.POSES.has(gesture) else 52:
			await physics_frame
			actor.animate(0, 1.0 / 60)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("res://build/gesto_%s_%s.png" % [who, gesture])
		actor.acting.ask("")
		for tick in 50:
			actor.animate(0, 1.0 / 60)
	quit()
