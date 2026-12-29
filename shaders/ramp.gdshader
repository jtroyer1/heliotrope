shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// A ramp: a trough of coloured plastic with arrows printed on its floor, so you can
// see that it goes up. UV.x: -1..1 across the floor, beyond that the walls. UV.y: how far along.
uniform float use_b = 0.0;
uniform float lit = 0.0;         // somebody is on it
uniform float call = 0.0;        // or it is being asked for
uniform float front = 1000.0;    // it has grown as far as this
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// a ball on the ramp stands on its own small shadow, and lights the plastic round it
vec2 rider(vec4 b) {
	vec3 d = wp - vec3(b.x, b.z, -b.y);
	float near = step(-20.0, b.y) * exp(-d.y * d.y * 9.0);
	return vec2(exp(-dot(d.xz, d.xz) * 16.0), exp(-dot(d.xz, d.xz) * 1.7)) * near;
}

void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(mix(p_a0.rgb, p_b0.rgb, use_b), mix(p_a1.rgb, p_b1.rgb, use_b), w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	float au = gilt.x > 0.0 ? gilded(wp) : 0.0;
	a = mix(a, vec3(1.0, 0.50, 0.06), au * 0.85);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	n *= sign(dot(n, v) + 0.0001);
	float f = pow(1.0 - abs(dot(n, v)), 2.2);
	float x = abs(UV.x);
	float wall = smoothstep(1.0, 1.02, x);
	// arrows, and light that runs up them
	float s = UV.y - (1.0 - x) * 0.30;
	float c0 = fract(s / 0.66);
	float aw = max(fwidth(s / 0.66), 0.001);
	float arrow = smoothstep(0.30 - aw, 0.30 + aw, c0) * smoothstep(0.62 + aw, 0.62 - aw, c0) * smoothstep(0.94, 0.86, x);
	float run = pow(0.5 + 0.5 * cos((s * 0.75 - TIME * 5.0)), 5.0);
	vec2 on = max(max(rider(ball0), rider(ball1)), max(rider(ball2), rider(ball3)));
	// the higher it is, the more of the room's light it catches and the less of the lamps'
	float high = clamp(wp.y / 2.6, 0.0, 1.0);
	vec3 L = lamps_at(p) * env.w * exp(-wp.y * 0.55);
	vec3 c = a * (0.12 + env.x * (0.55 + 0.45 * high) + dot(L, vec3(0.33)) + lit * 1.2) + L * 0.14;
	c = mix(c, cl * (0.30 + env.x * 0.8 + call * (0.25 + 1.5 * run) + lit * 1.4 + dot(L, vec3(0.2))), arrow * 0.85);
	c += sky_env(reflect(-v, n), sky, a) * (0.06 + 0.45 * f) * (0.25 + env.x);
	c += a * f * (0.25 + env.x * 0.5 + lit);
	c += vec3(1.0, 0.9, 0.7) * on.y * 0.20;
	c *= 1.0 - on.x * 0.65 * (1.0 - wall);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.8;
	c = mix(c, gold(wp, n, v), au * (0.35 + 0.40 * wall)) + molten(wp);
	float tip = exp(-max(front - UV.y, 0.0) * 3.5);
	c += (mix(a, cl, 0.4) + 0.3) * tip * 1.8;
	ALBEDO = expose(c);
	ALPHA = clamp(mix(0.42, 0.20, wall) + f * 0.35 + arrow * (0.34 + 0.2 * call) + lit * 0.25 + on.x * 0.3 + wipe_edge(p) * 0.4 + tip * 0.6 + au * 0.22, 0.0, 0.95) * step(UV.y, front);
}
