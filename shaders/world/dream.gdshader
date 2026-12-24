shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Sky and sea forget which one they are.
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	vec2 wv = vec2(soft(p * 0.35 + t * 0.006, 4).r, soft(p * 0.35 - t * 0.005 + 0.4, 4).g) - 0.5;
	vec2 q = p + wv * 0.16;
	vec3 c = mix(c_deep * 0.55, c_base * 0.50, smoothstep(-0.5, 0.5, p.y));
	c = mix(c, c_b * 0.16, smoothstep(0.1, -0.75, q.y) * 0.8);
	// the moon, wearing rings
	vec2 m = q - vec2(0.0, 0.06 + 0.05 * rise);
	float r = length(m);
	float R = 0.44;
	float disc = 1.0 - smoothstep(R - 0.02, R + 0.006, r);
	float crat = nz(m * 0.75 + 0.2).r;
	vec3 moon = mix(c_a * vec3(0.85, 0.50, 0.95), c_c * vec3(1.25, 0.95, 1.20), smoothstep(0.25, 0.75, crat)) * (0.62 + 0.80 * smoothstep(0.75, -0.2, length(m - vec2(-0.14, 0.18))));
	c = mix(c, moon, disc * 0.94);
	c += c_a * exp(-max(r - R, 0.0) * 4.0) * 0.30 * (1.0 - disc);
	float rings = abs(fract(r * 9.0 - t * 0.10) - 0.5);
	c += mix(c_a, c_b, 0.5 + 0.5 * sin(r * 14.0)) * (1.0 - smoothstep(0.0, 0.05, rings)) * smoothstep(R, R + 0.05, r) * exp(-(r - R) * 2.2) * 0.35;
	// curtains
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float x = p.x * (0.42 + 0.14 * fk) + fk * 0.31 + t * 0.008 * (1.0 + fk);
		float row = 0.11 * fk * 32.0 + t * 0.128;
		vec4 red = vec4(1.0, 0.0, 0.0, 0.0);
		float y0 = -0.16 + 0.20 * fk + mix(wander(x, floor(row) / 32.0 + 0.01, 3, red), wander(x, floor(row) / 32.0 + 0.04, 3, red), smoothstep(0.0, 1.0, fract(row))) * 0.80;
		float st = nz(vec2(x * 5.0 + (p.y - y0) * 0.12, 0.7 + fk * 0.2)).g;
		float h = p.y - y0;
		float cur = smoothstep(-0.02, 0.015, h) * exp(-max(h, 0.0) * (3.4 + fk)) * (0.25 + 1.2 * st * st);
		vec3 col = mix(c_b, c_a, clamp(h * 3.2 + 0.1 * fk, 0.0, 1.0));
		c += col * cur * (0.55 + 0.35 * rise + 0.25 * pulse.y) * (1.0 - disc * 0.75);
	}
	// bubbles
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 4.0 : 7.5;
		vec2 g = p * s + vec2(sin(t * 0.3 + p.y * 3.0) * 0.12, -t * 0.12) + float(k) * 3.3;
		vec2 i = floor(g);
		float h = h12(i);
		vec2 f = fract(g) - 0.5 - (vec2(h12(i + 1.0), h12(i + 2.0)) - 0.5) * 0.5;
		float sz = 0.06 + 0.12 * h12(i + 5.0);
		float d = length(f);
		float b = step(0.62, h) * ((1.0 - smoothstep(0.0, 0.018, abs(d - sz))) * 0.5 + (1.0 - smoothstep(0.0, sz, d)) * 0.12 + smoothstep(0.03, 0.0, length(f - vec2(-0.35, 0.35) * sz)) * 0.8);
		c += mix(c_c, c_b, h12(i + 7.0)) * b * 0.55;
	}
	c += c_c * motes(p, 19.0, vec2(0.02, 0.05), 8.0, 0.05) * 0.8;
	c += c_a * flash * 0.10;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
