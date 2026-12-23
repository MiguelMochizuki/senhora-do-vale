extends "res://scripts/missions/mission.gd"
## Mission 3: Winterfell. The yard, its rooms and passages, the household's
## eyes, and the ways out. Lines are the book's; see winter_story.gd.

const Actor = preload("res://scripts/characters/actor.gd")
const Story = preload("res://scripts/missions/winterfell/winter_story.gd")
const Memory = preload("res://scripts/missions/winterfell/memory.gd")
const HALL := "Grande Salão"
const KENNELS := "Canil"
const KITCHEN := "Cozinha"
const WOOD := "Bosque Sagrado"
const TOMB := "Criptas"
const WALL := "Muralha"
const GALLERY := "Galeria"
const ROOM := "Quarto das crianças"
const SPOTS := {HALL: Vector3(0, 0, -16), KENNELS: Vector3(11, 0, -6), KITCHEN: Vector3(-11, 0, -6),
	WOOD: Vector3(-11, 0, 8), TOMB: Vector3(11, 0, 8), WALL: Vector3(0, 0, 18), GALLERY: Vector3(0, 0, -9), ROOM: Vector3(-6, 0, 0)}
const TARGET := {"chegada": HALL, "solar": HALL, "galeria": GALLERY, "canil": KENNELS, "cozinha": KITCHEN, "bosque": WOOD,
	"guarda": WALL, "pedra": ROOM, "presa": ROOM}
const MEMORIES := {"arco": KENNELS, "torta": KITCHEN, "robb": WOOD, "portao": WOOD}
## Stages in which what she does in the yard can give her away.
const WATCHED := ["canil", "cozinha", "bosque", "escolha", "guarda"]
## Who works behind each door, by role, from the middle of the room.
const WORKERS := {KITCHEN: {"Lavadeira": Vector3(-1.5, 0, -1.5), "Ajudante": Vector3(-1.5, 0, 0.1)}, KENNELS: {"Menino": Vector3(1.7, 0, 0.6)}}
## Speakers whose name in the book is not their role.
const VOICES := {"VELHA NAN DA LAVANDERIA": "Lavadeira", "AJUDANTE": "Ajudante", "MENINO DO CANIL": "Menino", "GUARDA MAGRO": "Sentinela"}
const GOLD := Color("ffd98a")
const RED := Color("ff6a52")
const READINGS := {GALLERY: "L1", KITCHEN: "L2", ROOM: "L3", HALL: "L4", WALL: "L5"}

var story := Story.new()
var w: Dictionary
var cast := {}
var patrol: Node3D
## Those of WORKERS in the room she is in.
var workers := {}
var household := preload("res://scripts/ai/winter_house.gd").new()
var observer := ""
var watch := false
## Role to the mark over his head.
var signs := {}
var quiet := 0.0
var loaded := false

const Passage = preload("res://scripts/missions/eyrie/passage.gd")
const Room = preload("res://scripts/missions/winterfell/winter_room.gd")

var room: Room
var passage: Passage
var falling := 0.0
var mini: CanvasLayer
var trail: Array[Vector3] = []


## Enters the mission where the save stopped.
func begin(owner_game: Node) -> void:
	game = owner_game
	add_child(preload("res://scripts/missions/winterfell/winter_castle.gd").new())
	var fresh: bool = not game.state.has("winter")
	story.bind(game.state)
	w = story.w
	if fresh:
		game.body.position = Vector3(0, 0, 15)
		game.body.velocity = Vector3.ZERO
		game.view.yaw = 0.0
		game.hero.rotation.y = PI
	for role in ["Roose", "Ramsay", "Theon", "Sentinela"]:
		var person := Actor.new(role)
		cast[role] = person
		add_child(person)
	patrol = cast.Sentinela
	place_cast()
	if w.get("passage", ""):
		enter_passage(w.passage, true)
	elif w.get("indoors", "") in Room.ALL:
		enter_room(w.indoors, true)
	elif w.stage == "pedra":
		# Saves from before the bedroom had walls.
		enter_room(ROOM)
	loaded = true
	if not w.exit.is_empty():
		outcome()
	elif w.stage == "presa":
		converse("presa")
	elif bed_due():
		game.bedtime.open("norte_" + w.stage, false, morning)
	else:
		if fresh:
			checkpoint()
		resume()


