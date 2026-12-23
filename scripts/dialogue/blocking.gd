extends RefCounted
## Blocking, in the theatre's sense: people walk, sit, rise and take things
## during a scene, and are back in their places when it is over. A mission says
## who does what; how the body does it belongs to actor.gd and acting.gd.
##
## Eleonora moves inside her body node, so the save never sees it.

const PACE := 1.15
const SITTING := 0.9
## No scene walks anybody this far, in metres.
const ELSEWHERE := 8.0

## Where each of them was before the scene, and what they were doing.
var _homes := {}
var _moves := {}
## Where whoever is moving will end: [place, heading].
var _goals := {}


## Stands [param actor] somewhere at once.
func place(actor: Node3D, spot: Vector3, heading: float) -> void:
	_remember(actor)
	_stop(actor)
	actor.global_position = spot
	actor.global_rotation.y = heading


## Somebody already put in a new place walks there from [param before]. The
## new place is theirs: the end of the scene does not undo it.
func arrive_from(actor: Node3D, before: Transform3D) -> void:
	var spot := actor.global_position
	var heading := actor.global_rotation.y
	if before.origin.distance_to(spot) < 0.05 or before.origin.distance_to(spot) > 6.0:
		return
	actor.global_transform = before
	_stride(actor, [spot], heading)


## The place and the heading [param actor] has or is going to.
func goal(actor: Node3D) -> Array:
	return _goals.get(actor, [actor.global_position, actor.global_rotation.y])


## Walks [param actor] through [param path], then turns to [param heading].
## Returns how long it takes.
func walk(actor: Node3D, path: Array, heading: float) -> float:
	_remember(actor)
	return _stride(actor, path, heading)


## The walk itself, stretch by stretch, and the turn at its end.
func _stride(actor: Node3D, path: Array, heading: float) -> float:
	var way := _begin(actor)
	_goals[actor] = [path.back(), heading]
	var total := 0.0
	var from := actor.global_position
	for spot: Vector3 in path:
		var stretch := spot - from
		var seconds := maxf(0.35, stretch.length() / PACE)
		var facing := atan2(stretch.x, stretch.z)
		way.tween_callback(func() -> void: actor.stroll = stretch.length() / seconds)
		way.tween_property(actor, "global_position", spot, seconds)
		way.parallel().tween_method(_face.bind(actor), facing, facing, minf(0.4, seconds))
		total += seconds
		from = spot
	way.tween_callback(func() -> void: actor.stroll = 0.0)
	way.tween_method(_face.bind(actor), heading, heading, 0.5)
	way.tween_callback(func() -> void:
		actor.global_rotation.y = heading
		_goals.erase(actor))
	return total + 0.5


## Sits on a seat at [param spot], from wherever the last movement ended.
func sit(actor: Node3D, spot: Vector3, heading: float, at_once: bool = false) -> void:
	_remember(actor)
	actor.resting = true
	if at_once:
		_stop(actor)
		actor.sat = 1.0
		actor.global_position = spot + Vector3.DOWN * actor.SEAT
		actor.global_rotation.y = heading
		return
	actor.sat_time = SITTING
	var way := _begin(actor).set_parallel()
	way.tween_property(actor, "global_position", spot + Vector3.DOWN * actor.SEAT, SITTING)
	way.tween_method(_face.bind(actor), heading, heading, 0.3)
	_goals[actor] = [spot + Vector3.DOWN * actor.SEAT, heading]


## Rises from a seat to [param spot], beside or in front of it.
func rise(actor: Node3D, spot: Vector3, path: Array = [], heading: float = NAN) -> void:
	_remember(actor)
	if not actor.resting:
		if path:
			walk(actor, path, heading)
		return
	actor.resting = false
	actor.sat_time = SITTING
	var way := _begin(actor)
	way.tween_property(actor, "global_position", spot, SITTING)
	if path:
		way.tween_callback(func() -> void: walk(actor, path, heading))


## Everybody goes back to where the scene found them, except whoever the
## mission has meanwhile taken to another place.
func strike() -> void:
	for actor: Variant in _homes:
		if not is_instance_valid(actor):
			continue
		_stop(actor)
		actor.acting.ask("")
		if actor.global_position.distance_to(_homes[actor][0].origin) > ELSEWHERE:
			continue
		actor.global_transform = _homes[actor][0]
		actor.resting = _homes[actor][1]
		actor.sat = float(actor.resting)
		actor.sat_time = 0.0
	_homes.clear()
	_moves.clear()
	_goals.clear()


func _remember(actor: Node3D) -> void:
	if not _homes.has(actor):
		_homes[actor] = [actor.global_transform, actor.resting]


func _stop(actor: Node3D) -> void:
	if _moves.has(actor) and _moves[actor]:
		(_moves[actor] as Tween).kill()
	_goals.erase(actor)
	actor.stroll = 0.0


func _begin(actor: Node3D) -> Tween:
	_stop(actor)
	_moves[actor] = actor.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _moves[actor]


## Turns towards [param heading] a little on every tick.
func _face(heading: float, actor: Node3D) -> void:
	actor.global_rotation.y = lerp_angle(actor.global_rotation.y, heading, 0.16)
