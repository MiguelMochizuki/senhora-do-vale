shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The drawn look of everything that is neither hair nor gauze: light in bands,
// woven cloth, features and skin. ink.gd fills the uniforms by material name.

#include "res://shaders/skin.gdshaderinc"

uniform vec4 pigment : source_color;
uniform float metal;
uniform int fabric;
uniform float drawn; // 1 for features drawn on a face: even light, no outline
uniform float soft; // 1 for her skin: light rolls off instead of breaking in bands
uniform mat4 trunk; // from the world to her torso, for the soft skin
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

// Neck and collarbones: the shade under the jaw, the notch, the two bones.
vec3 bust(vec3 base, vec3 p) {
	float ax = abs(p.x);
	float there = (1.0-smoothstep(0.15,0.18,ax))*smoothstep(0.42,0.44,p.y);
	float dark = 0.75*smoothstep(0.535,0.605,p.y);
	float bone = 0.520+0.13*ax;
	float along = smoothstep(0.008,0.024,ax)*(1.0-smoothstep(0.085,0.135,ax));
	dark += 0.34*along*exp(-pow((p.y-bone+0.0085)/0.0050,2.0));
	dark += 0.26*along*exp(-pow((p.y-bone-0.0100)/0.0065,2.0));
	dark += 0.42*exp(-pow(ax/0.010,2.0)-pow((p.y-0.517)/0.0075,2.0));
	float cord = 0.012+0.36*(p.y-0.52);
	dark += 0.10*exp(-pow((ax-cord+0.007)/0.0085,2.0))*smoothstep(0.515,0.535,p.y);
	base *= mix(vec3(1.0),vec3(0.70,0.50,0.46),clamp(dark,0.0,1.0)*there);
	return base*(1.0+0.10*along*there*exp(-pow((p.y-bone)/0.0045,2.0)));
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
	if (soft > 0.5) { base = bust(base,(trunk*INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xyz); }
	ALBEDO = mix(base,vec3(0.026,0.012,0.02),ink*0.88);
	ALBEDO *= mix(vec3(1.0),SKIN_TONE,soft);
	// Broad painted light and cool half-tone stay legible in shaded rooms.
	float key = dot(NORMAL,normalize(vec3(-0.56,0.55,0.63)));
	float plane = smoothstep(0.22,0.28,key);
	float accent = smoothstep(0.76,0.82,key);
	EMISSION = ALBEDO*(vec3(0.09,0.09,0.13)+vec3(0.22,0.185,0.14)*plane+0.10*accent);
	EMISSION = mix(EMISSION,skin_glow(NORMAL,VIEW,ALBEDO),soft);
	EMISSION += metal*vec3(0.49,0.38,0.23)*smoothstep(0.9,0.94,key);
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float band = mix(smoothstep(0.08,0.15,facing),skin_band(facing),soft);
	// The hair above her brow veils the sun, it does not cut her face in two.
	float reach = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION,1.0,0.6*soft) : ATTENUATION;
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*reach*(0.025+0.19*band);
}
