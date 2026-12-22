extends SceneTree
## Walks every path of Mission 1's conversation graph (tordo.json over the
## book's lines in livro.json). Paths that reach the same situation are
## explored once.

const World = preload("res://scripts/persistence/world_state.gd")

var duel := preload("res://scripts/dialogue/duel.gd").new()
var endings := {}
var paths := 0
var seen := {}
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


func key(state: Dictionary) -> String:
	var d: Dictionary = state.duel
	return JSON.stringify([state.talk.node, d.desconfianca, d.interesse, d.exposicao, d.history,
		d.tones.slice(-2), d.claims, d.readings, d.marks, state.get("theon_revelado", false), state.get("reports", false)])


## Follows every option from a beat, checking the state on the way.
func explore(state: Dictionary, beat: Dictionary, depth: int) -> void:
	check(depth < 20, "Conversa sem fim")
	if beat.done:
		paths += 1
		var result: String = state.result
		endings[result] = endings.get(result, 0) + 1
		check(result in ["plena", "vigiada", "recusa"], "Desfecho inválido " + result)
		if state.get("theon_revelado", false) or "Verdade" in state.duel.history:
			check(state.theon_revelado, "Verdade sem registro")
		if result == "recusa":
			check(state.refused, "Recusa sem registro")
		return
	check(not beat.options.is_empty(), "Sem opções em " + state.talk.node)
	var signature := key(state)
	if signature in seen:
		return
	seen[signature] = true
	for i in beat.options.size():
		var branch := state.duplicate(true)
		var next := duel.choose(branch, i)
		check(not next.is_empty(), "Escolha recusada")
		if state.talk.node == "verdade":
			check(branch.duel.exposicao == 100, "Verdade leva a Exposição ao máximo")
		explore(branch, next, depth + 1)


func fresh(corridor: bool) -> Dictionary:
	var state := World.fresh()
	state.ouviu_corredor = corridor
	return state


func texts(beat: Dictionary) -> Array:
	var shown := []
	for option: Dictionary in beat.options:
		shown.append(option.text)
	return shown


## Chooses the option whose text starts with the given words.
func say(state: Dictionary, beat: Dictionary, words: String, elapsed: float = -1.0) -> Dictionary:
	for i in beat.options.size():
		if beat.options[i].text.begins_with(words):
			return duel.choose(state, i, elapsed)
	check(false, "Opção ausente: " + words + " em " + str(texts(beat)))
	return {"lines": [], "options": [], "done": true}


func read(beat: Dictionary, id: String) -> bool:
	for line: Dictionary in beat.lines:
		if line.get("id", "") == id:
			return true
	return false


