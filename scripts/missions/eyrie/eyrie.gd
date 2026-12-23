extends "res://scripts/missions/mission.gd"
## Mission 1, O Tordo: the Eyrie, its household, the duel with Mindinho and
## the farewell at the Gates of the Moon. It is also the picture behind the
## menu, so the game keeps it, asleep, while a later mission is open.

const Actor = preload("res://scripts/characters/actor.gd")
const Vale = preload("res://scripts/missions/eyrie/vale.gd")
const Story = preload("res://scripts/missions/eyrie/eyrie_story.gd")
const POINTS := {"Mindinho": Vector3(0, 0, -13), "Yohn Royce": Vector3(-9, 0, 0), "Porta da Lua": Vector3(9, 0, 0), "Portões da Lua": Vector3(0, 0, 15),
	"Baú": Vector3(-3.7, 0, 12.6), "Celas do céu": Vector3(9, 0, -5.5)}
const FAREWELLS := {"robin": "Falar com Robin", "harry": "Falar com Harrold Hardyng", "mya": "Falar com Mya Stone", "lothor": "Falar com Ser Lothor"}
## Who waits at the Gates of the Moon to say goodbye, and where each stands.
const GUESTS := {"robin": ["Robin", Vector3(-1.3, 0, 12.4)], "mya": ["Mya", Vector3(-2.0, 0, 14.6)],
	"harry": ["Harry", Vector3(4.2, 0, 12.2)], "lothor": ["Lothor", Vector3(3.3, 0, 13.4)]}
## The speaker of a line to the guest who says it.
const GUEST_LINES := {"ROBIN": "robin", "MYA": "mya", "HARRY": "harry", "BRUNE": "lothor"}
const ITEMS := "res://data/items/eyrie_items.json"

## Interaction points: the fixed ones above and the readable places.
var points := POINTS.duplicate()
var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ITEMS)).places

## Where she wakes.
const BEDSIDE := Vector3(-3.3, 0.02, 10.6)

var vale := Vale.new()
var household := preload("res://scripts/ai/household.gd").new()
var actors: Array[Node3D] = []
## Those of GUESTS on stage.
var guests := {}
var departure: Tween
var companions: Array[Node3D] = []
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


func begin(owner_game: Node) -> void:
	super(owner_game)
	for place: String in places:
		var at: Array = places[place].at
		points[place] = Vector3(at[0], at[1], at[2])
	add_child(vale)
	for role: String in ["Mindinho", "Royce", "Mord"]:
		_receive(role)
	add_child(household)
	household.setup(vale, game.body)


## Brings in one of the three she talks to, who cannot be walked through.
func _receive(role: String) -> void:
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


## The dream that opens a new journey.
func open_dream() -> void:
	game.director.winter()
	dreaming = true
	converse("sonho", "Winterfell   /   Sonho")


## Continues a saved journey that is still in the Eyrie.
func reopen() -> void:
	if game.state.departed:
		ending()
	elif game.state.result == "oferta":
		# Saves from before the dialogue book stopped at the counteroffer.
		game.state.result = ""
		converse("contraproposta", "O Tordo")
	else:
		game.resume()


func resumed() -> void:
	dreaming = false
	_welcome()


## Brings to the Gates whoever may say goodbye now, and sends the rest away.
func _welcome() -> void:
	var due := []
	if game.state.result in ["plena", "vigiada"] and not game.state.departed:
		due = ["robin", "mya", "harry"] + (["lothor"] if game.state.result == "vigiada" else [])
	for who: String in guests.keys():
		if who not in due:
			game.ui.veil.cross(0.6)
			guests[who].queue_free()
			guests.erase(who)
	for who: String in due:
		_bring(who, GUESTS[who][1])


## Puts a guest on stage at [param at], looking at her.
func _bring(who: String, at: Vector3) -> Node3D:
	if not guests.has(who):
		var person := Actor.new(GUESTS[who][0])
		add_child(person)
		guests[who] = person
	var guest: Node3D = guests[who]
	guest.position = at
	var toward: Vector3 = game.body.position - at
	guest.rotation.y = atan2(toward.x, toward.z)
	return guest


# --- each frame -----------------------------------------------------------


## The household lives, and someone may say a line as she passes.
func step(dt: float) -> void:
	# Nobody crosses the picture during his scenes.
	household.visible = vale.board.him == null
	if household.visible:
		household.step(dt, game.body)
	subtitle_left -= dt
	if not game.ui.card.visible and subtitle_left <= 0:
		var said := household.bark(game.body)
		if said:
			var entry: Dictionary = game.duel.line(said)
			subtitle = entry.name + "   ·   " + entry.text
			subtitle_left = 6.0
	for npc in actors:
		npc.ambient_motion(0, dt)
	for guest: Node3D in guests.values():
		guest.ambient_motion(0, dt)