## Puts everyone in place for the current stage.
func place_cast() -> void:
	trail.clear()
	if not household.is_inside_tree():
		cast["Criada"] = Actor.new("Criada")
		add_child(cast.Criada)
		add_child(household)
		household.setup(get_child(0).walls, cast, w)
		game.steps.heard.connect(_overheard)
		for role: String in household.WATCH:
			signs[role] = _sign(cast[role])
	household.calm()
	for role: String in household.POSTS:
		household.restore(role)
	if not room and not passage:
		cast.Roose.show()
		cast.Ramsay.show()
	if w.stage == "galeria":
		# On the parapet, waiting for her.
		cast.Ramsay.position = SPOTS[GALLERY] + Vector3(1.0, 0, -0.7)
		cast.Ramsay.rotation.y = -0.6
	var place := theon_at()
	cast.Theon.position = SPOTS[place] + Vector3(0.8, 0, -0.8)
	# Behind a door he is only there for whoever opens it.
	cast.Theon.visible = place not in Room.ALL or w.get("indoors", "") == place
	if place in Room.ALL:
		cast.Theon.position = Room.SITE + Room.HEART + Vector3(0.7, 0, -0.9)
	if place == HALL:
		cast.Theon.position = Vector3(0, 0, -17.9)
	cast.Theon.rotation.y = PI if place == WALL else 0.0
	if w.stage == "guarda":
		cast.Theon.position = game.body.position + Vector3(0.85, 0, -0.35)
		cast.Theon.position.y = 0
		trail.append(game.body.position)


## Where Theon is. He eats in the kitchen and sleeps in the kennels, so she
## also finds him there while that room still has something to remind him of.
func theon_at() -> String:
	if room:
		for id: String in MEMORIES:
			if MEMORIES[id] == room.kind and id not in w.memories and can_recall(id):
				return room.kind
	return {"chegada": HALL, "cozinha": KITCHEN, "bosque": WOOD, "escolha": WOOD, "guarda": WALL}.get(w.stage, KENNELS)


## The mark that fills over a guard's head as he grows suspicious.
func _sign(person: Node3D) -> Label3D:
	var mark := Label3D.new()
	mark.position.y = 2.25
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = true
	mark.pixel_size = 0.0011
	mark.font_size = 44
	mark.outline_size = 12
	mark.hide()
	person.add_child(mark)
	return mark


## Snow with a cross of worn slabs; the hall has boards and a rug
## (tools/winter.py).
func ground(at: Vector3) -> String:
	if passage:
		return passage.ground(at - Passage.ORIGIN)
	if room:
		return room.ground(at - Room.SITE)
	if at.z < -10 and absf(at.x) < 7:
		return "tapete" if absf(at.x) < 1.6 and at.z > -19.2 else "madeira"
	var slabs := absf(at.x) < 2 or (absf(at.x) < 12 and (absf(at.z + 6) < 1 or absf(at.z - 8) < 1))
	return "pedra" if slabs else "neve"


func act() -> void:
	if passage:
		use_passage()
	else:
		interact(nearby())


func may_sneak() -> bool:
	return true


func may_jump() -> bool:
	return w.stage != "pedra"


func resume() -> void:
	game.resume()


func heading() -> String:
	return "Winterfell"


func map_page() -> void:
	game.ui.page("Winterfell   /   Pátio", "Norte   •   Grande Salão e Galeria\nOeste   •   Cozinha e quarto das crianças\nLeste   •   Canil\nSudoeste   •   Bosque Sagrado\nSudeste   •   Criptas\nSul   •   Muralha e portão\n\n" + objective(), {"Voltar": resume})


func journal() -> void:
	var text := "%s\nNome   %d / 100    •    Olhos   %d / 5\n\n" % [objective(), w.name, w.eyes]
	for id: String in w.memories:
		text += "◆  " + Memory.TITLES[id] + "\n"
	if w.cost:
		text += "\nAcordo com Roose   •   " + w.cost
	game.ui.page("Diário   /   Winterfell", text, {"Lembranças escritas": readings, "Mapa": map_page, "Voltar": resume})


func readings() -> void:
	var choices := {}
	for id: String in READINGS.values():
		if id in game.state.get("lidos", []):
			choices[game.reader.texts[id].title] = game.reader.show.bind(id, 0, readings)
	choices["Voltar"] = journal
	game.ui.page("Lembranças", "As páginas encontradas em Winterfell." if choices.size() > 1 else "Procure pelas páginas no pátio.", choices)


