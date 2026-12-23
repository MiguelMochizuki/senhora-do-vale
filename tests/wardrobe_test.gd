extends SceneTree
## The wardrobe: every dress and hairstyle loads and is painted, the choice
## survives saving and reopening, odd saves fall back to the default, and
## the page works from the pause menu. Every dress goes with the paired
## style and one more, and every hairstyle with two dresses.

const Wardrobe = preload("res://scripts/characters/wardrobe.gd")

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr("FALHA ", context)


func run() -> void:
	var pairs := []
	var styles := Wardrobe.HAIRS.keys()
	var dresses := Wardrobe.DRESSES.keys()
	for i in dresses.size():
		pairs.append([dresses[i], Wardrobe.DRESSES[dresses[i]].par])
		pairs.append([dresses[i], styles[(i * 5 + 3) % styles.size()]])
	for i in styles.size():
		pairs.append([dresses[(i * 2 + 1) % dresses.size()], styles[i]])
	var actor: Node3D = load("res://scripts/characters/actor.gd").new("Eleonora")
	root.add_child(actor)
	var slowest := 0
	for pair: Array in pairs:
		var tag: String = pair[0] + "+" + pair[1]
		var from := Time.get_ticks_msec()
		actor.wear(pair[0], pair[1])
		slowest = maxi(slowest, Time.get_ticks_msec() - from)
		check(actor.cloth.skeleton != null, tag + ": vestido sem ossos")
		check(actor._portrait != null and actor._portrait.is_inside_tree(), tag + ": sem penteado")
		for i in 12:
			actor.animate(1.4, 1 / 60.0)
		for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
			if mesh.is_visible_in_tree() and mesh.mesh:
				check(mesh.get_active_material(0) is ShaderMaterial, tag + ": sem pintura em " + mesh.name)
		for body: Object in actor.soft_bodies:
			check(body != null, tag + ": corpo macio nulo")
		check(actor.head.global_position.is_finite(), tag + ": pose inválida")
	print("trajes ", pairs.size(), "   mais lento ", slowest, " ms   nós ", actor.find_children("*", "", true, false).size())
	actor.free()

	check(Wardrobe.dress_of({"vestido": 7}) == "costume" and Wardrobe.dress_of({"vestido": "x"}) == "costume", "vestido estranho")
	check(Wardrobe.hair_of({}) == "vale" and Wardrobe.hair_of({"penteado": []}) == "vale", "penteado estranho")

	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.save_path = "user://guarda_roupa.json"
	game.playing = true
	game.resume()
	game.pause_game()
	var button: Button
	for child in game.ui.box.get_children():
		if child is Button and child.text == "Guarda-roupa":
			button = child
	check(button != null, "botão na pausa")
	game.open_wardrobe()
	await physics_frame
	var room: CanvasLayer = game.dressing
	room.wear_dress("corte")
	check(room.hair == "rede", "penteado do par acompanha")
	room.wear_hair("coque")
	room.wear_dress("banquete")
	check(room.hair == "coque", "penteado escolhido fica")
	check(Wardrobe.dress_of(game.state) == "costume", "nada muda antes de vestir")
	room.accept()
	await process_frame
	await process_frame
	check(not is_instance_valid(room), "espelho fechado")
	check(game.body.worn == ["banquete", "coque"], "vestida")
	game.save_game()
	game.restore(game.State.fresh())
	check(game.body.worn == ["costume", "vale"], "novo jogo volta ao azul")
	game.reload_game()
	check(game.body.worn == ["banquete", "coque"], "save lembra a roupa")
	game.open_wardrobe()
	await physics_frame
	game.dressing.wear_dress("luto")
	game.dressing.leave()
	await process_frame
	check(game.body.worn == ["banquete", "coque"], "voltar não troca")
	game.free()
	print("guarda-roupa: ", failures, " falhas")
	quit(1 if failures else 0)
