extends Node3D
## Every person in the game: a rig of pivots (torso, head, arms, legs) posed by
## code each tick, the clothes and hair hung on it, and the face.
##
## The role given to new() picks body, colours and garments. animate() is the
## one entry point per tick; cloth and hair follow it as soft bodies.

const GOLD := "edcb8d"
const BOOT := "33222a"

var eyes: Array[Node3D] = []
var brows: Array[Node3D] = []
var lips: Array[Node3D] = []
var opening: Node3D
var talking := false
var feeling := "neutral"
var mood_weight := Vector3.ZERO
var cape: Node3D
var woven_cape: Node3D
var torso := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var clock := 0.0
var stride := 0.0
var ink := preload("res://scripts/characters/ink.gd").new()
var elbows: Array[Node3D] = []
var wrists: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var in_air := false
var impact := 0.0
var flight := 0.0
var gait := 0.0
var sprint := 0.0
var bank := 0.0
var speech := 0.0
var phrase := 0.0
var tone := ""
var footing := preload("res://scripts/characters/footing.gd").new()
var limbs := preload("res://scripts/characters/limb_rig.gd").new()
var cloth := preload("res://scripts/characters/cloth.gd").new()
## Soft-body physics every character inherits: the body's collision shape,
## and the cape and long hair that simulate against it (scripts/characters/physics/).
var shape := preload("res://scripts/characters/physics/body_shape.gd").new()
var drape := preload("res://scripts/characters/physics/cape.gd").new()
var locks := preload("res://scripts/characters/physics/hair.gd").new()
var soft_bodies: Array = []

const Delivery = preload("res://scripts/characters/gesture.gd")

var materials := {}
var skin := "dca283"
var hair := "41221d"
var coat := "6886a6"
var lining := "384563"

const NORTH := {
	"Roose": ["c9957c", "665853", "786b68", "4b4345", Vector3(1.11, 1.10, 1.08)],
	"Ramsay": ["ddb099", "302122", "49383c", "30282c", Vector3(1.07, 1.09, 1.07)],
	"Theon": ["c8a48d", "695044", "746b61", "514a44", Vector3(0.94, 1.12, 0.98)],
	"Sentinela": ["af7962", "3d2e25", "685559", "3a3436", Vector3(1.15, 1.09, 1.11)],
	"Jon": ["d3a98b", "2a1f1c", "26262b", "1a1a1e", Vector3(1.05, 1.11, 1.05)],
	"Miguel": ["d9a88a", "3a2620", "27365c", "1b2440", Vector3(0.98, 1.10, 1.0)],
	"Harry": ["dfb193", "a57b4a", "5b82b4", "8d3338", Vector3(1.07, 1.12, 1.06)],
	"Sam": ["dcae96", "4a342a", "26262b", "1a1a1e", Vector3(1.28, 1.09, 1.24)],
	"Irmao": ["b98a72", "4b4540", "2a2a2f", "1b1b1f", Vector3(1.1, 1.09, 1.08)]
}

var _stooped := false
## 1 while riding: the legs take the saddle pose (see horse.gd).
var seated := 0.0

## Sitting on a log or bench. The owner lowers the actor by SEAT.
const SEAT := 0.32

var resting := false
## In a fight, places the weapon arm after the walk cycle (see fighter.gd).
var stance := Callable()


