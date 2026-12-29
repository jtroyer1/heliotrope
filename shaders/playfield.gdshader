shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"

uniform sampler2D base_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform highp sampler2D id_tex : filter_nearest, repeat_disable;
uniform sampler2D motif_a : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D motif_b : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D motif_c : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D motif_d : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 mot_a0;   // which engraving belongs to the old level (one-hot, first four)
uniform vec4 mot_b0;
uniform vec4 mot_c0;
uniform vec4 mot_d0;
uniform vec4 mot_a1;   // and to the new one
uniform vec4 mot_b1;
uniform vec4 mot_c1;
uniform vec4 mot_d1;
uniform sampler2D signs : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float grid = 0.0;     // the old level has a company in it: one brick, as often as it fits
uniform float many0 = 0.0;    // these are everybody's words, and everybody has a colour
uniform float many = 0.0;
uniform vec4 tower = vec4(0.0);   // something stands here: x, y, radius, height
uniform vec4 mouth = vec4(0.0);   // there is a hole in the wood when it opens: how far, how much of a smile, how wide
uniform vec4 slide = vec4(0.0);   // there is a slot round the flower: who stands in it, how wide the plate under him is, how much of the slot
uniform vec4 isle = vec4(0.0);    // something large hangs over it: where, how wide, and how much of the light that takes
uniform vec4 belts = vec4(0.0);   // or the floor itself runs: how much of it, how far it has got, how fast it is
uniform float dark = 0.0;     // the storm: how far the dark has crept in
uniform float swim = 0.0;     // the engraving will not keep still
uniform float fault = 0.0;    // and here somebody has not been telling the truth about it

uniform vec4 doors = vec4(0.0);   // four doors in the floor, and how far each of them hangs open
uniform vec4 whirl = vec4(0.0);   // three pieces of the flower that turn: how far round they are, how far they have been cut out, how much of a blur they are
uniform float flap = 0.0;         // a small one that stands up
uniform float sawn = 0.0;         // how much of all that has been cut out of the wood
uniform vec4 orbit = vec4(0.0);    // two rails that have come up out of it: how high, which way they lean, and how dark that is
uniform vec4 palm = vec4(0.0);    // a round door of eight leaves: how far open, how much of it has been cut, and how much shadow the hand in it makes
uniform vec4 real = vec4(0.0);    // of three signs in the air, this one is there: it takes light away. Where, how much, and which way it is turned

varying vec3 wp;                  // which bit of the picture this is, wherever it is now
varying vec2 lid;                 // on a door: which one, and how much light it has left

// (Layout.DOOR_AT, DOOR_HALF)
const vec4 DOORS[5] = vec4[5](vec4(-4.75, 14.9, 0.46, 0.52), vec4(4.75, 14.9, 0.46, 0.52), vec4(-4.46, 10.0, 0.42, 1.50), vec4(4.46, 10.2, 0.42, 1.05), vec4(0.0, 1.92, 0.27, 0.26));

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lid = vec2(0.0, 1.0);
	int k = int(UV2.x + 0.5);
	if (k > 0) {
		float o = k < 5 ? doors[k - 1] : flap;
		vec4 d = DOORS[k - 1];
		float a = o * (k < 5 ? 1.72 : 1.40);
		float c = cos(a);
		float s = sin(a);
		// from where it hangs (at the far end, or from the wall) it swings down. The small one has its hinge in front
		if (k < 3) { float h = d.y + d.w; float r = h + VERTEX.z; VERTEX.z = -(h - r * c); VERTEX.y = -r * s; }
		else if (k < 5) { float h = d.x + sign(d.x) * d.z; float r = VERTEX.x - h; VERTEX.x = h + r * c; VERTEX.y = -abs(r) * s; }
		else { float h = d.y - d.w; float r = -VERTEX.z - h; VERTEX.z = -(h + r * c); VERTEX.y = r * s + 0.004; }
		if (o <= 0.0) { VERTEX = vec3(0.0, -50.0, 0.0); }
		lid = vec2(float(k), k < 5 ? 0.30 + 0.70 * c * c : 1.0);
	}
}

