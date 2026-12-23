extends CanvasLayer
## A playable memory: four small games drawn over a stage of figures
## (memory_stage.gd). Reports success or giving up to whoever opened it.

const Controls = preload("res://scripts/core/controls.gd")
const TITLES := {"arco": "O arco", "torta": "A torta na torre", "robb": "O lugar de Robb", "portao": "O portão do bosque"}
const HINTS := {
	"arco": "Com a mão esquerda, solte a corda quando o ponteiro cruzar a faixa dourada.\nClique ou pressione {jump}.",
	"torta": "Clique na torta para dividir. Deixe entre 55% e 65% para Eleonora, à esquerda.\nMova a faca sobre a torta com o mouse.",
	"robb": "Abra espaço no centro para Robb. Clique nas cadeiras vizinhas ao vão\npara deslizá-las. Junte as três nos lugares indicados em dourado.",
	"portao": "Passe pelo portão antes que se feche. Use as setas ou clique em uma casa\nvizinha. Desvie dos obstáculos e alcance a saída dourada em 8 passos."
}
## The same, for who plays with a controller.
const PAD_HINTS := {
	"arco": "Com a mão esquerda, solte a corda quando o ponteiro cruzar a faixa dourada.\nAperte {jump}.",
	"torta": "Leve a faca com a alavanca esquerda e corte com {jump}.\nDeixe entre 55% e 65% para Eleonora, à esquerda.",
	"robb": "Abra espaço no centro para Robb. Escolha uma cadeira vizinha ao vão com a\nalavanca e deslize com {jump}. Junte as três nos lugares em dourado.",
	"portao": "Passe pelo portão antes que se feche. Ande com a alavanca ou o direcional.\nDesvie dos obstáculos e alcance a saída dourada em 8 passos."
}
const WAYS := {"ui_left": Vector2i.LEFT, "ui_right": Vector2i.RIGHT, "ui_up": Vector2i.UP, "ui_down": Vector2i.DOWN,
	"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT, "move_forward": Vector2i.UP, "move_back": Vector2i.DOWN}
const INK := Color("0a1728")
const GOLD := Color("efc586")
const PAPER := Color("fff1d4")
const BLUE := Color("557799")
const BLOCKS := [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 0), Vector2i(5, 2)]
const EXIT := Vector2i(6, 1)

var stage := preload("res://scripts/missions/winterfell/memory_stage.gd").new()
var canvas := Control.new()
var memory := ""
var callback: Callable
var phase := 0.0
var cut := 640.0
var seats: Array[int] = []
## The chair under the keys or the stick; -1 until they are used.
var chosen := -1
var rider := Vector2i.ZERO
var steps := 0
var failed := false
var finished := false
var resolving := 0.0
var hidden_world := false
var font := SystemFont.new()


## Opens memory [param id]; [param done] receives whether it was completed.
func begin(id: String, done: Callable) -> void:
	layer = 80
	callback = done
	memory = id
	if not TITLES.has(id):
		finish(false)
		return
	font.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	var frame := SubViewportContainer.new()
	add_child(frame)
	frame.size = Vector2(1280, 720)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1280, 720)
	frame.add_child(view)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(stage)
	hidden_world = not get_viewport().disable_3d
	get_viewport().disable_3d = true
	stage.build(id, BLOCKS)
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(paint)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	restart()


func _exit_tree() -> void:
	if hidden_world:
		get_viewport().disable_3d = false


## Tries again from the start.
func restart() -> void:
	failed = false
	phase = 0
	cut = 640
	seats = [1, 0, 0, 2, 3]
	chosen = -1
	rider = Vector2i(0, 1)
	steps = 0
	stage.sync(self, 0)
	canvas.queue_redraw()


func finish(ok: bool) -> void:
	if finished:
		return
	finished = true
	set_process_input(false)
	callback.call(ok)
	queue_free()


func _process(delta: float) -> void:
	if finished:
		return
	if resolving > 0:
		resolving = maxf(0.0, resolving - delta)
		stage.sync(self, delta)
		stage.resolve(1.0 - resolving / 0.48)
		if resolving == 0:
			finish(true)
		return
	if memory == "torta" and not failed:
		cut = clampf(cut + Input.get_axis("ui_left", "ui_right") * 160 * delta, 495, 785)
	if memory == "arco" and not failed:
		phase = fmod(phase + delta * 2.0, TAU)
		canvas.queue_redraw()
	stage.sync(self, delta)


func pointer() -> float:
	return 640 - 280 * cos(phase)


## Lets the arrow go: it hits inside the golden band.
func release() -> void:
	if absf(pointer() - 640) <= 58:
		resolving = 0.48
	else:
		failed = true


## Cuts the pie at [param x]; she must get 55% to 65% of the area.
func slice_at(x: float) -> void:
	cut = clampf(x, 495, 785)
	var u := (cut - 640) / 145
	var share := 0.5 + (asin(u) + u * sqrt(maxf(0, 1 - u * u))) / PI
	if share >= 0.55 and share <= 0.65:
		resolving = 0.48
	else:
		failed = true