func _init(role: String) -> void:
	name = role
	var lady := role in ["Eleonora", "Mya", "Criada"]
	var knight := role == "Royce"
	if role == "Eleonora":
		skin = "dfa88c"
	if role in NORTH:
		var style: Array = NORTH[role]
		skin = style[0]
		hair = style[1]
		coat = style[2]
		lining = style[3]
		scale = style[4]
		_stooped = role == "Theon"
	elif role == "Mya":
		coat = "427168"
		lining = "334f46"
		hair = "241e21"
	elif role == "Criada":
		coat = "c9bfae"
		lining = "7d8590"
		hair = "5a3a2a"
		skin = "d49a7c"
	elif role == "Guarda":
		coat = "2c4a6e"
		lining = "1f2c44"
		hair = "3a2a22"
		skin = "c99474"
		scale = Vector3(1.08, 1.04, 1.08)
	elif role in ["Shella", "Corvo", "Salteador", "Desertor", "Caçador"]:
		# Clan chief of the Stone Crows: furs and dark leather.
		coat = "4a3e33"
		lining = "6d5a45"
		hair = "2a1d17"
		skin = "c08d6c"
		scale = Vector3(1.0, 0.98, 1.0)
	elif role == "Walder":
		coat = "5d6c7f"
		lining = "8f8a80"
		hair = "cfc8bd"
		skin = "d9b39a"
		scale = Vector3(0.95, 0.9, 0.95)
		_stooped = true
	elif role == "Taverneiro":
		coat = "6b4a36"
		lining = "8a7a64"
		hair = "6e625a"
		skin = "c8917a"
		scale = Vector3(1.12, 1.0, 1.12)
	elif role == "Cranogmano":
		coat = "4f5a3d"
		lining = "3a4230"
		hair = "3b2c1e"
		skin = "b98a68"
		scale = Vector3(0.92, 0.93, 0.92)
	elif role == "Lothor":
		coat = "524751"
		lining = "352432"
		hair = "1c1816"
		scale = Vector3(1.12, 1.07, 1.12)
	elif knight:
		coat = "926044"
		lining = "473031"
		hair = "ada095"
		skin = "c28d70"
		scale = Vector3(1.18, 1.06, 1.1)
	elif not lady:
		coat = "234748"
		lining = "162333"
		hair = "31222a"
		scale = Vector3(1.04, 1.02, 1.02)
	add_child(torso)
	torso.add_child(head)
	head.position.y = 0.729
	head.scale = Vector3.ONE * 0.88
	_face(lady or role == "Shella", knight)
	var neck := _band(torso, 0.54, 0.16, 0.056 if role == "Eleonora" else 0.072, 0.063 if role == "Eleonora" else 0.065, skin)
	if role == "Eleonora":
		neck.scale.z = 0.86
	_band(torso, 0.32, 0.42, 0.228, 0.145, coat)
	_band(torso, 0.13, 0.075, 0.156, 0.162, BOOT)
	_ball(torso, Vector3(0, 0.13, 0.11), Vector3(0.074, 0.061, 0.022), GOLD)
	var hem := -0.774 if lady else -0.16
	_band(torso, (hem + 0.1) / 2, 0.1 - hem, 0.155, 0.36 if lady else 0.265, coat)
	_band(torso, hem, 0.024, 0.36 if lady else 0.268, 0.362 if lady else 0.27, GOLD)
	# Mantle and embroidered clasp.
	var mantle := _band(torso, -0.102, 1.264, 0.201, 0.398, lining)
	cape = mantle
	if lady:
		_gown()
	mantle.scale.z = 0.25
	mantle.position.z = -0.235
	mantle.rotation.x = 0.16
	_band(torso, 0.506, 0.092, 0.127, 0.28, lining)
	_ball(torso, Vector3(0, 0.466, 0.18), Vector3(0.085, 0.085, 0.029), GOLD)
	_ball(torso, Vector3(0, 0.466, 0.196), Vector3(0.046, 0.046, 0.02), "75d7ea")
	for side: int in [-1, 1]:
		var arm := joint(torso, Vector3(side * 0.208, 0.447, 0))
		arms.append(arm)
		_ball(arm, Vector3.ZERO, Vector3(0.148, 0.15, 0.182), lining)
		_band(arm, -0.12, 0.255, 0.073, 0.046, coat)
		_band(arm, -0.076, 0.015, 0.066, 0.065, GOLD)
		var elbow := joint(arm, Vector3.DOWN * 0.247)
		elbows.append(elbow)
		_ball(elbow, Vector3.ZERO, Vector3(0.096, 0.093, 0.089), coat)
		_band(elbow, -0.12, 0.24, 0.056, 0.038, coat)
		_band(elbow, -0.185, 0.075, 0.05, 0.044, lining)
		for stripe in [0.15, 0.17, 0.22]:
			_band(elbow, -stripe, 0.008, 0.051, 0.05, GOLD)
		var hand := joint(elbow, Vector3.DOWN * 0.238)
		wrists.append(hand)
		_ball(hand, Vector3(0, -0.042, 0), Vector3(0.056, 0.105, 0.086), skin)
		_ball(hand, Vector3(-side * 0.019, -0.055, 0.042), Vector3(0.026, 0.067, 0.031), skin).rotation.x = 0.34
		for finger in 4:
			var length := [0.062, 0.073, 0.078, 0.071][finger] as float
			var digit := _ball(hand, Vector3(-side * 0.009, -0.073 - length * 0.39, (finger - 1.5) * 0.018), Vector3(0.023, length, 0.021), skin)
			digit.rotation.z = -side * 0.26
		if side == 1 and role == "Eleonora":
			_ball(hand, Vector3(0.002, -0.089, -0.009), Vector3(0.033, 0.014, 0.028), "d4dbe2")
		var thigh := joint(self, Vector3(0.088 * side, 0.813, 0))
		legs.append(thigh)
		_band(thigh, -0.19, 0.38, 0.098, 0.068, lining)
		var knee := joint(thigh, Vector3.DOWN * 0.38)
		knees.append(knee)
		_ball(knee, Vector3.ZERO, Vector3(0.13, 0.132, 0.12), lining)
		_band(knee, -0.186, 0.372, 0.074, 0.049, BOOT)
		_band(knee, -0.074, 0.042, 0.084, 0.079, BOOT)
		var ankle := joint(knee, Vector3.DOWN * 0.372)
		feet.append(ankle)
		_ball(ankle, Vector3(0, -0.015, 0.047), Vector3(0.12, 0.091, 0.228), BOOT)
	var suits := {"Eleonora": "costume", "Mindinho": "counsel", "Royce": "bronze", "Lothor": "bronze", "Mya": "counsel", "Guarda": "bronze"}
	suits.merge({"Shella": "bronze", "Corvo": "bronze", "Salteador": "counsel", "Taverneiro": "counsel", "Caçador": "bronze", "Desertor": "bronze", "Walder": "counsel", "Cranogmano": "counsel"})
	suits.merge({"Roose": "counsel", "Ramsay": "bronze", "Sentinela": "bronze", "Theon": "counsel"})
	suits.merge({"Jon": "bronze", "Miguel": "counsel", "Harry": "bronze", "Sam": "counsel", "Irmao": "bronze"})
	if role in suits:
		torso.add_child(cloth)
		var weighted := cloth.setup(suits[role])
		if weighted:
			shape.measure(cloth.outfit)
			if drape.build(cloth, shape, role.hash()):
				soft_bodies.append(drape)
		var costume := cloth if weighted else module(suits[role])
		if costume != null and role in DYES:
			_dye(costume, DYES[role])
		if costume != null:
			for piece in torso.get_children():
				if piece is MeshInstance3D and piece != neck:
					piece.hide()
			if not weighted:
				torso.add_child(costume)
			woven_cape = costume.find_child("Cape", true, false)
	else:
		torso.add_child(cloth)
	add_child(limbs)
	if limbs.setup(self):
		for pivot in arms + elbows + legs + knees + feet:
			for mesh in pivot.get_children():
				if mesh is MeshInstance3D and not (pivot in arms and mesh.position == Vector3.ZERO and not cloth.skeleton):
					mesh.free()
	ink.dress(self)
	clock = float(role.hash() % 730) * 0.01
	animate(0, 0)


