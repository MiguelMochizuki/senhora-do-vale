extends RefCounted
## Runs the conversations of Mission 1 from data: tordo.json orders the
## scenes, livro.json holds the book's lines by identifier.
##
## open() starts a conversation at a node; choose() picks one of the options
## it offered. Both return a beat: {"lines": [line...], "options": [...],
## "done": bool}. A line is {id, who, name, dir, text},
## {"pause": true} for Mindinho's small pause before one of his readings,
## or {"event": name} where the scene asks the game for something (acordar).
## Meters live in state.duel and only move inside the duel with Mindinho.

const GRAPH := "res://data/dialogues/tordo.json"
const BOOK := "res://data/dialogues/livro.json"
const METERS := ["desconfianca", "interesse", "exposicao"]

var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BOOK))
var _feelings := {}


func line(id: String) -> Dictionary:
	var entry: Dictionary = book.lines[id]
	return {"id": id, "who": entry.who, "name": speaker(entry.who), "dir": entry.dir, "text": entry.text}


## The feeling on her face for a line (data/dialogues/feicoes.json), or
## [param usual] for everyone else and for lines without one.
func feeling(said: Dictionary, usual: String = "neutral") -> String:
	if _feelings.is_empty():
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogues/feicoes.json"))
		for mood: String in table:
			if table[mood] is Array:
				for id: String in table[mood]:
					_feelings[id] = mood
	return _feelings.get(said.get("id", ""), usual)


## Display form of a speaker code: "VOZ DE THEON" becomes "Voz de Theon".
static func speaker(code: String) -> String:
	var words := []
	for word: String in code.split(" ", false):
		words.append(word.to_lower() if word in ["DE", "DO", "DA"] else word.capitalize())
	return " ".join(words)


## Starts a conversation at [param node]. The duel's meters begin here.
func open(state: Dictionary, node: String) -> Dictionary:
	if node in data.duel_starts:
		var duel: Dictionary = data.initial.duplicate(true)
		duel.exposicao += int(state.get("exposicao_previa", 0))
		_complete(duel)
		state["duel"] = duel
	state["talk"] = {"node": node, "options": []}
	return _run(state, node, [])


## Options of the open choice, already filtered by their conditions.
func options(state: Dictionary) -> Array:
	var shown := []
	for option: Dictionary in state.get("talk", {}).get("options", []):
		shown.append({"text": option_text(option), "tone": option.get("tone", "")})
	return shown


func option_text(option: Dictionary) -> String:
	return option.get("label", book.lines[option.say[0]].text)


## Answers with option [param index]. [param elapsed] is the time taken, or -1
## when hesitation does not count.
func choose(state: Dictionary, index: int, elapsed: float = -1.0) -> Dictionary:
	var talk: Dictionary = state.get("talk", {})
	if index < 0 or index >= talk.get("options", []).size():
		return {}
	var option: Dictionary = talk.options[index]
	var node: Dictionary = data.nodes[talk.node]
	var lines := []
	for id: String in option.get("say", []):
		lines.append(line(id))
	var next: String = option.get("next", node.get("next", ""))
	var readings := []
	var duel: Dictionary = state.get("duel", {})
	if not duel.is_empty():
		_complete(duel)
		duel.pause = false
		if option.has("approach"):
			var repeated: bool = option.approach in duel.history
			if option.approach == "Luto" and (repeated or "abertura_doce" in duel.marks):
				readings.append("luto_repetido")
			elif repeated:
				readings.append("repetiu")
			duel.history.append(option.approach)
			if repeated:
				next = data.after_approach
		var tone: String = option.get("tone", "")
		if tone != "":
			duel.tones.append(tone)
			var count: int = data.readings.mesmo_tom.count
			if duel.tones.size() >= count and duel.tones.slice(-count).count(tone) == count:
				readings.append("mesmo_tom")
		var claim: String = option.get("claim", "")
		if claim == "ambicao" and "nada" in duel.claims:
			readings.append("contradicao")
		if claim != "":
			duel.claims.append(claim)
		if option.has("mark"):
			duel.marks.append(option.mark)
		if elapsed >= 0.0 and not option.has("approach"):
			if elapsed > data.readings.demorou.seconds:
				readings.append("demorou")
			elif elapsed < data.readings.rapida.seconds:
				readings.append("rapida")
	_apply(state, option.get("effects", {}))
	for reading: String in readings:
		_read(state, reading, lines)
	_threshold(state, lines)
	for id: String in option.get("reply", []):
		lines.append(line(id))
	if next == "":
		return _finish(state, lines)
	return _run(state, next, lines)


