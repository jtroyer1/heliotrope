shader_type canvas_item;
render_mode unshaded;
#define LIT_FLOOR
#include "../plate.gdshaderinc"
// One generation passeth away, and another generation cometh: but the earth abideth for ever.
// Noon, evening and night over the same sand (tools/worlds/palace.py). It was photographed with eight
// lions of gold in it, and with eight heaps of sand, and with eight people who had sat down.
uniform sampler2DArray both : filter_linear, repeat_disable;     // under the sky: with the lions, with the people
uniform sampler2DArray strips : filter_linear, repeat_disable;   // noon, evening; how much of it is not sky; the other noon and evening; lamps
uniform sampler2D bare : filter_linear, repeat_disable;          // with nobody
uniform sampler2DArray half_ : filter_linear, repeat_disable;    // how much air there is, twice; noon and evening with nobody
uniform sampler2D whose : filter_nearest, repeat_disable;        // which lion, whose place or footprints, and when they were there
uniform sampler2D walk : filter_linear, repeat_disable;          // the eight of them, six steps each
uniform sampler2DArray steps : filter_linear, repeat_disable;    // and their noon, evening, their own lamps, and where they stop
uniform float late = 0.0;
uniform float bored = 0.0;
uniform float clap = 0.0;
uniform vec4 state[8];           // how much of a lion has gone; who has sat down; how far they have walked; and can they be seen
uniform vec4 feet[8];            // where somebody walks: across, down, how long a metre is there, how far away
uniform vec4 seat[8];            // where they will sit; and which step they are on
uniform vec4 lion[8];            // where they lay, and how large

const float TOP = 1.6;

vec3 at_hour(vec3 noon, vec3 dusk, vec3 night) {
	return mix(mix(noon, dusk, smoothstep(0.0, 0.46, late)), night, smoothstep(0.46, 0.80, late));
}

float strip(int k, vec2 q) { float v = texture(strips, vec3(q, float(k))).r; return v * v * TOP; }
vec3 photo(int k, vec2 q) { vec3 v = texture(both, vec3(q, float(k))).rgb; return v * v * 0.6; }
float far_(float air) { return -110.0 * log(max(1.0 - air, 0.004)); }

