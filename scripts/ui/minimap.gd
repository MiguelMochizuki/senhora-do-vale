extends Control
## A small round map in the corner: the walls around her, what she can use and
## the north. It turns with the camera, so up is always ahead. It reads the
## colliders of the scene, so no mission has to draw a map of its own.

const RADIUS := 74.0
const MARGIN := 26.0
## Pixels per metre, and how far it sees.
const SCALE := 3.6
const RANGE := RADIUS / SCALE
## Seconds between two looks at the walls.
const PAUSE := 0.2
const GOLD := Color("eac98b")
const NIGHT := Color("0a1b2e")
const IVORY := Color("fff6e5")

var font: Font
## The player may prefer the picture clean.
var wanted := true
## Footprints of the walls, in metres of the world.
var walls: Array[PackedVector2Array] = []
var _dots: Array[Vector2] = []
var _here := Vector2.ZERO
var _yaw := 0.0
var _heading := 0.0
var _rest := 0.0
var _disc := PackedVector2Array()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for i in 40:
		_disc.append(Vector2.from_angle(TAU * i / 40) * RADIUS)


## One tick. [param marks] come from the mission, [param body] is hers,
## [param heading] is where she faces and [param yaw] where the camera does.
func follow(marks: Array, body: CollisionObject3D, heading: float, yaw: float, dt: float) -> void:
	_rest -= dt
	if not wanted:
		walls.clear()
		queue_redraw()
		return
	_here = Vector2(body.global_position.x, body.global_position.z)
	_yaw = yaw
	_heading = heading
	_dots.clear()
	for mark: Dictionary in marks:
		_dots.append(Vector2(mark.at.x, mark.at.z))
	if _rest <= 0:
		_rest = PAUSE
		_survey(body)
	queue_redraw()


## Finds the walls around her that cross the height of her waist.
func _survey(body: CollisionObject3D) -> void:
	walls.clear()
	var slice := BoxShape3D.new()
	slice.size = Vector3(RANGE * 2, 0.5, RANGE * 2)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = slice
	query.transform.origin = body.global_position + Vector3.UP * 0.95
	query.exclude = [body.get_rid()]
	for hit: Dictionary in body.get_world_3d().direct_space_state.intersect_shape(query, 128):
		var solid := hit.collider as StaticBody3D
		if solid == null:
			continue
		var owner_node := solid.shape_owner_get_owner(solid.shape_find_owner(hit.shape)) as CollisionShape3D
		if owner_node:
			var print_of := _footprint(owner_node)
			if print_of.size() > 2:
				walls.append(print_of)


## The outline of a wall seen from above; empty for the ground itself.
func _footprint(node: CollisionShape3D) -> PackedVector2Array:
	var points := PackedVector2Array()
	if node.shape is BoxShape3D:
		var half: Vector3 = (node.shape as BoxShape3D).size / 2
		for x in [-half.x, half.x]:
			for y in [-half.y, half.y]:
				for z in [-half.z, half.z]:
					var corner: Vector3 = node.global_transform * Vector3(x, y, z)
					points.append(Vector2(corner.x, corner.z))
		return Geometry2D.convex_hull(points)
	if node.shape is CylinderShape3D:
		var centre := node.global_position
		for i in 10:
			points.append(Vector2(centre.x, centre.z) + Vector2.from_angle(TAU * i / 10) * (node.shape as CylinderShape3D).radius)
	return points


## A place of the world on the map, in pixels from its middle.
func place(at: Vector2) -> Vector2:
	return (at - _here).rotated(_yaw) * SCALE


func _draw() -> void:
	if not wanted:
		return
	var middle := size - Vector2.ONE * (RADIUS + MARGIN)
	draw_set_transform(middle)
	draw_circle(Vector2.ZERO, RADIUS, Color(NIGHT, 0.62), true, -1, true)
	for wall in walls:
		var seen := PackedVector2Array()
		for point in wall:
			seen.append(place(point))
		for piece in Geometry2D.intersect_polygons(seen, _disc):
			if piece.size() > 2:
				draw_colored_polygon(piece, Color(IVORY, 0.42))
	for dot in _dots:
		var at := place(dot)
		var far := at.length() > RADIUS - 8
		draw_circle(at.limit_length(RADIUS - 8), 3.0 if far else 4.5, Color(GOLD, 0.7 if far else 1.0), true, -1, true)
	draw_circle(Vector2.ZERO, RADIUS, GOLD, false, 2, true)
	var north := Vector2.UP.rotated(_yaw) * RADIUS
	draw_circle(north, 10, NIGHT, true, -1, true)
	draw_circle(north, 10, GOLD, false, 1.5, true)
	draw_string(font, north + Vector2(-10, 5), "N", HORIZONTAL_ALIGNMENT_CENTER, 20, 14, IVORY)
	var ahead := Vector2(sin(_heading), cos(_heading)).rotated(_yaw)
	var side := ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([ahead * 9, side * 5.5 - ahead * 6, -ahead * 2.5, -side * 5.5 - ahead * 6]), IVORY)
	draw_set_transform(Vector2.ZERO)
