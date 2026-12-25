shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// Glazed brick with one word on it, the way they did it in Babylon: colour fired
// into the clay, and the writing standing a little proud of it.
uniform sampler2D we_tex : filter_linear_mipmap, repeat_disable;
uniform float cell = 0.0;
uniform float side = 0.0;        // the left speaks in blue, the right in clay
uniform float lit = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float word(vec2 uv) {
	vec2 at = vec2(mod(cell, 4.0), floor(cell / 4.0));
	return texture(we_tex, (at + clamp(uv, 0.004, 0.996)) / vec2(4.0, 9.0)).r;
}
void fragment() {
	vec3 blue = vec3(0.012, 0.115, 0.42);
	vec3 clay = vec3(0.62, 0.15, 0.035);
	vec3 glaze = mix(blue, clay, side);
	float front = COLOR.r;
	vec2 uv = UV;
	float g = word(uv) * front;
	vec2 e = vec2(0.010, 0.022);
	// its edges catch the light
	float up = (word(uv + vec2(0.0, e.y)) - word(uv - vec2(e.x, e.y))) * front;
	float cr = 0.80 + 0.35 * vnoise(uv * vec2(46.0, 20.0) + cell * 9.0) * front;
	vec2 b = min(uv, 1.0 - uv) * vec2(2.25, 1.0);
	float rim = front * smoothstep(0.075, 0.060, abs(min(b.x, b.y) - 0.085));
	vec3 alb = glaze * cr;
	alb = mix(alb, vec3(0.95, 0.62, 0.14), rim * 0.85);
	alb = mix(alb, vec3(1.0, 0.93, 0.74), smoothstep(0.35, 0.65, g));
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	if (dot(n, v) < 0.0) { n = -n; }
	float day = 0.72 + 0.28 * clamp(dot(n, normalize(vec3(-0.35, 0.8, 0.55))), 0.0, 1.0);
	vec3 c = alb * day * 1.15;
	c += up * vec3(0.55, 0.48, 0.34);
	vec3 r = reflect(-v, n);
	c += pow(max(dot(r, normalize(vec3(-0.25, 0.75, 0.6))), 0.0), 18.0) * 0.55;
	c += vec3(1.0, 0.80, 0.40) * lit * (0.10 + 0.9 * smoothstep(0.35, 0.65, g)) * 0.55;
	ALBEDO = expose(c);
}
