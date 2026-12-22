extends SceneTree
## The face room in a window of its own, for the face she has before any
## player changes it: data/characters/rosto.json.
## Opens with atelie.cmd, or godot --script tools/face_room.gd
## After --: "foto" takes build/atelie.png, "folha" photographs every
## expression in build/expressoes.png. Neither keeps anything.

const Room = preload("res://scripts/ui/face_room.gd")
const Features = preload("res://scripts/characters/features.gd")

var room := Room.new()


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var asked := OS.get_cmdline_user_args()
	root.title = "O rosto de Eleonora"
	root.size = Vector2i(1500, 844)
	if asked.is_empty():
		root.move_to_center()
	var panel := preload("res://scripts/ui/panel.gd").new()
	root.add_child(panel)
	panel.hide()
	panel.card.hide()
	room.sheet_path = "res://assets/concept/eleonora_expressoes.png"
	room.leave_text = "Fechar"
	room.note = "Este é o rosto com que o jogo começa."
	root.add_child(room)
	room.open(panel, Features.official(), Features.clean(null))
	if "folha" in asked:
		await _all_moods()
	elif "foto" in asked:
		for i in 40:
			await process_frame
		root.get_texture().get_image().save_png("res://build/atelie.png")
		quit()
	else:
		room.changed.connect(
			func(face: Dictionary) -> void:
				if not Features.write(face, Features.OFFICIAL):
					room.said.text = "Não consegui guardar."
		)
		room.closed.connect(quit)
		# The window's own button also keeps what was just changed.
		root.close_requested.connect(room.leave)
		auto_accept_quit = false


## Every expression on one picture, to compare with Bebel's sheet.
func _all_moods() -> void:
	var glass: SubViewport = room.camera.get_parent()
	room.she.visage.restless = false
	room.set_physics_process(false)
	var tile := Vector2i(500, 500)
	var picture := Image.create(tile.x * 5, tile.y * 3, false, Image.FORMAT_RGB8)
	var i := 0
	for id: String in Features.MOODS:
		room.choose(id)
		room.she.rotation.y = 0.0 if id == "neutral" else -0.25
		for k in 90:
			room.she.animate(0, 1 / 60.0)
			if k % 3 == 0:
				await physics_frame
		await process_frame
		await process_frame
		var shot := glass.get_texture().get_image()
		shot.convert(Image.FORMAT_RGB8)
		var side := mini(shot.get_width(), shot.get_height())
		shot = shot.get_region(Rect2i((shot.get_width() - side) / 2, 0, side, side))
		shot.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
		picture.blit_rect(shot, Rect2i(Vector2i.ZERO, tile), Vector2i(i % 5, i / 5) * tile)
		i += 1
	picture.save_png("res://build/expressoes.png")
	quit()
