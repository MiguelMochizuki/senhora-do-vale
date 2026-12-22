// Light on Eleonora's skin, shared by her face and by her neck and hands, so
// the jaw line shows no seam. It rolls off, and turns red before it gets dark.

global uniform vec3 skin_tone; // the player's choice, over the painted skin
#define SKIN_TONE (vec3(0.93, 0.955, 0.97)*skin_tone) // keeps the red from burning out

vec3 skin_glow(vec3 normal, vec3 view, vec3 base) {
	float key = dot(normal, normalize(vec3(-0.56, 0.55, 0.63)));
	float lit = smoothstep(-0.30, 0.85, key);
	vec3 glow = base*mix(vec3(0.125, 0.082, 0.092), vec3(0.330, 0.285, 0.245), lit);
	// Blood shows where light fades.
	glow += base*vec3(0.075, 0.012, 0.004)*smoothstep(-0.35, 0.10, key)*(1.0-smoothstep(0.10, 0.60, key));
	// A soft sheen, and the sky along the edges.
	glow += vec3(0.060, 0.050, 0.042)*pow(max(key, 0.0), 9.0);
	glow += base*vec3(0.05, 0.06, 0.08)*pow(clamp(1.0-abs(dot(normal, view)), 0.0, 1.0), 2.5);
	return glow;
}

float skin_band(float facing) {
	return smoothstep(-0.35, 0.90, facing);
}
