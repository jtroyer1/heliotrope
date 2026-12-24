shader_type spatial;
render_mode unshaded, blend_mix, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// Made of the same stuff as the sky it is in. UV.x runs tail to nose.
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() {
	float u = UV.x;
	float k = pow(1.0 - clamp(u, 0.0, 1.0), 1.6);
	VERTEX.y += sin(TIME * 1.15 + u * 3.6) * 0.95 * k + sin(TIME * 0.6) * 0.1;
	if (abs(u - 0.72) < 0.001) { VERTEX.y += sin(TIME * 1.15 + 1.0) * 0.28 * max(abs(VERTEX.z) - 1.2, 0.0); }
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 a = p_a0.rgb;
	vec3 b = p_b0.rgb;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float f = pow(1.0 - abs(dot(n, v)), 1.8);
	vec3 c = mix(p_deep0.rgb * 0.9, p_base0.rgb * 1.6, 0.4);
	c += b * f * 1.0 + a * f * f * 0.6;
	// a sky inside it
	vec2 q = lp.xz * 1.6;
	vec2 i = floor(q * 2.2);
	vec2 g = fract(q * 2.2) - 0.5 - (vec2(hash12(i), hash12(i + 7.0)) - 0.5) * 0.6;
	float h = hash12(i + 3.0);
	float st = step(0.55, h) * smoothstep(0.16 * h, 0.0, length(g)) * (0.5 + 0.5 * sin(TIME * (1.0 + h * 2.0) + h * 40.0));
	c += vec3(1.0, 0.95, 1.0) * st * 1.2;
	// a line of light along its back
	c += b * exp(-abs(lp.z) * 7.0) * step(0.0, n.y) * (0.25 + 0.25 * sin(TIME * 1.15 + lp.x * 0.9)) * 1.2;
	ALBEDO = expose(c);
	ALPHA = clamp(0.62 + f * 0.4, 0.0, 1.0);
}