// how far outside of a door this is, and round its edge how far along
float edge_of(vec2 p, vec4 d, out float along) {
	vec2 q = p - d.xy;
	vec2 e = abs(q) - d.zw;
	along = atan(q.y / d.w, q.x / d.z) / 6.28318 + 0.5;
	return max(e.x, e.y);
}

// (Layout.WHIRL, WHIRL_R)
const vec2 DISCS[3] = vec2[3](vec2(0.0, 10.10), vec2(-1.342, 7.775), vec2(1.342, 7.775));
const float DISC_R = 1.15;

vec2 turned(vec2 d, float a) { float c = cos(a); float s = sin(a); return vec2(d.x * c + d.y * s, d.y * c - d.x * s); }

float aa(float d, float e) { float w = max(fwidth(d), 0.0008); return smoothstep(e - w, e + w, d); }

// the higher the ball, the further its shadow has to fall (tools/make_art.py: FALL)
float shadow(vec4 b, vec2 p) {
	if (b.y < -20.0) { return 0.0; }
	float h = max(b.z, 0.0);
	vec2 d = p - b.xy - vec2(0.22, -0.34) * (0.26 + h);
	float r = 0.27 + h * 0.09;
	return exp(-dot(d, d) / (r * r * 1.1)) * 0.80 / (1.0 + h * 0.28);
}

const vec2 BRICK = vec2(1.28, 0.64);

float bricks(vec2 p) {
	vec2 q = p / BRICK;
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 f = fract(q);
	vec2 e = min(f, 1.0 - f) * BRICK;
	float w = max(fwidth(p.x), fwidth(p.y));
	vec2 k = vec2(0.5, -0.25) / BRICK;
	float t = textureGrad(signs, vec2(f.x * 0.5, 0.5 - f.y * 0.25), dFdx(p) * k, dFdy(p) * k).r;
	return max(smoothstep(0.014 + w, 0.014 - w * 0.3, min(e.x, e.y)) * 0.85, t) * smoothstep(3.42, 3.46, distance(p, vec2(0.0, 8.55)));
}

vec3 own(vec2 p, vec3 c) {
	float h = vnoise(p * 0.50 + 3.0) * 2.4 + vnoise(p * 0.17) * 1.5;
	return mix(c, 0.62 + 0.52 * cos(6.2832 * (h + vec3(0.0, 0.34, 0.67))), 0.72);
}

vec3 brass(vec2 p, vec3 light, vec3 sky) {
	vec2 d = normalize(p - vec2(0.0, 8.55));
	float g = pow(abs(dot(d, normalize(vec2(0.55, 0.83)))), 14.0) + 0.7 * pow(abs(dot(d, normalize(vec2(-0.86, 0.5)))), 30.0);
	return vec3(0.95, 0.60, 0.22) * (light * 0.75 + sky * 0.30 + 0.03) + vec3(1.0, 0.86, 0.60) * g * (0.10 + 0.5 * dot(light, vec3(0.33)));
}