## Shows a page found in the castle and remembers it was read.
func read_page(id: String) -> void:
	var found: Array = game.state.get("lidos", [])
	if id not in found:
		found.append(id)
		game.state["lidos"] = found
		checkpoint()
	game.reader.show(id, 0, resume)


func checkpoint() -> void:
	game.state["theon_nome"] = w.name
	game.state["olhos_bolton"] = w.eyes
	keep_place()


func marks() -> Array:
	if passage:
		return _passage_marks()
	if room:
		var look := mark(room.kind, Room.SITE + Room.HEART)
		look.text = "Olhar em volta"
		return [look, mark("Sair", Room.SITE + Vector3(0, 0, Room.DOOR), 0.9, 1.4)]
	return SPOTS.keys().map(func(label: String) -> Dictionary: return mark(label, SPOTS[label]))


## The lever while it is shut, and the way out.
func _passage_marks() -> Array:
	var way := mark("Sair da passagem", Passage.ORIGIN + Vector3(0, 0, -7.8), 0.8, 1.4 if passage.kind != "muralha" else -4.0)
	if passage.kind == "muralha" or passage.open:
		return [way]
	return [mark("Soltar a grade", Passage.ORIGIN + Vector3(2.32 if passage.kind == "criptas" else -2.32, 0, 2), 1.65, 1.3)]


## The place within reach, or "". Any point of the doorway leads out.
func nearby() -> String:
	if room and game.body.position.z - Room.SITE.z > Room.DOOR - 0.9:
		return "Sair"
	return super()


## What to do next, by stage and place.
func objective() -> String:
	if passage:
		return passage.prompt(game.body.position - Passage.ORIGIN)
	if w.stage == "escolha":
		return "Negocie no salão ou leve Theon às criptas ou à muralha."
	if w.stage == "guarda":
		return "Siga com Theon até o portão sul. Evite a sentinela."
	var label: String = TARGET[w.stage]
	if room:
		return Story.TITLES[w.stage] + ("" if room.kind == label else "   •   " + label + "   •   Saia pela porta")
	var delta: Vector3 = SPOTS[label] - game.body.position
	var direction := ""
	if delta.length() > 2.5:
		direction = ["N", "NE", "L", "SE", "S", "SO", "O", "NO"][posmod(roundi(atan2(delta.x, -delta.z) / (PI / 4)), 8)]
	return "%s   •   %s   %s   %d m" % [Story.TITLES[w.stage], label, direction, roundi(delta.length())]


## Objective, eyes, Nome, and what E does here.
func hud() -> void:
	if passage:
		game.ui.hud.text = {"pedra": "A passagem secreta", "criptas": "As criptas", "muralha": "A queda na neve"}[passage.kind] + "   •   " + objective()
		return
	var place := nearby()
	if room and place != "Sair":
		place = "Olhar em volta" if place else ""
	var hint := Controls.text("{interact}   •   " + place if place else "{sneak}   Passo leve     {map}   Mapa     {journal}   Diário     {pause}   Pausa")
	game.ui.hud.text = objective() + "\nOlhos dos Bolton   " + "◆".repeat(int(w.eyes)) + "◇".repeat(5 - int(w.eyes)) + "     Nome   %d" % w.name
	game.ui.hud.text += "\n" + _wary(hint)
	if not watch:
		for id: String in MEMORIES:
			if can_recall(id) and id not in w.memories:
				game.ui.hud.text += "\nLembrança   •   " + Memory.TITLES[id] + "   /   " + MEMORIES[id]
				break
	game.ui.hud.text += warning()


## Who suspects her, how much and from which side; [param hint] otherwise.
func _wary(hint: String) -> String:
	var role: String = household.wariest()
	if watch:
		return "Sob vigilância   •   " + observer + (_meter(observer) if role else "") + "   •   Afaste-se ou caminhe devagar"
	if not role:
		return hint
	var to: Vector3 = cast[role].position - game.body.position
	var turn := angle_difference(game.view.yaw, atan2(-to.x, -to.z))
	var side: String = ["à frente", "à esquerda", "atrás", "à direita"][posmod(roundi(turn / (PI / 2)), 4)]
	var doing: String = {"calmo": "desconfia", "atento": "desconfia", "procura": "procura"}[household.senses[role].mode]
	return "%s %s, %s%s\n%s" % [role, doing, side, _meter(role), hint]


