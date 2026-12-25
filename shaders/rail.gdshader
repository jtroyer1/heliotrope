shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Walls, guides, wires, posts. UV.x runs across the profile, UV2.x marks edges that glow.
uniform vec3 tint = vec3(0.10);
uniform float use_line = 0.35;
uniform float edge_glow = 0.6;
uniform float gloss = 1.0;
uniform float coil = 0.0;        // a spring: how long it is just now. UV2.y says how far along it each turn sits
varying vec3 wp;
varying vec3 wn;
void vertex() {
	VERTEX.y += UV2.y * coil;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 ca = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cb = mix(p_base0.rgb, p_base1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 alb = mix(tint + cb * 0.5, cl, use_line);
	vec3 c = surf(wp, normalize(wn), v, alb, gloss);
	// seen edge-on, a sliver of wall is sampled past its own ends: keep it honest
	float e = clamp(UV2.x, 0.0, 1.0);
	c += mix(ca, cl, 0.3) * e * edge_glow * (0.35 + 0.35 * pulse.x + env.x * 0.5) + e * lamps_at(p) * 0.35 * edge_glow;
	ALBEDO = expose(c);
}
