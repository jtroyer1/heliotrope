shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// A column of light that stands where the machine would like you to shoot.
uniform float power = 0.0;
uniform float seed = 0.0;
uniform float fake = 0.0;     // it never quite reaches the wood, and it will not hold still
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float soft = pow(abs(dot(normalize(vec3(wn.x, 0.0, wn.z)), normalize(vec3(v.x, 0.0, v.z)))), 2.6);
	float h = UV.y;
	float w = wiped(tbl(wp));
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	float rise = pow(fract(h * 1.6 - TIME * 0.9 + seed), 5.0) * 0.55;
	float dust = 0.75 + 0.5 * vnoise(vec2(UV.x * 26.0 + seed * 7.0, h * 5.0 - TIME * 0.7));
	float f = (pow(1.0 - h, 1.7) * 0.75 + rise * (1.0 - h) + exp(-h * 16.0) * 0.8) * soft * dust * power;
	if (fake > 0.0) {
		float cut = vnoise(vec2(floor(h * 17.0) * 1.7 + seed * 40.0, floor(TIME * 7.0)));
		f *= mix(1.0, smoothstep(0.10, 0.34, h) * (0.35 + 0.95 * step(0.36, cut)), fake);
	}
	ALBEDO = vec3(1.0) - exp(-mix(a, vec3(1.0), 0.22) * f * 0.95);
}
