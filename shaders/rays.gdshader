shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// What you see round a thing when you would like it to be holy.
uniform float power = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float th = atan(d.y, d.x);
	float w = wiped(tbl(wp));
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 gold = mix(vec3(1.0, 0.72, 0.28), mix(p_line0.rgb, p_line1.rgb, w), 0.35);
	float k = pow(0.5 + 0.5 * cos(th * 16.0 + TIME * 0.35), 9.0) * (0.6 + 0.4 * sin(TIME * 0.9 + th * 3.0));
	k += pow(0.5 + 0.5 * cos(th * 9.0 - TIME * 0.21), 14.0) * 0.7;
	float f = k * smoothstep(1.0, 0.35, r) * smoothstep(0.10, 0.34, r) + exp(-r * r * 7.0) * 0.40;
	ALBEDO = vec3(1.0) - exp(-mix(a, gold, 0.6) * f * power * smoothstep(1.0, 0.8, r));
}
