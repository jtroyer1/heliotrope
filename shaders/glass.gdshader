shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// Coloured acrylic: nearly nothing face on, all colour at the edges.
uniform float use_b = 0.0;       // accent a .. accent b
uniform float body = 0.10;
uniform float rim = 0.9;
uniform float lit = 0.0;         // its own light, for things that answer
uniform vec4 tint : source_color = vec4(0.0);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(mix(p_a0.rgb, p_b0.rgb, use_b), mix(p_a1.rgb, p_b1.rgb, use_b), w);
	a = mix(a, tint.rgb, tint.a);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float nv = abs(dot(n, v));
	float f = pow(1.0 - nv, 2.2);
	vec3 L = lamps_at(p) * env.w;
	vec3 r = reflect(-v, n * sign(dot(n, v)));
	vec3 c = a * (0.10 + env.x * 0.8 + dot(L, vec3(0.35)) + lit * 1.6) + L * 0.18;
	c += a * f * rim * (0.35 + env.x * 0.5 + dot(L, vec3(0.3)) + lit);
	c += sky_env(r, sky, a) * (0.05 + 0.35 * f) * (0.25 + env.x);
	c += a * UV2.x * (0.55 + 0.4 * pulse.x + lit * 1.5);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.8;
	ALBEDO = expose(c);
	ALPHA = clamp(body + f * 0.55 * rim + UV2.x * 0.6 + dot(L, vec3(0.06)) + lit * 0.35 + wipe_edge(p) * 0.4, 0.0, 0.96);
}
