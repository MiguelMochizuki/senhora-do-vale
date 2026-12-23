extends CharacterBody3D
## Eleonora under the player's control: her collision, her walk and what the
## save says she looks like.

const Actor = preload("res://scripts/characters/actor.gd")
const Wardrobe = preload("res://scripts/characters/wardrobe.gd")
const Features = preload("res://scripts/characters/features.gd")
const WALK := 3.4
const RUN := 6.0
const SNEAK := 1.6

var hero := Actor.new("Eleonora")
## Dress and hair as she has them on.
var worn: Array = []


func _init() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.height = 1.8
	shape.shape.radius = 0.32
	shape.position.y = 0.9
	add_child(shape)
	add_child(hero)


## Puts on what [param state] says she is wearing, and her face.
func dress(state: Dictionary) -> void:
	var outfit := [Wardrobe.dress_of(state), Wardrobe.hair_of(state)]
	if outfit != worn:
		hero.wear(outfit[0], outfit[1])
		worn = outfit
	hero.visage.sculpt(face(state))


## The face of a journey; the original one if nobody changed it.
static func face(state: Dictionary) -> Dictionary:
	return Features.clean(state.rosto) if state.get("rosto") is Dictionary else Features.official()


## Walks from the keys, towards where the camera looks ([param yaw]), and
## animates her to the speed she reached.
func walk(delta: float, yaw: float, may_sneak: bool, may_jump: bool) -> void:
	var dir := Vector3(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), 0, float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))).normalized().rotated(Vector3.UP, yaw)
	var speed := RUN if Input.is_key_pressed(KEY_SHIFT) else WALK
	if may_sneak and Input.is_key_pressed(KEY_CTRL):
		speed = SNEAK
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y -= 18 * delta
	if is_on_floor() and Input.is_key_pressed(KEY_SPACE) and may_jump:
		velocity.y = 5
	move_and_slide()
	var turn := 0.0
	if dir.length() > 0:
		turn = angle_difference(hero.rotation.y, atan2(dir.x, dir.z))
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(dir.x, dir.z), minf(delta * 12, 1))
	var travel := get_real_velocity()
	hero.animate(Vector2(travel.x, travel.z).length(), delta, not is_on_floor(), velocity.y, turn)
