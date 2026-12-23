extends RefCounted
## The gestures of a conversation: what hands, head and shoulders do while
## somebody speaks, listens or is described. They come and go softly over the
## breathing pose. The quiet ones are in musing.gd, and the tones of the duel
## in gesture.gd.

const Delivery = preload("res://scripts/characters/gesture.gd")
const Musing = preload("res://scripts/characters/musing.gd")
## Gestures that stay until the next line. The others are made and undone.
const HELD := ["quieta", "maos", "cruza", "queixo", "baixa", "longe", "le", "espada", "encolhe", "chora", "lado", "mesa"]
const NAMES := ["aberta", "aponta", "assente", "baixa", "boca", "chora", "conta", "cruza", "encolhe", "ergue", "espada", "inclina", "lado", "le",
	"longe", "maos", "mesa", "nega", "oferece", "palmas", "peito", "queixo", "quieta", "respira", "reverencia", "ri", "vira"]
const HOLD := 1.9
const QUIET_HOLD := 3.4

var name := ""
var weight := 0.0
var _next := ""
## Something within reach that the hand goes to, instead of the table.
var _thing: Node3D
var _age := 0.0


static func knows(gesture: String) -> bool:
	return gesture in NAMES or Musing.POSES.has(gesture)


static func all() -> Array:
	return NAMES + Musing.POSES.keys()


func _held() -> bool:
	return name in HELD or Musing.holds(name)


## Asks for a gesture; "" lets the hands fall.
func ask(wanted: String) -> void:
	_thing = null
	if wanted == name and _held():
		_next = wanted
		return
	_next = wanted
	if weight <= 0.02:
		_begin()


## The gesture asked for last.
func wanted() -> String:
	return _next


## The hand goes to [param thing] and follows it.
func take(thing: Node3D) -> void:
	ask("mesa")
	_thing = thing


func _begin() -> void:
	name = _next
	_age = 0.0


## One tick. The old gesture is undone before the new one begins.
func update(actor: Node3D, delta: float) -> void:
	if name == "" and _next == "":
		return
	_age += delta
	var over: bool = not _held() and _age > (QUIET_HOLD if Musing.POSES.has(name) else HOLD)
	var goal := 0.0 if over or name != _next else 1.0
	weight = move_toward(weight, goal, delta * Musing.pace(name) * (1.0 if goal else 1.3))
	if weight <= 0.0:
		if name != _next:
			_begin()
		elif over:
			name = ""
			_next = ""
		return
	var w: float = smoothstep(0.0, 1.0, weight) * (1.0 - actor.gait)
	if Musing.POSES.has(name):
		Musing.pose(actor, name, _age, w)
	else:
		_pose(actor, w)


## Leaning, nodding and turning, in radians.
func _body(actor: Node3D, head: Vector3, torso: Vector3, w: float) -> void:
	actor.head.rotation += head * w
	actor.torso.rotation += torso * w


