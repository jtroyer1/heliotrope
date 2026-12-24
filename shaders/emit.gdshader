shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// Things that are nothing but light: filaments, sparks, letters.
uniform float power = 1.0;
uniform float use_b = 0.0;
uniform float use_line = 0.0;
uniform vec4 tint : source_color = vec4(0.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float w = wiped(tbl(wp));
	vec3 a = mix(mix(p_a0.rgb, p_b0.rgb, use_b), mix(p_a1.rgb, p_b1.rgb, use_b), w);
	a = mix(a, mix(p_line0.rgb, p_line1.rgb, w), use_line);
	a = mix(a, tint.rgb, tint.a);
	ALBEDO = expose(a * power + a * a * power * power * 0.35);
}
