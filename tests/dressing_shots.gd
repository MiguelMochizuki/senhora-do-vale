extends SceneTree
## Captures the wardrobe page to build/guarda_*.png.


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1280, 720)
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.playing = true
	game.pause_game()
	await snap("pausa", 10)
	game.open_wardrobe()
	await snap("azul", 80)
	game.dressing.wear_dress("corte")
	await snap("corte", 80)
	game.dressing.wear_dress("winterfell")
	game.dressing.closer()
	await snap("perto", 80)
	game.free()
	quit()


func snap(name: String, frames: int) -> void:
	for i in frames:
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/guarda_%s.png" % name)
