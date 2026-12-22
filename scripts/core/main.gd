extends Node3D
## The game: menu, saving, the player's body and camera, and Mission 1 in the
## Eyrie. Later missions are nodes that take over step, keys and HUD while
## they last ([member road] and [member north]).

const State = preload("res://scripts/persistence/world_state.gd")
const Actor = preload("res://scripts/characters/actor.gd")
const Duel = preload("res://scripts/dialogue/duel.gd")
const Wardrobe = preload("res://scripts/characters/wardrobe.gd")
const Features = preload("res://scripts/characters/features.gd")
const Vale = preload("res://scripts/missions/eyrie/vale.gd")
const PanelUI = preload("res://scripts/ui/panel.gd")
const POINTS := {"Mindinho": Vector3(0, 0, -13), "Yohn Royce": Vector3(-9, 0, 0), "Porta da Lua": Vector3(9, 0, 0), "Portões da Lua": Vector3(0, 0, 15),
	"Baú": Vector3(-3.7, 0, 12.6), "Celas do céu": Vector3(9, 0, -5.5)}
## How she wears her hair until the player changes it.
const FIRST_HAIR := "folha"
const LEVERS := ["royce", "carta", "prova_marillion"]
const FAREWELLS := {"robin": "Falar com Robin", "harry": "Falar com Harrold Hardyng", "mya": "Falar com Mya Stone", "lothor": "Falar com Ser Lothor"}
const ITEMS := "res://data/items/eyrie_items.json"
const TEXTS := "res://data/items/textos.json"

var ui := PanelUI.new()
## Interaction points: the fixed ones above and the readable places.
var points := POINTS.duplicate()
var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ITEMS)).places
var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
var body := CharacterBody3D.new()
var hero := Actor.new("Eleonora")
var dressing: CanvasLayer
var face_room: CanvasLayer
var _worn: Array = []
var camera := Camera3D.new()
var vale := Vale.new()
var duel := Duel.new()
var state := State.fresh()
var yaw := 0.0
var pitch := -0.23
var zoom := 4.0
## Sideways shift of the camera, used in fights to clear her back.
var shoulder := 0.0
var boom_length := 4.0
var camera_height := 1.5
var playing := false
var save_path: String = State.FILE
var library := preload("res://scripts/persistence/library.gd").new()
var north: Node3D
var road: Node3D
var dormant: Array[Node] = []
var sensitivity := 0.003
var actors: Array[Node3D] = []
var director := preload("res://scripts/dialogue/direction.gd").new()
var music := preload("res://scripts/core/sound.gd").new()
var departure: Tween
var companions: Array[Node3D] = []
var household := preload("res://scripts/ai/household.gd").new()
## The open conversation: lines still to show, the options at its end.
var beat_lines: Array = []
var beat_options: Array = []
var beat_done := false
var talk_title := ""
var after_talk: Callable
## Who the camera holds during narration; none while she dreams.
var host: Node3D
var dreaming := false
var asked_at := 0
## Mindinho reads hesitation and haste. Tests turn the clock off.
var timing := true
var subtitle := ""
var subtitle_left := 0.0


func _ready() -> void:
	for place: String in places:
		var at: Array = places[place].at
		points[place] = Vector3(at[0], at[1], at[2])
	add_child(vale)
	add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.height = 1.8
	shape.shape.radius = 0.32
	shape.position.y = 0.9
	body.add_child(shape)
	body.add_child(hero)
	for role: String in ["Mindinho", "Royce", "Mord"]:
		var npc := Actor.new("Guarda" if role == "Mord" else role)
		npc.name = role
		npc.position = POINTS[{"Mindinho": "Mindinho", "Royce": "Yohn Royce", "Mord": "Celas do céu"}[role]]
		if role == "Royce":
			npc.rotation.y = PI / 2
		elif role == "Mord":
			npc.rotation.y = -PI / 2
		add_child(npc)
		var obstacle := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		collider.shape = CapsuleShape3D.new()
		collider.shape.radius = 0.3
		collider.shape.height = 1.8
		collider.position.y = 0.9
		obstacle.add_child(collider)
		npc.add_child(obstacle)
		actors.append(npc)
	add_child(household)
	household.setup(vale, body)
	add_child(camera)
	add_child(director)
	director.setup(camera)
	add_child(music)
	add_child(ui)
	var prefs := ConfigFile.new()
	if prefs.load("user://prefs.cfg") == OK:
		sensitivity = prefs.get_value("game", "mouse", sensitivity)
		ui.font_size = prefs.get_value("game", "size", 20)
		music.volume_db = prefs.get_value("game", "volume", -8.0)
		get_viewport().msaa_3d = prefs.get_value("game", "msaa", Viewport.MSAA_2X)
	else:
		music.volume_db = -8
	restore(State.fresh())
	menu()


