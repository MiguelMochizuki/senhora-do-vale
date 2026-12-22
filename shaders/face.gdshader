shader_type spatial;
render_mode specular_disabled;

// Eleonora's face, painted on the sculpted head: eyes, lids, brows, nose and
// mouth. Everything is measured in millimetres on the face, x to the side and
// y up, which portrait.py leaves in UV; UV2.x is 1 on the front. face.gd moves
// the uniforms: `lids` and what follows are the feeling, and `face_wide` and
// what follows her features, which tools/face_room.gd lets one sculpt.

#include "res://shaders/skin.gdshaderinc"

uniform vec4 pigment : source_color = vec4(0.875, 0.659, 0.549, 1.0);
uniform vec4 iris : source_color = vec4(0.41, 0.54, 0.63, 1.0);
uniform vec4 brow_dye : source_color = vec4(0.235, 0.115, 0.080, 1.0);
uniform vec4 shadow : source_color = vec4(0.79, 0.54, 0.46, 1.0);
uniform vec4 lip : source_color = vec4(0.735, 0.390, 0.370, 1.0);
uniform float blush = 0.30;

uniform vec2 lids = vec2(1.0); // how open the left and the right eye are
uniform float squint; // lower lids rise
uniform float droop; // the outer corners of the lids fall
uniform float frown_lid; // the inner half of the upper lids falls
uniform vec2 gaze; // of both irises, in mm
uniform vec2 brow_inner; // each brow, in mm
uniform vec2 brow_arch;
uniform float brow_tail;
uniform float squeeze; // brows towards each other
uniform float smile;
uniform float corner; // corners of the mouth without a smile
uniform float gap; // between the lips, in mm
uniform float wet; // tears held back
uniform float cheek; // cheeks rise
uniform float puff; // cheeks full of air
uniform float press; // lips against each other
uniform float pout; // lips forward
uniform float round_lips; // as for an O
uniform float sneer; // nose wrinkles, upper lip rises
uniform float skew; // one corner of the mouth above the other
uniform float jaw_side; // in mm

uniform float face_wide; // these ten in parts of the whole
uniform float face_long;
uniform float jaw_wide;
uniform float chin_wide;
uniform float chin_long; // in mm, like those without a note
uniform float chin_out;
uniform float cheek_out;
uniform float cheek_hollow;
uniform float eye_ball; // the eyeball fills the lids more, or less
uniform float plump; // from -1, gaunt, to 1, full: the flesh between the bones
uniform float apple; // round cheeks beside the nose
uniform float soft_shade; // how much of the painted shade of the bones is gone
uniform float nose_out;
uniform float nose_bridge;
uniform float nose_wide;
uniform float nose_lift;
uniform float lips_out;
uniform float eye_size = 1.0;
uniform float eye_tall = 1.10;
uniform float eye_apart;
uniform float eye_high;
uniform float eye_tilt;
uniform float iris_size = 1.10;
uniform float brow_high;
uniform float brow_curve;
uniform float brow_thick = 1.0;
uniform float brow_long;
uniform float brow_dark = 1.0;
uniform float mouth_wide;
uniform float mouth_high;
uniform float lip_upper = 1.0;
uniform float lip_lower = 1.0;
uniform float mouth_curve;
uniform float eye_deep; // how far the eyes sit into the face, in mm
uniform float eye_long = 1.0; // from corner to corner
uniform float eye_round; // -1 a slit, 1 a circle
uniform float crease_high; // fold of the upper lid, in mm
uniform float crease_line = 1.0; // 0: a smooth lid, without a fold
uniform float hood; // the skin of the brow hangs over the fold
uniform float lash_long = 1.0;
uniform float brow_slope; // outer end over the inner one, in mm
uniform float brow_apart;
uniform float nose_long;
uniform float nose_hump;
uniform float nose_tip;
uniform float bow_deep = 1.0; // the dip in the middle of the upper lip
uniform float lip_heart; // fullness gathered in the middle, or even
uniform float freckles;
uniform float mole;
uniform float jaw_curve; // the corner of the jaw rounds off, in parts of the whole
global uniform vec3 hair_tone;

// As in portrait.py: the face is longer below the eyes and narrower than the
// measures say.
const float LONG = 1.13;
const float WIDE = 0.90;
// The eyeball: its radius, and how far forward it comes, in mm.
const float BALL = 32.0;
const float BALL_FRONT = 119.5;
varying float depth; // of the skin, in mm

