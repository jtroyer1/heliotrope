shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// A lake, just after sunset. What people would like to keep they have drawn on a paper
// lantern and let go. The picture stands still, but the water in it does not, and the
// ones that can fly are on a film of their own and keep going up.
uniform sampler2D base : filter_linear, repeat_disable;
uniform sampler2D near : filter_linear, repeat_disable;
uniform sampler2D far : filter_linear, repeat_disable;
uniform sampler2D home : filter_linear, repeat_disable;
uniform sampler2D fly : filter_linear, repeat_enable;
uniform sampler2D wave : filter_linear, repeat_disable;
float alight(vec2 q) { float v = texture(fly, q).r; return v * v * 1.5; }
uniform float kept = 0.0;                                  // how many it has in the glass just now

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	float hz = tall > 0.5 ? 0.432 : 0.468;
	float dy = q.y - hz;
	// how far away that bit of water is, and how it is rocking
	float z = 1.0 / (max(dy, 0.0) + 0.05);
	vec2 e = nz(vec2((q.x - 0.5) * z * 0.30, z * 0.21 + t * 0.013)).rg + nz(vec2((q.x - 0.5) * z * 0.12 - t * 0.008, z * 0.10 - t * 0.019)).gb - 1.0;
	vec2 m = q + e * vec2(0.010, 0.017) * smoothstep(0.0, 0.45, dy) * 2.2;
	// only the water gives way: a lantern is a solid thing
	float w = min(texture(wave, q).r, texture(wave, m).r);
	m = mix(q, m, smoothstep(0.02, 0.10, w));
	vec3 A = lux(c_a);
	vec3 B = lux(c_b);
	vec3 warm = mix(A, vec3(1.0, 0.40, 0.09), 0.45);
	vec3 c = l3(base, m, 0.5) * vec3(0.62, 0.74, 1.02) * (1.0 - 0.25 * rise);
	// candles: no two of them the same
	float own = nz(floor(q * vec2(13.0, 9.0)) * 0.137).r;
	float fl = 0.90 + 0.10 * sin(t * (5.0 + 4.0 * own) + own * 60.0) * sin(t * 2.3 + own * 31.0) + 0.16 * pulse.x;
	float n = l1(near, m, 3.0);
	float f = l1(far, m, 3.0);
	c += n * warm * (0.50 + 0.75 * rise) * fl;
	c += f * mix(warm, A, 0.4) * (0.34 + 0.85 * rise) * fl;
	c += l1(home, m, 3.0) * mix(warm, vec3(1.0, 0.55, 0.20), 0.5) * (0.95 + 0.35 * min(kept, 3.0));
	// up they go, some of them a long way off already
	float sky = smoothstep(hz - 0.015, hz - 0.13, q.y);
	vec2 u = vec2(q.x, q.y * (tall > 0.5 ? 1.0 : 1.0));
	float sway = 0.006 * sin(t * 0.23);
	float up = alight(u + vec2(sway, t * 0.0105)) * 1.05;
	up += alight(u * 2.1 + vec2(0.31 - sway * 2.0, 0.4 + t * 0.014)) * 0.50;
	up += alight(u * 4.3 + vec2(0.77, 0.1 + t * 0.017)) * 0.22 * smoothstep(0.0, 0.5, rise);
	c += up * mix(warm, A, 0.35) * sky * (0.62 + 0.55 * rise + 0.25 * pulse.x);
	vec2 p = space(UV);
	c += vec3(0.75, 0.85, 1.0) * (motes(p, 22.0, vec2(0.0), 3.0, 0.035) + motes(p, 41.0, vec2(0.0), 6.0, 0.05) * 0.5) * smoothstep(hz - 0.10, hz - 0.32, q.y) * 0.35;
	c *= 1.0 + 0.9 * flash;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
