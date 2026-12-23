extends NavigationRegion3D
## Routines of Winterfell's household. Posts are chosen by priority and time
## away; positions live in the save, so a reload finds everyone in place.

const Watcher = preload("res://scripts/ai/watcher.gd")
## x, z, seconds at work, heading, priority. Separate lanes at the hall tables.
const POSTS := {
	"Sentinela": [[-8, -5, 1.6, -1.57, 1], [8, -5, 2, 1.57, 1], [8, 7, 1, 1.57, 1], [-8, 7, 2, -1.57, 1]],
	"Criada": [[-10, -6.7, 5, 3.14, 1.5], [-5, -12, 4, 3.14, 1], [-6, 1, 5, 3.14, 1]],
	"Roose": [[-1, -17, 9, 0, 2], [-1.45, -13.8, 4, -1.57, 1], [-1.4, -10.6, 5, 0, 1]],
	"Ramsay": [[1.45, -16.7, 5, 0, 1], [1.3, -9, 4, 0, 1.5], [10.7, -7.1, 4, 1.57, 1], [5, 1, 3, 0, 1]],
}
const SPEED := {"Sentinela": 1.9, "Criada": 1.45, "Roose": 0.82, "Ramsay": 1.4}

## Who keeps an eye on her, and whether he leaves his work to go and look.
## Roose only turns his head.
const WATCH := {"Sentinela": true, "Ramsay": true, "Roose": false}
## How far a running step carries on each ground, in metres. Softer steps
## carry less, in proportion.
const CARRIES := {"marmore": 9.0, "pedra": 9.0, "madeira": 10.0, "terra": 6.5, "neve": 7.0, "agua": 9.0, "tapete": 3.5}

var people: Dictionary
var state: Dictionary
var paths := {}
var visits := {}
## Role to what he makes of her.
var senses := {}
var _sought := {}


## Bakes the yard and puts everyone where the save [param w] left them.
func setup(walls: Node3D, cast: Dictionary, w: Dictionary) -> void:
	people = cast
	for role: String in WATCH:
		senses[role] = Watcher.new(WATCH[role])
	var mesh := NavigationMesh.new()
	mesh.agent_radius = 0.5
	mesh.agent_max_climb = 0.25
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.filter_baking_aabb = AABB(Vector3(-16, -1, -21), Vector3(32, 4, 42))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, walls)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	navigation_mesh = mesh
	state = w.get("routines", {})
	w["routines"] = state
	for role: String in POSTS:
		var post: Array = POSTS[role][0]
		if not state.has(role):
			state[role] = {"x": post[0], "z": post[1], "yaw": post[3], "idle": post[2], "at": 0, "goal": 0, "age": [0, 0, 0, 0]}
		var counts := []
		counts.resize(POSTS[role].size())
		counts.fill(0)
		visits[role] = counts
		restore(role)


func restore(role: String) -> void:
	var job: Dictionary = state[role]
	people[role].position = Vector3(job.x, 0, job.z)
	people[role].rotation.y = job.yaw


## Picks the next post: priority times seconds away, with Ramsay drawn to the
## kennels when [param alert] is high.
func choose(role: String, job: Dictionary, alert: int) -> void:
	var best := -1.0
	for i in POSTS[role].size():
		if i == job.at:
			continue
		var score: float = (job.age[i] + 1) * POSTS[role][i][4]
		if alert >= 3 and role == "Ramsay" and i == 2:
			score *= 1.6
		if score > best:
			best = score
			job.goal = i
	job.age[int(job.at)] = 0


## Moves one person along the path. Returns the speed, for the animation.
func walk(role: String, dt: float, alert: int) -> float:
	if senses.has(role) and senses[role].mode != "calmo":
		return _follow(role, dt)
	var person: Node3D = people[role]
	var job: Dictionary = state[role]
	for i in POSTS[role].size():
		job.age[i] += dt
	if job.at == job.goal:
		job.idle -= dt
		var facing: float = POSTS[role][int(job.at)][3]
		job.yaw = lerp_angle(job.yaw, facing, 1 - exp(-dt * 4))
		person.rotation.y = job.yaw
		if job.idle <= 0:
			choose(role, job, alert)
		return 0
	var goal: Array = POSTS[role][int(job.goal)]
	var end := Vector3(goal[0], 0, goal[1])
	if not paths.has(role):
		var map := get_world_3d().navigation_map
		if NavigationServer3D.map_get_iteration_id(map) == 0:
			return 0
		var path := NavigationServer3D.map_get_path(map, person.position, end, true)
		if path.is_empty():
			return 0
		paths[role] = Array(path)
		paths[role].append(end)
	var route: Array = paths[role]
	var speed: float = SPEED[role] * (1 + alert * 0.065 if role in ["Sentinela", "Ramsay"] else 1.0)
	_advance(role, route, speed, dt)
	if route.is_empty():
		paths.erase(role)
		job.at = job.goal
		job.idle = goal[2]
		visits[role][int(job.at)] += 1
	return speed


