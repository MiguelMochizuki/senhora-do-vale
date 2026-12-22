extends RefCounted
## Eleonora's expressions: moves what shaders/face.gdshader paints on her head.
## A feeling is a set of measures (POSES); the face travels from one to the
## next, eyes first, and is never quite still.

const PAINT = preload("res://shaders/face.gdshader")
## Name of the skin's material in tools/portrait.py.
const SKIN := "dfa88c"
## What a feeling leaves out stays as in "neutral".
const NEUTRAL := {
	"open": 0.95, "squint": 0.12, "droop": 0.0, "frown_lid": 0.0, "look_x": 0.0, "look_y": 0.0,
	"inner": 0.0, "arch": 0.0, "tail": 0.0, "squeeze": 0.0, "uneven": 0.0,
	"smile": 0.10, "corner": 0.0, "gap": 0.0, "wet": 0.10, "blush": 0.0
}
const POSES := {
	"neutral": {},
	"feliz": {"open": 0.88, "squint": 0.72, "arch": 2.0, "inner": 1.5, "smile": 0.95, "gap": 3.4, "wet": 0.22, "blush": 0.14},
	"raiva": {"open": 0.90, "squint": 0.50, "frown_lid": 0.85, "inner": -6.5, "arch": -2.5, "squeeze": 1.3, "smile": -0.05, "corner": -0.40},
	"desconfiada": {"open": 0.80, "squint": 0.50, "frown_lid": 0.35, "inner": -3.0, "arch": -1.0, "squeeze": 0.5, "uneven": 5.5,
		"look_x": 3.0, "smile": 0.0, "corner": -0.12},
	"triste": {"open": 0.82, "squint": 0.26, "droop": 1.0, "inner": 8.5, "arch": -1.5, "tail": -2.5, "squeeze": 0.7,
		"look_y": -1.6, "smile": -0.10, "corner": -0.45, "gap": 0.7, "wet": 1.0, "blush": 0.08},
	"terna": {"open": 0.86, "squint": 0.42, "droop": 0.30, "inner": 3.8, "arch": 1.0, "smile": 0.48, "wet": 0.50, "blush": 0.16},
	"medo": {"open": 1.22, "inner": 6.5, "arch": 4.0, "tail": -1.0, "squeeze": 0.9, "smile": -0.12, "corner": -0.20, "gap": 2.4, "wet": 0.55}
}
## Speed of each group: eyes arrive before the brows, and the mouth last.
const PACE := {"open": 13.0, "squint": 11.0, "look_x": 16.0, "look_y": 16.0, "wet": 1.6, "blush": 1.8, "smile": 6.0, "corner": 6.0, "gap": 7.0}

## Raises her left brow for one gesture, from 0 to 1.
var lift := 0.0

var _paint := ShaderMaterial.new()
var _now := NEUTRAL.duplicate()
var _warmth := 0.21


func _init() -> void:
	_paint.shader = PAINT


## Paints the skin of [param portrait]. False if it has none.
func cover(portrait: Node) -> bool:
	for mesh: MeshInstance3D in portrait.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i)
			if source and source.resource_name == SKIN:
				mesh.set_surface_override_material(i, _paint)
				return true
	return false


## Make-up of an outfit (wardrobe.gd): "corado", and "rosto" by name.
func make_up(fashion: Dictionary) -> void:
	var colours: Dictionary = fashion.get("rosto", {})
	_warmth = fashion.get("corado", 0.03) * 7.0
	_paint.set_shader_parameter("shadow", Color.html(colours.get("Sombra", "cf9180")))
	_paint.set_shader_parameter("lip", Color.html(colours.get("Labio", "bb6862")))


## One tick. [param syllable] opens the mouth in speech, from 0 to 1.
func move(feeling: String, clock: float, delta: float, syllable: float) -> void:
	var goal: Dictionary = POSES.get(feeling, {})
	for key: String in NEUTRAL:
		_now[key] = lerpf(_now[key], goal.get(key, NEUTRAL[key]), 1.0 - exp(-PACE.get(key, 8.0) * delta))
	# Eyes rest on a point and jump to the next one; they do not slide.
	var beat := floorf(clock / 1.3)
	var drift := Vector2(sin(beat * 12.9), 0.5 * sin(beat * 7.3)) * 1.1
	var open: float = _now.open * _blink(clock) + 0.02 * sin(clock * 1.9)
	_paint.set_shader_parameter("lids", Vector2(open, open - 0.012 * _now.uneven))
	_paint.set_shader_parameter("gaze", Vector2(_now.look_x, _now.look_y) + drift)
	var up: float = 1.6 * syllable + 0.5 * sin(clock * 0.8)
	_paint.set_shader_parameter("brow_inner", Vector2(_now.inner + up, _now.inner + up + 0.5 * _now.uneven + 2.0 * lift))
	_paint.set_shader_parameter("brow_arch", Vector2(_now.arch + up, _now.arch + up + _now.uneven + 6.0 * lift))
	_paint.set_shader_parameter("brow_tail", _now.tail)
	for key: String in ["squint", "droop", "frown_lid", "squeeze", "smile", "corner", "wet"]:
		_paint.set_shader_parameter(key, _now[key])
	_paint.set_shader_parameter("gap", _now.gap * (1.0 - 0.4 * syllable) + 7.0 * syllable)
	_paint.set_shader_parameter("blush", _warmth + _now.blush)
	lift = 0.0


## 1 with the eyes open. Lids fall fast and rise slowly; one blink in three
## comes double.
func _blink(clock: float) -> float:
	var turn := fmod(clock, 3.7) - 3.4
	var shut := _wink(turn)
	if int(clock / 3.7) % 3 == 1:
		shut = maxf(shut, _wink(turn + 0.42))
	return 1.0 - shut


func _wink(t: float) -> float:
	return smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.10, 0.26, t))
