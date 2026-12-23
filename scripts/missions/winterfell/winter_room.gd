extends "res://scripts/missions/eyrie/passage.gd"
## The rooms of Winterfell behind their doors, built with the same pieces as
## the passages, in their own wing. The door is always south; whoever waits
## stands at HEART.

const SITE := Vector3(-96, 0, 0)
const ENTRY := Vector3(0, 0, 2.4)
const HEART := Vector3(0, 0, -1.9)
const DOOR := 4.0
const KITCHEN := "Cozinha"
const KENNELS := "Canil"
const CHILDREN := "Quarto das crianças"
const SOLAR := "Solar"
const ALL := [KITCHEN, KENNELS, CHILDREN, SOLAR]
const OAK := "5a3c2e"
const PALE := "8a6a4e"
const STRAW := "b39a5e"
const LINEN := "a9a397"
const ROSE := "b06a76"

var rng := RandomNumberGenerator.new()
var hearths: Array[OmniLight3D] = []
var elapsed := 0.0


## Raises one room behind its door.
func build(id: String, _unlocked: bool = false) -> void:
	kind = id
	position = SITE
	rng.seed = id.hash()
	add_child(body)
	shell()
	match id:
		KITCHEN: kitchen()
		KENNELS: kennels()
		CHILDREN: children()
		SOLAR: solar()
	flush()


## Floor, ceiling and stone walls shared by every room.
func shell() -> void:
	piece(Vector3(0, -0.3, 0), Vector3(9, 0.54, 12), DARK, true)
	piece(Vector3(0, 4.2, 0), Vector3(9, 0.4, 12), DARK, true)
	for s in [-1, 1]:
		# Backing, so no sky shows between the stones.
		piece(Vector3(s * 4.42, 2, 0), Vector3(0.2, 5, 12), DARK)
		piece(Vector3(0, 2, s * 5.52), Vector3(9, 5, 0.2), DARK)
		collider(body, Transform3D(Basis.IDENTITY, Vector3(s * 4.2, 2, 0)), Vector3(0.5, 5, 12))
		collider(body, Transform3D(Basis.IDENTITY, Vector3(0, 2, s * 5.3)), Vector3(9, 5, 0.5))
		for row in 8:
			for j in 9:
				var dye := TRIM if rng.randf() < 0.28 else STONE
				piece(Vector3(s * 4.16, row * 0.52 + 0.24, j * 1.32 - 5.2 + (row % 2) * 0.6), Vector3(0.4 + rng.randf() * 0.05, 0.5, 1.3), dye)
				if j < 7 and not (s == 1 and absf(j * 1.32 - 3.8 + (row % 2) * 0.6) < 1.3 and row < 5):
					piece(Vector3(j * 1.32 - 3.8 + (row % 2) * 0.6, row * 0.52 + 0.24, s * 5.26), Vector3(1.3, 0.5, 0.4 + rng.randf() * 0.05), dye)
	for i in 11:
		for j in 8:
			piece(Vector3((j - 3.5) * 1.05, -0.03, i - 5.0), Vector3(1.03, 0.06, 0.98), STONE if (i + j) % 3 else TRIM)
	for i in 4:
		piece(Vector3(0, 3.75, i * 2.8 - 4.2), Vector3(8.4, 0.34, 0.36), OAK)
	# The door she came by.
	for i in 5:
		piece(Vector3((i - 2) * 0.32, 1.15, 5.1), Vector3(0.3, 2.3, 0.12), OAK)
	for y in [0.55, 1.75]:
		piece(Vector3(0, y, 5.02), Vector3(1.6, 0.09, 0.06), BRASS)
	for s in [-1, 1]:
		piece(Vector3(s * 0.95, 1.25, 5.0), Vector3(0.28, 2.5, 0.4), TRIM)
	piece(Vector3(0, 2.6, 5.0), Vector3(2.3, 0.32, 0.45), TRIM)


## A fireplace, lit.
func hearth(x: float, z: float) -> void:
	for s in [-1, 1]:
		piece(Vector3(x + s * 0.95, 0.75, z), Vector3(0.36, 1.5, 0.7), TRIM, true)
	piece(Vector3(x, 1.62, z), Vector3(2.5, 0.3, 0.85), TRIM)
	piece(Vector3(x, 2.8, z - 0.05), Vector3(1.7, 2.2, 0.5), STONE)
	piece(Vector3(x, 0.7, z - 0.25), Vector3(1.6, 1.4, 0.1), "15141c")
	for i in 3:
		piece(Vector3(x + (i - 1) * 0.3, 0.12, z + 0.05), Vector3(0.14, 0.14, 0.6), OAK, false, 0.2 * (i - 1))
	for i in 7:
		var tall := rng.randf_range(0.25, 0.62)
		blaze(Vector3(x + (i - 3) * 0.14, 0.16 + tall / 2, z + rng.randf_range(-0.05, 0.15)), tall)
	var light := OmniLight3D.new()
	light.position = Vector3(x, 1.0, z + 0.9)
	light.light_color = Color("ff9148")
	light.omni_range = 7.5
	light.light_energy = 3.2
	hearths.append(light)
	add_child(light)