## Sleeve pieces of the dress worn now, riding on the arm pivots.
var _sleeves: Array[Node] = []
## Those that fall to the ground on their own (scripts/characters/physics/hanging_sleeve.gd).
var _falls: Array = []
var _portrait: Node3D


## Changes Eleonora's dress and hairstyle in place (scripts/characters/wardrobe.gd).
## Her face and body stay the same; the soft bodies are measured again.
func wear(dress: String, style: String) -> void:
	var fashion: Dictionary = preload("res://scripts/characters/wardrobe.gd").DRESSES[dress]
	soft_bodies.clear()
	shape = preload("res://scripts/characters/physics/body_shape.gd").new()
	drape = preload("res://scripts/characters/physics/cape.gd").new()
	locks = preload("res://scripts/characters/physics/hair.gd").new()
	for piece in _sleeves:
		piece.free()
	_sleeves.clear()
	_falls.clear()
	cloth.free()
	cloth = preload("res://scripts/characters/cloth.gd").new()
	torso.add_child(cloth)
	woven_cape = null
	if cloth.setup(dress):
		shape.measure(cloth.outfit)
		if drape.build(cloth, shape, name.hash()):
			soft_bodies.append(drape)
		woven_cape = cloth.outfit.find_child("Cape", true, false)
		for i in 2:
			for part: Array in [["SleeveArm", arms[i]], ["SleeveElbow", elbows[i]], ["SleeveHang", elbows[i]]]:
				var piece: Node3D = cloth.outfit.find_child(part[0] + "AB"[i], true, false)
				if piece:
					piece.get_parent().remove_child(piece)
					piece.owner = null
					part[1].add_child(piece)
					piece.transform = Transform3D.IDENTITY
					_sleeves.append(piece)
					if part[0] == "SleeveHang":
						_falls.append(preload("res://scripts/characters/physics/hanging_sleeve.gd").new(piece, part[1]))
	coat = fashion.coat
	lining = fashion.lining
	if limbs.skeleton:
		limbs.dye(limbs.skeleton.find_children("*", "MeshInstance3D", true, false)[0], fashion)
	var portrait := module("portrait_" + style)
	if portrait:
		_portrait.free()
		_portrait = portrait
		head.add_child(portrait)
		_hair(locks.from_portrait(portrait))
	_finish(fashion)
	ink.dress(self)
	for mesh: MeshInstance3D in head.find_children("Cheek*", "MeshInstance3D", true, false):
		var paint := mesh.get_surface_override_material(0).duplicate() as ShaderMaterial
		paint.set_shader_parameter("sheer", fashion.get("corado", 0.03))
		mesh.set_surface_override_material(0, paint)
	animate(0, 0)


var _jewels: Array[Node] = []


## Make-up, earrings and gloves of an outfit.
func _finish(fashion: Dictionary) -> void:
	for jewel in _jewels:
		jewel.free()
	_jewels.clear()
	var colours: Dictionary = fashion.get("rosto", {})
	for mesh: MeshInstance3D in head.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var source := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if source and String(source.resource_name) in ["Sombra", "Labio", "LabioBaixo", "LabioLuz"]:
				var dyed := source.duplicate() as StandardMaterial3D
				if colours.has(source.resource_name):
					dyed.albedo_color = Color.html(colours[source.resource_name])
				mesh.set_surface_override_material(i, dyed)
	for i in 2:
		var side := float(i * 2 - 1)
		if fashion.has("brinco"):
			_jewels.append(_ball(head, Vector3(side * 0.122, -0.047, 0.004), Vector3.ONE * 0.008, "d5dbe6"))
			_jewels.append(_ball(head, Vector3(side * 0.123, -0.061, 0.004), Vector3(0.012, 0.018, 0.012), fashion.brinco))
		var part := 0
		for mesh in wrists[i].get_children():
			if mesh is MeshInstance3D and mesh.mesh is SphereMesh:
				var glove := StandardMaterial3D.new()
				var covered: bool = fashion.has("luva") and (part == 0 or fashion.get("dedos", false))
				# The seventh is her ring.
				if part == 6:
					mesh.visible = not covered and not fashion.has("luva")
				else:
					glove.albedo_color = Color.html(fashion.luva if covered else skin)
					mesh.material_override = glove
				part += 1


