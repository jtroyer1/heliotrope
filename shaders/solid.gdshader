shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Painted, lacquered things. Vertex colour picks the paint:
//   r = accent a, g = accent b, b = pale, all zero = body colour. UV2.x glows.
uniform float gloss = 1.0;
uniform float lit = 0.0;
uniform float edge_glow = 0.8;
uniform float bright = 1.0;
uniform float gild = 0.9;        // how much of the paint goes when everything turns to gold
uniform float coil = 0.0;        // something soft: how far it is drawn out. UV2.y says how much of that each bit of it does
varying vec3 wp;
varying vec3 wn;
void vertex() {
	VERTEX.y += UV2.y * coil;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 alb = cd * 1.3 * (1.0 - clamp(COLOR.r + COLOR.g + COLOR.b, 0.0, 1.0)) + a * COLOR.r + b * COLOR.g + mix(vec3(0.85), cl, 0.25) * COLOR.b;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 c = surf(wp, normalize(wn), v, alb * bright, gloss);
	if (gilt.x > 0.0) { c = mix(c, gold(wp, normalize(wn), v) * mix(1.0, bright, 0.8), gilded(wp) * gild) + molten(wp); }
	c += mix(a, cl, 0.3) * clamp(UV2.x, 0.0, 1.0) * edge_glow * (0.4 + 0.35 * pulse.x);
	c += (alb * 1.2 + a * 0.4) * lit;
	ALBEDO = expose(c);
}