func _meter(role: String) -> String:
	var full := ceili(household.senses[role].level * 5)
	return "   " + "▮".repeat(full) + "▯".repeat(5 - full)


func _mark(role: String) -> void:
	var sense: RefCounted = household.senses[role]
	var mark: Label3D = signs[role]
	mark.visible = sense.level > 0.04
	mark.text = "?" if sense.mode == "procura" else ("!" if sense.level > 0.7 else "◆")
	mark.modulate = Color(GOLD.lerp(RED, smoothstep(0.35, 0.9, sense.level)), clampf(sense.level * 4, 0.3, 1))


## One tick: the household, who sees her, and Theon behind her.
func step(dt: float) -> void:
	if not loaded:
		return
	if passage:
		if not game.ui.card.visible and passage.kind != "pedra":
			follow_path(dt)
		return
	var exploring: bool = not game.ui.card.visible
	for person: Node3D in workers.values():
		person.ambient_motion(0, dt)
	for role: String in cast:
		var person: Node3D = cast[role]
		if role == "Theon" and exploring and w.stage == "guarda":
			follow_path(dt)
			continue
		var speed := 0.0
		if exploring and role in household.POSTS:
			if role not in ["Ramsay", "Roose"] or w.stage not in ["chegada", "solar", "galeria"]:
				speed = household.walk(role, dt, w.eyes)
		if game.director.performer == person or person.position.distance_squared_to(game.body.position) < 196:
			person.ambient_motion(speed, dt)
	if not exploring:
		return
	w.clock += dt * (1 + 0.065 * w.eyes)
	observer = "" if room else household.witness(game.body.position, w.eyes, Controls.held("sneak"), [game.body.get_rid()])
	var seen := not observer.is_empty()
	var active: bool = w.stage in WATCHED and not room
	watch = seen and active
	_judge(dt, active)
	if seen or household.wariest():
		return
	quiet += dt
	if quiet > 28:
		quiet = 0
		story.effect("eyes:-1")


## How much what she does weighs for whoever sees her from [param distance],
## from 0 to 1.
func _conduct(distance: float) -> float:
	if w.stage == "guarda":
		# With Theon at her side there is no innocent walk.
		return 1.0 if distance < 2.3 or not Controls.held("sneak") else 0.3
	if Controls.held("run") and Controls.direction():
		return 1.0
	return 0.7 if distance < 2.3 else 0.0


## Lets each guard judge what he sees now.
func _judge(dt: float, active: bool) -> void:
	for role: String in household.WATCH:
		var sense: RefCounted = household.senses[role]
		var distance: float = cast[role].position.distance_to(game.body.position)
		var seen: bool = active and household.sees(role, game.body.position, w.eyes, Controls.held("sneak"), [game.body.get_rid()])
		var near := lerpf(1.0, 0.35, clampf((distance - 2.0) / 4.0, 0, 1))
		if sense.feel(dt, seen, game.body.position, _conduct(distance) * near * (1 + 0.08 * w.eyes) * Nights.notice(game.state)):
			suspicion()
			if w.stage == "presa":
				return
		_mark(role)


func _overheard(who: Node3D, floor_kind: String, force: float) -> void:
	if who == game.hero and w.stage in WATCHED and not room and not passage:
		household.hear(game.body.position, floor_kind, force)


## Theon walks where she walked, so he never cuts through a wall.
func follow_path(dt: float) -> void:
	var companion: Node3D = cast.Theon
	var point: Vector3 = game.body.position
	if not passage:
		point.y = 0
	if trail.is_empty() or point.distance_to(trail.back()) > 0.32:
		trail.append(point)
	var speed := 0.0
	if trail.size() > 3:
		var direction := trail.front() as Vector3
		direction.y = companion.position.y
		direction -= companion.position
		speed = minf(5.8, direction.length() / dt)
		companion.position += direction.normalized() * speed * dt
		companion.rotation.y = lerp_angle(companion.rotation.y, atan2(direction.x, direction.z), minf(dt * 10, 1))
		if direction.length() <= speed * dt + 0.01:
			trail.pop_front()
	if passage and passage.kind == "muralha":
		if companion.position.z < 0.46 and companion.position.y > -5.2:
			if falling == 0:
				falling = 3.0
			falling -= 18 * dt
			companion.position.y = maxf(-5.2, companion.position.y + falling * dt)
		if companion.position.y <= -5.2:
			falling = 0
	companion.animate(speed, dt, falling != 0, falling)


