shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Lanterns let go over water. Nothing here is lost; it is only getting further away.
vec3 lanterns(vec2 q, float s, float seed, float dim) {
	vec2 g = vec2(q.x * s + seed * 3.7, q.y * s * 0.72 - TIME * 0.045 * (1.0 + seed * 0.13));
	vec2 i = floor(g);
	vec3 c = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 ii = i + vec2(float(k) * (fract(g.x) > 0.5 ? 1.0 : -1.0), 0.0);
		float h = h12(ii + seed * 11.0);
		if (h < 0.60) { continue; }
		vec2 o = vec2(h12(ii + 4.0), h12(ii + 8.0)) * 0.5 + 0.25;
		o.x += 0.06 * sin(TIME * 0.5 + h * 30.0);
		vec2 f = (g - ii - o) * vec2(1.0, 1.0 / 0.72);
		float sz = 0.075 + 0.045 * h12(ii + 2.0);
		vec2 b = vec2(f.x * (1.0 + 0.25 * f.y / sz), f.y);
		float d = length(max(abs(b) - vec2(sz * 0.55, sz * 0.75), 0.0)) - sz * 0.25;
		float body = 1.0 - smoothstep(-0.006, 0.012, d);
		float hot = exp(-pow((f.y + sz * 0.55) / (sz * 0.9), 2.0));
		float fl = 0.88 + 0.12 * sin(TIME * 7.0 + h * 90.0);
		c += (mix(c_b, c_a, hot) * (0.45 + 1.1 * hot) * body + c_a * exp(-length(f) / sz * 1.15) * 0.42) * fl * dim;
	}
	return c;
}
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	float hz = -0.10;
	float dy = hz - p.y;
	bool sea = dy > 0.0;
	vec2 q = p;
	float rip = 0.0;
	if (sea) {
		float z = 1.0 / (dy + 0.045);
		rip = nz(vec2(p.x * z * 0.16, z * 0.75 + t * 0.045)).r - 0.5;
		q.y = hz + dy * 0.95 + rip * 0.16 * (0.15 + dy);
		q.x += rip * 0.05;
	}
	float up = q.y - hz;
	vec3 c = mix(c_sky * 0.62, c_base * 0.32, smoothstep(0.0, 0.55, up));
	c += c_b * 0.20 * exp(-up * 9.0) + c_a * 0.10 * exp(-up * 22.0);
	c += vec3(0.9, 0.95, 1.0) * (motes(q, 22.0, vec2(0.0), 3.0, 0.045) + motes(q, 41.0, vec2(0.0), 6.0, 0.06) * 0.6) * smoothstep(0.02, 0.3, up);
	vec2 sc = vec2(0.0, hz + 0.02 + 0.16 * rise);
	float r = length(q - sc);
	float R = 0.40;
	float disc = 1.0 - smoothstep(R - 0.003, R + 0.004, r);
	float face = 0.65 + 0.35 * smoothstep(0.30, 0.75, nz(q * 0.8 + 0.1).g);
	c = mix(c, mix(c_b * 0.42, c_a * 0.85, smoothstep(-0.10, 0.45, q.y - sc.y)) * face, disc * 0.9);
	c += c_a * exp(-max(r - R, 0.0) * 6.0) * 0.20 * (1.0 - disc);
	c += lanterns(q, 9.0, 1.0, 0.35) * smoothstep(0.0, 0.06, up);
	c += lanterns(q, 5.4, 2.0, 0.60) * smoothstep(0.0, 0.08, up);
	c += lanterns(q, 3.2, 3.0, 0.95) * smoothstep(0.0, 0.10, up);
	if (sea) {
		c = c * mix(vec3(0.62), c_sky * 1.8, 0.35) + c_base * 0.12;
		float gl = smoothstep(0.66, 0.95, nz(vec2(p.x / (dy + 0.05) * 0.35, 1.0 / (dy + 0.05) * 0.9 - t * 0.06)).g);
		c += c_a * gl * 0.55 * exp(-abs(p.x) * 2.4) * (0.4 + rise);
		c *= 1.0 - 0.35 * smoothstep(0.0, 0.5, dy);
	}
	c += c_a * exp(-abs(dy) * 160.0) * 0.16;
	c += c_a * flash * 0.08;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
