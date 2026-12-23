extends Node3D
## The sound of feet and hooves. Whoever walks calls the group "steps" when a
## foot lands; the open mission says what the ground is there
## (mission.gd, ground), and the sound comes from that place.

## A foot landed: who, on what and how hard, from 0 to 1.
signal heard(who: Node3D, ground: String, force: float)

const RATE := 22050
## Beyond this many metres a step is not worth a voice.
const FAR := 20.0
const VOICES := 10
const VARIANTS := 3
## A second landing of the same walker within this time is the same step.
const REST := 0.1
const HOOF_REST := 0.04
## How each ground answers. thump is the low knock [Hz, level, decay]; ring is
## the note of a hard floor [Hz, level, decay]; hiss is the rub [level, decay,
## brightness from 0 to 1]; grain breaks the hiss into crumbs, like snow; peak
## is how loud the whole step gets.
const GROUNDS := {
	"marmore": {"thump": [150, 0.26, 44], "ring": [1320, 0.34, 80], "hiss": [0.50, 75, 0.75], "grain": 0.0, "time": 0.20, "echo": 0.22, "peak": 0.55},
	"pedra": {"thump": [125, 0.42, 38], "ring": [840, 0.16, 90], "hiss": [0.55, 50, 0.45], "grain": 0.15, "time": 0.18, "echo": 0.08, "peak": 0.55},
	"madeira": {"thump": [98, 0.66, 24], "ring": [265, 0.30, 34], "hiss": [0.26, 60, 0.30], "grain": 0.0, "time": 0.22, "echo": 0.0, "peak": 0.60},
	"terra": {"thump": [78, 0.55, 32], "ring": [0, 0.0, 1], "hiss": [0.42, 34, 0.07], "grain": 0.35, "time": 0.18, "echo": 0.0, "peak": 0.55},
	"neve": {"thump": [70, 0.22, 26], "ring": [0, 0.0, 1], "hiss": [0.85, 13, 0.42], "grain": 0.85, "time": 0.30, "echo": 0.0, "peak": 0.50},
	"agua": {"thump": [90, 0.20, 24], "ring": [0, 0.0, 1], "hiss": [0.70, 11, 0.30], "grain": 0.25, "time": 0.38, "echo": 0.0, "peak": 0.50},
	"tapete": {"thump": [82, 0.45, 36], "ring": [0, 0.0, 1], "hiss": [0.20, 42, 0.05], "grain": 0.0, "time": 0.15, "echo": 0.0, "peak": 0.35},
}
const HARD := ["marmore", "pedra", "madeira"]

var game: Node
var _speakers: Array[AudioStreamPlayer3D] = []
var _next := 0
## Written in the background when the game opens: "ground hoof variant".
var _sounds := {}
var _lock := Mutex.new()
var _writing := -1
## When each walker last landed a foot, in seconds.
var _last := {}
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func _init(owner_game: Node) -> void:
	game = owner_game
	add_to_group("steps")
	for i in VOICES:
		var speaker := AudioStreamPlayer3D.new()
		speaker.unit_size = 5.0
		speaker.max_distance = FAR + 4
		speaker.panning_strength = 0.6
		add_child(speaker)
		_speakers.append(speaker)
	if DisplayServer.get_name() != "headless":
		_writing = WorkerThreadPool.add_task(prepare)


func _exit_tree() -> void:
	if _writing >= 0:
		WorkerThreadPool.wait_for_task_completion(_writing)
		_writing = -1


func _physics_process(delta: float) -> void:
	_clock += delta


