extends SceneTree
## Plays Mindinho's conversation with the camera on and keeps a picture of the
## lines asked for, in build/cena_*.png. Needs a window.
## Usage: -- [ids]; without them, the moves around the board.

const MOVES := ["1.2-001", "1.2-002", "1.2-012", "1.2-015", "1.3a-001", "1.4-000", "1.4-001", "1.4-013", "1.6-000", "1.6-003", "1.6-008", "1.6-012", "1.6-017", "1.7-012", "1.8-004", "1.9d-007"]

var game: Node


func _initialize() -> void:
	run()


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	game.title.leave()
	game.playing = true
	game.resume()
	game.body.dress({"penteado": "folha"})
	game.body.position = Vector3(0, 0, -11)
	var eyrie: Node = game.eyrie
	var ids: Array = OS.get_cmdline_user_args()
	eyrie.host = eyrie.actors[0]
	eyrie.vale.board.open(game.director, eyrie.host, game.hero, false)
	for id: String in ids if ids else MOVES:
		var entry: Dictionary = game.duel.line(id)
		entry["id"] = id
		eyrie.perform(entry)
		game.ui.speech(entry.name, entry.text, {"Continuar": game.resume})
		game.ui.finish()
		for part in 2:
			for tick in 62 if part else 45:
				await process_frame
			root.get_texture().get_image().save_png("res://build/cena_%s_%d.png" % [id, part])
		for tick in 100:
			await process_frame
	quit()
