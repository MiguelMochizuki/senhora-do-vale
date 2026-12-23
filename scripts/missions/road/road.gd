extends "res://scripts/missions/mission.gd"
## Mission 2: the road. A sequence of playable stops joined by short travel
## cards (AGENTS 3.6). At each stop she rides in, dismounts to speak with
## whoever holds the place, and rides on. A chase through a gorge follows
## the choices that start one. Lines are the book's; see road_story.gd.

const Actor = preload("res://scripts/characters/actor.gd")
const Horse = preload("res://scripts/characters/horse.gd")
const Land = preload("res://scripts/missions/road/road_land.gd")
const Story = preload("res://scripts/missions/road/road_story.gd")
const Aside = preload("res://scripts/missions/road/aside.gd")
const Melee = preload("res://scripts/combat/melee.gd")
## Who holds each stop, as an actor role and a display name.
const HOSTS := {"montanhas": ["Shella", "Shella"], "estalagem": ["Criada", "Estalajadeira"], "gemeas": ["Walder", "Walder Frey"],
	"gargalo": ["Cranogmano", "Cranogmano"], "fosso": ["Sentinela", "Capitão Bolton"]}
## Who catches up with a lady who fled; see waiting().
const CAPTAIN := ["Guarda", "Capitão do Vale"]
## Who bars the road, and at which stop. The clans follow the talk with Shella;
## the others wait beyond the inn and beyond Moat Cailin. "land" is the ground
## fought on when it is not the stop itself.
const FIGHTS := {
	"corvos": {"title": "Os Corvos de Pedra", "foe": "Corvo de Pedra", "role": "Corvo", "land": "montanhas",
		"intro": "Eles descem das pedras.", "lost": "Desarmada. Shella espera que ela se levante.", "won": "Os clãs ficam para trás, nas pedras."},
	"salteadores": {"title": "Homens quebrados", "foe": "Salteador", "role": "Salteador", "land": "estalagem",
		"intro": "A guerra passou por aqui e deixou estes para trás. Querem os cavalos.", "lost": "Desarmada. Eles discutem quem fica com o cavalo.", "won": "Largam as armas e somem no campo queimado."},
	"desertores": {"title": "Desertores", "foe": "Desertor", "role": "Desertor", "land": "estrada",
		"intro": "Homens sem estandarte na neve. Um ainda usa o rosa dos Bolton.", "lost": "Desarmada. A neve dá a ela um instante.", "won": "Os que restam fogem para as árvores."}}
## The stop each ambush follows. A large escort scares off the broken men.
const AMBUSHES := {"estalagem": "salteadores", "fosso": "desertores"}
const SPEAKERS := {"MYA": "Mya", "HARRY": "Harry", "BRUNE": "Lothor"}
const RIDE := 7.5
const GALLOP := 11.5

var story := Story.new()
## What the road offers beside the story.
var aside := Aside.new()
var r: Dictionary
var land: Node3D
var host: Node3D
var steed: Node3D
var mounted := false
var riders: Array[Node3D] = []
var horses: Dictionary = {}
var party: Dictionary = {}
var chasing := false
var hunters: Array[Node3D] = []
var fight: Melee
var hunter_speed := 0.0
var lead := 0.0
var loaded := false


## Enters the mission where the save stopped.
func begin(owner_game: Node) -> void:
	game = owner_game
	story.bind(game.state)
	r = story.r
	aside.bind(game.state)
	if r.stop not in story.stops():
		r.stop = story.stops()[0]
	arrive(r.stop, game.state.has("road_pos"))
	loaded = true


# --- places ---------------------------------------------------------------


func clear_place() -> void:
	if fight:
		fight.leave()
		fight = null
	for node: Node in get_children():
		node.free()
	riders.clear()
	horses.clear()
	party.clear()
	hunters.clear()
	host = null
	steed = null
	chasing = false


## Leaving mid-fight must not leave a sword in her hand.
func _exit_tree() -> void:
	if fight:
		fight.leave()
		fight = null


