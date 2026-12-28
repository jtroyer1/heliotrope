shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Velvet, gold, applause: everybody has the same face, and loves you. Every mistake that
// gets put right pulls the curtain back a little, and what is behind it is only the
// morning. It does not say anything nice.
uniform sampler2D base : filter_linear, repeat_disable;
uniform sampler2D spot : filter_linear, repeat_disable;
uniform sampler2D day : filter_linear, repeat_disable;
uniform sampler2D alpha : filter_linear, repeat_disable;
uniform sampler2D gloves : filter_linear, repeat_disable;
uniform sampler2D side : filter_nearest, repeat_disable;
uniform sampler2D curtain : filter_linear, repeat_disable;
uniform float clap = 0.0;        // how delighted they are

vec3 morning(vec2 p) {
	float hz = -0.02;
	vec3 d = mix(vec3(0.72, 0.84, 0.86), vec3(0.10, 0.25, 0.42), smoothstep(hz, 0.55, p.y));
	d = mix(d, mix(vec3(0.16, 0.28, 0.33), vec3(0.03, 0.08, 0.12), smoothstep(hz, -0.5, p.y)), smoothstep(0.002, -0.002, p.y - hz));
	float g = smoothstep(0.5, 1.0, sin((p.y - hz) * 900.0 / (1.0 + 30.0 * (hz - p.y)) + nz(p * vec2(0.6, 3.0)).r * 8.0));
	d += vec3(0.35, 0.40, 0.40) * g * 0.14 * step(p.y, hz) * exp(-abs(p.x) * 2.4);
	float sun = length(p - vec2(0.0, 0.17 + 0.10 * rise));
	return d + vec3(1.0, 0.98, 0.90) * (smoothstep(0.057, 0.053, sun) * 2.2 + exp(-sun * 5.0) * 0.35);
}

// one pair of hands is two hands that are never both where you look
vec4 hand(vec2 q, float right) {
	float s = floor(texture(side, q).r * 255.0 + 0.5);
	float mine = right > 0.5 ? step(127.5, s) : 1.0 - step(127.5, s);
	return vec4(l3(gloves, q, 2.0), clamp(mod(s, 128.0) / 120.0, 0.0, 1.0) * mine);
}

void fragment() {
	vec2 q = see(UV, 1.0);
	vec2 p = space(UV);
	float t = TIME;
	float glad = 1.0 - rise;
	vec3 c = morning(p);
	// the curtain, in two halves: pushed together it has the same folds, only closer
	float s = p.x < 0.0 ? -1.0 : 1.0;
	float open = rise * 0.74 + 0.008 * sin(t * 0.7);
	float half_w = 0.5 * aspect * max(1.0, 0.92 / aspect) + 0.02;
	float drape = open * half_w * (1.0 - 0.16 * smoothstep(0.1, -0.5, p.y)) + 0.03 * rise * sin(p.y * 4.0 + 1.0);
	float k = (abs(p.x) - drape) / max(half_w - drape, 0.10);
	float v = 0.5 - p.y / 1.02 * (tall > 0.5 ? 0.62 : 1.0);
	k += (0.006 * sin(p.y * 3.0 + t * 0.35 + s) + 0.003 * sin(p.y * 7.0 - t * 0.5)) * (0.6 - p.y);
	float cloth = smoothstep(-0.0015, 0.0015, k);
	c *= 1.0 - 0.6 * exp(-max(-k, 0.0) * 14.0);
	vec3 vel = l3(curtain, vec2(1.0 - clamp(k, 0.0, 1.0), clamp(v, 0.0, 1.0)), 0.6);
	float beam = 0.0;
	for (int i = 0; i < 2; i++) {
		float fi = float(i) * 2.0 - 1.0;
		vec2 at = vec2(fi * 0.42 + 0.17 * sin(t * 0.37 + fi * 1.3), 0.08 + 0.15 * sin(t * 0.29 + fi * 2.0));
		beam += smoothstep(0.215, 0.185, length((p - at) * vec2(1.0, 0.86)));
	}
	vel *= (1.1 + 2.0 * beam * glad + 1.5 * flash) * (0.7 + 0.8 * smoothstep(0.1, -0.55, p.y));
	c = mix(c, vel, cloth);
	// the house: warm while everybody is delighted, and daylight does the rest
	vec3 day3 = l3(day, q, 2.0);
	float house = mix(0.92, 0.26, rise) * (0.92 + 0.12 * pulse.x);
	vec3 seats = l3(base, q, 2.0) * house;
	seats += l3(spot, q, 2.0) * glad * (1.5 + 0.5 * pulse.x + 1.4 * flash) * vec3(1.0, 0.93, 0.80);
	seats += day3 * rise * 2.4;
	c = mix(c, seats, texture(alpha, q).r);
	// and in every box the same applause
	float own = nz(floor(q * vec2(9.0, 7.0)) * 0.137).r;
	float beat = 0.5 + 0.5 * sin(t * (9.0 + 3.0 * own) + own * 40.0);
	float apart = 0.0042 * (0.25 + clap) * (1.0 - 0.8 * rise) * beat;
	vec4 l = hand(q + vec2(apart, 0.0), 0.0);
	vec4 r = hand(q - vec2(apart, 0.0), 1.0);
	float lit = house + glad * 0.9 + rise * 0.6;
	c = mix(c, l.rgb * lit, l.a);
	c = mix(c, r.rgb * lit, r.a);
	// what falls when everybody is delighted
	c += vec3(1.0, 0.55, 0.12) * motes(p, 12.0, vec2(0.02, -0.16), 1.0, 0.10) * glad * 0.8;
	c += vec3(1.0, 0.20, 0.26) * motes(p, 8.0, vec2(-0.03, -0.11), 5.0, 0.10) * glad * 0.7;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
