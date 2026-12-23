extends "res://scripts/missions/wall/wall_story.gd"
## Mission 5: Castle Black, read from data/dialogues/castle.json. Holds the
## second duel, the affections and what the act leaves behind.
##
## The book gives every point. Two starting values are calibration: with
## years of letters Miguel starts at 10, and the confession opens at 50,
## because the book's own answers add up to 55 before a threshold of 60.

const CASTLE_GRAPH := "res://data/dialogues/castle.json"
const PLACES5 := {"patio": "O homem que contava as estrelas", "escada": "O preço da ajuda", "gabinete": "O encontro com Jon",
	"castelo": "Castelo Negro", "fogueira": "A fogueira", "alto": "Ninguém", "corvo": "O corvo do Vale", "quarto": "A carta lacrada"}
const APPROACHES := {"Contar de Bran e Rickon": "revelacao", "Contar quem abriu o portão": "divida",
	"Lembrar a lei de Ned": "lei", "Pedir a opinião de Miguel": "apelo"}
const SILENCE := "Não dizer mais nada"
## The three she may give her heart to, all adults.
const SUITORS := {"miguel": {"id": "miguel", "age": 18, "is_minor": false}, "jon": {"id": "jon", "age": 20, "is_minor": false}, "harry": {"id": "harry", "age": 21, "is_minor": false}}
const State = preload("res://scripts/persistence/world_state.gd")
const CONFESSION := 50
## Below this Miguel is distant. From here on he opens the letters: nothing
## else that night could bring him closer.
const NEAR := 10
const LETTER := 15


func _init() -> void:
	graph = JSON.parse_string(FileAccess.get_file_as_string(CASTLE_GRAPH))
	for id: String in graph:
		if graph[id] is Array:
			graph[id] = [graph[id][0]] + numbered(graph[id].slice(1), graph[id][0])


## Expands the graph's bare numbers into the book's identifiers.
func numbered(items: Array, prefix: String) -> Array:
	var list := []
	for item: Variant in items:
		if item is float or item is int:
			list.append("%s-%03d" % [prefix, int(item)])
		elif item is Dictionary:
			var copy := {}
			for key: String in item:
				copy[key] = numbered(item[key], prefix) if item[key] is Array else item[key]
			list.append(copy)
		else:
			list.append(item)
	return list


## Attaches to a save, with the starting values of the mission.
func bind(data: Dictionary) -> void:
	world = data
	if not world.has("castle"):
		world["castle"] = {"stop": "patio", "talked": false, "place": "", "trust": 40 + Nights.poise(world), "used": [], "done": []}
		world.merge({"afeto_miguel": 10, "afeto_jon": 0, "afeto_harry": 0, "coracao_eleonora": ""})
	if not world.has("theon_nome"):
		world["theon_nome"] = 0
	r = world.castle


## The evening in order. The top of the Wall is only for a free heart.
func stops() -> Array:
	var list := ["patio", "escada", "gabinete", "castelo", "fogueira"]
	if world.coracao_eleonora == "":
		list.append("alto")
	return list + ["corvo", "quarto"]


func following(id: String) -> String:
	var list := stops()
	if id == "alto":
		return "corvo"
	return list[list.find(id) + 1] if id != "quarto" else ""


func done(id: String) -> bool:
	return id in r.done


func affection(who: String) -> int:
	return int(world.get("afeto_" + who, 0))


## Harrold rode with her, or stayed in the Vale and writes.
func harry_here() -> bool:
	return "Harry" in world.escort


## Theon under Jon's roof: a break sends him away at dawn.
func theon_here() -> bool:
	return together() and world.get("jon", "") != "rompe"


