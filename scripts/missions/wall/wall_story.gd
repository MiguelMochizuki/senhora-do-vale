extends "res://scripts/missions/road/road_story.gd"
## Mission 4: the way to the Wall, read from data/dialogues/wall.json.
## Theon's Nome keeps the number he left Winterfell with.

const WALL_GRAPH := "res://data/dialogues/wall.json"
const PLACES := {"latidos": "Os latidos", "fogueira": "A primeira fogueira", "trilha": "Estrada do Rei", "segredo": "O segredo",
	"sal": "Sal", "norte": "A linha branca", "toupeira": "Vila Toupeira"}


func _init() -> void:
	graph = JSON.parse_string(FileAccess.get_file_as_string(WALL_GRAPH))


## Attaches to a save; Theon's Nome comes from Winterfell.
func bind(data: Dictionary) -> void:
	world = data
	if not world.has("wall"):
		world["wall"] = {"stop": "latidos", "talked": false, "route": "", "passed": [], "falls": 0, "bits": 0, "caught": false}
	if not world.has("theon_nome"):
		world["theon_nome"] = int(world.winter.name)
	r = world.wall


func together() -> bool:
	return world.get("theon_final", "") not in ["ficou", "partiu"]


## Alone she rides through: only the barking that stops, and the tavern.
func stops() -> Array:
	if world.get("theon_final", "") == "ficou":
		return ["latidos", "toupeira"]
	var list := ["latidos", "fogueira", "trilha", "segredo", "sal"]
	if together():
		list.append("norte")
	return list + ["toupeira"]


## What they talk about on each stretch of road, in order.
func stretches(id: String) -> Array:
	if id == "trilha":
		return ["trecho1", "trecho2"]
	if id != "norte":
		return []
	var list := ["trecho3"]
	if world.winter.get("order", 0):
		list.append("trecho4")
	if world.get("saida_winterfell", "") == "barganha":
		list.append("trecho5")
	return list


## Whether a condition of the graph holds, such as "nome40".
func test(condition: String) -> bool:
	if condition.begins_with("nome"):
		return int(world.theon_nome) >= int(condition.trim_prefix("nome"))
	match condition:
		"so": return not together()
		"contou": return world.get("segredo_meninos", "") == "theon"
	return super(condition)


## Applies an action of the graph, such as "nome:5".
func effect(action: String) -> void:
	var parts := action.split(":")
	match parts[0]:
		"nome": world["theon_nome"] = clampi(int(world.theon_nome) + int(parts[1]), 0, 100)
		"rota": r.route = parts[1]
		"segredo": world["segredo_meninos"] = parts[1]
		"escolha": world["escolha_theon"] = parts[1]
		"parte": world["theon_final"] = "partiu"
		_: super(action)


func publish() -> void:
	pass
