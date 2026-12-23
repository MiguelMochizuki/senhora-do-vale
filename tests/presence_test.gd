extends SceneTree
## Coherence: whoever speaks is on stage, in sight and near her. Plays every
## scene the missions offer at a place, with each first answer, and compares
## the name over the words with the bodies around. The only voices without a
## body are those the story asks for, in UNSEEN.
## --parte=vale, estrada, norte, muro or castelo plays only that one.

const Actor = preload("res://scripts/characters/actor.gd")
const NEAR := 6.5
## Scene to who may be only heard in it: behind a door, behind a wall.
const UNSEEN := {"trigo": ["Roose", "Ramsay"], "pedra": ["Lavadeira", "Theon"]}
## The name over the words to the role of the body.
const BODIES := {"MINDINHO": "Mindinho", "ROYCE": "Royce", "MORD": "Mord", "ROBIN": "Robin", "MYA": "Mya", "HARRY": "Harry", "BRUNE": "Lothor",
	"ROOSE": "Roose", "RAMSAY": "Ramsay", "THEON": "Theon", "JON": "Jon", "MIGUEL": "Miguel", "SAM": "Sam", "GUARDA MAGRO": "Sentinela",
	"VELHA NAN DA LAVANDERIA": "Lavadeira", "AJUDANTE": "Ajudante", "MENINO DO CANIL": "Menino", "SHELLA": "Shella",
	"CAPITÃO DO VALE": "Guarda", "ESTALAJADEIRA": "Criada", "WALDER": "Walder", "CRANOGMANO": "Cranogmano", "CAPITÃO BOLTON": "Sentinela", "TAVERNEIRO": "Taverneiro"}
## Voices of the past, of a dream and of letters have no body on stage.
const PAST := ["JOVEM", "MENINA", "VOZ DE", "CARTA DE", "MEISTRE DE ARMAS", "SER RODRIK"]

var game: Node
var failures := 0
var spoken := 0
var names := {}
var seen := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, why: String) -> void:
	if not ok and why not in seen:
		seen[why] = true
		failures += 1
		printerr("FALHA ", why)


## Whether somebody of this role stands near her, and is the one on camera.
func present(role: String, context: String) -> void:
	var nearest := INF
	for actor: Node3D in bodies(root):
		if actor.is_visible_in_tree() and (actor.name.begins_with(role) or actor.look == Actor.people.get(role, {})):
			nearest = minf(nearest, ((actor.global_position - game.hero.global_position) * Vector3(1, 0, 1)).length())
	check(nearest < NEAR, "%s: %s fala a %s m" % [context, role, "∞" if nearest == INF else str(snappedf(nearest, 0.1))])
	var lead: Node3D = game.director.performer
	if lead:
		check(lead != game.hero, "%s: %s fala com o rosto dela" % [context, role])
		check(lead.look == Actor.people.get(role if role != "Mord" else "Guarda", {}), "%s: %s fala com o rosto de %s" % [context, role, lead.name])


func bodies(node: Node) -> Array:
	var found := []
	for child in node.get_children():
		if child is Actor and child != game.hero and not child.is_queued_for_deletion():
			found.append(child)
		else:
			found.append_array(bodies(child))
	return found


## Reads whatever is open to the end, taking one of [param answers] or else the
## first, and checks each speaker.
func listen(context: String, scene: String = "", answers: Array = []) -> void:
	for step in 600:
		if not game.ui.card.visible:
			return
		var who: String = names.get(game.ui._title, "")
		if who and game.ui._talking and who != "ELEONORA" and not PAST.any(func(mark: String) -> bool: return mark in who):
			var role: String = BODIES.get(who.get_slice(" (", 0), "?" + who)
			spoken += 1
			if role not in UNSEEN.get(scene, []):
				present(role, context)
		var buttons: Array = game.ui.box.get_children().filter(func(node: Node) -> bool: return node is Button)
		if buttons.is_empty():
			await process_frame
			continue
		var pressed: Button = buttons[0]
		for wanted: String in answers:
			for button: Button in buttons:
				if button.text == wanted:
					pressed = button
		# A page she can leave is no longer part of the talk.
		if not game.ui._talking and buttons.any(func(button: Button) -> bool: return button.text == "Voltar"):
			return
		if pressed.text in ["Seguir viagem", "Menu principal", "Voltar", "Guardar", "Seguir para o norte"]:
			return
		pressed.pressed.emit()
		await process_frame
	check(false, context + ": conversa sem fim")


