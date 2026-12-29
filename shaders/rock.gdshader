shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// What was left over when the planets were made. The shape is in the mesh (src/cosmos.gd); the
// stone, the dust in the hollows and the small craters are here.
uniform vec3 sun = vec3(0.50, 0.70, 0.50);
varying vec3 at;
varying vec3 wp;
varying vec3 wn;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

void vertex() {
	at = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	ax = normalize(MODEL_MATRIX[0].xyz);
	ay = normalize(MODEL_MATRIX[1].xyz);
	az = normalize(MODEL_MATRIX[2].xyz);
}

float h3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float n3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// how high the ground is: rubble, and in every cell of a grid one small crater
float ground(vec3 p) {
	float h = 0.55 * n3(p * 5.0) + 0.30 * n3(p * 11.0) + 0.16 * n3(p * 23.0);
	vec3 q = p * 2.6;
	vec3 i = floor(q);
	float d = length(q - i - 0.3 - 0.4 * vec3(h3(i), h3(i + 7.0), h3(i + 13.0))) / (0.18 + 0.24 * h3(i + 3.0));
	return h - 0.85 * (1.0 - smoothstep(0.35, 0.95, d)) + 0.28 * smoothstep(0.7, 1.0, d) * (1.0 - smoothstep(1.0, 1.35, d));
}

void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 l = normalize(sun);
	// far away there is nothing to see of all this
	float near = 1.0 - smoothstep(0.03, 0.14, length(fwidth(at)));
	float h = ground(at);
	const float EPS_ = 0.02;
	vec3 slope = vec3(ground(at + vec3(EPS_, 0, 0)), ground(at + vec3(0, EPS_, 0)), ground(at + vec3(0, 0, EPS_))) - h;
	vec3 n = normalize(normalize(wn) - (ax * slope.x + ay * slope.y + az * slope.z) / EPS_ * 0.11 * near);
	float day = smoothstep(-0.10, 0.85, dot(n, l));
	vec3 stone = mix(vec3(0.20, 0.165, 0.15), vec3(0.52, 0.45, 0.40), smoothstep(0.05, 0.95, h * near + 0.45 * (1.0 - near)));
	stone = mix(stone, vec3(0.46, 0.30, 0.21), 0.45 * n3(at * 2.2 + 4.0));
	float rim = pow(1.0 - clamp(dot(normalize(wn), v), 0.0, 1.0), 2.6) * (0.5 + 0.5 * clamp(dot(n, normalize(wn)), 0.0, 1.0));
	vec3 c = stone * (0.10 + 1.70 * day);
	// and the galaxy, on the side the sun does not reach
	c += mix(p_b1.rgb, p_a1.rgb, 0.4) * (0.10 * stone + 0.42 * rim) * (1.0 - 0.8 * day);
	ALBEDO = expose(c);
}
