extends "res://scripts/missions/mission.gd"
## Mission 5: Castle Black. Takes the road's place in main.gd, as wall.gd
## does. One evening: Miguel on the steps, Jon behind his desk, then the
## yard is hers until she sits by the fire. Lines are the book's; see
## castle_story.gd.

const Actor = preload("res://scripts/characters/actor.gd")
const Wolf = preload("res://scripts/characters/wolf.gd")
const Land = preload("res://scripts/missions/castle_black/castle_land.gd")
const Story = preload("res://scripts/missions/castle_black/castle_story.gd")
const YARDS := ["patio", "castelo"]
## Rooms she can walk into during the free evening.
const VISITS := {"biblioteca": "Biblioteca", "torre": "O alto da torre", "gabinete": "Gabinete de Jon", "alto": "O alto da Muralha"}
const BARKS := ["F.5-001", "F.5-002", "F.5-004"]
## The book's own openings for the other two fires.
const GREETINGS := {"Miguel": "Miguel ergue os olhos para o céu e, desta vez, não conta nada.",
	"Theon": "Theon faz que sim com a cabeça. Por agora, é o bastante.", "Harry": "Harrold ajeita a capa e sorri."}
const FIRES := {"junto": "A mesma fogueira. Três pessoas em volta dela. Uma quarta, fora do círculo de luz.",
	"so": "A mesma fogueira. Eleonora e Miguel."}

## Where heads may be, across the screen, beside the text panel.
const FREE := Vector2(0.3, 0.7)

var story := Story.new()
var r: Dictionary
var land: Node3D
var cast := {}
var wolf: Node3D
var brothers: Array[Node3D] = []
var spoken: Array = []
var subtitle := ""
var subtitle_left := 0.0
var clock := 0.0
var fight = null
var loaded := false
## The place built now: a stop, or a room visited in the evening.
var place := ""
var view := []


## Enters the mission where the save stopped.
func begin(owner_game: Node) -> void:
	game = owner_game
	story.bind(game.state)
	r = story.r
	if r.stop == "fim":
		ending()
	else:
		arrive(r.stop, game.state.has("castle_pos"))
	loaded = true


# --- places ---------------------------------------------------------------


## Opens a stop of the evening.
func arrive(id: String, restoring: bool = false) -> void:
	if not restoring:
		r.place = ""
	r.stop = id
	game.ui.veil.scene(title())
	var where: String = {"alto": "alto", "corvo": "torre"}.get(id, id)
	if id == "castelo" and r.place:
		where = r.place
	enter(where, restoring)
	checkpoint()
	match id:
		"patio", "castelo":
			if id == "patio" and not r.talked:
				game.ui.page("Castelo Negro   /   " + title(), line("5.1-000").text, {"Continuar": game.resume})
			else:
				game.ui.page(title(), objective(), {"Continuar": game.resume})
		"escada": opening("escada", "5.2-000")
		"gabinete":
			if story.together():
				opening("gabinete", "5.3-000")
			else:
				converse("sem_theon")
		"fogueira":
			if story.test("quatro"):
				opening("fogueira", "5.7-000")
			else:
				var text: String = FIRES["junto" if story.test("junto") else "so"]
				game.ui.page(title(), text, {"Continuar": converse.bind("fogueira")})
		"alto": opening("ninguem", "R.8-000")
		"corvo": opening("corvo", "5.8-000")
		"quarto": opening("carta_pai", "5.10-000")


func opening(scene: String, id: String) -> void:
	wide()
	game.ui.speech("Castelo Negro   /   " + title(), line(id).text, {"Continuar": converse.bind(scene)})


func line(id: String) -> Dictionary:
	return game.duel.line(id)


func clear() -> void:
	game.director.reset()
	for node: Node in get_children():
		node.free()
	cast.clear()
	brothers.clear()
	wolf = null
	view = []
	game.hero.resting = false
	game.hero.stance = Callable()
	game.hero.position = Vector3.ZERO
	game.body.velocity = Vector3.ZERO
	game.view.zoom = 4.0


func person(role: String, at: Vector3, turn: float = 0.0, sit: bool = false) -> Node3D:
	var actor := Actor.new(role)
	add_child(actor)
	cast[role] = actor
	put(actor, at, turn, sit)
	return actor


## Places someone, standing or sitting; the player moves with her body.
func put(actor: Node3D, at: Vector3, turn: float, sit: bool = false) -> void:
	actor.resting = sit
	actor.stance = Callable()
	if actor == game.hero:
		game.body.position = at
		actor.position = Vector3(0, -Actor.SEAT if sit else 0.0, 0)
		actor.global_rotation.y = turn
	else:
		actor.position = at + Vector3(0, -Actor.SEAT if sit else 0.0, 0)
		actor.rotation.y = turn


