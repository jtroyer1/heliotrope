shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// What stands round a sun: seen from anywhere it faces you. One unit is the sun itself.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.3);
uniform float size = 3.2;
uniform float power = 1.0;
uniform float rays = 0.6;
varying vec2 q;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	q = VERTEX.xy * 2.0 * size;
	vec4 v = VIEW_MATRIX * vec4(c, 1.0);
	float near = min(s / length(v.xyz), 0.8);
	s *= size / sqrt(1.0 - near * near);                 // close to, a ball hides more than its own width
	POSITION = PROJECTION_MATRIX * (v + vec4(VERTEX.xy * 2.0 * s, 0.0, 0.0));
}
void fragment() {
	float r = length(q);
	float e = max(r - 0.96, 0.0);
	float a = atan(q.y, q.x) / 6.28318530718;
	float n = texture(noise_tex, vec2(a * 3.0 + TIME * 0.006, 0.13 + TIME * 0.011)).r * 0.6 + texture(noise_tex, vec2(a * 7.0 - TIME * 0.010, 0.61)).g * 0.5;
	float streak = mix(1.0, pow(clamp(n * 1.55, 0.0, 1.6), 3.0), rays * smoothstep(0.0, 0.25, e));
	float g = (exp(-e * 9.0) * 0.75 + exp(-e * 2.6) * 0.50 * streak + 0.12 / (0.35 + e * e * 3.0)) * smoothstep(size, size * 0.45, r);
	vec3 c = tint * g * power;
	c += tint * tint * exp(-e * 7.0) * 0.6 * power;
	ALBEDO = vec3(1.0) - exp(-c * 1.2);
}