## A foot of [param who] landed, or a hoof.
func land(who: Node3D, force: float, hoof: bool = false) -> void:
	var id := who.get_instance_id()
	if _clock - _last.get(id, -1.0) < (HOOF_REST if hoof else REST):
		return
	if _last.size() > 60:
		_last.clear()
	_last[id] = _clock
	var at := who.global_position
	if at.distance_to(game.view.global_position) > FAR:
		return
	var ground: String = game.mission.ground(at)
	heard.emit(who, ground, force)
	if DisplayServer.get_name() == "headless":
		return
	var clip := sound(ground, hoof, _rng.randi() % VARIANTS)
	if not clip:
		return
	var speaker := _speakers[_next]
	_next = (_next + 1) % VOICES
	speaker.stream = clip
	speaker.global_position = at
	speaker.volume_db = game.music.volume_db + 2.0 + linear_to_db(clampf(force, 0.05, 1.0))
	speaker.pitch_scale = _rng.randf_range(0.94, 1.07)
	speaker.play()


## Writes every sound; each takes longer than a frame has to spare.
func prepare() -> void:
	for ground: String in GROUNDS:
		for hoof: bool in [false, true]:
			for variant in VARIANTS:
				var clip := write(ground, hoof, variant)
				_lock.lock()
				_sounds["%s %s %d" % [ground, hoof, variant]] = clip
				_lock.unlock()


## The sound of a step, or null while it is still being written.
func sound(ground: String, hoof: bool, variant: int) -> AudioStreamWAV:
	_lock.lock()
	var clip: AudioStreamWAV = _sounds.get("%s %s %d" % [ground, hoof, variant])
	_lock.unlock()
	return clip


## Writes the samples of one step.
static func write(ground: String, hoof: bool, variant: int) -> AudioStreamWAV:
	var kind: Dictionary = GROUNDS[ground]
	var rng := RandomNumberGenerator.new()
	rng.seed = (ground + str(hoof)).hash() + variant
	var drift := rng.randf_range(0.93, 1.08)
	var thump: Array = kind.thump
	var ring: Array = kind.ring
	var hiss: Array = kind.hiss
	var weight := 1.35 if hoof else 1.0
	# A shoe of iron rings on a hard floor and only sinks in a soft one.
	var iron := 0.34 if hoof and ground in HARD else 0.0
	var count := int(RATE * kind.time)
	var dry := PackedFloat32Array()
	dry.resize(count)
	var low := 0.0
	var lower := 0.0
	var crumb := 1.0
	for i in count:
		var t := float(i) / RATE
		if i % 90 == 0:
			crumb = lerpf(1.0, rng.randf() * 1.7, kind.grain)
		low = lerpf(low, rng.randf_range(-1, 1), hiss[2])
		lower = lerpf(lower, low, 0.6)
		# Soft grounds give way for a moment before they answer.
		var press := minf(t * (90.0 if kind.grain > 0.5 or ground == "agua" else 700.0), 1.0)
		var value: float = lower * hiss[0] * exp(-hiss[1] * t) * crumb * press / sqrt(hiss[2])
		value += sin(TAU * thump[0] * drift * t * (1.0 - 0.9 * t)) * thump[1] * weight * exp(-thump[2] * t)
		value += sin(TAU * ring[0] * drift * t) * ring[1] * exp(-ring[2] * t)
		value += (sin(TAU * 1710 * drift * t) + 0.6 * sin(TAU * 2630 * drift * t)) * iron * exp(-85 * t)
		if ground == "agua":
			value += sin(TAU * (420 + 900 * t) * drift * t) * 0.16 * maxf(0, sin(t * 46)) * exp(-9 * t)
		dry[i] = value
	var delay := int(RATE * 0.055)
	var top := 0.0001
	for i in count:
		# Backwards, so that the echo is of the step and not of itself.
		var k := count - 1 - i
		dry[k] = (dry[k] + (dry[k - delay] * kind.echo if k >= delay else 0.0)) * minf(float(i) / 400, 1.0) * minf(float(k) / 12, 1.0)
		top = maxf(top, absf(dry[k]))
	var scale_to: float = kind.peak * (1.35 if hoof else 1.0) / top
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(dry[i] * scale_to * 32000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	return clip
