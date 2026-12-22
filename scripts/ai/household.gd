extends Node3D
## Guards and servants of the Eyrie. Bakes a navigation mesh from the hall's
## static colliders and drives the routines in data/characters.

const Routine = preload("res://scripts/ai/routine.gd")
const DATA := "res://data/characters/eyrie_routines.json"

var people: Array[Node3D] = []
var region := NavigationRegion3D.new()
var gatekeeper: Node3D
## World lines (book F.1) already heard this session. None repeats.
var spoken: Array[String] = []
var barks := {}


## Bakes the walkable floor of [param hall] and brings everyone in. They give
## way to [param courtesy], the player's body.
func setup(hall: Node3D, courtesy: Node3D) -> void:
	add_child(region)
	var mesh := NavigationMesh.new()
	mesh.agent_radius = 0.5
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.filter_baking_aabb = AABB(Vector3(-12, -1, -16), Vector3(24, 4, 32))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, hall)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	for entry: Dictionary in data.people:
		var person := Routine.new(entry.id, entry.role, entry.stops)
		person.courtesy = courtesy
		add_child(person)
		people.append(person)
		barks[person] = entry.get("bark", "")
		if entry.get("watches", "") == "portao":
			gatekeeper = person


## Everyone lives a tick; guards remember seeing her.
func step(delta: float, player: CollisionObject3D) -> void:
	var hidden: Array[RID] = [player.get_rid()]
	for person in people:
		person.step(delta)
		if person.actor.name == "Guarda":
			person.observe("Eleonora", player.global_position, hidden)


## A line of the book, said aloud when she passes close and in sight.
## Returns its identifier, or "" when nobody has anything new to say.
func bark(player: CollisionObject3D) -> String:
	var hidden: Array[RID] = [player.get_rid()]
	for person in people:
		var line: String = barks[person]
		if line == "" or line in spoken:
			continue
		if person.global_position.distance_to(player.global_position) < 2.6 and person.sees(player.global_position, hidden):
			spoken.append(line)
			return line
	return ""


## True while the gate guard is at his post or has her in sight.
func gate_watched(player: CollisionObject3D) -> bool:
	if not gatekeeper:
		return false
	var hidden: Array[RID] = [player.get_rid()]
	return gatekeeper.at_post("portao") or gatekeeper.sees(player.global_position, hidden)


## Lets the household live on until the gate is unwatched. Never a dead end:
## the gate stop is always left once its dwell ends. Returns simulated seconds.
func wait_for_shift(player: CollisionObject3D, limit: float = 240.0) -> float:
	var waited := 0.0
	while gate_watched(player) and waited < limit:
		for person in people:
			person.step(0.1, false)
		waited += 0.1
	return waited
