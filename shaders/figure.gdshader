shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Somebody who was modelled (tools/parts). COLOR = what colour that bit of him is, and how much
// light gets into it; UV = how glossy it is, and whether it is metal; UV2 = where on the mask it
// is, if it is on the mask (tools/worlds/mask.py knows the same face).
uniform float spot = 0.8;        // there is a follow spot on him, of course
uniform float flash = 0.0;       // he has just been hit
uniform float glow = 0.0;        // or it is a lamp
uniform float gild = 0.92;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
// eyes pressed shut with delight, and a mouth with nothing in it
float holes(vec2 q) {
	float ex = (abs(q.x) - 0.385) / 0.215;
	float k = clamp(1.0 - ex * ex, 0.0, 1.0);
	float eye = abs(q.y - 0.130 - 0.105 * (1.0 - ex * ex)) - 0.046 * pow(k, 0.55) + step(1.0, abs(ex));
	float mx = q.x / (0.60 - 0.05 * smoothstep(-0.4, -0.7, q.y));
	float top = -0.445 + 0.185 * mx * mx;
	float low = top - 0.385 * pow(clamp(1.0 - pow(abs(mx), 2.1), 0.0, 1.0), 0.62);
	float mouth = max(q.y - top, low - q.y) + 0.022 + step(1.0, abs(mx));
	return min(eye, mouth);
}

void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 cb = mix(p_base0.rgb, p_base1.rgb, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	vec3 alb = COLOR.rgb;
	float ao = COLOR.a * COLOR.a;
	float gloss = UV.x;
	if (UV2.x > -5.0) {
		float h = holes(UV2);
		float e = max(length(vec2(dFdx(UV2.x), dFdy(UV2.x))) + length(vec2(dFdx(UV2.y), dFdy(UV2.y))), 0.004) * 0.7;
		vec2 b = vec2(abs(UV2.x) - 0.60, UV2.y + 0.14) / vec2(0.15, 0.14);
		alb = mix(alb, vec3(0.90, 0.20, 0.18), 0.85 * exp(-dot(b, b)));
		alb = mix(alb, vec3(0.62, 0.06, 0.07), smoothstep(0.050 + e, 0.018, h) * step(UV2.y, 0.0) * 0.75);
		float in_ = smoothstep(e, -e, h);
		alb = mix(alb, vec3(0.012, 0.003, 0.006), in_);
		gloss *= 1.0 - in_;
		ao = mix(max(ao, 0.45), ao, 0.5);
	}
	float lean = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	vec3 warm = vec3(1.0, 0.93, 0.82);
	vec3 key = normalize(vec3(0.30, 0.72, 0.62));
	float lit = max(dot(n, key) * 0.85 + 0.15, 0.0);
	vec3 c;
	if (UV.y > 0.5) {
		vec3 up = sky_env(r, sky, a) * (0.30 + env.x);
		vec3 dn = mix(cb, cd, 0.6) * env.x * 0.6 + lamps_at(p + vec2(r.x, -r.z) * clamp((wp.y + 0.12) / max(-r.y, 0.2), 0.0, 2.5)) * 0.8 * env.w;
		c = mix(dn, up, smoothstep(-0.15, 0.10, r.y)) * alb * 1.25;
		c += alb * warm * spot * (0.10 * lit + 1.3 * pow(max(dot(r, key), 0.0), 26.0));
		c *= mix(ao, 1.0, 0.35);
	} else {
		c = surf(wp, n, v, alb, gloss) * mix(ao, 1.0, 0.15);
		c += alb * warm * spot * lit * 0.62 * ao;
		// cloth has a nap that catches the light at its edge; glaze has a window in it
		c += (alb * 2.0 + cd * 0.5 + a * 0.05) * pow(lean, 3.0) * step(gloss, 0.5) * step(UV2.x, -5.0) * 0.35 * (0.3 + env.x) * ao;
		c += warm * spot * step(0.5, gloss) * min(gloss, 2.3) * 0.30 * smoothstep(0.955, 0.985, dot(r, key)) * ao;
	}
	if (gilt.x > 0.0) { c = mix(c, gold(wp, n, v) * mix(ao, 1.0, 0.35), gilded(wp) * gild) + molten(wp); }
	c += (alb + a * 0.6) * flash * (0.35 + lean);
	c += alb * glow;
	ALBEDO = expose(c);
}
