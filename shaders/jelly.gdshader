shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// Soft bodies made of light. UV.y runs from rim to crown; tentacles use UV2.y.
uniform float lit = 0.3;
uniform float seed = 0.0;
uniform float use_b = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	float t = TIME * 1.9 + seed * 6.0;
	float hang = UV2.y;
	VERTEX.xz *= 1.0 + 0.10 * sin(t - UV.y * 1.6) * (1.0 - UV.y) * (1.0 - hang);
	VERTEX.x += sin(t * 0.8 + VERTEX.y * 5.0 + seed * 3.0) * 0.12 * hang * hang;
	VERTEX.z += cos(t * 0.7 + VERTEX.y * 4.0 + seed) * 0.12 * hang * hang;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(mix(p_a0.rgb, p_b0.rgb, use_b), mix(p_a1.rgb, p_b1.rgb, use_b), w);
	vec3 b = mix(mix(p_b0.rgb, p_a0.rgb, use_b), mix(p_b1.rgb, p_a1.rgb, use_b), w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float f = pow(1.0 - abs(dot(normalize(wn), v)), 1.7);
	float veins = smoothstep(0.55, 0.95, sin(UV.x * 6.2831853 * 8.0) * 0.5 + 0.5) * (1.0 - UV.y);
	float spots = smoothstep(0.62, 0.8, vnoise(vec2(UV.x * 18.0, UV.y * 7.0) + seed * 10.0));
	vec3 c = a * (0.25 + f * 1.3 + lit * 0.9) + b * (veins * 0.6 + spots * 0.35) * (0.4 + lit) + a * UV2.y * 0.6;
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.6;
	ALBEDO = expose(c);
	ALPHA = clamp(0.10 + f * 0.75 + veins * 0.25 + spots * 0.12 + lit * 0.25 + UV2.y * 0.35 * (1.0 - UV2.y * 0.6), 0.0, 0.95);
}
