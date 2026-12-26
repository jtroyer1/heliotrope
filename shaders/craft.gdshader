shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// Things somebody made and things nobody did: painted what they are painted, and lit by one far sun.
uniform float gloss = 0.6;
uniform float lit = 0.0;
uniform float gain = 1.0;
uniform vec3 sun = vec3(0.50, 0.70, 0.50);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v) + 0.0001);
	vec3 l = normalize(sun);
	float day = clamp(dot(n, l), 0.0, 1.0);
	vec3 r = reflect(-v, n);
	vec3 c = COLOR.rgb * (0.10 + 1.25 * day) + COLOR.rgb * mix(p_b1.rgb, p_a1.rgb, 0.5 + 0.5 * n.x) * 0.28;
	c += (COLOR.rgb * 0.7 + 0.3) * (pow(max(dot(r, l), 0.0), 18.0) * 0.9 + sky_env(r, p_sky1.rgb, p_a1.rgb) * 0.22) * gloss;
	c += COLOR.rgb * lit;
	ALBEDO = expose(c * gain);
}