## Escort garments reuse the council and knight patterns, dyed by material name.
const DYES := {
	"Roose": {"Seda": "786b68", "Veludo": "4b4345", "Manto": "aa8185", "Tinta": "372f32",
		"Prata": "d0bba9", "Brocado": "a28178", "Ouro velho": "b9a18e"},
	"Ramsay": {"Bronze brunido": "47383c", "Couro": "2c2123", "Manto": "915e67", "Tinta": "21181d",
		"Ferro": "665b60", "Patina": "7b484f", "Ouro velho": "a88580"},
	"Sentinela": {"Bronze brunido": "5d5858", "Couro": "403331", "Manto": "ab7d83", "Tinta": "2c2629",
		"Ferro": "888080", "Patina": "7c635d", "Ouro velho": "907a73"},
	"Theon": {"Seda": "746b61", "Veludo": "62584f", "Manto": "514a44", "Tinta": "3e3733",
		"Prata": "675d54", "Brocado": "625951", "Ouro velho": "72675d"},
	"Lothor": {"Bronze brunido": "4a4950", "Couro": "2e2326", "Manto": "352432", "Tinta": "1c1618",
		"Ferro": "7d7f86", "Patina": "524751", "Ouro velho": "9a8462"},
	"Guarda": {"Bronze brunido": "8c97a6", "Couro": "3a2c26", "Manto": "2c4a6e", "Tinta": "1d2433",
		"Ferro": "9aa1ab", "Patina": "c9cfd6", "Ouro velho": "c8ccd2"},
	"Shella": {"Bronze brunido": "5a4a3a", "Couro": "3a2d22", "Manto": "6d5a45", "Tinta": "231a14",
		"Ferro": "6e6a62", "Patina": "4a3e33", "Ouro velho": "8a7458"},
	"Corvo": {"Bronze brunido": "4d463c", "Couro": "33281f", "Manto": "57504a", "Tinta": "1f1915",
		"Ferro": "5f5c57", "Patina": "41382f", "Ouro velho": "6e6152"},
	"Salteador": {"Seda": "6b5a44", "Veludo": "4f4233", "Manto": "5e4a3a", "Tinta": "271f18",
		"Prata": "7d776b", "Brocado": "584a38", "Ouro velho": "74664c"},
	"Taverneiro": {"Seda": "6b4a36", "Veludo": "5a3d2d", "Manto": "8a7a64", "Tinta": "2c1f18",
		"Prata": "8a8274", "Brocado": "5e4433", "Ouro velho": "8a7350"},
	"Caçador": {"Bronze brunido": "4a4146", "Couro": "2f2526", "Manto": "6e3d44", "Tinta": "1d1719",
		"Ferro": "5c585c", "Patina": "3b3236", "Ouro velho": "7a5a50"},
	"Desertor": {"Bronze brunido": "5b5a60", "Couro": "3a2f2c", "Manto": "8f6a70", "Tinta": "231d20",
		"Ferro": "6c6c72", "Patina": "4d4447", "Ouro velho": "7a6a5a"},
	"Walder": {"Seda": "5d6c7f", "Veludo": "3e4756", "Manto": "8f8a80", "Tinta": "23262c",
		"Prata": "b7b9bd", "Brocado": "4e5766", "Ouro velho": "9c8f78"},
	"Cranogmano": {"Seda": "4f5a3d", "Veludo": "3a4230", "Manto": "5d5a40", "Tinta": "23261c",
		"Prata": "8a8c78", "Brocado": "4a4f38", "Ouro velho": "7a7458"},
	"Jon": {"Bronze brunido": "34343a", "Couro": "1f1c1e", "Manto": "1c1c21", "Tinta": "121214",
		"Ferro": "6d7078", "Patina": "26262b", "Ouro velho": "5d5a58"},
	"Irmao": {"Bronze brunido": "3a3a3f", "Couro": "2a2524", "Manto": "232327", "Tinta": "151517",
		"Ferro": "5e6066", "Patina": "2d2d32", "Ouro velho": "4c4947"},
	"Sam": {"Seda": "2a2a30", "Veludo": "212126", "Manto": "1e1e22", "Tinta": "131315",
		"Prata": "55565c", "Brocado": "2b2b31", "Ouro velho": "55504a"},
	"Miguel": {"Seda": "2f4272", "Veludo": "223056", "Manto": "1b2440", "Tinta": "121830",
		"Prata": "c3ccd9", "Brocado": "3a4d80", "Ouro velho": "aab4c4"},
	"Harry": {"Bronze brunido": "9fb0c6", "Couro": "4a2f2a", "Manto": "8d3338", "Tinta": "3a1d22",
		"Ferro": "c3cad4", "Patina": "5b82b4", "Ouro velho": "d2b06a"},
	"Mya": {"Seda": "427168", "Veludo": "334f46", "Manto": "5a4632", "Tinta": "2a231d",
		"Prata": "b9b4a8", "Brocado": "6b5a43", "Ouro velho": "a08a5e"},
}


func _dye(node: Node, colors: Dictionary) -> void:
	if node is MeshInstance3D and node.mesh:
		for i in node.mesh.get_surface_count():
			var source := node.mesh.surface_get_material(i) as StandardMaterial3D
			if source and colors.has(source.resource_name):
				var dyed := source.duplicate() as StandardMaterial3D
				dyed.albedo_color = Color.html(colors[source.resource_name])
				node.set_surface_override_material(i, dyed)
	for child in node.get_children():
		_dye(child, colors)


## Loads assets/characters/<id>.glb, or null when there is none.
func module(id: String) -> Node3D:
	var path := "res://assets/characters/" + id + ".glb"
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var data := GLTFState.new()
	if doc.append_from_file(path, data) != OK:
		return null
	return doc.generate_scene(data) as Node3D


func _band(parent: Node3D, y: float, h: float, top: float, bottom: float, dye: String) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 16
	shape.height = h
	shape.top_radius = top
	shape.bottom_radius = bottom
	return _part(parent, shape, Vector3.UP * y, Vector3(1, 1, 0.71), dye)