## Puts the world [param data] describes back on stage.
func restore(data: Dictionary) -> void:
	dreaming = false
	director.reset()
	hero.position = Vector3.ZERO
	state = data
	body.position = Vector3(data.pos[0], data.pos[1], data.pos[2])
	body.velocity = Vector3.ZERO
	yaw = data.yaw
	hero.rotation.y = yaw + PI
	get_dressed()
	follow()


## Puts on what the save says she is wearing.
func get_dressed() -> void:
	var outfit := [Wardrobe.dress_of(state), Wardrobe.hair_of(state)]
	if outfit != _worn:
		hero.wear(outfit[0], outfit[1])
		_worn = outfit
	hero.visage.sculpt(her_face())


## The face of this journey; the original one if nobody changed it.
func her_face() -> Dictionary:
	return Features.clean(state.rosto) if state.get("rosto") is Dictionary else Features.official()


## Opens the face room over the current page. The face belongs to the journey.
func open_face_room() -> void:
	if is_instance_valid(face_room) and not face_room.is_queued_for_deletion():
		return
	face_room = preload("res://scripts/ui/face_room.gd").new()
	face_room.outfit = [dressing.dress, dressing.hair] if is_instance_valid(dressing) else _worn.duplicate()
	face_room.note = "Este rosto é desta partida."
	add_child(face_room)
	face_room.changed.connect(keep_face)
	face_room.open(ui, her_face(), Features.official())


## A new journey begins in the face room, with her as she was drawn. The story
## waits until the player is content with her.
func create() -> void:
	if is_instance_valid(face_room) and not face_room.is_queued_for_deletion():
		return
	face_room = preload("res://scripts/ui/face_room.gd").new()
	face_room.outfit = ["costume", FIRST_HAIR]
	face_room.note = "É assim que ela vai entrar na história."
	face_room.leave_text = "Começar"
	face_room.back_text = "Menu"
	face_room.last = Features.read(Features.LAST)
	add_child(face_room)
	face_room.changed.connect(func(face: Dictionary) -> void: _say_kept(Features.write(face, Features.LAST)))
	face_room.closed.connect(func() -> void: start(face_room.result()))
	face_room.cancelled.connect(menu)
	face_room.open(ui, Features.official(), Features.official())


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
		get_dressed()
		pause_game())
	dressing.closed.connect(pause_game)
	dressing.face_wanted.connect(open_face_room)
	dressing.open(ui, Wardrobe.dress_of(state), Wardrobe.hair_of(state))
	dressing.look.visage.sculpt(her_face())


## Ends the farewell scene and dismisses the companions.
func clear_departure() -> void:
	if departure:
		departure.kill()
		departure = null
	for companion in companions:
		remove_child(companion)
		companion.queue_free()
	companions.clear()


## The title page.
func menu() -> void:
	close_north()
	director.reset()
	clear_departure()
	playing = false
	camera.position = Vector3(-3, 2, 5)
	camera.look_at(Vector3(-3, 2, -9))
	ui.page("A Senhora do Vale", "ATO I     /     O TORDO     •     303 DC", {
		"Novo jogo": create, "Continuar": continue_latest, "Carregar partida": load_page,
		"Configurações": settings, "Créditos": credits, "Sair": get_tree().quit})


func credits() -> void:
	ui.page("Para Bebel", "De Miguel, para quem sabe que ficar também é uma escolha.\n\nUma história privada e sem fins comerciais. Feita em Godot.", {"Voltar": menu})


