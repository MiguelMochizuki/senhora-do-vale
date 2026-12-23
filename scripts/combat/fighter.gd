extends RefCounted
## One person in a sword fight: state, timing and the pose of arm and blade.
## Knows nothing about who fights whom; melee.gd decides that.
## The weapon hand is the left, the hand of Eleonora's archery glove.

const Delivery = preload("res://scripts/characters/gesture.gd")
const REST := [Vector3(0.22, 1.10, 0.36), Vector3(-0.25, 0.85, 0.45)]
const WARD := [Vector3(0.12, 1.24, 0.40), Vector3(-0.95, 0.32, 0.12)]
const REEL := [Vector3(0.44, 0.95, 0.02), Vector3(0.5, -0.4, -0.5)]
const FULL := 100
## Force of the three cuts of a run: the last is the heavy one.
const FORCE := [36.0, 36.0, 46.0]
## Each cut goes from one wrist-and-blade pose to another, by way of the front.
const CUTS := [
	[[Vector3(0.44, 1.36, 0.04), Vector3(0.7, 0.6, -0.4)], [Vector3(-0.12, 1.0, 0.36), Vector3(-0.7, -0.1, 0.7)]],
	[[Vector3(-0.14, 1.2, 0.28), Vector3(-0.9, 0.3, -0.1)], [Vector3(0.42, 1.12, 0.34), Vector3(0.7, 0.0, 0.7)]],
	[[Vector3(0.2, 1.6, 0.0), Vector3(0.0, 0.5, -0.85)], [Vector3(0.1, 0.98, 0.38), Vector3(0.0, -0.25, 0.97)]],
]

static var GLARE := glare()

var actor: Node3D
var blade := Node3D.new()
var edge := StandardMaterial3D.new()
var state := "guard"
var t := 0.0
var length := 0.0
var cut := 0
var landed := false
var health := FULL
var armor := 15.0
var breath := 100.0
## Seconds each phase of a cut takes.
var windup := 0.18
var strike := 0.13
var recover := 0.3
var guarding := 0.0
var safe := 0.0
var hurt := 0
var hurt_ago := 9.0
var wait := 1.0
## The answer after covering up: blows hurt but no longer interrupt it.
var firm := false
var slide := Vector3.ZERO
## Speed left from a blow, in m/s; fades on its own.
var push := Vector3.ZERO
var flash := 0.0
var pace := 0.0
## What goes through this one's mind; tactics.gd fills it in.
var role := ""
var aim: RefCounted
## Who struck last, and how many seconds ago.
var grudge: RefCounted
var grudge_ago := 9.0
var mood := 0.0
var side := 1.0


func _init(person: Node3D, axe: bool) -> void:
	actor = person
	actor.add_child(blade)
	actor.stance = pose
	edge.albedo_color = Color("aab4c2")
	edge.metallic = 0.4
	edge.roughness = 0.35
	if axe:
		part(Vector3(0, 0.24, 0), Vector3(0.035, 0.72, 0.035), "4d3526")
		part(Vector3(0, 0.52, 0.09), Vector3(0.03, 0.2, 0.17), "")
	else:
		part(Vector3(0, -0.02, 0), Vector3(0.03, 0.18, 0.03), "3a2a24")
		part(Vector3(0, 0.08, 0), Vector3(0.035, 0.03, 0.2), "c69245")
		part(Vector3(0, 0.46, 0), Vector3(0.014, 0.74, 0.05), "")


static func glare() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.disable_fog = true
	paint.albedo_color = Color(0.2, 0.12, 0.08)
	return paint


func part(at: Vector3, size: Vector3, dye: String) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = at
	if dye:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(dye)
		item.material_override = paint
	else:
		item.material_override = edge
	blade.add_child(item)


## Changes state. [param seconds] is how long it lasts, 0 for open-ended.
func enter(what: String, seconds: float = 0.0) -> void:
	state = what
	t = 0
	length = seconds
	landed = false
	firm = false


## A blow taken: thrown away from [param from], pale for an instant and out of
## reach of a second blow for [param seconds].
func impact(from: Vector3, force: float, seconds: float) -> void:
	push = ((actor.global_position - from) * Vector3(1, 0, 1)).normalized() * force
	safe = seconds
	flash = 0.09
	tint(GLARE)


## What a blow of this force takes from someone with this armor. Not linear:
## each point of armor is worth less than the one before, and a heavy blow
## gains more than its force, so nobody is ever invulnerable.
static func damage(force: float, shield: float) -> int:
	return maxi(1, roundi(force * force / (force + shield)))


