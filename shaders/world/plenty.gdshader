shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Nothing here is for sale. The sun is as high as it goes; after this it is
// only the afternoon.

float puffs(vec2 p, float sc, float seed, float t) {
	float x = p.x * sc + seed * 5.37 + t;
	float ci = floor(x);
	float h = 0.0;
	for (int j = -1; j <= 1; j++) {
		float id = ci + float(j);
		float r = 0.50 + 0.42 * h11(id + seed * 31.0);
		float dx = x - (id + 0.5 + 0.5 * (h11(id * 1.7 + seed) - 0.5));
		h = max(h, sqrt(max(r * r - dx * dx, 0.0)) / sc * 0.86);
	}
	return h;
}

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	vec3 zen = vec3(0.015, 0.34, 1.10);
	vec3 mid = vec3(0.42, 1.05, 1.50);
	vec3 low = vec3(1.55, 1.60, 1.25);
	vec3 c = mix(mid, zen, smoothstep(0.16, 0.56, p.y));
	c = mix(low, c, smoothstep(0.02, 0.24, p.y));
	vec2 sc = vec2(0.0, 0.40);
	vec2 m = p - sc;
	float r = length(m);
	float ang = atan(m.y, m.x);
	float ray = smoothstep(0.0, 0.9, sin(ang * 17.0 + t * 0.04) * 0.6 + 0.4 * sin(ang * 13.0 - t * 0.03));
	c += vec3(1.0, 0.95, 0.70) * (exp(-r * 3.2) * 0.75 + ray * exp(-r * 1.9) * 0.26);
	c = mix(c, vec3(3.0, 2.8, 2.0), 1.0 - smoothstep(0.128, 0.133, r));
	// a rainbow, because it would have been strange not to have one
	float b = (length(p - vec2(0.02, -0.52)) - 0.90) / 0.070;
	if (b > 0.0 && b < 1.0) {
		vec3 bow = clamp(vec3(1.6 - abs(b - 0.92) * 4.2, 1.5 - abs(b - 0.55) * 4.2, 1.6 - abs(b - 0.20) * 4.2), 0.0, 1.2);
		c = mix(c, c * 0.72 + bow * 0.85, 0.42 * sin(b * PI) * (0.35 + 0.65 * rise) * smoothstep(0.0, 0.10, p.y));
	}
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float base = 0.170 - 0.055 * fk;
		float h = puffs(p, 3.6 - fk * 0.5, fk + 7.0, t * 0.012 * (1.0 + fk * 0.6)) + 0.45 * puffs(p, 11.0, fk + 3.0, t * 0.03) * 0.7;
		h *= smoothstep(-0.10, 0.22, wander(p.x * 0.42 + fk * 0.27, 0.6 + 0.12 * fk, 4, vec4(0.0, 1.0, 0.0, 0.0)) + 0.10);
		float d = base + h - p.y;
		float a = smoothstep(0.0, 0.006, d);
		vec3 cc = mix(vec3(2.6, 2.55, 2.35), vec3(0.95, 1.30, 1.60), smoothstep(0.0, 0.16, d));
		c = mix(c, cc, a * 0.88);
	}
	// hills behind hills, and every one of them is somebody's
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		float y0 = 0.105 - 0.085 * fk - 0.010 * fk * fk;
		float y = y0 + (0.050 + 0.012 * fk) * sin(p.x * (3.3 - 0.22 * fk) + fk * 2.4) + 0.022 * sin(p.x * 7.0 + fk * 1.7);
		float d = y - p.y;
		if (d < -0.004) { continue; }
		float s = 1.0 / (0.30 + 0.17 * fk);                  // how small things are over there
		// the plots follow the ground
		vec2 g = vec2(p.x * (5.0 * s) + fk * 3.1 + 0.6 * d * s, d * 9.0 * s);
		vec2 id = floor(g);
		vec2 f = fract(g);
		float h = h12(id + fk * 17.0);
		float ripe = smoothstep(h * 0.85, h * 0.85 + 0.12, rise);
		vec3 green = mix(vec3(0.20, 0.52, 0.10), vec3(0.42, 0.78, 0.16), h12(id + 5.0));
		vec3 crop = h < 0.25 ? vec3(1.55, 1.10, 0.22) : (h < 0.45 ? vec3(1.35, 0.42, 0.34) : (h < 0.62 ? vec3(0.62, 0.42, 1.10) : (h < 0.80 ? vec3(1.6, 1.35, 0.70) : vec3(0.75, 1.15, 0.22))));
		vec3 land = mix(green, crop, ripe * 0.78);
		float rows = 0.5 + 0.5 * sin((g.x * 1.0 + (h - 0.5) * g.y * 2.0) * 34.0);
		float near = smoothstep(0.0, 3.0, fk);
		land *= 0.86 + 0.24 * rows * near;
		float hedge = smoothstep(0.075, 0.03, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		land = mix(land, vec3(0.08, 0.30, 0.07), hedge * 0.55);
		// trees along the top of the hill
		float tx = p.x * 34.0 * s + fk * 7.0;
		float ti = floor(tx);
		float th = h11(ti + fk * 9.0);
		float tr = length(vec2((fract(tx) - 0.5) / (34.0 * s), d + 0.004 * 1.0) * 60.0 * s);
		land = mix(land, vec3(0.07, 0.32, 0.08), smoothstep(0.62, 0.52, tr) * step(0.55, th));
		// lit windows, more of them every time
		vec2 w = vec2(p.x * 26.0 * s + fk * 4.0, d * 30.0 * s);
		vec2 wi = floor(w);
		float wh = h12(wi + fk * 3.0);
		float on = step(1.0 - 0.10 * rise, wh);
		vec2 wf = abs(fract(w) - 0.5);
		land = mix(land, vec3(2.4, 2.0, 1.3), on * smoothstep(0.24, 0.20, max(wf.x, wf.y)));
		land *= 1.15 - 0.6 * smoothstep(0.0, 0.16, d) * 0.35;
		land = mix(land, vec3(0.85, 1.25, 1.10), (1.0 - fk / 5.0) * 0.55);
		land += vec3(1.0, 0.95, 0.55) * exp(-max(d, 0.0) * 120.0) * 0.25;
		c = mix(c, land * 1.15, smoothstep(-0.002, 0.002, d));
	}
	for (int k = 0; k < 6; k++) {
		float fk = float(k);
		vec2 b2 = vec2(fract(t * (0.016 + 0.004 * h11(fk)) + h11(fk + 5.0)) * 2.4 - 1.2, 0.27 + 0.16 * h11(fk + 2.0) + 0.02 * sin(t * 0.5 + fk));
		vec2 q = (p - b2) / (0.013 + 0.008 * h11(fk + 3.0));
		float ax = abs(q.x);
		float yy = q.y - ax * (0.35 + 0.45 * sin(t * 6.0 + fk * 2.0)) + ax * ax * 0.38;
		c = mix(c, vec3(2.2, 2.2, 2.1), clamp(1.0 - smoothstep(0.12, 0.26, abs(yy) + max(ax - 1.35, 0.0) * 2.0), 0.0, 1.0) * 0.9);
	}
	c += vec3(1.0, 0.95, 0.6) * motes(p, 10.0, vec2(0.05, 0.05), 4.0, 0.07) * 0.9;
	c += vec3(1.0, 0.95, 0.6) * flash * 0.10;
	COLOR = vec4(finish(c * 0.92, FRAGCOORD.xy), 1.0);
}
