shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "common.gdshaderinc"
// Coloured acrylic: nearly nothing face on, all colour at the edges.
uniform float use_b = 0.0;       // accent a .. accent b
uniform float body = 0.10;
uniform float rim = 0.9;
uniform float lit = 0.0;         // its own light, for things that answer
uniform vec4 tint : source_color = vec4(0.0);
uniform float front = 9.0;       // .. of a tube that is still growing: there is none beyond this
uniform vec2 fold = vec2(0.0);   // petals round a middle: how far away from it they start, and how far they have shut
varying vec3 wp;
varying vec3 wn;
void vertex() {
	if (fold.y > 0.0) {
		vec2 out_ = normalize(VERTEX.xz);
		float along = (length(VERTEX.xz) - fold.x) * (1.0 + 0.95 * smoothstep(0.3, 2.2, fold.y));      // long enough to meet
		float bow = fold.y * (0.55 + 0.45 * clamp(along / 0.6, 0.0, 1.0));       // they curl as they shut
		mat2 turn = mat2(vec2(cos(bow), sin(bow)), vec2(-sin(bow), cos(bow)));
		vec2 q = turn * vec2(along, VERTEX.y);
		vec2 m = turn * vec2(dot(NORMAL.xz, out_), NORMAL.y);
		vec2 side = NORMAL.xz - out_ * dot(NORMAL.xz, out_);
		VERTEX = vec3(out_.x * (fold.x + q.x), q.y, out_.y * (fold.x + q.x));
		NORMAL = vec3(out_.x * m.x + side.x, m.y, out_.y * m.x + side.y);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	if (UV.y > front) discard;
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(mix(p_a0.rgb, p_b0.rgb, use_b), mix(p_a1.rgb, p_b1.rgb, use_b), w);
	a = mix(a, tint.rgb, tint.a);
	float au = gilt.x > 0.0 ? gilded(wp) : 0.0;
	a = mix(a, vec3(1.0, 0.52, 0.08), au * 0.85);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float nv = abs(dot(n, v));
	float f = pow(1.0 - nv, 2.2);
	vec3 L = lamps_at(p) * env.w;
	vec3 r = reflect(-v, n * sign(dot(n, v)));
	vec3 c = a * (0.10 + env.x * 0.8 + dot(L, vec3(0.35)) + lit * 1.6) + L * 0.18;
	c += a * f * rim * (0.35 + env.x * 0.5 + dot(L, vec3(0.3)) + lit);
	c += sky_env(r, sky, a) * (0.05 + 0.35 * f) * (0.25 + env.x);
	c += a * UV2.x * (0.55 + 0.4 * pulse.x + lit * 1.5);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.8;
	if (au > 0.0) { c = mix(c, gold(wp, n * sign(dot(n, v)), v), au * 0.45) + molten(wp); }
	ALBEDO = expose(c);
	ALPHA = clamp(body + f * 0.55 * rim + au * 0.12 + UV2.x * 0.6 + dot(L, vec3(0.06)) + lit * 0.35 + wipe_edge(p) * 0.4, 0.0, 0.96);
}
