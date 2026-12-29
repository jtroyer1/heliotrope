shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// What is round the flower when the rings are up: very small ice, in grooves like those of a
// record, and light where the ball has just been. UV.x goes once round, UV.y from the inside out.
uniform float up = 0.0;
uniform float charge = 0.0;
uniform float trail = 0.0;
uniform float ball = 0.0;
uniform float way = 1.0;
uniform float burst = 0.0;
uniform vec3 light = vec3(1.0);

float speck(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float r = mix(2.985, 3.755, UV.y);
	float a = UV.x;
	vec3 c1 = pow(light, vec3(2.2));
	float behind = fract((ball - a) * way);
	float close = min(behind, 1.0 - behind);
	float fw = fwidth(UV.y) * 0.77;
	// two bands of it, and nothing between them but the track
	float in_ = smoothstep(2.985, 2.985 + fw + 0.01, r) * smoothstep(3.140, 3.125 - fw, r);
	float out_ = smoothstep(3.625, 3.640 + fw, r) * smoothstep(3.755, 3.755 - fw - 0.01, r);
	float groove = 0.62 + 0.38 * sin(r * 240.0) * smoothstep(0.020, 0.006, fw);
	float glitter = pow(speck(vec2(a * 900.0, r * 42.0) + vec2(floor(TIME * 7.0), 0.0)), 24.0);
	float near = exp(-close * 13.0);
	float band = (in_ + out_) * groove;
	float ice = band * up * (0.30 + 0.70 * near * trail + 0.5 * burst);
	vec3 c = mix(c1, vec3(1.0), 0.45) * (0.55 + 1.6 * near * trail + 1.2 * burst) + vec3(3.0) * glitter * band;
	float alpha = ice;
	// where it has been
	float track = exp(-pow((r - 3.39) / 0.105, 2.0));
	float tail = exp(-behind * 5.2) * smoothstep(0.0, 0.012, behind) * trail * track;
	c = mix(c, mix(c1, vec3(1.0, 0.98, 0.92), exp(-behind * 16.0)) * 1.9, clamp(tail / max(alpha + tail, 0.001), 0.0, 1.0));
	alpha = max(alpha, tail * 0.92);
	// waiting for somebody: a little light goes round on both rails
	float rail = exp(-pow((abs(r - 3.39) - 0.185) / 0.050, 2.0));
	float run = pow(fract(a * 3.0 - TIME * 0.42), 5.0);
	float wait = rail * charge * (0.16 + 0.84 * run);
	c = mix(c, mix(c1, vec3(1.0), 0.35) * 1.5, clamp(wait / max(alpha + wait, 0.001), 0.0, 1.0));
	alpha = max(alpha, wait * 0.85);
	ALBEDO = expose(c);
	ALPHA = clamp(alpha, 0.0, 1.0);
}
