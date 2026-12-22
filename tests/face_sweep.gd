extends SceneTree
## Moves every control of the face room to both ends, measures how much of the
## face changes and photographs it: build/controles_<n>.png, each control a
## pair, lowest and highest. Needs a window. After --: "perfil" from the side.

const Features = preload("res://scripts/characters/features.gd")
const TILE := 200
const COLUMNS := 12
## Small by nature: a mark, hairs, a dip of two millimetres.
const FINE := {"mole": 0.01, "lash_long": 0.04, "bow_deep": 0.04}

var room: CanvasLayer
var failures := 0
var sheet: Image
var place := 0
var page := 0


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	root.size = Vector2i(1280, 720)
	var panel: CanvasLayer = load("res://scripts/ui/panel.gd").new()
	root.add_child(panel)
	room = load("res://scripts/ui/face_room.gd").new()
	root.add_child(room)
	room.outfit = ["corte", "ninguem"]
	room.open(panel, Features.clean(null), Features.clean(null))
	room.she.visage.restless = false
	room.set_physics_process(false)
	room.she.rotation.y = 1.45 if "perfil" in OS.get_cmdline_user_args() else -0.45
	sheet = _blank()
	for i in 30:
		room.she.animate(0, 1 / 60.0)
		await process_frame
	var rest := await _shot()
	# Two pictures of the same face must agree, or nothing below means anything.
	var noise := _changed(rest, await _shot())
	print("ruído ", snappedf(noise, 0.01), "%")
	if noise > 0.02 or rest.get_pixel(rest.get_width() / 2, rest.get_height() / 2).r < 0.3:
		print("FALHA: referência inválida")
		quit(1)
		return
	var number := 1
	for group: Array in Features.FEATURES.values() + Features.MOVEMENTS.values():
		for one: Array in group:
			var control: Control = room._sliders.get(one[0], room._moves.get(one[0]))
			var worst := INF
			var best := 0.0
			for high in [false, true]:
				if one[2] == null:
					control.color_changed.emit(Color("2e8b3c") if high else Color("6b3a1e"))
				else:
					control.value = one[3] if high else one[2]
				var shot := await _shot()
				var amount := _changed(rest, shot)
				# Where she already is at one end, only the other can change her.
				var start: float = 0.0 if one[2] == null else (one[4] if one.size() > 4 else load("res://scripts/characters/face.gd").NEUTRAL[one[0]])
				if one[2] == null or not is_equal_approx(start, one[3] if high else one[2]):
					worst = minf(worst, amount)
					best = maxf(best, amount)
				_paste(shot)
				room.undo()
			# From the side much is hidden: there the pictures are the check.
			var ok: bool = worst > 0.0 and best > (0.0 if "perfil" in OS.get_cmdline_user_args() else FINE.get(one[0], 0.20))
			failures += int(not ok)
			print("%2d  %-13s %-24s muda %5.2f%% a %5.2f%% %s" % [number, one[0], one[1], worst, best, "" if ok else "  FALHA: quase não muda"])
			number += 1
	var back := _changed(rest, await _shot())
	if back > 0.05:
		failures += 1
		print("FALHA: desfazer não devolveu o rosto, ", back)
	_save()
	print("controles: %d, %d falhas" % [number - 1, failures])
	quit(1 if failures else 0)


func _blank() -> Image:
	return Image.create(TILE * COLUMNS, TILE * 6, false, Image.FORMAT_RGB8)


## Only the face, once the feeling has settled; the hair does not count.
func _shot() -> Image:
	var visage: RefCounted = room.she.visage
	for i in 90:
		visage.move(room.mood, 1.0, 1 / 30.0, 0.0)
	await process_frame
	await process_frame
	var picture: Image = room.camera.get_parent().get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	var side := int(picture.get_height() * 0.78)
	return picture.get_region(Rect2i((picture.get_width() - side) / 2, int(picture.get_height() * 0.15), side, side))


## Percentage of the points that differ visibly.
func _changed(a: Image, b: Image) -> float:
	var one := a.get_data()
	var two := b.get_data()
	var count := 0
	for i in range(0, one.size() - 2, 6):
		if maxi(absi(one[i] - two[i]), maxi(absi(one[i + 1] - two[i + 1]), absi(one[i + 2] - two[i + 2]))) > 7:
			count += 1
	return 600.0 * count / one.size()


func _paste(shot: Image) -> void:
	var small: Image = shot.duplicate()
	small.resize(TILE, TILE, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(small, Rect2i(0, 0, TILE, TILE), Vector2i(place % COLUMNS, place / COLUMNS) * TILE)
	place += 1
	if place == COLUMNS * 6:
		_save()


func _save() -> void:
	page += 1
	sheet.save_png("res://build/controles%s_%d.png" % ["_perfil" if "perfil" in OS.get_cmdline_user_args() else "", page])
	sheet = _blank()
	place = 0
