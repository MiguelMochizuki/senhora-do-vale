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
uniform float gleam; // how much silk and satin shine
uniform float brocade; // 1 for cloth woven with a pattern of its own colour
uniform float nap; // 1 for velvet, bright where seen at a slant
uniform vec3 motion; // gait phase, intensity, turning

varying vec2 thread; // metres along the cloth
varying float open; // light that reaches a fold
varying float woven; // 1 where tools/cloth.py wove the garment

void vertex() {
	thread = UV;
	open = UV2.x;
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

// Neck and collarbones: the shade under the jaw, the notch, the two bones.
vec3 bust(vec3 base, vec3 p) {
	float ax = abs(p.x);
	float there = (1.0-smoothstep(0.15,0.18,ax))*smoothstep(0.42,0.44,p.y);
	// The chin shades the throat, the nape stays clear; not the parting.
	float dark = mix(0.22,0.58,smoothstep(-0.02,0.04,p.z))*smoothstep(0.545,0.615,p.y)*(1.0-smoothstep(0.66,0.72,p.y));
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

float grit(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p-i;
	f = f*f*f*(f*(f*6.0-15.0)+10.0);
	return mix(mix(grit(i),grit(i+vec2(1,0)),f.x),mix(grit(i+vec2(0,1)),grit(i+vec2(1,1)),f.x),f.y);
}

// Height of the cloth's own surface in metres: soft wrinkles and the weave,
// or the slanted stitches of metal thread. Threads fade before they shimmer.
float relief(vec2 p) {
	float fine = max(fwidth(p.x),fwidth(p.y));
	if (metal > 0.2) {
		return 0.00022*sin(2600.0*(p.x+0.6*p.y))*(1.0-smoothstep(0.0004,0.0011,fine));
	}
	float rumple = cloud(p*vec2(17.0,6.0)+3.0)+0.5*cloud(p*vec2(41.0,15.0));
	float weave = sin(3900.0*p.x)*sin(3900.0*p.y);
	return 0.0034*(1.0-0.45*gleam)*rumple+0.00010*weave*(1.0-smoothstep(0.0003,0.0008,fine));
}

// Brocade: a lattice of pointed ovals with a seven-petalled flower in each.
// Twelve fit around her, so the pattern closes at the back.
float damask(vec2 p) {
	vec2 q = p/vec2(0.10472,0.140);
	float net = cos(TAU*q.x)+cos(TAU*q.y);
	float soft_edge = 6.0*max(fwidth(q.x),fwidth(q.y))+0.04;
	float line = 1.0-smoothstep(0.10,0.10+soft_edge,abs(net));
	vec2 cell = fract(q+0.5)-0.5;
	vec2 other = fract(q)-0.5;
	cell = dot(cell,cell) < dot(other,other) ? cell : other;
	float r = length(cell*vec2(1.0,1.15));
	float petal = 0.10+0.15*pow(abs(cos(3.5*atan(cell.x,cell.y))),0.7);
	float bloom = 1.0-smoothstep(petal,petal+0.16*soft_edge,r);
	bloom *= smoothstep(0.045,0.045+0.16*soft_edge,r)+1.0-smoothstep(0.025,0.030,r);
	return max(line,clamp(bloom,0.0,1.0));
}

vec3 rumpled(vec3 n, vec3 at, float high) {
	vec3 dx = dFdx(at);
	vec3 dy = dFdy(at);
	vec3 r1 = cross(dy,n);
	vec3 r2 = cross(n,dx);
	float det = dot(dx,r1);
	// Across the edge of a fold the differences explode: keep the slope sane.
	vec3 slope = sign(det)*(dFdx(high)*r1+dFdy(high)*r2)/max(abs(det),1e-12);
	return normalize(n-slope*min(1.0,0.55/max(length(slope),1e-6)));
}

void fragment() {
	// The engine already turns the normal of a face seen from behind.
	if (drawn > 0.5) { NORMAL = VIEW; }
	float edge = min(1.0,abs(dot(NORMAL,VIEW)));
	float ink = 1.0-smoothstep(0.10,0.23,edge);
	vec3 base = pigment.rgb;
	float cloth = woven*(1.0-soft)*(1.0-drawn);
	if (cloth > 0.5) { NORMAL = rumpled(NORMAL,VERTEX,relief(thread)); }
	if (cloth < 0.5 && (fabric == 1 || fabric == 4)) {
		float fold = dot(NORMAL,normalize(vec3(-0.82,0.0,0.57)));
		base *= 0.84 + 0.48*smoothstep(0.14,0.23,fold) + 0.25*smoothstep(0.85,0.92,fold);
	}
	if (soft > 0.5) {
		vec3 p = (trunk*INV_VIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
		base = bust(base,p);
		// A thin outline on neck and bust, as the cloth beside them has.
		ink *= 1.0-0.75*(1.0-smoothstep(0.15,0.18,abs(p.x)))*smoothstep(0.42,0.44,p.y)*(1.0-smoothstep(0.62,0.65,p.y));
	}
	float figure = brocade > 0.5 && cloth > 0.5 ? damask(thread) : 0.0;
	if (cloth > 0.5) {
		// Dye takes unevenly, and the depth of a fold keeps a warmer shade.
		base *= 0.93+0.14*cloud(thread*vec2(9.0,5.0));
		base *= mix(1.0,mix(0.93,1.10,figure),brocade);
		base = mix(base*vec3(0.40,0.40,0.47),base,smoothstep(0.10,0.85,open));
	}
	ALBEDO = mix(base,mix(vec3(0.026,0.012,0.02),base*0.22,cloth),ink*mix(0.88,0.42*open*open,cloth));
	ALBEDO *= mix(vec3(1.0),SKIN_TONE,soft);
	// Broad painted light and cool half-tone stay legible in shaded rooms.
	float key = dot(NORMAL,normalize(vec3(-0.56,0.55,0.63)));
	float plane = smoothstep(0.22,0.28,key);
	float accent = smoothstep(0.76,0.82,key);
	EMISSION = ALBEDO*(vec3(0.09,0.09,0.13)+vec3(0.22,0.185,0.14)*plane+0.10*accent);
	if (cloth > 0.5) {
		float roll = smoothstep(-0.45,0.95,key);
		float deep = 0.35+0.65*open;
		EMISSION = ALBEDO*deep*(vec3(0.10,0.10,0.15)+vec3(0.29,0.25,0.19)*roll*roll);
		// Fuzz catches light at the rim; silk throws it back in a soft streak.
		EMISSION += base*open*(1.0-gleam)*0.16*pow(1.0-edge,2.5)*(0.4+roll);
		EMISSION += (base*1.3+0.02)*nap*open*0.55*pow(1.0-edge,1.7)*(0.35+roll);
		EMISSION += (base+0.05)*max(gleam,0.42*figure)*open*0.34*pow(max(key,0.0),7.0);
	}
	EMISSION = mix(EMISSION,skin_glow(NORMAL,VIEW,ALBEDO),soft);
	EMISSION += metal*mix(vec3(0.49,0.38,0.23),ALBEDO*1.5,cloth)*mix(smoothstep(0.9,0.94,key),pow(max(key,0.0),9.0),cloth);
}

void light() {
	float facing = dot(NORMAL,LIGHT);
	float cloth = woven*(1.0-soft)*(1.0-drawn);
	float band = mix(smoothstep(0.08,0.15,facing),skin_band(facing),soft);
	band = mix(band,1.25*smoothstep(-0.12,1.0,facing)*(0.45+0.55*open),cloth);
	// The hair above her brow veils the sun, it does not cut her face in two.
	float reach = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION,1.0,0.6*soft) : ATTENUATION;
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*reach*(0.025+0.19*band);
}
