extends Node3D
## The figures and props behind a memory, seen by an orthographic camera at
## 100 px per metre of the 1280 x 720 page, so drawing and scene line up.

const Actor = preload("res://scripts/characters/actor.gd")
const OAK := "694431"
const BRASS := "e6ae54"

var chairs: Array[Node3D] = []
var riders: Node3D
var knife: Node3D
var bow: Node3D
var arrow: Node3D
var actors: Array[Node3D] = []
var angle: float
var kind: String

var materials := {}


## A mesh with a material shared by colour.
func part(parent: Node3D, mesh: PrimitiveMesh, p: Vector3, color: String) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.84
		if color == "ffdc80":
			mat.emission_enabled = true
			mat.emission = Color(color)
		materials[color] = mat
	item.mesh = mesh
	item.material_override = materials[color]
	parent.add_child(item)
	item.position = p
	return item


func plank(parent: Node3D, p: Vector3, size: Vector3, color: String = OAK) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return part(parent, mesh, p, color)


func disk(parent: Node3D, p: Vector3, r: float, h: float, color: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r * 0.97
	mesh.height = h
	mesh.radial_segments = 32
	return part(parent, mesh, p, color)


## A child: an actor made smaller, with a larger head.
func person(role: String, x: float, z: float, yaw: float, size: float) -> Node3D:
	var child := Actor.new(role)
	add_child(child)
	child.scale = Vector3.ONE * size
	child.head.scale *= 1.17
	child._stooped = false
	child.position = Vector3(x, 0, z)
	child.rotation.y = yaw
	actors.append(child)
	child.animate(0, 0.016)
	return child


## Raises the stage of a memory, with the camera at its angle.
func build(id: String, blocks: Array) -> void:
	kind = id
	angle = deg_to_rad({"arco": 10.0, "robb": 22.0, "torta": 63.0, "portao": 54.0}[id])
	var camera := Camera3D.new()
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.2
	camera.rotation.x = -angle
	camera.position = camera.basis.z * 16
	camera.position.y += 0.84 if id == "portao" else 1.08
	camera.current = true
	var env := Environment.new()
	camera.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("293657" if id == "portao" else "fce7be")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("899dd2" if id == "portao" else "ffedda")
	env.ambient_light_energy = 0.46
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-51, -37, 0)
	sun.light_color = Color("93bbf9" if id == "portao" else "ffd69b")
	sun.light_energy = 0.66
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	for i in range(-6, 7):
		plank(self, Vector3(0, -0.09, i * 0.72), Vector3(15, 0.16, 0.71), ["594035", "604539"][i % 2] if id in ["torta", "robb"] else "47556a")
	for j in 7:
		for i in range(-5, 6):
			plank(self, Vector3(i * 1.5 + (j % 2) * 0.75, j * 0.59 + 0.29, -4), Vector3(1.48, 0.575, 0.52), ["595565", "65616c", "504d5c"][abs(i + j) % 3])
	for side in [-1, 1]:
		for x in [2.7, 5.7]:
			plank(self, Vector3(side * x, 2, -3.6), Vector3(0.24, 4.6, 0.36))
			plank(self, Vector3(side * x, 2, -3.3), Vector3(0.68, 2.8, 0.06), "334960")
			for s in [-1, 1]:
				plank(self, Vector3(side * x + s * 0.31, 2, -3.25), Vector3(0.028, 2.8, 0.03), BRASS)
	match id:
		"arco": archery()
		"torta": tower()
		"robb": hall()
		"portao": escape(blocks)


## The butts, for the lesson with the bow.
func archery() -> void:
	for side in [-1, 1]:
		plank(self, Vector3(side * 0.68, 1.4, -1.38), Vector3(0.11, 2.8, 0.15)).rotation.z = side * 0.16
	for i in 6:
		disk(self, Vector3(0, 1.40, -1 + i * 0.055), 1.29 - i * 0.22, 0.058, "f8e6b8" if i % 2 == 0 else "ac392a").rotation.x = PI / 2
	person("Eleonora", -3.7, 2.34, 2.24, 0.99)
	person("Theon", -4.64, 2.14, 1.25, 1.09)
	bow = Node3D.new()
	add_child(bow)
	bow.position = Vector3(0, 1.8, 2.8)
	arrow = Node3D.new()
	bow.add_child(arrow)
	plank(arrow, Vector3.ZERO, Vector3(0.038, 0.038, 1.3), BRASS)
	for side in [-1, 1]:
		plank(arrow, Vector3(side * 0.05, 0, 0.45), Vector3(0.08, 0.07, 0.35), "952d21")
		for i in 7:
			plank(bow, Vector3(-0.15, side * 0.157 * i, 0.022 * i * i - 0.56), Vector3(0.065, 0.23, 0.074)).rotation.x = side * 0.14 * i


## The table of the tower, with the pie to share.
func tower() -> void:
	person("Eleonora", -2.5, 0, PI / 2, 0.91)
	person("Theon", 2.5, 0, -PI / 2, 1.03)
	disk(self, Vector3(0, 0.83, 0), 2.08, 0.16, OAK)
	disk(self, Vector3(0, 0.96, 0), 1.69, 0.095, "446076")
	disk(self, Vector3(0, 1.09, 0), 1.45, 0.22, "df903c")
	disk(self, Vector3(0, 1.21, 0), 1.32, 0.025, "952d21")
	for side in [-1, 1]:
		for i in range(-3, 4):
			var offset := i * 0.35
			var tilt: float = side * 0.76
			var strip := plank(self, Vector3(offset * cos(tilt), 1.24 + side * 0.012, -offset * sin(tilt)), Vector3(0.147, 0.052, 2 * sqrt(1.74 - offset * offset)), "f0b359")
			strip.rotation.y = tilt
	knife = plank(self, Vector3(0, 1.33, 0), Vector3(0.035, 0.13, 3.16), "e8ecf4")
	plank(knife, Vector3(0, 0, 1.73), Vector3(0.12, 0.18, 0.62), OAK)


