shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// The wood on the island. It has a month painted round it, and whatever is above it leaves a
// shadow, or a light.
uniform vec4 moon[8];            // where one hangs: x, y, how much of it there is
uniform float awake = 0.0;       // somebody is up here
uniform float thud = 0.0;        // the toadstool has just been hit
varying vec3 wp;
varying vec3 wn;
varying vec2 at;
varying float edge;
const vec2 MID = vec2(0.0, 9.6);        // Layout.ISLE_C
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	at = vec2(VERTEX.x, -VERTEX.z);
	edge = UV.x;
}
float line(float d, float w, float e) { return smoothstep(w + e, w - e, abs(d)); }
void fragment() {
	float w = wiped(tbl(wp));
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float r = length(at);
	float an = atan(at.x, at.y);
	float e = max(length(vec2(dFdx(at.x), dFdy(at.x))) + length(vec2(dFdx(at.y), dFdy(at.y))), 0.002) * 0.6;
	// boards, planed and waxed
	float board = floor(at.x / 0.42 + 40.0);
	float grain = vnoise(vec2(at.x * 26.0 + board * 7.0, at.y * 1.7 + board * 3.1)) * 0.6 + vnoise(vec2(at.x * 70.0, at.y * 4.0 + board)) * 0.4;
	vec3 c = mix(vec3(0.34, 0.20, 0.19), vec3(0.62, 0.44, 0.38), 0.25 + 0.5 * grain + 0.25 * hash12(vec2(board, 4.0)));
	c *= 1.0 - 0.55 * line(fract(at.x / 0.42 + 40.0) - 0.5 + 0.5 * sign(0.5 - fract(at.x / 0.42 + 40.0)), 0.010, e * 2.4);
	// night, painted on it, as far as the month goes
	vec3 night = mix(cd * 0.7, mix(a, b, 0.5 + 0.5 * sin(an + 0.6)), 0.10 + 0.10 * smoothstep(0.4, 2.0, r));
	float disc = smoothstep(2.12 + e, 2.12 - e, r);
	c = mix(c, night, disc * 0.94);
	vec3 ink = vec3(1.0, 0.86, 0.62);
	float marks = max(line(r - 2.12, 0.022, e), line(r - 1.36, 0.010, e));
	marks = max(marks, line(r - 2.03, 0.007, e));
	// a tick for every night
	float day = (fract(an / 6.28318 * 28.0) - 0.5) / 28.0 * 6.28318 * r;
	marks = max(marks, line(day, 0.010, e) * step(1.36, r) * step(r, 1.44));
	// eight phases
	float k = floor(an / 6.28318 * 8.0 + 0.5);
	float m = k / 8.0 * 6.28318;
	vec2 q = at - vec2(sin(m), cos(m)) * 1.74;
	float face = smoothstep(0.205 + e, 0.205 - e, length(q));
	float ph = mod(k + 8.0, 8.0) / 8.0;                              // new at the top, full at the bottom
	float bulge = sqrt(max(0.205 * 0.205 - q.y * q.y, 0.0)) * cos(ph * 6.28318);
	float day_side = ph < 0.5 ? smoothstep(bulge - e, bulge + e, q.x) : smoothstep(-bulge + e, -bulge - e, q.x);
	c = mix(c, night * 0.45, face * disc);
	marks = max(marks, face * day_side * step(0.02, ph) * 0.95);
	marks = max(marks, line(length(q) - 0.225, 0.007, e));
	// a sun that has gone to bed, round the toadstool's foot
	vec2 s = at - vec2(0.0, 1.10);
	float ray = abs(fract(atan(s.x, s.y) / 6.28318 * 16.0) - 0.5) * 2.0;
	marks = max(marks, smoothstep(e, -e, length(s) - mix(0.62, 0.42, ray)) * step(0.36, length(s)) * 0.9);
	// and stars, wherever there was room
	vec2 g = floor(at * 5.0);
	vec2 h = vec2(hash12(g), hash12(g + 17.0));
	float star = smoothstep(0.030 + e, 0.030 - e, length(at * 5.0 - g - 0.2 - 0.6 * h) / 5.0 * (1.0 + 2.0 * h.x)) * step(0.62, h.y) * step(r, 1.30);
	marks = max(marks, star * 0.8);
	c = mix(c, ink * (0.62 + 0.25 * grain), marks * disc);
	c = mix(c, vec3(0.05, 0.03, 0.05), edge);
	vec3 col = surf(wp, n, v, c * 1.25, 1.1);
	col += c * (0.20 + 0.30 * awake) + ink * marks * disc * (0.05 + 0.16 * awake * (0.7 + 0.5 * pulse.x));
	// what hangs over it
	for (int i = 0; i < 8; i++) {
		if (moon[i].z < 0.02) continue;
		float d = length(at - moon[i].xy);
		col += (ink * 0.9 + a * 0.3) * (0.42 * exp(-d * d * 5.0) + 0.10 * exp(-d * 1.6)) * moon[i].z * (0.35 + c);
	}
	col += a * thud * exp(-length(s) * 2.2) * 0.9;
	if (awake > 0.0) {
		vec4 B[4] = vec4[4](ball0, ball1, ball2, ball3);
		for (int i = 0; i < 4; i++) {
			if (B[i].w < 0.5 || B[i].z < 1.4) continue;
			vec2 o = at - (B[i].xy - MID);
			col *= 1.0 - 0.80 * awake * smoothstep(0.34, 0.06, length(o - vec2(0.07, -0.05)));
			col += ink * 0.10 * awake * exp(-dot(o, o) * 2.6);
		}
	}
	ALBEDO = expose(col * (1.0 - 0.6 * edge));
}
