shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// So heavy that light goes round it. What looks like a hat and a beard is the far side of
// the same flat ring, seen over the top and from underneath.
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float size = 4.6;
uniform float power = 1.0;
varying vec2 q;
void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float s = length(MODEL_MATRIX[0].xyz) * size;
	q = VERTEX.xy * 2.0 * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(c, 1.0) + vec4(VERTEX.xy * 2.0 * s, 0.0, 0.0));
}
vec3 fire(float r, float a, float k) {
	float t = TIME * 0.5 / (r * 0.6);
	float n = texture(noise_tex, vec2(r * 0.42, a * 0.318 + t * 0.35)).r * 0.65 + texture(noise_tex, vec2(r * 1.15, a * 0.636 + t * 0.6)).g * 0.45;
	float hot = smoothstep(4.5, 1.4, r);
	vec3 c = mix(mix(vec3(0.55, 0.04, 0.20), p_a1.rgb, 0.35), mix(vec3(1.0, 0.74, 0.40), vec3(1.0), 0.25 * hot), hot * hot);
	return c * (0.25 + 1.55 * n * n) * k * (0.5 + 1.9 * hot);
}
void fragment() {
	float tip = 0.30;
	vec2 p = vec2(q.x * cos(tip) + q.y * sin(tip), -q.x * sin(tip) + q.y * cos(tip));
	float r = length(p);
	// one side of it is coming towards you, and that side is brighter
	float dop = 1.0 + 0.55 * clamp(-p.x / 2.6, -1.0, 1.0);
	vec3 c = vec3(0.0);
	// lifted over the top and under the bottom
	float top = p.y > 0.0 ? 1.0 : 0.55;
	float rr = 1.62 + (r - 1.62) * 2.0;
	c += fire(rr, atan(p.y, p.x), smoothstep(1.46, 1.66, r) * smoothstep(2.75, 1.70, r) * top) * dop;
	c += vec3(1.0, 0.88, 0.72) * exp(-pow((r - 1.47) / 0.045, 2.0)) * 1.7 * dop;
	float hole = 1.0 - smoothstep(1.38, 1.46, r);
	c *= 1.0 - hole;
	// and straight across the front
	vec2 d = vec2(p.x, p.y / 0.145);
	float rd = length(d);
	float front = smoothstep(1.55, 1.85, rd) * smoothstep(4.4, 3.0, rd) * (p.y < 0.03 ? 1.0 : 1.0 - smoothstep(1.40, 1.55, r) * 0.0 - hole);
	c += fire(rd, atan(d.y, d.x), front) * dop * 1.15;
	float far_ = smoothstep(size, size * 0.72, length(q));
	float m = max(c.r, max(c.g, c.b)) * power;
	float a = clamp(max(hole, 1.0 - exp(-m * 1.7)), 0.0, 1.0) * far_;
	ALBEDO = expose(c * power / max(a, 0.12)) ;
	ALPHA = a;
}