func face(actor: Node3D, point: Vector3) -> void:
	actor.global_rotation.y = atan2(point.x - actor.global_position.x, point.z - actor.global_position.z)


## Brings the wolf, or moves him.
func ghost(at: Vector3, turn: float, pose: String) -> void:
	if not wolf:
		wolf = Wolf.new()
		add_child(wolf)
	wolf.position = at
	wolf.rotation.y = turn
	wolf.rest(pose)


## Builds a place and puts everyone where they belong tonight.
func enter(id: String, restoring: bool = false) -> void:
	clear()
	place = id
	land = Land.new()
	add_child(land)
	var hero: Node3D = game.hero
	var scene: String = story.offered(id) if r.stop == "castelo" else ""
	land.build("aurora" if scene == "confissao" else id)
	game.view.yaw = 0.0
	var roof: Vector3 = Land.TOWER + Vector3(0, Land.ROOF, 0)
	var top := Vector3(0, Land.WALL_TOP + 0.25, Land.WALL_Z - 4)
	match id:
		"patio":
			put(hero, Land.START, PI)
			person("Miguel", Land.STEP + Vector3(0.05, 0.0, 0), PI / 2, not r.talked)
			if r.talked:
				cast.Miguel.position = Vector3(-4.8, 0, -8.2)
			if story.together():
				person("Theon", Land.START + Vector3(1.2, 0, 1.2), PI)
			crowd()
		"castelo":
			put(hero, Vector3(4.2, 0, -10.5), -PI / 2)
			game.view.yaw = PI / 2
			if miguel_at() == "castelo":
				person("Miguel", Vector3(-4.6, 0, -7.8), 0.5)
			if story.theon_here():
				person("Theon", Vector3(-8.4, 0, 11.6), -PI / 2)
			elif story.together():
				person("Theon", Vector3(3.2, 0, 12.8), PI)
			if story.harry_here():
				person("Harry", Vector3(6.6, 0, 6.2), -PI / 2)
			crowd()
		"fogueira":
			put(hero, Land.FIRE + Vector3(1.6, 0, 0.2), -PI / 2, true)
			person("Miguel", Land.FIRE + Vector3(-1.6, 0, 0.2), PI / 2, true)
			if story.theon_here():
				person("Jon", Land.FIRE + Vector3(0.7, 0, -1.9), 0.0, true)
				if story.test("quatro"):
					person("Theon", Land.FIRE + Vector3(-0.5, 0, -1.9), 0.0, true)
				else:
					person("Theon", Land.FIRE + Vector3(3.6, 0, -5.4), -0.6)
				ghost(Land.FIRE + Vector3(1.7, 0, -2.0), -0.5, "deita")
			view = [Land.FIRE + Vector3(-1.6, 1.9, 6.4), Land.FIRE + Vector3(-2.3, 0.75, -0.6)]
		"escada":
			climb(hero, 6)
			person("Miguel", Vector3.ZERO)
			climb(cast.Miguel, 9)
			var eye: Vector3 = Land.stair(11.4).origin
			view = [Vector3(eye.x * 0.9, eye.y + 2.4, eye.z * 0.9), Land.stair(7.6).origin + Vector3(0, 1.0, 0)]
		"gabinete":
			if r.stop == "castelo":
				hearthside()
			else:
				audience()
		"biblioteca":
			put(hero, Vector3(0, 0, 5.2), PI)
			if scene:
				person("Miguel", Land.READING + Vector3(-1.05, 0, 0), PI / 2, true)
			person("Sam", Vector3(2.2, 0, 2.3), 0.0)
			view = [Land.READING + Vector3(-0.9, 1.7, 4.2), Land.READING + Vector3(-1.2, 0.75, 0)]
		"torre":
			put(hero, roof + Vector3(-1.2, 0, 2.0), PI)
			if r.stop == "corvo":
				put(hero, roof + Vector3(0.9, 0, 1.3), -2.4)
				person("Miguel", roof + Vector3(-0.5, 0, 0.9), 1.2)
				land._raven(roof + Vector3(3.55, 1.0, 0.6))
				view = [roof + Vector3(-2.6, 2.1, 4.4), roof + Vector3(-1.2, 1.2, 0.6)]
			else:
				if scene:
					person("Miguel", roof + Vector3(0, 0, -0.45), PI / 2, true)
				view = [roof + Vector3(3.6, 1.5, 2.6), roof + Vector3(0, 1.15, 1.1)]
		"alto":
			put(hero, top + Vector3(-3.0, 0, 1.0), PI / 2)
			if scene:
				person("Jon", top + Vector3(1.5, 0, 1.8), 0.0)
			view = [top + Vector3(4.6, 1.9, -2.6), top + Vector3(-0.4, 1.3, 3.2)]
			if r.stop == "alto":
				put(hero, top + Vector3(0, 0, 2.6), 0.0)
				view = [top + Vector3(3.0, 1.9, -1.4), top + Vector3(1.4, 1.4, 3.0)]
		"quarto":
			put(hero, Vector3(1.75, 0, -0.6), -PI / 2, true)
			view = [Vector3(0.2, 1.65, 2.7), Vector3(0.1, 0.85, -0.7)]
	hero.speak(false)
	if restoring and game.state.has("castle_pos"):
		var p: Array = game.state.castle_pos
		game.body.position = Vector3(p[0], p[1], p[2])
		game.view.yaw = game.state.yaw
	game.state.erase("castle_pos")


