shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// One generation passeth away, and another generation cometh: but the earth abideth
// for ever. Noon, evening and night over the same sand, and a palace nobody is in.
uniform float late = 0.0;
uniform float bored = 0.0;

vec3 at_hour(vec3 noon, vec3 dusk, vec3 night) {
	return mix(mix(noon, dusk, smoothstep(0.0, 0.46, late)), night, smoothstep(0.46, 0.80, late));
}

// a row of dunes: x = height of the skyline here, y = where the crest of this one is, z = which
vec3 dunes(float x, float seed, float w) {
	float i = floor(x);
	vec3 best = vec3(-9.0, 0.0, 0.0);
	for (int j = -1; j <= 2; j++) {
		float id = i + float(j);
		float c = id + 0.5 + 0.62 * (h11(id * 1.31 + seed) - 0.5);
		float hh = 0.62 + 0.55 * h11(id * 2.17 + seed * 3.0);
		float d = x - c;
		// long and lazy on the side the wind comes from, steep on the other
		float k = d < 0.0 ? 0.78 : 0.56;
		float ad = abs(d);
		float h = hh - k * ad * (0.55 + 0.45 * exp(-ad * 2.6)) - 0.05 * d * d;
		if (h > best.x) { best = vec3(h, c, id); }
	}
	return best;
}

float dome(vec2 q, vec2 c, float r) {
	vec2 d = q - c;
	float a = length(d * vec2(1.0, d.y > 0.0 ? 0.84 : 1.0)) - r;
	float tip = max(abs(d.x) - 0.10 * r * clamp((1.75 * r - d.y) / (0.7 * r), 0.0, 1.0), abs(d.y - 1.35 * r) - 0.42 * r);
	return min(d.y > 0.0 ? a : 9.0, tip);
}
float slab(vec2 q, vec2 c, vec2 h) { vec2 d = abs(q - c) - h; return max(d.x, d.y); }

