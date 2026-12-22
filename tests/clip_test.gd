extends SceneTree
## Measures how far garments cross the limbs: every vertex of the weighted
## outfit (Cape, Robe, Mantle...) is skinned on the CPU and tested against
## capsules along the arm and leg joints. The shoulder root and hip root sit
## inside the bodice by construction, so the first stretch of each upper limb
## is left out. With --shots it also writes close captures to build/clip/.

const LIMIT := 0.012
const SKIP := 0.3
## A closed bodice is judged the other way round: how deep the limb's axis
## sinks under the body hull (cloth.gd), since a garment vertex inside the arm
## is hidden by the sleeve but an arm inside the bodice disappears.
const BODICES := ["Robe", "Doublet", "Cuirass"]

var failures := 0
var report := {}


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, context: String) -> void:
	if not ok:
		failures += 1
		printerr(context)


## A mesh's vertices where its bones put them now, in the world.
func skinned(mesh: MeshInstance3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	for s in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if not mesh.skin or not skeleton:
			for p in points:
				result.append(mesh.global_transform * p)
			continue
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / points.size()
		var poses := []
		for b in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(b)
			var named := mesh.skin.get_bind_name(b)
			if named != &"":
				bone = skeleton.find_bone(named)
			poses.append(skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(b))
		for v in points.size():
			var sum := Vector3.ZERO
			for k in per:
				var w := weights[v * per + k]
				if w > 0.0:
					sum += (poses[bones[v * per + k]] as Transform3D) * points[v] * w
			result.append(skeleton.global_transform * sum)
	return result


func segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0, 1)
	return p.distance_to(a + ab * t)


## Capsules in world space: [start, end, radius, name].
func capsules(actor: Node3D) -> Array:
	var list := []
	for i in 2:
		var shoulder: Vector3 = actor.arms[i].global_position
		var elbow: Vector3 = actor.elbows[i].global_position
		var wrist: Vector3 = actor.wrists[i].global_position
		var hip: Vector3 = actor.legs[i].global_position
		var knee: Vector3 = actor.knees[i].global_position
		var ankle: Vector3 = actor.feet[i].global_position
		var side := "esq" if i == 1 else "dir"
		var s := actor.scale.x
		# The shoulder ball kept by actor.gd (radii 0.074, 0.075, 0.091).
		list.append([shoulder, shoulder + Vector3(0, 0.0001, 0), 0.085 * s, "ombro " + side])
		list.append([shoulder.lerp(elbow, SKIP), elbow, 0.062 * s, "braço " + side])
		list.append([elbow, wrist.lerp(elbow, 0.0), 0.05 * s, "antebraço " + side])
		list.append([hip.lerp(knee, SKIP), knee, 0.075 * s, "coxa " + side])
		list.append([knee, ankle, 0.058 * s, "canela " + side])
	return list


## Hair against the cape, absolute: how deep any hair vertex (skinned as
## drawn) sits on the inner side of the cape surface.
var hair_report := {}


