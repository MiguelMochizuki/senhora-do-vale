extends RefCounted
## Mission 2: the stops of the road, read from data/dialogues/road.json.
## Lines come from the dialogue book by ID; this only decides which ones
## play, which choices are offered and what they change in the world.

const Aside = preload("res://scripts/missions/road/aside.gd")
const Nights = preload("res://scripts/persistence/nights.gd")
const GRAPH := "res://data/dialogues/road.json"
const ORDER := ["portoes", "montanhas", "estalagem", "corvo", "gemeas", "gargalo", "fosso", "estrada"]
const TITLES := {"portoes": "Portões da Lua", "montanhas": "Montanhas da Lua", "estalagem": "Estalagem da Encruzilhada",
	"corvo": "O corvo de Brune", "gemeas": "As Gêmeas", "gargalo": "O Gargalo", "fosso": "Fosso Cailin", "estrada": "Estrada do Rei"}
## Chases and fights of the story; aside.gd has its own.
const CHASES := ["", "corvos", "cavaleiros", "salteadores", "desertores"]

var graph: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
var queue: Array = []
var choices: Dictionary = {}
var asked: Dictionary = {}
var scene := ""
var world: Dictionary
var r: Dictionary


## Attaches to a save, creating this mission's part of it.
func bind(data: Dictionary) -> void:
	world = data
	if not world.has("road"):
		world["road"] = {"stop": "portoes", "talked": false, "comp": 0, "chase": "", "won": [], "passed": []}
	r = world.road


## The stops this journey has. Bread and salt only under the falcon banner;
## the crannogmen only stop a lady who travels disguised; the raven only
## flies when Lothor rides along.
func stops() -> Array:
	var list := []
	for id: String in ORDER:
		if id == "corvo" and not world.lothor_na_escolta:
			continue
		if id == "gemeas" and not world.banner:
			continue
		if id == "gargalo" and world.banner:
			continue
		list.append(id)
	return list


func following(id: String) -> String:
	var list := stops()
	var at := list.find(id)
	return list[at + 1] if at >= 0 and at + 1 < list.size() else ""


## Whether a condition of the graph holds.
func test(condition: String) -> bool:
	match condition:
		"mya": return "Mya" in world.escort
		"harry": return "Harry" in world.escort
		"lothor": return world.lothor_na_escolta
		"fuga": return world.result == "fuga"
		"pequena": return "Royce" not in world.escort
		"calma": return int(r.comp) >= 30
	return bool(world.get(condition, false))


## Applies an action of the graph, such as "comp:1".
func effect(action: String) -> void:
	var parts := action.split(":")
	match parts[0]:
		"set": world[parts[1]] = true
		"harry": world["afeto_harry"] = int(world.get("afeto_harry", 0)) + int(parts[1])
		"comp": r.comp = int(r.comp) + int(parts[1])
		"eyes": world["olhos_bolton"] = clampi(int(world.get("olhos_bolton", 0)) + int(parts[1]), 0, 5)
		"fosso": world["resposta_fosso_id"] = int(parts[1])
		"mindinho": world["mindinho_estrada"] = parts[1]
		"chase": r.chase = parts[1]
		"retry":
			# A refused answer: the same question again, without the one tried.
			if asked.size() > 0:
				queue.push_front(asked.duplicate())


## Queues a scene.
func open(id: String) -> void:
	scene = id
	queue = graph[id].duplicate(true)
	queue.pop_front()
	if id == "gemeas":
		# Lord Walder sees at once who has not slept.
		r.comp = Nights.poise(world)
	choices = {}
	asked = {}


## Queues what the chosen option leads to.
func choose(label: String) -> void:
	var picked: Array = choices[label]
	asked.erase(label)
	queue = picked + queue
	choices = {}


## The next line's identifier; "" when there is a choice or nothing left.
func next() -> String:
	while not queue.is_empty():
		var item: Variant = queue.pop_front()
		match typeof(item):
			TYPE_DICTIONARY:
				if item.has("?"):
					queue = (item.do if test(item["?"]) else item.get("else", [])) + queue
					continue
				choices = item
				asked = item.duplicate()
				return ""
			TYPE_STRING:
				effect(item)
			_:
				return "%s-%03d" % [graph[scene][0], int(item)]
	return ""


## What the road leaves for Winterfell. Losing composure at the Frey table
## reaches Roose before she does.
func publish() -> void:
	if int(r.comp) < 0:
		world["olhos_bolton"] = clampi(int(world.get("olhos_bolton", 0)) + 1, 0, 5)
	world["compostura_gemeas"] = int(r.comp)


# --- saved games ----------------------------------------------------------


## Whether the road's part of a save makes sense.
static func valid(data: Dictionary) -> bool:
	var r: Variant = data.road
	if not data.departed or not r is Dictionary or not r.has_all(["stop", "talked", "comp", "chase", "won", "passed"]):
		return false
	if typeof(r.talked) != TYPE_BOOL or typeof(r.comp) not in [TYPE_FLOAT, TYPE_INT] or not r.won is Array or not r.passed is Array:
		return false
	var stops: Array = ORDER + ["fim"]
	for id: Variant in r.passed:
		if id not in stops:
			return false
	return r.stop in stops and (r.chase in CHASES or r.chase in Aside.FIGHTS)


static func summary(data: Dictionary) -> String:
	return "A Estrada   •   %s\nOlhos   %d / 5\nEscolta   •   %s" % [TITLES.get(data.road.stop, "Winterfell"), int(data.get("olhos_bolton", 0)), ", ".join(data.escort) if data.escort else "Sem companhia"]


static func stage(_data: Dictionary) -> String:
	return "A Estrada"