## The great hall's table and its chairs.
func hall() -> void:
	person("Eleonora", -4.82, 0.05, 0.91, 0.89)
	person("Theon", 4.82, 0, -1.03, 1.03)
	person("Robb", 0, -2.29, 0.3, 0.95)
	for side in [-1, 1]:
		plank(self, Vector3(side * 3.69, 0.32, -1.39), Vector3(0.23, 0.69, 0.68))
	plank(self, Vector3(0, 0.67, -1.39), Vector3(8, 0.15, 0.86))
	for i in range(-3, 4):
		disk(self, Vector3(i, 0.78, -1.4), 0.31, 0.06, BRASS)
		disk(self, Vector3(i + 0.41, 1, -1.4), 0.095, 0.5, "fbe4ac")
		disk(self, Vector3(i + 0.41, 1.32, -1.4), 0.041, 0.13, "ffdc80")
	for i in 3:
		var chair := Node3D.new()
		add_child(chair)
		chairs.append(chair)
		for s in [-1, 1]:
			for t in [-1, 1]:
				var h := 1.95 if t == -1 else 0.69
				plank(chair, Vector3(s * 0.48, h / 2, t * 0.4), Vector3(0.09, h, 0.09))
				disk(chair, Vector3(s * 0.48, h, t * 0.4), 0.079, 0.13, BRASS)
		var dye := "992f32" if i == 1 else "345c81"
		plank(chair, Vector3(0, 0.64, 0), Vector3(1.04, 0.17, 0.94), dye)
		plank(chair, Vector3(0, 1.39, -0.4), Vector3(0.92, 0.94, 0.11), dye)
		plank(chair, Vector3(0, 1.88, -0.4), Vector3(1, 0.06, 0.13), BRASS)


func cell(p: Vector2i) -> Vector3:
	return Vector3(p.x - 3, 0, (p.y - 1 - 0.2 - 0.84 * cos(angle)) / sin(angle))


## The wood at night as a board; [param blocks] are the cells that are shut.
func escape(blocks: Array) -> void:
	for row in 3:
		for col in 7:
			var index := Vector2i(col, row)
			var p := cell(index)
			plank(self, p, Vector3(0.96, 0.06, 1.18), "ffdc80" if index == Vector2i(6, 1) else "748499")
			if index in blocks:
				plank(self, p + Vector3.UP * 0.31, Vector3(0.82, 0.6, 0.91))
				for side in [-1, 1]:
					plank(self, p + Vector3.UP * 0.63, Vector3(0.08, 0.055, 1.08), BRASS).rotation.y = side * 0.73
	for side in [-1, 1]:
		var post := cell(Vector2i(6, 1)) + Vector3(0.68, 0.66, side * 0.85)
		disk(self, post, 0.34, 1.32, "51495a")
		disk(self, post + Vector3.UP * 0.89, 0.14, 0.46, "ffdc80")
	person("Theon", 4.85, 0.06, -1.4, 1.06)
	riders = Node3D.new()
	add_child(riders)
	var girl := person("Eleonora", 0, 0, 0, 0.42)
	girl.reparent(riders, false)
	girl.position.y = 0.32
	for s in [-1, 1]:
		for t in [-1, 1]:
			plank(riders, Vector3(s * 0.114, 0.18, t * 0.24), Vector3(0.057, 0.36, 0.063), "332530")
	for p: Vector3 in [Vector3(0, 0.37, 0), Vector3(0, 0.53, 0.29), Vector3(0, 0.69, 0.4)]:
		var shape := SphereMesh.new()
		shape.radius = 0.16
		shape.height = 0.32
		var oval := part(riders, shape, p, "815039")
		oval.scale = Vector3(1, 1, 2.32) if p.z == 0 else Vector3(0.64, 1.23, 0.82)
		oval.rotation.x = 0.48 if p.z > 0 else 0.0


## Moves the props to match the game being played on the page.
func sync(scene: CanvasLayer, dt: float) -> void:

	if dt > 0:
		for actor in actors:
			actor.ambient_motion(0, dt)
	var weight := 1.0 if dt == 0 else 1 - exp(-20 * dt)
	match kind:
		"arco": bow.position.x = (scene.pointer() - 640) * 0.01
		"torta": knife.position.x = (scene.cut - 640) * 0.01
		"robb":
			for i in 3:
				chairs[i].position.x = lerpf(chairs[i].position.x, (scene.seats.find(i + 1) - 2) * 1.6, weight)
		"portao":
			var target := cell(scene.rider)
			var motion := target - riders.position
			if dt == 0:
				riders.rotation.y = PI / 2
			elif motion.length() > 0.04:
				riders.rotation.y = atan2(motion.x, motion.z)
			riders.position = riders.position.lerp(target, weight)


## The closing movement once it is solved; [param progress] from 0 to 1.
func resolve(progress: float) -> void:
	match kind:
		"arco":
			var flight := minf(1, progress * 1.8)
			arrow.position = Vector3(0, -0.4 * flight * flight, -2.86 * flight)
		"torta":
			knife.position.y = 1.33 - 0.19 * sin(progress * PI)
		"robb":
			actors[2].position.z = -2.29 + 0.19 * progress
		"portao":
			riders.rotation.y = PI / 2
