shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Flat facets that split light into the level's three colours.
uniform float lit = 0.0;
uniform float spread = 1.0;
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
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	vec3 r = reflect(-v, n);
	float t = dot(n, vec3(0.7, 0.2, 0.5)) * 1.6 + dot(r, vec3(0.3, 0.9, -0.4)) * 1.4 + TIME * 0.05;
	vec3 c = mix(a, cl, 0.5 + 0.5 * sin(t * 6.0 * spread));
	c = mix(c, b, 0.5 + 0.5 * sin(t * 9.7 * spread + 2.0));
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.0);
	vec3 L = lamps_at(p) * env.w;
	vec3 o = c * (0.10 + env.x * 0.7 + dot(L, vec3(0.30)) + lit * 1.8 + 0.12 * pulse.x);
	o += sky_env(r, sky, a) * (0.35 + 0.6 * f) * (0.3 + env.x);
	o += pow(max(dot(r, normalize(vec3(-0.3, 0.9, 0.2))), 0.0), 24.0) * 0.8;
	vec2 e = UV;
	float ed = min(min(e.x, e.y), 1.0 - e.x - e.y);
	o += mix(c, vec3(1.0), 0.5) * (1.0 - smoothstep(0.0, 0.05, ed)) * (0.30 + lit);
	ALBEDO = expose(o);
}
