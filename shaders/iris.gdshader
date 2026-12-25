shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// An eye that looks at you. It is concave, so the pupil slides under the rim.
uniform vec2 gaze = vec2(0.0);     // -1..1
uniform float wake = 0.0;
uniform float dilate = 0.4;
uniform float held = 0.0;          // a ball is resting here
uniform float love = 0.0;          // it only has eyes for you
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = (UV * 2.0 - 1.0) * vec2(1.0, -1.0);
	float r0 = length(u);
	if (r0 > 1.0) { discard; }
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 L = lamps_at(p);
	vec2 q = u - gaze * 0.42 * (1.0 - held);
	float r = length(q);
	float ang = atan(q.y, q.x);
	float iris_r = 0.60;
	float pup = mix(0.20, 0.36, dilate) * (1.0 + 0.10 * pulse.x) * (1.0 - held * 0.2);
	// iris: petals again, two rings of fibres
	float fib = vnoise(vec2(ang * 9.0, r * 3.0 - TIME * 0.12)) * 0.6 + vnoise(vec2(ang * 23.0 + 4.0, r * 9.0)) * 0.4;
	float t = clamp((r - pup) / (iris_r - pup), 0.0, 1.0);
	vec3 iris = mix(b, a, smoothstep(0.0, 0.55, t)) * (0.35 + 1.1 * fib);
	iris = mix(iris, cl * 1.3, smoothstep(0.75, 0.55, abs(t - 0.32) * 6.0) * 0.35);
	iris *= 1.0 - 0.75 * smoothstep(0.80, 1.0, t);
	vec3 white = mix(cl, vec3(1.0), 0.5) * (0.10 + 0.22 * wake + env.x * 0.5 + dot(L, vec3(0.12))) * (1.0 - 0.75 * smoothstep(0.5, 1.0, r0));
	float m_iris = 1.0 - smoothstep(iris_r - 0.02, iris_r + 0.02, r);
	float m_pup = 1.0 - smoothstep(pup - 0.03, pup + 0.02, r);
	if (love > 0.001) {
		// a pupil in the shape of a heart, which is a bad shape for seeing with
		vec2 k = (q + vec2(0.0, 0.05)) / (0.40 + 0.05 * pulse.x);
		k.x = abs(k.x);
		float hd = k.x + k.y > 1.0 ? length(k - vec2(0.25, 0.75)) - 0.3535 : min(length(k - vec2(0.0, 1.0)), length(k - 0.5 * max(k.x + k.y, 0.0))) * sign(k.x - k.y);
		k.y += 0.5;
		hd = k.x + k.y > 1.0 ? length(k - vec2(0.25, 0.75)) - 0.3535 : min(length(k - vec2(0.0, 1.0)), length(k - 0.5 * max(k.x + k.y, 0.0))) * sign(k.x - k.y);
		m_pup = mix(m_pup, 1.0 - smoothstep(-0.03, 0.04, hd), love);
	}
	vec3 c = mix(white, iris * (0.10 + 1.7 * wake), m_iris);
	c = mix(c, vec3(0.005) + a * held * 1.6 + vec3(0.55, 0.0, 0.06) * love, m_pup);
	// catch-lights
	c += vec3(1.0) * smoothstep(0.10, 0.05, length(q - vec2(-0.17, 0.20))) * (0.25 + 0.9 * wake);
	c += vec3(1.0) * smoothstep(0.05, 0.02, length(q - vec2(0.16, -0.14))) * 0.5 * wake;
	c += a * smoothstep(0.90, 1.0, r0) * (0.25 + wake);
	ALBEDO = expose(c);
}