## Still while she talks, walking in the farewell scene.
func rest(dt: float) -> void:
	var pace := 1.575 if departure and departure.is_running() else 0.0
	game.hero.animate(pace, dt)
	for companion in companions:
		companion.animate(pace, dt)


func hud() -> void:
	var place := nearby()
	var compass := ["N", "L", "S", "O"][posmod(roundi(-game.view.yaw / (PI / 2)), 4)] as String
	game.ui.hud.text = compass + "   ◆   " + objective() + "\n" + Controls.text("{interact}   •   " + place if place else "{walk}   Andar     {map}   Mapa     {journal}   Diário     {pause}   Pausa") + ("\n\n" + subtitle if subtitle_left > 0 else "")


# --- the place ------------------------------------------------------------


func heading() -> String:
	return "Ninho da Águia"


func objective() -> String:
	return Story.objective(game.state)


## Marble, with a runner down the middle of the hall.
func ground(at: Vector3) -> String:
	return "tapete" if absf(at.x) < 1.9 and absf(at.z) < 15.9 else "marmore"


func command(action: String) -> void:
	if not game.state.departed:
		super(action)


func act() -> void:
	interact(nearby())


func map_page() -> void:
	game.ui.page("Mapa", "Norte   •   Mindinho\nOeste   •   Royce, e o meu quarto com o baú\nLeste   •   Porta da Lua e celas do céu\nSul   •   Portões da Lua", {"Voltar": game.resume})


func marks() -> Array:
	if game.state.departed:
		return []
	return points.keys().map(func(place: String) -> Dictionary:
		return mark(place, points[place], 2.6, OVERHEAD if place in ["Mindinho", "Yohn Royce", "Celas do céu"] else 1.2))


## What happens at a place of the Eyrie.
func interact(place: String) -> void:
	if place in places and place != "Baú":
		gather(place)
		return
	match place:
		"Porta da Lua":
			game.state.ouviu_corredor = true
			game.ui.page(place, "Reconheço o eco. Na noite em que minha mãe caiu, alguém disse meu nome neste corredor. Posso arriscar uma ameaça.", {"Guardar a lembrança": game.resume})
		"Yohn Royce":
			if game.state.result == "recusa" and not game.state.get("royce", false):
				converse("royce", "Portões da Lua   /   Pátio de armas")
			else:
				game.director.portrait(actors[1], "desconfiada")
				game.ui.page(place, "“Um conselho serve para lembrar ao Protetor quem ele serve.”", {"Voltar": game.resume})
		"Baú":
			if game.state.get("luva_arqueira", false):
				gather(place)
			else:
				converse("bau", "Meu quarto   /   O baú", gather.bind("Baú"))
		"Celas do céu":
			converse("mord" if game.state.result == "recusa" and not game.state.get("prova_marillion", false) else "mord_antes", "Celas do céu")
		"Mindinho":
			game.hero.global_position = POINTS["Mindinho"] + Vector3(0, 0, 2.35)
			game.hero.rotation.y = PI
			if game.state.result == "":
				converse("duelo", "O Tordo")
			elif game.state.result == "recusa":
				converse("segunda_subida" if Story.lever(game.state) else "sem_alavanca", "O Tordo   /   A segunda subida")
			else:
				game.ui.page(place, objective(), {"Voltar": game.resume})
		"Portões da Lua":
			match game.state.result:
				"recusa":
					if household.gate_watched(game.body):
						game.ui.page(place, "O guarda do portão não tira os olhos de mim. Depois da troca da guarda, ninguém verá uma mulher sozinha.", {"Esperar a troca da guarda": wait_for_shift, "Voltar": game.resume})
					else:
						var choices := {}
						if "robin" not in game.state.get("despedidas", []):
							choices["Ver Robin à janela, na véspera"] = farewell.bind("robin")
						choices["Fugir à noite"] = converse.bind("fuga", "Portões da Lua   /   A fuga", flee)
						choices["Voltar"] = game.resume
						game.ui.page(place, "O posto está vazio. Ninguém verá uma mulher sozinha. Ao amanhecer, ele saberá.", choices)
				"plena", "vigiada": escort()
				_: game.ui.page(place, objective(), {"Voltar": game.resume})


func wait_for_shift() -> void:
	household.wait_for_shift(game.body)
	interact("Portões da Lua")


func flee() -> void:
	leave([], false)


# --- reading --------------------------------------------------------------


