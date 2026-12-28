shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Every arch stands a third further off than the one before. So a third larger it is the
// same picture again, and you can walk on for as long as you like.
uniform sampler2D base : filter_linear, repeat_disable;
uniform sampler2D a : filter_linear, repeat_disable;
uniform sampler2D b : filter_linear, repeat_disable;
uniform sampler2D c : filter_linear, repeat_disable;
uniform sampler2D phase : filter_linear, repeat_disable;
uniform float walked = 0.0;                                   // in arches
const float STEP = 1.34;

void fragment() {
	vec2 q = see(UV, 0.6);
	vec2 far = tall > 0.5 ? vec2(0.5, 0.520) : vec2(0.5, 0.520);
	float k = fract(walked);
	q = (q - far) / pow(STEP, k) + far + lean * 0.2;
	float ph = texture(phase, q).r;
	float ground = smoothstep(0.03, 0.0, ph);
	// which arch it is, and it keeps its number while it comes closer
	float i = mix(floor(ph * 18.0 + 0.5), 7.0, ground) + floor(walked);
	float t = TIME;
	float seen = 0.30 + 0.70 * smoothstep(0.0, 0.6, rise);
	float run = pow(0.5 + 0.5 * cos((i - t * 3.2) * TAU_ / 6.0), 3.0);
	float back = pow(0.5 + 0.5 * cos((i + t * 2.1) * TAU_ / 5.0), 3.0);
	vec3 col = l3(base, q, 1.0) * mix(vec3(0.55, 0.42, 1.2), lux(c_c), 0.25) * (0.7 + 0.5 * pulse.x);
	col += l1(a, q, 9.0) * (lux(c_a) + 0.03) * (0.06 + 0.42 * run * seen + 0.10 * pulse.x);
	col += l1(b, q, 9.0) * (lux(c_b) + 0.02) * (0.035 + 0.26 * back * seen);
	col += l1(c, q, 9.0) * (lux(c_c) + 0.02) * (0.05 + 0.34 * pow(0.5 + 0.5 * cos((i - t * 3.2 + 3.0) * TAU_ / 6.0), 3.0) * seen + 0.06 * pulse.x);
	col *= 1.0 + 1.3 * flash;
	vec2 p = space(UV);
	col += lux(c_b) * motes(p, 11.0, vec2(0.0, 0.05), 2.0, 0.04) * 0.3;
	COLOR = paper(col, UV, FRAGCOORD.xy);
}