## Spends this tick's distance along [param route] and faces that way.
func _advance(role: String, route: Array, speed: float, dt: float) -> void:
	var person: Node3D = people[role]
	var job: Dictionary = state[role]
	var budget := speed * dt
	while budget > 0 and not route.is_empty():
		var offset: Vector3 = route.front() - person.position
		offset.y = 0
		var length := offset.length()
		if length < 0.01:
			route.pop_front()
			continue
		var stride := minf(length, budget)
		person.position += offset * (stride / length)
		budget -= stride
		job.yaw = lerp_angle(job.yaw, atan2(offset.x, offset.z), 1 - exp(-dt * 10))
		person.rotation.y = job.yaw
	job.x = person.position.x
	job.z = person.position.z


# --- eyes and ears ----------------------------------------------------------


## Stares at the place that worries him, or goes there and looks around.
func _follow(role: String, dt: float) -> float:
	var sense: Watcher = senses[role]
	var person: Node3D = people[role]
	var job: Dictionary = state[role]
	var to := sense.place - person.position
	to.y = 0
	if sense.mode == "atento":
		paths.erase(role)
		if to.length() > 0.1:
			job.yaw = lerp_angle(job.yaw, atan2(to.x, to.z), 1 - exp(-dt * 5))
			person.rotation.y = job.yaw
		return 0
	if job.at == job.goal:
		# He is leaving his post: when done, it is where he must go back to.
		job.at = (int(job.goal) + 1) % POSTS[role].size()
	if not paths.has(role) or sense.place.distance_to(_sought.get(role, Vector3.INF)) > 1.0:
		paths[role] = Array(NavigationServer3D.map_get_path(get_world_3d().navigation_map, person.position, sense.place, true))
		_sought[role] = sense.place
	var route: Array = paths[role]
	if to.length() < 1.3 or route.is_empty():
		# There: he looks to one side and to the other.
		sense.look -= dt
		job.yaw += 1.5 * cos(sense.look * 1.9) * dt
		person.rotation.y = job.yaw
		if sense.look <= 0:
			paths.erase(role)
		return 0
	var speed: float = SPEED[role] * 1.2
	_advance(role, route, speed, dt)
	return speed


## Forgets her, as when a stage of the story begins.
func calm() -> void:
	for role: String in senses:
		if senses[role].mode == "procura":
			paths.erase(role)
		senses[role].calm()


## A step of hers at [param at], from 0 to 1 in force. Whoever is near turns.
func hear(at: Vector3, ground: String, force: float) -> void:
	for role: String in senses:
		var reach: float = CARRIES[ground] * force
		var distance: float = people[role].position.distance_to(at)
		if distance < reach:
			senses[role].hear(at, 0.17 * force * force * (1.3 - distance / reach))


## The most suspicious of them, or "".
func wariest() -> String:
	var found := ""
	var most := 0.04
	for role: String in senses:
		if senses[role].level > most:
			most = senses[role].level
			found = role
	return found


## Whether [param role] has [param point] in sight. Reach grows with the
## alert and shrinks when she walks softly.
func sees(role: String, point: Vector3, alert: int, quiet: bool, exclude: Array[RID]) -> bool:
	var person: Node3D = people[role]
	var offset := point - person.position
	var distance := offset.length()
	if distance > (6 + alert * 0.45) * (0.73 if quiet else 1.0):
		return false
	if distance > (1.2 if quiet else 2.3) and person.basis.z.dot(offset.normalized()) < 0.48:
		return false
	var ray := PhysicsRayQueryParameters3D.create(person.position + Vector3.UP * 1.4, point + Vector3.UP * 1.3, 1, exclude)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# Return only the nearest direct witness. The maid does not report guests.
## The nearest person who can see [param point], or "".
func witness(point: Vector3, alert: int, quiet: bool, exclude: Array[RID]) -> String:
	var nearest := INF
	var name_seen := ""
	for role: String in WATCH:
		var distance: float = people[role].position.distance_to(point)
		if distance < nearest and sees(role, point, alert, quiet, exclude):
			nearest = distance
			name_seen = role
	return name_seen
