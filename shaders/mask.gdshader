shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// The face. UV.x carries the signed distance to its outline, so the engraving
// can echo the shape inward like growth rings.
uniform vec2 eye_l = vec2(-1.0, 14.35);
uniform vec2 eye_r = vec2(1.0, 14.35);
uniform float hole = 0.80;
uniform float wake = 0.0;
uniform float talk = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float d = UV.x;
	float de = min(distance(p, eye_l), distance(p, eye_r));
	if (d > 0.0 || de < hole) { discard; }
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cb = mix(p_base0.rgb, p_base1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	if (dot(n, v) < 0.0) { n = -n; }
	vec3 alb = mix(cd * 1.15, a, 0.10 + 0.12 * wake);
	vec3 c = surf(wp, n, v, alb, 1.1);
	float au = gilt.x > 0.0 ? gilded(wp) : 0.0;
	if (au > 0.0) { c = mix(c, gold(wp, n, v), au * 0.92) + molten(wp); }
	// growth rings from the outline, rays from the brow
	float k = -d;
	float fw = fwidth(k) * 1.2 + 0.001;
	float l1 = 1.0 - smoothstep(0.010, 0.010 + fw, abs(fract(k / 0.105 + 0.5) - 0.5) * 0.105);
	vec2 q = p - vec2(0.0, 15.05);
	float ang = atan(q.y, q.x);
	float rr = length(q);
	float seg = abs(fract(ang * 34.0 / 6.2831853) - 0.5) * 6.2831853 / 34.0 * rr;
	float l2 = (1.0 - smoothstep(0.012, 0.012 + fwidth(seg) * 1.2, seg)) * smoothstep(0.20, 0.34, rr) * smoothstep(0.02, 0.10, k - 0.0) * step(0.0, q.y + 0.35);
	float line = max(l1 * smoothstep(0.55, 0.0, k), l2 * smoothstep(0.25, 0.60, k + 0.12));
	float glow = 0.22 + 0.55 * wake + 0.9 * talk + 0.25 * pulse.x;
	c = mix(c, cl * (env.x * 0.8 + 0.12 + dot(lamps_at(p), vec3(0.3))), line * 0.55);
	c += cl * line * glow * (0.35 + 0.2 * env.y);
	// light spilling out of the eyes
	c += a * exp(-(de - hole) * 7.0) * (0.12 + wake * 0.9);
	ALBEDO = expose(c);
}
