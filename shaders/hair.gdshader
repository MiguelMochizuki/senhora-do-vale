shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Eleonora's hair. UV runs around each lock (x) and along it (y). UV2.x is
// half the width of a flat lock, in decimetres, and 0 for a round one; UV2.y
// is 1 where the lock ends in loose hairs. Fine strands run along every lock,
// of the same thickness on all of them, and the light slides across them in
// two soft bands, like silk.
uniform vec4 pigment : source_color;
uniform vec4 blend : source_color = vec4(0.265, 0.130, 0.082, 1.0);
uniform vec4 gloss : source_color = vec4(1.0, 0.70, 0.46, 1.0);
uniform vec3 motion;
global uniform vec3 hair_tone; // the player's choice

float hash(float n) { return fract(sin(n*127.1)*43758.5453); }
float streak(float x) {
	float i = floor(x);
	return mix(hash(i), hash(i+1.0), smoothstep(0.0, 1.0, fract(x)));
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	// The exported tangents turn around the lock, so the binormal follows it.
	vec3 along = normalize(BINORMAL+vec3(0.0, 1e-5, 0.0));
	float v = 1.0-UV.y; // as portrait.py wrote it
	float id = floor(v)*17.0;
	float t = clamp((v-floor(v))/0.98, 0.0, 1.0);
	bool flat_lock = UV2.x > 0.001;
	// Across the lock, in millimetres.
	float s = cos(UV.x*TAU);
	float x = flat_lock ? s*UV2.x*100.0 : UV.x*42.0;
	x += 1.1*sin(t*5.0+id);
	float px = 1700.0*abs(VERTEX.z)/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	// Seen at a slant, a lock shows more hairs in each pixel.
	px = max(px, flat_lock ? 0.9*fwidth(x) : 0.0);
	// A lock narrows towards its end, and its hairs gather there.
	px /= UV2.y > 0.5 ? 1.0-0.85*t*t*t : 1.0;
	float near = 1.0-smoothstep(0.20, 0.75, px);
	float clump = streak(x*0.22+id);
	float lockl = mix(0.5, streak(x*0.75+id*3.0), 1.0-smoothstep(0.7, 2.2, px));
	float fine = mix(0.5, streak(x*2.6+id*7.0), near);
	float grain = clump*0.36+lockl*0.34+fine*0.30;

	if (UV2.y > 0.5) {
		// Hairs of different lengths, not a blade, in a few groups: thinner
		// ones would break into dots from where the player stands.
		float hair = streak(s*3.2+id*5.0);
		if (t > 0.84+0.22*hair) { discard; }
	}

	vec3 base = mix(pigment.rgb, blend.rgb, 0.84)*hair_tone;
	base *= 0.66+0.86*grain;
	base *= mix(0.82, 1.06, smoothstep(0.0, 0.35, t));
	base = mix(base, base*vec3(1.18, 1.04, 0.92), 0.8*smoothstep(0.45, 1.0, t));
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (flat_lock) {
		// Sheets lie over each other: only their rims sink a little.
		base *= mix(0.74, 1.0, smoothstep(1.0, 0.72, abs(s)));
		base *= mix(0.70, 1.0, smoothstep(0.0, 0.40, facing));
	} else {
		base *= mix(0.42, 1.0, smoothstep(0.05, 0.60, facing));
	}
	vec3 lamp = normalize(vec3(-0.30, 0.80, 0.55));
	vec3 middle = normalize(lamp+VIEW);
	float jitter = grain-0.5;
	vec3 shifted = normalize(along+NORMAL*(0.10+0.34*jitter));
	float across = sqrt(max(0.0, 1.0-pow(abs(dot(shifted, middle)), 2.0)));
	vec3 second = normalize(along-NORMAL*(0.22+0.40*jitter));
	float wide = sqrt(max(0.0, 1.0-pow(abs(dot(second, middle)), 2.0)));
	float lit = smoothstep(-0.15, 0.6, dot(NORMAL, lamp));
	float shine = pow(across, 60.0)*lit*(0.25+1.5*grain*grain);
	float glow = pow(wide, 12.0)*0.34*lit;
	ALBEDO = base;
	float key = smoothstep(-0.3, 0.9, dot(NORMAL, lamp));
	EMISSION = base*(vec3(0.12, 0.10, 0.12)+vec3(0.27, 0.22, 0.18)*key);
	EMISSION += base*glow*1.7+gloss.rgb*shine*0.34;
}

void light() {
	float soft = smoothstep(-0.25, 0.75, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*(0.02+0.24*soft);
}
