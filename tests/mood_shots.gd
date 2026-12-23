extends SceneTree
## Every feeling of Eleonora on one sheet: build/emocoes.png. Needs a window.
## Run with --script tests/mood_shots.gd -- roupa+penteado

const CELL := Vector2i(640, 700)
const COLUMNS := 5
## Name on the sheet, feeling, and another mixed into it.
const MOODS := [
	["Serena", "neutral", ""], ["Sorriso discreto", "discreto", ""], ["Feliz", "feliz", ""], ["Rindo", "sorridente", ""], ["Terna", "terna", ""],
	["Surpresa", "surpresa", ""], ["Desconfiada", "desconfiada", ""], ["Determinada", "determinada", ""], ["Irritada", "irritada", ""], ["Com raiva", "raiva", ""],
	["Triste", "triste", ""], ["Decepcionada", "decepcionada", ""], ["Com medo", "medo", ""], ["Com nojo", "nojo", ""], ["Saudade", "terna", "triste"],
]


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = CELL
	root.content_scale_size = CELL
	root.msaa_3d = Viewport.MSAA_4X
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("b9b3a8")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe3ee")
	air.environment.ambient_light_energy = 0.9
	root.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -20, 0)
	sun.light_color = Color("fff1da")
	sun.light_energy = 1.1
	root.add_child(sun)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	var words := Label.new()
	words.add_theme_font_override("font", serif)
	words.add_theme_font_size_override("font_size", 38)
	words.add_theme_color_override("font_color", Color("2b2430"))
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = Vector2(0, CELL.y - 74)
	words.size = Vector2(CELL.x, 60)
	var band := ColorRect.new()
	band.color = Color("ece5d8")
	band.position = Vector2(0, CELL.y - 84)
	band.size = Vector2(CELL.x, 84)
	root.add_child(band)
	root.add_child(words)
	var look := "costume+vale"
	for given in OS.get_cmdline_user_args():
		look = given
	var actor: Node3D = load("res://scripts/characters/actor.gd").new("Eleonora")
	actor.wear(look.get_slice("+", 0), look.get_slice("+", 1))
	root.add_child(actor)
	actor.rotation.y = 0.18
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 15.5
	await process_frame
	var rows := ceili(MOODS.size() / float(COLUMNS))
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in MOODS.size():
		words.text = MOODS[i][0]
		actor.expression(MOODS[i][1])
		actor.visage.also = MOODS[i][2]
		actor.visage.also_strength = 0.6 if MOODS[i][2] else 0.0
		for k in 60:
			await physics_frame
			actor.animate(0, 1 / 60.0)
		# Between two blinks.
		actor.clock = 1.0
		actor.animate(0, 0)
		camera.position = Vector3(0, actor.head.global_position.y + 0.005, 1.85)
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLUMNS, i / COLUMNS) * CELL)
	sheet.save_png("res://build/emocoes.png")
	quit()