## Adds the present gesture to the pose, by [param w].
##
## Targets as in gesture.gd: +Z forward, +X her left, in front of the
## bodice (z 0.16) and of the mantle's collar (z 0.20).
func _pose(actor: Node3D, w: float) -> void:
	var lead := int(actor.name == "Eleonora")
	var s := float(lead * 2 - 1)
	var beat := sin(PI * clampf((_age - 0.35) / 0.5, 0, 1))
	var slow := sin(_age * 1.3)
	match name:
		"aberta":
			_hand(actor, lead, Vector3(s * 0.19, 1.14 + 0.025 * beat, 0.33), Vector3(0.12, 0.85, 0.25), w)
			_body(actor, Vector3(0.05 * beat, -s * 0.05, 0), Vector3.ZERO, w)
		"aponta":
			_hand(actor, lead, Vector3(s * 0.27, 1.20, 0.40), Vector3(0.05, -0.3, 0.1), w)
			_body(actor, Vector3(0, s * 0.16, 0), Vector3(0, s * 0.06, 0), w)
		"conta":
			var tap := absf(sin(_age * 4.4))
			_hand(actor, lead, Vector3(s * 0.12, 1.18 - 0.045 * tap, 0.31), Vector3(0.1 - 0.3 * tap, 0.1, 0), w)
			_body(actor, Vector3(0.07 * tap, 0, 0), Vector3(0.03, 0, 0), w)
		"palmas":
			for i in 2:
				var side := float(i * 2 - 1)
				_hand(actor, i, Vector3(side * 0.25, 1.10 + 0.03 * beat, 0.29), Vector3(0.2, 1.3, 0.3), w)
			_body(actor, Vector3(-0.03, 0, s * 0.10), Vector3.ZERO, w)
		"peito":
			_hand(actor, lead, Vector3(s * 0.06, 1.17, 0.215), Vector3(-1.0, 0.0, 0.3), w)
			_body(actor, Vector3(0.09, 0, -s * 0.08), Vector3(0.05, 0, 0), w)
		"maos", "chora", "encolhe":
			for i in 2:
				_hand(actor, i, Vector3((i * 2 - 1) * 0.035, 1.00, 0.27), Vector3(0.1, 0.2, 0.5), w)
			if name == "chora":
				_body(actor, Vector3(0.30, 0.10, 0.05), Vector3(0.10 + 0.012 * sin(_age * 9.0), 0, 0), w)
			elif name == "encolhe":
				_body(actor, Vector3(0.20, -0.16, -0.06), Vector3(0.09, -0.12, 0.03), w)
		"cruza":
			_hand(actor, 0, Vector3(0.09, 1.07, 0.225), Vector3(0, 0.2, 0.1), w)
			_hand(actor, 1, Vector3(-0.09, 1.12, 0.262), Vector3(0, -0.2, 0.1), w)
			_body(actor, Vector3(-0.05, 0.05 * slow, 0), Vector3(-0.02, 0, 0), w)
		"queixo":
			_hand(actor, lead, Vector3(s * 0.07, 1.29, 0.25), Vector3(-0.1, 0.4, 0), w, Vector3(0.5, -1.0, 0.3))
			_hand(actor, 1 - lead, Vector3(s * 0.08, 1.04, 0.24), Vector3(0, 0.2, 0.1), w)
			_body(actor, Vector3(0.08, 0.06 * slow, s * 0.07), Vector3.ZERO, w)
		"boca":
			_hand(actor, lead, Vector3(s * 0.06, 1.33, 0.26), Vector3(-0.1, 0.4, 0), w, Vector3(0.6, -1.0, 0.3))
			_body(actor, Vector3(0.10, 0, 0), Vector3(0.03, 0, 0), w)
		"oferece":
			_hand(actor, lead, Vector3(s * 0.12, 1.12, 0.43), Vector3(0.0, 1.35, 0.1), w)
			_body(actor, Vector3(0.05, 0, s * 0.05), Vector3(0.06, 0, 0), w)
		"mesa":
			var at := Vector3(s * 0.10, 0.98, 0.38)
			if is_instance_valid(_thing):
				# The wrist stays above and behind the fingers.
				at = actor.to_local(_thing.global_position) + Vector3(0, 0.13, -0.07)
			_body(actor, Vector3(0.20, 0, 0), Vector3(0.05 if not _thing else 0.24, 0, 0), w)
			_hand(actor, lead, at, Vector3(-0.35, 0, 0), w)
		"le":
			for i in 2:
				_hand(actor, i, Vector3((i * 2 - 1) * 0.09, 1.13, 0.31), Vector3(-0.2, 0.9, 0.2), w)
			_body(actor, Vector3(0.27, 0.05 * sin(_age * 2.0), 0), Vector3.ZERO, w)
		"espada":
			_hand(actor, 1, Vector3(0.25, 0.93, 0.14), Vector3(0.2, 0, 0), w)
			_body(actor, Vector3(-0.03, -0.05, 0), Vector3(0, -0.06, 0), w)
		"assente": _body(actor, Vector3(0.15 * absf(sin(_age * 3.2)), 0, 0), Vector3.ZERO, w)
		"nega":
			_body(actor, Vector3(0.03, 0.17 * sin(_age * 6.0), 0), Vector3.ZERO, w)
			_hand(actor, lead, Vector3(s * (0.18 + 0.05 * beat), 1.06, 0.30), Vector3(0.1, -0.5, 0.2), w)
		"lado": _body(actor, Vector3(0.02, -s * 0.07, s * 0.19), Vector3.ZERO, w)
		"longe": _body(actor, Vector3(-0.03, s * (0.40 + 0.04 * slow), 0), Vector3(0, s * 0.10, 0), w)
		"vira": _body(actor, Vector3(0, -s * 0.72, 0), Vector3(0, -s * 0.24, 0), w)
		"baixa": _body(actor, Vector3(0.30, 0.03 * slow, 0), Vector3(0.03, 0, 0), w)
		"ergue": _body(actor, Vector3(-0.12, 0, 0), Vector3(-0.03, 0, 0), w)
		"inclina": _body(actor, Vector3(-0.04, 0, s * 0.07), Vector3(0.12, 0, 0), w)
		"reverencia": _body(actor, Vector3(0.18, 0, 0), Vector3(0.20, 0, 0), w)
		"respira": _body(actor, Vector3(-0.08, 0, 0), Vector3(-0.05, 0, 0), w)
		"ri": _body(actor, Vector3(-0.11, 0, 0.04), Vector3(0.016 * sin(_age * 17.0), 0, 0), w)


func _hand(actor: Node3D, i: int, target: Vector3, wrist: Vector3, w: float, elbow := Vector3.ZERO) -> void:
	Delivery.reach(actor, i, target, wrist, w, elbow)