## Reading (the texts of the second book): what lies at a place joins her
## journal, and each text can be read there or later from J.
func gather(place: String, back: bool = false) -> void:
	var read: Array = game.state.get("lidos", [])
	var found := []
	for id: String in places[place].texts:
		if id not in read:
			read.append(id)
			found.append(id)
	game.state["lidos"] = read
	var choices := {}
	for id: String in places[place].texts:
		choices["Ler   •   " + game.reader.texts[id].title] = game.reader.show.bind(id, 0, gather.bind(place, true))
	choices["Guardar"] = game.resume
	game.ui.page(place, "Guardo comigo." if found or back else "Já li o que há aqui.", choices)


func journal() -> void:
	game.ui.page("Diário", Story.notes(game.state), {"Páginas do caderno": journal_texts.bind("diario"), "Livros e canções": journal_texts.bind("livro"), "Voltar": game.resume})


## The texts of one kind that she has already read.
func journal_texts(kind: String) -> void:
	var choices := {}
	for id: String in game.reader.texts:
		if game.reader.texts[id].kind == kind and id in game.state.get("lidos", []):
			choices[game.reader.texts[id].title] = game.reader.show.bind(id, 0, journal_texts.bind(kind))
	choices["Voltar"] = journal
	game.ui.page("Diário" if kind == "diario" else "Livros", "" if choices.size() > 1 else "Nada ainda.", choices)


# --- talking --------------------------------------------------------------


## Opens a conversation of the book at a node of tordo.json.
func converse(node: String, title: String, done: Callable = game.resume) -> void:
	talk_title = title
	after_talk = done
	var hosts := {"royce": actors[1], "mord": actors[2], "mord_antes": actors[2], "sonho": null}
	if node in GUESTS:
		hosts[node] = _bring(node, GUESTS[node][1])
	elif node == "fuga":
		hosts[node] = _bring("mya", GUESTS.mya[1])
	host = hosts[node] if node in hosts else (actors[0] if node in ["duelo", "segunda_subida", "sem_alavanca", "contraproposta"] else game.hero)
	if host == actors[0]:
		game.ui.veil.cross(0.6)
		vale.board.open(game.director, host, game.hero, node != "duelo" and node != "sem_alavanca")
	play(game.duel.open(game.state, node))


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
			game.ui.veil.scene()
			dreaming = false
			game.director.reset()
			talk_title = "Ninho da Águia   /   Antes do amanhecer"
			game.body.position = BEDSIDE
			# He came in while she slept.
			var ahead := Vector3.BACK.rotated(Vector3.UP, game.hero.global_rotation.y)
			host = _bring("robin", game.body.position + ahead * 1.5)
		advance()
		return
	if entry.has("pause"):
		game.director.portrait(actors[0], "desconfiada", false)
		game.ui.speech("Mindinho", "Ele suspende a mão sobre o tabuleiro.", {})
		game.ui.finish()
		await get_tree().create_timer(0.85).timeout
		advance()
		return
	perform(entry)
	var caption: String = entry.name if entry.who else talk_title
	var text: String = ("(%s) " % entry.dir if entry.dir else "") + entry.text
	if beat_lines.is_empty() and not beat_options.is_empty():
		var choices := {}
		for i in beat_options.size():
			choices[beat_options[i].text] = pick.bind(i)
		asked_at = Time.get_ticks_msec()
		game.ui.speech(caption, text, choices)
	else:
		game.ui.speech(caption, text, {"Continuar": advance})


## Ends the conversation and runs what was waiting for it.
func finish_talk() -> void:
	if not beat_options.is_empty():
		return
	game.director.reset()
	vale.board.close()
	var done := after_talk
	after_talk = game.resume
	done.call()


## Plano e contraplano: the camera finds whoever speaks.
func perform(entry: Dictionary) -> void:
	if dreaming or vale.board.play(entry.get("id", "")):
		return
	var cue: Array = game.director.cue_of(entry)
	var who: String = cue[0] if cue else entry.who
	var talking: bool = entry.who != ""
	match who:
		"MINDINHO": game.director.portrait(actors[0], game.duel.feeling(entry, _temper()), talking, entry)
		"ELEONORA": game.director.portrait(game.hero, game.duel.feeling(entry), talking, entry)
		"ROYCE": game.director.portrait(actors[1], "desconfiada", talking, entry)
		"MORD": game.director.portrait(actors[2], "desconfiada", talking, entry)
		"ROBIN", "MYA", "HARRY", "BRUNE": game.director.portrait(guests[GUEST_LINES[who]], game.duel.feeling(entry), talking, entry)
		"":
			# Narration: whoever spoke falls quiet and the camera rests on the host.
			if host:
				game.director.portrait(host, "neutral", false, entry)
			else:
				game.director.reset()


