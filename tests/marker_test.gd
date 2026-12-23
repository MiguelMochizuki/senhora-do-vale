extends SceneTree
## The circles over what she can use: rings from afar, the key within reach,
## nothing through walls or over a page. With --shots and a window, pictures
## go to build/circulo_*.png.

const State = preload("res://scripts/persistence/world_state.gd")

var failures := 0
var game: Node3D


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FALHA: ", what)


func wait(frames: int) -> void:
	for i in frames:
		await physics_frame


func snap(id: String) -> void:
	if "--shots" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/circulo_%s.png" % id)


## Stands her at [param at] looking to [param yaw] and lets the rings settle.
func stand(at: Vector3, yaw: float) -> void:
	game.body.position = at
	game.body.velocity = Vector3.ZERO
	game.view.yaw = yaw
	await wait(45)


func ring(label: String) -> Dictionary:
	return game.ui.markers._rings.get(label, {"fade": 0.0, "open": 0.0})


## Enters a mission afresh, with control in her hands.
func enter(id: String, changes: Dictionary) -> void:
	game.state.merge(changes, true)
	game.enter(id)
	game.resume()
	await wait(30)


func run() -> void:
	root.size = Vector2i(1280, 720)
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path = "user://marker_test.json"
	game.eyrie.timing = false
	await physics_frame
	game.playing = true
	game.resume()
	await stand(Vector3(0, 0.02, -6), 0)
	check(ring("Mindinho").fade > 0.5 and ring("Mindinho").open == 0, "De longe, só o anel " + str(ring("Mindinho")))
	check(ring("Portões da Lua").fade == 0, "Anel longe demais")
	await snap("longe")
	await stand(Vector3(0, 0.02, -10.8), 0)
	check(ring("Mindinho").open == 1 and game.mission.nearby() == "Mindinho", "De perto, a tecla")
	await snap("perto")
	await stand(Vector3(0, 0.02, -7), PI)
	check(ring("Mindinho").fade == 0, "Anel atrás da câmera")
	game.pause_game()
	await wait(2)
	check(not game.ui.markers.visible, "Círculos sobre a página")
	game.settings.page()
	await wait(3)
	await snap("ajustes")
	game.resume()
	game.settings._toggle_marks()
	await wait(3)
	check(game.ui.markers._rings.is_empty(), "Desligar não apaga")
	game.settings._toggle_marks()
	await winter()
	await others()
	game.queue_free()
	await wait(3)
	print("Círculos: %d falhas" % failures)
	quit(failures)


## A door from afar and near, the room behind it and the way out.
func winter() -> void:
	game.state.result = "plena"
	game.eyrie.leave(["Mya"], true)
	await enter("winter", {})
	game.mission.w["stage"] = "canil"
	await stand(Vector3(4.5, 0.02, -6), -PI / 2)
	check(ring("Canil").fade > 0.5, "Canil de longe")
	await snap("canil")
	await stand(Vector3(9.3, 0.02, -6), -PI / 2)
	check(ring("Canil").open == 1, "Canil de perto")
	game.mission.interact("Canil")
	game.resume()
	await wait(45)
	check(ring("Canil").text == "Olhar em volta", "Dentro da sala")
	await snap("sala")
	var room: Vector3 = game.mission.Room.SITE
	await stand(room + Vector3(0, 0.02, 3.4), PI)
	check(game.mission.nearby() == "Sair" and ring("Sair").open == 1, "Porta da sala")


## The other three missions have a circle where their first act is.
func others() -> void:
	for id: String in ["road", "wall", "castle"]:
		await enter(id, {})
		if id != "castle":
			game.mission.arrive("gemeas" if id == "road" else "fogueira")
			game.resume()
			await wait(5)
		var rows: Array = game.mission.marks()
		check(not rows.is_empty(), "Sem círculos em " + id)
		for row: Dictionary in rows:
			await stand(row.at + Vector3(0, 0.1, 1.9), 0)
			check(ring(row.label).open == 1, "%s: %s não abriu" % [id, row.label])
			await snap(id)
