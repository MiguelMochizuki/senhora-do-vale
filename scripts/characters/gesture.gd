extends RefCounted
## How a line is said: one gesture of arms and head for each tone, and the arm
## solver that every pose of the hands goes through.

const MOOD := {"firme": "neutral", "doce": "terna", "frio": "raiva", "irônico": "desconfiada"}
const LENGTH := {"firme": 1.25, "doce": 1.65, "frio": 1.4, "irônico": 1.55}
const UPPER := 0.247
const LOWER := 0.238


# Wrist targets are in actor space (+Z forward, +X her left). The bodice front
# is near z 0.16 and the mantle collar reaches z 0.20 between y 1.28 and 1.34,
# so every target keeps the wrist in front of both. The signet hand is her left.
## Applies the gesture of [param tone] at the actor's place in the phrase.
static func pose(actor: Node3D, tone: String) -> void:
	var t: float = actor.phrase / LENGTH[tone]
	var progress := smoothstep(0.0, 0.36, t) * (1.0 - smoothstep(0.67, 1.0, t))
	var beat := sin(PI * clampf((t - 0.32) / 0.42, 0, 1))
	var tilt := Vector3.ZERO
	match tone:
		"firme":
			# Short downward beat below the brooch, with a deliberate nod.
			reach(actor, 1, Vector3(0.15, 1.20 - 0.05 * beat, 0.31), Vector3(0.1 - 0.3 * beat, -0.2, 0), progress)
			tilt.x = 0.13 * beat
		"doce":
			# Hand flat over the heart, under the collar, leaning toward the listener.
			actor.torso.rotation.x += progress * 0.07
			reach(actor, 1, Vector3(0.06, 1.17, 0.215), Vector3(-1.0, 0.0, 0.3), progress)
			tilt = Vector3(0.07, 0.06, -0.14)
		"frio":
			# Forearms fold across the waist; chin lifts and gaze stays level.
			reach(actor, 0, Vector3(0.06, 1.08, 0.235), Vector3(0.35, 0.3, 0.4), progress)
			reach(actor, 1, Vector3(-0.05, 1.12, 0.27), Vector3(0.35, -0.3, 0.4), progress)
			tilt = Vector3(-0.11, -0.13, 0)
		"irônico":
			# The palm turns up beside the hip, then a late eyebrow lift.
			reach(actor, 1, Vector3(0.24, 1.17 + 0.06 * beat, 0.30), Vector3(0.2, 1.5 * beat, 0.3), progress)
			actor.raise_brow(beat * progress)
			tilt = Vector3(-0.05, 0.13 * beat, 0.13)
	actor.head.rotation += tilt * progress


# Two-bone IK toward an actor-space wrist target, blended over the current pose.
# The elbow is steered down and outward so the forearm never folds into the body.
## Brings hand [param i] to [param target], in the actor's space, blended over
## the current pose by [param weight]. [param elbow_to], if given, is where
## the elbow points; otherwise it avoids the clothes.
static func reach(actor: Node3D, i: int, target: Vector3, wrist: Vector3, weight: float, elbow_to := Vector3.ZERO) -> void:
	if weight <= 0.0:
		return
	var arm: Node3D = actor.arms[i]
	# Shoulders hang from the torso, which hangs from the actor.
	var goal: Vector3 = actor.torso.transform.affine_inverse() * target
	var offset := goal - arm.position
	var length := clampf(offset.length(), 0.05, UPPER + LOWER - 0.0001)
	var along := offset.normalized()
	var flex := acos(clampf((length * length - UPPER * UPPER - LOWER * LOWER) / (2 * UPPER * LOWER), -1, 1))
	var angle := atan2(LOWER * sin(flex), UPPER + LOWER * cos(flex))
	var side := float(i * 2 - 1)
	var pole := Vector3(side * 1.0, -1.0, -0.1)
	if elbow_to:
		pole = Vector3(side * elbow_to.x, elbow_to.y, elbow_to.z)
	var start := -(pole - along * pole.dot(along)).normalized()
	var y := -along
	# The elbow may swing about the shoulder-wrist line: keep the swing that
	# leaves the arm farthest outside the body hull, preferring small swings.
	var basis := Basis()
	var best := INF
	for swing: float in [0.0] if elbow_to else [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2]:
		var away := start.rotated(along, swing * side)
		var candidate := Basis(y.cross(away), y, away).orthonormalized() * Basis(Vector3.RIGHT, angle)
		var elbow: Vector3 = arm.position + candidate * (Vector3.DOWN * UPPER)
		var cost := _inside(actor, arm.position, elbow, goal) + 0.004 * absf(swing)
		if cost < best:
			best = cost
			basis = candidate
	arm.quaternion = arm.quaternion.slerp(basis.get_rotation_quaternion(), weight)
	actor.elbows[i].rotation.x = lerpf(actor.elbows[i].rotation.x, -flex, weight)
	actor.wrists[i].rotation = actor.wrists[i].rotation.lerp(Vector3(wrist.x, side * wrist.y, side * wrist.z), weight)


## How deep an arm (shoulder, elbow, wrist in torso space) sits inside the
## garment hull measured by the actor's cloth, summed over a few samples.
static func _inside(actor: Node3D, shoulder: Vector3, elbow: Vector3, wrist: Vector3) -> float:
	var shape = actor.get("shape")
	if shape == null or not shape.dressed():
		return 0.0
	var depth := 0.0
	for k in 6:
		var t := 0.35 + 0.13 * k
		var p := shoulder.lerp(elbow, t) if t <= 1.0 else elbow.lerp(wrist, t - 1.0)
		var radius := 0.062 if t <= 1.0 else 0.05
		var hull: float = shape.hull_radius(p)
		if hull > 0.0:
			depth += maxf(0.0, hull + radius - Vector2(p.x, p.z).length())
	return depth
