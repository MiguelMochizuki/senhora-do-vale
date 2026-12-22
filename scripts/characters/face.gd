extends RefCounted
## Eleonora's expressions: moves what shaders/face.gdshader paints on her head.
## A feeling is a set of measures (POSES); the face travels from one to the
## next, eyes first, and is never quite still.

const PAINT = preload("res://shaders/face.gdshader")
## Name of the skin's material in tools/portrait.py.
const SKIN := "dfa88c"
## What a feeling leaves out stays as in "neutral".
const NEUTRAL := {
	"open": 0.87, "squint": 0.20, "droop": 0.0, "frown_lid": 0.0, "look_x": 0.0, "look_y": 0.0,
	"inner": 0.0, "arch": 0.0, "tail": 0.0, "squeeze": 0.0, "uneven": 0.0,
	"smile": 0.04, "corner": 0.0, "gap": 0.0, "press": 0.0, "pout": 0.0, "round_lips": 0.0, "sneer": 0.0, "skew": 0.0,
	"cheek": 0.0, "puff": 0.0, "jaw_side": 0.0, "wet": 0.10, "blush": 0.0
}
const POSES := {
	"neutral": {},
	"feliz": {"open": 0.88, "squint": 0.66, "arch": 2.0, "inner": 1.0, "smile": 0.95, "gap": 4.0, "cheek": 0.9, "wet": 0.22, "blush": 0.14},
	"discreto": {"open": 0.90, "squint": 0.34, "arch": 0.8, "smile": 0.46, "cheek": 0.40, "wet": 0.18, "blush": 0.07},
	"sorridente": {"open": 0.03, "squint": 0.95, "arch": 3.0, "inner": 1.5, "smile": 1.15, "gap": 6.0, "cheek": 1.2, "blush": 0.18},
	"surpresa": {"open": 1.28, "squint": 0.0, "inner": 8.0, "arch": 9.0, "tail": 4.0, "smile": 0.0, "gap": 8.0, "round_lips": 0.55, "wet": 0.25},
	"triste": {"open": 0.80, "squint": 0.28, "droop": 1.0, "inner": 13.0, "arch": 0.5, "tail": -3.5, "squeeze": 0.7,
		"look_y": -1.4, "smile": -0.10, "corner": -0.50, "gap": 1.1, "wet": 1.0, "blush": 0.08},
	"medo": {"open": 1.22, "squint": 0.22, "inner": 9.0, "arch": 4.5, "tail": -1.0, "squeeze": 0.9, "smile": -0.12, "corner": -0.25,
		"gap": 3.2, "wet": 0.55},
	"irritada": {"open": 0.86, "squint": 0.42, "frown_lid": 0.60, "inner": -4.0, "arch": -1.0, "squeeze": 1.0, "smile": -0.05,
		"corner": -0.28, "press": 0.35},
	"raiva": {"open": 0.90, "squint": 0.55, "frown_lid": 0.95, "inner": -7.0, "arch": -2.0, "squeeze": 1.6, "smile": -0.08,
		"corner": -0.45, "press": 0.15, "gap": 1.4, "sneer": 0.25},
	"determinada": {"open": 0.88, "squint": 0.36, "frown_lid": 0.42, "inner": -3.0, "arch": -0.5, "squeeze": 0.45, "smile": 0.0,
		"corner": -0.08, "press": 0.25},
	"desconfiada": {"open": 0.80, "squint": 0.50, "frown_lid": 0.35, "inner": -3.0, "arch": -1.0, "squeeze": 0.5, "uneven": 6.0,
		"look_x": 3.0, "smile": 0.0, "corner": -0.12, "skew": 0.16},
	"terna": {"open": 0.86, "squint": 0.42, "droop": 0.30, "inner": 3.8, "arch": 1.0, "smile": 0.42, "cheek": 0.45, "wet": 0.50, "blush": 0.16},
	"nojo": {"open": 0.78, "squint": 0.62, "frown_lid": 0.45, "inner": -4.5, "arch": 0.5, "squeeze": 1.1, "smile": -0.10, "corner": -0.45,
		"gap": 1.8, "sneer": 1.0, "cheek": 0.35, "skew": 0.10},
	"decepcionada": {"open": 0.42, "droop": 0.5, "look_y": -6.0, "inner": 5.0, "arch": -1.5, "tail": -2.0, "squeeze": 1.0,
		"smile": -0.08, "corner": -0.45, "press": 0.35, "wet": 0.4}
}
## Skin and hair as they look with no tone chosen.
const TONES := {"skin_tone": "d9a98c", "hair_tone": "6b3a22"}
## Speed of each group: eyes arrive before the brows, and the mouth last.
const PACE := {"open": 13.0, "squint": 11.0, "look_x": 16.0, "look_y": 16.0, "wet": 1.6, "blush": 1.8, "smile": 6.0, "corner": 6.0, "gap": 7.0, "press": 6.0, "cheek": 6.0}