## Opens a stop: its land, host, party and any danger left waiting there.
func arrive(id: String, restoring: bool = false) -> void:
	game.ui.veil.scene(Story.TITLES[id])
	clear_place()
	game.director.reset()
	r.stop = id
	# The Vale riders are outrun; the Stone Crows are fought where they stand.
	var fight_now: bool = r.talked and not bout(r.chase).is_empty()
	var chase_now: bool = r.talked and r.chase == "cavaleiros"
	land = Land.new()
	add_child(land)
	land.build("passagem" if chase_now else (bout(r.chase).land if fight_now else id))
	aside.dress(self, land, ambush(), fight_now)
	# Her horse, then the escort on theirs.
	steed = Horse.new("5b3b2c", "234972")
	add_child(steed)
	for i in game.state.escort.size():
		var who: String = game.state.escort[i]
		var person := Actor.new(who)
		add_child(person)
		party[who] = person
		var mount := Horse.new(["2f2925", "7a6a5a", "4b3a2e", "8b7a66"][i % 4], "3b4a5e" if who != "Royce" else "6b4a36")
		add_child(mount)
		horses[who] = mount
	var due := waiting(id)
	if due and party.has(due[0]):
		host = party[due[0]]
	elif due and not chase_now:
		host = Actor.new(due[0])
		host.name = due[0]
		add_child(host)
	elif not due and id == "montanhas":
		# The clans let a hundred swords go by, and nobody is there to say so.
		r.talked = true
	var start: Vector3 = Land.START
	game.body.position = start
	game.body.velocity = Vector3.ZERO
	game.view.yaw = 0.0
	game.hero.rotation.y = PI
	if restoring and not chase_now and not fight_now:
		var p: Array = game.state.road_pos
		game.body.position = Vector3(p[0], p[1], p[2])
		game.state.erase("road_pos")
	mount(id != "gemeas" and not fight_now)
	place_party()
	if host:
		host.position = Land.HOST
		host.rotation.y = 0.0
		if id == "corvo":
			host.position = Land.HOST + Vector3(3.5, 0, 2)
	if chase_now:
		start_chase()
	elif fight_now:
		start_fight()
	checkpoint()
	if id in ["portoes", "estrada"] and not r.talked:
		converse(id)
	elif fight_now:
		game.ui.page(bout(r.chase).title, bout(r.chase).intro + Controls.text("\n\n{strike}   •   Golpe, três em sequência\n{guard}   •   Guarda\n{dodge}   •   Esquiva\n\nErga a guarda quando a lâmina brilhar para aparar e abrir a defesa dele."), {"Lutar": game.resume})
	elif chase_now:
		game.ui.page(Story.TITLES[id], Controls.text("Atrás, as tochas. À frente, a passagem.\n\n{run}   Galope     {steer}   Desviar das pedras"), {"Cavalgar": game.resume})
	else:
		game.ui.page("A Estrada   /   " + Story.TITLES[id], objective() if r.talked or id == "montanhas" and host.name != "Shella" else game.duel.line(story.graph[id][0] + "-000").text, {"Continuar": game.resume})


## Where the i-th rider keeps to: beside and a little behind her.
func slot(i: int) -> Vector3:
	return Basis(Vector3.UP, game.hero.rotation.y) * Vector3([-2.7, 2.7][i % 2], 0, -0.8 - 2.4 * (i / 2))


## Puts the companions in their places around her.
func place_party() -> void:
	var i := 0
	for who: String in party:
		if party[who] == host:
			horses[who].position = Land.HOST + Vector3(5, 0, 4)
			continue
		var spot: Vector3 = game.body.position + slot(i)
		horses[who].position = spot
		horses[who].rotation.y = PI
		i += 1
	sit_party()


## Seats the companions on their horses.
func sit_party() -> void:
	for who: String in party:
		var person: Node3D = party[who]
		if person == host:
			person.seated = 0.0
			continue
		var mount_node: Node3D = horses[who]
		var riding := mounted or chasing
		person.seated = 1.0 if riding else 0.0
		if riding:
			person.position = mount_node.position + mount_node.saddle().rotated(Vector3.UP, mount_node.rotation.y) - Vector3.UP * 0.81
			person.rotation.y = mount_node.rotation.y
		else:
			person.position = mount_node.position + Vector3(0.9, 0, 0).rotated(Vector3.UP, mount_node.rotation.y)
			person.rotation.y = mount_node.rotation.y