func climb(actor: Node3D, step: float) -> void:
	var at: Transform3D = Land.stair(step)
	put(actor, at.origin, at.basis.get_euler().y)


## The four by the well, one by the hall, one who walks.
func crowd() -> void:
	var four := 4 if place == "castelo" else 2
	for i in four:
		var a := i * TAU / four + 0.5
		var at: Vector3 = Land.WELL + Vector3(sin(a) * 1.5, 0, cos(a) * 1.5)
		add_brother(at, atan2(Land.WELL.x - at.x, Land.WELL.z - at.z))
	add_brother(Vector3(8.2, 0, 10.4), -PI / 2)
	add_brother(Vector3(-3, 0, 7), 0.0)


func add_brother(at: Vector3, turn: float) -> void:
	var man := Actor.new("Irmao")
	add_child(man)
	man.position = at
	man.rotation.y = turn
	brothers.append(man)


## Jon's room as it is for the second duel.
func audience() -> void:
	var here: bool = story.together()
	person("Jon", Vector3(0.5, 0, -1.1), PI)
	put(game.hero, Vector3(0.5, 0, 1.5), PI)
	ghost(Vector3(-2.7, 0, -0.9), 0.9, "deita")
	view = [Vector3(-1.9, 1.85, 4.1), Vector3(-0.9, 1.1, 0.0)]
	if here:
		person("Theon", Vector3(1.5, 0, 2.5), PI)
		person("Miguel", Vector3(-2.2, 0, 2.2), 2.2)


## The same room late at night, by the fire.
func hearthside() -> void:
	var seat: Vector3 = Land.HEARTH + Vector3(1.75, 0, 0)
	put(game.hero, Vector3(0.4, 0, 3.2), PI)
	person("Jon", seat + Vector3(0, 0, -0.95), -1.1, true)
	ghost(Land.HEARTH + Vector3(1.0, 0, -0.2), 0.1, "deita")
	view = [Vector3(0.9, 1.7, 2.6), Vector3(-2.4, 0.8, 1.0)]


## Where Miguel is now; it moves with the evening.
func miguel_at() -> String:
	for room in ["biblioteca", "torre"]:
		if story.offered(room):
			return room
	return "castelo"


# --- staging --------------------------------------------------------------


