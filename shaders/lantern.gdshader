shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Paper with a small flame behind it.
uniform float lit = 0.3;
uniform float ribs = 11.0;
uniform float seed = 0.0;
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
	float nv = clamp(dot(normalize(wn), v), 0.0, 1.0);
	float fl = 0.85 + 0.15 * vnoise(vec2(TIME * 5.0 + seed * 9.0, seed));
	float fibre = 0.82 + 0.30 * vnoise(vec2(UV.x * 90.0, UV.y * 14.0));
	float hot = exp(-pow((UV.y - 0.36) * 2.4, 2.0));
	vec3 c = mix(b, a, hot * 0.8 + 0.1) * (0.22 + lit * (0.55 + 1.7 * hot * nv)) * fl * fibre;
	c += vec3(1.0, 0.85, 0.6) * hot * hot * nv * nv * lit * 0.55 * fl;
	float r = abs(fract(UV.y * ribs) - 0.5) * 2.0;
	c *= 0.55 + 0.45 * smoothstep(0.02, 0.20, r);
	c += b * (env.x + dot(lamps_at(p), vec3(0.2))) * 0.35 * (0.4 + 0.6 * nv);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.6;
	ALBEDO = expose(c);
}