float hash(float n) { return fract(sin(n*127.1)*43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	float n = i.x+i.y*57.0;
	return mix(mix(hash(n), hash(n+1.0), f.x), mix(hash(n+57.0), hash(n+58.0), f.x), f.y);
}
float spot(vec2 p, vec2 centre, vec2 size) {
	vec2 d = (p-centre)/size;
	return exp(-dot(d, d));
}
// 1 where d > 0, with an edge `soft` wide, never thinner than a pixel.
float over(float d, float soft, float px) {
	float e = max(soft, px)*0.5;
	return smoothstep(-e, e, d);
}

// How far a point of the face moves, in mm: her features and her feeling.
vec3 sculpt(vec2 p, float front) {
	float a = abs(p.x), s = sign(p.x);
	vec2 q = vec2(a, p.y);
	vec3 d = vec3(0.0);
	d.x += p.x*WIDE*face_wide*(1.0-smoothstep(10.0, 90.0, p.y));
	d.x += p.x*WIDE*jaw_wide*exp(-pow((p.y+92.0)/38.0, 2.0));
	d.x -= p.x*WIDE*jaw_curve*exp(-pow((p.y+116.0)/19.0, 2.0));
	d.x += p.x*WIDE*chin_wide*exp(-pow((p.y+130.0)/17.0, 2.0));
	d.y += min(p.y-5.0, 0.0)*LONG*face_long;
	float below = 1.0-smoothstep(-94.0, -78.0, p.y);
	d.y -= chin_long*(1.0-smoothstep(-138.0, -96.0, p.y))+1.0*gap*below;
	d.x += jaw_side*below;
	vec3 f = vec3(0.0);
	f.z -= 0.25*gap*below;
	f.z += chin_out*spot(p, vec2(0.0, -127.0), vec2(25.0, 16.0));
	f.z += cheek_out*spot(q, vec2(64.0, -20.0), vec2(28.0, 19.0))-cheek_hollow*spot(q, vec2(66.0, -64.0), vec2(19.0, 24.0));
	// Flesh fills the cheek down to the jaw, rounds its line and the temple.
	f += vec3(4.5*s, -0.5, 7.0)*plump*spot(q, vec2(66.0, -66.0), vec2(27.0, 30.0));
	f += vec3(2.0*s, -1.0, 3.0)*plump*spot(q, vec2(40.0, -112.0), vec2(26.0, 17.0));
	f.z += 2.0*plump*spot(q, vec2(84.0, 30.0), vec2(20.0, 24.0));
	f += vec3(1.2*s, 1.2, 8.0)*apple*spot(q, vec2(46.0, -40.0), vec2(20.0, 17.0));
	f.z += nose_out*(1.0-smoothstep(-34.0, 14.0, p.y))*smoothstep(-53.0, -43.0, p.y)*exp(-pow(p.x/11.0, 2.0));
	f.z += nose_bridge*spot(p, vec2(0.0, -4.0), vec2(9.0, 22.0));
	f.z += nose_hump*spot(p, vec2(0.0, -16.0), vec2(8.0, 11.0));
	f += vec3(0.95*s, 0.0, 0.0)*nose_tip*spot(q, vec2(9.0, -38.0), vec2(8.0, 10.0));
	f.z += 0.45*nose_tip*spot(p, vec2(0.0, -38.0), vec2(13.0, 9.0));
	f.y -= nose_long*spot(p, vec2(0.0, -42.0), vec2(22.0, 13.0));
	// The socket goes in and the bone of the brow stays, or comes, over it.
	vec2 socket = vec2(50.5+eye_apart/WIDE, 7.0+eye_high);
	f.z -= eye_deep*spot(q, socket, vec2(27.0, 14.0));
	f.z += 0.35*eye_deep*spot(q, socket+vec2(0.0, 25.0), vec2(30.0, 9.0));
	// The lids lie round on the eyeball.
	f.z += (4.5+2.5*eye_ball)*spot(q, socket+vec2(0.0, 9.0), vec2(27.0, 8.5));
	f.z += (1.5+1.5*eye_ball)*spot(q, socket-vec2(0.0, 11.0), vec2(25.0, 6.5));
	f.x += s*nose_wide*spot(q, vec2(14.0, -38.0), vec2(9.0, 16.0));
	f.y += nose_lift*spot(p, vec2(0.0, -38.0), vec2(17.0, 12.0));
	f.z += (lips_out+3.0*pout-1.0*press)*spot(p, vec2(0.0, -82.0), vec2(28.0, 13.0));
	float up = smile+skew*s;
	f += vec3(1.5*s, 3.5, -0.5)*max(up, 0.0)*spot(q, vec2(38.0, -78.0), vec2(16.0, 14.0));
	f += vec3(0.6*s, 3.0, 3.6)*cheek*spot(q, vec2(58.0, -26.0), vec2(24.0, 15.0));
	f += vec3(5.0*s, 0.0, 6.0)*puff*spot(q, vec2(58.0, -74.0), vec2(26.0, 24.0));
	f.y += 2.6*sneer*spot(q, vec2(15.0, -42.0), vec2(12.0, 12.0));
	return d+f*front;
}

void vertex() {
	vec2 p = (UV-0.5)*400.0;
	float front = smoothstep(0.0, 0.35, UV2.x);
	vec3 moved = sculpt(p, front);
	// The new slope, from how much more the neighbours move.
	if (NORMAL.z > 0.08) {
		vec3 n = NORMAL;
		vec3 across = vec3(WIDE, 0.0, -n.x/n.z*WIDE)+(sculpt(p+vec2(1.0, 0.0), front)-sculpt(p-vec2(1.0, 0.0), front))*0.5;
		vec3 upwards = vec3(0.0, LONG, -n.y/n.z*LONG)+(sculpt(p+vec2(0.0, 1.0), front)-sculpt(p-vec2(0.0, 1.0), front))*0.5;
		NORMAL = normalize(mix(n, normalize(cross(across, upwards)), smoothstep(0.08, 0.30, n.z)));
	}
	VERTEX += moved*0.001;
	depth = VERTEX.z*1000.0;
}

void fragment() {
	vec2 p = (UV-0.5)*400.0;
	float side = p.x < 0.0 ? -1.0 : 1.0;
	int which = p.x < 0.0 ? 0 : 1;
	float front = smoothstep(0.02, 0.15, UV2.x);
	// Size of a pixel on the face: fine lines fade before they flicker.
	float px = 1700.0*abs(VERTEX.z)/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float near = 1.0-smoothstep(0.45, 1.5, px);
	float ax = abs(p.x);
	// From the middle of the eye, in true millimetres: a circle stays one.
	vec2 real = vec2(ax*WIDE, (p.y-5.0)*(p.y < 5.0 ? LONG : 1.0));
	vec2 e = (real-vec2(45.5+eye_apart, eye_high))/eye_size;
	e.y -= eye_tilt*e.x/30.0;
	mat3 to_view = mat3(VIEW_MATRIX)*mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));

	// ---- Skin
	vec3 skin = pigment.rgb;
	skin *= 1.0+0.022*(noise(p*vec2(0.83, 0.71)+p.yx*vec2(0.37, -0.29))-0.5)*near;
	float flush = blush*spot(vec2(ax, p.y), vec2(66.0, -29.0+2.0*smile), vec2(27.0, 17.0));
	flush += 0.16*spot(p, vec2(0.0, -37.0), vec2(13.0, 9.0))+0.08*spot(p, vec2(0.0, -128.0), vec2(24.0, 13.0));
	skin = mix(skin, skin*vec3(1.0, 0.70, 0.67), flush*front);
	// Hollows, painted as a make-up artist would.
	float hollow = 0.34*spot(e, vec2(-20.0, 15.0), vec2(14.0, 13.0));
	hollow += 0.20*spot(e, vec2(4.0, 16.0), vec2(30.0, 8.0));
	hollow += 0.17*spot(vec2(ax, p.y), vec2(15.5+0.05*(p.y+40.0), -12.0), vec2(6.0, 24.0));
	hollow += 0.34*spot(p, vec2(0.0, -51.5), vec2(15.0, 4.5));
	hollow += 0.32*spot(vec2(ax, p.y), vec2(20.5+0.8*nose_wide, -43.0), vec2(3.6, 7.5));
	// The wing of the nose: a curved crease around it, and the tip's round shade.
	vec2 wing_at = vec2(ax-14.0-0.6*nose_wide, p.y+42.0);
	hollow += 0.24*exp(-pow((length(wing_at/vec2(6.5, 7.5))-1.0)/0.30, 2.0))*smoothstep(-1.0, 4.0, wing_at.x)*(1.0-smoothstep(4.0, 8.0, wing_at.y));
	hollow += 0.08*exp(-pow((length(vec2(p.x, p.y+37.0)/vec2(10.5, 8.5))-1.0)/0.45, 2.0))*(1.0-smoothstep(-44.0, -32.0, p.y));
	hollow += 0.13*spot(p, vec2(0.0, -62.0), vec2(3.0, 8.0));
	hollow += 0.30*spot(p, vec2(0.0, -101.5-0.6*gap+mouth_high), vec2(20.0, 5.0));
	hollow += 0.20*(1.0-0.9*plump)*spot(vec2(ax, p.y), vec2(76.0, -62.0), vec2(20.0, 26.0));
	hollow += 0.16*(1.0-0.6*plump)*spot(vec2(ax, p.y), vec2(104.0, 36.0), vec2(20.0, 40.0));
	hollow *= 1.0-0.75*soft_shade;
	// Deep eyes lie in the shadow of the brow; shallow ones have none.
	hollow += 0.020*eye_deep*spot(e, vec2(-19.0, 13.0), vec2(17.0, 17.0))+0.045*eye_deep*spot(e, vec2(4.0, 17.0), vec2(31.0, 8.0));
	hollow += 0.030*eye_deep*spot(e, vec2(-6.0, -14.0), vec2(26.0, 6.0));
	skin *= mix(vec3(1.0), vec3(0.80, 0.72, 0.72), clamp(0.09*eye_deep, 0.0, 0.8)*spot(e, vec2(-14.0, 14.0), vec2(20.0, 13.0))*front);
	hollow += 0.020*nose_hump*spot(vec2(ax, p.y), vec2(9.0, -14.0), vec2(5.0, 12.0));
	// Folds of feeling: the smile's, the frown's.
	float fold_x = 24.0+0.42*(-46.0-p.y);
	hollow += 0.17*max(smile, 0.0)*exp(-pow((ax-fold_x-5.0)/4.6, 2.0))*smoothstep(-84.0, -68.0, p.y)*(1.0-smoothstep(-52.0, -44.0, p.y));
	hollow += 0.30*max(squeeze, 0.0)*exp(-pow((ax-7.0)/2.0, 2.0))*spot(vec2(0.0, p.y), vec2(0.0, 31.0), vec2(1.0, 10.0));
	hollow += 0.30*sneer*spot(vec2(ax, p.y), vec2(9.0, -4.0), vec2(4.0, 9.0))*(0.6+0.4*sin(p.y*1.3+ax*0.5));
	hollow += 0.22*sneer*exp(-pow((ax-fold_x)/4.0, 2.0))*smoothstep(-70.0, -58.0, p.y)*(1.0-smoothstep(-46.0, -38.0, p.y));
	hollow += 0.16*squint*spot(e, vec2(2.0, -15.0), vec2(24.0, 2.6));
	skin *= mix(vec3(1.0), vec3(0.72, 0.50, 0.46), clamp(hollow, 0.0, 1.0)*front);
	float light = 0.06*spot(p, vec2(0.0, -6.0), vec2(5.0, 24.0))+0.13*spot(p, vec2(-1.0, -35.0), vec2(4.5, 4.0))
		+0.05*spot(vec2(ax, p.y), vec2(64.0, -15.0), vec2(20.0, 8.0))+0.08*spot(p, vec2(0.0, -127.0), vec2(12.0, 8.0));
	light += 0.10*apple*(spot(vec2(ax, p.y), vec2(47.0, -33.0), vec2(15.0, 10.0))-0.6*spot(vec2(ax, p.y), vec2(48.0, -57.0), vec2(18.0, 6.0)));
	skin *= 1.0+light*front;
	// Nostrils.
	float nostril = spot(vec2(ax-0.35*(p.y+47.0), p.y), vec2(9.2+0.1*nose_wide, -47.2), vec2(4.6, 1.8));
	skin = mix(skin, vec3(0.23, 0.075, 0.06), smoothstep(0.35, 0.95, nostril)*0.80*front);

	if (freckles > 0.0) {
		vec2 cell = floor(p/4.2);
		vec2 at = (cell+0.5+0.6*(vec2(hash(cell.x+cell.y*31.0), hash(cell.x*17.0+cell.y))-0.5))*4.2;
		float grain_size = 0.35+0.65*hash(cell.x*7.0+cell.y*13.0);
		float where = spot(vec2(ax, p.y), vec2(34.0, -22.0), vec2(38.0, 17.0))+0.7*spot(p, vec2(0.0, -20.0), vec2(16.0, 20.0));
		float some = step(hash(cell.x*3.0+cell.y*57.0), where*0.85);
		skin = mix(skin, skin*vec3(0.66, 0.46, 0.38), (1.0-over(length(p-at)-grain_size, 0.9, px))*some*freckles*(0.25+0.35*hash(cell.x+cell.y*5.0))*front);
	}
	skin = mix(skin, vec3(0.16, 0.070, 0.050), (1.0-over(length(p-vec2(34.0, -66.0))-1.9, 0.6, px))*mole*0.85*front);

	// Roots, where the hair parts and would show bare skin.
	float round_brow = length(vec2(p.x/101.0, (p.y+4.0)/112.0));
	float strands = noise(vec2(atan(p.x, p.y+20.0)*70.0+200.0, round_brow*5.0));
	float roots = smoothstep(1.02, 1.17, round_brow+0.10*(strands-0.5))*smoothstep(25.0, 70.0, p.y);
	skin = mix(skin, vec3(0.255, 0.105, 0.062)*hair_tone/skin_tone*(0.75+0.5*strands), roots);

	vec3 shine = vec3(0.0);
	vec3 normal = NORMAL;
	float dry = 1.0; // how much of the skin's sheen is left

	// ---- Eye. q runs from the inner corner to the outer one.
	float q = (e.x/eye_long+28.0)/58.0;
	float t = clamp(q, 0.0, 1.0);
	float base = -3.4+6.6*t-3.6*droop*t*t;
	float bulge = pow(max(sin(PI*pow(t, 0.90)), 0.0), 0.72-0.26*eye_round);
	float low = base-(7.6-4.6*squint)*eye_tall*pow(max(sin(PI*pow(t, 1.18)), 0.0), 0.85-0.30*eye_round);
	float rest = base+13.4*eye_tall*bulge;
	float up = base+(12.6*eye_tall*bulge)-5.2*frown_lid*(1.0-t)*bulge-3.2*droop*t*bulge-2.6*hood*t*bulge;
	float open = lids[which];
	up = mix(low+0.4, up+max(open-1.0, 0.0)*9.0*bulge, clamp(open, 0.0, 1.0));
	float within = step(0.0, q)*step(q, 1.0);
	float white = over(e.y-low, 0.5, px)*over(up-e.y, 0.5, px)*within*front;

	// The lid above it, down from its crease.
	float crease = rest+4.6+1.6*t-1.6*frown_lid*(1.0-t)+crease_high-hood*(1.6+4.2*t);
	float wide = smoothstep(-0.10, 0.10, q)*(1.0-smoothstep(0.98, 1.14, q));
	float lid = smoothstep(up-0.5, up+0.5, e.y)*(1.0-smoothstep(crease-1.0, crease+7.0, e.y))*wide*front*mix(0.35, 1.0, crease_line);
	skin = mix(skin, mix(shadow.rgb, vec3(dot(shadow.rgb, vec3(0.333))), 0.18)*vec3(0.80, 0.72, 0.74), 0.50*lid);
	skin *= 1.0+0.12*spot(vec2(q, e.y), vec2(0.48, up+2.4), vec2(0.20, 1.7))*front;
	float line = exp(-pow((e.y-crease)/(0.75+0.5*t), 2.0))*smoothstep(0.02, 0.22, q)*(1.0-smoothstep(0.92, 1.08, q));
	skin *= mix(vec3(1.0), vec3(0.52, 0.32, 0.29), line*0.85*crease_line*front);
	// The hanging skin throws a soft shade where the fold would be.
	skin *= mix(vec3(1.0), vec3(0.70, 0.50, 0.46), 0.55*hood*smoothstep(0.25, 0.8, q)*exp(-pow((e.y-crease-1.5)/3.2, 2.0))*wide*front);
	// The lid is as round as what it covers, and dips into its crease.
	float cover = smoothstep(up-0.5, up+0.8, e.y)*(1.0-smoothstep(crease-1.8, crease+0.8, e.y))*wide*front;
	vec3 domed = vec3((e.x-1.0)*side/BALL, clamp((e.y-0.5*(up+crease)+4.0)/11.0, -0.5, 0.8), 0.0);
	domed.z = sqrt(max(0.15, 1.0-dot(domed.xy, domed.xy)));
	normal = normalize(mix(normal, to_view*domed, 0.65*cover));
	// Lower lid: a lit edge, then the hollow under it.
	float under = low-e.y;
	skin *= 1.0+0.05*exp(-pow((under-2.2)/1.5, 2.0))*wide*front;
	skin *= mix(vec3(1.0), vec3(0.78, 0.60, 0.58), 0.14*exp(-pow((under-6.4)/3.0, 2.0))*wide*front);

	if (white > 0.0) {
		// Where the look through this point of the opening meets the eyeball,
		// a true sphere behind the skin: the eye turns with the head.
		vec3 ray = -VIEW*to_view;
		ray.x *= side;
		vec3 start = vec3(e-vec2(1.0), (depth-BALL_FRONT-2.5*eye_ball+eye_deep+0.5*eye_apart)/eye_size+BALL);
		float ahead = dot(start, ray);
		float reached = sqrt(max(0.0, ahead*ahead-dot(start, start)+BALL*BALL));
		vec3 ball = normalize(start-ray*(ahead+reached));
		vec2 h = ball.xy*BALL+1.0;
		ball.x *= side;
		vec3 eye = vec3(0.92, 0.835, 0.785);
		eye = mix(eye, vec3(0.74, 0.44, 0.40), 0.55*(1.0-smoothstep(0.02, 0.17, q))+0.30*smoothstep(0.86, 1.0, q)+0.10*wet);
		eye = mix(eye, vec3(0.78, 0.42, 0.40), 0.65*wet*(1.0-smoothstep(0.0, 3.4, e.y-low)));
		eye *= 0.62+0.38*ball.z*ball.z;
		vec2 d = vec2(h.x*side, h.y)-vec2(0.8*side, 1.2)-gaze;
		d /= iris_size;
		// The iris lies under the clear cornea, deepest by the pupil.
		vec2 slant = vec2(ray.x*side, ray.y)/max(-ray.z, 0.4);
		vec2 glass = d-4.0*slant;
		d += 2.6*slant*(1.0-smoothstep(5.0, 11.6, length(d)));
		float r = length(d);
		float a = atan(d.y, d.x);
		const float R = 11.6;
		float fibre = noise(vec2(a*15.0+40.0, r*0.32))*0.6+noise(vec2(a*34.0+90.0, r*0.55))*0.4;
		vec3 ring = iris.rgb*(0.52+0.75*fibre);
		// Warm by the pupil, lit from below where light crosses the iris.
		ring = mix(ring, vec3(0.50, 0.36, 0.20), 0.42*(1.0-smoothstep(4.0, 7.4, r+1.6*fibre)));
		ring *= 0.70+0.95*smoothstep(0.35, -0.95, d.y/R)*smoothstep(3.6, 7.5, r);
		ring *= mix(1.0, 0.24, smoothstep(R-3.4, R-0.2, r));
		ring = mix(ring, vec3(0.012, 0.010, 0.014), 1.0-over(r-4.7, 0.9, px));
		eye = mix(eye, ring, 1.0-over(r-R, 1.3, px));
		// The upper lid and its lashes shade the eye.
		eye *= mix(0.26, 1.0, smoothstep(0.0, 8.5+0.5*max(eye_deep, 0.0), up-e.y))*(1.0-0.014*max(eye_deep, 0.0));
		eye *= mix(0.62, 1.0, smoothstep(1.2, 4.0, e.y-low));
		// The lower lid has a thickness: its moist edge, before the ball.
		eye = mix(eye, vec3(0.80, 0.50, 0.44), 0.85*(1.0-smoothstep(0.9, 1.7, e.y-low))*smoothstep(0.02, 0.16, q));
		// Window, its echo, and the wet edge of the lower lid.
		vec2 w = (glass-vec2(-3.9, 4.5))*mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94));
		shine += white*vec3(0.95, 0.97, 1.0)*(1.0-over(length(w/vec2(2.0, 2.5))-1.0, 0.25, px*0.35));
		shine += white*vec3(0.30, 0.34, 0.38)*spot(glass, vec2(4.4, -5.0), vec2(2.4, 1.6));
		float rim = exp(-pow((e.y-low-1.8-0.6*wet)/(0.55+1.4*wet), 2.0))*smoothstep(0.05, 0.25, q)*(1.0-smoothstep(0.80, 0.98, q));
		shine += white*rim*(0.16+0.62*wet)*vec3(0.95, 0.95, 1.0);
		shine += white*wet*0.8*spot(d, vec2(2.4, -7.2), vec2(3.6, 1.0));
		skin = mix(skin, eye, white);
		normal = normalize(mix(normal, to_view*ball, white*0.8));
		dry -= white;
	}

	// Lashes: a line that thickens outwards, and hairs that fan from it.
	vec3 lash = vec3(0.050, 0.022, 0.022);
	// Past the corner the line goes on, rising, and thins out.
	float past = max(q-1.0, 0.0)*58.0;
	float above = e.y-up-0.55*past;
	float thick = (0.9+1.9*t)*(1.0-smoothstep(0.90, 1.075, q));
	float wing = step(-0.02, q)*(1.0-smoothstep(1.05, 1.075, q));
	float ink = over(above+0.7*(1.0-smoothstep(0.98, 1.05, q)), 0.5, px)*over(thick-above, 0.7, px)*wing*smoothstep(-0.02, 0.22, q);
	float lean = q-above*0.034*(q-0.22)-0.0011*above*above*q;
	float comb = lean*21.0+0.45*sin(lean*37.0);
	float reach = (1.6+5.6*smoothstep(0.25, 0.95, lean))*(0.55+0.45*hash(floor(comb)))*lash_long;
	float hair = abs(fract(comb)-0.5)*2.0;
	float stroke = over(1.0-above/reach-hair*1.15, 0.35, px*0.5)*step(0.0, above)*(1.0-smoothstep(1.0, 1.05, q-0.004*above))*smoothstep(0.08, 0.2, lean)*(1.0-smoothstep(0.985, 1.0, lean));
	ink = max(ink, stroke*mix(0.30, 0.72, near));
	// Closed, the lashes hang over the cheek instead.
	float shut = 1.0-smoothstep(0.05, 0.45, open);
	float fallen = over(1.0-(low-e.y)/reach-hair*1.15, 0.35, px*0.5)*step(0.0, low-e.y)*smoothstep(0.08, 0.2, lean)*(1.0-smoothstep(0.985, 1.0, lean));
	ink = mix(ink, max(ink*step(above, thick), fallen*0.9), shut);
	float lower = exp(-pow((under-0.2)/0.55, 2.0))*smoothstep(0.35, 0.95, q)*step(q, 1.0)*0.42;
	float sparse = over(1.0-under/(1.6+2.2*hash(floor(q*17.0)))-abs(fract(q*17.0-under*0.10)-0.5)*8.0, 0.5, px)*step(0.0, under)*smoothstep(0.40, 0.65, q)*step(q, 0.97)*0.30*near;
	ink = max(ink, max(lower, sparse));
	skin = mix(skin, lash, ink*front);
	shine *= 1.0-ink*front;

	// ---- Brow: a line through three points, and hairs along it.
	float raise_in = brow_inner[which], raise_mid = brow_arch[which];
	vec2 b = real-vec2(45.5, brow_high);
	float span = 69.0+brow_long;
	float bx = b.x+24.0+3.0*squeeze-brow_apart;
	float s = clamp(bx/span, 0.0, 1.0);
	float centre = mix(mix(24.0+raise_in, 30.5+brow_curve+raise_mid, smoothstep(0.0, 1.0, s/0.66)),
		24.5, pow(max(0.0, (s-0.66)/0.34), 1.5));
	centre += brow_tail*smoothstep(0.45, 0.95, s);
	centre += brow_slope*(s-0.35);
	centre += 1.4*sin(PI*clamp(s/0.66, 0.0, 1.0));
	float half_height = (mix(5.4, 5.2, smoothstep(0.1, 0.6, s))*(1.0-pow(s, 2.4))+0.6)*brow_thick;
	half_height *= 0.30+0.70*smoothstep(-0.05, 0.10, bx/span);
	float off = b.y-centre;
	float angle = mix(1.15, -0.30, smoothstep(0.0, 0.75, s))+0.35*sign(-off)*smoothstep(0.3, 0.7, s);
	vec2 dir = vec2(cos(angle), sin(angle));
	float grain = noise(vec2(dot(b, vec2(-dir.y, dir.x))*1.25+30.0, dot(b, dir)*0.16+9.0));
	float edge = 1.0-abs(off)/max(half_height, 0.1);
	float brow = smoothstep(-0.20, 0.55, edge+(grain-0.5)*mix(0.45, 0.62, near))*step(-0.02, edge);
	brow *= mix(0.42, 0.92, smoothstep(0.0, 0.26, s))*(0.70+0.30*grain)*brow_dark*step(bx, span+1.0)*smoothstep(-4.0, 5.0, bx+5.0*(grain-0.5))*front;
	skin = mix(skin, brow_dye.rgb, brow);

	// ---- Mouth
	float tug = smile+skew*side+mouth_curve;
	float grin = max(smile, 0.0);
	float half_width = (35.0+mouth_wide+4.0*grin)*(1.0-0.30*round_lips);
	float m = ax/half_width;
	float c = clamp(m, 0.0, 1.0);
	float lift = (6.0*tug+5.5*corner)*pow(c, 1.7);
	float seam = -80.4+mouth_high+1.0*exp(-pow(ax/4.0, 2.0))*-1.0+0.9*sin(PI*c)*-1.0+lift+1.2*pow(c, 4.0);
	float bow = (10.4-2.0*grin)*lip_upper*(1.0-0.45*press)*pow(max(0.0, 1.0-pow(c, 1.9-0.95*lip_heart)), 0.85)-1.9*bow_deep*exp(-pow(ax/3.4, 2.0))+1.1*(bow_deep-1.0)*exp(-pow((ax-7.5)/4.5, 2.0));
	float full = (13.6-2.4*grin)*lip_lower*(1.0-0.40*press)*pow(max(0.0, 1.0-pow(c, 2.7-1.3*lip_heart)), 0.80);
	float drop = gap*pow(max(0.0, 1.0-pow(c, 2.8)), 0.7);
	float top = seam+0.22*drop+3.2*sneer*sin(PI*min(c*1.15, 1.0)), bottom = seam-0.78*drop;
	float inside_x = over(1.0-m, 0.02, px/half_width)*front;
	float high = over(p.y-top, 0.4, px)*over(top+bow-p.y, 1.1, px)*inside_x;
	float deep = over(bottom-p.y, 0.4, px)*over(p.y-bottom+full, 1.5, px)*inside_x;
	float mouth = over(top-p.y, 0.4, px)*over(p.y-bottom, 0.4, px)*inside_x*smoothstep(0.1, 0.8, drop);
	float wrinkle = noise(vec2(p.x*0.95+7.0, p.y*0.12));
	float u = clamp((p.y-top)/max(bow, 0.1), 0.0, 1.0);
	float v = clamp((bottom-p.y)/max(full, 0.1), 0.0, 1.0);
	vec3 rose = lip.rgb*vec3(1.10, 0.98, 0.94)*(0.93+0.14*wrinkle);
	skin = mix(skin, rose*mix(0.66, 0.92, u), high*0.90);
	skin = mix(skin, rose*(0.84+0.30*sin(PI*pow(v, 0.8))), deep*0.90);
	skin *= 1.0+0.03*exp(-pow((p.y-top-bow-1.1)/0.8, 2.0))*(1.0-smoothstep(0.5, 0.9, c))*front;
	shine += deep*0.115*spot(vec2(p.x+4.0, v), vec2(0.0, 0.38), vec2(9.0, 0.17))*(0.55+0.9*wrinkle);
	if (mouth > 0.0) {
		vec3 dark = vec3(0.105, 0.025, 0.030);
		float teeth = smoothstep(0.0, 0.8, top-p.y)*over(5.2-1.6*c-(top-p.y), 0.8, px)*(1.0-smoothstep(0.60, 0.86, c));
		float between = 1.0-0.16*exp(-pow((abs(fract(p.x/6.4+0.5)-0.5)*6.4)/0.35, 2.0))*near;
		dark = mix(dark, vec3(0.92, 0.87, 0.81)*(0.76+0.28*(1.0-c))*between, teeth);
		skin = mix(skin, dark, mouth);
	}
	float crack = exp(-pow((p.y-seam)/(0.62+0.25*(1.0-c)), 2.0))*(1.0-smoothstep(0.1, 1.2, drop))*(1.0-smoothstep(0.98, 1.06, m))*front;
	skin = mix(skin, vec3(0.24, 0.070, 0.070), crack*0.85);
	skin *= 1.0-0.22*spot(vec2(ax, p.y), vec2(half_width+1.6, seam+0.2), vec2(3.0, 2.6))*front;

	NORMAL = normal;
	float rim_ink = 1.0-smoothstep(0.06, 0.17, abs(dot(NORMAL, VIEW)));
	ALBEDO = SKIN_TONE*mix(skin, skin*vec3(0.50, 0.34, 0.32), rim_ink*0.65);
	EMISSION = skin_glow(NORMAL, VIEW, ALBEDO)*mix(1.12, 1.0, dry)+shine*0.72;
}

void light() {
	float reach = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.6) : ATTENUATION;
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*reach*(0.025+0.19*skin_band(dot(NORMAL, LIGHT)));
}
