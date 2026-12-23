extends Node3D
## A sword fight on foot. Eleonora faces her foes one blow at a time; each
## companion holds one of them. Nobody bleeds: the beaten fall and stay down.
## Cuts: mouse left or E. Guard: mouse right or Q, and raising it just before
## the blow parries. Space steps out of the way.

const Actor = preload("res://scripts/characters/actor.gd")
const Fighter = preload("res://scripts/combat/fighter.gd")
const REACH := 2.05
const PARRY := 0.24
## The camera stands off the line between the two, on the side of her sword.
## Armor by role; hers grows with each defeat.
const ARMOR := {"Corvo": 15.0, "Salteador": 10.0, "Desertor": 22.0, "Caçador": 28.0}
const HER_ARMOR := 15.0
## Foes hit a little softer than she does.
const FOE_FORCE := 0.8
const LEAN := -0.45
const CENTRE := Vector3(0, 0, -3)
const HALF := Vector3(3.9, 0, 9)

var game: Node
var hero: Fighter
var foes: Array = []
var allies: Array = []
## Ally index by foe index: who holds whom.
var held := {}
var result := ""
var ending := 0.0
var target: Fighter
var pressed := {}
var stop := 0.0
var turn := 0
var parries := 0
var title := ""
var rng := RandomNumberGenerator.new()
var speaker := AudioStreamPlayer.new()
var sounds := {}


## `ease` grows with each defeat: foes telegraph longer and she lasts longer.
func begin(owner_game: Node, count: int, friends: Array, ease: int, role: String = "Corvo", foe_name: String = "Corvo de Pedra") -> void:
	game = owner_game
	title = foe_name
	game.view.shoulder = 0.35
	game.view.zoom = 4.6
	game.view.pitch = -0.24
	game.view.yaw = LEAN
	rng.randomize()
	add_child(speaker)
	hero = Fighter.new(game.hero, false)
	hero.armor = HER_ARMOR + 8.0 * mini(ease, 3)
	for i in count:
		var person := Actor.new(role)
		person.scale *= [1.0, 1.05, 0.96, 1.02][i % 4]
		add_child(person)
		person.position = Vector3([0.0, -2.6, 2.6, -1.2][i % 4], 0, -6.0 - 0.5 * (i % 3))
		var foe := Fighter.new(person, true)
		foe.armor = ARMOR.get(role, 15.0)
		foe.windup = 0.72 + 0.14 * mini(ease, 3)
		foe.strike = 0.16
		foe.recover = 0.75
		foe.wait = 1.2 + 0.8 * i
		foes.append(foe)
	for i in friends.size():
		var friend := Fighter.new(friends[i], false)
		friend.windup = 0.4
		friend.recover = 0.7
		friend.wait = 0.8
		allies.append(friend)
		# The first foe is always hers.
		if i + 1 < foes.size():
			held[i + 1] = i
	for key in ["cut", "ward", "step"]:
		pressed[key] = true


func fresh(name_of: String, down: bool) -> bool:
	var was: bool = pressed[name_of]
	pressed[name_of] = down
	return down and not was


## One tick of the whole fight.
func step(dt: float) -> void:
	if stop > 0:
		# A few frames of weight on every hit.
		stop -= dt
		return
	command(dt)
	for i in foes.size():
		think(i, dt)
	for i in allies.size():
		assist(i, dt)
	settle(dt)
	if result == "" and not hero.up():
		ending += dt
		if ending > 1.4: result = "lost"
	elif result == "" and foes.all(func(foe: Fighter) -> bool: return not foe.up()):
		ending += dt
		if ending > 1.4: result = "won"


# --- her ---------------------------------------------------------------------


