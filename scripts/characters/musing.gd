extends RefCounted
## Thirty quiet gestures: people who think, remember and hesitate while they
## talk. Each one goes from a first pose to a second, once or back and forth,
## so that nobody holds still like a statue.

const Delivery = preload("res://scripts/characters/gesture.gd")

## "lead" is the hand that person uses, "other" the opposite one: where the
## wrist starts and ends, how the hand turns at each, and perhaps the elbow.
## "head" and "torso" are rotations at each end. X points to the hand's own
## side, and the head turns (y) and tilts (z) towards the lead hand.
## "sway" is the pace of going back and forth; without it, it happens once.
const POSES := {
	# Hand in the air, shaping the thought.
	"pondera": {"lead": [Vector3(0.18, 1.07, 0.33), Vector3(0.21, 1.14, 0.34), Vector3(0.1, 1.1, 0.2), Vector3(0.0, 1.3, 0.3)], "head": [Vector3(0.08, -0.06, 0.05), Vector3(0.0, 0.05, 0.10)], "sway": 1.1},
	"procura": {"lead": [Vector3(0.15, 1.12, 0.33), Vector3(0.24, 1.16, 0.31), Vector3(0.1, 0.7, 0.1), Vector3(0.0, 1.2, 0.4)], "head": [Vector3(-0.03, 0.22, 0.04), Vector3(-0.06, -0.14, 0.03)], "sway": 1.5},
	"traca": {"lead": [Vector3(0.02, 1.12, 0.34), Vector3(0.28, 1.12, 0.33), Vector3(-0.2, 0.2, 0.0), Vector3(-0.1, 0.0, 0.2)], "head": [Vector3(0.07, -0.08, 0), Vector3(0.04, 0.12, 0.03)]},
	"duvida": {"lead": [Vector3(0.19, 1.05, 0.31), Vector3(0.24, 1.11, 0.31), Vector3(0.0, 0.3, 0.0), Vector3(0.2, 1.45, 0.4)], "head": [Vector3(0.02, 0, 0.02), Vector3(-0.02, -0.08, 0.17)], "torso": [Vector3.ZERO, Vector3(-0.03, 0, 0.02)]},
	"hesita": {"lead": [Vector3(0.14, 1.10, 0.33), Vector3(0.12, 1.02, 0.28), Vector3(0.0, 0.9, 0.2), Vector3(0.1, 0.4, 0.2)], "head": [Vector3(-0.03, 0.03, 0), Vector3(0.20, -0.10, 0.03)]},
	"convida": {"lead": [Vector3(0.16, 1.03, 0.30), Vector3(0.20, 1.07, 0.42), Vector3(0.0, 0.9, 0.1), Vector3(0.0, 1.35, 0.2)], "head": [Vector3(0.05, 0, 0.02), Vector3(0.02, 0.04, 0.09)], "torso": [Vector3.ZERO, Vector3(0.05, 0, 0)]},
	"acalma": {"lead": [Vector3(0.15, 1.12, 0.36), Vector3(0.16, 1.03, 0.37), Vector3(-0.3, 0.0, 0.0), Vector3(-0.15, 0.0, 0.0)], "head": [Vector3(0.02, 0, 0.04), Vector3(0.08, 0, 0.06)], "sway": 1.3},
	"recolhe": {"lead": [Vector3(0.18, 1.10, 0.41), Vector3(0.06, 1.15, 0.225), Vector3(0.0, 1.1, 0.1), Vector3(-0.9, 0.0, 0.3)], "head": [Vector3(0.0, 0.03, 0), Vector3(0.15, -0.09, 0.03)], "torso": [Vector3(0.05, 0, 0), Vector3(-0.01, 0, 0)]},
	# Two hands.
	"pesa": {"lead": [Vector3(0.22, 1.13, 0.31), Vector3(0.22, 1.05, 0.31), Vector3(0.1, 1.35, 0.2), Vector3(0.1, 1.35, 0.2)],
		"other": [Vector3(0.22, 1.05, 0.31), Vector3(0.22, 1.13, 0.31), Vector3(0.1, 1.35, 0.2), Vector3(0.1, 1.35, 0.2)], "head": [Vector3(0.05, 0.08, 0.07), Vector3(0.05, -0.08, -0.07)], "sway": 1.7},
	"abre": {"lead": [Vector3(0.05, 1.08, 0.31), Vector3(0.25, 1.09, 0.31), Vector3(0.1, 0.4, 0.2), Vector3(0.15, 1.3, 0.3)],
		"other": [Vector3(0.05, 1.08, 0.31), Vector3(0.25, 1.09, 0.31), Vector3(0.1, 0.4, 0.2), Vector3(0.15, 1.3, 0.3)], "head": [Vector3(0.10, 0, 0), Vector3(-0.04, 0, 0.06)]},
	"une": {"lead": [Vector3(0.20, 1.10, 0.31), Vector3(0.05, 1.08, 0.31), Vector3(0.1, 0.5, 0.2), Vector3(0.0, 0.3, 0.3)],
		"other": [Vector3(0.20, 1.10, 0.31), Vector3(0.05, 1.08, 0.31), Vector3(0.1, 0.5, 0.2), Vector3(0.0, 0.3, 0.3)], "head": [Vector3(0.0, 0, 0), Vector3(0.10, 0, 0.05)]},
	"anel": {"lead": [Vector3(0.045, 1.02, 0.275), Vector3(0.030, 1.03, 0.285), Vector3(0.0, 0.1, 0.4), Vector3(0.1, 0.4, 0.5)],
		"other": [Vector3(0.035, 1.00, 0.265), Vector3(0.035, 1.00, 0.265), Vector3(0.1, 0.3, 0.5), Vector3(0.1, 0.3, 0.5)], "head": [Vector3(0.21, -0.05, 0.02), Vector3(0.17, 0.04, 0.05)], "sway": 2.1},
	"pulso": {"lead": [Vector3(0.0, 1.00, 0.275), Vector3(-0.01, 1.01, 0.275), Vector3(-0.1, 0.0, 0.3), Vector3(-0.1, 0.1, 0.3)],
		"other": [Vector3(0.05, 0.96, 0.25), Vector3(0.05, 0.96, 0.25), Vector3(0.0, 0.1, 0.4), Vector3(0.0, 0.1, 0.4)], "head": [Vector3(0.05, 0.14, 0.03), Vector3(0.03, 0.05, 0.06)], "sway": 0.8},
	"abraca": {"lead": [Vector3(-0.02, 1.12, 0.265), Vector3(-0.03, 1.14, 0.265), Vector3(-0.2, 0.2, 0.1), Vector3(0, 0.2, 0.1)],
		"other": [Vector3(-0.02, 1.05, 0.225), Vector3(-0.02, 1.06, 0.225), Vector3(-0.2, 0.2, 0.1), Vector3(0, 0.2, 0.1)], "head": [Vector3(0.17, 0.12, 0.08), Vector3(0.12, 0.18, 0.10)], "torso": [Vector3(0.05, 0, 0), Vector3(0.03, 0, 0)], "sway": 0.9},
	"firme": {"lead": [Vector3(0.035, 1.00, 0.275), Vector3(0.035, 1.02, 0.28), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)],
		"other": [Vector3(0.035, 1.00, 0.265), Vector3(0.035, 1.02, 0.27), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)], "head": [Vector3(0.04, 0, 0), Vector3(-0.09, 0, 0)], "torso": [Vector3.ZERO, Vector3(-0.04, 0, 0)]},
	"escuta": {"lead": [Vector3(0.035, 0.99, 0.275), Vector3(0.035, 1.00, 0.275), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)],
		"other": [Vector3(0.035, 0.99, 0.265), Vector3(0.035, 1.00, 0.265), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)], "head": [Vector3(0.03, -0.05, 0.10), Vector3(0.08, -0.03, 0.15)], "torso": [Vector3(0.04, 0, 0), Vector3(0.07, 0, 0)], "sway": 0.8},
	# Hand to herself.
	"colar": {"lead": [Vector3(0.04, 1.215, 0.235), Vector3(0.02, 1.205, 0.245), Vector3(-0.5, 0.2, 0.2), Vector3(-0.6, 0.0, 0.2)], "head": [Vector3(0.12, -0.10, 0.03), Vector3(0.05, -0.16, 0.08)], "sway": 1.2},
	"guarda": {"lead": [Vector3(0.05, 1.16, 0.225), Vector3(0.05, 1.17, 0.220), Vector3(-1.0, 0.0, 0.3), Vector3(-1.0, 0.0, 0.3)],
		"other": [Vector3(-0.03, 1.12, 0.260), Vector3(-0.03, 1.13, 0.255), Vector3(-0.8, 0.0, 0.2), Vector3(-0.8, 0.0, 0.2)], "head": [Vector3(0.18, 0, 0.05), Vector3(0.12, 0.04, 0.10)], "torso": [Vector3(0.04, 0, 0), Vector3(0.02, 0, 0)], "sway": 0.8},
	"lembra": {"lead": [Vector3(0.05, 1.10, 0.25), Vector3(0.05, 1.16, 0.225), Vector3(-0.2, 0.2, 0.3), Vector3(-0.9, 0.0, 0.3)], "head": [Vector3(0.10, 0.05, 0), Vector3(-0.13, 0.30, 0.06)]},
	"apoia": {"lead": [Vector3(0.10, 1.30, 0.235), Vector3(0.10, 1.31, 0.230), Vector3(-0.1, 0.5, 0.1), Vector3(-0.1, 0.5, 0.1), Vector3(0.6, -1.0, 0.3)],
		"other": [Vector3(-0.09, 1.04, 0.245), Vector3(-0.09, 1.05, 0.245), Vector3(0, 0.2, 0.1), Vector3(0, 0.2, 0.1)], "head": [Vector3(0.06, 0.05, 0.13), Vector3(0.03, 0.12, 0.16)], "sway": 0.7},
	"tempora": {"lead": [Vector3(0.205, 1.30, 0.20), Vector3(0.200, 1.31, 0.20), Vector3(0.1, 0.3, -0.1), Vector3(0.0, 0.3, -0.1), Vector3(0.35, -1.0, 0.25)], "head": [Vector3(0.16, 0, 0.07), Vector3(0.20, 0, 0.09)], "sway": 1.0},
	"mecha": {"lead": [Vector3(0.205, 1.31, 0.19), Vector3(0.215, 1.20, 0.23), Vector3(0.1, 0.3, -0.1), Vector3(0.1, 0.4, 0.0), Vector3(0.35, -1.0, 0.25)], "head": [Vector3(0.10, -0.10, 0.09), Vector3(0.05, -0.16, 0.04)]},
	"cora": {"lead": [Vector3(0.09, 1.25, 0.240), Vector3(0.10, 1.26, 0.235), Vector3(-0.3, 0.4, 0.2), Vector3(-0.3, 0.4, 0.2), Vector3(0.6, -1.0, 0.3)], "head": [Vector3(0.12, -0.12, -0.04), Vector3(0.21, -0.27, -0.05)]},
	# The body alone.
	"sonha": {"lead": [Vector3(0.04, 1.00, 0.27), Vector3(0.04, 1.01, 0.27), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)],
		"other": [Vector3(0.04, 1.00, 0.26), Vector3(0.04, 1.01, 0.26), Vector3(0.1, 0.2, 0.5), Vector3(0.1, 0.2, 0.5)], "head": [Vector3(-0.09, 0.16, 0.05), Vector3(-0.16, 0.24, 0.09)], "torso": [Vector3.ZERO, Vector3(-0.03, 0.03, 0)], "sway": 0.6},
	"suspira": {"head": [Vector3(-0.10, 0, 0), Vector3(0.17, 0.05, 0.03)], "torso": [Vector3(-0.055, 0, 0), Vector3(0.045, 0, 0)]},
	"concorda": {"lead": [Vector3(0.05, 1.08, 0.26), Vector3(0.05, 1.12, 0.235), Vector3(-0.4, 0.2, 0.3), Vector3(-0.8, 0.0, 0.3)], "head": [Vector3(-0.03, 0, 0.02), Vector3(0.19, 0, 0.05)]},
	"ombro": {"head": [Vector3(0.04, -0.20, 0), Vector3(0.02, -0.62, 0.07)], "torso": [Vector3.ZERO, Vector3(0, -0.08, 0)]},
	"afasta": {"head": [Vector3(0.0, 0.05, 0), Vector3(0.10, 0.46, -0.03)], "torso": [Vector3.ZERO, Vector3(0, 0.16, 0)],
		"other": [Vector3(-0.07, 1.04, 0.235), Vector3(-0.09, 1.05, 0.235), Vector3(0, 0.2, 0.1), Vector3(0, 0.2, 0.1)]},
	"aproxima": {"lead": [Vector3(0.14, 1.06, 0.34), Vector3(0.10, 1.09, 0.44), Vector3(-0.1, 0.3, 0.1), Vector3(-0.3, 0.1, 0.0)], "head": [Vector3(0.04, 0, 0.03), Vector3(0.0, 0, 0.11)], "torso": [Vector3(0.02, 0, 0), Vector3(0.10, 0, 0)]},
	"despede": {"lead": [Vector3(0.06, 1.17, 0.220), Vector3(0.06, 1.15, 0.225), Vector3(-1.0, 0.0, 0.3), Vector3(-1.0, 0.0, 0.3)], "head": [Vector3(0.02, 0, 0.05), Vector3(0.22, 0, 0.05)], "torso": [Vector3.ZERO, Vector3(0.12, 0, 0)]},
}
## Seconds from the first pose to the second, for those that happen once.
const TURN := 1.25


