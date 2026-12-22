shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Eleonora's hair. UV runs around each lock (x) and along it (y), which
// gives the direction of the strands: fine streaks follow it and the light
// slides across it in two soft bands, like silk.
uniform vec4 pigment : source_color;
uniform vec4 blend : source_color = vec4(0.36, 0.175, 0.105, 1.0);
uniform vec4 gloss : source_color = vec4(1.0, 0.72, 0.46, 1.0);
uniform vec3 motion;

float hash(float n) { return fract(sin(n*127.1)*43758.5453); }
float streak(float x) {
	float i = floor(x);
	return mix(hash(i), hash(i+1.0), smoothstep(0.0, 1.0, fract(x)));
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	// The exported tangents turn around the lock, so the binormal follows it.
	vec3 along = normalize(BINORMAL+vec3(0.0, 1e-5, 0.0));
	float id = floor(UV.y)*17.0;
	float fine = streak(UV.x*34.0+id)*0.6+streak(UV.x*90.0+id*3.0)*0.4;
	vec3 base = mix(pigment.rgb, blend.rgb, 0.62);
	base *= 0.74+0.5*fine;
	// Locks darken where they tuck under each other, with no hard line.
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	base *= mix(0.50, 1.0, smoothstep(0.05, 0.55, facing));
	vec3 lamp = normalize(vec3(-0.30, 0.80, 0.55));
	vec3 middle = normalize(lamp+VIEW);
	vec3 shifted = normalize(along+NORMAL*(0.10+0.16*(fine-0.5)));
	float across = sqrt(max(0.0, 1.0-pow(dot(shifted, middle), 2.0)));
	vec3 second = normalize(along-NORMAL*(0.22+0.2*(fine-0.5)));
	float wide = sqrt(max(0.0, 1.0-pow(dot(second, middle), 2.0)));
	float lit = smoothstep(-0.15, 0.6, dot(NORMAL, lamp));
	float shine = pow(across, 70.0)*0.62*lit*(0.5+fine);
	float glow = pow(wide, 14.0)*0.30*lit;
	ALBEDO = base;
	float key = smoothstep(-0.2, 0.85, dot(NORMAL, lamp));
	EMISSION = base*(vec3(0.13, 0.12, 0.15)+vec3(0.26, 0.21, 0.17)*key);
	EMISSION += base*glow*1.6+gloss.rgb*shine*0.55;
}

void light() {
	float soft = smoothstep(-0.25, 0.75, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*(0.02+0.24*soft);
}
