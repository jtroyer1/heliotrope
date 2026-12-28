shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Underground. Roots, and wires that would like to be roots, and what they have both
// been waiting for creeps along them, out from the machine.
uniform sampler2D base : filter_linear, repeat_disable;
uniform sampler2D sap : filter_linear, repeat_disable;
uniform sampler2D lamps : filter_linear, repeat_disable;
uniform sampler2D phase : filter_linear, repeat_disable;

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	float ph = texture(phase, q).r;
	vec4 n = nz(q * vec2(0.55, 0.40));
	vec3 A = lux(c_a);
	vec3 C = lux(c_c);
	vec3 c = l3(base, q, 0.5) * vec3(1.00, 0.78, 0.60) * 1.5;
	// as far as it has got
	float front = 0.16 + 0.98 * rise;
	float here = smoothstep(front + 0.02, front - 0.16, ph + (n.g - 0.5) * 0.10);
	float tip = exp(-pow((ph + (n.g - 0.5) * 0.10 - front) * 15.0, 2.0));
	float run = pow(0.5 + 0.5 * sin(ph * 24.0 - t * 1.9 + n.r * 9.0), 7.0);
	float s = l1(sap, q, 6.0);
	c += s * (A * (0.035 + here * (0.26 + 0.20 * pulse.x + 0.95 * run)) + mix(A, C, 0.5) * tip * 1.5);
	// every lamp is a seed that would like to be something
	float own = nz(q * vec2(0.37, 0.61) + 0.31).b;
	float on = 0.30 + 0.95 * smoothstep(own * 1.1 - 0.10, own * 1.1 + 0.05, rise * 1.25);
	float breath = 0.84 + 0.12 * sin(t * (0.7 + own) + own * 40.0) + 0.22 * pulse.x;
	c += l1(lamps, q, 6.0) * mix(vec3(1.0, 0.42, 0.11), C, 0.18) * on * breath * 0.95;
	c *= 1.0 + 1.1 * flash;
	vec2 p = space(UV);
	c += A * motes(p, 9.0, vec2(0.05, 0.22), 1.0, 0.045) * 0.55 + C * motes(p, 17.0, vec2(-0.05, 0.40), 5.0, 0.045) * 0.35;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