## What the book's narration asks the bodies to do, by line.
func stage(id: String) -> void:
	var hero: Node3D = game.hero
	var jon: Node3D = cast.get("Jon")
	var theon: Node3D = cast.get("Theon")
	var miguel: Node3D = cast.get("Miguel")
	match id:
		"5.1-009", "5.1-013", "5.1-018":
			miguel.resting = false
			go(miguel, Vector3(-5.5, 0, -10), PI / 2, game.body.position)
		"5.3-001", "5.6-001":
			face(jon, game.body.position)
		"5.3-012":
			go(hero, Vector3(-0.9, 0, 1.3), PI, jon.position)
			go(theon, Vector3(0.6, 0, 1.6), PI)
		"5.4a-013":
			ghost(Vector3(0.6, 0, 0.1), 0.4, "senta")
		"5.4a-017":
			put(jon, Vector3(0.5, -0.02, -1.75), 0.0)
			jon.resting = true
			jon.position.y = -0.1
		"5.4c-007":
			go(jon, Vector3(0.6, 0, 0.35), 0.0)
			go(theon, Vector3(0.6, 0, 1.5), PI)
			go(hero, Vector3(-1.0, 0, 1.2), 1.9)
		"5.4c-021":
			go(jon, Vector3(0.5, 0, -0.9), 0.0)
		"5.5-001":
			go(jon, Vector3(0.5, 0, -1.2), 0.0)
			sword()
		"5.6-002":
			embrace(hero, jon, Vector3(0.4, 0, 0.4), true)
			view = [Vector3(-1.3, 1.7, 3.3), Vector3(-0.5, 1.25, 0.2)]
		"5.6-005":
			go(hero, Vector3(0.4, 0, 0.9), PI)
			go(jon, Vector3(1.6, 0, -3.7), PI)
		"5.6-016":
			put(jon, Vector3(0.5, 0, -1.75), 0.0)
			jon.resting = true
			jon.position.y = -0.1
		"5.7-014":
			var blanket: MeshInstance3D = land.box(Land.FIRE + Vector3(2.6, 0.06, -3.4), Vector3(0.7, 0.1, 0.5), "46536f")
			blanket.name = "Manta"
			go(jon, Land.FIRE + Vector3(2.0, 0, -2.9), 2.4)
		"5.7-015":
			put(jon, Land.FIRE + Vector3(0.7, 0, -1.9), 0.0, true)
			go(theon, Land.FIRE + Vector3(2.8, 0, -3.9), -0.6)
			if land.has_node("Manta"):
				land.get_node("Manta").free()
		"5.9-000":
			var roof: Vector3 = Land.TOWER + Vector3(0, Land.ROOF, 0)
			put(hero, roof + Vector3(2.4, 0, 1.5), 1.35)
			put(miguel, roof + Vector3(2.7, 0, 0.4), 1.35)
			var four: Array[Node3D] = []
			for i in 4:
				var at: Vector3 = Vector3(4.4 + 0.8 * (i % 2), 0, -6.6 - 0.8 * int(i / 2.0))
				add_brother(at, atan2(6.2 - at.x, -11 - at.z))
			view = [roof + Vector3(-0.6, 2.3, 2.6), roof + Vector3(4.6, -0.6, 1.0)]
		"5.10-006":
			for lamp in land.fires:
				lamp.queue_free()
			land.fires.clear()
			land.air.ambient_light_energy = 0.12
		"R.1-005":
			face(hero, Land.READING)
		"R.3-010":
			embrace(hero, miguel, Land.TOWER + Vector3(0.9, Land.ROOF, 1.9), false)
			var spot: Vector3 = Land.TOWER + Vector3(0.9, Land.ROOF + 1.45, 1.9)
			view = [spot + Vector3(2.6, 0.15, 1.9), spot + Vector3(-0.35, 0.1, 0.65)]
		"R.5-005":
			var ledge: Vector3 = cast.Jon.position
			embrace(hero, jon, ledge, false)
			view = [ledge + Vector3(2.4, 1.65, -1.7), ledge + Vector3(0.6, 1.5, 0.7)]
		"R.5-011":
			var by: Vector3 = cast.Jon.position
			embrace(hero, jon, by, false)
			view = [by + Vector3(2.4, 1.65, -1.7), by + Vector3(0.6, 1.5, 0.7)]
		"R.6-011":
			cast.Harry.resting = true
			cast.Harry.position.y = -Actor.SEAT


## Like put(), but they are seen walking there. They end up looking at
## [param at_whom] if it is given.
func go(actor: Node3D, at: Vector3, turn: float, at_whom: Variant = null) -> void:
	var before := actor.global_transform
	put(actor, at, turn)
	if at_whom is Vector3:
		face(actor, at_whom)
	if not game.ui.veil.still:
		game.director.blocking.arrive_from(actor, before)


## Two people at arm's reach: foreheads close, or arms around each other.
func embrace(her: Node3D, him: Node3D, at: Vector3, hold: bool) -> void:
	var gap := 0.21 if not hold else 0.19
	put(her, at + Vector3(gap, 0, 0), -PI / 2)
	put(him, at + Vector3(-gap, 0, 0), PI / 2)
	for pair in [[her, -0.1], [him, 0.26]]:
		var actor: Node3D = pair[0]
		var bow: float = pair[1]
		actor.stance = func() -> void:
			actor.head.rotation.x = bow
			actor.head.rotation.z = 0.12
			if hold or actor == him:
				for i in 2:
					var side := float(i * 2 - 1)
					actor.arms[i].rotation = Vector3(-0.95, -side * 0.35, side * 0.42)
					actor.elbows[i].rotation.x = -0.85