func _ball(parent: Node3D, pos: Vector3, size: Vector3, dye: String) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 9
	return _part(parent, shape, pos, size, dye)


## A mesh with a material shared by every part of the same colour.
func _part(parent: Node3D, shape: Mesh, pos: Vector3, size: Vector3, dye: String) -> MeshInstance3D:
	if not materials.has(dye):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color.html(dye)
		if dye == GOLD:
			mat.metallic = 0.55
			mat.roughness = 0.36
		materials[dye] = mat
	var part := MeshInstance3D.new()
	parent.add_child(part)
	part.mesh = shape
	part.material_override = materials[dye]
	part.position = pos
	part.scale = size
	# At game scale the face details and fingertips cover at most a few
	# pixels at courtyard distances. Keep their close-up geometry intact.
	if shape is SphereMesh and size[size.max_axis_index()] < 0.09:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 8.0 if size[size.max_axis_index()] < 0.025 else 16.0
		part.visibility_range_end_margin = 0.6
	return part


func joint(parent: Node3D, origin: Vector3) -> Node3D:
	var pivot := Node3D.new()
	parent.add_child(pivot)
	pivot.position = origin
	return pivot


## Cosmetic simulation only. Navigation, foot placement, dialogue and gesture
## timing remain at the physics tick, including for actors behind the player.
var _fabric_tick := 0
var _visual_delay := 0.0
var _visual_phase := 0.0
var _visual_started := false


## animate() at a rate that falls with distance to the camera.
func ambient_motion(speed: float, delta: float, turn: float = 0.0) -> void:
	var detail := _fabric_detail()
	_visual_delay += delta
	if detail > 0:
		# Stagger distant poses so the entire patrol does not run its IK on
		# one physics tick. The routine still moves its root every tick.
		var idle := speed < 0.01 and gait < 0.02
		var hz := 30.0
		if detail == 3:
			hz = 6.0
		elif detail == 2:
			hz = 10.0 if idle else 20.0
		elif idle:
			hz = 20.0
		if not _visual_started:
			_visual_phase = float(get_instance_id() % 17) / 17.0
			_visual_started = true
		_visual_phase += delta * hz
		if _visual_phase < 1.0:
			return
		_visual_phase = fmod(_visual_phase, 1.0)
	animate(speed, minf(0.17, _visual_delay), false, 0.0, turn)
	_visual_delay = 0.0


## How often cloth is solved: 0 every tick, higher when far or out of sight.
func _fabric_detail() -> int:
	if not is_inside_tree() or talking or not tone.is_empty():
		return 0
	var lens := get_viewport().get_camera_3d()
	if not lens:
		return 0
	var center := global_position + Vector3.UP
	var distance := center.distance_squared_to(lens.global_position)
	# Resting fabric needs fewer solver iterations in the wide follow shot.
	# Preserve full iterations for close-ups, jumps and changes of direction.
	if distance >= 3.0 * 3.0 and distance < 4.5 * 4.5 and gait < 0.01 and absf(bank) < 0.01 and flight < 0.01 and impact < 0.01:
		return 1
	if distance < 4.5 * 4.5:
		return 0
	if lens.is_position_behind(center):
		return 3
	return 2 if distance > 10 * 10 else 1


