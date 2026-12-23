extends SceneTree
## Accelerated simulation of the Eyrie household with a fixed step.
## Run with --headless --script tests/routine_test.gd

const STEP := 0.1

var failures := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr(context)


func run() -> void:
	var game: Node = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var house: Node3D = game.eyrie.household
	# The region joins the map one synchronization after the map itself; the
	# simulation below never yields a frame, so wait for a real path first.
	var map: RID = house.get_world_3d().navigation_map
	for frame in 60:
		await physics_frame
		if NavigationServer3D.map_get_path(map, Vector3(2, 0, 14.4), Vector3(-1.6, 0, -13.6), true).size() > 1:
			break
	check(house.people.size() == 3 and house.gatekeeper != null, "Moradores")
	var region: NavigationRegion3D = house.region
	check(region.navigation_mesh.get_polygon_count() > 0, "Malha de navegação")
	# Park her out of every route so courtesy pauses do not hide a deadlock.
	game.body.position = Vector3(10.5, 0, -14.5)
	var still := {}
	var last := {}
	var walking_time := {}
	var absent := 0.0
	var present := 0.0
	for tick in int(900.0 / STEP):
		for person in house.people:
			person.step(STEP, false)
			var id: String = person.name
			if person.mode != "parado":
				walking_time[id] = walking_time.get(id, 0.0) + STEP
				var moved: float = person.global_position.distance_to(last.get(id, person.global_position))
				still[id] = still.get(id, 0.0) + STEP if moved < 0.001 else 0.0
				check(still[id] < 3.0, "Preso " + id + " " + str(person.global_position))
				if still[id] >= 3.0:
					still[id] = -1e9
				check(walking_time[id] < 60.0, "Trajeto impossível " + id)
			else:
				walking_time[id] = 0.0
				still[id] = 0.0
			last[id] = person.global_position
			check(absf(person.global_position.y) < 0.3, "Fora do piso " + id)
		if house.gatekeeper.at_post("portao"):
			present += STEP
		else:
			absent += STEP
	for person in house.people:
		for stop in person.visits:
			check(person.visits[stop] >= 3, "Rotina incompleta %s %s %d" % [person.name, stop, person.visits[stop]])
		print(person.name, " ", person.visits)
	check(present > 120 and absent > 120, "Troca da guarda presente %.0f ausente %.0f" % [present, absent])
	# Knowledge is local: the gate guard sees her in front, not behind the wall.
	var guard: Node3D = house.gatekeeper
	var hidden: Array[RID] = [game.body.get_rid()]
	guard.global_position = Vector3(2.0, 0, 14.4)
	guard.rotation.y = -PI / 2
	check(guard.sees(Vector3(0, 0, 14), hidden), "Vê à frente")
	check(not guard.sees(Vector3(5, 0, 14), hidden), "Não vê às costas")
	check(not guard.sees(Vector3(-6, 0, 2), hidden), "Não vê através da parede")
	guard.memory.clear()
	guard.observe("Eleonora", Vector3(0, 0, 14), hidden)
	var other: Node3D = house.people[1]
	check(guard.memory.size() == 1 and other.memory.is_empty(), "Memória local")
	# World lines (book F.1): said when she passes close and in sight, never twice.
	game.body.position = Vector3(0.6, 0, 14.3)
	check(house.bark(game.body) == "F.1-001", "Fala do guarda")
	check(house.bark(game.body) == "", "Fala repetida")
	# Waiting at the gate always ends with the post unwatched.
	guard.mode = "parado"
	guard.current = 0
	guard.waiting = 16.0
	game.body.position = Vector3(0, 0, 14)
	var waited: float = house.wait_for_shift(game.body)
	check(not house.gate_watched(game.body) and waited > 0 and waited < 240, "Troca da guarda %.1f s" % waited)
	print("Rotinas | presente %.0f s, ausente %.0f s, espera %.1f s, falhas %d" % [present, absent, waited, failures])
	quit(int(failures > 0))
