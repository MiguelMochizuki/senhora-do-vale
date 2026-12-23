extends RefCounted
## The state of the world as one dictionary: how it starts, how it is written
## and what makes a file on disk acceptable.

const Catalog = preload("res://scripts/missions/catalog.gd")
const Nights = preload("res://scripts/persistence/nights.gd")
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
	if not Catalog.valid(data) or not Nights.valid(data):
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
