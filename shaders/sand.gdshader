shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "desert.gdshaderinc"
// Sand. The wind has combed it, and combs it again whenever there is nothing better to do.
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	vec2 q = wp.xz;
	float broad = vnoise(q * 0.31 + 3.0);
	float mid = vnoise(q * 1.05 + 11.0);
	// ripples run across the wind, wander, and give up where it is steep
	float ph = q.x * 2.1 + q.y * 6.3 + broad * 9.0 + mid * 2.4;
	float fine = clamp(1.0 - fwidth(ph) * 0.42, 0.0, 1.0);
	float flat_ = smoothstep(0.45, 0.88, n.y);
	float r = cos(ph) + 0.35 * cos(ph * 2.0 + 0.8);
	n = normalize(n + vec3(0.316, 0.0, 0.949) * r * 0.20 * fine * flat_);
	float l = dot(n, sun_way());
	float day = smoothstep(-0.10, 0.85, l);
	vec3 alb = mix(vec3(1.00, 0.76, 0.47), vec3(0.93, 0.61, 0.34), broad * 0.8 + 0.2 * mid);
	alb *= 0.93 + 0.14 * hash12(floor(q * 34.0));
	vec3 c = alb * (sun_shade() * (0.72 + 0.28 * n.y) + sun_light() * day);
	c += alb * lamplight(wp, n);
	// what spills over the edge of the table
	vec2 t = tbl(wp);
	vec2 e = vec2(clamp(t.x, -6.6, 6.3), clamp(t.y, 0.5, 24.0));
	c += alb * lamps_at(e) * exp(-distance(t, e) * 0.85) * mix(0.25, 1.1, smoothstep(0.3, 0.8, late));
	// quartz
	vec2 g = q * 15.0;
	vec2 id = floor(g);
	float h = hash12(id + 5.0);
	float tw = pow(0.5 + 0.5 * sin(TIME * (0.7 + h * 1.5) + h * 91.0), 14.0);
	c += (sun_light() * 0.7 + 0.12) * step(0.972, h) * smoothstep(0.34, 0.05, length(fract(g) - 0.5)) * tw * fine * 1.6;
	// and some of it is always on its way somewhere else
	float blow = vnoise(vec2(q.x * 0.55 - TIME * 3.4, q.y * 2.6 + 0.6 * sin(TIME * 0.8 + q.x * 0.3)));
	blow *= vnoise(vec2(q.x * 0.21 - TIME * 1.5, q.y * 0.8));
	c = mix(c, alb * (sun_shade() * 0.9 + sun_light() * 0.80), smoothstep(0.26, 0.62, blow) * (0.10 + 0.62 * bored));
	c = weary(c);
	// far down the outside there is only distance
	c = mix(c, at_hour(vec3(1.10, 0.78, 0.46), vec3(0.60, 0.22, 0.30), vec3(0.035, 0.04, 0.12)), smoothstep(-4.0, -11.0, wp.y) * 0.8);
	ALBEDO = expose(c);
}