## A guard was certain. Five eyes mean capture.
func suspicion() -> void:
	story.effect("eyes:1")
	if w.eyes >= 5:
		story.capture()
		watch = false
		converse("presa")


## What happens at a place of the castle.
func interact(place: String) -> void:
	if not place:
		return
	if place == "Sair":
		if w.stage == "pedra":
			game.ui.page(ROOM, "A porta está trancada por fora.", {"Voltar": resume})
		else:
			leave_room()
			place_cast()
			checkpoint()
			resume()
		return
	if watch and place in [KENNELS, KITCHEN, WOOD, TOMB]:
		suspicion()
		if w.stage != "presa":
			game.ui.page(place, "Sua aproximação foi vista. Espere a ronda passar.", {"Recuar": resume})
		return
	if place in Room.ALL and not room:
		enter_room(place)
		checkpoint()
		resume()
		return
	if w.stage == "pedra":
		if place == ROOM:
			game.ui.page(ROOM, "Encontre a passagem atrás da parede.", {"Primeira pedra": resume, "Segunda pedra": resume, "Terceira pedra": converse.bind("pedra")})
		else:
			game.ui.page("Hóspede", "Procure a passagem no quarto das crianças.", {"Voltar": resume})
		return
	var actions := {}
	if TARGET.get(w.stage, "") == place:
		actions[Story.TITLES[w.stage]] = converse.bind(w.stage)
	if place in READINGS:
		var page: String = READINGS[place]
		actions["Ler   •   " + game.reader.texts[page].title] = read_page.bind(page)
	if w.stage in ["canil", "cozinha", "bosque", "escolha"]:
		# She would not say it in front of him.
		if place == KITCHEN and not w.get("bread", 0) and theon_at() != KITCHEN:
			actions["Ouvir a lavadeira"] = converse.bind("pao")
		if place == HALL and not w.get("grain", 0):
			actions["Escutar atrás da porta"] = converse.bind("trigo")
		if place == KENNELS and not w.get("dogs", 0):
			actions["Falar com o menino"] = converse.bind("menino")
		for id: String in MEMORIES:
			if MEMORIES[id] == place and id not in w.memories and can_recall(id):
				actions["Lembrança   •   " + Memory.TITLES[id]] = recall.bind(id)
	if w.stage == "escolha":
		if place == HALL:
			actions["Negociar com Roose"] = converse.bind("barganha")
		if place == TOMB and w.name >= 45:
			actions["Descer com Theon"] = converse.bind("criptas")
		if place == WALL:
			actions["Subir à muralha"] = converse.bind("muralha" if w.name >= 65 else "hesita")
		if place == WOOD and w.name >= 50 and not w.get("named", 0):
			actions["Dizer o nome dele"] = converse.bind("nome")
	var info := objective()
	if w.stage == "canil" and place == KENNELS and w.eyes >= 3 and not w.get("dogs", 0) and not w.get("bread", 0):
		actions.erase(Story.TITLES[w.stage])
		info = "O canil está vigiado. Fale com o menino ou procure a lavadeira na cozinha."
	if w.stage == "escolha" and place == HALL and w.eyes >= 3 and not w.get("grain", 0) and not w.get("favor", 0):
		actions.erase("Negociar com Roose")
		info = "A audiência foi negada. Escute atrás da porta para descobrir o que oferecer."
	if w.stage == "escolha" and place == TOMB and w.name < 45:
		info = "Theon ainda não quer descer. Recorde o passado com ele. Nome necessário   •   45"
	actions["Voltar"] = resume
	game.ui.page(place, info, actions)


## Whether a memory fits the present stage.
func can_recall(id: String) -> bool:
	match id:
		"arco": return w.stage in ["cozinha", "bosque", "escolha"]
		"torta": return w.stage in ["bosque", "escolha"]
		"robb": return w.stage in ["bosque", "escolha"] and "torta" in w.memories
		"portao": return w.stage == "escolha"
	return false


## Opens a memory as a small game.
func recall(id: String) -> void:
	if id in w.memories or not can_recall(id):
		return
	game.ui.veil.scene()
	game.ui.page("Lembrança", Memory.TITLES[id], {})
	mini = Memory.new()
	add_child(mini)
	mini.begin(id, remembered.bind(id))


