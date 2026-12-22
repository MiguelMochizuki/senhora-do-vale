extends Node3D
## The skinned arms and legs shared by all actors (tools/limbs.py). They copy
## the actor's pivots, so nothing is animated twice.

var skeleton: Skeleton3D
var _joints: Array[Node3D] = []
var _axes: Array[Basis] = []
var _inverse_parent: Array[Basis] = []


## Adopts the skeleton and ties each bone to one of the actor's pivots.
func setup(actor: Node3D) -> bool:
	var model: Node3D = actor.call("module", "limbs")
	if not model:
		return false
	var rigs := model.find_children("*", "Skeleton3D", true, false)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if rigs.size() != 1 or meshes.size() != 1:
		model.free()
		return false
	var rig := rigs[0] as Skeleton3D
	var cloth := meshes[0] as MeshInstance3D
	var links := {"Root": self, "Torso": actor.get("torso")}
	var chains := {"Arm": "arms", "Elbow": "elbows", "Thigh": "legs", "Knee": "knees", "Ankle": "feet"}
	for joint: String in chains:
		var pivots: Array = actor.get(chains[joint])
		links[joint + "A"] = pivots[0]
		links[joint + "B"] = pivots[1]
	if not cloth.skin or rig.get_bone_count() != links.size():
		model.free()
		return false
	for i in rig.get_bone_count():
		var key := rig.get_bone_name(i)
		if not links.has(key):
			model.free()
			return false
		_joints.append(links[key])
		_axes.append(rig.get_bone_global_rest(i).basis)
		var parent := rig.get_bone_parent(i)
		_inverse_parent.append(Basis.IDENTITY if parent < 0 else rig.get_bone_global_rest(parent).basis.inverse())
	if not dye(cloth, {"coat": actor.get("coat"), "lining": actor.get("lining"),
		"thread": "edcb8d", "leather": "432c2b", "sole": "211922"}):
		model.free()
		return false
	skeleton = rig
	add_child(model)
	sync(actor)
	return true


## Colours the sleeves, hose and shoes; false if the model is not ours.
func dye(cloth: MeshInstance3D, colors: Dictionary) -> bool:
	for i in cloth.mesh.get_surface_count():
		var material := cloth.mesh.surface_get_material(i) as StandardMaterial3D
		if not material or not colors.has(material.resource_name.to_lower()):
			return false
		var dyed := material.duplicate() as StandardMaterial3D
		dyed.albedo_color = Color.html(colors[material.resource_name.to_lower()])
		dyed.metallic = 0.56 if material.resource_name == "Thread" else 0.0
		cloth.set_surface_override_material(i, dyed)
	return true


## Copies the pivots into the bones, in each bone's parent space.
func sync(_actor: Node3D) -> void:
	if not skeleton:
		return
	# Joint pivots use actor axes. Convert both rotation and translation
	# into each Blender bone's parent space, retaining the bind orientation.
	for i in _joints.size():
		var local := _joints[i].transform
		var parent := _inverse_parent[i]
		skeleton.set_bone_pose(i, Transform3D(parent * local.basis * _axes[i], parent * local.origin))
