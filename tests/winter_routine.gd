extends SceneTree
## Winterfell's household over accelerated time: nobody gets stuck.


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var castle := preload("res://scripts/missions/winterfell/winter_castle.gd").new()
	root.add_child(castle)
	var house := preload("res://scripts/ai/winter_house.gd").new()
	root.add_child(house)
	var cast := {}
	for role: String in house.POSTS:
		cast[role] = Node3D.new()
		root.add_child(cast[role])
	house.setup(castle.walls, cast, {})
	var map := house.get_world_3d().navigation_map
	var active := false
	for i in 180:
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and not NavigationServer3D.map_get_path(map, Vector3(-8, 0, -5), Vector3(8, 0, -5), true).is_empty():
			active = true
			break
	if not active:
		printerr("O mapa de navegação não sincronizou")
		quit(1)
		return
	var sites := [Vector3(11, 0, -6), Vector3(-11, 0, -6), Vector3(-11, 0, 8), Vector3(11, 0, 8)]
	var failures := 0
	for alert: int in [0, 4]:
		var watched := [0, 0, 0, 0]
		var clear := [0, 0, 0, 0]
		var window := [0, 0, 0, 0]
		for tick in 4500:
			for role: String in house.POSTS:
				house.walk(role, 0.1, alert)
			for i in sites.size():
				if house.witness(sites[i], alert, false, []):
					watched[i] += 1
					clear[i] = 0
				else:
					clear[i] += 1
					window[i] = maxi(window[i], clear[i])
		print("Olhos ", alert, " | exposição e maior janela em décimos ", watched, " ", window, " visitas ", house.visits)
		for i in sites.size():
			if watched[i] == 0 or window[i] < 30:
				failures += 1
		for role: String in house.POSTS:
			if house.visits[role].min() < 3:
				failures += 1
			house.visits[role].fill(0)
	print("Rondas de Winterfell | falhas ", failures)
	quit(int(failures > 0))
