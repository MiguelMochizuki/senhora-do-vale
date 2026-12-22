extends "look_shots.gd"
## Close portraits: build/rosto_<name>.png, every expression in turn.


func run() -> void:
	root.size = Vector2i(1880, 1100)
	root.msaa_3d = Viewport.MSAA_4X
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("b9b3a8")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	root.add_child(air)
	lamp(Vector3(-35, -20, 0), 1.1, "fff1da")
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 18.5
	camera.position = Vector3(0.63, 1.38, 2.9)
	var moods := ["neutral", "neutral", "terna", "feliz", "triste", "desconfiada", "raiva", "medo"]
	for look in OS.get_cmdline_user_args():
		var cast := []
		for i in moods.size():
			var actor: Node3D = load("res://scripts/characters/actor.gd").new("Eleonora")
			actor.wear(look.get_slice("+", 0), look.get_slice("+", 1))
			root.add_child(actor)
			# The second row stands lower and nearer, before the first one's dress.
			actor.position = Vector3((i % 4) * 0.42, -0.46 * (i / 4), 0.30 * (i / 4))
			actor.rotation.y = 0.6 if i in [1, 5] else 0.0
			actor.expression(moods[i])
			cast.append(actor)
		for i in 60:
			await physics_frame
			for actor in cast:
				actor.animate(0, 1 / 60.0)
		for actor in cast:
			actor.clock = 1.0
			actor.animate(0, 0)
		await snap("res://build/rosto_%s.png" % look)
		for actor in cast:
			actor.free()
	quit()
