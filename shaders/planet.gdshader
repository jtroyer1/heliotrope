shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// A world. Its map is one square of a sheet (tools/make_sky.py) wrapped round a ball,
// with day on one side of it and air round the edge.
uniform sampler2D map : filter_linear_mipmap, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform float start = 0.0;
uniform float rate = 0.02;                 // turns a second. One of them goes the other way, and one lies on its side
uniform vec3 air : source_color = vec3(0.4, 0.6, 1.0);
uniform float thick = 0.3;
uniform float earth = 0.0;                 // this one has weather, and somebody is at home
uniform float ringed = 0.0;
uniform float gain = 1.0;
uniform float lit = 0.0;
uniform vec3 sun = vec3(0.50, 0.70, 0.50);
varying vec3 on;
varying vec3 wn;
varying vec3 wp;
varying vec3 axis;
varying vec3 mid;

const float TAU_ = 6.28318530718;

void vertex() {
	on = NORMAL;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	axis = normalize(MODEL_MATRIX[1].xyz);
	mid = MODEL_MATRIX[3].xyz;
}

vec3 chart(vec3 n, float s, vec2 c, float lod) {
	vec2 q = vec2(fract(atan(-n.z, n.x) / TAU_ + s), 0.5 - asin(clamp(n.y, -1.0, 1.0)) / 3.14159265);
	vec2 m = vec2(exp2(lod) * 0.5) / vec2(512.0, 256.0);
	return textureLod(map, (c + clamp(q, m, 1.0 - m)) / vec2(4.0, 3.0), lod).rgb;
}

void fragment() {
	vec3 o = normalize(on);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 l = normalize(sun);
	float lod = clamp(log2(max(length(fwidth(on)) * 81.0, 1.0)), 0.0, 6.0);
	float s = start + TIME * rate;
	vec3 c = chart(o, s, cell, lod);
	c *= c * 0.35 + 0.72;
	float nl = dot(n, l);
	float nv = clamp(dot(n, v), 0.0, 1.0);
	float day = smoothstep(-0.12, 0.55, nl);
	vec3 r = reflect(-l, n);
	if (earth > 0.5) {
		float sea = smoothstep(0.05, 0.30, c.b - c.r);
		c += vec3(1.0, 0.92, 0.75) * pow(max(dot(r, v), 0.0), 26.0) * sea * 1.6;
		float w = chart(o, s + TIME * 0.004, vec2(2.0, 2.0), lod).r;
		c = mix(c, vec3(1.02, 1.03, 1.08), w * 0.92);
		c = c * (0.03 + 1.45 * day) + chart(o, s, vec2(3.0, 2.0), lod) * (1.0 - smoothstep(-0.05, 0.25, nl)) * (1.0 - w) * 2.2;
	} else {
		c = c * (0.035 + 1.45 * day);
	}
	if (ringed > 0.5) {
		// the ring's shadow, thrown across it like a belt
		float R = length(wp - mid);
		float k = -dot(wp - mid, axis) / dot(l, axis);
		float q = length(wp - mid + l * k) / R;
		c *= 1.0 - 0.62 * step(0.0, k) * smoothstep(1.25, 1.35, q) * smoothstep(2.32, 2.25, q);
	}
	float f = pow(1.0 - nv, 3.2);
	c += air * thick * (f * (0.10 + 1.7 * day) + 0.12 * day);
	// the galaxy, on the side the sun does not reach
	c += mix(p_b1.rgb, p_a1.rgb, 0.35) * pow(1.0 - nv, 2.4) * (1.0 - day) * 0.30;
	c += air * lit * (0.25 + f * 1.6);
	ALBEDO = expose(c * gain);
}
