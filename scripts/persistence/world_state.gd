extends RefCounted
## The state of the world as one dictionary: how it starts, how it is written
## and what makes a file on disk acceptable.

const FILE := "user://vale1.json"


static func fresh() -> Dictionary:
	return {"version": 1, "pos": [0, 0, 11], "yaw": 0.0, "result": "", "duel": {},
		"reports": false, "royce": false, "ouviu_corredor": false, "escort": [],
		"lothor_na_escolta": false, "departed": false, "refused": false, "banner": true}


## Writes to a temporary file and renames it, so a crash keeps the old save.
static func save(state: Dictionary, path: String = FILE) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(state, "", true, true))
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	return ok and DirAccess.rename_absolute(path + ".tmp", path) == OK


## The save, or {} when anything in it is missing or out of range.
static func read(path: String = FILE) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or data.get("version") != 1:
		return {}
	for key: String in fresh():
		if not data.has(key) or typeof(data[key]) != typeof(fresh()[key]) and key != "version":
			return {}
	if data.pos.size() != 3 or not valid_escort(data.escort):
		return {}
	if data.has("winter") and (not data.departed or not valid_winter(data.winter)):
		return {}
	if data.has("road") and (not data.departed or not valid_road(data.road)):
		return {}
	if data.has("wall") and (not data.has("winter") or not data.winter.exit or not valid_wall(data.wall)):
		return {}
	if data.has("castle") and (not data.has("wall") or data.wall.stop != "fim" or not valid_castle(data)):
		return {}
	if data.result not in ["", "recusa", "plena", "vigiada", "oferta", "fuga"]:
		return {}
	if data.result == "fuga" and not data.departed:
		return {}
	if data.departed and data.result not in ["plena", "vigiada", "fuga"]:
		return {}
	if not data.duel.is_empty() and (not data.duel.has_all(["desconfianca", "interesse", "exposicao", "history"]) or typeof(data.duel.history) != TYPE_ARRAY):
		return {}
	for n: Variant in data.pos:
		if typeof(n) not in [TYPE_FLOAT, TYPE_INT]:
			return {}
	return data


## Whether Winterfell's part of a save makes sense.
static func valid_winter(w: Variant) -> bool:
	if not w is Dictionary or not w.has_all(["stage", "eyes", "name", "exit", "route", "memories", "cost", "clock", "captures"]):
		return false
	for field in ["eyes", "name", "clock", "captures"]:
		if typeof(w[field]) not in [TYPE_FLOAT, TYPE_INT]:
			return false
	if w.eyes < 0 or w.eyes > 5 or w.name < 0 or w.name > 100 or not w.memories is Array:
		return false
	for id in w.memories:
		if id not in ["arco", "robb", "torta", "portao"]:
			return false
	return w.stage in ["chegada", "solar", "galeria", "canil", "cozinha", "bosque", "escolha", "guarda", "presa", "pedra"] and w.exit in ["", "redimido", "fragil", "ficou"] and w.route in ["", "barganha", "criptas", "muralha"] and w.cost in ["", "trigo", "paz", "promessa"]


## Whether the road's part of a save makes sense.
static func valid_road(r: Variant) -> bool:
	if not r is Dictionary or not r.has_all(["stop", "talked", "comp", "chase", "won", "passed"]):
		return false
	if typeof(r.talked) != TYPE_BOOL or typeof(r.comp) not in [TYPE_FLOAT, TYPE_INT] or not r.won is Array or not r.passed is Array:
		return false
	var stops: Array = preload("res://scripts/missions/road/road_story.gd").ORDER + ["fim"]
	for id: Variant in r.passed:
		if id not in stops:
			return false
	return r.stop in stops and r.chase in preload("res://scripts/missions/road/road_story.gd").CHASES


## Whether Mission 4's part of a save makes sense.
static func valid_wall(r: Variant) -> bool:
	if not r is Dictionary or not r.has_all(["stop", "talked", "route", "passed", "falls", "bits", "caught"]):
		return false
	if typeof(r.talked) != TYPE_BOOL or typeof(r.caught) != TYPE_BOOL or not r.passed is Array:
		return false
	for field in ["falls", "bits"]:
		if typeof(r[field]) not in [TYPE_FLOAT, TYPE_INT]:
			return false
	var stops: Array = preload("res://scripts/missions/wall/wall_story.gd").PLACES.keys()
	for id: Variant in r.passed:
		if id not in stops:
			return false
	return (r.stop in stops or r.stop == "fim") and r.route in ["", "velocidade", "cautela", "pao"]


## Whether Castle Black's part of a save makes sense.
static func valid_castle(data: Dictionary) -> bool:
	var c: Variant = data.castle
	if not c is Dictionary or not c.has_all(["stop", "talked", "place", "trust", "used", "done"]):
		return false
	if typeof(c.talked) != TYPE_BOOL or typeof(c.trust) not in [TYPE_FLOAT, TYPE_INT] or not c.used is Array or not c.done is Array:
		return false
	for who in ["miguel", "jon", "harry"]:
		if typeof(data.get("afeto_" + who)) not in [TYPE_FLOAT, TYPE_INT]:
			return false
	# After the audience Jon has always decided something.
	if c.stop in ["castelo", "fogueira", "alto", "corvo", "quarto", "fim"] and data.get("jon", "") not in ["confia", "tolera", "rompe"]:
		return false
	return c.stop in ["patio", "escada", "gabinete", "castelo", "fogueira", "alto", "corvo", "quarto", "fim"] and c.place in ["", "biblioteca", "torre", "gabinete", "alto"] and data.get("coracao_eleonora", "x") in ["", "miguel", "jon", "harry", "ninguem"]


static func valid_escort(group: Array) -> bool:
	for member: Variant in group:
		if member not in ["Mya", "Royce", "Lothor", "Harry"] or group.count(member) > 1:
			return false
	return true


## Leaving through the Bloody Gate. A flight takes only Mya, if she chose to
## come. Lothor rides with a watched permission, Royce's men when Royce asked,
## Harrold when invited.
static func depart(state: Dictionary, companions: Array, banner: bool) -> bool:
	if state.departed or state.result not in ["plena", "vigiada", "recusa"] or not valid_escort(companions):
		return false
	companions = companions.duplicate()
	if state.result == "recusa":
		state.result = "fuga"
		companions = ["Mya"] if state.get("mya_na_fuga", false) else []
		banner = false
	else:
		if state.result == "vigiada" and "Lothor" not in companions:
			companions.append("Lothor")
		if state.get("royce_escolta", false) and "Royce" not in companions:
			companions.append("Royce")
		if state.get("harry_na_escolta", false) and "Harry" not in companions:
			companions.append("Harry")
			if state.get("harry_respeita", false):
				state["afeto_harry"] = int(state.get("afeto_harry", 0)) + 10
	state.escort = companions
	state.lothor_na_escolta = "Lothor" in companions
	state.banner = banner
	state.departed = true
	return true


static func can_romance(person: Dictionary, consent: bool) -> bool:
	return consent and not person.get("is_minor", true) and person.get("age", 0) >= 18 and person.get("id") in ["jon", "miguel", "harry"]
