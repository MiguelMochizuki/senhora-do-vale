shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The drawn look of everything that is neither hair nor gauze: light in bands,
// woven cloth, features and skin. ink.gd fills the uniforms by material name.

uniform vec4 pigment : source_color;
uniform float metal;
uniform int fabric;
uniform float drawn; // 1 for features drawn on a face: even light, no outline
uniform float soft; // 1 for her skin: light rolls off instead of breaking in bands
uniform vec3 motion; // gait phase, intensity, turning

void vertex() {
	float h = max(-VERTEX.y, 0.0);
	float phase = motion.x - 4.0*h;
	if (fabric == 1) {
		float edge = smoothstep(0.02,1.34,h);
		VERTEX.x += edge*(0.034*sin(2.3*TIME-3.0*h)+0.047*motion.y*sin(phase)-0.14*motion.z);
		VERTEX.z -= edge*(0.025*sin(11.0*VERTEX.x+3.7*TIME-5.0*h)+motion.y*(0.15+0.065*cos(phase*2.0)));
		VERTEX.y += edge*motion.y*(0.055+0.031*sin(phase*2.0+VERTEX.x*7.0));
	} else if (fabric == 2) {
		float hem = smoothstep(0.0,0.78,h);
		VERTEX.x += hem*(0.033*motion.y*sin(phase)+0.055*motion.z);
		VERTEX.z += hem*motion.y*(0.035+0.10*cos(phase*2.0));
		VERTEX.y += hem*motion.y*(0.034+0.032*sin(phase*2.0));
	} else if (fabric == 3) {
		float lock = smoothstep(0.16,0.59,h);
		VERTEX.x += lock*(0.014*sin(TIME*2.5-7.0*h)+0.025*motion.y*sin(phase)-0.06*motion.z);
		VERTEX.z -= lock*motion.y*(0.06+0.025*sin(phase*2.0));
	}
}

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (drawn > 0.5) { NORMAL = VIEW; }
	float edge = abs(dot(NORMAL,VIEW));
	float ink = 1.0-smoothstep(0.10,0.23,edge);
	vec3 base = pigment.rgb;
	if (fabric == 1 || fabric == 4) {
		float fold = dot(NORMAL,normalize(vec3(-0.82,0.0,0.57)));
		base *= 0.84 + 0.48*smoothstep(0.14,0.23,fold) + 0.25*smoothstep(0.85,0.92,fold);
	}
	ALBEDO = mix(base,vec3(0.026,0.012,0.02),ink*0.88);
	// Broad painted light and cool half-tone stay legible in shaded rooms.
	float key = dot(NORMAL,normalize(vec3(-0.56,0.55,0.63)));
	float plane = mix(smoothstep(0.22,0.28,key),smoothstep(-0.35,0.70,key),soft);
	float accent = mix(smoothstep(0.76,0.82,key),0.55*smoothstep(0.55,1.0,key),soft);
	EMISSION = ALBEDO*(vec3(0.09,0.09,0.13)+vec3(0.22,0.185,0.14)*plane+0.10*accent);
	// Blood under the skin keeps its shaded side warm.
	EMISSION += soft*ALBEDO*vec3(0.085,0.020,0.012)*(1.0-plane);
	EMISSION += metal*vec3(0.49,0.38,0.23)*smoothstep(0.9,0.94,key);
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float band = mix(smoothstep(0.08,0.15,facing),smoothstep(-0.40,0.80,facing),soft);
	// The hair above her brow veils the sun, it does not cut her face in two.
	float reach = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION,1.0,0.6*soft) : ATTENUATION;
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*reach*(0.025+0.19*band);
}
