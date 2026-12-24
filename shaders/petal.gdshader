shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// Living petals: two-sided, light passes through them.
uniform float gloss = 0.5;
uniform float lit = 0.0;
uniform float edge_glow = 0.8;
uniform float leaf = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	if (dot(n, v) < 0.0) { n = -n; }
	vec3 alb = mix(a, b, COLOR.g + 0.55 * pow(1.0 - UV.y, 2.0));
	alb = mix(alb, vec3(0.16, 0.42, 0.12) * (0.7 + 0.5 * COLOR.g), leaf);
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(fract(UV.x * 5.0) - 0.5) * (0.5 + UV.y));
	alb *= 0.92 - 0.16 * vein;
	vec3 c = surf(wp, n, v, alb, gloss * 0.6);
	c += alb * (0.16 + env.x * 0.35) * smoothstep(0.0, 0.8, UV.y);
	c += alb * lit * 1.1;
	ALBEDO = expose(c);
}
