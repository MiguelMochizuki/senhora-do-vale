extends SceneTree
## Acting: every gesture and face named by the book exists, everyone answers
## to the same feelings, nobody ends a scene out of place, and no two panels
## are open at once.

const Acting = preload("res://scripts/characters/acting.gd")
const Mask = preload("res://scripts/characters/mask.gd")
const Cues = preload("res://scripts/dialogue/cues.gd")

var failures := 0
var game: Node


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", context)


func run() -> void:
	names()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.save_path = "user://stage-test.json"
	await process_frame
	await faces()
	await blocking()
	await panels()
	print("Cena: ", "OK" if failures == 0 else "%d falha(s)" % failures)
	quit(mini(failures, 1))


## Everything written in the data is known to the code.
func names() -> void:
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Cues.FILE))
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues/livro.json")).lines
	for id: String in table.rubricas:
		check(Acting.knows(table.rubricas[id][1]), "gesto da rubrica " + id)
	for id: String in table.falas:
		check(Acting.knows(table.falas[id]), "gesto da fala " + id)
	for who: String in table.repertorio:
		for gesture: String in table.repertorio[who]:
			check(Acting.knows(gesture), "repertório de " + who)
	var moods: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues/feicoes.json"))
	for mood: String in moods:
		if not mood.begins_with("_"):
			check(Mask.POSES.has(mood), "rosto " + mood)
	for gesture: String in Cues.FACES:
		check(Acting.knows(gesture) and Mask.POSES.has(Cues.FACES[gesture]), "rosto do gesto " + gesture)
	# The same line always gets a gesture, and a neighbour does not repeat it.
	var cues := Cues.new()
	var last := ""
	for id: String in book:
		var said := {"id": id, "who": book[id].who, "text": book[id].text}
		var gesture := cues.gesture(said)
		check(Acting.knows(gesture), "gesto de " + id)
		check(gesture != last or table.falas.has(id) or said.text.length() < Cues.BRIEF, "gesto repetido em " + id)
		last = gesture


## Her face and his take the same feelings, and both change.
func faces() -> void:
	var him: Node3D = game.eyrie.actors[0]
	check(him.visage == null and game.hero.visage != null, "só o rosto dela pode ser esculpido")
	for actor: Node3D in [him, game.hero]:
		for mood: String in Mask.POSES:
			check(actor.visage == null or actor.visage.poses.has(mood), "ela conhece " + mood)
			actor.expression(mood)
			for i in 30:
				actor.animate(0, 0.05)
			if mood != "neutral":
				check(actor._mask._now != Mask.REST, "%s mostra %s" % [actor.name, mood])
		actor.expression("neutral")
	await process_frame


## A walk arrives, and striking the scene puts everyone back.
func blocking() -> void:
	var stage: RefCounted = game.director.blocking
	var him: Node3D = game.eyrie.actors[0]
	var home := him.global_transform
	var spot := home.origin + Vector3(1.2, 0, 0.6)
	var seconds: float = stage.walk(him, [spot], 1.0)
	await create_timer(seconds + 0.3).timeout
	check(him.global_position.distance_to(spot) < 0.05, "chega ao lugar marcado")
	check(is_zero_approx(him.stroll), "para de andar ao chegar")
	stage.walk(him, [home.origin + Vector3(3, 0, 0)], 0.0)
	await process_frame
	stage.strike()
	await process_frame
	check(him.global_position.distance_to(home.origin) < 0.05, "volta ao lugar no fim da cena")
	check(is_zero_approx(him.stroll), "o fim da cena interrompe o passo")


## One panel at a time: page and speech share the card, and the controls
## page hides what is under it.
func panels() -> void:
	game.start()
	await process_frame
	check(not game.title.on, "o menu sai de cena no começo do jogo")
	game.menu()
	await process_frame
	check(game.title.on, "o menu volta")
	game.enter("road")
	check(not game.title.on, "entrar numa missão tira o menu de cena")
	game.ui.page("Página", "Texto", {"Voltar": game.resume})
	game.ui.speech("Alguém", "Uma fala.", {"Continuar": game.resume})
	await process_frame
	var cards := 0
	for child: Node in game.ui.get_children():
		if child is Control and child.visible and child.get_class() == game.ui.card.get_class():
			cards += 1
	check(game.ui.card.visible and cards <= 1, "um painel de cada vez")
	game.ui.close()
