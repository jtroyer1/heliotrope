shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// Ice, mostly. A few metres thick, and two hundred thousand kilometres across.
uniform vec3 tint : source_color = vec3(0.92, 0.80, 0.60);
uniform float thin = 0.0;                  // the other one that has them hardly has them
uniform float gain = 1.0;
uniform vec3 sun = vec3(0.50, 0.70, 0.50);
varying vec3 at;
varying vec3 wp;
varying vec3 mid;
varying float R;
void vertex() {
	at = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mid = MODEL_MATRIX[3].xyz;
	R = length(MODEL_MATRIX[0].xyz);
}
float line(float x) { return hash12(vec2(floor(x), 7.0)); }
void fragment() {
	float r = length(at.xz);
	float u = (r - 1.24) / (2.27 - 1.24);
	if (u < 0.0 || u > 1.0) { discard; }
	float w = fwidth(u) * 40.0;
	float grain = mix(mix(line(u * 40.0), line(u * 40.0 + 1.0), fract(u * 40.0)), 0.5, clamp(w, 0.0, 1.0));
	float a = 0.35 * smoothstep(0.02, 0.10, u) + 0.60 * smoothstep(0.24, 0.30, u);
	a *= 1.0 - 0.92 * smoothstep(0.655, 0.670, u) * smoothstep(0.735, 0.720, u);        // Cassini saw this gap in 1675
	a *= 1.0 - 0.7 * smoothstep(0.715, 0.735, u) * 0.4;
	a *= 1.0 - 0.8 * smoothstep(0.925, 0.932, u) * smoothstep(0.950, 0.943, u);
	a *= smoothstep(1.0, 0.985, u) * (0.62 + 0.55 * grain);
	if (thin > 0.5) { a = 0.55 * smoothstep(0.030, 0.012, abs(u - 0.80)) + 0.16 * smoothstep(0.018, 0.006, abs(u - 0.62)) + 0.14 * smoothstep(0.018, 0.006, abs(u - 0.50)); }
	vec3 l = normalize(sun);
	// where the planet stands in the light
	vec3 d = (wp - mid) / R;
	float back = dot(d, l);
	float off = length(d - l * back);
	float dark = step(back, 0.0) * (1.0 - smoothstep(0.96, 1.04, off));
	vec3 c = tint * (0.55 + 0.75 * grain) * (1.25 - 1.18 * dark);
	ALBEDO = expose(c * gain);
	ALPHA = clamp(a * (1.0 - 0.25 * dark), 0.0, 0.97);
}