## A completed memory raises his Nome through its conversation.
func remembered(success: bool, id: String) -> void:
	game.ui.veil.scene()
	if success and id not in w.memories:
		w.memories.append(id)
		converse(id)
	else:
		resume()


## Starts a scene, moving people where it happens.
func converse(id: String) -> void:
	if id == "guarda":
		patrol.position = Vector3(-1.4, 0, 18.6)
		patrol.rotation.y = PI
		cast.Theon.position = Vector3(0.75, 0, 17.1)
		cast.Theon.rotation.y = PI
	if id in ["criptas", "muralha", "hesita"]:
		# He goes with her to the door, or to the foot of the stair.
		cast.Theon.position = SPOTS[TOMB if id == "criptas" else WALL] + Vector3(0.8, 0, -0.8)
		look_at_her(cast.Theon)
	if id == "trigo":
		# Behind the door: only their voices.
		cast.Roose.hide()
		cast.Ramsay.hide()
	for person: Node3D in workers.values():
		look_at_her(person)
	if id in ["solar", "barganha"]:
		enter_room(Room.SOLAR)
		seat_roose(Room.HEART, Room.HEART + Vector3(0, 0, 1.9))
	elif id == "presa":
		enter_room(ROOM)
		seat_roose(Vector3(0, 0, 3.3), Vector3(0, 0, 1.2))
		# He came in by the door: look that way, past her shoulder.
		game.view.yaw = PI
		game.follow()
	story.open(id)
	if id == "guarda" and w.route == "barganha":
		story.queue.erase(1)
	advance()


func look_at_her(person: Node3D) -> void:
	var toward: Vector3 = game.body.position - person.global_position
	person.rotation.y = atan2(toward.x, toward.z)


func choose(label: String) -> void:
	story.choose(label)
	advance()


## The next line, choice or end of a scene.
func advance() -> void:
	var id := story.next()
	if id:
		var line: Dictionary = game.duel.line(id)
		var cue: Array = game.director.cue_of(line)
		var code: String = cue[0] if cue else line.who
		var role: String = code.split(" (")[0].capitalize()
		var speaker: Node3D = cast.get(role)
		if role == "Eleonora":
			speaker = game.hero
		if code in VOICES:
			speaker = workers.get(VOICES[code], cast.get(VOICES[code]))
		if speaker and speaker.is_visible_in_tree():
			game.director.portrait(speaker, game.duel.feeling(line, "desconfiada" if role == "Roose" else "neutral"), line.who != "", line)
		else:
			game.director.reset()
			game.follow()
		var text := spoken_text(line)
		game.ui.speech(line.name if line.name else "Winterfell", text, {"Continuar": advance})
		return
	if story.choices:
		offer(story.choices.keys(), choose)
		return
	if story.scene == "guarda":
		converse(story.confrontation())
		return
	if story.scene == "pedra":
		w["stage"] = w.get("return_stage", "escolha")
		enter_passage("pedra")
		quiet = 0
	if w.stage == "presa":
		story.capture()
		w["return_stage"] = "escolha"
		converse("presa")
		return
	if story.scene in ["criptas", "muralha", "hesita"] and w.stage == "guarda" and not w.exit:
		enter_passage(w.route)
	if room and room.kind == Room.SOLAR:
		leave_room()
	place_cast()
	if w.exit:
		story.publish()
	checkpoint()
	if w.exit:
		outcome()
	elif bed_due():
		game.bedtime.open("norte_" + w.stage, false, morning)
	else:
		resume()


## Whether a night passes before the stage that has just begun.
func bed_due() -> bool:
	return "norte_" + w.stage in Nights.WINTER_BEDS and w.stage != w.get("slept", "")


func morning() -> void:
	w["slept"] = w.stage
	checkpoint()
	resume()


## The last picture of the mission and its page.
func outcome() -> void:
	game.director.reset()
	cast.Theon.visible = w.exit != "ficou"
	game.hero.global_position = Vector3(0, 0, 17)
	game.hero.rotation.y = 0
	cast.Theon.position = Vector3(0.85, 0, 16.7)
	cast.Theon.rotation.y = 0
	game.view.position = Vector3(1, 2, 11)
	game.view.look_at(Vector3(3, 1, 18))
	var condition: String = {"redimido": "Disse o próprio nome", "fragil": "Ao lado de Eleonora", "ficou": "Ficou em Winterfell"}.get(w.exit, "")
	var report: String = "Rota   •   " + w.route.capitalize() + "\nTheon   •   " + condition + "\nNome   •   " + str(w.name)
	if w.cost:
		report += "\nPreço do acordo   •   " + w.cost
	report += "\n\nFim da Missão 3."
	if not saving:
		report += "\nFalha ao salvar."
	game.ui.page("Winterfell   /   Desfecho", report, {"Seguir para o norte": game.bedtime.open.bind("norte_saida", true, game.enter.call_deferred.bind("wall")), "Menu principal": game.menu})


