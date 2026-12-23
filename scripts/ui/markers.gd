extends Control
## Circles over whatever she can use. From afar, a small ring; within reach,
## it opens into the key and the name of what it does. Missions only say where
## (marks in mission.gd); this file knows how it looks.

const Controls = preload("res://scripts/core/controls.gd")
## Metres at which a ring starts to show and is fully there.
const FAR := 9.0
const CLEAR := 7.0
const GOLD := Color("eac98b")
const NIGHT := Color("0a1b2e")
const IVORY := Color("fff6e5")
const SIZE := 20

var font: Font
## The player may prefer the picture clean.
var wanted := true
## Label to {at: on screen, fade: how visible, open: how open, text: shown}.
var _rings := {}
var _clock := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## One tick. [param marks] and [param near] come from the mission; [param body]
## is hers and [param camera] sees the scene.
func follow(marks: Array, near: String, body: CollisionObject3D, camera: Camera3D, dt: float) -> void:
	_clock += dt
	var here := {}
	for mark: Dictionary in marks if wanted else []:
		here[mark.label] = true
		if not _rings.has(mark.label):
			_rings[mark.label] = {"at": Vector2.ZERO, "fade": 0.0, "open": 0.0, "text": ""}
		var ring: Dictionary = _rings[mark.label]
		var point: Vector3 = mark.at + Vector3.UP * mark.lift
		var gap: Vector3 = (mark.at - body.global_position) * Vector3(1, 0, 1)
		var shown := clampf((FAR - gap.length()) / (FAR - CLEAR), 0, 1)
		if mark.label == near:
			shown = 1.0
		# A ring between her and the camera would sit on her back.
		var nearer: bool = mark.label != near and _depth(point, camera) < _depth(body.global_position, camera) - 0.3
		if shown > 0 and (nearer or camera.is_position_behind(point) or _hidden(point, body, camera)):
			shown = 0.0
		if not camera.is_position_behind(point):
			ring.at = camera.unproject_position(point)
		ring.text = mark.text
		ring.fade = move_toward(ring.fade, shown, dt * 4)
		ring.open = move_toward(ring.open, 1.0 if mark.label == near else 0.0, dt * 6)
	for label: String in _rings.keys():
		if not here.has(label):
			_rings.erase(label)
	queue_redraw()


func _depth(point: Vector3, camera: Camera3D) -> float:
	return -camera.to_local(point).z


## Whether a wall stands before [param point]. What is right at it, such as
## the person it belongs to, does not count.
func _hidden(point: Vector3, body: CollisionObject3D, camera: Camera3D) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1, [body.get_rid()])
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
	return not hit.is_empty() and point.distance_to(hit.position) > 1.0


func _draw() -> void:
	for ring: Dictionary in _rings.values():
		if ring.fade > 0:
			_circle(ring)


## A ring that breathes, or the badge with the key and the name beside it.
func _circle(ring: Dictionary) -> void:
	var fade: float = ring.fade
	var open := ease(ring.open, 0.4)
	var at: Vector2 = ring.at
	var key := Controls.text("{interact}")
	var half := maxf(17.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x / 2 + 9)
	if open < 0.05:
		var beat := 0.5 + 0.5 * sin(_clock * 2.6)
		draw_circle(at, 8.5 + beat * 2.5, Color(GOLD, fade * (0.42 - beat * 0.22)), false, 1.5, true)
		draw_circle(at, 6.5, Color(NIGHT, fade * 0.6), true, -1, true)
		draw_circle(at, 6.5, Color(GOLD, fade * 0.95), false, 2, true)
		draw_circle(at, 2, Color(IVORY, fade), true, -1, true)
		return
	var high := lerpf(6.5, 17, open)
	var badge := StyleBoxFlat.new()
	badge.bg_color = Color(NIGHT, fade * 0.92)
	badge.border_color = Color(GOLD, fade)
	badge.set_border_width_all(2)
	badge.set_corner_radius_all(ceili(high))
	badge.corner_detail = 12
	var wide := lerpf(6.5, half, open)
	draw_style_box(badge, Rect2(at - Vector2(wide, high), Vector2(wide, high) * 2))
	var level := at.y + SIZE * 0.34
	var ink := fade * open
	draw_string(font, Vector2(at.x - half, level), key, HORIZONTAL_ALIGNMENT_CENTER, half * 2, SIZE, Color(IVORY, ink))
	var side := Vector2(at.x + half + 10, level)
	draw_string_outline(font, side, ring.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, 6, Color(NIGHT, ink * 0.9))
	draw_string(font, side, ring.text, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color(IVORY, ink))