func settings() -> void:
	ui.page("Configurações", "Sensibilidade  %.1f    •    Texto  %d px" % [sensitivity * 1000, ui.font_size], {
		"Alternar sensibilidade": preferences.bind(true), "Alternar tamanho do texto": preferences.bind(false),
		"Som   •   " + ("desligado" if music.volume_db < -50 else "ligado"): toggle_sound,
		"Suavização de bordas   •   " + ("desligada" if get_viewport().msaa_3d == 0 else "ligada"): toggle_msaa,
		"Alternar tela cheia": fullscreen, "Voltar": pause_game if playing else menu})


func toggle_msaa() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X if get_viewport().msaa_3d == 0 else Viewport.MSAA_DISABLED
	save_preferences()
	settings()


func toggle_sound() -> void:
	music.volume_db = -8 if music.volume_db < -50 else -80
	save_preferences()
	settings()


func fullscreen() -> void:
	get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


## Steps the mouse sensitivity, or the text size when [param mouse] is false.
func preferences(mouse: bool) -> void:
	if mouse:
		sensitivity = 0.0015 if sensitivity > 0.004 else sensitivity + 0.0015
	else:
		ui.font_size = 24 if ui.font_size == 20 else 20
	save_preferences()
	settings()


func save_preferences() -> void:
	var prefs := ConfigFile.new()
	prefs.set_value("game", "mouse", sensitivity)
	prefs.set_value("game", "size", ui.font_size)
	prefs.set_value("game", "volume", music.volume_db)
	prefs.set_value("game", "msaa", get_viewport().msaa_3d)
	prefs.save("user://prefs.cfg")


## A new journey, in a file of its own, with the face made for it if any.
func start(face: Dictionary = {}) -> void:
	close_north()
	if library.managed(save_path):
		save_path = library.new_path()
	if state.departed:
		reset_vale()
	var journey := State.fresh()
	journey["penteado"] = FIRST_HAIR
	if face:
		journey["rosto"] = face
	restore(journey)
	playing = true
	director.winter()
	dreaming = true
	converse("sonho", "Winterfell   /   Sonho")


func reset_vale() -> void:
	clear_departure()
	vale.dawn()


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
	close_north()
	if state.departed:
		reset_vale()
	restore(data)
	playing = true
	if state.has("castle"):
		enter_castle()
	elif state.has("wall"):
		enter_wall()
	elif state.has("winter"):
		enter_north()
	elif state.has("road"):
		enter_road()
	elif state.departed:
		ending()
	elif state.result == "oferta":
		# Saves from before the dialogue book stopped at the counteroffer.
		state.result = ""
		converse("contraproposta", "O Tordo")
	else:
		resume()


## Closes the page and gives control back.
func resume() -> void:
	dreaming = false
	director.reset()
	hero.position = Vector3.ZERO
	ui.close()
	follow()


func pause_game() -> void:
	if road:
		road.pause()
		return
	if north:
		north.pause()
		return
	ui.page("Ninho da Águia", objective(), {"Retomar": resume, "Salvar": save_game, "Carregar": load_page, "Guarda-roupa": open_wardrobe, "Configurações": settings, "Menu principal": menu})


## Saves through the current mission, which knows its own checkpoint.
func save_game() -> void:
	if road:
		road.checkpoint()
		ui.page("Partida salva" if road.saving else "Falha ao salvar", summary(state), {"Voltar": pause_game})
		return
	if north:
		north.checkpoint()
		ui.page("Partida salva" if north.saving else "Falha ao salvar", summary(state), {"Voltar": pause_game})
		return
	state.pos = [body.position.x, body.position.y, body.position.z]
	state.yaw = yaw
	ui.page("Partida salva" if State.save(state, save_path) else "Falha ao salvar", summary(state), {"Voltar": pause_game})


