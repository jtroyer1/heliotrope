shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// The third eye. From the front it is everything you could wish for. It is a sheet of
// plywood. UV: where on the sheet. UV2.x: 0 the front, 1 the sawn edge, 2 the back.
uniform sampler2D signs_tex : filter_linear_mipmap, repeat_disable;
uniform float open = 0.1;
uniform float glow = 1.0;        // while anybody believes in it
uniform vec2 gaze = vec2(0.0);
const vec2 HALF = vec2(0.92, 0.48);
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float almond(vec2 p, vec2 h) {
	float R = (h.x * h.x + h.y * h.y) / (2.0 * h.y);
	float d = R - h.y;
	return max(length(p + vec2(0.0, d)), length(p - vec2(0.0, d))) - R;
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
	vec2 q = UV;
	vec3 c;
	// cheap plywood, whatever the hour
	float ring = length(q * vec2(0.55, 2.6) + vec2(0.7, -1.9) + 0.10 * vnoise(q * vec2(2.0, 6.0)));
	float grain = 0.5 + 0.5 * sin(ring * 42.0 + 2.5 * vnoise(q * vec2(3.0, 14.0)));
	vec3 wood = mix(vec3(0.62, 0.40, 0.19), vec3(0.82, 0.60, 0.34), grain * 0.6 + 0.4 * vnoise(q * vec2(6.0, 90.0)));
	if (UV2.x > 1.5) {
		vec2 u = vec2(0.25 + q.x / 1.90 * 0.5, 0.125 - q.y / 0.95 * 0.25);
		float ink = texture(signs_tex, u).r;
		// two screws, and paint that ran over the edge from the other side
		float s = min(length(q - vec2(-0.76, 0.0)), length(q - vec2(0.76, 0.0)));
		vec3 alb = mix(wood, vec3(0.03, 0.02, 0.03), clamp(ink, 0.0, 1.0) * 0.92);
		alb = mix(alb, vec3(0.05), smoothstep(0.050, 0.044, s) * 0.8);
		alb = mix(alb, vec3(0.75), smoothstep(0.036, 0.032, s) * (0.6 + 0.4 * step(0.008, abs(q.y - q.x * 0.3 * sign(q.x) + 0.228))));
		float over = smoothstep(-0.055, -0.01, almond(q, HALF) + 0.05 * vnoise(q * 13.0));
		alb = mix(alb, mix(b, cd, 0.4), over * 0.75);
		c = surf(wp, n, v, alb, 0.10) + alb * (0.10 + 0.10 * env.x);
	} else if (UV2.x > 0.5) {
		vec3 ply = mix(vec3(0.80, 0.60, 0.35), vec3(0.36, 0.22, 0.11), step(0.5, fract(UV.y * 2.5)));
		c = surf(wp, n, v, ply, 0.1) + ply * 0.08;
	} else {
		float alive = glow;
		float edge = almond(q, HALF);
		float ang = atan(q.y, q.x);
		float fw = fwidth(q.x) + fwidth(q.y);
		// the lids: gold on something dark, and every line runs to the middle
		vec3 gold = mix(vec3(1.0, 0.74, 0.30), cl, 0.35);
		vec3 lid = mix(cd * 0.8, b, 0.22);
		float o = mix(0.10, 1.0, clamp(open, 0.0, 1.2));
		vec2 hole = vec2(0.62, 0.30 * o);
		float e = almond(q, hole);
		float ray = abs(fract(ang * 40.0 / 6.2831853) - 0.5) * 6.2831853 / 40.0 * length(q);
		float ink = smoothstep(0.010 + fw, 0.010, ray) * smoothstep(0.05, 0.09, e) * smoothstep(-0.055, -0.075, edge);
		ink = max(ink, smoothstep(fw, 0.0, abs(e - 0.030) - 0.012));
		ink = max(ink, smoothstep(fw, 0.0, abs(edge + 0.045) - 0.010));
		vec3 front = mix(lid, gold, ink);
		// what looks out
		vec2 g = q - gaze * vec2(0.13, 0.05) * alive;
		float r = length(g);
		float th = atan(g.y, g.x);
		float turn = TIME * 0.16 * alive;
		float pet = 0.5 + 0.5 * cos((th + turn) * 13.0 + r * 34.0);
		float pet2 = 0.5 + 0.5 * cos((th - turn) * 21.0 - r * 55.0);
		vec3 iris = mix(a, gold, pet * 0.8) * (0.35 + 0.9 * pet2);
		iris = mix(iris, cl * 1.2, smoothstep(0.018 + fw, 0.018, abs(r - 0.155)));
		iris *= 1.0 - 0.7 * smoothstep(0.215, 0.255, r);
		vec3 ball = mix(vec3(1.0, 0.96, 0.90), cl, 0.25) * (0.85 - 0.9 * smoothstep(0.25, 0.62, abs(q.x))) * smoothstep(-0.005, -0.09, e);
		vec3 in_ = mix(ball, iris, smoothstep(0.255 + fw, 0.255, r));
		in_ = mix(in_, vec3(0.01), smoothstep(0.095 + fw, 0.095, r));
		// and in the middle of the pupil a star, or so it seems
		float star = pow(max(1.0 - r / 0.10, 0.0), 1.5) * (0.35 + 0.65 * pow(abs(cos((th + turn * 3.0) * 4.0)), 8.0));
		in_ += (gold + 0.4) * star * (0.35 + 1.6 * alive);
		in_ += vec3(0.9) * smoothstep(0.030, 0.018, length(g - vec2(-0.075, 0.085)));
		float inside = smoothstep(fw, -fw, e);
		front = mix(front, in_, inside);
		// it was painted by hand, by something that has never held a brush
		float brush = vnoise(vec2(q.x * 7.0 + q.y * 3.0, q.y * 70.0)) * 0.5 + 0.5 * vnoise(q * vec2(3.0, 120.0));
		vec3 flat_ = front * (0.55 + 0.55 * brush);
		vec3 lamp = surf(wp, n, v, flat_, 0.25);
		c = mix(lamp + flat_ * 0.10, front * (0.75 + 0.35 * pulse.x) + (a * 0.55 + gold * 0.35) * exp(-abs(e) * 9.0) * 0.9 + iris * inside * 0.6, alive);
	}
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.4;
	ALBEDO = expose(c);
}