## Reads the player's keys into cuts, guards and steps.
func command(dt: float) -> void:
	hero.tick(dt)
	var body: CharacterBody3D = game.body
	var cut := fresh("cut", Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_E))
	var ward := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_Q)
	var side := fresh("step", Input.is_key_pressed(KEY_SPACE))
	target = nearest(body.position)
	var dir := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0, float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP, game.view.yaw - LEAN)
	if side and hero.state in ["guard", "ward", "recover"] and hero.breath >= 20:
		hero.breath -= 20
		hero.enter("dodge", 0.36)
		hero.slide = dir if dir.length() > 0 else -hero.forward()
	elif cut and hero.breath >= 12 and (hero.idle() or hero.state == "recover" and hero.t > 0.08 and hero.cut < 2):
		hero.breath -= 12
		hero.swing()
		play("air")
	elif hero.idle():
		if ward and hero.state == "guard":
			hero.enter("ward")
		elif not ward and hero.state == "ward":
			hero.enter("guard")
	var speed := 3.3
	match hero.state:
		"ward": speed = 1.7
		"windup", "strike": speed = 0.9
		"recover": speed = 1.8
		"reel", "down": speed = 0.0
	var motion := dir * speed
	if hero.state == "dodge":
		motion = hero.slide * 6.2 * (1.0 - 0.6 * hero.t / hero.length)
	elif hero.state == "strike" and target and gap(body.position, target) > 1.45:
		motion += hero.forward() * 2.6
	motion += hero.push
	body.velocity = Vector3(motion.x, body.velocity.y - 18 * dt, motion.z)
	body.move_and_slide()
	body.position.x = clampf(body.position.x, CENTRE.x - HALF.x - 1, CENTRE.x + HALF.x + 1)
	body.position.z = clampf(body.position.z, CENTRE.z - HALF.z, CENTRE.z + HALF.z)
	if target and hero.up() and hero.state != "dodge":
		face(game.hero, target.actor.global_position, dt * 9)
		# The camera leans toward the fight; the mouse still leads.
		var to: Vector3 = target.actor.global_position - body.position
		game.view.yaw = lerp_angle(game.view.yaw, atan2(-to.x, -to.z) + LEAN, minf(dt * 1.4, 1))
	if hero.biting():
		hero.landed = true
		for foe: Fighter in foes:
			if foe.up() and reaches(hero, foe):
				strike_foe(hero, foe)
				break
	var travel := body.get_real_velocity()
	game.hero.animate(Vector2(travel.x, travel.z).length(), dt)
	game.follow(dt)


## The foe she faces, preferring one that no companion is holding.
func nearest(from: Vector3) -> Fighter:
	var best: Fighter = null
	var distance := INF
	for i in foes.size():
		var foe: Fighter = foes[i]
		if not foe.up():
			continue
		# Prefer whoever is not already busy with a companion.
		var d := gap(from, foe) + (2.5 if held.has(i) else 0.0)
		if d < distance:
			distance = d
			best = foe
	return best


func gap(from: Vector3, who: Fighter) -> float:
	var offset := who.actor.global_position - from
	return Vector2(offset.x, offset.z).length()


func face(person: Node3D, point: Vector3, weight: float) -> void:
	var offset := point - person.global_position
	person.rotation.y = lerp_angle(person.rotation.y, atan2(offset.x, offset.z), minf(weight, 1))


func reaches(who: Fighter, whom: Fighter) -> bool:
	var offset := whom.actor.global_position - who.actor.global_position
	offset.y = 0
	return offset.length() < REACH and who.forward().dot(offset.normalized()) > 0.45


# --- them --------------------------------------------------------------------


## A foe's choices: close in, wait his turn, strike, recover.
func think(i: int, dt: float) -> void:
	var foe: Fighter = foes[i]
	foe.tick(dt)
	if foe.push.length() > 0.1:
		shift(foe, foe.push, dt)
	var opponent: Fighter = allies[held[i]] if held.has(i) else hero
	foe.pace = 0
	if foe.up():
		var goal := opponent.actor.global_position
		var distance := gap(foe.actor.global_position, opponent)
		if foe.state != "strike":
			face(foe.actor, goal, dt * (3.0 if foe.state == "windup" else 7.0))
		if foe.idle():
			foe.wait -= dt
			# One blow at a time: the rest circle until their turn.
			var mine: bool = held.has(i) or busy() == null
			var near := 1.6 if mine and foe.wait < 0.5 else 3.3
			var way := (goal - foe.actor.global_position) * Vector3(1, 0, 1)
			var want := signf(distance - near) if absf(distance - near) > 0.15 else 0.0
			var drift := way.normalized().cross(Vector3.UP) * (0.5 if i % 2 else -0.5)
			shift(foe, way.normalized() * want * 2.4 + (drift if near > 2 else Vector3.ZERO), dt)
			if mine and foe.wait <= 0 and distance < REACH - 0.15 and opponent.up() and result == "" and ending == 0:
				foe.enter("windup", foe.windup)
				foe.cut = [0, 2, 1][rng.randi() % 3]
				foe.wait = rng.randf_range(1.0, 2.0)
		if foe.biting():
			foe.landed = true
			if reaches(foe, opponent):
				if opponent == hero:
					strike_hero(foe)
				else:
					# Companions always turn the blow aside.
					opponent.enter("ward")
					clash(opponent)
	foe.actor.animate(foe.pace, dt)


