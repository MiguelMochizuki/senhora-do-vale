extends Node3D
## Mission 4: to the Wall. It takes the road's place in main.gd and answers
## the same calls. The dogs are only heard and the hunters are torches, until
## the hunters catch up: then it is swords. Lines are the book's; see
## wall_story.gd.

const Actor = preload("res://scripts/characters/actor.gd")
const Horse = preload("res://scripts/characters/horse.gd")
const Land = preload("res://scripts/missions/wall/wall_land.gd")
const Story = preload("res://scripts/missions/wall/wall_story.gd")
const State = preload("res://scripts/persistence/world_state.gd")
const Melee = preload("res://scripts/combat/melee.gd")
const FIRES := ["fogueira", "segredo"]
const RIDES := ["trilha", "norte"]
## Metres of lead, hunters' speed, seconds they stop, Theon's breath lost per
## second of running.
const ROUTES := {"velocidade": [44.0, 4.3, 0.0, 15.0], "cautela": [27.0, 4.9, 0.0, 10.0], "pao": [32.0, 4.3, 15.0, 10.0]}
const HINTS := {"velocidade": "Corra com Shift, mas deixe Theon respirar. Se ele cair, volte e aperte E.",
	"cautela": "Siga pela água: dentro do riacho, eles perdem o rastro.\nSe Theon cair, volte e aperte E.",
	"pao": "Os cães pararam na clareira. Aproveite a distância.\nSe Theon cair, volte e aperte E."}

var game: Node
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
var saving := true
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
	land = Land.new()
	add_child(land)
	land.build(id)
	game.body.position = Land.START if id != "toupeira" else Vector3(0, 0, 9)
	game.body.velocity = Vector3.ZERO
	game.yaw = 0.0
	game.zoom = 4.0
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
	hunters = Land.START.z + plan[0]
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
	game.ui.page(title(), HINTS[r.route], {"Fugir": game.resume})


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
	game.ui.page("Os caçadores", "As guias seguram os cães. Os homens deram a volta.\n\nClique ou E   •   Golpe, três em sequência\nBotão direito ou Q   •   Guarda\nEspaço   •   Esquiva", {"Lutar": game.resume})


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


## The action within reach, or "".
func nearby() -> String:
	if fight:
		return ""
	var p: Vector3 = game.body.position * Vector3(1, 0, 1)
	if hunting:
		return "Levantar Theon" if fallen and p.distance_to(theon.position * Vector3(1, 0, 1)) < 2.2 else ""
	if not r.talked:
		if r.stop in FIRES and p.distance_to(Land.FIRE) < 3.2:
			return "Sentar-se junto ao fogo"
		if r.stop == "sal" and theon and p.distance_to(theon.position) < 3:
			return "Falar com Theon"
		if r.stop == "toupeira" and p.distance_to(Land.TABLE) < 2.8:
			return "Sentar-se com Theon" if theon else "Sentar-se"
	elif r.stop not in FIRES + ["toupeira"] and Vector2(p.x, p.z).distance_to(Vector2(Land.EXIT.x, Land.EXIT.z)) < 4.5:
		return "Seguir viagem"
	return ""


## Every key of the mission, walking, fleeing or fighting.
func key(code: Key) -> void:
	match code:
		KEY_ESCAPE: pause()
		KEY_E:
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
		KEY_M:
			if not fight and not hunting: map_page()
		KEY_J, KEY_TAB:
			if not fight and not hunting: journal()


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
	# The page covers the left half, so both of them are framed to the right.
	var aim := Vector3(-1.5, 0.7, 0)
	match r.stop:
		"fogueira":
			game.camera.position = at + Vector3(-3.0, 2.0, 7.4)
			aim.x = -4.0
		"segredo":
			game.camera.position = at + Vector3(-0.2, 1.9, 7.0)
			aim.x = -2.0
		"toupeira": game.camera.position = at + Vector3(0.2, 1.75, 3.9)
		"sal": game.camera.position = at + Vector3(1.4, 1.9, 5.2)
		_:
			game.follow()
			return
	game.camera.look_at(at + aim)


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
		var who: String = line.who.split(" (")[0]
		var speaker: Node3D = {"ELEONORA": game.hero, "THEON": theon, "TAVERNEIRO": keeper}.get(who)
		if speaker:
			game.director.portrait(speaker, game.duel.feeling(line))
		else:
			game.director.reset()
			wide()
		var text: String = ("(" + line.dir + ") " if line.dir else "") + line.text
		game.ui.page(line.name if line.name else title(), text, {"Continuar": advance})
		return
	if story.choices:
		var actions := {}
		for label: String in story.choices:
			actions[label] = choose.bind(label)
		game.ui.page("Eleonora", "Escolha uma resposta.", actions)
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
	game.ui.page("Rumo à Muralha", "%s   →   %s" % [Story.PLACES[from], Story.PLACES[next_stop]], {"Seguir": arrive.bind(next_stop)})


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
	game.ui.page("Rumo à Muralha   /   Desfecho", report, {"Seguir para Castelo Negro": game.enter_castle.call_deferred, "Menu principal": game.menu})


func r_wide_end() -> void:
	game.camera.position = Land.TABLE + Vector3(1.2, 1.75, 3.6)
	game.camera.look_at(Land.TABLE + Vector3(-0.4, 0.7, 0))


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
		text += "\n" + ("E   •   " + place if place else "Shift   Correr     Esc   Pausa")
	else:
		if theon:
			text += "\nNome   " + str(int(game.state.theon_nome))
		text += "\n" + ("E   •   " + place if place else "M   Mapa     J   Diário     Esc   Pausa")
	if not saving:
		text += "\nFalha ao salvar. Tente novamente pelo menu."
	game.ui.hud.text = text


func pause() -> void:
	game.ui.page("Rumo à Muralha", objective(), {"Retomar": game.resume, "Salvar": game.save_game, "Carregar": game.load_page,
		"Guarda-roupa": game.open_wardrobe, "Configurações": game.settings, "Menu principal": game.menu})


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
	var p: Vector3 = game.body.position
	game.state.pos = [p.x, p.y, p.z]
	game.state.yaw = game.yaw
	if not hunting and not fight:
		game.state["wall_pos"] = [p.x, p.y, p.z]
	saving = State.save(game.state, game.save_path)
	game.state.erase("wall_pos")
