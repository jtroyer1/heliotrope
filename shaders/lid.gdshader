shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// An eyelid. Closed, it is a drawing of sleep: one curve, a few lashes.
uniform float wake = 0.0;
uniform float shut = 1.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	bool back = dot(n, v) < 0.0;
	if (back) { n = -n; }
	// creases hang from the hinge the way cloth hangs from a shoulder
	float k = lp.z + 1.25 * lp.x * lp.x;
	float L0 = 0.40;
	float below = smoothstep(L0 - 0.01, L0 + 0.01, k) * shut;
	vec3 skin = mix(mix(cd * 1.25, b, 0.30 * smoothstep(-0.5, 0.4, k)), cd * 0.9, below);
	vec3 c = surf(wp, n, v, skin, 0.9);
	if (gilt.x > 0.0) { c = mix(c, gold(wp, n, v), gilded(wp) * 0.88) + molten(wp); }
	float fw = fwidth(k) * 1.2 + 0.001;
	float ln = 0.0;
	ln = max(ln, 1.0 - smoothstep(0.040, 0.040 + fw, abs(k - L0)));
	float x0 = lp.x * exp(-1.5 * max(k - L0, 0.0));
	float la = x0 / 0.128;
	float ci = clamp(round(la), -4.0, 4.0);
	float len = 0.34 - 0.006 * ci * ci;
	float tt = (k - L0) / len;
	float off = abs(la - ci) * 0.128;
	float wid = 0.026 * (1.0 - tt);
	float fx = fwidth(lp.x) * 1.2 + 0.001;
	float lash = (1.0 - smoothstep(wid, wid + fx, off)) * step(0.0, tt) * step(tt, 1.0);
	ln = max(ln, lash) * shut;
	ln = max(ln, 0.55 * (1.0 - smoothstep(0.010, 0.010 + fw, abs(k - 0.20))));
	ln = max(ln, 0.40 * (1.0 - smoothstep(0.009, 0.009 + fw, abs(k - 0.03))));
	ln = max(ln, 0.28 * (1.0 - smoothstep(0.008, 0.008 + fw, abs(k + 0.13))));
	float dream = 0.5 + 0.5 * sin(TIME * 1.3);
	c = mix(c, cl * (env.x * 0.9 + 0.10), ln * 0.7);
	c += cl * ln * (0.22 + 0.10 * dream + 0.35 * wake + 0.12 * pulse.x);
	c += b * exp(-abs(k - L0) * 6.0) * (0.05 + 0.05 * dream + 0.12 * wake) * shut;
	if (back) { c *= 0.35; }
	ALBEDO = expose(c);
}
