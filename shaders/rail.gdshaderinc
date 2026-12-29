#include "common.gdshaderinc"
#include "mirror.gdshaderinc"
// Walls, guides, wires, posts. UV.x runs across the profile, UV2.x marks edges that glow.
// The metal ones are polished: they show the table, the lamps, and the ball going by.
uniform vec3 tint = vec3(0.10);
uniform float use_line = 0.35;
uniform float edge_glow = 0.6;
uniform float gloss = 1.0;
uniform float chrome = 0.0;      // 0 painted .. 1 a mirror
uniform float coil = 0.0;        // a spring: how long it is just now. UV2.y says how far along it each turn sits
uniform float gild = 0.85;       // gold leaf over the paint, once everything is gold
varying vec3 wp;
varying vec3 wn;
varying vec3 way;                // a wire: the way it goes, and as long as the wire is thick
#ifdef GROWING
uniform float front = 1.0;       // this much of it is there. COLOR.a says when each bit of it is born
#endif
void vertex() {
	way = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 0.0)).xyz;
	VERTEX.y += UV2.y * coil;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// what one place on it sees, if that is the way it is turned
vec3 polished(vec3 o, vec3 n, vec3 v, float w, vec4 env, vec3 sky, vec3 ca, vec3 cl, float blur) {
	vec3 r = reflect(-v, n);
	float k = smoothstep(-0.05 - blur * 0.5, 0.04 + blur * 0.5, r.y);
	vec3 c = vec3(0.0);
	if (k > 0.0) { c = room(r, sky, ca, cl, blur) * (0.62 + env.x * 0.60) * k; }
	if (k < 1.0) { c += table_seen(tbl(o), o.y, r, w, env, 0.8 + blur * 3.0) * 1.6 * (1.0 - k); }
	return balls_seen(c, o, r);
}

// A thin wire throws the light of a lamp back at you from exactly the places where it leans
// halfway between the two of you: a glint, that runs along it when anything moves
float glint(vec3 to, vec3 v, vec3 d, float wide) {
	float k = (dot(to, d) + dot(v, d)) / wide;
	return exp(-k * k);
}
float ball_glint(vec4 b, vec3 o, vec3 v, vec3 d) {
	vec3 to = vec3(b.x, b.z + 0.27, -b.y) - o;
	float far = length(to);
	return glint(to / max(far, 0.01), v, d, 0.16) * exp(-far * 0.55) * step(-20.0, b.y);
}

void fragment() {
#ifdef GROWING
	if (COLOR.a > front) { discard; }
#endif
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 ca = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cb = mix(p_base0.rgb, p_base1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	vec3 alb = mix(tint + cb * 0.5, cl, use_line);
	vec3 c = vec3(0.0);
	if (chrome < 1.0) {
		c = surf(wp, n, v, alb, gloss);
		if (gilt.x > 0.0) { c = mix(c, gold(wp, n, v), gilded(wp) * gild); }
	}
	if (chrome > 0.0) {
		vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
		vec3 m = vec3(0.0);
		float turn = turning(reflect(-v, n));
		// A wire is three or four dots across, and half of everything there is gets squeezed into
		// them. When it is as thin as that, look three times, spread over the side that is turned
		// this way: the shine then runs along it, where there is room for it
		float thick = length(way);
		float dots = thick * abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y / length(CAMERA_POSITION_WORLD - wp);
		float fine = thick > 0.001 ? smoothstep(16.0, 7.0, dots) : 0.0;
		if (fine < 1.0) { m = polished(wp, n, v, w, env, sky, ca, cl, turn); }
		if (fine > 0.0) {
			vec3 d = way / thick;
			vec3 f = normalize(v - d * dot(v, d));
			vec3 s = cross(d, f);
			float side = clamp(dot(n, s), -1.0, 1.0);
			float line = exp(-side * side * 5.0);
			vec3 mid = polished(wp, f, v, w, env, sky, ca, cl, 0.2);
			vec3 one = polished(wp, normalize(f + s * 0.9), v, w, env, sky, ca, cl, 0.3);
			vec3 two = polished(wp, normalize(f - s * 0.9), v, w, env, sky, ca, cl, 0.3);
			// down the middle of it a bright line, and dark on both sides: that is how you know it is
			// round, and that it is steel. Too thin for that, it is all three at once
			vec3 all = mix(mix(side > 0.0 ? one : two, mid, line), mid * 0.42 + (one + two) * 0.29, smoothstep(5.0, 2.5, dots));
			float shine = mix(line, 0.5, smoothstep(5.0, 2.5, dots));
			// two long lamps on the ceiling, the lit glass at the back, and the ball
			float g = glint(normalize(vec3(0.42, 0.85, 0.10)), v, d, 0.075) + 0.7 * glint(normalize(vec3(-0.55, 0.80, -0.15)), v, d, 0.06);
			float back = glint(normalize(vec3(0.0, 0.50, -0.86)), v, d, 0.13);
			float near = max(max(ball_glint(ball0, wp, v, d), ball_glint(ball1, wp, v, d)), max(ball_glint(ball2, wp, v, d), ball_glint(ball3, wp, v, d)));
			all = all * 0.62 + mix(cl, vec3(1.0), 0.5) * shine * (0.24 + 0.34 * env.x);
			all += (vec3(1.0, 0.97, 0.92) * g * 0.95 + (ca * 0.75 + 0.35) * back * 0.55 + vec3(1.0, 0.92, 0.78) * near * 2.4) * (0.35 + 0.65 * shine);
			m = mix(m, all, fine);
			n = normalize(mix(n, f, fine));
		}
		// lamps close by catch the side of it that is turned to them
		m += lamps_at(p + vec2(n.x, -n.z) * 0.40) * exp(-max(wp.y, 0.0) * 0.5) * 0.10 * env.w;
		m = m * vec3(0.94, 0.96, 1.0) + 0.012;
		if (gilt.x > 0.0) { m = mix(m, in_gold(m), gilded(wp)); }
		m += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.6;
		c = mix(c, m, chrome);
	}
	// seen edge-on, a sliver of wall is sampled past its own ends: keep it honest
	float e = mix(clamp(UV2.x, 0.0, 1.0), 0.40, clamp(fwidth(UV2.x) * 1.4 - 0.4, 0.0, 1.0));
	c += mix(ca, cl, 0.3) * e * edge_glow * (0.35 + 0.35 * pulse.x + env.x * 0.5) + e * lamps_at(p) * 0.35 * edge_glow;
	c += molten(wp);
#ifdef GROWING
	// where it is growing it is still soft, and hot
	c += (mix(ca, cl, 0.4) + vec3(0.35)) * exp((COLOR.a - front) * 34.0) * 2.6;
#endif
	ALBEDO = expose(c);
}
