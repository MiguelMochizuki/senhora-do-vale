extends SceneTree
## Pictures of the title, the pages around it and a conversation in
## build/menu_*.png. Needs a window.

var game: Node


func _initialize() -> void:
	run()


func shot(id: String, wait: int = 90) -> void:
	for i in wait:
		await process_frame
	root.get_texture().get_image().save_png("res://build/menu_%s.png" % id)


func run() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.eyrie.timing = false
	await shot("titulo")
	game.settings.page()
	await shot("configuracoes")
	game.settings.open_controls()
	await shot("controles")
	for child in root.get_children() + game.get_children():
		if child.has_method("leave") and child.has_method("ask"):
			child.leave()
	game.menu()
	game.create()
	for i in 6:
		await shot("rosto%d" % i, 26)
	game.face_room.cancel()
	for i in 3:
		await shot("volta%d" % i, 40)
	game.load_page()
	await shot("partidas")
	game.credits()
	await shot("creditos")
	game.start()
	await shot("sonho")
	game.resume()
	game.pause_game()
	await shot("pausa")
	game.resume()
	game.director.portrait(game.eyrie.actors[0], "desconfiada")
	game.ui.speech("Mindinho", "Chegou cedo, minha senhora. O tabuleiro ainda está posto.", {"Continuar": game.resume})
	await shot("conversa")
	game.director.portrait(game.hero, "neutral")
	game.ui.speech("Eleonora", "Escolha uma resposta.", {"Dever": game.resume, "Ambição": game.resume, "Luto": game.resume})
	await shot("resposta")
	quit()
