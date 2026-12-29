shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
#include "mirror.gdshaderinc"
// The nose: a slide of polished steel, one ball wide, with a row of small lights let into
// it. UV.x: across, -1..1 is the floor and beyond that the walls. UV.y: how far along.
uniform float lit = 0.0;         // somebody is on it
uniform float call = 0.3;        // how much it would like somebody to be
uniform float front = 1000.0;    // it has grown as far as this
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	if (UV.y > front) { discard; }
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v) + 0.0001);
	// brushed along its length: the picture in it is drawn out sideways
	float brush = vnoise(vec2(UV.x * 46.0, UV.y * 1.5)) - 0.5;
	vec3 r = reflect(-v, normalize(n + vec3(brush * 0.05, 0.0, 0.0)));
	vec3 up = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 q = reflect(-v, normalize(n + vec3((float(i) - 1.5) * 0.075 + brush * 0.05, 0.0, 0.0)));
		up += room(q, sky, a, cl, turning(q));
	}
	up *= 0.25 * (0.75 + env.x * 0.6) * (0.92 + 0.16 * brush);
	vec3 dn = table_seen(p, wp.y, r, w, env, 0.9) * 1.7;
	vec3 c = mix(dn, up, smoothstep(-0.05, 0.05, r.y));
	c = balls_seen(c, wp, r);
	if (gilt.x > 0.0) { c = mix(c, in_gold(c), gilded(wp)) + molten(wp); }
	float x = abs(UV.x);
	c *= 1.0 - 0.45 * smoothstep(0.75, 1.0, x) * smoothstep(1.35, 1.0, x);          // the crease where the wall begins
	c += (sky * 0.10 + 0.03) * (0.5 + env.x) + lamps_at(p) * 0.05 * env.w * exp(-wp.y);
	// the lights, running up to the eye
	float s = UV.y / 0.30;
	vec2 cell = vec2(UV.x * 0.27, (fract(s) - 0.5) * 0.30);
	cell.y -= (0.09 - abs(cell.x)) * 0.55 - 0.02;
	float chev = max(abs(cell.x) - 0.105, abs(cell.y) - 0.026);
	float fw = fwidth(cell.x) + fwidth(cell.y);
	float on = pow(0.5 + 0.5 * cos((floor(s) * 0.85 - TIME * 6.5)), 6.0);
	float m = smoothstep(fw, -fw * 0.5, chev);
	c = mix(c, a * (0.20 + call * (0.35 + 2.6 * on) + lit * 3.0) + 0.02, m);
	c += a * exp(-max(chev, 0.0) * 26.0) * (call * on * 0.55 + lit * 0.7) * (1.0 - m);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.8;
	c += (a + 0.4) * exp(-max(front - UV.y, 0.0) * 9.0) * 1.6;
	ALBEDO = expose(c);
}
