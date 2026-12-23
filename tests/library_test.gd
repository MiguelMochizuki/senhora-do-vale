extends SceneTree
## The saved games: listing, the bin, restoring and deleting for good.

const State = preload("res://scripts/persistence/world_state.gd")
const SAVES := "app_userdata/A Senhora do Vale"
const Library = preload("res://scripts/persistence/library.gd")

var failures := 0


class FakeGame extends Node:
	var ui := self
	var actions := {}
	var save_path := ""
	var playing := false
	var loaded := {}

	func page(_title: String, _body: String, choices: Dictionary) -> void:
		actions = choices

	func menu() -> void:
		playing = false

	func pause_game() -> void:
		pass

	func summary(data: Dictionary) -> String:
		return str(data.result)

	func reload_game() -> void:
		loaded = State.read(save_path)
		playing = true

	func first() -> void:
		actions.values()[0].call()


func check(ok: bool, detail: String) -> void:
	if not ok:
		printerr("FAIL ", detail)
		failures += 1


func _initialize() -> void:
	var sandbox := "user://test_library_%d" % int(Time.get_unix_time_from_system() * 1000000)
	var library := Library.new(sandbox)
	var game := FakeGame.new()
	var legacy := sandbox.path_join("vale1.json")
	check(library.latest() == legacy, "empty")
	# The game was renamed after people had saved: the folder keeps the old name.
	check(OS.get_user_data_dir().ends_with(SAVES), "saves folder")
	var slot := library.new_path()
	check(State.save(State.fresh(), legacy), "legacy save")
	check(library.latest() == legacy, "legacy lookup")
	check(not library.archive("user://vale1.json") and not library.archive(library.folder + "/../vale1.json"), "scope")
	library.browse(game)
	game.first()
	game.actions["Carregar"].call()
	check(game.save_path == legacy and not game.loaded.is_empty(), "load")
	library.browse(game)
	game.first()
	game.actions["Mover para a lixeira"].call()
	game.actions["Cancelar"].call()
	check(library.entries().size() == 1, "cancel")
	game.actions["Mover para a lixeira"].call()
	game.actions["Confirmar remoção"].call()
	check(game.save_path != legacy and library.entries().is_empty(), "active slot detached")
	game.actions["Lixeira"].call()
	game.first()
	game.actions["Restaurar"].call()
	check(library.entries(true).is_empty() and library.latest() == legacy, "restore")
	var slots := [legacy]
	for i in 5:
		var data := State.fresh()
		data["progress"] = i
		check(State.save(data, slot), "write")
		slots.append(slot)
		slot = library.new_path()
	check(library.entries().size() == 6 and State.read(legacy).get("progress") == null, "independent slots")
	library.browse(game)
	game.actions["Próxima página"].call()
	check(game.actions.has("Página anterior"), "pagination")
	var path: String = slots.back()
	check(library.archive(path) and State.save(State.fresh(), path), "occupied original")
	check(not library.recover(path), "no overwrite")
	DirAccess.remove_absolute(path)
	check(library.recover(path) and State.read(path).progress == 4, "restored data")
	var selected := library.entries()[0]
	library.browse(game)
	game.first()
	game.actions["Duplicar partida"].call()
	check(library.entries().size() == 7, "duplicar partida")
	for item in library.entries():
		if item.path not in slots:
			check(State.read(item.path) == selected.data, "conteúdo da partida selecionada")
			var changed: Dictionary = selected.data.duplicate(true)
			changed.progress = 99
			check(State.save(changed, item.path) and State.read(selected.path) == selected.data, "cópia independente")
			slots.append(item.path)
	# Deleting for good: only from the trash, only after confirming.
	var kept := library.entries().size()
	check(not library.purge(selected.path) and FileAccess.file_exists(selected.path), "apagar exige a lixeira")
	check(not library.purge("user://vale1.json") and not library.purge(library.folder + "/../vale1.json"), "apagar só partidas do jogo")
	for i in 3:
		var doomed := library.new_path()
		check(State.save(State.fresh(), doomed) and library.archive(doomed), "para a lixeira")
	library.browse(game, true)
	game.first()
	game.actions["Apagar para sempre"].call()
	game.actions["Cancelar"].call()
	check(library.entries(true).size() == 3, "cancelar mantém")
	game.actions["Apagar para sempre"].call()
	game.actions["Apagar para sempre"].call()
	check(library.entries(true).size() == 2, "apaga uma")
	game.actions["Esvaziar lixeira"].call()
	game.actions["Cancelar"].call()
	check(library.entries(true).size() == 2, "cancelar não esvazia")
	game.actions["Esvaziar lixeira"].call()
	game.actions["Apagar para sempre"].call()
	check(library.entries(true).is_empty() and not game.actions.has("Esvaziar lixeira"), "lixeira vazia")
	check(library.entries().size() == kept, "partidas intactas")
	for entry: String in slots:
		DirAccess.remove_absolute(entry)
	DirAccess.remove_absolute(library.folder.path_join("lixeira"))
	DirAccess.remove_absolute(library.folder)
	DirAccess.remove_absolute(sandbox)
	game.free()
	print("Library failures ", failures)
	quit(int(failures > 0))
