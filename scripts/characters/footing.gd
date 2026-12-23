extends RefCounted
## Keeps planted feet still on the floor: a two-bone solution from hip to sole
## that holds each foot where it landed until its step begins.

const UPPER := 0.38
const LOWER := 0.372
const SOLE := 0.061

var planted := [false, false]
var anchors := [Vector3.ZERO, Vector3.ZERO]
var resting := [Vector3.ZERO, Vector3.ZERO]
var normals := [Vector3.UP, Vector3.UP]
var previous := Vector3.ZERO
var stopped := true


# Anchor in world space through stance. The actor may be parented to a
# CharacterBody or moved by the departure tween, so use measured displacement.
## Plants, lifts and places both feet for a step at [param speed].
func update(actor: Node3D, speed: float, dt: float) -> void:
	if not actor.is_inside_tree() or dt <= 0:
		return
	var shift := actor.global_position - previous
	previous = actor.global_position
	shift.y = 0
	var moving := speed > 0.1 and shift.length() > 0.0001 and shift.length() < 0.5
	var forward := shift.normalized() if moving else actor.global_basis.z.normalized()
	var period := TAU / maxf(0.01, minf(speed * 3.38, 14.6))
	# Shorten stance when the stride would carry the hip past the reachable
	# 0.30 m, so a planted sole never needs to be re-anchored mid-contact.
	var stance := minf(lerpf(0.36, 0.23, actor.sprint), 0.6 / maxf(0.01, speed * period))
	var reach := minf(0.30, speed * period * stance * 0.5)
	var excluded: Array[RID] = []
	if actor.get_parent() is CollisionObject3D:
		excluded.append(actor.get_parent().get_rid())
	for i in 2:
		var hip: Node3D = actor.legs[i]
		var knee: Node3D = actor.knees[i]
		var foot: Node3D = actor.feet[i]
		if actor.in_air:
			planted[i] = false
			continue
		var phase := fposmod(actor.stride / TAU + 0.5 * i, 1.0)
		var center := actor.to_global(Vector3(hip.position.x, 0, 0))
		var target := center
		var lift := 0.0
		var support := moving and phase < stance
		if support:
			if not planted[i]:
				actor.footfall(clampf(speed / 6.0, 0.15, 1.0))
			if not planted[i] or stopped or center.distance_to(anchors[i]) > 0.36:
				anchors[i] = center + forward * reach * (1 - 2 * phase / stance)
			target = anchors[i]
		elif moving:
			var t := (phase - stance) / (1 - stance)
			target += forward * lerpf(-reach, reach, smoothstep(0, 1, t))
			lift = sin(t * PI) * lerpf(0.115, 0.23, actor.sprint)
		elif not stopped:
			resting[i] = actor.to_local(foot.global_position)
			resting[i].y = 0
		if not moving:
			resting[i] = resting[i].lerp(Vector3(hip.position.x, 0, 0), 1 - exp(-dt * 24)) if resting[i] != Vector3.ZERO else Vector3(hip.position.x, 0, 0)
			target = actor.to_global(resting[i])
		planted[i] = support
		var ray := PhysicsRayQueryParameters3D.create(target + Vector3.UP * 0.28, target - Vector3.UP * 0.32, 1, excluded)
		var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
		var normal := Vector3.UP
		if hit and hit.normal.y > 0.63:
			target = hit.position
			normal = hit.normal
		normals[i] = normal
		var local_normal := (actor.global_basis.inverse() * normal).normalized()
		var goal := actor.to_local(target) + local_normal * SOLE + Vector3.UP * lift
		var horizontal := Vector2(goal.x - hip.position.x, goal.z - hip.position.z).length()
		var available := sqrt(maxf(0.001, pow(UPPER + LOWER - 0.001, 2) - horizontal * horizontal))
		hip.position.y = minf(hip.position.y, goal.y + available)
		var offset := goal - hip.position
		var length := clampf(offset.length(), 0.05, UPPER + LOWER - 0.0001)
		var flex := acos(clampf((length * length - UPPER * UPPER - LOWER * LOWER) / (2 * UPPER * LOWER), -1, 1))
		var angle := atan2(LOWER * sin(flex), UPPER + LOWER * cos(flex))
		hip.basis = Basis(Quaternion(Vector3.DOWN, offset.normalized())) * Basis(Vector3.RIGHT, -angle)
		knee.rotation.x = flex
		foot.basis = (hip.basis * knee.basis).inverse() * Basis(Quaternion(Vector3.UP, local_normal)) * Basis(Vector3.RIGHT, lift * 0.72)
	stopped = not moving
