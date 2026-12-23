extends "res://scripts/missions/mission.gd"
## Mission 4: to the Wall. It takes the road's place in main.gd and answers
## the same calls. The dogs are only heard and the hunters are torches, until
## the hunters catch up: then it is swords. Lines are the book's; see
## wall_story.gd.

const Actor = preload("res://scripts/characters/actor.gd")
const Horse = preload("res://scripts/characters/horse.gd")
const Land = preload("res://scripts/missions/wall/wall_land.gd")
const Story = preload("res://scripts/missions/wall/wall_story.gd")
const Melee = preload("res://scripts/combat/melee.gd")
const FIRES := ["fogueira", "segredo"]
const RIDES := ["trilha", "norte"]
## Metres of lead, hunters' speed, seconds they stop, Theon's breath lost per
## second of running.
const ROUTES := {"velocidade": [44.0, 4.3, 0.0, 15.0], "cautela": [27.0, 4.9, 0.0, 10.0], "pao": [32.0, 4.3, 15.0, 10.0]}
const HINTS := {"velocidade": "Corra com {run}, mas deixe Theon respirar. Se ele cair, volte e aperte {interact}.",
	"cautela": "Siga pela água: dentro do riacho, eles perdem o rastro.\nSe Theon cair, volte e aperte {interact}.",
	"pao": "Os cães pararam na clareira. Aproveite a distância.\nSe Theon cair, volte e aperte {interact}."}

var story := Story.new()
var r: Dictionary
var land: Node3D
var theon: Node3D
var keeper: Node3D
var horse: Node3D
var hunting := false
var fight: Melee
var torches: Node3D
var hunters := 0.0
var pause_left := 0.0
var breath := 100.0
var fallen := false
var riding_off := false
var trail: Array[Vector3] = []
var dogs: AudioStreamPlayer
var loaded := false


## Enters the mission where the save stopped.
func begin(owner_game: Node) -> void:
	game = owner_game
	story.bind(game.state)
	r = story.r
	if r.stop == "fim":
		arrive("toupeira", false, true)
		ending()
	else:
		if r.stop not in story.stops():
			r.stop = story.stops()[0]
		arrive(r.stop, game.state.has("wall_pos"))
	loaded = true


func _exit_tree() -> void:
	drop_sword()


func drop_sword() -> void:
	if fight:
		fight.leave()
		fight = null


# --- places ---------------------------------------------------------------


## Opens a stop. [param silent] builds it without its opening page.
func arrive(id: String, restoring: bool = false, silent: bool = false) -> void:
	drop_sword()
	for node: Node in get_children():
		node.free()
	theon = null
	dogs = null
	torches = null
	keeper = null
	horse = null
	hunting = false
	fallen = false
	riding_off = false
	trail.clear()
	game.hero.resting = false
	game.hero.position = Vector3.ZERO
	game.director.reset()
	if not silent:
		r.stop = id
		game.ui.veil.scene(title())
	land = Land.new()
	add_child(land)
	land.build(id)
	game.body.position = Land.START if id != "toupeira" else Vector3(0, 0, 9)
	game.body.velocity = Vector3.ZERO
	game.view.yaw = 0.0
	game.view.zoom = 4.0
	game.hero.rotation.y = PI
	if restoring and not id == "latidos":
		var p: Array = game.state.wall_pos
		game.body.position = Vector3(p[0], p[1], p[2])
	game.state.erase("wall_pos")
	if story.together():
		theon = Actor.new("Theon")
		add_child(theon)
		theon.position = game.body.position + Vector3(1.1, 0, 0.9)
		theon.rotation.y = PI
		if id != "latidos" and id != "toupeira":
			horse = Horse.new("4b3a2e", "4a4f5c")
			add_child(horse)
			horse.rotation.y = PI
	set_scene(id)
	if silent:
		return
	var hunt_now: bool = id == "latidos" and r.talked and story.together()
	if hunt_now and r.caught:
		start_fight()
	elif hunt_now:
		start_hunt()
	checkpoint()
	if hunt_now:
		return
	if r.talked:
		game.ui.page(title(), objective(), {"Continuar": game.resume})
	elif id == "latidos" and not story.together():
		converse(id)
	elif id in RIDES:
		game.ui.page(title(), objective(), {"Continuar": game.resume})
	else:
		game.ui.page("Rumo à Muralha   /   " + title(), game.duel.line(story.graph[id][0] + "-000").text, {"Continuar": converse.bind(id) if id == "latidos" else game.resume})