## In or out of the saddle, with the camera and pace of each.
func mount(on: bool) -> void:
	mounted = on
	game.hero.seated = 1.0 if on else 0.0
	game.view.zoom = 6.0 if on else 4.0
	steed.visible = kind() != "gemeas"
	game.hero.position = Vector3.ZERO
	if on:
		steed.position = game.body.position
		steed.rotation.y = game.hero.rotation.y
		game.hero.global_position = steed.global_position + steed.saddle().rotated(Vector3.UP, steed.rotation.y) - Vector3.UP * 0.81
	else:
		steed.position = game.body.position + Vector3(1.2, 0, 0.4).rotated(Vector3.UP, game.hero.rotation.y)
		steed.rotation.y = game.hero.rotation.y
	for who: String in horses:
		horses[who].visible = kind() != "gemeas"
	sit_party()


func kind() -> String:
	return "passagem" if chasing else r.stop


# --- frame ----------------------------------------------------------------


## One tick of everyone on stage.
func step(dt: float) -> void:
	if not loaded:
		return
	var exploring: bool = not game.ui.card.visible
	if host and host not in party.values():
		host.ambient_motion(0, dt)
		if not exploring or host.position.distance_to(game.body.position) < 6:
			host.look_at_from_position(host.position, Vector3(game.body.position.x, host.position.y, game.body.position.z), Vector3.UP, true)
	if fight:
		return
	follow_party(dt, exploring)
	if chasing and exploring:
		hunt(dt)


## The companions keep up with her, each in a place of his own.
func follow_party(dt: float, exploring: bool) -> void:
	var i := 0
	for who: String in party:
		var person: Node3D = party[who]
		var mount_node: Node3D = horses[who]
		if person == host:
			person.ambient_motion(0, dt)
			mount_node.animate(0, dt)
			continue
		var target: Vector3 = game.body.position + slot(i)
		i += 1
		target.y = 0
		var gap := target - mount_node.position
		gap.y = 0
		var speed := 0.0
		if exploring and gap.length() > 0.4 and (mounted or chasing):
			speed = minf(gap.length() * 2.2, GALLOP + 1.0)
			mount_node.position += gap.normalized() * minf(speed * dt, gap.length())
			mount_node.rotation.y = lerp_angle(mount_node.rotation.y, lerp_angle(game.hero.rotation.y, atan2(gap.x, gap.z), clampf((gap.length() - 1.5) / 3.0, 0, 1)), minf(dt * 6, 1))
		mount_node.position.x = clampf(mount_node.position.x, -4.0 if chasing else -10.0, 4.0 if chasing else 10.0)
		mount_node.animate(speed, dt)
		sit_party()
		person.animate(0, dt)


## The player's tick: on foot, riding, fleeing or fighting.
func drive(dt: float) -> void:
	if fight:
		fight.step(dt)
		if fight.result == "lost":
			beaten()
		elif fight.result == "won":
			escaped()
		return
	if not mounted:
		steed.animate(0, dt)
		game.move_player(dt)
		return
	var body: CharacterBody3D = game.body
	var push := Controls.direction()
	var dir := Vector3(push.x, 0, push.y).rotated(Vector3.UP, game.view.yaw)
	var speed := GALLOP if Controls.held("run") else RIDE
	if push.y > 0:
		speed = 2.2
	body.velocity.x = dir.x * speed
	body.velocity.z = dir.z * speed
	body.velocity.y -= 18 * dt
	body.move_and_slide()
	if dir.length() > 0:
		game.hero.rotation.y = lerp_angle(game.hero.rotation.y, atan2(dir.x, dir.z), minf(dt * 5, 1))
	var travel := body.get_real_velocity()
	var pace := Vector2(travel.x, travel.z).length()
	steed.position = body.position
	steed.rotation.y = game.hero.rotation.y
	steed.animate(pace, dt)
	game.hero.global_position = steed.global_position + steed.saddle().rotated(Vector3.UP, steed.rotation.y) - Vector3.UP * 0.81
	game.hero.animate(0, dt)
	game.follow(dt)


# --- talk -----------------------------------------------------------------


