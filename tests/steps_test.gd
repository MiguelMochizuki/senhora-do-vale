extends SceneTree
## The sound of steps: each ground's samples, and when and where feet land.
## With --wav, writes build/passos.wav with every ground in turn, to listen.

const Steps = preload("res://scripts/core/steps.gd")
const Horse = preload("res://scripts/characters/horse.gd")
const ORDER := ["marmore", "tapete", "pedra", "madeira", "terra", "neve", "agua"]

var failures := 0
var falls: Array = []


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FALHA: ", what)


func samples(clip: AudioStreamWAV) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in clip.data.size() / 2:
		out.append(clip.data.decode_s16(i * 2) / 32768.0)
	return out


## Loudness of one frequency (Goertzel).
func tone(wave: PackedFloat32Array, hz: float) -> float:
	var turn := 2 * cos(TAU * hz / Steps.RATE)
	var a := 0.0
	var b := 0.0
	for value in wave:
		var c := value + turn * a - b
		b = a
		a = c
	return a * a + b * b - turn * a * b


## Where the weight of the sound lies, in Hz.
func brightness(wave: PackedFloat32Array) -> float:
	var total := 0.0
	var sum := 0.0
	for k in 60:
		var hz := 60.0 * pow(130.0, k / 59.0)
		var level := tone(wave, hz) * hz
		total += level
		sum += level * hz
	return sum / total


## No sound clips, clicks at its end or repeats another.
func sounds() -> void:
	var bright := {}
	var seen := {}
	var slowest := 0
	for ground: String in Steps.GROUNDS:
		for hoof: bool in [false, true]:
			for variant in Steps.VARIANTS:
				var before := Time.get_ticks_usec()
				var clip := Steps.write(ground, hoof, variant)
				slowest = maxi(slowest, Time.get_ticks_usec() - before)
				var wave := samples(clip)
				var peak := 0.0
				for value in wave:
					peak = maxf(peak, absf(value))
				var id := "%s %s %d" % [ground, hoof, variant]
				check(peak > 0.12 and peak < 0.97, "Volume de %s: %.2f" % [id, peak])
				check(absf(wave[0]) < 0.02 and absf(wave[-1]) < 0.02, "Estalo nas pontas de " + id)
				check(not seen.has(clip.data), "Som repetido: " + id)
				seen[clip.data] = true
				if not hoof and variant == 0:
					bright[ground] = brightness(wave)
					print("%-8s pico %.2f  brilho %4.0f Hz  %.2f s" % [ground, peak, bright[ground], wave.size() / float(Steps.RATE)])
	print("Som mais demorado de escrever: %.1f ms" % (slowest / 1000.0))
	check(bright.marmore > bright.pedra and bright.pedra > bright.terra and bright.terra > bright.tapete, "Os chãos soam parecidos")
	check(bright.neve > bright.terra, "Neve abafada demais")