func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = "user://presence.json"
	root.add_child(game)
	game.eyrie.timing = false
	await process_frame
	for id: String in game.duel.book.lines:
		var said: Dictionary = game.duel.line(id)
		if said.who and said.name not in names:
			names[said.name] = said.who
	var parts := {"vale": vale, "estrada": road, "norte": north, "muro": wall, "castelo": castle}
	for part: String in parts:
		if OS.get_cmdline_user_args().is_empty() or "--parte=" + part in OS.get_cmdline_user_args():
			await parts[part].call()
	print("Presença | %d falas conferidas, %d falhas" % [spoken, failures])
	quit(mini(failures, 1))


## The morning, the farewells, and those with a place in the hall.
func vale() -> void:
	game.start()
	await listen("quarto")
	var eyrie: Node = game.eyrie
	for result: String in ["plena", "vigiada", "recusa"]:
		game.state.result = result
		game.state["despedidas"] = []
		game.resume()
		await process_frame
		game.body.position = Vector3(0, 0, 14)
		var guests: Array = {"plena": ["robin", "harry", "mya"], "vigiada": ["robin", "harry", "mya", "lothor"], "recusa": ["robin"]}[result]
		if result != "recusa":
			check(eyrie.guests.size() == guests.size(), "despedidas à espera, " + result)
		for who: String in guests:
			eyrie.farewell(who)
			await listen("despedida " + who)
		game.resume()
	check(eyrie.guests.is_empty(), "ninguém espera quem foi recusada")
	for place: String in ["Yohn Royce", "Celas do céu"]:
		game.body.position = eyrie.POINTS[place] + Vector3(0, 0, 1.2)
		eyrie.interact(place)
		await listen(place)
		game.resume()
	game.body.position = Vector3(0, 0, 14)
	eyrie.converse("fuga", "Fuga", func() -> void: game.resume())
	await listen("fuga")


## Every stop, for each kind of journey.
func road() -> void:
	for journey: Array in [["fuga", ["Mya"], false], ["fuga", [], false], ["vigiada", ["Lothor"], true], ["plena", ["Mya", "Harry"], true], ["plena", ["Royce", "Mya"], true], ["vigiada", ["Royce", "Lothor", "Harry"], false]]:
		game.menu()
		game.start()
		game.state.merge({"result": journey[0], "departed": true, "escort": journey[1].duplicate(), "lothor_na_escolta": "Lothor" in journey[1], "banner": journey[2]}, true)
		game.enter("road")
		var level: Node = game.mission
		for id: String in level.story.stops():
			level.r.talked = false
			level.r.chase = ""
			var context := "estrada %s %s" % [id, journey[1]]
			level.arrive(id)
			await process_frame
			if id == "estrada":
				# Its last line leads into Winterfell.
				continue
			if level.host:
				game.resume()
				game.body.position = level.host.position + Vector3(0, 0, 1.8)
				level.place_party()
				var label: String = level.nearby()
				check(label.begins_with("Falar com"), context + ": convite")
				level.act()
			elif not game.ui._talking:
				check(level.r.talked, context + ": ninguém à espera")
				continue
			await listen(context)