## Two lines about a save, for the list of games.
func summary(data: Dictionary) -> String:
	if data.has("castle"):
		var castle := preload("res://scripts/missions/castle_black/castle_story.gd")
		if data.castle.stop == "fim":
			return "Fim do Ato I   •   Castelo Negro\nO coração de Eleonora   •   " + castle.FATES.coracao_eleonora[1].get(data.get("coracao_eleonora", ""), "Ninguém")
		return "Castelo Negro   •   " + castle.PLACES5[data.castle.stop] + "\nNome   %d / 100" % int(data.get("theon_nome", 0))
	if data.has("wall"):
		var fate: String = {"ficou": "Ficou em Winterfell", "partiu": "Partiu para as Ilhas de Ferro"}.get(data.get("theon_final", ""), "Ao lado de Eleonora")
		return "Rumo à Muralha   •   %s\nTheon   •   %s\nNome   %d / 100" % [preload("res://scripts/missions/wall/wall_story.gd").PLACES.get(data.wall.stop, "Vila Toupeira"), fate, int(data.get("theon_nome", 0))]
	if data.has("winter"):
		return "Winterfell   •   %s\nNome   %d / 100   •   Olhos   %d / 5\nEscolta   •   %s" % [data.winter.exit if data.winter.exit else north_title(data.winter.stage), data.winter.name, data.winter.eyes, ", ".join(data.escort) if data.escort else "Sem companhia"]
	if data.has("road"):
		var at: String = preload("res://scripts/missions/road/road_story.gd").TITLES.get(data.road.stop, "Winterfell")
		return "A Estrada   •   %s\nOlhos   %d / 5\nEscolta   •   %s" % [at, int(data.get("olhos_bolton", 0)), ", ".join(data.escort) if data.escort else "Sem companhia"]
	return "O Tordo   •   %s\nEscolta   •   %s\nRelatórios   •   %s" % [data.result if data.result else "Em andamento", ", ".join(data.escort) if data.escort else "Sem companhia", "Sim" if data.reports else "Não"]


func north_title(stage: String) -> String:
	return preload("res://scripts/missions/winterfell/winter.gd").TITLES.get(stage, "Winterfell")


## Whether she has found anything to change Mindinho's mind.
func lever() -> bool:
	for flag: String in LEVERS:
		if state.get(flag, false):
			return true
	return false


## What to do next in the Eyrie.
func objective() -> String:
	match state.result:
		"recusa":
			if lever():
				return "Volte a Mindinho com o que encontrei, ou fuja pelo sul."
			return "Busque uma alavanca: Royce a oeste, o baú no meu quarto, as celas a leste. Ou fuja pelo sul."
		"plena", "vigiada": return "Despeça-se e escolha a escolta nos Portões da Lua, ao sul."
	return "Fale com Mindinho no aposento ao norte."


func journal() -> String:
	var notes := [objective(), summary(state)]
	for flag: String in ["ouviu_corredor", "luva_arqueira", "carta", "prova_marillion", "royce", "cobertor_robin"]:
		if state.get(flag, false):
			notes.append({"ouviu_corredor": "Lembro do corredor.", "luva_arqueira": "A luva de arqueira, para a mão esquerda.",
				"carta": "A carta de meu pai, com a cera inteira.", "prova_marillion": "Uma moeda nova das celas do céu.",
				"royce": "Royce fará a pergunta no conselho.", "cobertor_robin": "O cobertor de Robin, dobrado muito mal."}[flag])
	return "\n".join(notes)


## The point of interest within reach, or "".
func nearest() -> String:
	var found := ""
	var best := 2.6
	for key: String in points:
		var distance := body.position.distance_to(points[key])
		if distance < best:
			found = key
			best = distance
	return found


func _input(event: InputEvent) -> void:
	if not playing or (state.departed and not north and not road):
		return
	if ui.card.visible:
		return
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * sensitivity
		pitch = clampf(pitch - event.relative.y * sensitivity, -1.1, 0.28)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [4, 5]:
			zoom = clampf(zoom + (-0.4 if event.button_index == 4 else 0.4), 1.5, 6)
	if event is InputEventKey and event.pressed and not event.echo:
		if north:
			north.key(event.keycode)
			return
		if road:
			road.key(event.keycode)
			return
		match event.keycode:
			KEY_ESCAPE: pause_game()
			KEY_E: interact(nearest())
			KEY_M: ui.page("Mapa", "Norte   •   Mindinho\nOeste   •   Royce, e o meu quarto com o baú\nLeste   •   Porta da Lua e celas do céu\nSul   •   Portões da Lua", {"Voltar": resume})
			KEY_J, KEY_TAB: open_journal()