static func pace(gesture: String) -> float:
	return 1.7 if gesture in POSES else 2.6


static func holds(gesture: String) -> bool:
	return POSES.has(gesture) and (POSES[gesture].has("sway") or gesture in ["cora", "ombro", "afasta", "firme"])


## Adds the gesture to the pose of [param actor], by [param w]. The head goes
## first and the hand follows it.
static func pose(actor: Node3D, gesture: String, age: float, w: float) -> void:
	var made: Dictionary = POSES[gesture]
	var lead := int(actor.name == "Eleonora")
	var s := float(lead * 2 - 1)
	var early := _along(made, age)
	var late := _along(made, maxf(0.0, age - 0.22))
	var turn := Vector3(1, s, s)
	actor.head.rotation += made.head[0].lerp(made.head[1], early) * turn * w
	if made.has("torso"):
		actor.torso.rotation += made.torso[0].lerp(made.torso[1], late) * turn * w
	for key: String in ["lead", "other"]:
		if not made.has(key):
			continue
		var i := lead if key == "lead" else 1 - lead
		var hand: Array = made[key]
		var at: Vector3 = hand[0].lerp(hand[1], late)
		# A living hand is never quite still, nor quite on the straight line.
		at += Vector3(0.004 * sin(age * 1.9), 0.012 * sin(PI * late) + 0.003 * sin(age * 1.3), 0)
		at.x *= i * 2 - 1
		Delivery.reach(actor, i, at, hand[2].lerp(hand[3], late), w, hand[4] if hand.size() > 4 else Vector3.ZERO)


## How far between the two poses, from 0 to 1.
static func _along(made: Dictionary, age: float) -> float:
	if made.has("sway"):
		return 0.5 - 0.5 * cos(age * made.sway)
	return smoothstep(0.25, 0.25 + TURN, age)