## The foe now striking at her, so that only one does at a time.
func busy() -> Fighter:
	for i in foes.size():
		if not held.has(i) and foes[i].state in ["windup", "strike"]:
			return foes[i]
	return null


## Moves someone without letting bodies overlap or leave the ground.
func shift(who: Fighter, motion: Vector3, dt: float) -> void:
	for other: Fighter in foes + allies + [hero]:
		if other != who and other.up():
			var apart := (who.actor.global_position - other.actor.global_position) * Vector3(1, 0, 1)
			if apart.length() < 1.15:
				motion += apart.normalized() * 2.0
	who.actor.position += motion * dt
	who.actor.position.x = clampf(who.actor.position.x, -HALF.x, HALF.x)
	who.actor.position.z = clampf(who.actor.position.z, CENTRE.z - HALF.z, CENTRE.z + HALF.z)
	who.pace = motion.length()


## A companion holds one foe: keeps him busy, seldom fells him.
func assist(i: int, dt: float) -> void:
	var friend: Fighter = allies[i]
	friend.tick(dt)
	friend.pace = 0
	var foe: Fighter = null
	for k: int in held:
		if held[k] == i:
			foe = foes[k]
	if foe == null or not foe.up():
		if friend.state == "ward": friend.enter("guard")
		friend.actor.animate(0, dt)
		return
	face(friend.actor, foe.actor.global_position, dt * 7)
	var distance := gap(friend.actor.global_position, foe)
	if friend.state == "ward" and friend.t > 0.5:
		friend.enter("guard")
	if friend.idle():
		friend.wait -= dt
		if distance > 1.7:
			shift(friend, (foe.actor.global_position - friend.actor.global_position).normalized() * 2.6, dt)
		elif friend.wait <= 0:
			friend.swing()
			friend.wait = rng.randf_range(1.8, 3.0)
	if friend.biting():
		friend.landed = true
		if reaches(friend, foe):
			if rng.randf() < 0.5:
				strike_foe(friend, foe)
			else:
				clash(foe)
	friend.actor.animate(friend.pace, dt)


# --- blows -------------------------------------------------------------------


## A foe's blow lands: missed, parried, blocked or taken.
func strike_hero(foe: Fighter) -> void:
	if hero.safe > 0 or not hero.up() or hero.state == "dodge":
		return
	var toward := (foe.actor.global_position - hero.actor.global_position) * Vector3(1, 0, 1)
	if hero.state == "ward" and hero.forward().dot(toward.normalized()) > 0.2:
		clash(hero)
		if hero.guarding < PARRY:
			parries += 1
			foe.enter("reel", 1.5)
			return
		hero.breath -= 24
		hero.push = -toward.normalized() * 1.8
		if hero.breath < 0:
			hero.breath = 0
			hero.enter("reel", 0.7)
		return
	hero.health = maxi(0, hero.health - Fighter.damage(Fighter.FORCE[foe.cut] * FOE_FORCE, hero.armor))
	hero.impact(foe.actor.global_position, 3.6, 0.9)
	stop = 0.07
	play("thud")
	hero.enter("reel" if hero.health > 0 else "down", 0.45)


