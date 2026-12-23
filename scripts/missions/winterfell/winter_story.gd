extends RefCounted
## Mission 3 read from data/dialogues/winter.json: stages, Theon's Nome, the
## Boltons' eyes and what is left behind on leaving.

const Nights = preload("res://scripts/persistence/nights.gd")
const GRAPH := "res://data/dialogues/winter.json"
const TITLES := {"chegada": "A taça", "solar": "Uma aliança", "galeria": "A maçã", "canil": "A cadela velha",
	"cozinha": "O pão", "bosque": "A árvore-coração", "escolha": "A saída", "guarda": "O último portão", "pedra": "A terceira pedra", "presa": "Hóspede"}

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
		var points := int(parts[1])
		if field == "name":
			points = Nights.gain(world, points)
		w[field] = clampi(int(w[field]) + points, 0, 5 if field == "eyes" else 100)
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


# --- saved games ----------------------------------------------------------


## Whether Winterfell's part of a save makes sense.
static func valid(data: Dictionary) -> bool:
	var w: Variant = data.winter
	if not data.departed or not w is Dictionary or not w.has_all(["stage", "eyes", "name", "exit", "route", "memories", "cost", "clock", "captures"]):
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


static func summary(data: Dictionary) -> String:
	var w: Dictionary = data.winter
	var place: String = w.exit if w.exit else TITLES.get(w.stage, "Winterfell")
	return "Winterfell   •   %s\nNome   %d / 100   •   Olhos   %d / 5\nEscolta   •   %s" % [place, w.name, w.eyes, ", ".join(data.escort) if data.escort else "Sem companhia"]


static func stage(data: Dictionary) -> String:
	return "Winterfell" if data.winter.get("exit", "") == "" else "Saída de Winterfell"
