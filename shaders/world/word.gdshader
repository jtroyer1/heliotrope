shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Everyone who ever said it, all at once, quietly.
uniform sampler2D hello_tex : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	vec3 c = mix(c_base * 0.45, c_deep * 0.60, smoothstep(0.7, -0.6, p.y));
	vec2 sc = vec2(0.0, -0.40 + 0.12 * rise);
	float r = length(p - sc);
	float R = 0.46;
	float disc = 1.0 - smoothstep(R - 0.004, R + 0.004, r);
	float bar = smoothstep(0.02, 0.05, abs(fract(p.y * 26.0 - t * 0.12) - 0.5) - 0.24 + (p.y - sc.y) * 0.42);
	c += c_a * disc * bar * (0.26 + 0.10 * pulse.x + 0.15 * rise);
	c += c_a * exp(-max(r - R, 0.0) * 5.0) * (0.12 + 0.10 * rise);
	float near = smoothstep(0.24, 0.62, length(p * vec2(1.0, 0.62)));
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float z = k == 0 ? 0.62 : (k == 1 ? 1.15 : 2.1);
		float dir = k == 1 ? -1.0 : 1.0;
		vec2 q = vec2(p.x, -p.y) * z + vec2(dir * t * 0.010 * (1.0 + fk * 0.4), t * 0.004 * dir) + fk * 0.377;
		vec4 h = textureLod(hello_tex, q, k == 0 ? 1.4 : 0.4 + fk * 0.5);
		float id = textureLod(hello_tex, q, 0.0).a;
		float wake = 0.5 + 0.5 * sin(t * (0.25 + id * 0.55) + id * 60.0);
		wake = smoothstep(0.55 - 0.35 * rise, 1.0, wake);
		vec3 col = mix(c_a, c_b, step(0.86, id));
		c += col * h.r * (0.030 + wake * (0.36 + 0.35 * rise + 0.3 * flash)) * (k == 0 ? 0.55 : (k == 1 ? 0.75 : 0.40)) * (0.15 + 0.85 * near);
	}
	c *= 0.90 + 0.10 * sin(UV.y * 900.0);
	c += c_a * flash * 0.05;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