## Moves a chair into the gap beside it.
func slide(index: int) -> void:
	if index < 0 or index >= 5 or seats[index] == 0:
		return
	for dest in [index - 1, index + 1]:
		if dest >= 0 and dest < 5 and seats[dest] == 0:
			seats[dest] = seats[index]
			seats[index] = 0
			break
	if seats == [0, 1, 2, 3, 0]:
		resolving = 0.48


## One step through the wood.
func move(direction: Vector2i) -> void:
	var next := rider + direction
	if direction.length_squared() != 1 or next in BLOCKS or not Rect2i(0, 0, 7, 3).has_point(next):
		return
	rider = next
	steps += 1
	if rider == EXIT:
		resolving = 0.48
	elif steps >= 8:
		failed = true


## A push of the keys or of the stick.
func go(way: Vector2i) -> void:
	if memory == "portao":
		move(way)
	elif memory == "robb" and way.x:
		chosen = clampi(chosen + way.x, 0, 4)


## Does by key what a click does at the arrow, the knife or the chosen chair.
func confirm() -> void:
	match memory:
		"arco": release()
		"torta": slice_at(cut)
		"robb":
			if chosen >= 0:
				slide(chosen)


func _input(event: InputEvent) -> void:
	if finished or memory.is_empty():
		return
	get_viewport().set_input_as_handled()
	Controls.notice(event)
	if resolving > 0:
		return
	var action := Controls.pressed(event, ["ui_cancel", "pause", "retry", "jump", "interact"] + WAYS.keys())
	if action in ["ui_cancel", "pause"]:
		finish(false)
	elif action == "retry":
		restart()
	elif action and not failed:
		if WAYS.has(action):
			go(WAYS[action])
		else:
			confirm()
	elif event is InputEventMouseMotion and memory == "torta" and not failed and not Controls.with_pad:
		cut = clampf(event.position.x, 495, 785)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if Rect2(360, 626, 260, 53).has_point(p):
			restart()
		elif Rect2(660, 626, 260, 53).has_point(p):
			finish(false)
		elif not failed:
			match memory:
				"arco": release()
				"torta":
					if p.distance_to(Vector2(640, 339)) <= 145:
						slice_at(p.x)
				"robb":
					if p.y > 205 and p.y < 477:
						slide(floori((p.x - 240) / 160))
				"portao":
					move(Vector2i(((p - Vector2(290, 190)) / 100).floor()) - rider)
	if not finished:
		canvas.queue_redraw()


func caption(value: String, y: float, size: int = 22, color: Color = PAPER, x: float = 640) -> void:
	canvas.draw_string(font, Vector2(x - 620, y), value, HORIZONTAL_ALIGNMENT_CENTER, 1240, size, color)


func box(x: float, y: float, w: float, h: float, c: Color) -> void:
	canvas.draw_rect(Rect2(x, y, w, h), c)


## Draws the page over the stage.
func paint() -> void:
	box(0, 0, 1280, 158, INK)
	box(0, 503, 1280, 217, INK)
	canvas.draw_rect(Rect2(30, 28, 1220, 664), GOLD, false, 1.0)
	caption("W I N T E R F E L L     /     L E M B R A N Ç A", 85, 16, GOLD)
	caption(TITLES[memory], 140, 39)
	match memory:
		"arco":
			box(350, 449, 580, 10, BLUE)
			box(582, 442, 116, 24, GOLD)
			var x := pointer()
			canvas.draw_line(Vector2(x, 286), Vector2(x, 480), INK, 9)
			canvas.draw_line(Vector2(x, 286), Vector2(x, 480), PAPER, 4)
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, 267), Vector2(x - 12, 296), Vector2(x + 12, 296)]), GOLD)
		"torta":
			caption("Eleonora", 474, 22, PAPER, 352)
			caption("Theon", 474, 22, PAPER, 928)
		"robb":
			for i in 5:
				var x := 320 + i * 160
				box(x - 68, 438, 136, 5, GOLD if i in [1, 2, 3] else BLUE)
				if i == chosen:
					canvas.draw_rect(Rect2(x - 72, 284, 144, 164), PAPER, false, 3)
				if seats[i] == 0:
					continue
				caption(["", "Eleonora", "Robb", "Theon"][seats[i]], 309, 18, PAPER, x)
		"portao":
			box(1040, 180, 150, 58, INK)
			caption("%d / 8" % steps, 218, 24, GOLD, 1115)
	if failed:
		caption("A lembrança se desfez. Tente outra vez.", 560, 25, GOLD)
	else:
		var hints: PackedStringArray = Controls.text((PAD_HINTS if Controls.with_pad else HINTS)[memory]).split("\n")
		caption(hints[0], 545)
		caption(hints[1], 582)
	for x in [490, 790]:
		box(x - 130, 626, 260, 53, Color("20374b"))
		caption(Controls.text("Recomeçar  [{retry}]" if x == 490 else "Voltar  [{pause}]"), 661, 21, PAPER, x)
