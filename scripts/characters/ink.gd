extends RefCounted
## Repaints imported materials with the game's drawn look (shaders/), choosing
## cloth, hair, gauze or skin by the names given in Blender.

const PAINT = preload("res://shaders/illustration.gdshader")
## Materials that let light through, by the start of their name.
const GAUZE = preload("res://shaders/sheer.gdshader")
const SHEER := {"Tule": 0.42, "Rubor": 0.03}
const SILK = preload("res://shaders/hair.gdshader")
## Colours of Eleonora's hair, by which her portrait names its materials.
const TRESSES := ["2b1716", "43221b", "5f3020", "743a23", "351b19", "a05d36", "905236", "945635", "a55e36"]
## Everything tools/features.py draws on her face.
const DRAWN := ["Esclera", "Iris", "IrisClara", "Aro", "Pupila", "Luz", "Cilio", "Dobra", "Sombra", "Sobrancelha",
	"Labio", "LabioBaixo", "LabioLuz", "Boca", "Brilho", "Nariz", "Rubor"]
## Eleonora's skin, lit softly.
const SKIN := Color("dfa88c")

var palette := {}
var flexible: Array[ShaderMaterial] = []


## Repaints every mesh under [param node]. Materials are shared by source.
func dress(node: Node) -> void:
	if node is MeshInstance3D and node.visible:
		var fabric := 0
		if node.skin and node.name == "Cape":
			fabric = 4
		elif node.skin:
			# Skinned meshes move with their bones (the hair has real physics).
			fabric = 0
		elif node.name == "Cape":
			fabric = 1
		elif node.name == "Robe":
			fabric = 2
		elif node.name == "Eleonora":
			fabric = 3
		for index in node.mesh.get_surface_count():
			var source: Material = node.get_active_material(index)
			if not source is StandardMaterial3D or source.vertex_color_use_as_albedo:
				continue
			var key := str(source.get_instance_id()) + "_" + str(fabric)
			if not palette.has(key):
				var paint := ShaderMaterial.new()
				paint.shader = PAINT
				for kind: String in SHEER:
					if source.resource_name.begins_with(kind):
						paint.shader = GAUZE
						paint.set_shader_parameter("sheer", SHEER[kind])
				if source.resource_name in TRESSES and node.name == "Eleonora":
					paint.shader = SILK
				if source.resource_name in DRAWN or source.resource_name.begins_with("Pele "):
					paint.set_shader_parameter("drawn", 1.0)
				var tint: Color = source.albedo_color
				if absf(tint.r - SKIN.r) + absf(tint.g - SKIN.g) + absf(tint.b - SKIN.b) < 0.05:
					paint.set_shader_parameter("soft", 1.0)
				paint.set_shader_parameter("pigment", source.albedo_color)
				paint.set_shader_parameter("metal", source.metallic)
				paint.set_shader_parameter("fabric", fabric)
				palette[key] = paint
				if fabric:
					flexible.append(paint)
			if node.material_override:
				node.material_override = palette[key]
			else:
				node.set_surface_override_material(index, palette[key])
	for child in node.get_children():
		dress(child)


func sway(phase: float, intensity: float, turn: float) -> void:
	for material in flexible:
		material.set_shader_parameter("motion", Vector3(phase, intensity, turn))