## Health as five marks; the last one only goes out with the last point.
func marks() -> String:
	var lit := maxi(signi(health), roundi(health * 5.0 / FULL))
	return "◆".repeat(lit) + "◇".repeat(5 - lit)


func tint(paint: Material) -> void:
	for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = paint


func swing() -> void:
	cut = (cut + 1) % 3 if state == "recover" else 0
	enter("windup", windup)


func up() -> bool:
	return state != "down"


func idle() -> bool:
	return state in ["guard", "ward"]


func forward() -> Vector3:
	return actor.global_basis.z.normalized()


## Advances timers, breath and the state's natural end.
func tick(dt: float) -> void:
	t += dt
	safe = maxf(0, safe - dt)
	hurt_ago += dt
	push *= exp(-9 * dt)
	if flash > 0:
		flash -= dt
		if flash <= 0:
			tint(null)
	guarding = guarding + dt if state == "ward" else 0.0
	if state not in ["ward", "windup", "strike"]:
		breath = minf(100, breath + 26 * dt)
	match state:
		"windup":
			if t >= length: enter("strike", strike)
		"strike":
			if t >= length: enter("recover", recover * (1.6 if cut == 2 else 1.0))
		"recover", "reel", "dodge":
			if t >= length: enter("guard")
	# A glint on the edge just before the blow: the moment to parry.
	edge.emission_enabled = state == "windup" and length > 0.4 and length - t < 0.28
	edge.emission = Color("ffd9a0")
	edge.emission_energy_multiplier = 1.6


## The moment of the strike when the edge crosses the front.
func biting() -> bool:
	return state == "strike" and not landed and t >= length * 0.45


## Hand and blade between two poses, swung in front of the body and never
## through it.
func arc(from: Array, to: Array, u: float) -> Array:
	var side: Vector3 = (from[0] + to[0]) * 0.5
	var mid := Vector3(side.x + 0.05, maxf(1.12, side.y), 0.43)
	var hand: Vector3 = from[0].lerp(mid, u).lerp(mid.lerp(to[0], u), u)
	var ahead := Vector3(0.0, 0.15, 1.6)
	var way: Vector3 = from[1].lerp(ahead, u).lerp(ahead.lerp(to[1], u), u)
	return [hand, way.normalized()]


func blend(a: Array, b: Array, u: float) -> Array:
	u = smoothstep(0, 1, u)
	return [a[0].lerp(b[0], u), a[1].normalized().slerp(b[1].normalized(), u)]


## Called by the actor after the walk cycle and before the skin follows.
func pose() -> void:
	var u := clampf(t / length, 0, 1) if length > 0 else 1.0
	var hold := REST
	match state:
		"windup":
			hold = blend(REST, CUTS[cut][0], u * 1.25)
			actor.torso.rotation.y += [0.35, -0.25, 0.0][cut] * u
		"strike":
			hold = arc(CUTS[cut][0], CUTS[cut][1], u)
			actor.torso.rotation.y += lerpf([0.35, -0.25, 0.0][cut], [-0.35, 0.3, 0.0][cut], u)
			actor.torso.rotation.x += 0.12 * u
		"recover":
			hold = blend(CUTS[cut][1], REST, u)
			actor.torso.rotation.y += [-0.35, 0.3, 0.0][cut] * (1 - u)
		"ward":
			hold = blend(REST, WARD, t / 0.1)
		"reel":
			hold = blend(REEL, REST, maxf(0, u * 2 - 1))
			actor.torso.rotation.x -= 0.22 * (1 - u)
			actor.head.rotation.x -= 0.15 * (1 - u)
		"dodge":
			actor.torso.rotation.x += 0.35 * sin(PI * u)
	if state == "down":
		var fall := smoothstep(0, 0.7, t)
		actor.rotation.x = -PI / 2 * fall
		actor.position.y = 0.16 * fall
		hold = REEL
	Delivery.reach(actor, 1, hold[0], Vector3(-0.2, 0, 0), 1.0)
	blade.position = actor.to_local(actor.wrists[1].global_transform * Vector3(0, -0.06, 0))
	var y: Vector3 = hold[1].normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.UP).normalized()
	blade.basis = Basis(x, y, x.cross(y))


func leave() -> void:
	tint(null)
	actor.stance = Callable()
	blade.queue_free()