func press(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func wait(frames: int) -> void:
	for i in frames:
		await physics_frame


## She walks, runs, jumps and stands in the Eyrie.
func walks() -> void:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.start()
	game.resume()
	game.steps.heard.connect(func(who: Node3D, ground: String, force: float) -> void:
		if who == game.hero:
			falls.append([ground, force]))
	game.body.position = Vector3(0, 0.02, 12)
	game.view.yaw = 0
	await wait(30)
	falls.clear()
	await wait(60)
	check(falls.is_empty(), "Passos parada: %d" % falls.size())
	press("move_forward", true)
	if DisplayServer.get_name() != "headless":
		# With a window: what really comes out, without the music.
		game.music.stop()
		await wait(40)
		var loudest := -200.0
		for i in 60:
			await wait(1)
			loudest = maxf(loudest, AudioServer.get_bus_peak_volume_left_db(0, 0))
		print("Passos na saída de som: %.1f dB" % loudest)
		check(loudest > -40 and loudest < -3, "Passos inaudíveis ou altos demais")
		falls.clear()
	await wait(120)
	var walking := falls.duplicate()
	check(walking.size() >= 5 and walking.size() <= 9, "Passos em 2 s andando: %d" % walking.size())
	check(walking.all(func(one: Array) -> bool: return one[0] == "tapete"), "A passadeira devia abafar")
	falls.clear()
	press("run", true)
	await wait(90)
	press("run", false)
	press("move_forward", false)
	check(falls.size() >= 4 and falls[-1][1] > walking[-1][1] + 0.2, "Correr devia soar mais forte")
	await wait(30)
	game.body.position = Vector3(3.2, 0.02, 4)
	await wait(10)
	falls.clear()
	press("move_forward", true)
	await wait(50)
	press("move_forward", false)
	check(falls.size() >= 2 and falls[-1][0] == "marmore", "Fora da passadeira é mármore: " + str(falls))
	await wait(30)
	falls.clear()
	press("jump", true)
	await wait(6)
	press("jump", false)
	await wait(60)
	check(falls.size() == 1 and falls[0][1] == 1.0, "Um pouso por pulo: " + str(falls))
	# A horse at a trot beside her: four hooves a stride, never a rattle.
	var beats := [0]
	var horse := Horse.new()
	game.add_child(horse)
	horse.global_position = game.body.position
	game.steps.heard.connect(func(who: Node3D, _ground: String, _force: float) -> void:
		if who == horse:
			beats[0] += 1)
	for i in 120:
		horse.animate(7.5, 1.0 / 60)
		await physics_frame
	check(beats[0] >= 11 and beats[0] <= 17, "Cascos em 2 s: %d" % beats[0])
	beats[0] = 0
	for i in 60:
		horse.animate(0, 1.0 / 60)
		await physics_frame
	check(beats[0] == 0, "Cascos com o cavalo parado")
	# Whoever is far away is not heard.
	horse.global_position += Vector3(0, 0, -40)
	for i in 30:
		horse.animate(7.5, 1.0 / 60)
		await physics_frame
	check(beats[0] == 0, "Cascos longe demais")
	game.queue_free()
	await wait(3)


## Every place names a ground that has a sound.
func places() -> void:
	var lands := {
		"res://scripts/missions/road/road_land.gd": ["portoes", "montanhas", "passagem", "estalagem", "corvo", "gemeas", "gargalo", "fosso", "estrada"],
		"res://scripts/missions/wall/wall_land.gd": ["latidos", "fogueira", "segredo", "trilha", "sal", "norte", "toupeira"],
		"res://scripts/missions/castle_black/castle_land.gd": ["patio", "gabinete", "biblioteca", "quarto", "escada", "torre", "alto"],
		"res://scripts/missions/eyrie/passage.gd": ["pedra", "criptas", "muralha"],
		"res://scripts/missions/winterfell/winter_room.gd": ["Cozinha", "Canil", "Quarto das crianças", "Solar"],
	}
	var used := {}
	for path: String in lands:
		var land: Node3D = load(path).new()
		for kind: String in lands[path]:
			land.kind = kind
			for x in range(-8, 9):
				for y in [0, -5, 13, 60]:
					var ground: String = land.ground(Vector3(x, y, -12))
					used[ground] = true
					check(ground in Steps.GROUNDS, "Chão sem som: " + ground)
		for part: String in ["walls", "body", "gate"]:
			if part in land:
				land.get(part).free()
		land.free()
	for ground: String in ["madeira", "agua", "neve", "terra", "pedra"]:
		check(used.has(ground), "Chão que nenhum lugar usa: " + ground)


## Six steps on each ground, then four hooves, half a second apart in between.
func demo() -> void:
	var bytes := PackedByteArray()
	var pause := func(seconds: float) -> void:
		var gap := PackedByteArray()
		gap.resize(int(Steps.RATE * seconds) * 2)
		bytes.append_array(gap)
	for ground: String in ORDER:
		for i in 10:
			var hoof := i >= 6
			var clip := Steps.write(ground, hoof, i % 3)
			bytes.append_array(clip.data)
			pause.call(maxf(0.02, (0.2 if hoof else 0.34) - clip.data.size() / 2.0 / Steps.RATE))
		pause.call(0.7)
	var whole := AudioStreamWAV.new()
	whole.format = AudioStreamWAV.FORMAT_16_BITS
	whole.mix_rate = Steps.RATE
	whole.data = bytes
	whole.save_to_wav("res://build/passos.wav")


func run() -> void:
	sounds()
	places()
	await walks()
	if "--wav" in OS.get_cmdline_user_args():
		demo()
	print("Passos: %d falhas" % failures)
	quit(failures)