## Puts Theon, the horse and the keeper where the scene needs them.
func set_scene(id: String) -> void:
	match id:
		"fogueira", "segredo":
			if theon:
				# The first night he sits where a dog would.
				theon.position = Land.FIRE + (Vector3(-2.5, -Actor.SEAT, -2.6) if id == "fogueira" else Vector3(-1.6, -Actor.SEAT, 0.2))
				theon.resting = true
				turn_to(theon, Land.FIRE)
				horse.position = Land.FIRE + Vector3(3.6, 0, -3.6) if id == "fogueira" else Land.FIRE + Vector3(4.6, 0, -2.4)
				horse.rotation.y = -2.2
		"trilha", "norte":
			if theon:
				horse.position = game.body.position + Vector3(-2.0, 0, 0.3)
				ride()
		"sal":
			if theon:
				theon.position = Land.CROSS + Vector3(-0.6, 0, 0)
				theon.rotation.y = -PI / 2
				horse.position = Land.CROSS + Vector3(-2.8, 0, 1.6)
				horse.rotation.y = -PI / 2
		"toupeira":
			keeper = Actor.new("Taverneiro")
			add_child(keeper)
			keeper.position = Vector3(4.35, 0, 4.6)
			keeper.rotation.y = -PI / 2
			if theon:
				theon.position = Land.TABLE + Vector3(-1.0, -Actor.SEAT, 0)
				theon.rotation.y = PI / 2
				theon.resting = true


func turn_to(person: Node3D, point: Vector3) -> void:
	person.global_rotation.y = atan2(point.x - person.global_position.x, point.z - person.global_position.z)


func ride() -> void:
	theon.seated = 1.0
	theon.position = horse.position + horse.saddle().rotated(Vector3.UP, horse.rotation.y) - Vector3.UP * 0.81
	theon.rotation.y = horse.rotation.y


# --- frame ----------------------------------------------------------------


## One tick of everyone on stage.
func step(dt: float) -> void:
	if not loaded:
		return
	var exploring: bool = not game.ui.card.visible
	if keeper:
		keeper.ambient_motion(0, dt)
	if fight:
		if theon:
			theon.animate(0, dt)
		return
	if horse:
		walk_horse(dt, exploring)
	if theon and not (r.stop in RIDES or riding_off):
		if r.stop == "latidos" and exploring:
			follow_her(dt)
		else:
			theon.animate(0, dt)


## The horse follows, or carries Theon away.
func walk_horse(dt: float, exploring: bool) -> void:
	var speed := 0.0
	if riding_off and exploring:
		# West, until the snow closes behind him.
		speed = 4.5
		horse.rotation.y = lerp_angle(horse.rotation.y, -PI / 2, minf(dt * 3, 1))
		horse.position.x -= speed * dt
		if horse.position.x < -34:
			riding_off = false
			theon.free()
			horse.free()
			theon = null
			horse = null
			return
	elif r.stop in RIDES and exploring:
		var side := Basis(Vector3.UP, game.hero.rotation.y) * Vector3(1.9, 0, 0.2)
		var gap: Vector3 = (game.body.position + side - horse.position) * Vector3(1, 0, 1)
		if gap.length() > 0.3:
			speed = minf(gap.length() * 2.4, 6.5)
			horse.position += gap.normalized() * minf(speed * dt, gap.length())
			horse.rotation.y = lerp_angle(horse.rotation.y, lerp_angle(game.hero.rotation.y, atan2(gap.x, gap.z), clampf((gap.length() - 1.2) / 3, 0, 1)), minf(dt * 4, 1))
	horse.animate(speed, dt)
	if theon and (r.stop in RIDES or riding_off):
		ride()
		theon.animate(0, dt)


