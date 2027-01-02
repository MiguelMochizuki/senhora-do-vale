extends Node3D
## The game: which mission is open, the saved journey and the pages outside
## the missions. What happens in the world belongs to the open mission
## (mission.gd); this file never asks which one it is.

const State = preload("res://scripts/persistence/world_state.gd")
const Controls = preload("res://scripts/core/controls.gd")
const Catalog = preload("res://scripts/missions/catalog.gd")
const Mission = preload("res://scripts/missions/mission.gd")
const Eyrie = preload("res://scripts/missions/eyrie/eyrie.gd")
const Player = preload("res://scripts/core/player.gd")
const View = preload("res://scripts/core/view.gd")
const Wardrobe = preload("res://scripts/characters/wardrobe.gd")
const Nights = preload("res://scripts/persistence/nights.gd")
const Bedtime = preload("res://scripts/ui/bedtime.gd")
const Features = preload("res://scripts/characters/features.gd")
## How she wears her hair until the player changes it.
const FIRST_HAIR := "folha"

var ui := preload("res://scripts/ui/panel.gd").new()
var reader := preload("res://scripts/ui/reader.gd").new(ui)
var settings := preload("res://scripts/core/settings.gd").new()
var body := Player.new()
var hero: Node3D = body.hero
var view := View.new()
var title := preload("res://scripts/core/title.gd").new()
var director := preload("res://scripts/dialogue/direction.gd").new()
var music := preload("res://scripts/core/sound.gd").new()
var steps := preload("res://scripts/core/steps.gd").new(self)
var duel := preload("res://scripts/dialogue/duel.gd").new()
var state := State.fresh()
var save_path: String = State.FILE
var library := preload("res://scripts/persistence/library.gd").new()
var bedtime := Bedtime.new(self)
## Her bad dreams, one for each night she sleeps, in order.
var dreams: Array = Bedtime.read()
var playing := false
## The Eyrie stays built, out of the tree while a later mission is open.
var eyrie := Eyrie.new()
var mission: Mission = eyrie
var dressing: CanvasLayer
var face_room: CanvasLayer


func _ready() -> void:
	add_child(body)
	add_child(eyrie)
	eyrie.begin(self)
	add_child(view)
	add_child(director)
	director.setup(view)
	add_child(music)
	add_child(steps)
	add_child(ui)
	director.listen(ui)
	add_child(title)
	title.setup(self)
	settings.setup(view, ui, music, leave_settings)
	restore(State.fresh())
	menu()


func _exit_tree() -> void:
	if mission != eyrie:
		eyrie.free()


# --- the title and the journey --------------------------------------------


## The title page.
func menu() -> void:
	ui.night.hide()
	if playing:
		ui.veil.scene()
	close_mission()
	director.reset()
	eyrie.clear_departure()
	playing = false
	if not title.on:
		title.enter()
	ui.page(ui.TITLE, "Ato I     •     303 DC", {
		"Novo jogo": create, "Continuar": continue_latest, "Carregar partida": load_page,
		"Configurações": settings.page, "Créditos": credits, "Sair": get_tree().quit})


func credits() -> void:
	ui.page("Para Bebel", "De Miguel, para quem sabe que, para a gente se encontrar, às vezes basta que alguém nos encontre primeiro.\n\nUma história feita por fãs, para fãs, sem fins comerciais. Feita em Godot.", {"Voltar": menu})


func leave_settings() -> void:
	if playing:
		pause_game()
	else:
		menu()


## A new journey, in a file of its own, with the face made for it if any.
func start(face: Dictionary = {}) -> void:
	ui.veil.scene()
	title.leave()
	close_mission()
	if library.managed(save_path):
		save_path = library.new_path()
	if state.departed:
		eyrie.renew()
	var journey := State.fresh()
	journey["penteado"] = FIRST_HAIR
	if face:
		journey["rosto"] = face
	restore(journey)
	playing = true
	eyrie.open_dream()


## Puts the world [param data] describes back on stage.
func restore(data: Dictionary) -> void:
	mission.resumed()
	director.reset()
	hero.position = Vector3.ZERO
	state = data
	body.position = Vector3(data.pos[0], data.pos[1], data.pos[2])
	body.velocity = Vector3.ZERO
	view.yaw = data.yaw
	hero.rotation.y = view.yaw + PI
	body.dress(state)
	follow()


## The saved games, or the single save of the first version.
func load_page() -> void:
	if library.managed(save_path):
		library.browse(self)
		return
	var data := State.read(save_path)
	var choices := {"Voltar": pause_game if playing else menu}
	if data:
		choices["Carregar"] = reload_game
	ui.page("Partida local", summary(data) if data else "Nenhuma partida válida.", choices)


func continue_latest() -> void:
	if library.managed(save_path):
		save_path = library.latest()
	reload_game()


## Reads the file again and enters whichever mission it stopped in.
func reload_game() -> void:
	var data := State.read(save_path)
	if not data:
		load_page()
		return
	ui.veil.scene()
	title.leave()
	close_mission()
	if state.departed:
		eyrie.renew()
	restore(data)
	playing = true
	var reached := Catalog.reached(state)
	if reached == Catalog.HOME:
		eyrie.reopen()
	else:
		enter(reached)


func save_game() -> void:
	mission.checkpoint()
	ui.page("Partida salva" if mission.saving else "Falha ao salvar", summary(state), {"Voltar": pause_game})


## A few lines about a save, for its page.
func summary(data: Dictionary) -> String:
	return Catalog.summary(data)


# --- missions -------------------------------------------------------------