vec3 sky(vec2 s, float half_w, vec2 moon) {
	float t = TIME;
	float dusk = smoothstep(0.0, 0.46, late);
	float night = smoothstep(0.46, 0.80, late);
	vec3 zen = at_hour(vec3(0.07, 0.44, 1.20), vec3(0.24, 0.13, 0.52), vec3(0.016, 0.024, 0.115));
	vec3 mid = at_hour(vec3(0.62, 1.05, 1.40), vec3(1.25, 0.36, 0.42), vec3(0.070, 0.072, 0.260));
	vec3 deep = at_hour(vec3(1.95, 1.72, 1.25), vec3(2.30, 0.92, 0.26), vec3(0.24, 0.16, 0.40));
	vec3 c = mix(mid, zen, smoothstep(0.08, 0.36, s.y));
	c = mix(deep, c, smoothstep(-0.04, 0.17, s.y));
	// the sun hasteth to his place where he arose
	float sx = min(0.56, half_w - 0.09);
	vec2 sc = vec2(mix(sx * 0.80, sx, dusk), mix(0.255, 0.060, dusk) - 0.34 * night);
	float R = mix(0.050, 0.104, dusk);
	float r = length(s - sc);
	float hot = 1.0 - night;
	vec3 sunc = at_hour(vec3(4.2, 3.9, 3.0), vec3(3.6, 1.20, 0.30), vec3(1.0, 0.3, 0.1));
	c += sunc * (exp(-r * 5.6) * 0.24 + exp(-max(r - R, 0.0) * 26.0) * 0.22) * hot;
	c += vec3(1.0, 0.95, 0.85) * exp(-abs(r - 0.190) * 80.0) * 0.12 * (1.0 - dusk);      // a ring round it: tomorrow will be the same
	float disc = 1.0 - smoothstep(R - 0.0016, R + 0.0016, r);
	// low down it comes apart into slices
	float cut = smoothstep(0.35, 0.55, sin((s.y - sc.y) * 170.0 + 0.6)) * smoothstep(sc.y + 0.02, sc.y - R, s.y) * dusk;
	c = mix(c, sunc * (0.85 + 0.25 * smoothstep(-R, R, s.y - sc.y)), disc * hot * (1.0 - 0.75 * cut));
	// evening clouds, long strokes of them, lit from below
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float y = 0.085 + 0.058 * fk + 0.030 * wander(s.x * 0.45 + fk * 0.31 + t * 0.0012, 0.2 + 0.2 * fk, 3, vec4(1.0, 0.0, 0.0, 0.0));
		float th = 0.006 + 0.052 * max(wander(s.x * 0.60 + fk * 0.47 + t * 0.002, 0.1 + 0.3 * fk, 4, vec4(0.0, 1.0, 0.0, 0.0)) + 0.10, 0.0);
		th *= 0.7 + 0.6 * nz(vec2(s.x * 1.7 + fk, s.y * 5.0)).b;
		float a = smoothstep(th, th * 0.15, abs(s.y - y)) * dusk * (1.0 - 0.60 * night);
		c = mix(c, at_hour(vec3(2.0), vec3(2.5, 0.74, 0.42), vec3(0.15, 0.115, 0.32)) * (0.75 + 0.7 * smoothstep(th * 0.3, -th, s.y - y)), a * 0.72);
	}
	// and then, as if somebody had thrown them
	if (night > 0.02) {
		float band = exp(-pow((s.x * 0.62 + s.y - 0.10 + 0.10 * (nz(s * 0.7).r - 0.5)) * 6.0, 2.0));
		float milk = nz(s * 0.9 + 0.3).g * nz(s * 2.3).b;
		c += (vec3(0.22, 0.19, 0.44) * band * (0.35 + 1.4 * milk)) * night;
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			vec2 q = s * (46.0 + 31.0 * fk) + fk * 7.7;
			vec2 id = floor(q);
			float h = h12(id + fk * 3.0);
			vec2 o = vec2(h12(id + 4.7), h12(id + 8.3)) - 0.5;
			float d = length(fract(q) - 0.5 - o * 0.7);
			float on = step(0.78 - 0.14 * band, h);
			float tw = 0.65 + 0.35 * sin(t * (0.6 + 3.0 * h) + h * 60.0);
			float big = 0.045 + 0.15 * pow(fract(h * 37.0), 5.0);
			c += mix(vec3(0.75, 0.85, 1.3), vec3(1.3, 1.0, 0.7), fract(h * 91.0)) * on * tw * smoothstep(big, 0.0, d) * 3.4 * night * smoothstep(-0.02, 0.14, s.y);
		}
		// a thin new moon goes after the sun, lying on its back as it does in that part of the world
		vec2 m = s - moon;
		float mo = smoothstep(0.0255, 0.0240, length(m)) * smoothstep(0.0215, 0.0230, length(m - vec2(-0.0040, 0.0085)));
		c = mix(c, vec3(2.8, 2.6, 2.1), mo * night);
		c += vec3(0.5, 0.5, 0.7) * exp(-length(m) * 26.0) * 0.32 * night;
	}
	return c;
}

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	float wide_ = tall > 0.5 ? 0.8 : 1.77778;
	float hz = tall > 0.5 ? 0.335 : 0.315;
	float dusk = smoothstep(0.0, 0.46, late);
	float night = smoothstep(0.46, 0.80, late);
	vec2 s = vec2((q.x - 0.5) * wide_, hz - q.y);
	// at noon nothing near the ground keeps still
	float hot = exp(-abs(s.y) * 14.0) * (1.0 - dusk);
	q.x += 0.0011 * sin(s.y * 260.0 + t * 5.0) * hot * smoothstep(0.03, 0.0, s.y);
	vec3 c = sky(s + vec2(0.0035 * sin(s.y * 190.0 + t * 5.0) * hot, 0.0), wide_ * 0.5, tall > 0.5 ? vec2(0.168, 0.077) : vec2(0.655, 0.245));

	float a = clamp(texture(strips, vec3(q, 2.0)).r, 0.0, 1.0);
	if (a > 0.004) {
		vec3 amb = photo(0, q);
		float su = strip(0, q);
		float ev = strip(1, q);
		float air = texture(half_, vec3(q, 0.0)).r;
		vec3 W = texelFetch(whose, ivec2(clamp(q, vec2(0.0), vec2(0.9999)) * vec2(textureSize(whose, 0))), 0).rgb;
		int li = int(W.r * 255.0 + 0.5);
		int se = int(W.g * 255.0 + 0.5);
		float n = nz(q * vec2(wide_, 1.0) * 5.0).r * 0.6 + nz(q * vec2(wide_, 1.0) * 17.0).g * 0.4;
		float grains = 0.0;
		// a king's lion is worth exactly what it is made of. It goes from the top down
		if (li > 0 && state[li - 1].x > 0.0) {
			vec4 Li = lion[li - 1];
			float k = state[li - 1].x * 1.35 - (q.y - Li.y) / Li.z * 0.30 - 0.52 + (n - 0.5) * 0.30;
			float g = smoothstep(-0.03, 0.03, k);
			grains = smoothstep(0.16, 0.0, abs(k)) * step(0.62, h12(floor(q * vec2(wide_, 1.0) * 420.0 - vec2(0.0, t * 60.0)))) * sin(PI * min(state[li - 1].x, 1.0));
			if (se > 0) {
				vec3 v = texture(bare, q).rgb;
				amb = mix(amb, v * v * 0.6, g);
				float w1 = texture(half_, vec3(q, 2.0)).r;
				float w2 = texture(half_, vec3(q, 3.0)).r;
				su = mix(su, w1 * w1 * TOP, g);
				ev = mix(ev, w2 * w2 * TOP, g);
			} else {
				amb = mix(amb, photo(1, q), g);
				su = mix(su, strip(3, q), g);
				ev = mix(ev, strip(4, q), g);
			}
			air = mix(air, texture(half_, vec3(q, 1.0)).r, g);
		}
		// and here somebody has sat down. First there is a carpet, and then there is a garden round it
		if (se > 0) {
			float g;
			if (se <= 8) {
				vec4 S = seat[se - 1];
				g = smoothstep(0.0, 0.5, state[se - 1].y * 11.6 - 0.6 - length((q - S.xy) * vec2(wide_, 1.25)) / S.z + (n - 0.5) * 1.6 * step(0.001, state[se - 1].y));
			}
			else { g = smoothstep(0.0, 0.02, state[se - 9].z - W.b); }
			amb = mix(amb, photo(1, q), g);
			su = mix(su, strip(3, q), g);
			ev = mix(ev, strip(4, q), g);
		}
		// under the picture there is more sand
		if (tall > 0.5 && q.y > 0.93) {
			vec2 q2 = vec2(mix(0.34, 0.64, q.x), 0.82 + abs(mod(q.y - 1.0, 0.36) - 0.18));
			float k = smoothstep(0.93, 1.0, q.y);
			amb = mix(amb, photo(0, q2), k);
			su = mix(su, strip(0, q2), k);
			ev = mix(ev, strip(1, q2), k);
			air = mix(air, 0.05, k);
			a = mix(a, 1.0, k);
		}
		vec3 tint = amb / max(dot(amb, vec3(0.2126, 0.7152, 0.0722)), 0.004);
		// noon; the last of the sun; and starlight
		float low_sun = smoothstep(0.06, 0.40, late) * (1.0 - smoothstep(0.47, 0.74, late));
		vec3 g_ = amb * at_hour(vec3(1.25, 1.28, 1.40), vec3(0.62, 0.36, 0.62), vec3(0.105, 0.130, 0.330));
		g_ += tint * su * (vec3(1.0, 0.92, 0.74) * 2.0 * (1.0 - smoothstep(0.02, 0.38, late)) + vec3(0.032, 0.044, 0.095) * night);
		g_ += tint * ev * mix(vec3(1.0, 0.66, 0.34), vec3(1.0, 0.36, 0.14), smoothstep(0.25, 0.62, late)) * low_sun * 2.9;
		// lamps
		float dark = 0.22 + 0.78 * smoothstep(0.26, 0.66, late);
		float home = 0.0;
		float sum = 0.0001;
		float own_ = 0.0;
		float halo = 0.0;
		for (int i = 0; i < 8; i++) {
			vec4 S = seat[i];
			vec2 d = (q - S.xy) * vec2(wide_, 2.2) / S.z;
			float w = 1.0 / pow(dot(d, d) + 0.6, 1.5);
			sum += w;
			float lit = smoothstep(0.08, 0.24, state[i].y) * (0.90 + 0.07 * sin(t * (7.0 + float(i)) + float(i) * 4.0) + 0.05 * sin(t * 17.3 + float(i) * 9.0));
			home += w * lit;
			d = (q - S.xy) * vec2(wide_, 1.5) / S.z + vec2(0.0, 0.35);
			halo += exp(-length(d) * 1.15) * lit;
			if (state[i].w > 0.0) {
				d = (q - feet[i].xy) * vec2(wide_, 2.6) / feet[i].z;
				own_ += exp(-dot(d, d) * 0.34) * state[i].w;
			}
		}
		float l = texture(strips, vec3(q, 5.0)).r;
		l = l * l * 4.0 + 0.10 * l;
		g_ += mix(tint, vec3(1.0), 0.35) * vec3(1.0, 0.58, 0.22) * (l * clamp(home / sum, 0.0, 1.0) * (4.6 + 0.3 * pulse.y + 2.4 * clap) + own_ * 0.42) * dark;
		g_ += vec3(1.0, 0.72, 0.30) * grains * at_hour(vec3(1.6), vec3(1.1), vec3(0.35));
		// the air between here and there
		vec3 haze = at_hour(vec3(1.55, 1.36, 1.08), vec3(1.55, 0.58, 0.32), vec3(0.150, 0.115, 0.300));
		g_ = mix(g_, haze, smoothstep(0.30, 1.10, air) * at_hour(vec3(0.62), vec3(0.62), vec3(0.55)).x);
		// a lamp lights the air round it as well
		g_ += vec3(1.0, 0.52, 0.18) * halo * (0.34 + 0.05 * pulse.y + 0.5 * clap) * dark * dark;
		c = mix(c, g_, a);
		// whoever is on the way
		for (int i = 0; i < 8; i++) {
			float on = state[i].w;
			if (on <= 0.0) { continue; }
			vec4 F = feet[i];
			vec2 e = vec2((q.x - F.x) * wide_, F.y - q.y) / F.z;
			if (abs(e.x) > 0.80 || e.y < -0.14 || e.y > 2.28) { continue; }
			if (i % 2 == 1) { e.x = -e.x; }
			vec2 uv = vec2((float(i) + 0.5 + e.x / 1.62) / 8.0, (seat[i].w + 1.0 - (e.y * 0.9553 + 0.1433) / 2.3406) / 6.0);
			float m = texture(steps, vec3(uv, 3.0)).r * on * smoothstep(-0.8, 0.6, far_(air) + 1.2 - F.w);
			if (m < 0.01) { continue; }
			vec3 v = texture(walk, uv).rgb;
			vec3 b = v * v * 0.6;
			vec3 tb = b / max(dot(b, vec3(0.2126, 0.7152, 0.0722)), 0.004);
			float n1 = texture(steps, vec3(uv, 0.0)).r;
			float n2 = texture(steps, vec3(uv, 1.0)).r;
			float n3 = texture(steps, vec3(uv, 2.0)).r;
			vec3 p_ = b * at_hour(vec3(1.25, 1.28, 1.40), vec3(0.62, 0.36, 0.62), vec3(0.105, 0.130, 0.330));
			p_ += tb * n1 * n1 * TOP * (vec3(1.0, 0.92, 0.74) * 2.0 * (1.0 - smoothstep(0.02, 0.38, late)) + vec3(0.032, 0.044, 0.095) * night);
			p_ += tb * n2 * n2 * TOP * mix(vec3(1.0, 0.66, 0.34), vec3(1.0, 0.36, 0.14), smoothstep(0.25, 0.62, late)) * low_sun * 2.9;
			p_ += tb * n3 * n3 * 4.0 * vec3(1.0, 0.60, 0.25) * dark * 1.1;
			float ff = 1.0 - exp(-F.w / 110.0);
			p_ = mix(p_, haze, smoothstep(0.30, 1.10, ff) * 0.6);
			c = mix(c, p_, clamp(m, 0.0, 1.0));
		}
	}
	// the wind goeth toward the south, and turneth about unto the north
	vec2 p = space(UV);
	float way = sin(t * 0.83);
	vec2 w1 = vec2(p.x * 0.55 - t * 0.055 * (1.0 + 0.4 * way), p.y * 1.9 + 0.05 * sin(p.x * 3.0 + t));
	float veil = nz(w1).r * 0.6 + nz(w1 * vec2(2.3, 1.7) + vec2(-t * 0.09, 0.3)).g * 0.4;
	float a2 = smoothstep(0.62 - 0.34 * bored, 0.92 - 0.22 * bored, veil + 0.16 * smoothstep(0.40, -0.10, p.y)) * (0.14 * (1.0 - night) + 0.70 * bored);
	c = mix(c, at_hour(vec3(1.75, 1.36, 0.88), vec3(1.10, 0.48, 0.34), vec3(0.16, 0.13, 0.24)), clamp(a2, 0.0, 0.9));
	float g1 = dot(c, vec3(0.30, 0.58, 0.12));
	c = mix(c, vec3(1.0, 0.93, 0.82) * g1 * 0.92, bored * 0.78);
	c += vec3(1.0, 0.8, 0.5) * flash * 0.12;
	COLOR = paper(c * 0.96, UV, FRAGCOORD.xy);
}
