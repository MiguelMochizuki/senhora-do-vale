extends RefCounted
## The page of saved games: one file per journey, a bin that can be undone or
## emptied for good, and the first version's single save.

const State = preload("res://scripts/persistence/world_state.gd")
const PAGE := 4

var folder: String
var legacy: String


func _init(root: String = "user://") -> void:
	folder = root.path_join("partidas")
	legacy = root.path_join("vale1.json")


## Whether a path is one of this library's files. Nothing else is ever moved
## or deleted.
func managed(path: String) -> bool:
	if path == legacy:
		return true
	var filename := path.get_file()
	return path == folder.path_join(filename) and filename.ends_with(".json") and filename.get_basename().is_valid_int()


## An unused path, named by the time in microseconds.
func new_path() -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var id := int(Time.get_unix_time_from_system() * 1000000)
	while true:
		var path := folder.path_join(str(id) + ".json")
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(_trash(path)):
			return path
		id += 1
	return ""


func _trash(path: String) -> String:
	return folder.path_join("lixeira").path_join(path.get_file())


func _relocate(source: String, target: String) -> bool:
	if not FileAccess.file_exists(source) or FileAccess.file_exists(target):
		return false
	if DirAccess.make_dir_recursive_absolute(target.get_base_dir()) != OK:
		return false
	return DirAccess.rename_absolute(source, target) == OK


func archive(path: String) -> bool:
	return managed(path) and _relocate(path, _trash(path))


func recover(path: String) -> bool:
	return managed(path) and _relocate(_trash(path), path)


## Deletes for good, and only what is already in the trash.
func purge(path: String) -> bool:
	return managed(path) and FileAccess.file_exists(_trash(path)) and DirAccess.remove_absolute(_trash(path)) == OK


## The saves, newest first, or those in the bin.
func entries(removed: bool = false) -> Array[Dictionary]:
	var directory := folder.path_join("lixeira") if removed else folder
	var candidates := PackedStringArray()
	if DirAccess.dir_exists_absolute(directory):
		for filename in DirAccess.get_files_at(directory):
			var path := folder.path_join(filename)
			if managed(path):
				candidates.append(path)
	if FileAccess.file_exists(_trash(legacy) if removed else legacy):
		candidates.append(legacy)
	var result: Array[Dictionary] = []
	for path in candidates:
		var actual := _trash(path) if removed else path
		var modified := FileAccess.get_modified_time(actual)
		result.append({"path": path, "modified": modified, "data": State.read(actual)})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.modified != b.modified:
			return a.modified > b.modified
		# O sistema de arquivos informa segundos. Prefira o novo slot ao legado.
		return a.path != legacy and (b.path == legacy or a.path > b.path))
	return result


## The newest readable save.
func latest() -> String:
	for row in entries():
		if not row.data.is_empty():
			return row.path
	return legacy


func _stamp(unix: int) -> String:
	var local := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().bias) * 60)
	return "%02d/%02d/%04d  %02d:%02d" % [local.day, local.month, local.year, local.hour, local.minute]


## The mission a save has reached, for the list.
func _stage(data: Dictionary) -> String:
	if data.is_empty():
		return "Arquivo inválido"
	if data.get("castle") is Dictionary:
		return "Castelo Negro"
	if data.get("wall") is Dictionary:
		return "Rumo à Muralha"
	if data.get("road") is Dictionary and not data.get("winter") is Dictionary:
		return "A Estrada"
	if data.get("winter") is Dictionary:
		return "Winterfell" if data.winter.get("exit", "") == "" else "Saída de Winterfell"
	if data.departed:
		return "Partida do Vale"
	if data.result == "":
		return "Ninho da Águia"
	return "O Tordo • " + str(data.result)