## He keeps to her pace, a few steps behind.
func follow_her(dt: float) -> void:
	var point: Vector3 = game.body.position * Vector3(1, 0, 1)
	if trail.is_empty() or point.distance_to(trail.back()) > 0.35:
		trail.append(point)
	var speed := 0.0
	if not fallen and trail.size() > 4:
		# A little to her side, so he never hides her from the camera.
		var way: Vector3 = trail.front() + Basis(Vector3.UP, game.hero.rotation.y) * Vector3(-1.2, 0, 0) - theon.position
		way.y = 0
		speed = minf(6.4, way.length() / dt)
		theon.position += way.normalized() * speed * dt
		theon.rotation.y = lerp_angle(theon.rotation.y, atan2(way.x, way.z), minf(dt * 10, 1))
		if way.length() <= speed * dt + 0.01:
			trail.pop_front()
	theon.position.y = move_toward(theon.position.y, -Actor.SEAT if fallen else 0.0, dt * 1.6)
	theon.resting = fallen
	theon.animate(speed, dt)


## The player's tick: walking, fleeing or fighting.
func drive(dt: float) -> void:
	if fight:
		fight.step(dt)
		if fight.result == "lost":
			beaten()
		elif fight.result == "won":
			escaped()
		return
	game.move_player(dt)
	if hunting:
		hunt(dt)
	elif r.stop in RIDES:
		var waiting := story.stretches(r.stop)
		if int(r.bits) < waiting.size() and game.body.position.z < Land.START.z - 6 - 10 * int(r.bits):
			converse(waiting[int(r.bits)])


# --- the hunt -------------------------------------------------------------


## The flight from the dogs, planned by the route she chose.
func start_hunt() -> void:
	hunting = true
	var plan: Array = ROUTES.get(r.route, ROUTES.velocidade)
	hunters = Land.START.z + plan[0] - Nights.delay(game.state)
	pause_left = plan[2]
	breath = 100.0
	torches = Node3D.new()
	add_child(torches)
	for i in 5:
		var spot := Vector3((i - 2) * 2.6, 1.9 + 0.25 * (i % 2), 1.4 * (i % 3))
		var glow := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.2
		mesh.height = 0.62
		glow.mesh = mesh
		var fire := StandardMaterial3D.new()
		fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fire.albedo_color = Color("ff9a3c")
		fire.disable_fog = true
		glow.material_override = fire
		glow.position = spot
		torches.add_child(glow)
		if i % 2 == 0:
			var light := OmniLight3D.new()
			light.position = spot
			light.light_color = Color("ff8a45")
			light.omni_range = 9
			light.light_energy = 2.4
			torches.add_child(light)
	torches.position.z = hunters
	dogs = AudioStreamPlayer.new()
	add_child(dogs)
	if DisplayServer.get_name() != "headless":
		dogs.stream = barking()
		dogs.volume_db = -60
		dogs.play()
	game.ui.page(title(), Controls.text(HINTS[r.route]), {"Fugir": game.resume})


func lead() -> float:
	return hunters - maxf(game.body.position.z, theon.position.z)


func in_creek() -> bool:
	var p: Vector3 = game.body.position
	return absf(p.x - Land.creek(p.z)) < 1.35


## Torches and barking come closer; being reached turns it into a fight.
func hunt(dt: float) -> void:
	var plan: Array = ROUTES.get(r.route, ROUTES.velocidade)
	var pace: float = plan[1]
	if pause_left > 0:
		pause_left -= dt
		pace = 0
	elif r.route == "cautela" and in_creek():
		pace = 1.9
	hunters -= pace * dt
	torches.position.z = hunters
	for i in torches.get_child_count():
		torches.get_child(i).position.y += 0.004 * sin(Time.get_ticks_msec() * 0.006 + i)
	var travel: Vector3 = game.body.get_real_velocity()
	if fallen:
		pass
	elif Vector2(travel.x, travel.z).length() > 4.0:
		breath -= plan[3] * dt
		if breath <= 0:
			breath = 0
			fallen = true
	else:
		breath = minf(100, breath + 20 * dt)
	dogs.volume_db = game.music.volume_db + (-60.0 if pause_left > 0 else clampf(2.0 - 0.55 * lead(), -34.0, 2.0))
	if lead() < 3:
		hunting = false
		r.caught = true
		checkpoint()
		arrive("latidos")
	elif game.body.position.z < Land.START.z - Land.RUN and game.body.position.distance_to(theon.position) < 9:
		escaped()