## Poses the whole body for this tick: gait, breath, face, gestures, then the
## feet, cloth and hair that depend on them.
func animate(speed: float, delta: float, airborne: bool = false, vertical: float = 0.0, turn: float = 0.0) -> void:
	clock += delta
	var blend := 1.0 - exp(-delta * 12)
	if in_air and not airborne:
		impact = 1.0
	in_air = airborne
	impact *= exp(-delta * 7)
	flight = lerpf(flight, float(airborne), blend)
	gait = lerpf(gait, clampf(speed / 3.2, 0, 1), blend)
	sprint = lerpf(sprint, clampf((speed - 3.4) / 2.6, 0, 1), blend)
	bank = lerpf(bank, clampf(turn, -1, 1), blend)
	speech = lerpf(speech, float(talking), blend)
	if talking:
		phrase += delta
	_features(delta)
	stride = fmod(stride + delta * minf(14.6, speed * 3.38) * (1.0 - 0.65 * flight), TAU)
	var weight := gait * (1.0 - flight)
	var swing := sin(stride) * weight
	var rise := sin(stride * 2 - 0.8) * weight
	var stress := speech * pow(maxf(0, sin(phrase * 4.2)), 2)
	var breath := sin(clock * 2.16)
	var bounce := (0.021 + 0.019 * sprint) * rise - 0.075 * impact
	torso.position = Vector3(0.021 * cos(stride) * weight, 0.861 + bounce + 0.004 * breath, 0)
	torso.rotation = Vector3(0.048 * gait + 0.12 * sprint + 0.14 * impact + 0.018 * breath, 0.14 * swing + 0.043 * speech, 0.032 * swing - 0.11 * bank)
	head.rotation.y = -torso.rotation.y * 0.74 + sin(clock * 1.14) * 0.04 + speech * 0.075 * sin(phrase * 3.3) + 0.24 * bank
	head.rotation.x = -torso.rotation.x * 0.72 + sin(clock * 1.7) * 0.023 + 0.075 * stress - 0.04 * mood_weight.y + 0.06 * mood_weight.z
	head.rotation.z += 0.04 * bank
	if _stooped:
		var tremor := sin(clock * 31.0) * maxf(0.0, sin(clock * 1.73)) * (1.0 - gait)
		torso.rotation.x += 0.17 + 0.007 * tremor
		torso.position.x += 0.002 * tremor
		head.rotation.x += 0.16 - 0.12 * speech
		head.rotation.z -= 0.085
	cape.rotation.x = 0.16 + 0.023 * sin(clock * 2.0) + gait * 0.1
	cape.position.z = -0.235 - (cape.rotation.x - 0.16) * 0.6
	if cloth.skeleton:
		cloth.animate(delta, stride, gait, sprint, bank, flight, impact)
	elif woven_cape:
		woven_cape.rotation.x = cape.rotation.x - 0.14 + 0.07 * flight
	ink.sway(stride, gait * 0.75 + sprint * 0.25 + flight * 0.2, bank)
	for i in 2:
		var sign_side := float(i * 2 - 1)
		var cycle := stride + PI * i
		var back := maxf(0, cos(cycle)) * weight
		var lead := sin(cycle) * weight
		var emphasis := smoothstep(0.06, 0.55, phrase) * (1.0 - smoothstep(1.15, 1.98, phrase))
		# The speaking hand is placed by IK below (Delivery.reach), clear of the collar.
		var gesture := 0.0
		var reach := 0.72 if name == "Royce" else 1.0
		arms[i].rotation = Vector3(0.1 + lead * (0.39 + 0.22 * sprint) - gesture * 0.84 * reach - flight * 0.35, -sign_side * gesture * 0.74, sign_side * (0.135 + 0.09 * gait + 0.45 * flight - 0.035 * gesture))
		elbows[i].rotation.x = -0.24 - 0.32 * gait - 0.61 * sprint - 0.17 * back - gesture * (1.62 + stress * 0.18) - 0.04 * breath
		wrists[i].rotation = Vector3(-0.14 * gesture + 0.07 * lead, sign_side * gesture * 0.8, -sign_side * 0.08)
		var bend := 0.10 + back * (0.67 + 0.55 * sprint) + 0.63 * impact + flight * (0.82 + 0.25 * sign_side)
		var thigh := -lead * (0.42 + 0.20 * sprint) - 0.46 * bend - flight * (0.25 * sign_side + vertical * 0.026)
		legs[i].position.y = 0.811 + bounce
		legs[i].rotation = Vector3(thigh, 0, 0)
		knees[i].rotation.x = bend
		feet[i].rotation = Vector3(-thigh - bend + back * 0.46 + flight * 0.31, 0, 0)
		# Keep the supporting sole above the stone as the hips settle.
		var clearance := 0.38 * cos(thigh) + 0.372 * cos(thigh + bend) + 0.061
		legs[i].position.y = maxf(legs[i].position.y, clearance)
		if seated > 0:
			# Astride: thighs down and around the barrel, knees bent back.
			legs[i].position.y = 0.811
			legs[i].rotation = Vector3(-0.62 * seated, 0, sign_side * 0.44 * seated)
			knees[i].rotation.x = 0.82 * seated
			feet[i].rotation = Vector3(-0.2 * seated, 0, 0)
	if resting:
		for i in 2:
			var out := float(i * 2 - 1)
			legs[i].position.y = 0.811
			legs[i].rotation = Vector3(-1.32, 0, out * 0.12)
			knees[i].rotation.x = 1.32
			feet[i].rotation = Vector3.ZERO
	elif seated <= 0:
		footing.update(self, speed, delta)
	if tone.is_empty() and speech > 0.0:
		# An open hand in front of the chest, below the brooch, on each phrase.
		var emphasis := smoothstep(0.06, 0.55, phrase) * (1.0 - smoothstep(1.15, 1.98, phrase))
		var i := int(name == "Eleonora")
		var side := float(i * 2 - 1)
		var lift := 0.025 * pow(maxf(0, sin(phrase * 4.2)), 2)
		Delivery.reach(self, i, Vector3(side * 0.17, 1.15 + lift, 0.33), Vector3(0.12, 0.85, 0.25), speech * emphasis * (1.0 - gait))
	if not tone.is_empty():
		Delivery.pose(self, tone)
	if stance.is_valid():
		stance.call()
	if cloth.skeleton:
		cloth.shoulders(self)
	var detail := _fabric_detail()
	_fabric_tick += 1
	var interval := 1
	if detail >= 2:
		interval = 4 if detail == 2 else 6
	if not soft_bodies.is_empty() and (_fabric_tick + get_instance_id()) % interval == 0:
		shape.update(self, delta * interval, gait)
		for body in soft_bodies:
			body.detail = detail
			# Throttled poses must not feed a 100–170 ms step into Verlet.
			body.update(self, minf(delta, 1.0 / 30.0))

	for fall in _falls if is_inside_tree() else []:
		fall.update(self, shape, global_position.y + (SEAT if resting else 0.0), delta)
	limbs.sync(self)