func _initialize() -> void:
	# Every reference resolves to a line of the book or a node of the graph.
	for name: String in duel.data.nodes:
		var node: Dictionary = duel.data.nodes[name]
		var ids: Array = node.get("lines", []).duplicate()
		for option: Dictionary in node.get("choice", []):
			ids.append_array(option.get("say", []) + option.get("reply", []))
			check(option.get("next", "") == "" or option.next in duel.data.nodes, "Destino " + name)
			check(option.get("tone", "") != "" or option.has("label") or option.has("approach") or duel.book.lines[option.say[0]].who == "ELEONORA", "Opção sem rótulo " + name)
		for branch: Dictionary in node.get("branch", []):
			check(branch.next in duel.data.nodes, "Ramo " + name)
		check(node.get("next", "") == "" or node.next in duel.data.nodes, "Seguinte " + name)
		for id: String in ids:
			check(id in duel.book.lines, "Fala ausente " + id)
	for reading: String in duel.data.readings:
		check(duel.data.readings[reading].line in duel.book.lines, "Leitura " + reading)

	# Threat needs the corridor.
	var state := fresh(false)
	var beat := duel.open(state, "duelo")
	beat = say(state, beat, "Quero que você termine")
	check(not texts(beat).has(duel.book.lines["1.3-004"].text), "Ameaça sem corredor")
	state = fresh(true)
	beat = duel.open(state, "duelo")
	beat = say(state, beat, "Quero que você termine")
	check(texts(beat).has(duel.book.lines["1.3-004"].text), "Ameaça com corredor")

	# A quiet threat from a trusted ward: full permission, a frightened ally.
	beat = say(state, beat, "Eu estava no corredor")
	beat = say(state, beat, "Não estou perguntando")
	check(state.result == "plena" and state.mindinho == "aliado_temeroso", "Ameaça cede")
	# An ironic threat after a cold opening: he only pretends.
	state = fresh(true)
	beat = duel.open(state, "duelo")
	beat = say(state, beat, "As duas coisas")
	beat = say(state, beat, "Eu estava no corredor")
	beat = say(state, beat, "É estranho")
	check(state.result == "vigiada" and state.ordens_secretas, "Ameaça finge")

	# Readings: grief twice, the same tone three times, hesitation, nothing then ambition.
	state = fresh(false)
	beat = duel.open(state, "duelo")
	beat = say(state, beat, "Quero conversar", 10.0)
	check(read(beat, "1.5-005") and state.duel.pause, "Demorou")
	beat = say(state, beat, "Quero rezar")
	check(read(beat, "1.5-001"), "Luto depois do tom doce")
	state = fresh(false)
	beat = duel.open(state, "duelo")
	beat = say(state, beat, "As duas coisas")
	beat = say(state, beat, "O Vale precisa")
	beat = say(state, beat, "Um corvo volta")
	beat = say(state, beat, "Porque um emissário")
	check(read(beat, "1.5-002"), "Mesmo tom")
	beat = say(state, beat, "O Vale precisa")
	check(read(beat, "1.5-004") and state.duel.history.size() == 2, "Repetiu a abordagem")
	check(state.talk.node == "isca", "Isca depois de duas abordagens")
	state = fresh(false)
	beat = duel.open(state, "duelo")
	beat = say(state, beat, "E você só bebe")
	beat = say(state, beat, "Você quer o Norte")
	beat = say(state, beat, "Eles gostavam")
	beat = say(state, beat, "Nada. É pelo Vale")
	beat = say(state, beat, "O Vale precisa")
	beat = say(state, beat, "Mandamos três")
	beat = say(state, beat, "Porque um emissário")
	check(read(beat, "1.5-003"), "Contradição")

	# Every path ends in a permission or a refusal, with options at every step.
	for corridor: bool in [false, true]:
		state = fresh(corridor)
		explore(state, duel.open(state, "duelo"), 0)
	for ending: String in ["plena", "vigiada", "recusa"]:
		check(endings.get(ending, 0) > 0, "Desfecho nunca alcançado " + ending)

	# Every refusal has a way out: each lever, or the night.
	for lever: String in ["royce", "carta", "prova_marillion"]:
		state = fresh(false)
		state.result = "recusa"
		state.refused = true
		state[lever] = true
		state.duel = {"desconfianca": 60, "interesse": 10, "exposicao": 20, "history": []}
		beat = duel.open(state, "segunda_subida")
		check(beat.options.size() == 1, "Uma alavanca " + lever)
		beat = duel.choose(state, 0)
		while not beat.done:
			beat = duel.choose(state, 0)
		check(state.result == "plena", "Alavanca " + lever)
	state = fresh(false)
	state.result = "recusa"
	check(duel.open(state, "sem_alavanca").done, "Sem alavanca")
	for option in 3:
		state = fresh(false)
		state.result = "recusa"
		beat = duel.open(state, "fuga")
		beat = duel.choose(state, option)
		check(beat.done and state.mindinho == "inimigo_declarado", "Fuga")
		check(World.depart(state, [], false) and state.result == "fuga", "Partida da fuga")
		check(state.escort == (["Mya"] if option < 2 else []), "Mya na fuga")

	# Side scenes and farewells always close.
	for node: String in ["sonho", "royce", "bau", "mord", "mord_antes", "robin", "harry", "lothor", "mya"]:
		for option in 4:
			state = fresh(false)
			beat = duel.open(state, node)
			var guard := 0
			while not beat.done and guard < 10:
				beat = duel.choose(state, mini(option, beat.options.size() - 1))
				guard += 1
			check(beat.done, "Cena sem fim " + node)
	state = fresh(false)
	beat = duel.open(state, "royce")
	duel.choose(state, 0)
	check(state.royce, "Royce apoia")
	state = fresh(false)
	beat = duel.open(state, "harry")
	duel.choose(state, 3)
	check(state.harry_na_escolta and state.afeto_harry == 10, "Harry na escolta")
	state.result = "plena"
	check(World.depart(state, ["Mya"], true) and "Harry" in state.escort, "Harry parte")
	state = fresh(false)
	duel.open(state, "robin")
	duel.choose(state, 0)
	check(state.carta and state.cobertor_robin, "Robin entrega a carta")

	# Romance stays between adults: minors and the two threats never qualify.
	for person: Dictionary in [{"id": "robin", "age": 10, "is_minor": true}, {"id": "mindinho", "age": 40, "is_minor": false},
			{"id": "ramsay", "age": 22, "is_minor": false}]:
		check(not World.can_romance(person, true), "Romance bloqueado " + person.id)
	check(World.can_romance({"id": "harry", "age": 19, "is_minor": false}, true), "Romance entre adultos")

	print("Duelo | %d caminhos, desfechos %s, %d falhas" % [paths, endings, failures])
	quit(1 if failures else 0)