## Who talks to her at a stop, as [role, name], or [] for nobody. Shella only
## stops a small party; the captain only follows a lady who fled.
func waiting(id: String) -> Array:
	if id == "corvo":
		return ["Lothor", "Ser Lothor"]
	if id == "montanhas":
		if story.test("fuga"):
			return CAPTAIN
		if not story.test("pequena"):
			return ["Mya", "Mya Stone"] if story.test("mya") else []
	return HOSTS.get(id, [])


## Whoever waits at this stop, and then the way on.
func marks() -> Array:
	if chasing or fight:
		return []
	if host and not r.talked:
		return [mark("Falar com " + waiting(r.stop)[1], host.position, 3.2, OVERHEAD)]
	if r.talked:
		var rows := [mark("Entrar em Winterfell" if r.stop == "estrada" else "Seguir viagem", Land.EXIT, 4.5)]
		var beside := aside.places(ambush())
		for label: String in beside:
			rows.append(mark(label, beside[label], 2.4))
		return rows
	return []


## Lothor walks away from the camp after dark.
func hours() -> Vector2:
	return Vector2(20, 23) if r.stop == "corvo" else super()


func ground(at: Vector3) -> String:
	return land.ground(at)


## Talks, reads a sign, defends the cart or rides on.
func act() -> void:
	var place := nearby()
	if place.begins_with("Falar"):
		if mounted:
			mount(false)
		# The horse waits behind her, out of the talk.
		steed.position = game.body.position + Vector3(2.4, 0, 4.5)
		steed.rotation.y = PI
		converse(r.stop)
	elif place in aside.places(ambush()):
		wander(aside.use(place))
	elif place:
		travel()


## What an aside answered: a fight to begin, or a page, with its question.
func wander(reply: Dictionary) -> void:
	if reply.has("fight"):
		r.chase = reply.fight
		arrive(r.stop)
		return
	checkpoint()
	var answers := {}
	for label: String in reply.get("answers", []):
		answers[label] = func() -> void: wander(aside.answer(label))
	game.ui.page(reply.title, reply.text, answers if answers else {"Continuar": game.resume})


## The fight waiting at this stop, of the story or beside it.
func bout(id: String) -> Dictionary:
	return FIGHTS.get(id, Aside.FIGHTS.get(id, {}))


## The common keys, and F for the horse.
func command(action: String) -> void:
	if action == "mount" and not chasing and not fight and r.stop != "gemeas":
		mount(not mounted)
	super(action)


func converse(id: String) -> void:
	story.open(id)
	advance()


func choose(label: String) -> void:
	story.choose(label)
	advance()


## The next line, choice or end of a conversation.
func advance() -> void:
	if r.stop == "fim":
		return
	var id := story.next()
	if id:
		var line: Dictionary = game.duel.line(id)
		var cue: Array = game.director.cue_of(line)
		var who: String = cue[0] if cue else line.who
		var speaker: Node3D = null
		if who == "ELEONORA":
			speaker = game.hero
		elif who in SPEAKERS:
			speaker = party.get(SPEAKERS[who])
		elif who != "":
			speaker = host
		if speaker:
			game.director.portrait(speaker, game.duel.feeling(line), line.who != "", line)
		else:
			game.director.reset()
			game.follow()
		var text := spoken_text(line)
		game.ui.speech(line.name if line.name else Story.TITLES[story.scene], text, {"Continuar": advance})
		return
	if story.choices:
		offer(story.choices.keys(), choose)
		return
	game.director.reset()
	r.talked = true
	if r.chase != "":
		checkpoint()
		arrive(r.stop)
		return
	if r.stop == "estrada":
		finish()
		return
	checkpoint()
	game.ui.page(Story.TITLES[r.stop], objective(), {"Continuar": game.resume})


## The danger waiting on the way out of this stop, or "".
func ambush() -> String:
	var id: String = AMBUSHES.get(r.stop, "")
	if id == "" or id in r.won or id == "salteadores" and party.size() > 2:
		return ""
	return id


## On to the next stop, unless something waits on the way.
func travel() -> void:
	var waiting := ambush()
	if waiting:
		r.chase = waiting
		arrive(r.stop)
		return
	var next_stop := story.following(r.stop)
	if next_stop.is_empty():
		finish()
		return
	r.passed.append(r.stop)
	r.stop = next_stop
	r.talked = false
	r.chase = ""
	game.ui.page("A Estrada", "%s   →   %s" % [Story.TITLES[r.passed.back()], Story.TITLES[next_stop]], {"Cavalgar": game.bedtime.open.bind("estrada_" + r.passed.back(), false, arrive.bind(next_stop))})


