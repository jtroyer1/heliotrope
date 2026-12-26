shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// A lump of dirty ice with a very long opinion of itself. The tail lies along the thing's
// own x and always shows you its broad side.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 gas : source_color = vec3(0.35, 0.75, 1.0);
uniform vec3 dust : source_color = vec3(1.0, 0.82, 0.55);
uniform float size = 9.0;                  // how long, if the head is 1
uniform float power = 1.0;
varying vec2 q;                            // along, across, in heads
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 x = MODEL_MATRIX[0].xyz;
	vec3 eye = normalize(CAMERA_POSITION_WORLD - c);
	vec3 y = normalize(cross(eye, x)) * length(x);
	q = vec2(mix(-2.6, size, VERTEX.x + 0.5), VERTEX.y * 2.0 * 3.4);
	vec3 w = c + x * q.x + y * q.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float r = length(q);
	float u = clamp(q.x / size, 0.0, 1.0);
	float ahead = smoothstep(-0.9, 0.5, q.x);
	float w = 0.42 + 1.5 * u;
	float flick = texture(noise_tex, vec2(q.x * 0.045 - TIME * 0.35, q.y * 0.10 / w)).r;
	float knots = texture(noise_tex, vec2(q.x * 0.021 - TIME * 0.22, 0.3 + q.y * 0.21 / w)).g;
	// the blue one is gas and goes straight. The other one is dust, and is in no hurry
	float y1 = q.y / (0.30 + 0.55 * u);
	float g1 = exp(-y1 * y1) * exp(-u * 2.6) * ahead * (0.35 + 1.2 * knots);
	float y2 = (q.y - 2.1 * u * u) / (w * 0.85);
	float g2 = exp(-y2 * y2) * pow(1.0 - u, 1.7) * ahead * (0.45 + 0.9 * flick);
	float head = exp(-r * r * 2.6) * 2.6 + exp(-r * 1.55) * 0.75;
	float edge = smoothstep(3.4, 2.4, abs(q.y)) * smoothstep(-2.6, -1.8, q.x) * smoothstep(1.0, 0.85, u);
	vec3 c = gas * g1 * 1.5 + dust * g2 * 0.85 + mix(gas, vec3(1.0), 0.65) * head;
	ALBEDO = vec3(1.0) - exp(-c * power * edge);
}
