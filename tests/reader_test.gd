extends SceneTree
## Every page she can read fits the screen, whatever serif the computer has:
## Georgia on Windows, wider letters elsewhere. No word may get lost.

const FONTS: Array[String] = ["Georgia", "DejaVu Serif", "Verdana"]
const SIZES: Array[int] = [20, 24]

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", detail)


func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	game.save_path = "user://reader-test.json"
	root.add_child(game)
	await physics_frame
	for face in FONTS:
		game.ui.serif.font_names = PackedStringArray([face])
		for size in SIZES:
			game.ui.font_size = size
			var sheets_seen := 0
			for id: String in game.reader.texts:
				var entry: Dictionary = game.reader.texts[id]
				var sheets: Array = game.reader.pages(id)
				var whole: String = (entry.note + "\n\n" if entry.note else "") + entry.text
				check(words("\n\n".join(sheets)) == words(whole), "palavras de %s em %s %d" % [id, face, size])
				for part in sheets.size():
					game.reader.show(id, part, game.resume)
					await process_frame
					await process_frame
					sheets_seen += 1
					var card: Rect2 = game.ui.card.get_global_rect()
					check(Rect2(0, 0, 1280, 720).encloses(card), "%s %d em %s %d: %d" % [id, part, face, size, int(card.size.y)])
			print(face, " ", size, ": ", sheets_seen, " páginas")
	print("Reader failures ", failures)
	game.queue_free()
	await process_frame
	quit(failures)


func words(text: String) -> PackedStringArray:
	return text.replace("\n", " ").split(" ", false)