## Whether a condition of the graph holds.
func test(condition: String) -> bool:
	if condition.begins_with("nome"):
		return int(world.theon_nome) >= int(condition.trim_prefix("nome"))
	match condition:
		"so": return not together()
		"partiu": return world.get("theon_final", "") == "partiu"
		"confirma": return world.get("segredo_meninos", "") == "theon" and int(world.theon_nome) >= 40
		"miguel_ajuda": return world.get("miguel_aliado", false) or affection("miguel") >= 20
		"livre": return world.coracao_eleonora == ""
		"quatro": return theon_here() and int(world.theon_nome) >= 70 and world.jon == "confia"
		"junto": return theon_here()
		"temeroso": return world.get("mindinho", "") == "aliado_temeroso"
		"inimigo": return world.get("mindinho", "") == "inimigo_declarado"
	return bool(world.get(condition, false))


## Which scene can happen in each corner of the castle tonight.
func offered(place: String) -> String:
	match place:
		"biblioteca":
			if affection("miguel") >= NEAR and not done("cartas"): return "cartas"
		"torre":
			if affection("miguel") >= 40 and done("cartas") and not done("errante"): return "errante"
			if affection("miguel") >= CONFESSION and done("errante") and not done("confissao"): return "confissao"
		"gabinete":
			if world.jon == "confia" and int(r.trust) >= 50 and not done("perto_do_fogo"): return "perto_do_fogo"
		"alto":
			if affection("jon") >= 20 and world.coracao_eleonora == "" and not done("juramento"): return "juramento"
		"miguel":
			if affection("miguel") < NEAR and not done("distante"): return "distante"
			if int(world.get("atracao_jon", 0)) >= 10 and affection("miguel") >= 20 and not done("ciume_miguel"): return "ciume_miguel"
		"harry":
			if harry_here():
				if not done("ciume_harry"): return "ciume_harry"
				if not done("harry_jon"): return "harry_jon"
				if affection("harry") >= 25 and not done("proposta"): return "proposta"
		"corvo":
			if not harry_here() and affection("harry") >= LETTER and not done("carta_harry"): return "carta_harry"
		"theon":
			if theon_here() and not done("theon_observa"): return "theon_observa"
	return ""


## Applies an action of the graph, such as "jon:10".
func effect(action: String) -> void:
	var parts := action.split(":")
	match parts[0]:
		"jon": r.trust = clampi(int(r.trust) + int(parts[1]), 0, 100)
		"miguel": world["afeto_miguel"] = affection("miguel") + int(parts[1])
		"afeto_jon": world["afeto_jon"] = affection("jon") + int(parts[1])
		"atracao": world["atracao_" + parts[1]] = maxi(0, int(world.get("atracao_" + parts[1], 0)) + int(parts[2]))
		"aliado": world["miguel_aliado"] = true
		"cavaleiros": world["cavaleiros_prometidos"] = true
		"estado": world["miguel"] = parts[1]
		"nome_dito": world["theon_disse_o_nome"] = true
		"coracao":
			if world.coracao_eleonora == "" and State.can_romance(SUITORS.get(parts[1], {}), true):
				world.coracao_eleonora = parts[1]
		"usar": r.used.append(parts[1])
		"cena": queue = graph[parts[1]].slice(1).duplicate(true) + queue
		"duelo": duel()
		"sentenca": sentence()
		_: super(action)


## Up to three approaches, none twice. She may also stop talking.
func duel() -> void:
	if r.used.size() >= 3:
		sentence()
		return
	var ways := {}
	for label: String in APPROACHES:
		if APPROACHES[label] not in r.used:
			ways[label] = ["usar:" + APPROACHES[label], "cena:" + APPROACHES[label], "duelo"]
	if r.used:
		ways[SILENCE] = ["sentenca"]
	queue.push_front(ways)


func sentence() -> void:
	var trust := int(r.trust)
	world["jon"] = "confia" if trust >= 70 else ("tolera" if trust >= 40 else "rompe")
	effect("cena:" + {"confia": "convencido", "tolera": "tolera", "rompe": "ruptura"}[world.jon])


