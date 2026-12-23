extends RefCounted
## What one guard makes of Eleonora. Suspicion grows while he sees her
## misbehave and fades when he does not. A guard goes about his work ("calmo"),
## stops and stares ("atento"), then walks to where he last saw or heard her
## ("procura") and, finding nobody, goes back to work.

## Suspicion at which he stops, goes to look and gives up.
const ALERT := 0.35
const SEARCH := 0.5
const EASE := 0.2
## Suspicion lost each second out of sight.
const CALM := 0.14
## Sounds alone never prove anything.
const HEARSAY := 0.7
## Seconds without a trace of her before he acts on it.
const PATIENCE := 1.2
## After reporting her he takes a moment before he can do it again.
const GRACE := 3.0
const LOOK := 4.0
const LONGEST := 14.0

var level := 0.0
var mode := "calmo"
## Where he last saw or heard her.
var place := Vector3.ZERO
## Whether he leaves his post to look.
var searches := true
## Seconds left looking around once there.
var look := 0.0
var _lost := 0.0
var _seeing := false
var _spared := 0.0
var _left := 0.0


func _init(goes_to_look: bool = true) -> void:
	searches = goes_to_look


func calm() -> void:
	level = 0.0
	_lost = 0.0
	_spared = 0.0
	mode = "calmo"


## One tick. [param rate] is how fast suspicion grows now, per second, if he
## has her in sight. Returns true when he is certain and tells on her.
func feel(dt: float, seen: bool, at: Vector3, rate: float) -> bool:
	_spared = maxf(0.0, _spared - dt)
	_seeing = seen
	if seen:
		_lost = 0.0
		place = at
		level += rate * dt if rate > 0 and _spared == 0 else -CALM * 0.6 * dt
	else:
		_lost += dt
		if mode != "procura" and _lost > PATIENCE:
			level -= CALM * dt
	level = clampf(level, 0.0, 1.0)
	if level >= 1.0:
		level = 0.55
		_spared = GRACE
		mode = "atento"
		return true
	match mode:
		"calmo":
			if level >= ALERT:
				mode = "atento"
		"atento":
			if searches and level >= SEARCH and _lost > PATIENCE:
				mode = "procura"
				look = LOOK
				_left = LONGEST
			elif level < EASE:
				mode = "calmo"
		"procura":
			_left -= dt
			if seen:
				mode = "atento"
			elif look <= 0 or _left <= 0:
				give_up()
	return false


## A step reached his ears.
func hear(at: Vector3, amount: float) -> void:
	# What he is watching tells him more than what he hears.
	if _spared > 0 or amount <= 0 or _seeing:
		return
	level = maxf(level, minf(level + amount, HEARSAY))
	if level >= EASE:
		place = at
		_lost = 0.0


func give_up() -> void:
	level = 0.1
	mode = "calmo"