## One page of the list, with what can be done to each.
func browse(game: Node, removed: bool = false, page: int = 0) -> void:
	var rows := entries(removed)
	var total := maxi(1, ceili(float(rows.size()) / PAGE))
	page = clampi(page, 0, total - 1)
	var actions := {}
	for i in range(page * PAGE, mini(rows.size(), (page + 1) * PAGE)):
		var row := rows[i]
		var caption := "%d   %s   •   %s" % [i + 1, _stamp(row.modified), _stage(row.data)]
		actions[caption] = _details.bind(game, row, removed, page)
	if page > 0:
		actions["Página anterior"] = browse.bind(game, removed, page - 1)
	if page + 1 < total:
		actions["Próxima página"] = browse.bind(game, removed, page + 1)
	if removed:
		if not rows.is_empty():
			actions["Esvaziar lixeira"] = _confirm_purge.bind(game, rows, browse.bind(game, true, page))
		actions["Voltar às partidas"] = browse.bind(game)
	else:
		actions["Lixeira"] = browse.bind(game, true)
		actions["Voltar"] = game.pause_game if game.playing else game.menu
	var info := "Nenhuma partida." if rows.is_empty() else "Mais recentes primeiro   •   %d / %d" % [page + 1, total]
	game.ui.page("Lixeira" if removed else "Partidas salvas", info, actions)


## The page of one save, with what can be done to it.
func _details(game: Node, row: Dictionary, removed: bool, page: int) -> void:
	var back := browse.bind(game, removed, page)
	var actions := {}
	var body := _stamp(row.modified)
	var data: Dictionary = row.data
	if row.path == legacy:
		body += "   •   Partida original"
	if data.is_empty():
		body += "\nArquivo inválido ou incompatível."
	else:
		body += "\n" + game.summary(data)
		if data.get("lidos") is Array:
			body += "\nLeituras   •   " + str(data.lidos.size())
		if data.departed:
			body += "\n" + ("Com estandarte" if data.banner else "Disfarçada")
	if removed:
		actions["Restaurar"] = _move.bind(game, row.path, true, back)
		actions["Apagar para sempre"] = _confirm_purge.bind(game, [row], _details.bind(game, row, true, page))
	else:
		if not data.is_empty():
			actions["Carregar"] = _load.bind(game, row.path)
			actions["Duplicar partida"] = _copy.bind(game, data, back)
		actions["Mover para a lixeira"] = _confirm.bind(game, row, page)
	actions["Voltar"] = back
	game.ui.page("Detalhes da partida", body, actions)


func _copy(game: Node, data: Dictionary, back: Callable) -> void:
	if State.save(data, new_path()):
		browse(game)
	else:
		game.ui.page("Falha ao duplicar", "A partida original foi preservada.", {"Voltar": back})


func _load(game: Node, path: String) -> void:
	game.save_path = path
	game.reload_game()


func _confirm(game: Node, row: Dictionary, page: int) -> void:
	var message := "Mover a partida de %s para a lixeira? Você poderá restaurá-la depois." % _stamp(row.modified)
	game.ui.page("Remover partida", message, {
		"Cancelar": _details.bind(game, row, false, page),
		"Confirmar remoção": _move.bind(game, row.path, false, browse.bind(game, false, page))})


func _confirm_purge(game: Node, rows: Array, back: Callable) -> void:
	var what := "a partida de " + _stamp(rows[0].modified) if rows.size() == 1 else "as %d partidas da lixeira" % rows.size()
	game.ui.page("Apagar para sempre", "Apagar %s? Não será possível recuperar depois." % what, {
		"Cancelar": back, "Apagar para sempre": _purge.bind(game, rows)})


## Only the matches named in the confirmation, even if others arrived since.
func _purge(game: Node, rows: Array) -> void:
	var left := 0
	for row: Dictionary in rows:
		if not purge(row.path):
			left += 1
	if left:
		game.ui.page("Não foi possível apagar", "%d de %d continuam na lixeira. Verifique as permissões da pasta." % [left, rows.size()], {"Voltar": browse.bind(game, true)})
		return
	browse(game, true)


func _move(game: Node, path: String, restore: bool, back: Callable) -> void:
	var ok := recover(path) if restore else archive(path)
	if not ok:
		game.ui.page("Não foi possível mover", "Verifique o arquivo e as permissões da pasta.", {"Voltar": back})
		return
	if not game.playing:
		game.save_path = latest()
	elif not restore and game.save_path == path:
		game.save_path = new_path()
	back.call()
