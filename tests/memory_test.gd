extends SceneTree
## The four memories, solved and failed.

const Memory = preload("res://scripts/missions/winterfell/memory.gd")

var failures := 0
var outcomes: Array[bool] = []


func _initialize() -> void:
	run.call_deferred()


func record(ok: bool) -> void:
	outcomes.append(ok)


func check(ok: bool) -> void:
	if not ok:
		failures += 1


func run() -> void:
	for id in ["arco", "torta", "robb", "portao"]:
		var scene := Memory.new()
		root.add_child(scene)
		scene.begin(id, record)
		await process_frame
		check(scene.stage.is_visible_in_tree() and scene.stage.actors.size() >= 2)
		check(scene.stage.get_viewport().get_camera_3d() != null)
		if "--shots" in OS.get_cmdline_user_args():
			for tick in 6:
				await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var colors := {}
			for row in range(33, 61, 3):
				for col in range(10, 90, 3):
					colors[image.get_pixel(int(image.get_width() * col * 0.01), int(image.get_height() * row * 0.01))] = true
			check(colors.size() > 8)
			image.save_png("res://build/memory_" + id + ".png")
		match id:
			"arco":
				scene.release()
				check(scene.failed)
				scene.restart()
				scene.phase = PI / 2
				scene.release()
			"torta":
				scene.slice_at(620)
				check(scene.failed)
				scene.restart()
				scene.slice_at(663)
			"robb":
				scene.slide(0)
				scene.slide(3)
				scene.slide(4)
			"portao":
				scene.move(Vector2i.RIGHT)
				check(scene.steps == 0)
				for i in 4:
					scene.move(Vector2i.UP)
					scene.move(Vector2i.DOWN)
				check(scene.failed)
				scene.restart()
				scene.move(Vector2i.UP)
				scene.move(Vector2i.RIGHT)
				scene.move(Vector2i.RIGHT)
				scene.move(Vector2i.DOWN)
				for i in 4:
					scene.move(Vector2i.RIGHT)
		if scene.resolving > 0:
			scene._process(0.5)
		check(scene.finished)
		scene.finish(false)
	var cancel := Memory.new()
	root.add_child(cancel)
	cancel.begin("arco", record)
	cancel.finish(false)
	check(outcomes == [true, true, true, true, false])
	print("Memórias | falhas ", failures)
	quit(int(failures > 0))
