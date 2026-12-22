extends Node3D
## Ghost: white, red-eyed, silent. Three poses: "senta", "deita", "de pe".

var pose := "senta"
var clock := 0.0
var body := Node3D.new()
var neck := Node3D.new()
var fur := StandardMaterial3D.new()


func _init() -> void:
	fur.albedo_color = Color("dfe3e8")
	fur.roughness = 0.95
	add_child(body)
	body.add_child(neck)
	rest("senta")


## Rebuilds the body in a pose: "senta", "deita" or "de pe".
func rest(what: String) -> void:
	pose = what
	for part in body.get_children():
		if part != neck:
			part.free()
	for part in neck.get_children():
		part.free()
	var chest := Vector3(0, 0.66, 0.3)
	var hips := Vector3(0, 0.62, -0.42)
	if what == "senta":
		chest = Vector3(0, 0.62, 0.16)
		hips = Vector3(0, 0.24, -0.3)
	elif what == "deita":
		chest = Vector3(0, 0.2, 0.36)
		hips = Vector3(0, 0.19, -0.42)
	limb(chest, hips, 0.21, 0.19)
	ball(body, chest, Vector3(0.44, 0.48, 0.46))
	ball(body, chest + Vector3(0, 0.06, 0.08), Vector3(0.4, 0.44, 0.36))
	ball(body, hips, Vector3(0.4, 0.4, 0.44))
	for s in [-1.0, 1.0]:
		if what == "deita":
			limb(chest + Vector3(s * 0.15, -0.08, 0.06), Vector3(s * 0.16, 0.06, 0.88), 0.07, 0.055)
			ball(body, hips + Vector3(s * 0.2, -0.04, 0.06), Vector3(0.2, 0.3, 0.42))
			limb(hips + Vector3(s * 0.24, -0.13, 0.1), Vector3(s * 0.26, 0.05, 0.12), 0.06, 0.05)
		else:
			limb(chest + Vector3(s * 0.13, -0.1, 0.05), Vector3(s * 0.13, 0.05, chest.z + 0.08), 0.075, 0.05)
			ball(body, Vector3(s * 0.13, 0.04, chest.z + 0.13), Vector3(0.11, 0.08, 0.17))
			ball(body, hips + Vector3(s * 0.15, -0.02, 0.08), Vector3(0.2, 0.36, 0.36))
			if what == "de pe":
				limb(hips + Vector3(s * 0.15, -0.1, 0), Vector3(s * 0.15, 0.05, hips.z - 0.04), 0.075, 0.05)
				ball(body, Vector3(s * 0.15, 0.04, hips.z + 0.02), Vector3(0.11, 0.08, 0.17))
			else:
				ball(body, Vector3(s * 0.18, 0.05, 0.06), Vector3(0.12, 0.09, 0.24))
	var tip := Vector3(0.12, 0.08, hips.z - 0.62) if what != "de pe" else Vector3(0, 0.3, hips.z - 0.45)
	limb(hips + Vector3(0, 0.02, -0.12), tip, 0.07, 0.085)
	neck.position = chest + Vector3(0, 0.12, 0.1)
	neck.rotation.x = 0.0
	var skull := Vector3(0, 0.24, 0.18) if what != "deita" else Vector3(0, 0.08, 0.26)
	limb(Vector3.ZERO, skull, 0.17, 0.13, neck)
	ball(neck, skull, Vector3(0.27, 0.25, 0.29))
	limb(skull + Vector3(0, -0.035, 0.1), skull + Vector3(0, -0.06, 0.29), 0.075, 0.048, neck)
	ball(neck, skull + Vector3(0, -0.045, 0.33), Vector3(0.055, 0.045, 0.045), "2a2426")
	for s in [-1.0, 1.0]:
		ball(neck, skull + Vector3(s * 0.075, 0.03, 0.115), Vector3(0.036, 0.028, 0.03), "b3202a", 0.7)
		ball(neck, skull + Vector3(s * 0.11, -0.06, 0.02), Vector3(0.12, 0.17, 0.18))
		var ear := part_of(neck, CylinderMesh.new(), skull + Vector3(s * 0.08, 0.15, -0.02), Vector3(0.09, 0.15, 0.05))
		ear.mesh.top_radius = 0.06
		ear.rotation.z = -s * 0.18


func limb(from: Vector3, to: Vector3, wide: float, narrow: float, parent: Node3D = body) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = narrow
	mesh.bottom_radius = wide
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 14
	var item := part_of(parent, mesh, (from + to) / 2, Vector3.ONE)
	item.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	ball(parent, to, Vector3.ONE * narrow * 2)


## An ellipsoid of the body, painted or glowing when asked.
func ball(parent: Node3D, at: Vector3, size: Vector3, dye: String = "", glow: float = 0.0) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 18
	mesh.rings = 10
	var item := part_of(parent, mesh, at, size)
	if dye:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(dye)
		if glow > 0:
			paint.emission_enabled = true
			paint.emission = Color(dye)
			paint.emission_energy_multiplier = glow
		item.material_override = paint


func part_of(parent: Node3D, mesh: Mesh, at: Vector3, size: Vector3) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.position = at
	item.scale = size
	item.material_override = fur
	parent.add_child(item)
	return item


func animate(delta: float) -> void:
	clock += delta
	body.scale = Vector3(1 + 0.008 * sin(clock * 1.9), 1 + 0.012 * sin(clock * 1.9), 1)
	neck.rotation.y = 0.0 if pose == "deita" else 0.35 * sin(clock * 0.4)
