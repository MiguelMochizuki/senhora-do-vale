shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_opaque;

// The same paint for gauze and blush: see ink.gd.
uniform float sheer = 0.4;

uniform vec4 pigment : source_color;
uniform float metal;
uniform int fabric;
uniform float drawn; // 1 for features drawn on a face: even light, no outline
uniform vec3 motion; // gait phase, intensity, turning

varying float woven; // 1 where tools/cloth.py wove the garment

void vertex() {
	woven = step(0.5,UV2.y);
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
	if (IN_SHADOW_PASS) { discard; } // gauze lets the sun through
	if (drawn > 0.5) { NORMAL = VIEW; }
	float edge = min(1.0,abs(dot(NORMAL,VIEW)));
	float ink = 1.0-smoothstep(0.10,0.23,edge);
	vec3 base = pigment.rgb;
	if (fabric == 1 || fabric == 4) {
		float fold = dot(NORMAL,normalize(vec3(-0.82,0.0,0.57)));
		base *= 0.84 + 0.48*smoothstep(0.14,0.23,fold) + 0.25*smoothstep(0.85,0.92,fold);
	}
	ALBEDO = mix(base,vec3(0.026,0.012,0.02),ink*0.88*(1.0-woven));
	// Broad painted light and cool half-tone stay legible in shaded rooms.
	float key = dot(NORMAL,normalize(vec3(-0.56,0.55,0.63)));
	float plane = smoothstep(0.22,0.28,key);
	float accent = smoothstep(0.76,0.82,key);
	EMISSION = ALBEDO*(vec3(0.09,0.09,0.13)+vec3(0.22,0.185,0.14)*plane+0.10*accent);
	ALPHA = clamp(sheer + 0.45*ink*step(0.3,sheer), 0.0, 1.0);
	if (woven > 0.5) {
		// Gauze gathers colour where it is seen edge-on, and catches the light.
		EMISSION = base*(vec3(0.16,0.16,0.20)+vec3(0.34,0.31,0.27)*smoothstep(-0.4,0.95,key));
		ALPHA = clamp(sheer*(0.55+1.1*pow(1.0-edge,1.4)),0.0,0.92);
	}
	EMISSION += metal*vec3(0.49,0.38,0.23)*smoothstep(0.9,0.94,key);
}

void light() {
	float band = smoothstep(0.08,0.15,dot(NORMAL,LIGHT));
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*(0.025+0.19*band);
}