void fragment() {
	vec2 p = tbl(wp);
	// the table ends where the shell does
	vec2 q = p - vec2(0.45, 19.2);
	if (p.x > 6.25 || p.x < -6.95 || (p.y > 19.2 && dot(q, q) > 5.80 * 5.80)) { discard; }
	if (p.x < -5.36) {
		// the screw's column stops at the shoulder, where a pipe goes down
		if (p.y > 15.2) { discard; }
		vec2 h = p - vec2(-5.86, 14.42);
		h -= vec2(-0.316, 0.949) * clamp(dot(h, vec2(-0.316, 0.949)), 0.0, 0.8);
		if (dot(h, h) < 0.36 * 0.36) { discard; }
	}
	if (mouth.x > 0.0) {
		vec2 m = (p - MOUTH) / vec2(MOUTH_HALF.x * mouth.z, MOUTH_HALF.y);
		if (abs(m.x) < 1.0 && abs(m.y - lip_mid(m.x, mouth.y)) < mouth.x * (1.0 - m.x * m.x)) { discard; }
	}
	float cut = 0.0;
	float shod = 0.0;                // a door has brass corners, or a brass frame, and screws in it
	float bevel = 0.0;
	if (sawn > 0.0 && (abs(p.x) > 3.9 && p.y > 8.3 && p.y < 15.6 || p.y < 2.3 && abs(p.x) < 0.5)) {
		for (int k = 0; k < 5; k++) {
			float along;
			float e = edge_of(p, DOORS[k], along);
			if (e > 0.05) { continue; }
			if (lid.x < 0.5 && e < 0.0 && (k < 4 ? doors[k] : flap) > 0.0) { discard; }
			// the saw goes round, and is not always finished
			cut = max(cut, (1.0 - smoothstep(0.006, 0.020, abs(e))) * step(along, sawn * 1.001) * 0.68);
			bevel = max(bevel, smoothstep(0.012, 0.024, -e) * smoothstep(0.050, 0.034, -e) * step(along, sawn * 1.001));
			if (sawn < 0.98 || e > -0.006) { continue; }
			vec2 q = p - DOORS[k].xy;
			vec2 far = DOORS[k].zw - abs(q);
			if (k < 4) {
				shod = smoothstep(0.250, 0.236, far.x + far.y);
				shod *= 1.0 - 0.85 * smoothstep(0.030, 0.016, length(far - vec2(0.072)));
				bevel = max(bevel, smoothstep(0.012, 0.0, abs(far.x + far.y - 0.256)) * 0.8);
			} else {
				float up = q.y + abs(q.x) * 0.85;
				shod = max(smoothstep(0.066, 0.056, -e), smoothstep(0.120, 0.106, abs(q.x)) * smoothstep(0.034, 0.024, min(abs(up - 0.015), abs(up - 0.105))));
			}
		}
	}
	if (palm.y > 0.0) {
		vec2 h = p - PALM;
		if (dot(h, h) < (PALM_R + 0.04) * (PALM_R + 0.04)) {
			// eight leaves, and all of them turn as they draw back
			float open = palm.x * PALM_R;
			for (int k = 0; k < 8; k++) {
				float a = float(k) * 0.785398 + palm.x * 0.95;
				vec2 d = vec2(cos(a), sin(a));
				float off = dot(h, d) - open;
				float along = dot(h, vec2(-d.y, d.x)) - open * 0.4142;
				cut = max(cut, (1.0 - smoothstep(0.008, 0.022, abs(off))) * step(0.0, along) * step(length(h), palm.y * 0.6));
			}
			float a = mod(atan(h.y, h.x) - palm.x * 0.95 + 0.392699, 0.785398) - 0.392699;
			if (length(h) * cos(a) < open && palm.x > 0.0) { discard; }
		}
	}
	// on a disc everything is where it was, only further round
	vec2 tp = p;
	int disc = -1;
	float out_ = 9.0;
	float seam = 0.0;
	float edge = 0.0;
	if (whirl.y > 0.0) {
		for (int k = 0; k < 3; k++) {
			vec2 d = p - DISCS[k];
			float r = length(d);
			if (r > DISC_R + 0.08) { continue; }
			seam = (1.0 - smoothstep(0.014, 0.030, abs(r - DISC_R))) * step(atan(d.y, d.x) / 6.28318 + 0.5, whirl.y * 1.001);
			edge = (1.0 - smoothstep(0.010, 0.024, abs(r - DISC_R - 0.042))) * step(atan(d.y, d.x) / 6.28318 + 0.5, whirl.y * 1.001);
			if (r < DISC_R) { disc = k; out_ = r; tp = DISCS[k] + turned(d, whirl.x); }
			break;
		}
	}
	vec2 uv = tuv(tp);
	vec4 b = texture(base_tex, uv);
	vec2 mu = uv;
	if (swim > 0.001) {
		mu += swim * 0.0042 * vec2(sin(p.y * 1.9 + TIME * 0.9) + 0.6 * sin(p.y * 4.3 - TIME * 1.4 + p.x), sin(p.x * 1.7 - TIME * 0.8) + 0.6 * sin(p.x * 3.9 + TIME * 1.1 + p.y));
	}
	float slip = 0.0;
	if (fault > 0.001) {
		// whole strips of it have been put back a little to one side
		float row = floor(p.y * 2.6 + 0.5 * floor(p.x * 0.7));
		float when = floor(TIME * 1.7 + hash12(vec2(row, 3.0)) * 5.0);
		slip = step(1.0 - fault * 0.75, hash12(vec2(row, when)));
		mu.x += slip * (hash12(vec2(when, row)) - 0.5) * 0.055;
	}
	// (all thirteen engravings lie in four pictures. Look only into those that are out: the old one and the new)
	vec4 mb = texture(motif_b, mu);
	vec2 mm = vec2(dot(mb, mot_b0), dot(mb, mot_b1));
	if (mot_a0 != vec4(0.0) || mot_a1 != vec4(0.0)) { vec4 q = texture(motif_a, mu); mm += vec2(dot(q, mot_a0), dot(q, mot_a1)); }
	if (mot_c0 != vec4(0.0) || mot_c1 != vec4(0.0)) { vec4 q = texture(motif_c, mu); mm += vec2(dot(q, mot_c0), dot(q, mot_c1)); }
	if (mot_d0.x + mot_d0.y + mot_d1.x + mot_d1.y > 0.0) { vec2 q = texture(motif_d, mu).rg; mm += vec2(dot(q, mot_d0.xy), dot(q, mot_d1.xy)); }
	float w = wiped(p);
	vec3 cb = mix(p_base0.rgb, p_base1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 ca = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	float m = mix(mm.x, mm.y, w);
	if (grid > 0.0 && w < 1.0) { m += bricks(p) * (1.0 - w); }
	float mine = mix(many0, many, w);
	if (mine > 0.0) { cl = mix(cl, own(p, cl), mine); }

	vec3 lamp = lamps_at(p) * env.w;
	float ins = aa(b.g, 0.5);
	float di = (b.g - 0.5) * 0.5;
	float ink = aa(b.r, 0.5);

	// --- painted wood under clear lacquer
	float rad = length(p - wipe.xy);
	vec3 paint = mix(cb, cd, b.b * 0.85);
	paint *= 0.86 + 0.14 * sin(rad * 1.7);
	paint = mix(paint, cl, m * 0.62);
	float line = ink * (1.0 - ins);
	paint = mix(paint, cl, line * 0.85);
	paint += (mb.a) * cl * 0.25;
	vec3 light = vec3(env.x) * (0.75 + 0.25 * sky / max(max(sky.r, max(sky.g, sky.b)), 0.001));
	light += lamp * 1.15;
	vec3 c = paint * light * b.a;
	// the engraving holds a little light of its own and drinks from nearby lamps
	float au = gilt.x > 0.0 ? gilded(wp) : 0.0;
	if (au > 0.0) {
		// the wood is lacquered until it nearly is, and the lines are laid in with leaf
		c = mix(c, in_gold(c) * 0.92, au * 0.45);
		c = mix(c, brass(p, light, sky) * 1.30 * b.a, au * clamp(line * 0.95 + m * 0.85, 0.0, 1.0));
	}
	c += cl * m * (env.y * 0.10 * (0.7 + 0.6 * pulse.x) + dot(lamp, vec3(0.30))) * 0.55 * b.a;
	c += cl * line * (env.y * 0.16 + dot(lamp, vec3(0.2))) * b.a;

	// --- a floor that runs: ribbed rubber in a steel frame, with arrows on it in case anybody was wondering
	if (belts.x > 0.0) {
		vec2 d = vec2(-abs(p.x), p.y - 8.55);
		float far = length(d);
		float ang = atan(d.y, d.x);
		ang += ang < 0.0 ? 6.28319 : 0.0;
		float along = (3.57792 - ang) * 4.0;
		float off = far - 4.0;
		float e = max(fwidth(far), 0.001);
		float in_ = min(min(along, 6.842 * belts.x - along), 0.43 - abs(off));
		if (in_ > -e) {
			float s = along - belts.y;
			float fine = smoothstep(0.05, 0.02, e);
			float rib = mix(0.5, smoothstep(0.10, 0.30, abs(fract(s / 0.115) - 0.5)), fine);
			vec3 rub = vec3(0.075, 0.078, 0.086) * (0.55 + 0.75 * rib) * (light + 0.02);
			rub += (sky * 0.10 + 0.05) * rib * smoothstep(0.35, 0.0, abs(off + 0.12)) * (env.x + 0.05);
			float ch = fract((s - abs(off) * 0.95) / 0.98) * 0.98;
			float sign_ = smoothstep(-e, e, 0.10 - abs(ch - 0.30)) * smoothstep(0.31 + e, 0.31 - e, abs(off));
			rub = mix(rub, cl * (light * 0.9 + 0.05 + 0.34 * belts.z * (0.7 + 0.5 * pulse.x)), sign_ * (0.35 + 0.65 * belts.z) * (0.8 + 0.2 * rib));
			rub *= smoothstep(0.0, 0.22, in_ + 0.06 - max(abs(off) - 0.20, 0.0)) * 0.55 + 0.45;
			// the frame it runs in
			float rim = smoothstep(0.045 + e, 0.045 - e, abs(in_ - 0.03));
			vec3 steel = vec3(0.66, 0.70, 0.76) * (light * 0.6 + sky * 0.28 + 0.03) * (0.75 + 0.5 * smoothstep(0.0, 0.06, in_));
			steel = mix(steel, in_gold(steel), au);
			c = mix(c, mix(rub, steel, rim) * b.a, smoothstep(-e, e, in_));
		}
	}
	// --- a slot with brass lips, and a plate in it for somebody to stand on
	if (slide.w > 0.0) {
		vec2 d = p - vec2(0.0, 8.55);
		float far = length(d);
		float turn = abs(mod(atan(d.y, d.x) + 1.5708, 6.28319) - 3.14159);
		float g = length(vec2(far - 3.72, max(turn - 2.0 * slide.w, 0.0) * far));
		float e = max(fwidth(far), 0.001);
		vec3 gold = brass(p, light, sky);
		c = mix(c, gold * (0.65 + 0.5 * smoothstep(0.11, 0.06, g)) * b.a, smoothstep(0.105 + e, 0.105 - e, g) * (1.0 - ins));
		c = mix(c, vec3(0.004), smoothstep(0.050 + e, 0.050 - e, g) * (1.0 - ins));
		float q = length(p - slide.xy);
		c = mix(c, gold * 0.8, smoothstep(0.50 + e, 0.50 - e, q) * step(0.01, slide.z));
		c = mix(c, vec3(0.003), smoothstep(slide.z + e, slide.z - e, q) * step(0.01, slide.z));
	}

	// --- inserts: a lamp behind coloured glass, words printed on top
	vec2 idk = texture(id_tex, uv).rg;
	if (ins > 0.001 && (idk.g < 0.25 || idk.g > 0.75)) {
		int row = idk.g > 0.5 ? 1 : 0;
		vec4 L = texelFetch(lamp_tex, ivec2(int(idk.r * 255.0 + 0.5), row), 0);
		float core = smoothstep(0.0, 0.17, di);
		float ring = exp(-pow((di - 0.012) / 0.012, 2.0));
		// frosted glass has a grain
		float grain = 0.9 + 0.2 * vnoise(p * 34.0);
		vec3 glass = mix(cb, ca, 0.20) * (0.35 + 0.5 * core) * (light * 0.9 + 0.03) * b.a;
		glass += ring * (sky * 0.25 + 0.08) * (env.x + 0.10);
		vec3 lit = L.rgb * (0.42 + 1.55 * core * core) * grain;
		float printed = ink * smoothstep(0.030, 0.045, di);
		vec3 g = glass * (1.0 - 0.75 * printed) + lit * (1.0 - 0.94 * printed);
		c = mix(c, g, ins);
	}

	// --- whoever turns this fast is not to be read any more
	if (disc >= 0) {
		if (whirl.z > 0.01) {
			vec3 sum = vec3(0.0);
			for (int k = 0; k < 6; k++) {
				vec2 q = tuv(DISCS[disc] + turned(p - DISCS[disc], whirl.x + whirl.z * (float(k) / 5.0 - 0.5)));
				vec4 bk = textureLod(base_tex, q, 1.0);
				vec2 ik = textureLod(id_tex, q, 0.0).rg;
				vec3 ck = mix(mix(cb, cd, bk.b * 0.85), cl, bk.r * (1.0 - bk.g) * 0.6) * light * bk.a;
				float on = smoothstep(0.44, 0.56, bk.g);
				if (on > 0.0 && (ik.g < 0.25 || ik.g > 0.75)) {
					vec3 L = texelFetch(lamp_tex, ivec2(int(ik.r * 255.0 + 0.5), ik.g > 0.5 ? 1 : 0), 0).rgb;
					ck = mix(ck, mix(cb, ca, 0.20) * 0.6 * (light * 0.9 + 0.03) * bk.a + L * 1.45, on);
				}
				sum += ck;
			}
			c = mix(c, sum / 6.0, smoothstep(0.01, 0.07, whirl.z));
		}
		vec2 d = turned(p - DISCS[disc], whirl.x);
		float r1 = out_ / DISC_R;
		float fast = smoothstep(0.02, 0.20, whirl.z);
		if (fast > 0.0) {
			// it goes down in the middle, and there is foam on it
			float arm = sin(3.0 * atan(d.y, d.x) + whirl.w * 6.0 * log(r1 + 0.10)) + 0.9 * (vnoise(d * 7.0) - 0.5);
			float foam = smoothstep(0.35, 1.05, arm) * smoothstep(0.04, 0.30, r1) * smoothstep(1.0, 0.86, r1);
			c *= 1.0 - 0.5 * fast * smoothstep(0.55, 0.0, r1);
			c += (cl * 0.75 + 0.10) * foam * fast * (0.12 + light * 0.45 + 0.10 * pulse.x);
		}
		// a steel rim, with a nick in it every thirty degrees
		float e = max(fwidth(p.x), 0.001) + 0.002;
		float rim = smoothstep(0.022 + e, 0.022 - e, abs(out_ - (DISC_R - 0.052))) * smoothstep(0.35, 0.95, whirl.y);
		float nick = smoothstep(0.30, 0.42, abs(fract(atan(d.y, d.x) / 0.523599) - 0.5));
		vec3 steel = vec3(0.70, 0.74, 0.80) * (light * 0.70 + sky * 0.42 + 0.09) * mix(0.30 + 0.70 * nick, 0.8, smoothstep(0.05, 0.25, whirl.z));
		steel = mix(steel, in_gold(steel), au);
		c = mix(c, steel * b.a, rim * 0.85);
	}
	c = mix(c, cl * (light * 0.5 + 0.05), edge * 0.7);
	c *= 1.0 - 0.92 * seam;

	// --- ball shadows
	float sh = shadow(ball0, p) + shadow(ball1, p) + shadow(ball2, p) + shadow(ball3, p);
	c *= 1.0 - clamp(sh, 0.0, 0.85) * (1.0 - ins * 0.4);
	if (shod > 0.0) {
		float hair = 0.92 + 0.16 * vnoise(vec2((p.x + p.y) * 60.0, 3.0));
		c = mix(c, vec3(0.86, 0.60, 0.26) * (light * 0.62 + sky * 0.42 + 0.10) * hair, shod);
	}
	c = mix(c, cl * (light * 0.55 + 0.06), bevel * 0.42);
	c *= (1.0 - 0.88 * cut) * lid.y;
	if (lid.x > 4.5) {
		// what it has on its back is not subtle
		vec2 q = (p - DOORS[4].xy) / DOORS[4].zw;
		float st = smoothstep(0.42, 0.58, abs(fract((abs(q.x) * 1.15 + q.y) * 0.85) - 0.5) * 2.0);
		vec3 ca5 = mix(p_a0.rgb, p_a1.rgb, w);
		vec3 board = mix(vec3(0.05), ca5 * 0.9 + 0.12, st);
		board = mix(vec3(0.92), board, smoothstep(0.0, 0.06, 0.90 - max(abs(q.x), abs(q.y))));
		c = mix(c, board * (0.55 + 0.45 * q.y + light * 0.30), smoothstep(0.02, 0.10, flap));
	}
	if (real.z > 0.0) {
		// a pool of light, and in it the shadow of the sign that hangs there
		vec2 q = p - real.xy;
		float pool = smoothstep(1.12, 0.62, length(q * vec2(1.0, 1.10)));
		vec2 a = (q - vec2(0.10, -0.06)) * mat2(vec2(0.96, 0.28), vec2(-0.28, 0.96));
		a.x /= 0.30 + 0.70 * abs(cos(real.w));
		float head = max(abs(a.x) - (a.y + 0.60) * 0.92, a.y + 0.04);
		float stem = max(abs(a.x) - 0.17, abs(a.y - 0.24) - 0.32);
		float there = smoothstep(0.05, -0.05, min(head, stem));
		c = mix(c, c * 0.45 + (paint * 1.3 + 0.20) * vec3(1.0, 0.97, 0.80) * 0.95, pool * real.z * 0.85);
		c *= 1.0 - 0.93 * there * real.z;
	}
	if (isle.w > 0.0) c *= 1.0 - 0.80 * isle.w * smoothstep(isle.z + 1.1, isle.z - 0.9, length((p - isle.xy) * vec2(1.0, 0.94) + vec2(0.0, 0.35)));

	if (orbit.w > 0.0) {
		vec2 d = p - vec2(0.0, 8.55);
		float high = max(orbit.x - dot(d, orbit.yz), 0.0);
		d -= vec2(0.22, -0.34) * high;
		float r = abs(length(d) - 3.39);
		float soft = 0.035 + high * 0.10;
		c *= 1.0 - orbit.w * 0.55 * (1.0 - smoothstep(-soft, soft, abs(r - 0.185) - 0.045));
	}
	if (palm.z > 0.0) {
		vec2 d = (p - PALM - vec2(0.16, 0.10)) / vec2(0.78, 0.92);
		c *= 1.0 - 0.62 * palm.z * exp(-dot(d, d) * 1.5);
	}
	if (tower.w > 0.0) {
		vec2 d = p - tower.xy;
		vec2 dir = vec2(0.22, -0.34) * tower.w;
		float t = clamp(dot(d, dir) / dot(dir, dir), 0.0, 1.0);
		float off = length(d - dir * t) - tower.z * (1.0 - 0.60 * t);
		c *= 1.0 - 0.52 * smoothstep(0.10 + 0.30 * t, -0.10 - 0.10 * t, off);
		c *= 1.0 - 0.45 * exp(-max(length(d) - tower.z, 0.0) * 4.0);
	}

	// --- the storm's dark comes up from the drain
	if (dark > 0.001) {
		float n = vnoise(p * 1.4 + TIME * vec2(0.3, 0.9)) * 0.6 + vnoise(p * 4.0 - TIME * vec2(0.9, 0.2)) * 0.4;
		float edge = p.y - mix(0.0, 14.0, dark) - (n - 0.5) * 3.2;
		float k = smoothstep(1.4, -1.0, edge);
		float st = hash12(floor(p * 22.0) + floor(TIME * 24.0));
		c = mix(c, vec3(st * st * 0.22) + vec3(0.25, 0.01, 0.01) * exp(-abs(edge) * 2.0), k * 0.9);
	}

	// --- lacquer
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, vec3(0.0, 1.0, 0.0));
	float f = 0.03 + 0.97 * pow(1.0 - v.y, 5.0);
	float sheen = smoothstep(0.35, 1.0, (p.y + 1.0) / 26.0);
	c += (sky * (0.35 + 0.65 * sheen) + ca * 0.12 * sheen) * f * env.z * (0.35 + env.x);

	c += mix(p_a1.rgb, vec3(1.0), 0.35) * wipe_edge(p) * (0.55 + m * 1.6 + line);
	c += molten(wp) * (0.35 + m + line);
	c += pulse.w * vec3(0.55, 0.65, 0.9) * (0.25 + m) * b.a;
	ALBEDO = expose(c) + (hash12(FRAGCOORD.xy) - 0.5) * 0.006;
}