func finish() -> void:
	r.passed.append(r.stop)
	r.stop = "fim"
	story.publish()
	game.bedtime.open("estrada_estrada", true, enter_winterfell)


func enter_winterfell() -> void:
	loaded = false
	game.enter.call_deferred("winter")


# --- chase ----------------------------------------------------------------


## The gorge, with riders behind her.
func start_chase() -> void:
	chasing = true
	mount(true)
	game.view.yaw = 0.0
	lead = (30.0 if "Mya" in party else 21.0) - Nights.delay(game.state)
	hunter_speed = 8.0
	var colours := ["2c4a6e", "3a3436", "2c4a6e"]
	for i in 3:
		var rider := Node3D.new()
		add_child(rider)
		var mount_node := Horse.new(["3a2e26", "1f1a17", "5a4636"][i], colours[i])
		rider.add_child(mount_node)
		var person := Actor.new("Guarda")
		person.seated = 1.0
		rider.add_child(person)
		person.position = mount_node.saddle() - Vector3.UP * 0.81
		var torch := OmniLight3D.new()
		torch.light_color = Color("ff8a45")
		torch.light_energy = 2.4
		torch.omni_range = 7
		torch.position = Vector3(0.5, 2.6, 0.2)
		rider.add_child(torch)
		var fire := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 0.09
		mesh.height = 0.35
		fire.mesh = mesh
		fire.material_override = land.paint("ff9a40", 0.5, 3.5)
		fire.position = Vector3(0.5, 2.45, 0.2)
		rider.add_child(fire)
		rider.position = Land.START + Vector3([-1.6, 1.4, 0.0][i], 0, lead + 2.5 * i)
		rider.set_meta("horse", mount_node)
		rider.set_meta("person", person)
		hunters.append(rider)


## The clans came down: two foes for her, one more for each companion.
func start_fight() -> void:
	var friends := []
	for who: String in party:
		friends.append(party[who])
	var i := 0
	for who: String in party:
		party[who].position = Vector3([-2.4, 2.4][i % 2], 0, 3.4 + 1.4 * (i / 2))
		party[who].rotation.y = PI
		party[who].seated = 0.0
		horses[who].position = Vector3([-3.6, 3.6][i % 2], 0, 11 + 1.5 * i)
		i += 1
	game.body.position = Vector3(0, 0, 3)
	steed.position = Vector3(0, 0, 12)
	steed.rotation.y = PI
	if r.chase == "corvos":
		host.position = Vector3(3.2, 0, -13.5)
	elif host:
		host.hide()
	fight = Melee.new()
	add_child(fight)
	fight.begin(game, aside.fewer(mini(2 + friends.size(), 4), r.chase), friends, int(r.get("falls", 0)), bout(r.chase).role, bout(r.chase).foe)


## A lost fight can be tried again, each time a little easier.
func beaten() -> void:
	r["falls"] = int(r.get("falls", 0)) + 1
	var again := arrive.bind(r.stop)
	fight.result = "over"
	var choices := {"Lutar de novo": again}
	if bout(r.chase).has("leave"):
		choices[bout(r.chase).leave] = give_up
	game.ui.page(bout(r.chase).title, bout(r.chase).lost, choices)


## Rides on without fighting. Only a fight beside the story can be left.
func give_up() -> void:
	aside.left(r.chase)
	r.chase = ""
	r["falls"] = 0
	arrive(r.stop)


## The riders gain speed; being reached ends the chase.
func hunt(dt: float) -> void:
	hunter_speed = minf(hunter_speed + dt * 0.12, GALLOP * 0.93)
	var p: Vector3 = game.body.position
	var closest := INF
	for rider: Node3D in hunters:
		var gap := Vector3(p.x, 0, p.z) - rider.position
		if gap.length() > 0.1:
			rider.position += gap.normalized() * hunter_speed * dt
			rider.rotation.y = atan2(gap.x, gap.z)
		rider.get_meta("horse").animate(hunter_speed, dt)
		rider.get_meta("person").animate(0, dt)
		closest = minf(closest, gap.length())
	if closest < 2.4:
		caught()
	elif p.z < Land.START.z - Land.GORGE:
		escaped()