## Her blow, or a companion's, lands on a foe.
func strike_foe(who: Fighter, foe: Fighter) -> void:
	if foe.safe > 0:
		return
	# Two hits in a row and he covers up, so a fight is never one long flurry.
	var open: bool = foe.state == "reel" and foe.length > 1.0
	if foe.hurt_ago > 1.6:
		foe.hurt = 0
	if not open and (foe.hurt >= 2 or foe.idle() and rng.randf() < 0.22):
		clash(foe)
		foe.hurt = 0
		# The answer comes quicker than his own attacks: mashing costs her.
		foe.enter("windup", foe.windup * 0.62)
		foe.cut = 0
		foe.firm = true
		return
	# An open foe has no guard: the armor counts for nothing.
	foe.health = maxi(0, foe.health - Fighter.damage(Fighter.FORCE[who.cut], 0.0 if open else foe.armor))
	foe.hurt += 1
	foe.hurt_ago = 0
	# The third cut of a run throws him further; an open foe stays within reach.
	var holds := foe.firm and foe.health > 0
	foe.impact(who.actor.global_position, 0.0 if holds else (1.8 if open else (4.8 if who.cut == 2 else 3.2)), 0.2)
	stop = 0.05
	play("thud")
	spark(foe, Color("d8c9b0"))
	if foe.health <= 0:
		foe.enter("down")
	elif not holds:
		foe.enter("reel", maxf(foe.length - foe.t, 0.3) if open else 0.42)


func clash(who: Fighter) -> void:
	stop = 0.05
	play("clang")
	spark(who, Color("ffd27a"))


## After the blows: who is down, who is free, and whether it is over.
func settle(dt: float) -> void:
	turn += 1
	if hero.state == "down":
		game.hero.rotation.x = -PI / 2 * smoothstep(0, 0.7, hero.t)
	for i in held.keys():
		if not foes[i].up():
			held.erase(i)
	# A free companion takes another foe, but always leaves her one.
	var hers := []
	for i in foes.size():
		if foes[i].up() and not held.has(i):
			hers.append(i)
	for i in allies.size():
		if hers.size() > 1 and i not in held.values():
			held[hers.pop_back()] = i


## A short burst of particles where blades meet.
func spark(who: Fighter, dye: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var burst := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.02, 0.02, 0.09)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = dye
	mesh.material = glow
	burst.mesh = mesh
	burst.one_shot = true
	burst.explosiveness = 1
	burst.amount = 14
	burst.lifetime = 0.35
	burst.spread = 80
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 4.0
	add_child(burst)
	burst.global_position = who.actor.global_position + Vector3.UP * 1.25 + who.forward() * 0.45
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


# --- sound -------------------------------------------------------------------


func play(id: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not sounds.has(id):
		sounds[id] = make(id)
	speaker.stream = sounds[id]
	speaker.volume_db = game.music.volume_db + (2.0 if id != "air" else -6.0)
	speaker.pitch_scale = rng.randf_range(0.93, 1.08)
	speaker.play()


## Writes the samples of a sound: "clang", "thud" or "air".
func make(id: String) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * {"clang": 0.5, "thud": 0.22, "air": 0.2}[id])
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var low := 0.0
	for i in count:
		var s := float(i) / rate
		var hiss := rng.randf_range(-1, 1)
		low = lerpf(low, hiss, 0.12)
		var v := 0.0
		match id:
			"clang": v = (sin(TAU * 1870 * s) + 0.7 * sin(TAU * 2790 * s) + 0.5 * sin(TAU * 4130 * s)) * 0.22 * exp(-9 * s) + hiss * 0.3 * exp(-70 * s)
			"thud": v = sin(TAU * (110 - 150 * s) * s) * 0.7 * exp(-18 * s) + low * 0.9 * exp(-26 * s)
			"air": v = low * 0.8 * sin(PI * s / 0.2)
		bytes.encode_s16(i * 2, int(clampf(v, -1, 1) * 30000))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = rate
	clip.data = bytes
	return clip


func hud() -> String:
	var text := "Eleonora   " + hero.marks()
	text += "     Fôlego   " + "▮".repeat(ceili(hero.breath / 20)) + "▯".repeat(5 - ceili(hero.breath / 20))
	if target:
		text += "\n" + title + "   " + target.marks()
	return text + "\nClique ou E   Golpe     Botão direito ou Q   Guarda     Espaço   Esquiva"


## Gives the bodies back as they were.
func leave() -> void:
	game.view.shoulder = 0.0
	hero.leave()
	game.hero.rotation.x = 0
	for friend: Fighter in allies:
		friend.leave()
