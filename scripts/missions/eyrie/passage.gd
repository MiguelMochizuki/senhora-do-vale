extends Node3D
## A hidden passage: the secret stone, the crypts or the wall. The room is
## batched by colour, since it is made of many small boxes.

const Controls = preload("res://scripts/core/controls.gd")
## Separate wing, in the same physics world. Local north is always the exit.
const ORIGIN := Vector3(96, 0, 0)
const START := Vector3(0, 0, 7)
const STONE := "364057"
const TRIM := "596179"
const DARK := "202638"
const SNOW := "cbd9ee"
const BRASS := "bc8444"

var kind: String
var body := StaticBody3D.new()

var groups := {}
var gate := StaticBody3D.new()
var open := false


## Adds a box to its colour's batch; flush() draws them.
func piece(p: Vector3, size: Vector3, color: String, solid: bool = false, angle: float = 0) -> void:
	var pose := Transform3D(Basis(Vector3.BACK, angle), p)
	if not groups.has(color):
		groups[color] = []
	groups[color].append(pose.scaled_local(size))
	if solid:
		collider(body, pose, size)


func collider(parent: Node3D, pose: Transform3D, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.transform = pose
	parent.add_child(hit)


## Turns the gathered boxes into one MultiMesh per colour.
func flush() -> void:
	for color: String in groups:
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(color)
		var mesh := BoxMesh.new()
		mesh.material = material
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = groups[color].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i, groups[color][i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		add_child(instance)
	groups.clear()


func lamp(p: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.light_color = Color("ffac59")
	light.light_energy = 3
	light.omni_range = 5
	add_child(light)
	piece(p - Vector3.UP * 0.27, Vector3(0.28, 0.13, 0.28), BRASS)
	piece(p, Vector3(0.12, 0.43, 0.12), "ffdf93", false, 0.1)


## Raises the passage of this kind, with its gate shut or already open.
func build(id: String, unlocked: bool) -> void:
	kind = id
	position = ORIGIN
	add_child(body)
	var wall := kind == "muralha"
	piece(Vector3(0, 2, 9.7), Vector3(7, 6, 0.5), STONE, true)
	piece(Vector3(0, wall_height(wall), -10), Vector3(7, 6, 0.5), STONE, true)
	for s in [-1, 1]:
		collider(body, Transform3D(Basis.IDENTITY, Vector3(s * 3.1, 0, 0)), Vector3(0.35, 18, 21))
		if wall:
			for i in 6:
				var p := Vector3(2.8 * s, 0.52, 1.5 + i * 1.5)
				piece(p, Vector3(0.64, 1.28, 0.92), TRIM)
				piece(p + Vector3.UP * 0.68, Vector3(0.73, 0.13, 1.03), SNOW)
			for i in 10:
				var height := 6.0 + sin(i * 1.8) * 2
				piece(Vector3(s * (9 + i % 3), -3, -i * 3), Vector3(4, height, 4), STONE)
				piece(Vector3(s * (9 + i % 3), -3 + height / 2, -i * 3), Vector3(4, 0.3, 4), SNOW)
		else:
			piece(Vector3(s * 3.42, 2.3, 0), Vector3(0.12, 5.2, 20.5), DARK)
			for row in 9:
				for j in 15:
					piece(Vector3(s * 3.14, row * 0.52 + 0.24, j * 1.46 - 10 + (row % 2) * 0.72), Vector3(0.44, 0.51, 1.44), TRIM if (row + j) % 4 == 0 else STONE)
			for z in [-8, -4, 0, 4, 8]:
				piece(Vector3(2.68 * s, 1.4, z), Vector3(0.56, 2.8, 0.7), DARK, true)
				for y in [0.2, 2.55]:
					piece(Vector3(2.68 * s, y, z), Vector3(0.82, 0.28, 0.95), TRIM)
				for i in 7:
					var a := (i + 0.5) * PI / 14
					piece(Vector3(s * 2.68 * cos(a), 2.65 + 1.44 * sin(a), z), Vector3(0.65, 0.42 + 0.22 * sin(a), 0.73), TRIM if i % 2 else DARK, false, s * a)
	if wall:
		piece(Vector3(0, -2.6, 5.1), Vector3(6, 5.2, 9.6), STONE, true)
		piece(Vector3(0, -5.55, -5), Vector3(16, 0.7, 11), SNOW, true)
		for i in 10:
			piece(Vector3(0, -i * 0.5 - 0.25, 0.3), Vector3(6, 0.47, 0.1), TRIM)
		for s in [-1, 1]:
			lamp(Vector3(s * 2, 1.2, 1.6))
			lamp(Vector3(s * 2, -4, -8))
	else:
		piece(Vector3(0, -0.3, 0), Vector3(7, 0.54, 20), DARK, true)
		piece(Vector3(0, 4.6, 0), Vector3(7, 0.65, 20), STONE, true)
		for i in 20:
			for j in 5:
				piece(Vector3((j - 2) * 1.2, -0.03, i - 9.5), Vector3(1.18, 0.06, 0.98), STONE if (i + j) % 3 else TRIM)
		for i in 5:
			lamp(Vector3(2.23 if i % 2 else -2.23, 1.85, 8 - i * 4))
		if kind == "criptas":
			for s in [-1, 1]:
				for z in [-6, -2, 2, 6]:
					piece(Vector3(s * 2.42, 0.41, z), Vector3(0.92, 0.82, 2.32), DARK, true)
					piece(Vector3(s * 2.42, 0.88, z), Vector3(1.05, 0.15, 2.48), TRIM)
					piece(Vector3(s * 2.42, 0.98, z), Vector3(0.09, 0.08, 1.6), BRASS)
					piece(Vector3(s * 2.42, 0.99, z + 0.5), Vector3(0.47, 0.09, 0.08), BRASS)
		add_child(gate)
		gate.position.z = -1
		collider(gate, Transform3D(Basis.IDENTITY, Vector3.UP * 2), Vector3(6, 4, 0.22))
		for i in 17:
			var bar := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.08, 4.4, 0.1)
			var iron := StandardMaterial3D.new()
			iron.albedo_color = Color(DARK)
			mesh.material = iron
			bar.mesh = mesh
			bar.position = Vector3((i - 8) * 0.36, 2.2, 0)
			gate.add_child(bar)
		var side := 1 if kind == "criptas" else -1
		piece(Vector3(side * 2.32, 1.22, 2), Vector3(0.45, 0.54, 0.29), BRASS, false, PI / 4)
		if unlocked:
			unseal(false)
	for s in [-1, 1]:
		var base := -5.2 if wall else 0.0
		piece(Vector3(s * 1.25, base + 1.35, -9.55), Vector3(0.33, 2.7, 0.45), BRASS)
		piece(Vector3(s * 0.6, base + 2.94, -9.5), Vector3(1.62, 0.34, 0.45), BRASS, false, -s * 0.52)
	flush()


func wall_height(wall: bool) -> float:
	return -3.0 if wall else 2.0


## Lifts the gate.
func unseal(animate: bool) -> void:
	open = true
	if animate:
		create_tween().tween_property(gate, "position:y", 4.6, 0.8).set_trans(Tween.TRANS_SINE)
	else:
		gate.position.y = 4.6


## What is under a foot at [param p], in the passage's own space.
func ground(p: Vector3) -> String:
	return "neve" if kind == "muralha" and p.y < -4 else "pedra"


## What to tell the player standing at [param p].
func prompt(p: Vector3) -> String:
	if kind == "muralha" and p.y > -4:
		return Controls.text("Avance até a borda e salte na neve com Theon   •   {move_forward} + {jump}")
	if kind != "muralha" and not open:
		var side := "direita" if kind == "criptas" else "esquerda"
		return Controls.text("{interact}   •   Soltar a grade") if reachable(p) else "Procure o losango dourado à " + side + " da passagem."
	return Controls.text("{interact}   •   Sair da passagem") if p.z < -7 else "Siga até o arco dourado ao norte."


func reachable(p: Vector3) -> bool:
	return Vector2(p.x, p.z).distance_to(Vector2(2.32 if kind == "criptas" else -2.32, 2)) < 1.65


func _exit_tree() -> void:
	if not gate.is_inside_tree() and not gate.get_parent():
		gate.free()
