shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// A ball that is not there. It is very convincing until you look at the wood under it.
uniform float power = 1.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 1.6);
	float slice = 0.55 + 0.45 * step(0.4, vnoise(vec2(wp.y * 26.0, floor(TIME * 14.0))));
	vec3 r = reflect(-v, n);
	float hi = pow(max(dot(r, normalize(vec3(-0.35, 0.85, 0.4))), 0.0), 12.0);
	vec3 c = mix(p_a1.rgb, p_line1.rgb, 0.5 + 0.5 * sin(wp.y * 9.0 + TIME * 3.0));
	ALBEDO = (c * (0.12 + f * 0.95) + hi * 0.8) * slice * power;
}