## Every option of every place of Winterfell, stage by stage.
func north() -> void:
	game.menu()
	game.start()
	game.state.merge({"result": "plena", "departed": true, "escort": ["Mya"], "banner": true}, true)
	game.enter("winter")
	var level: Node = game.mission
	var w: Dictionary = level.w
	for stage: String in ["chegada", "solar", "galeria", "canil", "cozinha", "bosque", "escolha"]:
		for place: String in level.SPOTS:
			for turn in 6:
				w.merge({"stage": stage, "eyes": 0, "name": 70 if stage == "escolha" else 30, "route": "", "exit": "", "bread": 0, "grain": 0, "dogs": 0, "named": 0, "passage": ""}, true)
				w["memories"] = [] if turn < 3 else ["arco", "torta"]
				if level.passage:
					level.passage.free()
					level.passage = null
					level.get_child(0).show()
				level.close_room()
				level.place_cast()
				level.resume()
				level.watch = false
				game.body.position = level.SPOTS[place] + Vector3(0, 0, 1.35)
				level.interact(place)
				if level.room:
					game.body.position = level.Room.SITE + level.Room.HEART + Vector3(0, 0, 1.35)
					level.interact(place)
				var offers: Array = game.ui.box.get_children().filter(func(node: Node) -> bool: return node is Button and not node.text.begins_with("Ler") and node.text not in ["Voltar", "Primeira pedra", "Segunda pedra"])
				if turn >= offers.size():
					continue
				var label: String = offers[turn].text
				var context := "Winterfell %s, %s, %s" % [stage, place, label]
				if label.begins_with("Lembrança"):
					for id: String in level.MEMORIES:
						if label.ends_with(level.Memory.TITLES[id]):
							level.remembered(true, id)
				else:
					offers[turn].pressed.emit()
				await listen(context, level.story.scene)
	w.merge({"stage": "pedra", "return_stage": "escolha"}, true)
	level.converse("pedra")
	await listen("Winterfell pedra", "pedra")


## The way to the Wall, with Theon and without him, low and high in his Nome.
func wall() -> void:
	for journey: Array in [["redimido", 80], ["fragil", 20], ["ficou", 0]]:
		game.menu()
		game.start()
		game.state.merge({"result": "plena", "departed": true, "escort": [], "banner": true, "theon_final": journey[0], "theon_nome": journey[1], "winter": {"memories": ["arco", "torta", "robb", "portao"]}}, true)
		game.enter("wall")
		var level: Node = game.mission
		for id: String in level.story.stops():
			game.state["theon_final"] = journey[0]
			for scene: String in ([id] if level.story.graph.has(id) else level.story.stretches(id)):
				level.r.talked = false
				level.r.bits = 0
				level.arrive(id)
				await process_frame
				if game.mission != level:
					return
				if id == "sal":
					game.body.position = level.theon.position + Vector3(1.8, 0, 0)
				if id in ["fogueira", "segredo", "sal", "toupeira"]:
					level.sit()
				level.converse(scene)
				await listen("muro %s, %s" % [scene, journey[0]], scene)


## Everybody she can talk to in the evening, for three degrees of affection.
func castle() -> void:
	for escort: Array in [["Harry"], []]:
		game.menu()
		game.start()
		game.state.merge({"result": "plena", "departed": true, "escort": escort, "banner": true, "theon_final": "redimido", "theon_nome": 80, "segredo_meninos": "theon", "jon": "confia"}, true)
		game.enter("castle")
		var level: Node = game.mission
		game.state["jon"] = "confia"
		level.r.stop = "castelo"
		for fondness: int in [5, 30, 55]:
			level.r.done.clear()
			level.r.trust = 80
			game.state.merge({"afeto_miguel": fondness, "afeto_jon": 40, "afeto_harry": 30, "atracao_jon": 20, "coracao_eleonora": ""}, true)
			for corner: String in ["", "biblioteca", "torre", "gabinete", "alto", ""]:
				for turn in 6:
					level.r.place = corner
					level.enter(corner if corner else "castelo")
					level.r.place = corner
					game.resume()
					var talks: Array = level.spots().filter(func(spot: Array) -> bool: return " com " in spot[0])
					if turn >= talks.size():
						break
					game.body.position = talks[turn][1] + Vector3(0, 0, 1.5)
					talks[turn][2].call()
					await listen("Castelo Negro %s, %s, afeto %d" % [corner, talks[turn][0], fondness])