## Places the camera behind her, pulled in when a wall is in the way.
## [param delta] 0 jumps there at once.
func follow(delta: float = 0) -> void:
	var smoothing := 1.0 if delta == 0 else 1.0 - exp(-delta * 10)
	camera_height = lerpf(camera_height, body.position.y + 1.5, smoothing)
	var target := Vector3(body.position.x, camera_height, body.position.z) + Basis(Vector3.UP, yaw) * Vector3.RIGHT * shoulder
	camera.fov = lerpf(camera.fov, 70.0 + hero.sprint * 5.0, smoothing)
	var offset := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3.BACK * zoom
	var ray := PhysicsRayQueryParameters3D.create(target, target + offset, 1, [body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var limit := zoom if not hit else maxf(0.08, target.distance_to(hit.position) - 0.12)
	boom_length = minf(limit, lerpf(boom_length, limit, smoothing))
	camera.position = target + offset.normalized() * boom_length
	camera.rotation = Vector3(pitch, yaw, 0)


func _physics_process(delta: float) -> void:
	if road:
		road.step(delta)
		if ui.card.visible:
			hero.animate(0, delta)
			return
		road.drive(delta)
		road.hud()
		return
	if north:
		north.step(delta)
		if ui.card.visible:
			hero.animate(0, delta)
			return
		move_player(delta)
		north.hud()
		return
	if not playing and ui.gallery.visible:
		return
	household.step(delta, body)
	subtitle_left -= delta
	if not ui.card.visible and subtitle_left <= 0:
		var said := household.bark(body)
		if said:
			var entry := duel.line(said)
			subtitle = entry.name + "   ·   " + entry.text
			subtitle_left = 6.0
	for npc in actors:
		npc.ambient_motion(0, delta)
	if ui.card.visible:
		var pace := 1.575 if departure and departure.is_running() else 0.0
		hero.animate(pace, delta)
		for companion in companions:
			companion.animate(pace, delta)
		return
	move_player(delta)
	vale_hud()


## Walks the body from the keys and animates her to the speed it reached.
func move_player(delta: float) -> void:
	var dir := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0, float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP, yaw)
	var speed := 6.0 if Input.is_key_pressed(KEY_SHIFT) else 3.4
	if north and Input.is_key_pressed(KEY_CTRL):
		speed = 1.6
	body.velocity.x = dir.x * speed
	body.velocity.z = dir.z * speed
	body.velocity.y -= 18 * delta
	if body.is_on_floor() and Input.is_key_pressed(KEY_SPACE) and not (north and north.w.stage == "pedra"):
		body.velocity.y = 5
	body.move_and_slide()
	var turn := 0.0
	if dir.length() > 0:
		turn = angle_difference(hero.rotation.y, atan2(dir.x, dir.z))
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(dir.x, dir.z), minf(delta * 12, 1))
	var travel := body.get_real_velocity()
	hero.animate(Vector2(travel.x, travel.z).length(), delta, not body.is_on_floor(), body.velocity.y, turn)
	follow(delta)


func vale_hud() -> void:
	var place := nearest()
	var compass := ["N", "L", "S", "O"][posmod(roundi(-yaw / (PI / 2)), 4)] as String
	ui.hud.text = compass + "   ◆   " + objective() + "\n" + ("E   •   " + place if place else "WASD   Andar     M   Mapa     J   Diário     Esc   Pausa") + ("\n\n" + subtitle if subtitle_left > 0 else "")


## What happens at a place of the Eyrie.
func interact(place: String) -> void:
	if place in places and place != "Baú":
		gather(place)
		return
	match place:
		"Porta da Lua":
			state.ouviu_corredor = true
			ui.page(place, "Reconheço o eco. Na noite em que minha mãe caiu, alguém disse meu nome neste corredor. Posso arriscar uma ameaça.", {"Guardar a lembrança": resume})
		"Yohn Royce":
			if state.result == "recusa" and not state.get("royce", false):
				converse("royce", "Portões da Lua   /   Pátio de armas")
			else:
				director.portrait(actors[1], "desconfiada")
				ui.page(place, "“Um conselho serve para lembrar ao Protetor quem ele serve.”", {"Voltar": resume})
		"Baú":
			if state.get("luva_arqueira", false):
				gather(place)
			else:
				converse("bau", "Meu quarto   /   O baú", gather.bind("Baú"))
		"Celas do céu":
			converse("mord" if state.result == "recusa" and not state.get("prova_marillion", false) else "mord_antes", "Celas do céu")
		"Mindinho":
			hero.global_position = POINTS["Mindinho"] + Vector3(0, 0, 2.35)
			hero.rotation.y = PI
			if state.result == "":
				converse("duelo", "O Tordo")
			elif state.result == "recusa":
				converse("segunda_subida" if lever() else "sem_alavanca", "O Tordo   /   A segunda subida")
			else:
				ui.page(place, objective(), {"Voltar": resume})
		"Portões da Lua":
			match state.result:
				"recusa":
					if household.gate_watched(body):
						ui.page(place, "O guarda do portão não tira os olhos de mim. Depois da troca da guarda, ninguém verá uma mulher sozinha.", {"Esperar a troca da guarda": wait_for_shift, "Voltar": resume})
					else:
						var choices := {}
						if "robin" not in state.get("despedidas", []):
							choices["Ver Robin à janela, na véspera"] = farewell.bind("robin")
						choices["Fugir à noite"] = converse.bind("fuga", "Portões da Lua   /   A fuga", flee)
						choices["Voltar"] = resume
						ui.page(place, "O posto está vazio. Ninguém verá uma mulher sozinha. Ao amanhecer, ele saberá.", choices)
				"plena", "vigiada": escort()
				_: ui.page(place, objective(), {"Voltar": resume})


