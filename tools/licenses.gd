extends SceneTree
## Writes the licence notices of Godot and of the libraries inside it, which
## must go along with every executable.
##   godot --headless --script tools/licenses.gd -- FILE


func _initialize() -> void:
	var text := "A Senhora do Vale\nPresente privado, sem fins comerciais. Não distribuir.\n\nFeito com Godot Engine %s.\n\n" % Engine.get_version_info().string
	text += Engine.get_license_text() + "\n\n"
	for part: Dictionary in Engine.get_copyright_info():
		text += part.name + "\n"
		for piece: Dictionary in part.parts:
			text += "  (c) " + "\n  (c) ".join(piece.copyright) + "\n  " + piece.license + "\n"
		text += "\n"
	var licenses := Engine.get_license_info()
	for id: String in licenses:
		text += "== " + id + " ==\n\n" + licenses[id] + "\n\n"
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_string(text)
	file.close()
	quit()
