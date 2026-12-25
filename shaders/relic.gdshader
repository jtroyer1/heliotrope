shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "desert.gdshaderinc"
// Everything that stands on the sand: people, palms, and what a king had made for himself.
// The vertex colour is the paint. `metal` is gold, and `gone` is how much of it was sand all along.
uniform float metal = 0.0;
uniform float gone = 0.0;
uniform float tall = 2.6;
uniform float lit = 0.0;
uniform float sway = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	VERTEX.x += sway * sin(TIME * 1.1 + MODEL_MATRIX[3].x * 3.0 + MODEL_MATRIX[3].z) * VERTEX.y * 0.03 * (1.0 + 2.5 * bored);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	if (dot(n, v) < 0.0) { n = -n; }
	vec3 alb = COLOR.rgb;
	float dust = 0.0;
	if (gone > 0.0) {
		float k = 0.60 * vnoise(lp.xz * 3.1 + lp.y * 1.7) + 0.40 * vnoise(lp.zy * 9.0 + lp.x * 5.0);
		float line = tall * (1.12 - 1.30 * gone) + (k - 0.5) * tall * 0.34 - max(gone - 0.7, 0.0) * 22.0;
		if (lp.y > line) { discard; }
		dust = smoothstep(0.75, 0.0, line - lp.y);
		dust = max(dust, gone * 0.45);
	}
	float l = clamp(dot(n, sun_way()), 0.0, 1.0);
	float up = 0.5 + 0.5 * n.y;
	vec3 glow = lamplight(wp, n);
	vec3 c = alb * (sun_shade() * (0.60 + 0.55 * up) + sun_light() * l * 0.95 + glow);
	vec3 h = normalize(v + sun_way());
	c += sun_light() * pow(max(dot(n, h), 0.0), 34.0) * 0.16;
	if (metal > 0.0) {
		// gold has no colour of its own to speak of: it has the sky's, and the sand's, and yours
		vec3 r = reflect(-v, n);
		vec3 zen = at_hour(vec3(1.05, 0.88, 0.74), vec3(0.42, 0.20, 0.52), vec3(0.05, 0.07, 0.24));
		vec3 hor = at_hour(vec3(1.75, 1.45, 0.95), vec3(2.0, 0.72, 0.26), vec3(0.16, 0.13, 0.34));
		vec3 low = at_hour(vec3(0.78, 0.48, 0.24), vec3(0.42, 0.13, 0.20), vec3(0.03, 0.03, 0.09));
		vec3 e = mix(low, hor, smoothstep(-0.35, 0.02, r.y));
		e = mix(e, zen, smoothstep(0.04, 0.62, r.y));
		e += sun_light() * (pow(max(dot(r, sun_way()), 0.0), 60.0) * 5.0 + pow(max(dot(r, sun_way()), 0.0), 7.0) * 0.55);
		e += lamplight(wp + r * 0.8, r) * 1.4;
		float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
		vec3 au = mix(vec3(1.0, 0.66, 0.20), vec3(1.0, 0.86, 0.55), f);
		c = mix(c, e * au * 0.92 + alb * sun_shade() * 0.35, metal * COLOR.a);         // (what it stands on is only stone)
	}
	c += alb * lit;
	vec3 sand = vec3(0.96, 0.68, 0.38) * (sun_shade() * 0.9 + sun_light() * l + glow);
	c = mix(c, sand, dust);
	c = weary(c);
	ALBEDO = expose(c);
}
