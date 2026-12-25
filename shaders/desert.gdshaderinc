#include "common.gdshaderinc"
// The desert has a day of its own: white at noon, red in the evening, and at night
// exactly as light as somebody is holding a lamp.
uniform float late = 0.0;          // 0 noon .. 0.46 the sun is going .. 0.8 it has gone
uniform float bored = 0.0;         // the colour goes out of things, and the wind gets up
uniform vec4 lamp[8];              // where somebody is holding one, and how bright

vec3 at_hour(vec3 noon, vec3 dusk, vec3 night) {
	return mix(mix(noon, dusk, smoothstep(0.0, 0.46, late)), night, smoothstep(0.46, 0.80, late));
}
vec3 sun_way() {
	vec3 d = mix(vec3(0.42, 0.80, 0.30), vec3(0.94, 0.24, -0.20), smoothstep(0.0, 0.46, late));
	return normalize(mix(d, vec3(-0.45, 0.62, -0.42), smoothstep(0.50, 0.72, late)));
}
vec3 sun_light() { return at_hour(vec3(1.32, 1.12, 0.80), vec3(1.75, 0.66, 0.24), vec3(0.14, 0.19, 0.42)); }
vec3 sun_shade() { return at_hour(vec3(0.40, 0.33, 0.32), vec3(0.34, 0.17, 0.36), vec3(0.040, 0.050, 0.140)); }

// what eight small lamps do to a place this size
vec3 lamplight(vec3 p, vec3 n) {
	float s = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 d = lamp[i].xyz - p;
		float r2 = dot(d, d);
		s += lamp[i].w * (0.30 + 0.70 * clamp(dot(n, d) * inversesqrt(r2), 0.0, 1.0)) / (0.55 + r2);
	}
	return vec3(1.0, 0.56, 0.20) * s * mix(0.5, 3.4, smoothstep(0.30, 0.80, late));
}

vec3 weary(vec3 c) {
	float y = dot(c, vec3(0.30, 0.58, 0.12));
	return mix(c, vec3(1.0, 0.93, 0.82) * y * 0.92, bored * 0.80);
}