## A fire that flickers, with embers.
func blaze(p: Vector3, tall: float) -> void:
	var flame := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.01
	mesh.bottom_radius = 0.09
	mesh.height = tall
	mesh.radial_segments = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("ffb84d").lerp(Color("ff6a2a"), rng.randf())
	mesh.material = glow
	flame.mesh = mesh
	flame.position = p
	add_child(flame)


func table(x: float, z: float, w: float, d: float) -> void:
	piece(Vector3(x, 0.82, z), Vector3(w, 0.1, d), PALE, true)
	collider(body, Transform3D(Basis.IDENTITY, Vector3(x, 0.4, z)), Vector3(w, 0.8, d))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			piece(Vector3(x + sx * (w / 2 - 0.1), 0.4, z + sz * (d / 2 - 0.1)), Vector3(0.12, 0.8, 0.12), OAK)


## A cold window: moonlit panes and a pool of blue light below them.
func window(x: float, y: float, z: float) -> void:
	piece(Vector3(x, y, z), Vector3(1.3, 1.5, 0.16), OAK)
	var pane := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.1, 1.3, 0.18)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color("86a3cf")
	mesh.material = glass
	pane.mesh = mesh
	pane.position = Vector3(x, y, z)
	add_child(pane)
	piece(Vector3(x, y, z + 0.04), Vector3(0.06, 1.4, 0.18), OAK)
	piece(Vector3(x, y, z + 0.04), Vector3(1.2, 0.06, 0.18), OAK)
	var light := OmniLight3D.new()
	light.position = Vector3(x, y, z + 1.0)
	light.light_color = Color("9dbcf0")
	light.omni_range = 5
	light.light_energy = 1.3
	add_child(light)


## The kitchen, warm and in use.
func kitchen() -> void:
	hearth(0, -4.75)
	table(-2.7, -0.6, 1.3, 3.4)
	for i in 5:
		piece(Vector3(-2.7 + rng.randf_range(-0.3, 0.3), 0.93, -1.9 + i * 0.6), Vector3(0.36, 0.14, 0.22), "b57d46", false, 0.1)
	piece(Vector3(-2.75, 1.0, 0.8), Vector3(0.34, 0.26, 0.34), "6d7683")
	for y in [1.4, 2.0]:
		piece(Vector3(3.75, y, -1), Vector3(0.45, 0.07, 3.2), OAK)
		for i in 7:
			var tall := rng.randf_range(0.2, 0.38)
			piece(Vector3(3.72, y + tall / 2, -2.3 + i * 0.43), Vector3(0.22, tall, 0.22), ["7d6250", "8b8f98", "9b7b4f"][i % 3])
	for i in 6:
		piece(Vector3(-1.9 + i * 0.75, 3.2, -3.3), Vector3(0.05, 0.7, 0.05), DARK)
		piece(Vector3(-1.9 + i * 0.75, 2.75, -3.3), Vector3(0.3, 0.3, 0.1), ["6f8a52", "9a6b3d", "7a7f88"][i % 3])
	for i in 3:
		piece(Vector3(3.3, 0.45, 1.4 + i * 0.85), Vector3(0.7, 0.9, 0.7), OAK, true)
		piece(Vector3(3.3, 0.7, 1.4 + i * 0.85), Vector3(0.75, 0.07, 0.75), TRIM)
	# The bowl on the floor, turned to the wall.
	piece(Vector3(1.9, 0.05, -4.6), Vector3(0.3, 0.1, 0.3), "7d6250")
	lamp(Vector3(-3.7, 2.2, 2.5))


## The kennels, where Theon sleeps.
func kennels() -> void:
	# Pens stay dark: the dogs are heard, never shown.
	for s in [-1, 1]:
		for i in 4:
			piece(Vector3(s * 2.75, 0.9, i * 2.4 - 4.7), Vector3(0.18, 1.8, 0.18), OAK, true)
		piece(Vector3(s * 2.75, 1.75, -1.1), Vector3(0.14, 0.14, 7.3), OAK)
		piece(Vector3(s * 2.75, 0.25, -1.1), Vector3(0.12, 0.5, 7.3), PALE)
		collider(body, Transform3D(Basis.IDENTITY, Vector3(s * 2.75, 1, -1.1)), Vector3(0.2, 2, 7.3))
		for i in 24:
			piece(Vector3(s * 2.75, 1.05, i * 0.3 - 4.6), Vector3(0.05, 1.4, 0.05), DARK)
	for i in 190:
		var p := Vector3(rng.randf_range(-3.9, 3.9), 0.02 + rng.randf() * 0.05, rng.randf_range(-5, 3.6))
		var pose := Transform3D(Basis(Vector3.UP, rng.randf() * PI), p).scaled_local(Vector3(rng.randf_range(0.3, 0.7), 0.03, 0.05))
		if not groups.has(STRAW):
			groups[STRAW] = []
		groups[STRAW].append(pose)
	for i in 5:
		piece(Vector3(-1.2 + i * 0.6, 0.16 + 0.05 * (i % 2), -4.7), Vector3(0.8, 0.34, 0.7), STRAW, false, 0.05 * (i - 2))
	piece(Vector3(1.9, 0.18, 2.9), Vector3(0.5, 0.36, 0.5), OAK)
	lamp(Vector3(-2.2, 2.3, 3.2))
	lamp(Vector3(1.9, 2.3, -4.6))


