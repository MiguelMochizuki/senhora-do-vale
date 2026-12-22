extends AudioStreamPlayer
## Wind and a harp phrase, written as samples at start-up and looped.

const RATE := 16000


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 181
	var bytes := PackedByteArray()
	bytes.resize(RATE * 16 * 2)
	var wind := 0.0
	var notes := [293.66, 440.0, 523.25, 392.0, 349.23, 329.63, 220.0, 261.63]
	for i in RATE * 16:
		var t := float(i) / RATE
		var u := fmod(t, 2)
		wind = 0.962 * wind + 0.038 * rng.randf_range(-1, 1)
		var phase: float = u * TAU * notes[int(t / 2)]
		var harp := (sin(phase) + 0.33 * sin(phase * 2.002) + 0.12 * sin(phase * 3)) * exp(-2.7 * u) * minf(u * 80, 1)
		var air := wind * (0.44 + 0.2 * sin(t * TAU / 8))
		var drone := sin(TAU * 147 * t) * 0.022
		bytes.encode_s16(i * 2, int((air + harp * 0.13 + drone) * 30000 * minf(minf(t, 16 - t) * 10, 1)))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	clip.loop_end = RATE * 16
	stream = clip
	play()