func sword() -> void:
	var at: Vector3 = Land.DESK + Vector3(0.1, 0.9, 0.36)
	land.box(at, Vector3(0.95, 0.015, 0.05), "aab4c2")
	land.box(at + Vector3(-0.5, 0, 0), Vector3(0.04, 0.03, 0.2), "3a3a40")
	land.box(at + Vector3(-0.62, 0, 0), Vector3(0.2, 0.03, 0.035), "2a2220")
	land.ball(at + Vector3(-0.75, 0, 0), Vector3(0.07, 0.06, 0.06), "dfe3e8")


# --- frame ----------------------------------------------------------------


## One tick of everyone on stage.
func step(dt: float) -> void:
	if not loaded:
		return
	clock += dt
	subtitle_left -= dt
	if wolf:
		wolf.animate(dt)
	var exploring: bool = not game.ui.card.visible
	for role: String in cast:
		var actor: Node3D = cast[role]
		if place == "patio" and r.talked and exploring:
			follow_her(actor, dt)
		elif actor.resting or actor.stance.is_valid() or not exploring:
			actor.animate(0, dt)
		else:
			actor.ambient_motion(0, dt)
	for i in brothers.size():
		if i == brothers.size() - 1 and place in YARDS and exploring:
			patrol(brothers[i], dt)
		else:
			brothers[i].ambient_motion(0, dt)


## Miguel at her right, Theon behind.
func follow_her(actor: Node3D, dt: float) -> void:
	var side := Vector3(-1.1, 0, -0.3) if actor.name == "Miguel" else Vector3(0.7, 0, -1.9)
	var goal: Vector3 = game.body.position + Basis(Vector3.UP, game.hero.rotation.y) * side
	var gap: Vector3 = (goal - actor.position) * Vector3(1, 0, 1)
	var speed := 0.0
	if gap.length() > 0.35:
		speed = minf(gap.length() * 2.6, 6.2)
		actor.position += gap.normalized() * minf(speed * dt, gap.length())
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(gap.x, gap.z), minf(dt * 8, 1))
	actor.position.y = 0
	actor.animate(speed, dt)


## Up and down the west side, stepping aside for her.
func patrol(man: Node3D, dt: float) -> void:
	var goal := Vector3(-3, 0, -14 if fmod(clock, 48) < 24 else 10)
	var gap := goal - man.position
	var speed := 0.0
	if gap.length() > 0.4 and man.position.distance_to(game.body.position) > 1.5:
		speed = 1.3
		man.position += gap.normalized() * speed * dt
		man.rotation.y = lerp_angle(man.rotation.y, atan2(gap.x, gap.z), minf(dt * 5, 1))
	man.ambient_motion(speed, dt)


## The player's tick, and the brothers' remarks as she passes.
func drive(dt: float) -> void:
	game.move_player(dt)
	if subtitle_left <= 0 and place in YARDS:
		for i in brothers.size():
			if brothers[i].position.distance_to(game.body.position) < 3.0:
				# Around the well they fall silent halfway through.
				var id: String = "F.5-005" if i < brothers.size() - 2 and place == "castelo" else BARKS[i % 3]
				if id not in spoken:
					spoken.append(id)
					var said := line(id)
					subtitle = said.name + "   ·   " + said.text
					subtitle_left = 6.0
				break


# --- where she can act ----------------------------------------------------


## What E does around here: label, where, what.
func spots() -> Array:
	var list := []
	if place == "patio":
		if not r.talked:
			list.append(["Falar com Miguel", Land.STEP + Vector3(1.0, 0, 0), meet.bind("patio", "Miguel")])
		else:
			list.append(["Subir à torre do Senhor Comandante", Land.JON_DOOR, travel])
	elif place == "castelo":
		list.append(["Sentar-se à fogueira", Land.FIRE + Vector3(0, 0, 1.4), last_call])
		list.append(["Descer à biblioteca", Land.BOOKS_DOOR, visit.bind("biblioteca")])
		list.append(["Subir à torre do meistre", Land.TOWER_DOOR, visit.bind("torre")])
		list.append(["Subir à Muralha", Land.CAGE, visit.bind("alto")])
		if story.offered("gabinete"):
			list.append(["Procurar Jon", Land.JON_DOOR, visit.bind("gabinete")])
		if story.offered("corvo"):
			list.append(["Ler a carta de Harry", Land.PERCH, converse.bind("carta_harry")])
		for who in ["Miguel", "Theon", "Harry"]:
			var scene: String = story.offered(who.to_lower())
			if cast.has(who):
				list.append(["Falar com " + who, cast[who].position, meet.bind(scene, who) if scene else greet.bind(who)])
	elif r.stop == "castelo":
		var scene: String = story.offered(place)
		match place:
			"biblioteca":
				if scene:
					list.append(["Sentar-se com Miguel", Land.READING + Vector3(0.6, 0, 1.0), sit_with.bind(scene)])
				list.append(["Falar com Sam", cast.Sam.position, sam])
				list.append(["Voltar ao pátio", Vector3(0, 0, 6.0), back_to_yard])
			"torre":
				if scene:
					list.append(["Sentar-se com Miguel", cast.Miguel.position, sit_with.bind(scene)])
				list.append(["Descer ao pátio", Land.TOWER + Vector3(-1.2, Land.ROOF, 2.8), back_to_yard])
			"alto":
				if scene:
					list.append(["Falar com Jon", cast.Jon.position, sit_with.bind(scene)])
				list.append(["Descer ao pátio", Vector3(-5.5, Land.WALL_TOP + 0.25, Land.WALL_Z - 4), back_to_yard])
			"gabinete":
				if scene:
					list.append(["Sentar-se com Jon", cast.Jon.position, sit_with.bind(scene)])
				list.append(["Sair", Vector3(0, 0, 4.0), back_to_yard])
	return list