## The primitive skirt and bodice of whoever has no tailored outfit.
func _gown() -> void:
	_band(torso, 0.565, 0.097, 0.083, 0.105, coat)
	_band(torso, 0.614, 0.008, 0.085, 0.086, GOLD)
	for side: int in [-1, 1]:
		for row in 6:
			_ball(torso, Vector3(side * 0.023, 0.181 + row * 0.044, 0.115 + row * 0.007),
				Vector3(0.015, 0.048, 0.014), GOLD).rotation.z = side * -0.71
		for j in 3:
			var fold := _ball(torso, Vector3(side * 0.13, 0.46 - 0.023 * j, 0.122),
				Vector3(0.289, 0.054, 0.078), "52627e" if j == 1 else lining)
			fold.rotation.z = -side * (0.21 + 0.18 * j)
	# Continuous pleated overskirt, with a cream central insert and gold piping.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments := 144
	for i in segments:
		var distance := mini(i, segments - i - 1)
		var shade := coat
		if distance < 6:
			shade = "f8deba"
		elif distance in [6, 10, 22, 48]:
			shade = GOLD
		var corners: Array[Vector3] = []
		for j: int in [i, i + 1]:
			var a := TAU * j / segments
			var radial := Vector3(sin(a), 0, cos(a) * 0.71)
			corners.append(radial * 0.162 + Vector3.UP * 0.103)
			corners.append(radial * (0.388 + 0.024 * cos(18 * a)) - Vector3.UP * 0.79)
		for index: int in [0, 2, 1, 1, 2, 3]:
			surface.set_color(Color.html(shade))
			surface.add_vertex(corners[index])
	surface.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var folds := MeshInstance3D.new()
	folds.mesh = surface.commit()
	folds.material_override = cloth
	torso.add_child(folds)


## Head and features: sculpted in Blender where there is a portrait, else made
## of primitives.
func _face(lady: bool, knight: bool) -> void:
	var portrait := module("portrait_vale") if name == "Eleonora" else null
	if name in ["Royce", "Mindinho"] or String(name) in NORTH:
		portrait = module(name)
	if portrait:
		head.add_child(portrait)
		_portrait = portrait
		_hair(locks.from_portrait(portrait))
	else:
		_basic_head()
	if not (name == "Eleonora" and _drawn_features()):
		_features_mesh(lady, knight, portrait != null)
	if not portrait and not _hanging.is_empty():
		# Lanes from one side round the back to the other.
		var order: Array = []
		for row in [0, 1, 2, 3]:
			order.append(_hanging[Vector2i(-1, row)])
		for row in [3, 2, 1, 0]:
			order.append(_hanging[Vector2i(1, row)])
		_hair(locks.from_chains(head, order, 0.04))


## Long hair joins the soft bodies, after the cape it rests on.
func _hair(found: bool) -> void:
	if not found:
		return
	locks.shape = shape
	locks.cape = drape if drape in soft_bodies else null
	soft_bodies.append(locks)


func _basic_head() -> void:
	_ball(head, Vector3(0, 0.019, 0), Vector3(0.259, 0.315, 0.28), skin)
	_ball(head, Vector3(0, -0.066, 0.037), Vector3(0.21, 0.183, 0.197), skin)
	_ball(head, Vector3(0, 0.052, -0.055), Vector3(0.308, 0.311, 0.317), hair)
	_ball(head, Vector3(0, -0.013, 0.139), Vector3(0.031, 0.088, 0.038), skin).rotation.x = -0.27
	_ball(head, Vector3(0, -0.041, 0.152), Vector3(0.043, 0.03, 0.029), skin)


const IRIS := {"Jon": "5f6873", "Miguel": "5a3d28", "Harry": "4f7896", "Sam": "5d6a70"}


## Primitive eyes, brows, lips and ears. [param custom] means that a sculpted
## head lies under them.
func _features_mesh(lady: bool, knight: bool, custom: bool) -> void:
	opening = _ball(head, Vector3(0, -0.082, 0.136), Vector3(0.064, 0.008, 0.009), "482021")
	for s: int in [-1, 1]:
		var eye := Node3D.new()
		head.add_child(eye)
		eyes.append(eye)
		eye.position = Vector3(s * 0.051, 0.008, 0.128)
		if custom:
			eye.position.z = 0.119
		eye.rotation.y = s * 0.29
		eye.rotation.z = s * 0.09
		_ball(eye, Vector3.ZERO, Vector3(0.057, 0.023, 0.014), "fff1db")
		_ball(eye, Vector3(0, 0.002, 0.007), Vector3(0.023, 0.022, 0.008), IRIS.get(String(name), "536041"))
		_ball(eye, Vector3(0, 0.002, 0.011), Vector3(0.012, 0.015, 0.006), "241513")
		_ball(eye, Vector3(-0.005, 0.007, 0.015), Vector3.ONE * 0.005, "ffffff")
		_ball(eye, Vector3(0, 0.01, 0.007), Vector3(0.066, 0.007, 0.011), "321814")
		var brow := _ball(head, Vector3(s * 0.053, 0.039, 0.128), Vector3(0.073, 0.015, 0.017), hair)
		brow.rotation.y = s * 0.35
		brows.append(brow)
		lips.append(_ball(head, Vector3(s * 0.018, -0.078, 0.135), Vector3(0.047, 0.014, 0.015), "994840"))
		_ball(head, Vector3(s * 0.124, -0.018, 0), Vector3(0.041, 0.084, 0.048), skin)
		if lady and not custom:
			_locks(s)
		elif not lady and not custom:
			_ball(head, Vector3(s * 0.03, -0.062, 0.134), Vector3(0.08, 0.027, 0.025), hair).rotation.z = -s * 0.32
			_ball(head, Vector3(s * 0.114, 0.061, 0.022), Vector3(0.05, 0.164, 0.088), hair)
	if not lady and not custom:
		_ball(head, Vector3(0, -0.134, 0.079), Vector3(0.173 if knight else 0.086, 0.112, 0.105), hair)
	lips.append(_ball(head, Vector3(0, -0.089, 0.132), Vector3(0.062, 0.016, 0.016), "be6454"))


