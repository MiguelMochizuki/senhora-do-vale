extends Node3D
## The occupied yard: colliders under the sculpted castle (tools/winter.py),
## fires, snow and light.

var walls := StaticBody3D.new()
var fires: Array[OmniLight3D] = []
var elapsed := 0.0


func _ready() -> void:
	var document := GLTFDocument.new()
	var data := GLTFState.new()
	if document.append_from_file("res://assets/environments/winter.glb", data) != OK:
		push_error("Falha ao carregar Winterfell")
		return
	var castle := document.generate_scene(data)
	add_child(castle)
	drifts(castle)
	add_child(walls)
	block(Vector3(0, -0.25, 0), Vector3(30, 0.5, 40))
	for s: float in [-1.0, 1.0]:
		block(Vector3(15.18 * s, 4, 0), Vector3(0.5, 8, 41))
		block(Vector3(0, 4, 19.86 * s), Vector3(31, 8, 0.65))
		block(Vector3(s * 13.7, 2, -6), Vector3(3.36, 4, 8))
		block(Vector3(s * 2.9, 0.37, -15.7), Vector3(1.14, 0.74, 6))
		for z in [-10, -14, -18]:
			block(Vector3(s * 7.15, 3, z), Vector3(0.8, 6, 0.8))
	block(Vector3(13.7, 2, 8), Vector3(3.36, 4, 8))
	block(Vector3(-12.64, 1.5, 9.6), Vector3(1.54, 3, 1.5))
	block(Vector3(-9.22, 0.47, -8.13), Vector3(3.4, 0.94, 0.78))
	block(Vector3(0, 2, -19.21), Vector3(5, 4, 1.27))
	for spot in [Vector2(-4, -9), Vector2(4, -9), Vector2(-4, 17), Vector2(4, 17), Vector2(10, 5), Vector2(-10, -3), Vector2(10, -3)]:
		block(Vector3(spot.x, 0.6, spot.y), Vector3(0.76, 1.2, 0.76))
		fire(Vector3(spot.x, 1.68, spot.y), 4.5)
	fire(Vector3(0, 1.8, -18.2), 8)
	fire(Vector3(-11.8, 2, -6), 5)
	lighting()
	snow()


## Snow from the model is one flat near-white that burns out in the sun.
## Same shapes, but darker, with wind drifts and blue hollows.
func drifts(castle: Node3D) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
varying vec3 spot;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float value(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { spot = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment() {
	vec2 p = spot.xz+spot.y*0.7;
	float drift = value(p*vec2(0.55,1.3)+value(p*0.3)*2.0)*0.65+value(p*3.1)*0.25+value(p*11.0)*0.1;
	ALBEDO = mix(low,high,smoothstep(0.2,0.75,drift));
	ROUGHNESS = 1.0;
}
"""
	var tints := {"snow": ["8a9ebc", "bccbde"], "frost": ["7388a8", "95a9c4"]}
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var name_of: String = mesh.mesh.surface_get_material(i).resource_name
			if name_of in tints:
				var cover := ShaderMaterial.new()
				cover.shader = shader
				cover.set_shader_parameter("low", Color(tints[name_of][0]))
				cover.set_shader_parameter("high", Color(tints[name_of][1]))
				mesh.set_surface_override_material(i, cover)


## An invisible wall under the sculpted castle.
func block(center: Vector3, size: Vector3) -> void:
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	hit.shape = shape
	hit.position = center
	walls.add_child(hit)


## Grey sky, low sun and fog of the occupied castle.
func lighting() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	world.environment = air
	add_child(world)
	air.sky = Sky.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("495e84")
	sky.sky_horizon_color = Color("d4e3e9")
	air.sky.sky_material = sky
	air.background_mode = Environment.BG_SKY
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("bdcff0")
	air.ambient_light_energy = 0.55
	air.tonemap_exposure = 0.76
	air.fog_enabled = true
	air.fog_light_color = Color("b0c4d9")
	air.fog_density = 0.009
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 31, 0)
	sun.light_color = Color("fff0df")
	sun.light_energy = 0.44
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 46
	add_child(sun)


func fire(point: Vector3, radius: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = Color("ff8241")
	lamp.omni_range = radius
	fires.append(lamp)
	add_child(lamp)


func _process(delta: float) -> void:
	elapsed += delta
	for i in fires.size():
		fires[i].light_energy = 2.5 + 0.18 * sin(elapsed * 9.5 + i) + 0.23 * sin(elapsed * 16.1 + i * 4.2)


func snow() -> void:
	# A single instanced draw, driven by the shader, excluding the hall roof.
	var flakes := MultiMeshInstance3D.new()
	var field := MultiMesh.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.045, 0.045)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
	float phase = float(INSTANCE_ID);
	float t = TIME * (0.87 + fract(phase*0.283));
	vec3 p = MODEL_MATRIX[3].xyz;
	p.y = mod(p.y-t, 13.0);
	p.x += sin(t*0.96+phase)*0.7;
	p.z += cos(t*0.51+phase)*0.4;
	if (p.z < -9.0 && abs(p.x)<8.0 && p.y<10.0) p.y = -10.0;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p,1.0) + vec4(VERTEX.xy,0.0,0.0));
}
void fragment(){
	ALBEDO=vec3(0.94,0.98,1.0);
	ALPHA=(1.0-smoothstep(0.14,0.5,length(UV-vec2(0.5))))*0.75;
}
"""
	mesh.material = material
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = mesh
	field.instance_count = 3200
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for i in field.instance_count:
		var p := Vector3(rng.randf_range(-16, 16), rng.randf_range(0, 13), rng.randf_range(-21, 21))
		field.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
	flakes.multimesh = field
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)