## The next line's identifier; "" when there is a choice or nothing left.
func next() -> String:
	while not queue.is_empty():
		var item: Variant = queue.pop_front()
		if item is Dictionary:
			if item.has("?"):
				queue = (item.do if test(item["?"]) else item.get("else", [])).duplicate(true) + queue
				continue
			choices = {}
			for key: String in item:
				if not "|" in key or test(key.get_slice("|", 1)):
					choices[key.get_slice("|", 0)] = item[key]
			return ""
		if item.begins_with("5.") or item.begins_with("R."):
			return item
		effect(item)
	return ""


## Marks a scene as lived and draws its consequences.
func finish(id: String) -> void:
	if not done(id):
		r.done.append(id)
	if id == "sem_theon":
		world["jon"] = "confia"
	# They grew up along the same walls: his trust is where it starts.
	if id in ["gabinete", "sem_theon"] and world.jon == "confia":
		world["afeto_jon"] = affection("jon") + 10


## The states of the table of endings.
func close_act() -> void:
	if not world.has("miguel"):
		world["miguel"] = "distante" if affection("miguel") < NEAR else ("confidente" if affection("miguel") >= 40 else "aliado_estrategico")
	if together():
		world["theon_final"] = "redimido" if int(world.theon_nome) >= 70 else "fragil"
	if not world.has("mindinho"):
		world["mindinho"] = "tutor_desconfiado"
	if world.coracao_eleonora == "":
		world.coracao_eleonora = "ninguem"
	world["ato1"] = true


const FATES := {
	"theon_final": ["Theon", {"redimido": "Redimido", "fragil": "Frágil", "partiu": "Partiu para as Ilhas de Ferro", "ficou": "Ficou em Winterfell"}],
	"mindinho": ["Mindinho", {"aliado_temeroso": "Aliado temeroso", "tutor_desconfiado": "Tutor desconfiado", "inimigo_declarado": "Inimigo declarado"}],
	"jon": ["Jon", {"confia": "Confia em Eleonora", "tolera": "Tolera Theon", "rompe": "Rompeu com ela"}],
	"roose": ["Roose Bolton", {"aliado_politico": "Aliado político", "inimigo": "Inimigo"}],
	"miguel": ["Miguel", {"amado": "Amado", "confidente": "Confidente", "aliado_estrategico": "Aliado estratégico", "distante": "Distante"}],
	"coracao_eleonora": ["O coração de Eleonora", {"miguel": "Miguel Vellar", "jon": "Jon Snow", "harry": "Harrold Hardyng", "ninguem": "Ninguém"}],
	"segredo_meninos": ["Bran e Rickon", {"guardado": "Segredo guardado", "theon": "Contado a Theon", "jon": "Contado a Jon"}],
}


## What became of each one, for the last page.
func fates() -> String:
	var rows := []
	for key: String in FATES:
		var value: String = world.get(key, "guardado" if key == "segredo_meninos" else "")
		if FATES[key][1].has(value):
			rows.append(FATES[key][0] + "   •   " + FATES[key][1][value])
	return "\n".join(rows)


# --- saved games ----------------------------------------------------------


## Whether Castle Black's part of a save makes sense. It needs Mission 4
## finished.
static func valid(data: Dictionary) -> bool:
	var c: Variant = data.castle
	if not data.has("wall") or data.wall.stop != "fim" or not c is Dictionary or not c.has_all(["stop", "talked", "place", "trust", "used", "done"]):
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


static func summary(data: Dictionary) -> String:
	if data.castle.stop == "fim":
		return "Fim do Ato I   •   Castelo Negro\nO coração de Eleonora   •   " + FATES.coracao_eleonora[1].get(data.get("coracao_eleonora", ""), "Ninguém")
	return "Castelo Negro   •   " + PLACES5[data.castle.stop] + "\nNome   %d / 100" % int(data.get("theon_nome", 0))


static func stage(_data: Dictionary) -> String:
	return "Castelo Negro"