## Reading (the texts of the second book): what lies at a place joins her
## journal, and each text can be read there or later from J.
func gather(place: String) -> void:
	var read: Array = state.get("lidos", [])
	var found := []
	for id: String in places[place].texts:
		if id not in read:
			read.append(id)
			found.append(id)
	state["lidos"] = read
	var choices := {}
	for id: String in places[place].texts:
		choices["Ler   •   " + texts[id].title] = show_text.bind(id, 0, gather.bind(place))
	choices["Guardar"] = resume
	ui.page(place, "Guardo comigo." if found else "Já li o que há aqui.", choices)


## Splits a text into sheets that fit the card: rows are counted at about
## 50 characters each, verse line by line, with a blank row between paragraphs.
func pages(id: String) -> Array:
	var entry: Dictionary = texts[id]
	var result := []
	var current := ""
	var rows := 0
	for paragraph: String in ([entry.note] if entry.note else []) + Array(entry.text.split("\n\n", false)):
		var height := 1
		for line: String in paragraph.split("\n"):
			height += ceili(line.length() / 50.0)
		if rows + height > 15 and current != "":
			result.append(current)
			current = ""
			rows = 0
		current += ("\n\n" if current else "") + paragraph
		rows += height
	result.append(current)
	return result


## One page of a diary, book or memory; [param back] is the way out.
func show_text(id: String, part: int, back: Callable) -> void:
	var sheets := pages(id)
	var kind: String = {"diario": "Diário", "livro": "Livro", "lembranca": "Lembrança"}[texts[id].kind]
	var title: String = kind + "   /   " + texts[id].title + ("   %d/%d" % [part + 1, sheets.size()] if sheets.size() > 1 else "")
	var choices := {}
	if part + 1 < sheets.size():
		choices["Continuar"] = show_text.bind(id, part + 1, back)
	choices["Voltar"] = back
	ui.page(title, sheets[part], choices)


## The texts of one kind that she has already read.
func journal_texts(kind: String) -> void:
	var choices := {}
	for id: String in texts:
		if texts[id].kind == kind and id in state.get("lidos", []):
			choices[texts[id].title] = show_text.bind(id, 0, journal_texts.bind(kind))
	choices["Voltar"] = open_journal
	ui.page("Diário" if kind == "diario" else "Livros", "" if choices.size() > 1 else "Nada ainda.", choices)


func open_journal() -> void:
	ui.page("Diário", journal(), {"Páginas do caderno": journal_texts.bind("diario"), "Livros e canções": journal_texts.bind("livro"), "Voltar": resume})


func wait_for_shift() -> void:
	household.wait_for_shift(body)
	interact("Portões da Lua")


func flee() -> void:
	leave([], false)


## Opens a conversation of the book at a node of tordo.json.
func converse(node: String, title: String, done: Callable = resume) -> void:
	talk_title = title
	after_talk = done
	var hosts := {"royce": actors[1], "mord": actors[2], "mord_antes": actors[2], "sonho": null}
	host = hosts[node] if node in hosts else (actors[0] if node in ["duelo", "segunda_subida", "sem_alavanca", "contraproposta"] else hero)
	play(duel.open(state, node))


