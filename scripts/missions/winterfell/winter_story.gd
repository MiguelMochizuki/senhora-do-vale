extends RefCounted
## Mission 3 read from data/dialogues/winter.json: stages, Theon's Nome, the
## Boltons' eyes and what is left behind on leaving.

const GRAPH := "res://data/dialogues/winter.json"

var graph: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GRAPH))
var queue: Array = []
var choices: Dictionary = {}
var scene := ""
var world: Dictionary
var w: Dictionary


## Attaches to a save. An unread raven from the road adds one eye.
func bind(data: Dictionary) -> void:
	world = data
	if not world.has("winter"):
		var alert := int(world.get("olhos_bolton", 0))
		if world.lothor_na_escolta and not world.get("corvo_interceptado", false):
			alert += 1
		world["winter"] = {"stage": "chegada", "eyes": clampi(alert, 0, 5), "name": 0, "exit": "", "route": "",
			"memories": [], "cost": "", "clock": 0.0, "captures": 0}
	w = world.winter


## Applies "eyes:1", "name:5" or "field:value".
func effect(action: String) -> void:
	var parts := action.split(":")
	var field := parts[0]
	if field in ["eyes", "name"]:
		w[field] = clampi(int(w[field]) + int(parts[1]), 0, 5 if field == "eyes" else 100)
	else:
		w[field] = int(parts[1]) if parts[1].is_valid_int() else parts[1]


## Queues a scene, without the options that do not apply.
func open(id: String) -> void:
	scene = id
	queue = graph[id].duplicate(true)
	queue.pop_front()
	choices.clear()
	if id == "canil":
		if not world.get("luva_arqueira", false):
			queue[5].erase("Deixar a luva de arqueira")
	if id == "solar":
		queue[2] = clampi(int(world.get("resposta_fosso_id", 5)), 2, 5)
	if id == "hesita" and "arco" not in w.memories:
		queue.back().erase("Estender a mão esquerda")
	if id == "guarda" and w.route == "barganha":
		queue.append(2)
	if id == "cozinha" and not world.get("mesa_frey", false):
		queue[2]["Partilhar o pão"].erase(7)
	if id == "canil" and w.get("archer", 0):
		queue.append(22)


func choose(label: String) -> void:
	queue = choices[label] + queue
	choices = {}


## The next line's identifier; "" when there is a choice or nothing left.
func next() -> String:
	while not queue.is_empty():
		var item: Variant = queue.pop_front()
		match typeof(item):
			TYPE_DICTIONARY:
				choices = item
				return ""
			TYPE_STRING:
				effect(item)
			_:
				return "%s-%03d" % [graph[scene][0], int(item)]
	return ""


## How Theon stands before Ramsay, by his Nome.
func confrontation() -> String:
	if w.name >= 70:
		return "defesa"
	if w.name >= 35:
		return "duvida"
	return "medo"


## Caught: a guest under lock, with a way to escape.
func capture() -> void:
	w["return_stage"] = w.stage
	w["captures"] += 1
	w["stage"] = "presa"
	w["eyes"] = 5
	w["escape"] = 0


## Leaves the results where the later missions read them.
func publish() -> void:
	world["theon_nome"] = int(w.name)
	world["olhos_bolton"] = int(w.eyes)
	world["saida_winterfell"] = w.route
	world["theon_final"] = w.exit
	world["roose"] = "aliado_politico" if w.route == "barganha" else "inimigo"
	world["custo_roose"] = w.cost
