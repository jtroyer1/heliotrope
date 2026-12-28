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
uniform vec4 belts = vec4(0.0);   // or the floor itself runs: how much of it, how far it has got, how fast it is
uniform float dark = 0.0;     // the storm: how far the dark has crept in
uniform float swim = 0.0;     // the engraving will not keep still
uniform float fault = 0.0;    // and here somebody has not been telling the truth about it

varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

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
	vec2 uv = tuv(p);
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

	// --- ball shadows
	float sh = shadow(ball0, p) + shadow(ball1, p) + shadow(ball2, p) + shadow(ball3, p);
	c *= 1.0 - clamp(sh, 0.0, 0.85) * (1.0 - ins * 0.4);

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
	c += pulse.w * vec3(0.55, 0.65, 0.9) * (0.25 + m) * b.a;
	ALBEDO = expose(c) + (hash12(FRAGCOORD.xy) - 0.5) * 0.006;
}
