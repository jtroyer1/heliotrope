shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w = wiped(tbl(wp));
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	vec3 c = mix(vec3(1.0, 0.85, 0.6), mix(a, b, UV.y), smoothstep(0.0, 0.45, UV.y));
	c = mix(c, b, COLOR.g);
	ALBEDO = c * COLOR.r * COLOR.r * (e * 0.75 + e * e * 0.5) * 0.85;
}