## Shows a beat of conversation from duel.gd.
func play(beat: Dictionary) -> void:
	beat_lines = beat.lines.duplicate()
	beat_options = beat.options
	beat_done = beat.done
	advance()


## The next line, or the options when the lines are over.
func advance() -> void:
	if beat_lines.is_empty():
		if beat_options.is_empty():
			finish_talk()
		else:
			beat_lines.append({"who": "", "name": "", "dir": "", "text": "…"})
			advance()
		return
	var entry: Dictionary = beat_lines.pop_front()
	if entry.has("event"):
		if entry.event == "acordar":
			dreaming = false
			director.reset()
			talk_title = "Ninho da Águia   /   Antes do amanhecer"
		advance()
		return
	if entry.has("pause"):
		director.portrait(actors[0], "desconfiada", false)
		ui.page("Mindinho", "Ele suspende a mão sobre o tabuleiro.", {})
		await get_tree().create_timer(0.85).timeout
		advance()
		return
	perform(entry)
	var heading: String = entry.name if entry.who else talk_title
	var text: String = ("(%s) " % entry.dir if entry.dir else "") + entry.text
	if beat_lines.is_empty() and not beat_options.is_empty():
		var choices := {}
		for i in beat_options.size():
			choices[beat_options[i].text] = pick.bind(i)
		asked_at = Time.get_ticks_msec()
		ui.page(heading, text, choices)
	else:
		ui.page(heading, text, {"Continuar": advance})


## Ends the conversation and runs what was waiting for it.
func finish_talk() -> void:
	if not beat_options.is_empty():
		return
	director.reset()
	var done := after_talk
	after_talk = resume
	done.call()


## Plano e contraplano: the camera finds whoever speaks.
func perform(entry: Dictionary) -> void:
	if dreaming:
		return
	var meters: Dictionary = state.get("duel", {})
	match entry.who:
		"MINDINHO":
			var mood := "desconfiada"
			if meters and meters.desconfianca > 55:
				mood = "raiva"
			elif meters and meters.desconfianca < 20:
				mood = "feliz"
			director.portrait(actors[0], mood)
		"ELEONORA": director.portrait(hero, duel.feeling(entry))
		"ROYCE": director.portrait(actors[1], "desconfiada")
		"MORD": director.portrait(actors[2], "desconfiada")
		"":
			# Narration: whoever spoke falls quiet and the camera rests on the host.
			if host:
				director.portrait(host, "neutral", false)
			else:
				director.reset()


## Answers with an option, after she has made its gesture.
func pick(index: int) -> void:
	if not hero.tone.is_empty() or index >= beat_options.size():
		return
	var tone: String = beat_options[index].tone
	var elapsed := (Time.get_ticks_msec() - asked_at) / 1000.0 if timing else -1.0
	var beat := duel.choose(state, index, elapsed)
	if beat.is_empty():
		return
	beat_options = []
	if tone in Actor.Delivery.LENGTH and not beat.lines.is_empty() and beat.lines[0].get("who", "") == "ELEONORA":
		var said: Dictionary = beat.lines.pop_front()
		director.portrait(hero, Actor.Delivery.MOOD[tone])
		hero.tone = tone
		ui.page("Eleonora", said.text, {})
		await get_tree().create_timer(Actor.Delivery.LENGTH[tone]).timeout
	play(beat)


## A goodbye before leaving; each can be said once.
func farewell(who: String) -> void:
	var said: Array = state.get("despedidas", [])
	said.append(who)
	state["despedidas"] = said
	converse(who, "Portões da Lua   /   As despedidas", interact.bind("Portões da Lua"))


## The choice of who rides with her.
func escort() -> void:
	var choices := {}
	for who: String in FAREWELLS:
		if who not in state.get("despedidas", []) and (who != "lothor" or state.result == "vigiada"):
			choices[FAREWELLS[who]] = farewell.bind(who)
	var going := []
	if state.result == "vigiada":
		going.append("Lothor vai por ordem do Protetor.")
	if state.get("royce_escolta", false):
		going.append("Dois homens de Royce vão comigo.")
	if state.get("harry_na_escolta", false):
		going.append("Harrold vem, de mau humor e com frio.")
	choices.merge({"Mya Stone": standard.bind(["Mya"]), "Homens de Royce": standard.bind(["Royce"]),
		"Mya e os homens de Royce": standard.bind(["Mya", "Royce"]), "Lothor Brune": standard.bind(["Lothor"]), "Voltar": resume})
	ui.page("Portões da Lua", (" ".join(going) + "\n" if going else "") + "Quem mais seguirá comigo?", choices)


