shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// A string of small lamps along a ramp, and along both of the ways it can lead. The light runs the
// way the ball would go.   UV.x = how far along, UV.y = 0 before the points, 1 home, 2 the other way
uniform float thrown = 0.0;     // which way the points lie
uniform float call = 0.0;       // somebody ought to go up there
uniform float there = 1.0;      // how much of all this has grown
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float passing(vec4 b) {
	vec3 d = vec3(b.x, b.z + 0.27, -b.y) - wp;
	return step(0.05, b.z) * exp(-dot(d, d) * 0.9);
}
void fragment() {
	if (UV2.x > there) { discard; }
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float mine = UV.y < 0.5 ? 1.0 : (UV.y < 1.5 ? 1.0 - thrown : thrown);
	float u = fract((UV.x - TIME * 8.0) / 4.2);
	float run = exp(-(1.0 - u) * 9.0) + 0.6 * smoothstep(0.10, 0.0, u);
	float ball = max(max(passing(ball0), passing(ball1)), max(passing(ball2), passing(ball3)));
	float lit = mine * (0.10 + run * (0.55 + 0.9 * call)) + ball * 1.6;
	vec3 c = mix(a, cl, 0.45);
	float face = clamp(dot(n, v), 0.0, 1.0);
	vec3 glass = mix(vec3(0.05), a * 0.16, 0.6) * (0.4 + env.x) + vec3(0.8, 0.85, 0.9) * pow(1.0 - face, 4.0) * 0.25;
	ALBEDO = expose(glass + (c * (0.55 + 1.1 * face) + 0.35 * face) * lit * 1.5);
}