## The nearest spot as [name, place, action], or [].
func near() -> Array:
	var best := 2.3
	var found := []
	for spot: Array in spots():
		var gap: Vector3 = (spot[1] - game.body.position) * Vector3(1, 0, 1)
		if gap.length() < best:
			best = gap.length()
			found = spot
	return found


## Over the person when it is a talk, over the place when it is not.
func marks() -> Array:
	return spots().map(func(spot: Array) -> Dictionary:
		var who: String = spot[0].get_slice(" com ", 1)
		if not cast.has(who):
			return mark(spot[0], spot[1], 2.3, 1.4)
		return mark(spot[0], cast[who].position, 2.3, 1.75 if cast[who].seated > 0.5 else OVERHEAD))


func nearby() -> String:
	var spot := near()
	return spot[0] if spot else ""


## One evening, and then the night.
func hours() -> Vector2:
	return Vector2(17, 23.5)


func ground(at: Vector3) -> String:
	return land.ground(at)


func act() -> void:
	var spot := near()
	if spot:
		spot[2].call()


## Turns two people to each other and starts their scene.
func meet(scene: String, who: String) -> void:
	var other: Node3D = cast[who]
	if scene == "ciume_harry":
		# Miguel comes over; the two men talk across her.
		var apart: Vector3 = game.body.position - other.position
		var at: Vector3 = other.position + apart / 2 + apart.cross(Vector3.UP).normalized() * 1.3
		if not cast.has("Miguel"):
			person("Miguel", at)
		go(cast.Miguel, at, 0.0, other.position)
	face(game.hero, other.position)
	if not other.resting:
		face(other, game.body.position)
	view = []
	converse(scene)


## Somebody with nothing left to say tonight still notices her.
func greet(who: String) -> void:
	face(game.hero, cast[who].position)
	face(cast[who], game.body.position)
	game.director.portrait(cast[who], "neutral")
	game.ui.speech(who, GREETINGS[who], {"Voltar": game.resume})


## Seats her for a scene, wherever it takes place.
func sit_with(scene: String) -> void:
	var roof: Vector3 = Land.TOWER + Vector3(0, Land.ROOF, 0)
	match place:
		"biblioteca": put(game.hero, Land.READING + Vector3(1.05, 0, 0), -PI / 2, true)
		"torre": put(game.hero, roof + Vector3(0, 0, 0.45), PI / 2, true)
		"gabinete": put(game.hero, Land.HEARTH + Vector3(1.75, 0, 0.95), -2.0, true)
		"alto":
			put(game.hero, cast.Jon.position + Vector3(-1.1, 0, 0), 0.35)
			cast.Jon.rotation.y = -0.35
	opening(scene, {"cartas": "R.1-000", "errante": "R.2-000", "confissao": "R.3-000", "perto_do_fogo": "R.4-000", "juramento": "R.5-000"}[scene])


func sam() -> void:
	face(game.hero, cast.Sam.position)
	face(cast.Sam, game.body.position)
	game.director.portrait(cast.Sam, "neutral")
	game.ui.speech("Sam", line("F.5-003").text, {"Continuar": game.resume})


## Enters a room off the yard.
func visit(id: String) -> void:
	r.place = id
	enter(id)
	checkpoint()
	game.resume()