func caught() -> void:
	chasing = false
	game.ui.page("Os cavaleiros do Vale", "Alcançada. A passagem ainda está lá, e a noite também.", {"Tentar de novo": arrive.bind(r.stop)})


## Past the danger, by speed or by sword.
func escaped() -> void:
	chasing = false
	if fight:
		fight.leave()
		fight = null
	r.won.append(r.chase)
	r["falls"] = 0
	if r.chase == "corvos" and game.state.get("desafio_frio", false):
		game.state["clas_respeito"] = true
	aside.won(r.chase)
	r.chase = ""
	checkpoint()
	var last: String = r.won.back()
	if last == "cavaleiros":
		game.ui.page("A passagem", "Os cavaleiros param na boca da passagem. Ninguém vai contar que a viu.", {"Seguir viagem": travel})
		return
	var over := bout(last)
	game.ui.page(over.title, over.won, {over.back: arrive.bind(r.stop)} if over.has("back") else {"Seguir viagem": travel})


# --- pages ----------------------------------------------------------------


func objective() -> String:
	if fight:
		return "Vença a luta   •   " + bout(r.chase).title
	if chasing:
		return "Fuja pela passagem   •   %d m" % maxi(0, int(game.body.position.z - (Land.START.z - Land.GORGE)))
	var title: String = Story.TITLES.get(r.stop, "A Estrada")
	if not r.talked:
		if r.stop == "corvo":
			return title + "   •   Siga Ser Lothor até a beira do acampamento"
		if waiting(r.stop):
			return title + "   •   Fale com " + waiting(r.stop)[1]
	return title + "   •   " + ("Siga até os portões de Winterfell" if r.stop == "estrada" else "Siga viagem pela estrada")


## Objective, eyes, and what E does here.
func hud() -> void:
	if fight:
		game.ui.hud.text = fight.hud()
		return
	var place := nearby()
	var text := objective()
	if r.stop == "fosso" or r.stop == "estrada":
		var eyes := int(game.state.get("olhos_bolton", 0))
		text += "\nOlhos dos Bolton   " + "◆".repeat(eyes) + "◇".repeat(5 - eyes)
	if chasing:
		text += Controls.text("\n{run}   Galope     {steer}   Desviar")
	else:
		text += "\n" + Controls.text("{interact}   •   " + place if place else ("" if r.stop == "gemeas" else ("{mount}   Desmontar     " if mounted else "{mount}   Montar     ")) + "{map}   Mapa     {journal}   Diário     {pause}   Pausa")
	text += warning()
	game.ui.hud.text = text


func heading() -> String:
	return "A Estrada"


func map_page() -> void:
	var lines := []
	for id: String in story.stops():
		var mark := "◆" if id in r.passed else ("◇" if id != r.stop else "▶")
		lines.append(mark + "   " + Story.TITLES[id])
	lines.append("    Winterfell")
	game.ui.page("A Estrada   /   Mapa", "\n".join(lines), {"Voltar": game.resume})


## The diary: what the road has changed so far.
func journal() -> void:
	var notes := []
	var state: Dictionary = game.state
	if state.get("ordens_lidas", false):
		notes.append("Li as ordens de Mindinho a Ser Lothor.")
	elif state.get("corvo_interceptado", false):
		notes.append("O corvo de Brune partiu sem carta.")
	if state.get("mesa_frey", false):
		notes.append("Comi o pão e o sal dos Frey.")
	if state.get("favor_walder", false):
		notes.append("Walder Frey me deve um favor, por diversão.")
	if state.get("segredo_guardado", false):
		notes.append("Os cranogmanos viram rastros de dois lobos e um menino.")
	if state.get("rumor_theon", false):
		notes.append("Um criado em Winterfell olha para trás quando lhe dão bom-dia.")
	notes += aside.notes()
	game.ui.page("Diário   /   A Estrada", objective() + ("\n\n" + "\n".join(notes) if notes else ""), {"Mapa": map_page, "Voltar": game.resume})


## Saves. During a chase or fight, the last safe place is kept.
func checkpoint() -> void:
	keep_place("road_pos", not chasing and not fight)
