shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Where the letters go that nobody has used yet. They come on when something is said.
uniform sampler2D base : filter_linear, repeat_disable;
uniform sampler2D a : filter_linear, repeat_disable;
uniform sampler2D b : filter_linear, repeat_disable;
uniform sampler2D neon : filter_linear, repeat_disable;
uniform sampler2D phase : filter_linear, repeat_disable;

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	float ph = texture(phase, q).r;
	float ground = smoothstep(0.02, 0.0, ph);
	vec3 A = lux(c_a);
	vec3 B = lux(c_b);
	vec3 C = lux(c_c);
	float said = 0.14 + 0.92 * rise;
	float on = smoothstep(ph - 0.03, ph + 0.01, said);
	// the next one is trying
	float near = smoothstep(0.16, 0.0, ph - said) * (1.0 - on);
	on += near * 0.8 * step(0.72, nz(vec2(t * 0.9 + ph * 7.0, ph * 3.0)).r + 0.22 * pulse.x);
	on = mix(0.05 + 0.95 * on, 0.22 + 0.78 * rise, ground);
	float chase = 0.70 + 0.42 * sin(q.x * 95.0 + q.y * 120.0 - t * 7.0);
	vec3 c = l3(base, q, 0.35) * 1.3 * (0.75 + 0.5 * rise);
	c += l1(a, q, 9.0) * (A * 0.36 + 0.035) * on * chase * (0.85 + 0.35 * pulse.x);
	c += l1(b, q, 9.0) * (B * 0.24 + 0.02) * on * (0.70 + 0.42 * sin(q.y * 130.0 - q.x * 60.0 - t * 5.0));
	c += l1(neon, q, 9.0) * (C * 0.13 + A * 0.07) * on * (0.92 + 0.08 * sin(t * 61.0 + ph * 50.0)) * (1.0 + 0.4 * pulse.x);
	c *= 1.0 + 1.0 * flash;
	// a little mist over the wet ground
	vec2 p = space(UV);
	float fog = nz(vec2(p.x * 0.35 + t * 0.006, p.y * 1.1)).r * nz(vec2(p.x * 0.8 - t * 0.011, p.y * 2.0 + 0.4)).g;
	c += mix(A, C, 0.4) * fog * smoothstep(0.42, -0.35, p.y) * 0.055 * (0.5 + rise);
	c += C * motes(p, 13.0, vec2(0.03, 0.10), 3.0, 0.045) * 0.25;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
