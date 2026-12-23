extends RefCounted
## The minds in a sword fight: whom each one goes for and where he stands.
## melee.gd asks; blows, damage and collisions are its business, not this one's.
##
## Everybody weighs the opponents again every moment. The cost of each is his
## distance in metres, less whatever draws the eye: who struck last, who is
## reeling, who is weak, whoever nobody is minding.

const Fighter = preload("res://scripts/combat/fighter.gd")
## By role. "bold" hurries the next blow, "cunning" looks for the weak and the
## open, "caution" keeps the wounded at a distance.
const MANNERS := {
	"Corvo": {"bold": 1.15, "cunning": 0.3, "caution": 0.1},
	"Salteador": {"bold": 1.0, "cunning": 1.0, "caution": 0.5},
	"Desertor": {"bold": 0.85, "cunning": 0.5, "caution": 1.0},
	"Caçador": {"bold": 1.1, "cunning": 0.8, "caution": 0.2},
	"Companheiro": {"bold": 1.0, "cunning": 0.5, "caution": 0.0}}
const THINK := 0.8
## Within reach of a blow, waiting for a turn, and waiting while wounded.
const CLOSE := 1.6
const RING := 2.6
const APART := 3.6
## How far from the middle of the fight anyone lets himself be drawn.
const LEASH := 4.5
## While she has company, no more than this many go for her at once.
const ON_HER := 2

var hero: Fighter
var foes: Array
var allies: Array
var centre: Vector3


func _init(lady: Fighter, enemies: Array, friends: Array, middle: Vector3) -> void:
	hero = lady
	foes = enemies
	allies = friends
	centre = middle
	for i in foes.size():
		foes[i].side = -1.0 if i % 2 else 1.0
		foes[i].mood = 0.1 * i
	for i in allies.size():
		allies[i].side = 1.0 if i % 2 else -1.0
		allies[i].mood = 0.1 * i


## Lets everybody think again when his moment comes, or at once when the one he
## faced is down. Nobody changes his mind halfway through a blow.
func update(dt: float) -> void:
	for who: Fighter in foes + allies:
		who.mood -= dt
		who.grudge_ago += dt
		if not who.up() or who.state in ["windup", "strike"]:
			continue
		if who.aim == null or not who.aim.up() or who.mood <= 0:
			who.mood = THINK
			who.aim = choose(who)
	# She always has someone to face: the nearest turns to her.
	if hero.up() and minding(hero) == 0:
		var near: Fighter = null
		for foe: Fighter in foes:
			if foe.up() and foe.state not in ["windup", "strike"] and (near == null or gap(foe, hero) < gap(near, hero)):
				near = foe
		if near:
			near.aim = hero
			near.mood = THINK * 2


## The opponent that costs [param who] the least.
func choose(who: Fighter) -> Fighter:
	var best: Fighter = null
	var least := INF
	for other: Fighter in foes if who in allies else [hero] + allies:
		if not other.up():
			continue
		var price := cost(who, other)
		if price < least:
			least = price
			best = other
	return best


## What going for [param other] costs, in metres; the least wins.
func cost(who: Fighter, other: Fighter) -> float:
	var manner: Dictionary = manners(who)
	var price := gap(who, other)
	if other == who.aim:
		price -= 1.2
	if other == who.grudge and who.grudge_ago < 4:
		price -= 2.5
	if other.state == "reel":
		price -= 1.5 * manner.cunning
	price -= 2.0 * manner.cunning * (1.0 - float(other.health) / Fighter.FULL)
	var rivals := minding(other, who)
	price += 1.6 * rivals
	if who in allies:
		# Hers is hers, unless she is losing or has more than one on her.
		if other.aim == hero:
			if minding(hero) > 1 or hero.health < 45:
				price -= 3.0
			else:
				price += 2.5
	elif other == hero and rivals >= ON_HER and allies.any(func(friend: Fighter) -> bool: return friend.up()):
		price += 20.0
	return price


## How many have [param other] in mind, leaving out [param besides].
func minding(other: Fighter, besides: Fighter = null) -> int:
	var count := 0
	for who: Fighter in allies if other in foes else foes:
		count += int(who != besides and who.up() and who.aim == other)
	return count


## May this foe strike now? Those who go for her take turns, and none strikes
## from behind her back.
func turn_of(foe: Fighter) -> bool:
	if foe.aim != hero:
		return true
	for other: Fighter in foes:
		if other != foe and other.aim == hero and other.state in ["windup", "strike"]:
			return false
	return true


func in_sight(foe: Fighter) -> bool:
	return foe.aim != hero or hero.forward().dot(flat(foe, hero).normalized()) > -0.1


## Where he wants to go, in metres per second: in for the blow, out again
## after it, around his opponent while he waits, to the side nobody holds.
func motion(who: Fighter) -> Vector3:
	var other: Fighter = who.aim
	if other == null:
		return Vector3.ZERO
	var manner: Dictionary = manners(who)
	var way := -flat(who, other)
	var distance := way.length()
	way = way.normalized()
	var ready := who.wait < 0.5 and turn_of(who)
	var near := CLOSE if ready else RING
	if not ready and who.health < 40:
		near = lerpf(RING, APART, manner.caution)
	var error := distance - near
	var speed := 0.0
	if absf(error) > 0.15:
		speed = 2.6 if error > 0 else -1.5
	var step := way * speed
	if not ready or not in_sight(who):
		who.side = open_side(who, way)
		step += way.cross(Vector3.UP) * who.side * (0.9 if in_sight(who) else 2.0)
	# The fight stays where it began.
	var home := (centre - who.actor.global_position) * Vector3(1, 0, 1)
	if home.length() > LEASH:
		step += home.normalized() * minf(home.length() - LEASH, 1.0) * 2.4
	return step


## The side away from the nearest comrade after the same opponent, so that they
## come from different directions.
func open_side(who: Fighter, way: Vector3) -> float:
	var nearest := 2.4
	var side := who.side
	for mate: Fighter in allies if who in allies else foes:
		if mate == who or not mate.up() or mate.aim != who.aim:
			continue
		var offset := flat(mate, who)
		if offset.length() < nearest:
			nearest = offset.length()
			side = -1.0 if way.cross(Vector3.UP).dot(offset) > 0 else 1.0
	return side


func manners(who: Fighter) -> Dictionary:
	return MANNERS.get("Companheiro" if who in allies else who.role, MANNERS["Salteador"])


## From [param whom] to [param who], on the ground.
func flat(who: Fighter, whom: Fighter) -> Vector3:
	return (who.actor.global_position - whom.actor.global_position) * Vector3(1, 0, 1)


func gap(who: Fighter, whom: Fighter) -> float:
	return flat(who, whom).length()