## Saves from before the dialogue book lack the memory of the duel.
static func _complete(duel: Dictionary) -> void:
	duel.merge({"history": [], "tones": [], "claims": [], "readings": [], "marks": [], "pause": false})


## Mindinho's readings (scene 1.5): each at most once, always after a pause.
func _read(state: Dictionary, reading: String, lines: Array) -> void:
	var duel: Dictionary = state.duel
	if reading in duel.readings:
		return
	duel.readings.append(reading)
	duel.pause = true
	var rule: Dictionary = data.readings[reading]
	_apply(state, {"desconfianca": rule.get("desconfianca", 0)})
	lines.append({"pause": true})
	lines.append(line(rule.line))


func _threshold(state: Dictionary, lines: Array) -> void:
	var duel: Dictionary = state.get("duel", {})
	if duel.is_empty() or state.get("result", "") != "":
		return
	if duel.desconfianca < data.readings.confiante.below:
		_read(state, "confiante", lines)
	elif duel.desconfianca > data.readings.desconfiado.above:
		_read(state, "desconfiado", lines)


## Follows the graph from [param name], gathering lines, until a choice or the
## end. Returns the beat.
func _run(state: Dictionary, name: String, lines: Array) -> Dictionary:
	for guard in 64:
		var node: Dictionary = data.nodes[name]
		for id: String in node.get("lines", []):
			lines.append(line(id))
		_apply(state, node.get("effects", {}))
		if node.has("event"):
			lines.append({"event": node.event})
		if node.has("choice"):
			var open := []
			for option: Dictionary in node.choice:
				if _holds(state, option.get("when", {})):
					open.append(option)
			if not open.is_empty():
				state["talk"] = {"node": name, "options": open}
				return {"lines": lines, "options": options(state), "done": false}
		var next := ""
		for branch: Dictionary in node.get("branch", []):
			if _holds(state, branch.get("when", {})):
				next = branch.next
				break
		if next == "" and not node.has("branch") and not node.get("end", false):
			next = node.get("next", "")
		if next == "":
			break
		name = next
	return _finish(state, lines)


func _finish(state: Dictionary, lines: Array) -> Dictionary:
	state.erase("talk")
	return {"lines": lines, "options": [], "done": true}


## Whether every condition of [param when] is met: meters, flags and history.
func _holds(state: Dictionary, when: Dictionary) -> bool:
	var duel: Dictionary = state.get("duel", {})
	for meter: String in when.get("min", {}):
		if int(duel.get(meter, 0)) < int(when.min[meter]):
			return false
	for meter: String in when.get("max", {}):
		if int(duel.get(meter, 0)) > int(when.max[meter]):
			return false
	if when.has("flag") and not state.get(when.flag, false):
		return false
	if when.has("not") and state.get(when.not, false):
		return false
	if when.has("approaches") and duel.get("history", []).size() < int(when.approaches):
		return false
	return true


func _apply(state: Dictionary, effects: Dictionary) -> void:
	var duel: Dictionary = state.get("duel", {})
	for meter: String in METERS:
		if effects.has(meter) and not duel.is_empty():
			duel[meter] = clampi(int(duel[meter]) + int(effects[meter]), 0, 100)
	for key: String in effects.get("set", {}):
		state[key] = effects.set[key]
	for key: String in effects.get("add", {}):
		state[key] = int(state.get(key, 0)) + int(effects.add[key])
