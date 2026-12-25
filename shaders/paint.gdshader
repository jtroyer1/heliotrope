shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// Ordinary things in their ordinary colours: palm trees, bread, people, hands.
// The vertex colour is the paint itself. UV2.x glows.
uniform float gloss = 0.3;
uniform float lit = 0.0;
uniform float duo = 0.0;         // lit from both sides, by two lamps that disagree
uniform float sway = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	VERTEX.x += sway * sin(TIME * 1.3 + MODEL_MATRIX[3].x * 3.0 + MODEL_MATRIX[3].z) * VERTEX.y * 0.04;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	if (dot(n, v) < 0.0) { n = -n; }
	float w = wiped(tbl(wp));
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 alb = COLOR.rgb;
	float sun = clamp(dot(n, normalize(vec3(-0.62, 0.55, 0.56))), 0.0, 1.0);
	float up = 0.5 + 0.5 * n.y;
	vec3 c = alb * ((sky * 0.55 + 0.12) * (0.55 + 0.45 * up) + vec3(1.0, 0.88, 0.70) * sun * 0.95) * (0.25 + 0.75 * env.x);
	if (duo > 0.0) {
		float l = clamp(dot(n, normalize(vec3(-0.95, 0.25, 0.25))), 0.0, 1.0);
		float r = clamp(dot(n, normalize(vec3(0.95, 0.10, 0.20))), 0.0, 1.0);
		vec3 d = alb * (0.05 + a * pow(l, 1.3) * 1.15 + b * pow(r, 1.3) * 1.35);
		c = mix(c, d, duo);
	}
	vec3 h = normalize(v + normalize(vec3(-0.45, 0.75, 0.5)));
	c += (alb * 0.4 + 0.6) * pow(max(dot(n, h), 0.0), 40.0) * gloss * (0.3 + env.x);
	c += alb * lit;
	c += mix(alb, vec3(1.0, 0.8, 0.45), 0.5) * clamp(UV2.x, 0.0, 1.0) * 0.8;
	ALBEDO = expose(c);
}
