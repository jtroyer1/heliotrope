shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// The same plain, from memory. The horizon is not at the same height on both sides
// of the table, there are too many suns, and the lake shows a sky you do not have.

float eye(vec2 q, float r, float blink, float side) {
	float d = length(q);
	float lid = smoothstep(blink, blink - 0.12, abs(q.y) / r + 0.35 * q.x * q.x / (r * r));
	float pupil = smoothstep(r * 0.36, r * 0.30, length((q - vec2(side, 0.0)) * vec2(1.0, 0.62)));
	return pupil * lid * step(d, r);
}

vec3 over(vec2 p, float t, float hz) {
	vec3 c = mix(vec3(0.44, 0.58, 0.02), vec3(0.055, 0.085, 0.012), smoothstep(hz, hz + 0.26, p.y));
	c = mix(c, vec3(0.040, 0.004, 0.055), smoothstep(0.16, 0.54, p.y));
	// contour lines of nothing
	float f = soft(p * vec2(0.30, 0.55) + vec2(t * 0.0022, 0.1), 3).r * 9.0 + p.y * 7.0;
	float l = abs(fract(f + t * 0.03) - 0.5);
	float w = fwidth(f);
	c += mix(c_a, c_b, smoothstep(-0.5, 0.6, p.x)) * smoothstep(0.045 + w, 0.045 - w, 0.5 - l) * (0.11 + 0.10 * rise);
	// suns. It is quite sure there are three
	float many = 2.0 + step(0.35, sin(t * 0.23)) + step(0.80, sin(t * 0.31 + 2.0));
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		if (fk >= many) { break; }
		vec2 at = k == 0 ? vec2(-0.40, 0.335) : (k == 1 ? vec2(0.205, 0.41) : (k == 2 ? vec2(-0.245, 0.42) : vec2(-0.62, 0.42)));
		at += 0.012 * vec2(sin(t * 0.4 + fk * 2.0), cos(t * 0.33 + fk));
		float R = k == 0 ? 0.088 : 0.045 + 0.010 * fk;
		vec2 m = p - at;
		m.y += 0.004 * sin(p.x * 60.0 + t * 2.0);
		float r = length(m);
		vec3 hue = k == 0 ? c_a : (k == 1 ? c_b : c_c);
		float d = 1.0 - smoothstep(R - 0.002, R + 0.002, r);
		float cut = smoothstep(0.02, 0.08, abs(fract((m.y / R) * 3.5 + t * 0.10) - 0.5) + 0.20 - 0.24 * smoothstep(0.2, -1.0, m.y / R));
		c = mix(c, hue * 2.2, d * cut);
		float blink = 1.1 - 1.15 * smoothstep(0.985, 1.0, sin(t * (0.7 + 0.13 * fk) + fk * 2.0));
		c = mix(c, vec3(0.015, 0.02, 0.0), eye(m, R, blink, R * 0.35 * sin(t * 0.5 + fk * 1.7)));
		c += hue * exp(-max(r - R, 0.0) * 13.0) * 0.34;
		// and the halo each of them insists on
		float h = abs(r - R * 2.5);
		c += hue * smoothstep(0.006, 0.0, h) * 0.32 + hue * exp(-h * 60.0) * 0.08;
	}
	return c;
}

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	float side = smoothstep(-0.05, 0.05, p.x);
	float hz = mix(0.020, 0.150, side);
	float near = exp(-abs(p.y - hz) * 9.0);
	p.x += 0.0045 * near * sin(p.y * 170.0 + t * 4.0) + 0.0020 * sin(p.y * 40.0 - t * 1.3);
	vec3 c = over(p, t, hz);
	if (p.y < hz) {
		float dn = hz - p.y;
		float z = 0.22 / (dn + 0.020);
		// a lake, and what it shows is upside down in more ways than one
		vec2 q = vec2(-p.x * 0.96 + 0.05 * sin(t * 0.1), hz + dn * 1.05 + 0.010 * sin(dn * 210.0 - t * 3.0) * smoothstep(0.0, 0.08, dn));
		vec3 lake = over(q, t * 0.8 + 30.0, hz) * vec3(0.75, 0.95, 0.80) + c_c * 0.02;
		// dunes, drawn with great confidence
		vec2 g = vec2(p.x * z * 1.5, z);
		float n = soft(g * vec2(0.10, 0.07) + 0.3, 3).g;
		float f = g.y * 2.6 + n * 7.0 + 0.35 * sin(g.x * 1.6 + side * 3.0);
		float l = abs(fract(f - t * 0.05) - 0.5) * 2.0;
		vec3 dune = mix(vec3(0.030, 0.045, 0.006), vec3(0.18, 0.23, 0.02), pow(l, 2.0));
		dune = mix(dune, c_b * 0.42, smoothstep(0.80, 0.98, 1.0 - l) * (0.35 + 0.5 * side));
		dune = mix(dune, vec3(0.25, 0.33, 0.02), smoothstep(1.2, 6.0, z) * 0.6);
		float wet = smoothstep(0.02, 0.10, soft(vec2(p.x * 0.45 + side * 0.4, dn * 2.3), 3).b - 0.50 + 0.12 * sin(t * 0.09));
		c = mix(dune, lake, wet * 0.9);
		c += c_a * exp(-dn * 70.0) * 0.55;
	}
	c += c_c * motes(p, 9.0, vec2(-0.05, 0.10), 2.0, 0.07) * 0.6;
	c += c_b * motes(p, 13.0, vec2(0.08, -0.04), 6.0, 0.06) * 0.5;
	c += c_a * flash * 0.05;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