## The youngest Starks' room, shut since they left.
func children() -> void:
	for i in 3:
		var x := -2.8 + i * 2.8
		if i == 1:
			x = 0.2
		var z := -3.9 if i != 1 else -4.2
		if i == 1:
			continue
		piece(Vector3(x, 0.32, z), Vector3(1.1, 0.3, 2.0), OAK, true)
		piece(Vector3(x, 0.54, z), Vector3(1.0, 0.18, 1.9), LINEN)
		piece(Vector3(x, 0.66, z + 0.3), Vector3(1.04, 0.1, 1.3), ["5b6f8f", "", "6f5a6a"][i])
		piece(Vector3(x, 0.7, z - 0.7), Vector3(0.7, 0.16, 0.36), "cfc9bd")
		piece(Vector3(x, 0.7, z - 1.0), Vector3(1.14, 1.1, 0.1), OAK)
	piece(Vector3(3.1, 0.3, 0.6), Vector3(1.2, 0.6, 0.7), PALE, true)
	piece(Vector3(3.1, 0.62, 0.6), Vector3(1.26, 0.08, 0.76), BRASS)
	# A wooden sword and a horse, left where they fell.
	piece(Vector3(2.3, 0.04, 1.8), Vector3(0.8, 0.05, 0.08), PALE)
	piece(Vector3(-2.9, 0.18, 0.4), Vector3(0.42, 0.2, 0.16), PALE)
	piece(Vector3(-2.7, 0.34, 0.4), Vector3(0.12, 0.26, 0.12), PALE)
	piece(Vector3(0, 0.005, 0.4), Vector3(3.2, 0.02, 2.6), "4b5a74")
	window(3.0, 2.5, -5.1)
	# Three stones by the floor of the north wall; the third is warm.
	for i in 3:
		piece(Vector3(-0.62 + i * 0.62, 0.75, -5.02), Vector3(0.56, 0.46, 0.2), TRIM if i < 2 else "a07a68")
	var warm := OmniLight3D.new()
	warm.position = Vector3(0.62, 0.8, -4.6)
	warm.light_color = Color("ff9d6b")
	warm.omni_range = 1.8
	warm.light_energy = 1.6
	add_child(warm)
	lamp(Vector3(-3.7, 2.2, 2.0))


## The solar where Roose receives.
func solar() -> void:
	hearth(-2.6, -4.75)
	piece(Vector3(0, 0.005, -0.6), Vector3(4.6, 0.02, 4.6), "57303a")
	table(1.7, -3.2, 2.4, 1.1)
	# Hot water, and not one paper out of place.
	piece(Vector3(1.3, 0.97, -3.1), Vector3(0.12, 0.18, 0.12), "d6d0c4")
	piece(Vector3(2.2, 0.9, -3.2), Vector3(0.5, 0.05, 0.36), "cbbf9f")
	piece(Vector3(1.7, 0.55, -4.3), Vector3(0.8, 0.1, 0.7), OAK)
	piece(Vector3(1.7, 1.1, -4.62), Vector3(0.8, 1.2, 0.1), OAK)
	for y in [0.5, 1.1, 1.7, 2.3]:
		piece(Vector3(-3.7, y, 0.2), Vector3(0.5, 0.06, 3.4), OAK)
		for i in 15:
			var tall := rng.randf_range(0.28, 0.46)
			piece(Vector3(-3.68, y + tall / 2 + 0.03, -1.35 + i * 0.21), Vector3(0.34, tall, 0.16), ["6e4040", "46546e", "6a5b42", "54474d"][rng.randi() % 4])
	window(3.0, 2.5, -5.1)
	piece(Vector3(3.92, 2.3, 0.6), Vector3(0.05, 2.4, 1.3), ROSE)
	lamp(Vector3(3.6, 2.2, -1.6))


func _process(delta: float) -> void:
	elapsed += delta
	for light in hearths:
		light.light_energy = 3.2 + 0.25 * sin(elapsed * 9.5) + 0.2 * sin(elapsed * 16.1)


func ground(_p: Vector3) -> String:
	return "terra" if kind == KENNELS else "pedra"


func prompt(p: Vector3) -> String:
	return Controls.text("{interact}   •   Sair") if p.z > DOOR - 0.9 else ""