## Rooms stand apart from the courtyard, which is hidden meanwhile. The
## household keeps its rounds outside.
func enter_room(kind: String, restoring: bool = false) -> void:
	game.ui.veil.scene()
	if room:
		room.free()
	w["indoors"] = kind
	room = Room.new()
	add_child(room)
	room.build(kind)
	workers.clear()
	for role: String in WORKERS.get(kind, {}):
		var person := Actor.new(role)
		room.add_child(person)
		person.position = WORKERS[kind][role]
		person.rotation.y = -PI / 2
		workers[role] = person
	watch = false
	household.calm()
	get_child(0).hide()
	for role: String in cast:
		cast[role].visible = false
	if not restoring:
		game.body.position = Room.SITE + Room.ENTRY
		game.body.velocity = Vector3.ZERO
		game.view.yaw = 0
		game.hero.rotation.y = PI
	place_cast()


func leave_room() -> void:
	game.ui.veil.scene()
	var door: String = HALL if room.kind == Room.SOLAR else room.kind
	close_room()
	game.body.position = SPOTS[door]
	game.body.velocity = Vector3.ZERO
	game.view.yaw = {KITCHEN: -PI / 2, KENNELS: PI / 2}.get(door, PI)
	game.hero.rotation.y = game.view.yaw + PI


func close_room() -> void:
	if not room:
		return
	room.free()
	workers.clear()
	room = null
	w["indoors"] = ""
	get_child(0).show()
	for actor: Node3D in cast.values():
		actor.show()


## Roose across the table from her.
func seat_roose(at: Vector3, hers: Vector3) -> void:
	var roose: Node3D = cast.Roose
	var turn := hers - at
	roose.show()
	roose.position = Room.SITE + at
	roose.rotation.y = atan2(turn.x, turn.z)
	game.body.position = Room.SITE + hers
	game.hero.rotation.y = roose.rotation.y + PI


## Into the hidden passage of this kind.
func enter_passage(kind: String, restoring: bool = false) -> void:
	game.ui.veil.scene()
	close_room()
	w["passage"] = kind
	passage = Passage.new()
	add_child(passage)
	passage.build(kind, w.get("unlocked", false))
	watch = false
	household.calm()
	falling = 0
	get_child(0).hide()
	for role: String in cast:
		cast[role].visible = role == "Theon" and kind != "pedra"
	if not restoring:
		game.body.position = Passage.ORIGIN + Passage.START
		game.body.velocity = Vector3.ZERO
		game.view.yaw = 0
		game.hero.rotation.y = PI
	else:
		var local: Vector3 = game.body.position - Passage.ORIGIN
		cast.Theon.position = game.body.position + Vector3(0.65, 0, 0.42)
		cast.Theon.position.y = -5.2 if kind == "muralha" and local.z < 0.4 else 0
		cast.Theon.position.x = clampf(cast.Theon.position.x, 94.2, 97.8)
		trail.clear()
		trail.append(game.body.position)


## The gate, or the way out.
func use_passage() -> void:
	var local: Vector3 = game.body.position - Passage.ORIGIN
	if passage.kind != "muralha" and not passage.open:
		if passage.reachable(local):
			passage.unseal(true)
			w["unlocked"] = true
			checkpoint()
		return
	if local.z >= -7:
		return
	var prison := passage.kind == "pedra"
	if not prison and cast.Theon.position.distance_to(game.body.position) > 2.6:
		return
	passage.queue_free()
	passage = null
	w.erase("passage")
	w.erase("unlocked")
	get_child(0).show()
	for actor: Node3D in cast.values():
		actor.show()
	game.body.position = Vector3(-6, 0, -3) if prison else Vector3(0, 0, 16.7)
	game.body.velocity = Vector3.ZERO
	game.view.yaw = 0 if prison else PI
	game.hero.rotation.y = game.view.yaw + PI
	place_cast()
	checkpoint()
	resume()
