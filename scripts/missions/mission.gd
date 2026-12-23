extends Node3D
## What the game asks of every mission, and what they all do alike.
##
## The game knows only this contract, never which mission is open. A new one
## extends this file, overrides what differs and enters catalog.gd.

const Controls = preload("res://scripts/core/controls.gd")
const State = preload("res://scripts/persistence/world_state.gd")
const Nights = preload("res://scripts/persistence/nights.gd")

## What the player may ask of a mission outside a page.
const COMMANDS := ["pause", "interact", "map", "journal", "mount"]

## Height of a circle over somebody's head.
const OVERHEAD := 2.2

var game: Node
## False when the last save failed.
var saving := true


## Builds the mission from game.state, new or saved.
func begin(owner_game: Node) -> void:
	game = owner_game


## The page is about to close and the player has control again.
func resumed() -> void:
	pass


# --- each frame -----------------------------------------------------------


## The world, which goes on even while a page is open.
func step(_dt: float) -> void:
	pass


## Eleonora while a page is open.
func rest(dt: float) -> void:
	game.hero.animate(0, dt)


## Eleonora while the player has control.
func drive(dt: float) -> void:
	game.move_player(dt)


## Writes the text over the picture.
func hud() -> void:
	pass


## Whether she can walk softly here.
func may_sneak() -> bool:
	return false


func may_jump() -> bool:
	return true


## First and last hour of the clock here; see nights.gd.
func hours() -> Vector2:
	return Nights.DAY


## What the floor is made of at [param _at], among the grounds of steps.gd.
func ground(_at: Vector3) -> String:
	return "pedra"


# --- keys and pages -------------------------------------------------------


## The name of the mission on its own pages.
func heading() -> String:
	return ""


## What to do next.
func objective() -> String:
	return ""


# --- where she can act ----------------------------------------------------


## Everywhere she can do something now, as mark() rows. The game draws a
## circle over each.
func marks() -> Array:
	return []


## One of marks(): [param label] is what nearby() answers within
## [param reach] metres of [param at]; the circle floats [param lift] above.
func mark(label: String, at: Vector3, reach: float = 2.6, lift: float = 1.2) -> Dictionary:
	return {"label": label, "text": label, "at": at, "reach": reach, "lift": lift}


## The label of the nearest mark within reach, or "".
func nearby() -> String:
	var found := ""
	var best := INF
	for row: Dictionary in marks():
		var distance: float = ((row.at - game.body.position) * Vector3(1, 0, 1)).length()
		if distance < row.reach and distance < best:
			best = distance
			found = row.label
	return found


## What interacting does here.
func act() -> void:
	pass


## Whether the map and the diary must wait.
func busy() -> bool:
	return false


## Answers one of COMMANDS.
func command(action: String) -> void:
	match action:
		"pause": pause()
		"interact": act()
		"map":
			if not busy(): map_page()
		"journal":
			if not busy(): journal()


func pause() -> void:
	game.ui.page(heading(), objective(), {"Retomar": game.resume, "Salvar": game.save_game, "Carregar": game.load_page,
		"Guarda-roupa": game.open_wardrobe, "Configurações": game.settings.page, "Menu principal": game.menu})


func map_page() -> void:
	pass


func journal() -> void:
	pass


## The answers she can give; [param reply] receives the one chosen.
func offer(labels: Array, reply: Callable) -> void:
	var actions := {}
	for label: String in labels:
		actions[label] = reply.bind(label)
	game.ui.speech("Eleonora", "Escolha uma resposta.", actions)


## A line of the book with its stage direction.
func spoken_text(line: Dictionary) -> String:
	return ("(" + line.dir + ") " if line.dir else "") + line.text


# --- saving ---------------------------------------------------------------


func checkpoint() -> void:
	keep_place()


## Saves with where she stands. A mission that must not reopen anywhere
## names a [param spot], written only when she is [param settled].
func keep_place(spot: String = "", settled: bool = true) -> void:
	var p: Vector3 = game.body.position
	game.state.pos = [p.x, p.y, p.z]
	game.state.yaw = game.view.yaw
	if spot and settled:
		game.state[spot] = [p.x, p.y, p.z]
	saving = State.save(game.state, game.save_path)
	if spot:
		game.state.erase(spot)


## What the HUD adds when the last save failed.
func warning() -> String:
	return "" if saving else "\nFalha ao salvar. Tente novamente pelo menu."