## Raises her left brow for one gesture, from 0 to 1.
var lift := 0.0

## How much of the feeling shows, and a second feeling mixed in.
var strength := 1.0
var also := ""
var also_strength := 0.0
## False keeps her from blinking and looking about.
var restless := true
## POSES with what was changed in the face room.
var poses := POSES.duplicate(true)

var _shaped := {}
var _tone := {}
## Colours the dress asks for, worn where the player chose none.
var _outfit := {"shadow": "cf9180", "lip": "bb6862"}
var _paint := ShaderMaterial.new()
var _now := NEUTRAL.duplicate()
var _warmth := 0.21


func _init() -> void:
	_paint.shader = PAINT


## Gives her a whole face of features.gd; what it leaves out is as built.
func sculpt(face: Dictionary) -> void:
	for key: String in _shaped:
		if key not in TONES:
			_paint.set_shader_parameter(key, null)
	_shaped.clear()
	for key: String in _outfit.keys() + TONES.keys():
		shape(key, "")
	for key: String in face.get("forma", {}):
		shape(key, face.forma[key])
	poses = POSES.duplicate(true)
	for mood: String in face.get("expressoes", {}):
		if poses.has(mood):
			poses[mood] = face.expressoes[mood].duplicate()


## Changes one feature: a number, or a colour such as "698aa1".
func shape(key: String, value: Variant) -> void:
	_shaped[key] = true
	if key in TONES:
		# Her neck, hands and every lock share it, so it is not of the face alone.
		if not value:
			_shaped.erase(key)
		var from := Color.html(TONES[key]).srgb_to_linear()
		var to := Color.html(value).srgb_to_linear() if value else from
		_tone[key] = Color.html(value if value else TONES[key])
		RenderingServer.global_shader_parameter_set(key, Vector3(to.r / from.r, to.g / from.g, to.b / from.b))
		return
	if value is String and not value:
		_shaped.erase(key)
		value = _outfit[key]
	_paint.set_shader_parameter(key, Color.html(value) if value is String else value)


## The colour of a feature as it is painted now.
func colour(key: String) -> Color:
	if key in TONES:
		return _tone.get(key, Color.html(TONES[key]))
	var painted: Variant = _paint.get_shader_parameter(key)
	return painted if painted else RenderingServer.shader_get_parameter_default(PAINT.get_rid(), key)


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
	_outfit = {"shadow": colours.get("Sombra", "cf9180"), "lip": colours.get("Labio", "bb6862")}
	for key: String in _outfit:
		if key not in _shaped:
			shape(key, "")


## One tick. [param syllable] opens the mouth in speech, from 0 to 1.
func move(feeling: String, clock: float, delta: float, syllable: float) -> void:
	var goal: Dictionary = poses.get(feeling, {})
	var second: Dictionary = poses.get(also, {})
	for key: String in NEUTRAL:
		var rest: float = poses.neutral.get(key, NEUTRAL[key])
		var aim: float = rest + (goal.get(key, rest) - rest) * strength + (second.get(key, rest) - rest) * also_strength
		_now[key] = lerpf(_now[key], aim, 1.0 - exp(-PACE.get(key, 8.0) * delta))
	# Eyes rest on a point and jump to the next one; they do not slide.
	var beat := floorf(clock / 1.3)
	var drift := Vector2(sin(beat * 12.9), 0.5 * sin(beat * 7.3)) * 1.1
	var open: float = _now.open * _blink(clock) + 0.02 * sin(clock * 1.9)
	if not restless:
		drift = Vector2.ZERO
		open = _now.open
	_paint.set_shader_parameter("lids", Vector2(open, open - 0.012 * _now.uneven))
	_paint.set_shader_parameter("gaze", Vector2(_now.look_x, _now.look_y) + drift)
	var up: float = 1.6 * syllable + 0.5 * sin(clock * 0.8)
	_paint.set_shader_parameter("brow_inner", Vector2(_now.inner + up, _now.inner + up + 0.5 * _now.uneven + 2.0 * lift))
	_paint.set_shader_parameter("brow_arch", Vector2(_now.arch + up, _now.arch + up + _now.uneven + 6.0 * lift))
	_paint.set_shader_parameter("brow_tail", _now.tail)
	for key: String in ["squint", "droop", "frown_lid", "squeeze", "smile", "corner", "wet", "press", "pout", "round_lips", "sneer", "skew", "cheek", "puff", "jaw_side"]:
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