## Mindinho's face follows his suspicion.
func _temper() -> String:
	var meters: Dictionary = game.state.get("duel", {})
	if meters and meters.desconfianca > 55:
		return "raiva"
	return "feliz" if meters and meters.desconfianca < 20 else "desconfiada"


## Answers with an option, after she has made its gesture.
func pick(index: int) -> void:
	if not game.hero.tone.is_empty() or index >= beat_options.size():
		return
	var tone: String = beat_options[index].tone
	var elapsed := (Time.get_ticks_msec() - asked_at) / 1000.0 if timing else -1.0
	var beat: Dictionary = game.duel.choose(game.state, index, elapsed)
	if beat.is_empty():
		return
	beat_options = []
	if tone in Actor.Delivery.LENGTH and not beat.lines.is_empty() and beat.lines[0].get("who", "") == "ELEONORA":
		var said: Dictionary = beat.lines.pop_front()
		game.director.portrait(game.hero, Actor.Delivery.MOOD[tone])
		game.hero.tone = tone
		game.ui.speech("Eleonora", said.text, {})
		game.ui.finish()
		await get_tree().create_timer(Actor.Delivery.LENGTH[tone]).timeout
	play(beat)


# --- leaving --------------------------------------------------------------


## A goodbye before leaving; each can be said once.
func farewell(who: String) -> void:
	var said: Array = game.state.get("despedidas", [])
	said.append(who)
	game.state["despedidas"] = said
	converse(who, "Portões da Lua   /   As despedidas", interact.bind("Portões da Lua"))


## The choice of who rides with her.
func escort() -> void:
	var choices := {}
	for who: String in FAREWELLS:
		if who not in game.state.get("despedidas", []) and (who != "lothor" or game.state.result == "vigiada"):
			choices[FAREWELLS[who]] = farewell.bind(who)
	var going := []
	if game.state.result == "vigiada":
		going.append("Lothor vai por ordem do Protetor.")
	if game.state.get("royce_escolta", false):
		going.append("Dois homens de Royce vão comigo.")
	if game.state.get("harry_na_escolta", false):
		going.append("Harrold vem, de mau humor e com frio.")
	choices.merge({"Mya Stone": standard.bind(["Mya"]), "Homens de Royce": standard.bind(["Royce"]),
		"Mya e os homens de Royce": standard.bind(["Mya", "Royce"]), "Lothor Brune": standard.bind(["Lothor"]), "Voltar": game.resume})
	game.ui.page("Portões da Lua", (" ".join(going) + "\n" if going else "") + "Quem mais seguirá comigo?", choices)


func standard(group: Array) -> void:
	game.ui.page("A partida", "Como atravessar as montanhas?", {"Erguer o falcão": leave.bind(group, true), "Viajar disfarçada": leave.bind(group, false), "Voltar": escort})


## Commits the departure and saves it.
func leave(group: Array, banner: bool) -> void:
	if State.depart(game.state, group, banner):
		checkpoint()
		ending(saving)


## The scene at the Gates of the Moon.
func ending(saved: bool = true) -> void:
	game.ui.veil.scene()
	clear_departure()
	game.director.reset()
	_welcome()
	if game.state.result == "fuga":
		vale.night()
	vale.open_gate()
	game.hero.global_position = Vector3(0, 0, 12.2)
	game.hero.rotation.y = 0
	game.view.position = Vector3(1, 2, 9)
	game.view.look_at(Vector3(2.8, 1, 15))
	departure = create_tween().set_parallel()
	departure.tween_property(game.hero, "global_position", Vector3(0, 0, 18.5), 4.0)
	for i in game.state.escort.size():
		var companion := Actor.new(game.state.escort[i])
		add_child(companion)
		companions.append(companion)
		companion.position = Vector3([-0.95, 0.95, -0.5, 0.5][i], 0, 11.4 if i < 2 else 10.6)
		departure.tween_property(companion, "position:z", companion.position.z + 6.3, 4.0)
	game.ui.page("O Tordo   /   Fim da missão", game.summary(game.state) + "\n\n" + ("Partida salva." if saved else "Falha ao salvar a partida."), {"Seguir viagem": game.bedtime.open.bind("portao", true, game.enter.bind("road")), "Menu principal": game.menu})


## Ends the farewell scene and dismisses the companions.
func clear_departure() -> void:
	if departure:
		departure.kill()
		departure = null
	for companion in companions:
		remove_child(companion)
		companion.queue_free()
	companions.clear()


## Closes the gate scene and brings the day back, for another journey.
func renew() -> void:
	clear_departure()
	vale.dawn()
