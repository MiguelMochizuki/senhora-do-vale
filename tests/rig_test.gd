extends SceneTree
## Feet that do not slide and gestures that reach, in every tone.

var failures := 0
var worst_slip := 0.0
var worst_gap := 0.0
var samples := 0
var folder := "res://build/rig/"


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr(context)


func sole(actor: Node3D, i: int) -> Vector3:
	var bones: Skeleton3D = actor.limbs.skeleton
	var ankle := bones.find_bone("AnkleA" if i == 0 else "AnkleB")
	# Blender bones point head to tail along +Y, and the ankle bone points down.
	return bones.global_transform * (bones.get_bone_global_pose(ankle) * (Vector3.UP * 0.061))


## How far planted feet slide and sink at a speed.
func measure(actor: Node3D, speed: float) -> void:
	var held := [false, false]
	var last := [Vector3.ZERO, Vector3.ZERO]
	actor.rotation.y = PI
	actor.position = Vector3(0, 0, 6)
	for tick in 115:
		actor.position.z -= speed / 60
		actor.animate(speed, 1.0 / 60)
		for i in 2:
			var now := sole(actor, i)
			if actor.footing.planted[i]:
				worst_gap = maxf(worst_gap, absf(now.y))
				if held[i]:
					samples += 1
					worst_slip = maxf(worst_slip, now.distance_to(last[i]))
			held[i] = actor.footing.planted[i]
			last[i] = now


func run() -> void:
	var film := "--frames" in OS.get_cmdline_user_args()
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	await physics_frame
	var hero: Node3D = game.hero
	for person in [hero, game.eyrie.actors[0], game.eyrie.actors[1]]:
		check(person.limbs.skeleton.get_bone_count() == 12, "Membros")
		check(person.cloth.skeleton != null and person.woven_cape.skin != null, "Tecido")
	var walker := preload("res://scripts/characters/actor.gd").new("Lothor")
	game.add_child(walker)
	var rider := preload("res://scripts/characters/actor.gd").new("Mya")
	for escort in [walker, rider]:
		check(escort.cloth.skeleton != null and escort.woven_cape != null and escort.woven_cape.skin != null, "Tecido da escolta " + escort.name)
	rider.free()
	for speed in [1.575, 3.4, 6.0]:
		measure(walker, speed)
	check(samples > 100 and worst_slip < 0.002 and worst_gap < 0.002, "Apoio")
	print("Contato | amostras ", samples, " deslizamento mm ", worst_slip * 1000, " altura mm ", worst_gap * 1000)
	game.start()
	game.resume()
	game.set_process_input(false)
	game.set_physics_process(false)
	game.ui.hud.hide()
	game.body.position = Vector3(0, 0, 4)
	hero.rotation.y = PI
	walker.position = Vector3(1.1, 0, 4)
	var tones := ["firme", "doce", "frio", "irônico"]
	var poses: Array[Vector3] = []
	if film:
		DirAccess.make_dir_recursive_absolute(folder)
	for frame in 360:
		if frame < 96:
			var speed := 1.575 if frame < 50 else 3.4
			game.body.position.z -= speed / 30
			walker.position.z = game.body.position.z - 0.45
			walker.animate(speed, 1.0 / 30)
			hero.animate(speed, 1.0 / 30)
			game.view.position = game.body.position + Vector3(3.55, 1.1, 1.8 - 3.6 * frame / 96)
			game.view.look_at(game.body.position + Vector3(0.45, 0.91, -0.15))
			game.view.fov = 47
		else:
			var slot := floori((frame - 96) / 66.0)
			var tick := (frame - 96) % 66
			if tick == 0:
				walker.hide()
				game.body.position = Vector3(0, 0, -11)
				game.state = game.State.fresh()
				game.eyrie.timing = false
				game.eyrie.interact("Mindinho")
				# Scene 1.2 offers one answer in each tone, in this order.
				game.eyrie.beat_lines = []
				game.eyrie.advance()
				check(game.eyrie.beat_options[slot].tone == tones[slot], "Ordem dos tons")
				game.eyrie.pick(slot)
			hero.animate(0, 1.0 / 30)
			game.eyrie.actors[0].animate(0, 1.0 / 30)
			if tick == 21:
				check(hero.tone == tones[slot], "Tom")
				var palm: Vector3 = hero.to_local(hero.wrists[1].global_position)
				# Bodice front is near z 0.16, mantle collar near 0.20.
				for wrist: Node3D in hero.wrists:
					var at: Vector3 = hero.to_local(wrist.global_position)
					if absf(at.x) < 0.16 and at.y > 1.0 and at.y < 1.36:
						check(at.z > 0.19, "Mão dentro do corpo " + tones[slot] + " " + str(at))
				for earlier in poses:
					check(palm.distance_to(earlier) > 0.025, "Gestos distintos")
				poses.append(palm)
			if tick == 64:
				check(hero.tone == "" and game.state.duel.tones.size() == 1, "Uma jogada " + tones[slot] + " " + hero.tone + " " + str(game.state.duel.tones))
		await process_frame
		if film:
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_jpg(folder + "%04d.jpg" % frame, 0.96) == OK, "Imagem")
	print("Gestos ", poses, " falhas ", failures)
	quit(int(failures > 0))
