shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// The surface of a sun. It boils: hot in the veins, cooler in the cells between them, and
// it is never the colour of anything that is only lit.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 hot : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 mid : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 cool : source_color = vec3(1.0, 0.5, 0.1);
uniform float grain = 0.6;
uniform float churn = 0.02;
uniform float power = 1.0;
uniform float swell = 0.0;                 // a very large one does not keep its shape
varying vec3 on;
varying vec3 wn;
varying vec3 wp;
void vertex() {
	on = NORMAL;
	float s = sin(NORMAL.x * 3.1 + TIME * 0.7) * sin(NORMAL.y * 2.7 - TIME * 0.5) * sin(NORMAL.z * 3.3 + TIME * 0.6);
	VERTEX += NORMAL * s * swell;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
vec4 boil(vec3 n, float g, float t) {
	vec3 w = n * n;
	return texture(noise_tex, n.yz * g + t) * w.x + texture(noise_tex, n.zx * g - t * 0.7) * w.y + texture(noise_tex, n.xy * g + vec2(t, -t)) * w.z;
}
void fragment() {
	vec3 n = normalize(on);
	float t = TIME * churn;
	vec4 a = boil(n, grain, t);
	vec4 b = boil(n.zxy, grain * 2.3, -t * 1.6);
	float nv = clamp(dot(normalize(wn), normalize(CAMERA_POSITION_WORLD - wp)), 0.0, 1.0);
	float vein = 1.0 - abs(a.g * 2.0 - 1.0);
	float fine = 1.0 - abs(b.g * 2.0 - 1.0);
	float heat = 0.10 + 0.42 * nv + (a.r - 0.5) * 0.9 + 0.34 * pow(vein, 5.0) + 0.26 * pow(fine, 4.0);
	vec3 c = mix(cool, mid, smoothstep(0.05, 0.62, heat));
	c = mix(c, hot, smoothstep(0.58, 1.05, heat));
	c = mix(c, vec3(1.0), smoothstep(1.02, 1.45, heat) * 0.7);
	c += mid * pow(1.0 - nv, 3.0) * 0.5;                                                // and the edge runs into its own light
	ALBEDO = min(c * power * 0.92, vec3(1.0));
}