func start_fight() -> void:
	game.body.position = Vector3(0, 0, 3)
	theon.position = Vector3(1.6, 0, 7.5)
	fight = Melee.new()
	add_child(fight)
	fight.begin(game, 2, [], int(r.falls), "Caçador", "Caçador de Ramsay")
	game.ui.page("Os caçadores", Controls.text("As guias seguram os cães. Os homens deram a volta.\n\n{strike}   •   Golpe, três em sequência\n{guard}   •   Guarda\n{dodge}   •   Esquiva"), {"Lutar": game.resume})


func beaten() -> void:
	r.falls = int(r.falls) + 1
	fight.result = "over"
	game.ui.page("Os caçadores", "Desarmada. Theon ainda está de pé atrás dela.", {"Lutar de novo": arrive.bind("latidos")})


## The hunters are gone, outrun or beaten.
func escaped() -> void:
	hunting = false
	if dogs:
		dogs.stop()
	var text := "Os homens largam as armas e somem entre as árvores." if fight else "As tochas ficam pequenas. Depois, só neve."
	drop_sword()
	game.state["fuga_norte"] = "luta" if r.caught else r.route
	r.falls = 0
	game.ui.page(title(), text, {"Seguir viagem": travel})


## Six dogs a long way off, made of noise and a falling growl.
func barking() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var rate := 16000
	var count := rate * 6
	var mix := PackedFloat32Array()
	mix.resize(count)
	for bark in 19:
		var at := rng.randi_range(0, count - rate / 2)
		var pitch := rng.randf_range(210, 390)
		var gain := rng.randf_range(0.25, 0.7)
		var low := 0.0
		for i in int(rate * 0.17):
			var s := float(i) / rate
			low = lerpf(low, rng.randf_range(-1, 1), 0.35)
			var body := sin(TAU * (pitch * s - pitch * 1.3 * s * s))
			mix[at + i] += (signf(body) * 0.35 + body * 0.5 + low * 0.8) * gain * sin(PI * minf(s / 0.17, 1)) * exp(-7 * s)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var far := 0.0
	for i in count:
		far = lerpf(far, mix[i], 0.32)
		bytes.encode_s16(i * 2, int(clampf(far, -1, 1) * 30000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = bytes
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = count
	return clip


# --- talk -----------------------------------------------------------------


## The one thing to do at this stop, if there is one now.
func marks() -> Array:
	if fight:
		return []
	if hunting:
		return [mark("Levantar Theon", theon.position, 2.2, 0.9)] if fallen else []
	if r.talked:
		return [] if r.stop in FIRES + ["toupeira"] else [mark("Seguir viagem", Land.EXIT, 4.5)]
	if r.stop in FIRES:
		return [mark("Sentar-se junto ao fogo", Land.FIRE, 3.2, 1.5)]
	if r.stop == "sal" and theon:
		return [mark("Falar com Theon", theon.position, 3, OVERHEAD)]
	if r.stop == "toupeira":
		return [mark("Sentar-se com Theon" if theon else "Sentar-se", Land.TABLE, 2.8, 1.3)]
	return []


func hours() -> Vector2:
	return Vector2(19.5, 23) if r.stop in FIRES + ["toupeira"] else super()


func ground(at: Vector3) -> String:
	return land.ground(at)


func act() -> void:
	var place := nearby()
	if place.begins_with("Levantar"):
		fallen = false
		breath = 60
	elif place == "Seguir viagem":
		if r.stop == "latidos":
			converse("passos")
		else:
			travel()
	elif place:
		sit()
		converse(r.stop)


func busy() -> bool:
	return hunting or fight != null


## Seats both for a conversation by the fire or table.
func sit() -> void:
	if r.stop == "sal":
		turn_to(theon, game.body.position)
		turn_to(game.hero, theon.position)
		wide()
		return
	var at: Vector3 = Land.TABLE + Vector3(1.0, 0, 0) if r.stop == "toupeira" else Land.FIRE + Vector3(1.6, 0, 0.2)
	game.body.position = at
	game.hero.position.y = -Actor.SEAT
	game.hero.resting = true
	turn_to(game.hero, Land.TABLE if r.stop == "toupeira" else Land.FIRE)
	wide()


## Narration looks at the place, not at the back of her head.
func wide() -> void:
	var at: Vector3 = {"toupeira": Land.TABLE, "sal": Land.CROSS}.get(r.stop, Land.FIRE)
	# A little low: the words cover the bottom of the picture.
	var aim := Vector3(0, 0.45, 0)
	match r.stop:
		"fogueira":
			game.view.position = at + Vector3(-1.6, 1.7, 5.4)
		"segredo":
			game.view.position = at + Vector3(-0.2, 1.9, 7.0)
		"toupeira": game.view.position = at + Vector3(0.2, 1.75, 3.9)
		"sal": game.view.position = at + Vector3(1.4, 1.9, 5.2)
		_:
			game.follow()
			return
	game.view.look_at(at + aim)


func converse(id: String) -> void:
	story.open(id)
	advance()


func choose(label: String) -> void:
	story.choose(label)
	advance()


## The next line, choice or end of a conversation.
func advance() -> void:
	var id := story.next()
	if id:
		var line: Dictionary = game.duel.line(id)
		var cue: Array = game.director.cue_of(line)
		var who: String = cue[0] if cue else line.who.split(" (")[0]
		var speaker: Node3D = {"ELEONORA": game.hero, "THEON": theon, "TAVERNEIRO": keeper}.get(who)
		if speaker:
			game.director.portrait(speaker, game.duel.feeling(line), line.who != "", line)
		else:
			game.director.reset()
			wide()
		var text := spoken_text(line)
		game.ui.speech(line.name if line.name else title(), text, {"Continuar": advance})
		return
	if story.choices:
		offer(story.choices.keys(), choose)
		return
	game.director.reset()
	after(story.scene)


## What a finished scene changes on stage.
func after(scene: String) -> void:
	if scene.begins_with("trecho"):
		r.bits = int(r.bits) + 1
		r.talked = int(r.bits) >= story.stretches(r.stop).size()
		checkpoint()
		game.resume()
		return
	if scene == "passos":
		travel()
		return
	r.talked = true
	game.hero.resting = false
	if scene == "latidos":
		checkpoint()
		if story.together():
			arrive("latidos")
		else:
			game.resume()
	elif scene in FIRES:
		checkpoint()
		wide()
		game.ui.page(title(), "O fogo dura até de manhã.", {"Seguir viagem": travel})
	elif scene == "sal":
		if not story.together():
			riding_off = true
		else:
			turn_to(theon, Land.EXIT)
		checkpoint()
		game.ui.page(title(), objective(), {"Continuar": game.resume})
	else:
		finish()


## On to the next stop.
func travel() -> void:
	var from: String = r.stop
	var next_stop := story.following(from)
	r.passed.append(from)
	r.stop = next_stop
	r.talked = false
	r.bits = 0
	r.caught = false
	game.ui.page("Rumo à Muralha", "%s   →   %s" % [Story.PLACES[from], Story.PLACES[next_stop]], {"Seguir": game.bedtime.open.bind("muralha_" + from, false, arrive.bind(next_stop))})


func finish() -> void:
	r.passed.append(r.stop)
	r.stop = "fim"
	checkpoint()
	ending()


## The last page before Castle Black.
func ending() -> void:
	game.director.reset()
	game.hero.resting = false
	game.hero.position = Vector3.ZERO
	r_wide_end()
	var world: Dictionary = game.state
	var fate: String = {"ficou": "Ficou em Winterfell", "partiu": "Partiu para as Ilhas de Ferro"}.get(world.get("theon_final", ""), "Ao lado de Eleonora")
	var report := "Theon   •   " + fate + "\nNome   •   " + str(int(world.theon_nome))
	if world.has("segredo_meninos"):
		report += "\nO segredo de Bran e Rickon   •   " + ("Contado a Theon" if world.segredo_meninos == "theon" else "Guardado")
	report += "\n\nFim da Missão 4."
	if not saving:
		report += "\nFalha ao salvar."
	game.ui.page("Rumo à Muralha   /   Desfecho", report, {"Seguir para Castelo Negro": game.bedtime.open.bind("muralha_toupeira", true, game.enter.call_deferred.bind("castle")), "Menu principal": game.menu})


func r_wide_end() -> void:
	game.view.position = Land.TABLE + Vector3(1.2, 1.75, 3.6)
	game.view.look_at(Land.TABLE + Vector3(-0.4, 0.7, 0))


# --- pages ----------------------------------------------------------------


func title() -> String:
	return Story.PLACES.get(r.stop, "Vila Toupeira")


func objective() -> String:
	if fight:
		return "Vença os caçadores"
	if hunting:
		return "Fuja para o norte   •   %d m" % maxi(0, int(game.body.position.z - (Land.START.z - Land.RUN)))
	if not r.talked:
		if r.stop in FIRES:
			return title() + "   •   Vá até o fogo"
		if r.stop == "sal":
			return title() + "   •   Fale com Theon na encruzilhada"
		if r.stop == "toupeira":
			return title() + "   •   Sente-se à mesa"
	return title() + "   •   Siga para o norte"


func meter(value: float) -> String:
	return "◆".repeat(ceili(value / 20)) + "◇".repeat(5 - ceili(value / 20))


## Objective, distance of the torches, breath, and what E does here.
func hud() -> void:
	if fight:
		game.ui.hud.text = fight.hud()
		return
	var place := nearby()
	var text := objective()
	if hunting:
		text += "\nTochas   %d m     Theon   %s" % [int(lead()), "Caiu. Volte por ele" if fallen else meter(breath)]
		if r.route == "cautela":
			text += "\n" + ("No riacho, sem rastro" if in_creek() else "Fora da água, eles seguem o rastro")
		text += "\n" + Controls.text("{interact}   •   " + place if place else "{run}   Correr     {pause}   Pausa")
	else:
		if theon:
			text += "\nNome   " + str(int(game.state.theon_nome))
		text += "\n" + Controls.text("{interact}   •   " + place if place else "{map}   Mapa     {journal}   Diário     {pause}   Pausa")
	text += warning()
	game.ui.hud.text = text


func heading() -> String:
	return "Rumo à Muralha"


func map_page() -> void:
	var lines := ["     Winterfell"]
	for id: String in story.stops():
		lines.append(("◆" if id in r.passed else ("▶" if id == r.stop else "◇")) + "   " + Story.PLACES[id])
	lines.append("     Castelo Negro")
	game.ui.page("Rumo à Muralha   /   Mapa", "\n".join(lines), {"Voltar": game.resume})


func journal() -> void:
	var notes := []
	var world: Dictionary = game.state
	if world.get("fuga_norte", "") == "pao":
		notes.append("Theon guardou pão. Os cães pararam por causa dele.")
	if world.get("segredo_meninos", "") == "theon":
		notes.append("Contei a Theon que Bran e Rickon estão vivos.")
	elif world.get("segredo_meninos", "") == "guardado":
		notes.append("Não contei. Ele percebeu.")
	match world.get("escolha_theon", ""):
		"propria": notes.append("Dei a ele as duas estradas. Ele escolheu a Muralha.")
		"mar", "partida": notes.append("Theon foi para o mar. Avisou.")
	game.ui.page("Diário   /   Rumo à Muralha", objective() + ("\n\n" + "\n".join(notes) if notes else ""), {"Mapa": map_page, "Voltar": game.resume})


## Saves. During a chase or fight, the last safe place is kept.
func checkpoint() -> void:
	keep_place("wall_pos", not hunting and not fight)