// everything he had built, seen from here: x = distance, y = which way that part of it faces
vec2 palace(vec2 q) {
	vec2 r = vec2(9.0, 0.0);
	for (int i = 0; i < 5; i++) {
		float x = (float(i) - 2.0) * 0.52;
		float big = i == 2 ? 0.34 : (i == 1 || i == 3 ? 0.20 : 0.13);
		float up = i == 2 ? 0.52 : (i == 1 || i == 3 ? 0.34 : 0.56);
		float d = min(dome(q, vec2(x, up), big), slab(q, vec2(x, up * 0.5 - 0.2), vec2(big * 0.92, up * 0.5 + 0.2)));
		if (d < r.x) { r = vec2(d, (q.x - x) / big); }
	}
	float d = slab(q, vec2(0.0, -0.06), vec2(1.30, 0.24));
	if (d < r.x) { r = vec2(d, 0.2); }
	return r;
}

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	float half_w = max(0.5 * aspect, 0.46);
	float dusk = smoothstep(0.0, 0.46, late);
	float night = smoothstep(0.46, 0.80, late);
	float hz = 0.085;                                       // where the ground stops
	// at noon nothing near the ground keeps still
	vec2 s = p;
	s.x += 0.0035 * sin(p.y * 190.0 + t * 5.0) * exp(-abs(p.y - hz) * 16.0) * (1.0 - dusk);
	vec3 zen = at_hour(vec3(0.10, 0.52, 1.25), vec3(0.26, 0.14, 0.52), vec3(0.018, 0.026, 0.120));
	vec3 mid = at_hour(vec3(0.95, 1.25, 1.40), vec3(1.25, 0.36, 0.42), vec3(0.075, 0.075, 0.270));
	vec3 low = at_hour(vec3(2.05, 1.70, 1.10), vec3(2.10, 0.86, 0.26), vec3(0.26, 0.17, 0.42));
	vec3 c = mix(mid, zen, smoothstep(0.20, 0.52, s.y));
	c = mix(low, c, smoothstep(hz - 0.03, 0.30, s.y));
	// the sun hasteth to his place where he arose
	float sx = min(0.56, half_w - 0.15);
	vec2 sc = vec2(mix(sx * 0.80, sx, dusk), mix(0.375, hz + 0.045, dusk) - 0.36 * night);
	float R = mix(0.070, 0.128, dusk);
	float r = length(s - sc);
	float hot = 1.0 - night;
	vec3 sunc = at_hour(vec3(4.2, 3.9, 3.0), vec3(3.4, 1.15, 0.30), vec3(1.0, 0.3, 0.1));
	c += sunc * (exp(-r * 5.2) * 0.22 + exp(-max(r - R, 0.0) * 26.0) * 0.22) * hot;
	c += vec3(1.0, 0.95, 0.85) * exp(-abs(r - 0.225) * 70.0) * 0.10 * (1.0 - dusk);      // a ring round it: tomorrow will be the same
	float disc = 1.0 - smoothstep(R - 0.0025, R + 0.0025, r);
	// low down it comes apart into slices
	float cut = smoothstep(0.35, 0.55, sin((s.y - sc.y) * 150.0 + 0.6)) * smoothstep(sc.y + 0.03, sc.y - R, s.y) * dusk;
	c = mix(c, sunc * (0.85 + 0.25 * smoothstep(-R, R, s.y - sc.y)), disc * hot * (1.0 - 0.75 * cut));
	// evening clouds, three long strokes of them
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float y = 0.20 + 0.075 * fk + 0.030 * wander(p.x * 0.45 + fk * 0.31 + t * 0.0012, 0.2 + 0.2 * fk, 3, vec4(1.0, 0.0, 0.0, 0.0));
		float th = 0.010 + 0.030 * max(wander(p.x * 0.60 + fk * 0.47 + t * 0.002, 0.1 + 0.3 * fk, 3, vec4(0.0, 1.0, 0.0, 0.0)) + 0.12, 0.0) * 2.0;
		float a = smoothstep(th, th * 0.35, abs(p.y - y)) * dusk * (1.0 - 0.65 * night);
		c = mix(c, at_hour(vec3(2.0), vec3(2.4, 0.72, 0.42), vec3(0.16, 0.12, 0.34)) * (1.0 + 0.5 * smoothstep(0.0, -th, p.y - y)), a * 0.75);
	}
	// and then, as if somebody had thrown them
	if (night > 0.02) {
		float band = exp(-pow((p.x * 0.55 + p.y - 0.20 + 0.10 * (nz(p * 0.7).r - 0.5)) * 6.5, 2.0));
		float milk = nz(p * 0.9 + 0.3).g * nz(p * 2.3).b;
		c += (vec3(0.20, 0.18, 0.42) * band * (0.35 + 1.3 * milk)) * night;
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			vec2 q = p * (34.0 + 23.0 * fk) + fk * 7.7;
			vec2 id = floor(q);
			float h = h12(id + fk * 3.0);
			vec2 o = vec2(h12(id + 4.7), h12(id + 8.3)) - 0.5;
			float d = length(fract(q) - 0.5 - o * 0.7);
			float on = step(0.80 - 0.10 * band, h);
			float tw = 0.65 + 0.35 * sin(t * (0.6 + 3.0 * h) + h * 60.0);
			float big = 0.055 + 0.16 * pow(fract(h * 37.0), 5.0);
			c += mix(vec3(0.75, 0.85, 1.3), vec3(1.3, 1.0, 0.7), fract(h * 91.0)) * on * tw * smoothstep(big, 0.0, d) * 3.0 * night * smoothstep(hz - 0.02, 0.24, p.y);
		}
		// a thin new moon, lying on its back as it does in that part of the world
		vec2 m = p - vec2(-min(0.33, half_w - 0.16), 0.415);
		float mo = smoothstep(0.0315, 0.0300, length(m)) * smoothstep(0.0275, 0.0290, length(m - vec2(0.004, 0.0105)));
		c = mix(c, vec3(2.6, 2.4, 1.9), mo * night);
		c += vec3(0.5, 0.5, 0.7) * exp(-length(m) * 26.0) * 0.30 * night;
	}
	vec3 lit = at_hour(vec3(1.95, 1.34, 0.68), vec3(2.05, 0.74, 0.26), vec3(0.150, 0.170, 0.440));
	vec3 dim = at_hour(vec3(1.18, 0.72, 0.38), vec3(0.42, 0.12, 0.26), vec3(0.045, 0.050, 0.170));
	// what he had built, up to its knees
	{
		vec2 q = (s - vec2(sx - 0.02, hz + 0.004)) / 0.128;
		q = vec2(q.x * 0.995 - q.y * 0.09, q.x * 0.09 + q.y * 0.995);
		vec2 pa = palace(q);
		float m = smoothstep(0.018, -0.018, pa.x);
		vec3 au = mix(at_hour(vec3(1.10, 0.62, 0.22), vec3(0.36, 0.07, 0.16), vec3(0.030, 0.028, 0.11)), at_hour(vec3(3.0, 2.2, 0.95), vec3(0.70, 0.16, 0.16), vec3(0.07, 0.075, 0.23)), smoothstep(-0.95, 0.75, pa.y));
		// windows. There is nobody at them
		vec2 w = vec2(fract(q.x * 6.0) - 0.5, q.y - 0.04);
		float win = smoothstep(0.02, 0.0, slab(w, vec2(0.0), vec2(0.17, 0.085))) * step(abs(q.x), 1.25);
		au = mix(au, au * 0.25, win);
		c = mix(c, au, m * 0.96);
		c = mix(c, low, m * at_hour(vec3(0.30), vec3(0.10), vec3(0.05)).x);
	}
	// sand, and behind it sand
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float sc1 = 5.6 / (1.0 + fk * 0.62);
		float y0 = hz - 0.030 - 0.062 * fk - 0.012 * fk * fk;
		float x = s.x * sc1 + fk * 3.71 + 0.4;
		vec3 du = dunes(x, fk * 5.3 + 1.0, sc1);
		float y = y0 + (du.x - 0.62) * 0.36 / sc1;
		float d = y - s.y;
		if (d < -0.004) { continue; }
		// the crest comes down towards you in an S. On the side of it away from the sun
		// there is a shadow, and the shadow is only as wide as the crest is high
		float dd = d * sc1;
		float xc = du.y + 0.30 * dd - 0.30 * sin(dd * 3.4 + du.z * 2.1) * smoothstep(0.0, 0.45, dd) + 0.30 * sin(du.z * 2.1) * smoothstep(0.0, 0.45, dd) * 0.4;
		float lee = xc - x;
		float shadow = smoothstep(-0.012, 0.012, lee) * smoothstep(0.62 + 0.25 * dd, 0.05, lee) * smoothstep(1.55, 0.35, dd);
		float rip = 0.5 + 0.5 * sin((d * 230.0 / (0.6 + fk * 0.5) + 2.2 * sin(x * 3.1 + fk) + nz(vec2(x * 0.11, fk * 0.17)).r * 14.0));
		vec3 body = mix(lit, dim, 0.20 + 0.38 * smoothstep(0.0, 1.1, dd));
		vec3 a = mix(lit * 1.02, body, smoothstep(0.0, 0.75, -lee + 0.30 * dd)) * (0.93 + 0.11 * rip);
		vec3 g = mix(a, dim * (0.95 + 0.08 * rip), shadow);
		g += lit * exp(-max(d, 0.0) * 300.0) * 0.35;
		g = mix(g, low * 0.80 + 0.04, (1.0 - fk / 5.0) * at_hour(vec3(0.50), vec3(0.42), vec3(0.34)).x);
		// a line of small lights, coming over the third one. It is longer every time
		if (k == 2 && night + dusk > 0.05) {
			float cx = s.x * 26.0;
			float ci = floor(cx);
			float row = smoothstep(rise * 1.15, rise * 1.15 - 0.1, fract(ci * 0.618));
			float walk = 0.5 + 0.12 * sin(t * 0.8 + ci * 1.9);
			vec2 e = vec2((fract(cx) - walk) / 26.0, d - 0.010 - 0.002 * abs(sin(t * 2.2 + ci)));
			float near = length(e);
			g += vec3(1.7, 0.85, 0.28) * row * (smoothstep(0.0032, 0.0016, near) * 2.0 + exp(-near * 150.0) * 0.45) * smoothstep(0.1, 0.7, late);
		}
		c = mix(c, g, smoothstep(-0.0016, 0.0016, d));
	}
	// the wind goeth toward the south, and turneth about unto the north
	float way = sin(t * 0.83);
	vec2 w1 = vec2(p.x * 0.55 - t * 0.055 * (1.0 + 0.4 * way), p.y * 1.9 + 0.05 * sin(p.x * 3.0 + t));
	float veil = nz(w1).r * 0.6 + nz(w1 * vec2(2.3, 1.7) + vec2(-t * 0.09, 0.3)).g * 0.4;
	float a2 = smoothstep(0.62 - 0.34 * bored, 0.92 - 0.22 * bored, veil + 0.16 * smoothstep(0.40, -0.10, p.y)) * (0.18 * (1.0 - night) + 0.70 * bored);
	c = mix(c, at_hour(vec3(1.75, 1.36, 0.88), vec3(1.10, 0.48, 0.34), vec3(0.16, 0.13, 0.24)), clamp(a2, 0.0, 0.9));
	float g1 = dot(c, vec3(0.30, 0.58, 0.12));
	c = mix(c, vec3(1.0, 0.93, 0.82) * g1 * 0.92, bored * 0.78);
	c += vec3(1.0, 0.8, 0.5) * flash * 0.12;
	COLOR = vec4(finish(c * 0.96, FRAGCOORD.xy), 1.0);
}
