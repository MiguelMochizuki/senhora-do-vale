extends RefCounted
## The face of everyone but Eleonora: brows, lids and lips of simple shapes,
## moved by the same feelings and through the same move() as face.gd. It has no
## sculpt(): only the player's own face can be edited.

## Tilt of the brows (up is anger, down is sorrow), their height, one higher
## than the other, how open the eyes are, where they look, the corners of the
## mouth (up is a smile), its height and how far it hangs open.
const REST := {"tilt": 0.0, "raise": 0.0, "uneven": 0.0, "open": 1.0, "look": 0.0, "smile": 0.0, "lift": 0.0, "gap": 0.0}
const POSES := {
	"neutral": {},
	"feliz": {"tilt": -0.17, "raise": 0.006, "open": 0.80, "smile": 0.40, "lift": 0.005},
	"discreto": {"tilt": -0.08, "raise": 0.003, "open": 0.90, "smile": 0.22, "lift": 0.003},
	"sorridente": {"tilt": -0.20, "raise": 0.008, "open": 0.45, "smile": 0.50, "lift": 0.006, "gap": 0.007},
	"surpresa": {"tilt": -0.16, "raise": 0.017, "open": 1.35, "gap": 0.010},
	"triste": {"tilt": -0.42, "raise": 0.004, "open": 0.72, "smile": -0.24, "lift": -0.003},
	"medo": {"tilt": -0.36, "raise": 0.012, "open": 1.28, "smile": -0.14, "gap": 0.004},
	"irritada": {"tilt": 0.20, "raise": -0.006, "open": 0.82, "smile": -0.16, "lift": -0.002},
	"raiva": {"tilt": 0.32, "raise": -0.011, "open": 0.75, "smile": -0.27, "lift": -0.003},
	"determinada": {"tilt": 0.18, "raise": -0.005, "open": 0.90, "smile": -0.05},
	"desconfiada": {"tilt": 0.20, "uneven": 0.012, "open": 0.75, "look": 0.004},
	"terna": {"tilt": -0.22, "raise": 0.004, "open": 0.84, "smile": 0.24, "lift": 0.003},
	"nojo": {"tilt": 0.22, "raise": -0.004, "uneven": 0.007, "open": 0.66, "smile": -0.30, "lift": 0.004},
	"decepcionada": {"tilt": -0.26, "raise": -0.004, "open": 0.55, "smile": -0.22, "lift": -0.002},
}

var opening: Node3D
var eyes: Array[Node3D] = []
var brows: Array[Node3D] = []
var lips: Array[Node3D] = []
## Raises the left brow for one gesture, from 0 to 1.
var lift := 0.0
var _now := REST.duplicate()


## One tick. [param syllable] opens the mouth in speech, from 0 to 1.
func move(feeling: String, clock: float, delta: float, syllable: float) -> void:
	var goal: Dictionary = POSES.get(feeling, {})
	for key: String in REST:
		_now[key] = lerpf(_now[key], goal.get(key, REST[key]), 1.0 - exp(-9.0 * delta))
	var gap: float = syllable * 0.012 + _now.gap * (1.0 - 0.5 * syllable)
	opening.scale.y = 0.007 + gap
	opening.position.y = -0.082 - gap * 0.44
	lips[2].position.y = -0.089 - gap
	var blink := clampf(absf(fmod(clock, 3.7) - 3.58) * 12, 0.04, 1)
	for i in 2:
		var side := 2 * i - 1
		brows[i].rotation.z = side * (0.12 + _now.tilt)
		brows[i].position.y = 0.038 + side * _now.uneven + _now.raise + 0.002 * syllable + 0.012 * lift * i
		eyes[i].scale.y = blink * _now.open
		lips[i].rotation.z = side * (_now.smile - 0.09)
		lips[i].position.y = -0.078 + _now.lift
	lift = 0.0