## Opens a mission of catalog.gd in place of the current one. Leaving the
## Eyrie starts a file of its own: the save at the Gates stays as it was.
func enter(id: String) -> void:
	if Catalog.reached(state) == Catalog.HOME and library.managed(save_path):
		save_path = library.new_path()
	ui.veil.scene()
	title.leave()
	_put_away()
	eyrie.clear_departure()
	director.reset()
	if eyrie.is_inside_tree():
		remove_child(eyrie)
	hero.position = Vector3.ZERO
	mission = Catalog.create(id)
	add_child(mission)
	mission.begin(self)


## Leaves any later mission and wakes the Eyrie.
func close_mission() -> void:
	if mission == eyrie:
		return
	_put_away()
	director.reset()
	add_child(eyrie)
	mission = eyrie
	eyrie.vale.dawn()


## Frees a later mission and undoes what it did to her and to the camera.
func _put_away() -> void:
	director.blocking.strike()
	if mission == eyrie:
		return
	mission.free()
	hero.resting = false
	hero.stance = Callable()
	hero.seated = 0.0
	view.zoom = 4.0


func pause_game() -> void:
	mission.pause()


## Closes the page and gives control back.
func resume() -> void:
	title.leave()
	mission.resumed()
	director.reset()
	director.blocking.strike()
	hero.position = Vector3.ZERO
	ui.close()
	follow()


# --- each frame -----------------------------------------------------------


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if not playing or ui.card.visible:
		return
	view.look(event)
	var action := Controls.pressed(event, mission.COMMANDS)
	if action:
		# The key that opens a page must not also answer it.
		get_viewport().set_input_as_handled()
		mission.command(action)


func _physics_process(delta: float) -> void:
	if title.on:
		return
	mission.step(delta)
	if ui.card.visible:
		mission.rest(delta)
		return
	view.gaze(delta)
	mission.drive(delta)
	mission.hud()
	Nights.pass_time(state, delta, mission.hours())
	ui.clock.text = Nights.caption(state)
	var marks := mission.marks()
	ui.markers.follow(marks, mission.nearby(), body, view, delta)
	ui.minimap.follow(marks, body, hero.global_rotation.y, view.yaw, delta)


## Walks her from the keys, with the camera behind.
func move_player(delta: float) -> void:
	body.walk(delta, view.yaw, mission.may_sneak(), mission.may_jump())
	follow(delta)


func follow(delta: float = 0) -> void:
	view.follow(body, hero.sprint, delta)


# --- her looks ------------------------------------------------------------


## Opens the face room over the current page. The face belongs to the journey.
func open_face_room() -> void:
	if is_instance_valid(face_room) and not face_room.is_queued_for_deletion():
		return
	face_room = preload("res://scripts/ui/face_room.gd").new()
	face_room.outfit = [dressing.dress, dressing.hair] if is_instance_valid(dressing) else body.worn.duplicate()
	face_room.note = "Este rosto é desta partida."
	add_child(face_room)
	face_room.changed.connect(keep_face)
	face_room.open(ui, body.face(state), Features.official())
	if is_instance_valid(dressing):
		dressing.sleep(true)
		face_room.closed.connect(dressing.sleep.bind(false))


## A new journey begins in the face room, with her as she was drawn. The story
## waits until the player is content with her.
func create() -> void:
	title.approach(_open_first_face)


## The face room of a new journey, with [param place] behind her.
func _open_first_face(place: Texture2D) -> void:
	if is_instance_valid(face_room) and not face_room.is_queued_for_deletion():
		return
	face_room = preload("res://scripts/ui/face_room.gd").new()
	face_room.backdrop = place
	face_room.outfit = ["costume", FIRST_HAIR]
	face_room.note = "É assim que ela vai entrar na história."
	face_room.leave_text = "Começar"
	face_room.back_text = "Menu"
	face_room.last = Features.read(Features.LAST)
	add_child(face_room)
	face_room.changed.connect(func(face: Dictionary) -> void: _say_kept(Features.write(face, Features.LAST)))
	face_room.closed.connect(func() -> void: start(face_room.result()))
	face_room.cancelled.connect(_back_to_title)
	face_room.open(ui, Features.official(), Features.official())


## Gives up the new journey: the camera goes back to where it was.
func _back_to_title() -> void:
	ui.veil.cross(0.5)
	title.withdraw()
	menu()


## Keeps the face at once, without saving the rest of the journey: only the
## face changes in the file, never where she is.
func keep_face(face: Dictionary) -> void:
	var ok := Features.write(face, Features.LAST)
	state["rosto"] = face
	hero.visage.sculpt(face)
	if is_instance_valid(dressing):
		dressing.look.visage.sculpt(face)
	var kept := State.read(save_path)
	if kept:
		kept["rosto"] = face
		ok = State.save(kept, save_path) and ok
	_say_kept(ok)


func _say_kept(ok: bool) -> void:
	if not ok:
		face_room.said.text = "Não consegui guardar."


## Opens the wardrobe over the current page; the choice goes to the save.
func open_wardrobe() -> void:
	if is_instance_valid(dressing) and not dressing.is_queued_for_deletion():
		return
	dressing = preload("res://scripts/ui/dressing.gd").new()
	add_child(dressing)
	dressing.chosen.connect(func(dress: String, hair: String) -> void:
		state["vestido"] = dress
		state["penteado"] = hair
		body.dress(state)
		pause_game())
	dressing.closed.connect(pause_game)
	dressing.face_wanted.connect(open_face_room)
	dressing.open(ui, Wardrobe.dress_of(state), Wardrobe.hair_of(state))
	dressing.look.visage.sculpt(body.face(state))