func back_to_yard() -> void:
	var door: Vector3 = {"biblioteca": Land.BOOKS_DOOR, "torre": Land.TOWER_DOOR, "alto": Land.CAGE, "gabinete": Land.JON_DOOR}[place]
	r.place = ""
	enter("castelo")
	put(game.hero, door + (Vector3(0, 0, 1.0) if door == Land.CAGE else Vector3.ZERO), 0.0)
	checkpoint()
	game.resume()


func last_call() -> void:
	game.ui.page("A fogueira", "Sentar-se encerra a noite. O que não foi dito até aqui fica para depois.", {"Sentar-se": travel, "Ainda não": game.resume})


# --- talk -----------------------------------------------------------------


## The open shot of a scene. Turns and widens until everyone near her is clear
## of the page.
func wide() -> void:
	game.director.reset()
	if view.is_empty():
		game.follow()
		return
	var camera: Camera3D = game.view
	camera.position = view[0]
	camera.look_at(view[1])
	camera.fov = 70.0
	# Turn, and widen if needed, until everyone near her is in the picture.
	var heads := [game.hero.head.global_position]
	for actor: Node3D in cast.values():
		if actor.global_position.distance_to(game.hero.global_position) < 3.4:
			heads.append(actor.head.global_position)
	var size := get_viewport().get_visible_rect().size
	for step in 12:
		var low := 9.0
		var high := -9.0
		for at: Vector3 in heads:
			if camera.is_position_behind(at):
				continue
			var x := camera.unproject_position(at).x / size.x
			low = minf(low, x)
			high = maxf(high, x)
		if high < low:
			return
		if high - low > FREE.y - FREE.x and camera.fov < 84:
			camera.fov += 3.0
		var off := (FREE.x + FREE.y) / 2 - (low + high) / 2
		if absf(off) < 0.01:
			break
		camera.rotation.y += off * deg_to_rad(camera.fov) * 1.2


func converse(id: String) -> void:
	story.open(id)
	advance()


func choose(label: String) -> void:
	story.choose(label)
	advance()


## Jon's face follows his trust, which is never shown as a number.
func mood(role: String) -> String:
	if role == "Jon" and place == "gabinete" and r.stop == "gabinete" and story.together():
		return "raiva" if int(r.trust) < 45 else ("desconfiada" if int(r.trust) < 70 else "neutral")
	return "neutral"


## The next line, choice or end of a scene.
func advance() -> void:
	var id := story.next()
	if id:
		stage(id)
		var said := line(id)
		var cue: Array = game.director.cue_of(said)
		var who: String = (cue[0] if cue else said.who).split(" (")[0].capitalize()
		var speaker: Node3D = game.hero if who == "Eleonora" else cast.get(who)
		if speaker and not speaker.stance.is_valid() and place != "escada":
			game.director.portrait(speaker, game.duel.feeling(said, mood(who)), said.who != "", said)
		else:
			wide()
			if speaker:
				speaker.speak(said.who != "")
		var text := spoken_text(said)
		game.ui.speech(said.name if said.name else title(), text, {"Continuar": advance})
		return
	if story.choices:
		wide()
		offer(story.choices.keys(), choose)
		return
	game.director.reset()
	after(story.scene)


## What a finished scene changes on stage.
func after(scene: String) -> void:
	story.finish(scene)
	match scene:
		"patio":
			r.talked = true
			put(game.hero, game.body.position, game.hero.global_rotation.y)
			checkpoint()
			game.resume()
		"escada", "gabinete", "sem_theon", "fogueira", "ninguem": travel()
		"corvo":
			stage("5.9-000")
			opening("circulo", "5.9-000")
		"circulo": travel()
		"carta_pai": finish()
		_:
			# An evening scene: she stays where she is, on her feet.
			var at: Vector3 = game.body.position
			match place:
				"biblioteca": at = Land.READING + Vector3(0.9, 0, 2.0)
				"torre": at = Land.TOWER + Vector3(1.2, Land.ROOF, 2.0)
				"gabinete": at = Vector3(-0.8, 0, 1.4)
				"alto": at = cast.Jon.position + Vector3(-1.6, 0, -0.6)
			for role: String in cast:
				cast[role].stance = Callable()
			put(game.hero, at, PI)
			if scene == "ciume_harry":
				if miguel_at() == "castelo":
					put(cast.Miguel, Vector3(-4.6, 0, -7.8), 0.5)
				else:
					game.ui.veil.cross(0.6)
					cast.Miguel.queue_free()
					cast.erase("Miguel")
			if cast.has("Harry") and place == "castelo":
				put(cast.Harry, Vector3(6.6, 0, 6.2), -PI / 2)
			view = []
			checkpoint()
			game.resume()