## Eleonora's features come drawn from Blender (tools/features.py). They hang
## on the same pivots the primitive ones use, so every expression works.
var _drawn := false


## Hangs assets/characters/features.glb on the head's pivots. False without it.
func _drawn_features() -> bool:
	var model := module("features")
	if not model:
		return false
	var parts := {}
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		parts[String(mesh.name)] = mesh
	opening = _ball(head, Vector3(0, -0.082, 0.131), Vector3(0.034, 0.008, 0.006), "5a2226")
	for tag in ["A", "B"]:
		var side := -1.0 if tag == "A" else 1.0
		var eye := Node3D.new()
		head.add_child(eye)
		eyes.append(eye)
		eye.position = parts["Eye_Esclera" + tag].position
		for part: String in parts:
			if part.begins_with("Eye_") and part.ends_with(tag):
				_adopt(parts[part], eye)
				parts[part].position = Vector3.ZERO
		_adopt(parts["Brow" + tag], head)
		brows.append(parts["Brow" + tag])
		_adopt(parts["Lip" + tag], head)
		lips.append(parts["Lip" + tag])
		_adopt(parts["LipSeam" + tag], parts["Lip" + tag])
		parts["LipSeam" + tag].position = Vector3.ZERO
		_ball(head, Vector3(side * 0.119, -0.012, -0.004), Vector3(0.028, 0.062, 0.038), skin).rotation.z = -side * 0.12
	for part: String in parts:
		if part.begins_with("Nose") or part.begins_with("Cheek"):
			_adopt(parts[part], head)
	_adopt(parts["LipLow"], head)
	lips.append(parts["LipLow"])
	for part: String in ["LipLow_Luz", "LipLow_Brilho"]:
		_adopt(parts[part], parts["LipLow"])
		parts[part].position = Vector3.ZERO
	model.free()
	_drawn = true
	return true


func _adopt(part: Node3D, parent: Node3D) -> void:
	part.get_parent().remove_child(part)
	part.owner = null
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)


## Hanging lock nodes of a primitive head, by (side, row), top to bottom.
var _hanging := {}


## One side of a primitive head's hair; the hanging rows join the soft bodies.
func _locks(side: int) -> void:
	for i in 11:
		var a := 0.16 + i * 0.245
		var pos := Vector3(side * sin(a) * 0.149, 0.165 - i * 0.014, cos(a) * 0.137 - 0.043)
		_ball(head, pos, Vector3(0.066, 0.061, 0.079), hair if i % 2 else "653327").rotation.z = side * 0.67
	_ball(head, Vector3(side * 0.078, 0.131, 0.084), Vector3(0.199, 0.091, 0.108), hair).rotation.z = -side * 0.57
	for row in 4:
		for k in 7:
			var a := 1.28 + row * 0.54
			var pos := Vector3(side * (0.16 * sin(a) + 0.016 * sin(k * 1.8 + row)), 0.06 - k * 0.08, cos(a) * 0.147 - 0.067 - k * 0.021)
			var lock := _ball(head, pos, Vector3(0.091 - k * 0.006, 0.174, 0.111), "592c20" if row % 2 else hair)
			lock.rotation.z = side * cos(k * 1.8 + row) * 0.34
			lock.rotation.x = 0.24
			if not _hanging.has(Vector2i(side, row)):
				_hanging[Vector2i(side, row)] = []
			_hanging[Vector2i(side, row)].append(lock)


func expression(mood: String) -> void:
	feeling = mood


## Starts or ends the movement of the lips and the hands.
func speak(active: bool) -> void:
	if active:
		phrase = 0
	else:
		tone = ""
	talking = active


## Moves eyes, brows and lips to the present feeling, and the mouth to speech.
func _features(delta: float) -> void:
	var target := Vector3(float(feeling == "desconfiada"), float(feeling == "feliz"), float(feeling == "raiva"))
	mood_weight = mood_weight.lerp(target, 1.0 - exp(-9.0 * delta))
	var doubt := mood_weight.x
	var joy := mood_weight.y
	var anger := mood_weight.z
	var syllable := maxf(0, 0.5 + 0.37 * sin(phrase * 24.6) + 0.26 * sin(phrase * 16.1))
	var gap := speech * syllable * 0.012 * smoothstep(0.04, 0.17, absf(sin(phrase * 3.3)))
	opening.scale.y = 0.007 + gap
	opening.position.y = -0.082 - gap * 0.44
	lips[2].position.y = -0.089 - gap + (joy * 0.004 if _drawn else 0.0)
	var blink := clampf(absf(fmod(clock, 3.7) - 3.58) * 12, 0.04, 1)
	for i in 2:
		var side := 2 * i - 1
		brows[i].rotation.z = side * (0.12 + 0.32 * anger + 0.2 * doubt - 0.17 * joy)
		brows[i].position.y = 0.038 + side * doubt * 0.012 + joy * 0.006 - anger * 0.011
		eyes[i].scale.y = blink * (1 - 0.25 * anger - 0.16 * joy - 0.25 * doubt)
		if _drawn:
			# Her drawn lips meet at the seam: they bend less and stay closed.
			lips[i].rotation.z = side * (0.15 * joy - 0.13 * anger + 0.02)
			lips[i].position.y = -0.078 + joy * 0.004
			continue
		lips[i].rotation.z = side * (0.4 * joy - 0.27 * anger - 0.09)
		lips[i].position.y = -0.078 + joy * 0.005 - anger * 0.003
	head.rotation.z = doubt * 0.095