## The same for the hair, whose skin may name its bones otherwise.
func hair_points(mesh: MeshInstance3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
	# An imported skin may name its bones only through the skeleton.
	var fixed := []
	for b in mesh.skin.get_bind_count():
		var named := String(mesh.skin.get_bind_name(b))
		if named.is_empty():
			named = skeleton.get_bone_name(mesh.skin.get_bind_bone(b))
		fixed.append(not named.begins_with("Hair"))
	var all := skinned(mesh)
	var v0 := 0
	for s in mesh.mesh.get_surface_count():
		var arrays := mesh.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / points.size()
		for v in points.size():
			var free := 0.0
			for k in per:
				if not fixed[bones[v * per + k]]:
					free += weights[v * per + k]
			if free >= 0.5:
				result.append(all[v0 + v])
		v0 += points.size()
	return result


## Hair against the cape.
func hair(actor: Node3D, pose: String) -> void:
	var locks = actor.locks
	if locks.skeleton == null:
		return
	var face := locks.skeleton.find_child("Eleonora", true, false) as MeshInstance3D
	var to_body: Transform3D = actor.cloth.skeleton.global_transform.affine_inverse()
	var local := PackedVector3Array()
	for p in hair_points(face):
		local.append(to_body * p)
	var deepest := 0.0
	var spot := Vector3.ZERO
	var count := 0
	if locks.cape and locks.hangs():
		# A braid or a veil over the cape: every drawn point behind the back
		# is compared with how far back the cape reaches there.
		var curtain: PackedVector3Array = locks.cape.grid()
		for p in local:
			var edge: float = locks.cape_depth(curtain, locks.cape.lanes, p)
			if edge != INF and p.z < locks.BACK and p.z > edge:
				count += 1
				if p.z - edge > deepest:
					deepest = p.z - edge
					spot = p
		hair_report[pose] = [deepest, spot, count]
		return
	locks.find_cape(local)
	for i in local.size():
		if not locks._contact[i] is Array or (locks._contact[i] as Array).is_empty():
			continue
		var contact: Array = locks._contact[i]
		var normal: Vector3 = contact[1] * locks._cape_side
		var offset: Vector3 = local[i] - contact[0]
		var height := offset.dot(normal)
		if (offset - normal * height).length() < float(contact[2]) and height < 0.0 and height > -locks.THROUGH:
			count += 1
			if -height > deepest:
				deepest = -height
				spot = local[i]
	hair_report[pose] = [deepest, spot, count]


## Every garment against limbs and cape, in one pose.
func measure(actor: Node3D, pose: String) -> void:
	hair(actor, pose)
	var limbs := capsules(actor)
	for mesh: MeshInstance3D in actor.cloth.find_children("*", "MeshInstance3D", true, false):
		if not mesh.is_visible_in_tree():
			continue
		var points := skinned(mesh)
		if mesh.name in BODICES:
			buried(actor, mesh.name, limbs, pose)
			continue
		for capsule in limbs:
			var deepest := 0.0
			var count := 0
			var spot := Vector3.ZERO
			for p in points:
				var depth: float = capsule[2] - segment(p, capsule[0], capsule[1])
				if depth > 0.0:
					count += 1
					if depth > deepest:
						deepest = depth
						spot = actor.torso.global_transform.affine_inverse() * p
			if count:
				var key := "%s | %s | %s | %s" % [actor.name, mesh.name, capsule[3], pose]
				report[key] = [count, deepest, spot]


## How deep the limbs go into a garment that hides them.
func buried(actor: Node3D, garment: String, limbs: Array, pose: String) -> void:
	var into: Transform3D = (actor.cloth.skeleton.global_transform).affine_inverse()
	for capsule in limbs:
		if garment == "Robe" and (capsule[3].begins_with("coxa") or capsule[3].begins_with("canela")):
			# Under a skirt is where the legs belong.
			continue
		var deepest := 0.0
		var spot := Vector3.ZERO
		for k in 9:
			var p: Vector3 = into * (capsule[0] as Vector3).lerp(capsule[1], k / 8.0)
			var hull: float = actor.shape.hull_radius(p)
			var depth := hull - Vector2(p.x, p.z).length()
			if hull > 0.0 and depth > deepest:
				deepest = depth
				spot = p
		if deepest > 0.0:
			report["%s | %s | %s | %s" % [actor.name, garment, capsule[3], pose]] = [1, deepest, spot]


func settle(actor: Node3D, speed: float, frames: int, tone: String = "", talking: bool = false) -> void:
	actor.tone = tone
	actor.talking = talking
	actor.phrase = 0.0
	for f in frames:
		actor.animate(speed, 1.0 / 60)


func run() -> void:
	var shots := "--shots" in OS.get_cmdline_user_args()
	var only := ""
	var hidden := PackedStringArray()
	var pose_only := ""
	var look := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			only = arg.substr(7)
		if arg.begins_with("--hide="):
			hidden = arg.substr(7).split(",")
		if arg.begins_with("--pose="):
			pose_only = arg.substr(7)
		if arg.begins_with("--look="):
			look = arg.substr(7)
			only = "Eleonora"
	var stage := Node3D.new()
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.9, 0.6, 0)
	stage.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("d9d4c8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	stage.add_child(env)
	if shots:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/clip"))
	var Delivery = preload("res://scripts/characters/gesture.gd")
	for role in ["Eleonora", "Mindinho", "Royce", "Mya", "Lothor", "Guarda"]:
		if only and role != only:
			continue
		var actor := preload("res://scripts/characters/actor.gd").new(role)
		stage.add_child(actor)
		if look:
			actor.wear(look.get_slice("+", 0), look.get_slice("+", 1))
		await process_frame
		check(actor.cloth.skeleton != null, "Sem tecido: " + role)
		actor.locks.cape_collision = not "--nocape" in OS.get_cmdline_user_args()
		for mesh in actor.find_children("*", "MeshInstance3D", true, false):
			if mesh.name in hidden or str(actor.get_path_to(mesh)).get_base_dir().get_file() in hidden:
				mesh.hide()
			if "--list" in OS.get_cmdline_user_args() and mesh.is_visible_in_tree():
				print("malha ", actor.get_path_to(mesh))
		var poses := {"parada": [0.0, 90, ""], "andando": [1.6, 97, ""], "correndo": [6.0, 83, ""], "fala": [0.0, 40, "fala"]}
		for t in Delivery.LENGTH:
			poses[t] = [0.0, int(Delivery.LENGTH[t] * 60 * 0.5), t]
		for pose: String in poses:
			if pose_only and pose != pose_only:
				continue
			var spec: Array = poses[pose]
			settle(actor, 0.0, 30)
			if spec[2] == "fala":
				settle(actor, 0.0, spec[1], "", true)
			else:
				settle(actor, spec[0], spec[1], spec[2], spec[2] != "")
			measure(actor, pose)
			if shots:
				var views := {"frente": [0.0, 2.1, 1.25, 1.0], "lado": [PI / 2, 2.1, 1.25, 1.0], "costas": [PI, 2.1, 1.25, 1.0], "quarto": [PI / 4, 2.1, 1.25, 1.0],
					"ombro_costas": [PI * 0.8, 0.95, 1.62, 1.3], "ombro_frente": [PI * 0.25, 0.95, 1.55, 1.3], "ombro_cima": [PI * 0.9, 0.7, 1.95, 1.3],
					"ombro_lado": [PI * 0.5, 0.8, 1.35, 1.3], "baixo_costas": [PI * 0.85, 1.0, 0.55, 1.15], "baixo_lado": [PI * 0.55, 0.9, 0.6, 1.15], "baixo_frente": [PI * 0.15, 0.9, 0.6, 1.15], "costas_perto": [PI * 0.97, 0.55, 1.5, 1.33], "cabelo": [PI * 0.68, 0.6, 1.3, 1.2], "nuca": [PI * 0.75, 0.5, 1.45, 1.5], "nuca_baixo": [PI * 0.9, 0.45, 1.15, 1.5], "cabeca_lado": [PI * 0.5, 0.55, 1.55, 1.5], "capa_topo": [PI, 0.7, 1.25, 1.22]}
				for view: String in views:
					var spec2: Array = views[view]
					var angle: float = spec2[0]
					var eye: Vector3 = Vector3(sin(angle), 0, cos(angle)) * float(spec2[1]) + Vector3(0, float(spec2[2]), 0)
					camera.position = actor.global_position + eye
					camera.look_at(actor.global_position + Vector3(0, float(spec2[3]), 0))
					camera.fov = 42
					await process_frame
					await process_frame
					root.get_texture().get_image().save_png("res://build/clip/%s_%s_%s.png" % [role, pose, view])
		actor.queue_free()
		await process_frame
	# Each pair is judged against the same pair at rest: the shoulder cap
	# around the arm is the garment's design, not a fault.
	var excess := {}
	for key: String in report:
		var parts := key.split(" | ")
		var rest: Array = report.get(" | ".join([parts[0], parts[1], parts[2], "parada"]), [0, 0.0])
		var extra: float = report[key][1] - rest[1]
		var pair := " | ".join([parts[0], parts[1], parts[2]])
		if extra > excess.get(pair, [0.0, ""])[0]:
			excess[pair] = [extra, parts[3], report[key][2]]
	for pose: String in hair_report:
		var entry: Array = hair_report[pose]
		print("Cabelo | capa | %.1f mm em %s, %d vértices por dentro | tronco %s" % [entry[0] * 1000, pose, entry[2], str(entry[1].snapped(Vector3.ONE * 0.01))])
		check(entry[0] <= LIMIT, "Cabelo atravessa a capa em " + pose)
	var keys := excess.keys()
	keys.sort()
	var worst := 0.0
	var faults := 0
	for key in keys:
		var entry: Array = excess[key]
		worst = maxf(worst, entry[0])
		if entry[0] > LIMIT:
			faults += 1
		if entry[0] > 0.004 or "--all" in OS.get_cmdline_user_args():
			print("%s | +%.1f mm em %s | tronco %s" % [key, entry[0] * 1000, entry[1], entry[2].snapped(Vector3.ONE * 0.01)])
	print("Roupa | pior excesso %.1f mm, %d pares acima de %.0f mm" % [worst * 1000, faults, LIMIT * 1000])
	check(faults == 0, "Roupa atravessa membros")
	quit(failures)