## On to the next stop.
func travel() -> void:
	var from: String = r.stop
	if from == "fogueira" and story.test("quatro"):
		world_name()
	var next_stop := story.following(from)
	r.stop = next_stop
	r.talked = false
	r.place = ""
	game.state.erase("castle_pos")
	arrive(next_stop)


func world_name() -> void:
	game.state["theon_disse_o_nome"] = true


## Closes the act.
func finish() -> void:
	r.stop = "fim"
	story.close_act()
	game.bedtime.open("castelo", true, last_morning)


func last_morning() -> void:
	checkpoint()
	ending()


## The last page.
func ending() -> void:
	game.ui.veil.scene()
	clear()
	place = "fim"
	land = Land.new()
	add_child(land)
	land.build("torre")
	var roof: Vector3 = Land.TOWER + Vector3(0, Land.ROOF, 0)
	game.body.position = roof + Vector3(-1.2, 0, 2.0)
	game.view.position = Vector3(-3, 3.2, 13)
	game.view.look_at(Vector3(-5, 11, -20))
	game.ui.page("Fim do Ato I", story.fates() + ("" if saving else "\n\nFalha ao salvar."), {"Créditos": game.credits, "Menu principal": game.menu})


# --- pages ----------------------------------------------------------------


func title() -> String:
	if r.stop == "castelo" and r.place:
		return VISITS[r.place]
	return Story.PLACES5.get(r.stop, "Castelo Negro")


func objective() -> String:
	if place == "patio":
		return "Suba à torre do Senhor Comandante, a leste" if r.talked else "Fale com Miguel nos degraus da torre, a oeste"
	if place == "castelo":
		return "A noite é sua. A fogueira a encerra"
	return title()


func hud() -> void:
	var action := nearby()
	var text := objective() + "\n" + Controls.text("{interact}   •   " + action if action else "{map}   Quem está onde     {journal}   Diário     {pause}   Pausa")
	if subtitle_left > 0:
		text += "\n\n" + subtitle
	text += warning()
	game.ui.hud.text = text


func heading() -> String:
	return "Castelo Negro"


## Where everyone is tonight.
func map_page() -> void:
	var rows := ["Torre do meistre   •   oeste", "Torre do Senhor Comandante   •   leste", "Biblioteca   •   sudoeste", "Fogueira   •   centro", "Gaiola da Muralha   •   norte"]
	if r.stop == "castelo":
		var people := []
		var spot := miguel_at()
		people.append("Miguel   •   " + {"biblioteca": "na biblioteca", "torre": "no alto da torre", "castelo": "no pátio, junto à torre"}[spot])
		if story.offered("alto"):
			people.append("Jon   •   no alto da Muralha")
		elif game.state.jon != "rompe":
			people.append("Jon   •   no gabinete" + ("" if story.offered("gabinete") else ", ocupado"))
		if story.together():
			people.append("Theon   •   " + ("nos alvos, ao sul" if story.theon_here() else "junto ao portão, ao sul"))
		if story.harry_here():
			people.append("Harry   •   perto do salão, a sudeste")
		if story.offered("corvo"):
			people.append("Um corvo do Vale   •   no poleiro, a leste da fogueira")
		rows += [""] + people
	game.ui.page("Castelo Negro   /   Mapa", "\n".join(rows), {"Voltar": game.resume})


## The diary: what this evening has settled so far.
func journal() -> void:
	var notes := [objective()]
	match game.state.get("jon", ""):
		"confia": notes.append("Jon me ouviu." if story.together() else "Jon ainda é Jon.")
		"tolera": notes.append("Theon fica. Trabalha. Jon não quer olhar para ele.")
		"rompe": notes.append("Jon quer Theon fora ao amanhecer. Eu falei como Petyr.")
	if game.state.get("segredo_meninos", "") == "jon":
		notes.append("Jon sabe de Bran e Rickon.")
	if game.state.get("miguel_aliado", false):
		notes.append("Prometi a Miguel ouvir a soma dele.")
	if game.state.get("cavaleiros_prometidos", false):
		notes.append("Prometi os cavaleiros do Vale.")
	match game.state.coracao_eleonora:
		"miguel": notes.append("Eu notei que elas caem juntas.")
		"jon": notes.append("Está dito. Agora é dele também.")
		"harry": notes.append("Aceitei Harrold Hardyng.")
	game.ui.page("Diário   /   Castelo Negro", "\n".join(notes), {"Mapa": map_page, "Voltar": game.resume})


## Saves the place she is in.
func checkpoint() -> void:
	keep_place("castle_pos", place in YARDS or r.place != "")