func standard(group: Array) -> void:
	ui.page("A partida", "Como atravessar as montanhas?", {"Erguer o falcão": leave.bind(group, true), "Viajar disfarçada": leave.bind(group, false), "Voltar": escort})


## Commits the departure and saves it.
func leave(group: Array, banner: bool) -> void:
	if State.depart(state, group, banner):
		state.pos = [body.position.x, body.position.y, body.position.z]
		state.yaw = yaw
		ending(State.save(state, save_path))


## The scene at the Gates of the Moon.
func ending(saved: bool = true) -> void:
	clear_departure()
	director.reset()
	if state.result == "fuga":
		vale.night()
	vale.open_gate()
	hero.global_position = Vector3(0, 0, 12.2)
	hero.rotation.y = 0
	camera.position = Vector3(1, 2, 9)
	camera.look_at(Vector3(2.8, 1, 15))
	departure = create_tween().set_parallel()
	departure.tween_property(hero, "global_position", Vector3(0, 0, 18.5), 4.0)
	for i in state.escort.size():
		var companion := Actor.new(state.escort[i])
		add_child(companion)
		companions.append(companion)
		companion.position = Vector3([-0.95, 0.95, -0.5, 0.5][i], 0, 11.4 if i < 2 else 10.6)
		departure.tween_property(companion, "position:z", companion.position.z + 6.3, 4.0)
	ui.page("O Tordo   /   Fim da missão", summary(state) + "\n\n" + ("Partida salva." if saved else "Falha ao salvar a partida."), {"Seguir viagem": enter_road, "Menu principal": menu})


## Puts the Eyrie away and begins Mission 3.
func enter_north() -> void:
	if not state.has("winter") and not state.has("road") and library.managed(save_path):
		save_path = library.new_path()
	clear_departure()
	director.reset()
	sleep_vale()
	hero.position = Vector3.ZERO
	north = preload("res://scripts/missions/winterfell/winter.gd").new()
	add_child(north)
	north.begin(self)


## Mission 2. The road keeps its own slot, as Winterfell does; the save at
## the Bloody Gate stays as it was.
func enter_road() -> void:
	if not state.has("road") and library.managed(save_path):
		save_path = library.new_path()
	clear_departure()
	director.reset()
	sleep_vale()
	hero.position = Vector3.ZERO
	road = preload("res://scripts/missions/road/road.gd").new()
	add_child(road)
	road.begin(self)


## Mission 4 follows Winterfell in the same save, in the place of the road.
func enter_wall() -> void:
	close_north()
	clear_departure()
	director.reset()
	sleep_vale()
	hero.position = Vector3.ZERO
	road = preload("res://scripts/missions/wall/wall.gd").new()
	add_child(road)
	road.begin(self)


## Mission 5, the last of the act, in the same save.
func enter_castle() -> void:
	close_north()
	clear_departure()
	director.reset()
	sleep_vale()
	hero.position = Vector3.ZERO
	road = preload("res://scripts/missions/castle_black/castle.gd").new()
	add_child(road)
	road.begin(self)


## From the road into Winterfell.
func leave_road() -> void:
	director.reset()
	road.free()
	road = null
	hero.seated = 0.0
	zoom = 4.0
	enter_north()


## Takes the Eyrie out of the tree without freeing it.
func sleep_vale() -> void:
	if not dormant.is_empty():
		return
	dormant.assign([vale, household] + actors)
	for node in dormant:
		remove_child(node)


## Leaves any later mission and wakes the Eyrie.
func close_north() -> void:
	if road:
		road.free()
		road = null
		hero.resting = false
		hero.stance = Callable()
		hero.seated = 0.0
		zoom = 4.0
	if not north and dormant.is_empty():
		return
	director.reset()
	if north:
		north.free()
		north = null
	for node in dormant:
		add_child(node)
	dormant.clear()
	vale.dawn()


func _exit_tree() -> void:
	for node in dormant:
		node.free()
	dormant.clear()
