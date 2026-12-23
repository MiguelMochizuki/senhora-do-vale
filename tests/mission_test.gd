extends SceneTree
## The contract between the game and its missions: every row of catalog.gd
## keeps it, and the files that should not know a mission do not name one.

const Catalog = preload("res://scripts/missions/catalog.gd")
const State = preload("res://scripts/persistence/world_state.gd")
const Mission = preload("res://scripts/missions/mission.gd")
const STRANGERS := ["scripts/core/main.gd", "scripts/core/player.gd", "scripts/core/view.gd", "scripts/core/settings.gd",
	"scripts/persistence/library.gd", "scripts/persistence/world_state.gd", "scripts/missions/mission.gd", "scripts/ui/reader.gd"]

var failures := 0


func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FALHA ", detail)
		failures += 1


func _initialize() -> void:
	for id: String in Catalog.ALL:
		var scene: GDScript = load(Catalog.ALL[id][0])
		check(scene.get_base_script() == Mission, id + " segue o contrato")
		for call: String in ["begin", "heading", "objective", "act", "hud", "map_page", "journal"]:
			check(scene.get_script_method_list().filter(func(m: Dictionary) -> bool: return m.name == call).size() > 1, "%s define %s" % [id, call])
		var broken := State.fresh()
		for wrong: Variant in [null, 3, "x", [], {}]:
			broken[id] = wrong
			check(not Catalog.story(id).valid(broken), "%s recusa %s" % [id, wrong])
	for id: String in [Catalog.HOME] + Catalog.ALL.keys():
		var methods := Catalog.story(id).get_script_method_list().map(func(m: Dictionary) -> String: return m.name)
		for need: String in ["summary", "stage"] + ([] if id == Catalog.HOME else ["valid"]):
			check(need in methods, "%s responde %s" % [id, need])
	check(Catalog.reached(State.fresh()) == Catalog.HOME, "partida nova está no Ninho")
	check(Catalog.reached({"road": {}, "winter": {}, "wall": {}}) == "wall", "vale a última missão")
	check(Catalog.stage(State.fresh()) == "Ninho da Águia", "nome na lista de partidas")
	check(Catalog.summary(State.fresh()).begins_with("O Tordo"), "resumo da partida nova")
	for path: String in STRANGERS:
		var text := FileAccess.get_file_as_string("res://" + path)
		check(text != "", path + " existe")
		for id: String in Catalog.ALL:
			for name: String in ['"%s"' % id, "/%s/" % Catalog.ALL[id][0].get_base_dir().get_file()]:
				check(name not in text, "%s não deveria citar %s" % [path, name])
	print("Contrato das missões | falhas ", failures)
	quit(1 if failures else 0)
