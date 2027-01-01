shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
// Chrome that really does reflect the table: the reflected ray is intersected
// with the playfield plane and the printed art and the lamps are looked up there.
#include "mirror.gdshaderinc"
uniform vec4 coat : source_color = vec4(1.0);   // what it is made of, if it is not chrome
uniform float metal = 0.0;                      // solid gold, say
uniform float stone = 0.0;                      // or lapis, with gold in it
uniform vec4 glow : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float lit = 1.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 op;
void vertex() {
	op = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// The room, for something round and as small as this. The two long lamps in room() write a 17 on
// a ball, so it gets one round one
vec3 hall(vec3 r, vec3 sky, vec3 a, vec3 cl, float e) {
	float up = max(r.y, 0.0);
	float grey = dot(sky, vec3(0.35, 0.45, 0.20));
	vec3 c = (mix(sky, vec3(grey * 1.4 + 0.05), 0.45) + vec3(0.30, 0.32, 0.36)) * mix(1.10, 0.38, smoothstep(0.0, 0.80, up));
	c += (cl * 0.35 + 0.65) * exp(-up * 4.5) * 0.85;
	c += (a * 0.75 + 0.25) * smoothstep(0.10, 0.55, -r.z) * smoothstep(0.75, 0.30, abs(r.x)) * smoothstep(0.75, 0.45, up) * 0.30;
	float lamp = smoothstep(0.90 - e * 0.1, 0.975, dot(r, normalize(vec3(-0.42, 0.78, -0.42))));
	return c + vec3(1.0, 0.98, 0.95) * lamp * 2.6;
}

// A steel ball, polished. Metal has no colour of its own: it is all contrast, the bright room
// above, the table below, and a dark line where the two of them meet
vec3 steel(vec3 o, vec3 n, vec3 v, vec3 r, float w, vec4 env, vec3 sky, vec3 a, float day) {
	float blur = turning(r);
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 up = hall(r, sky, a, cl, blur) * (1.05 + env.x * 0.15);
	vec3 dn = table_seen(tbl(o), o.y, r, w, env, blur * 3.0) * 1.7;
	// it stands in its own light, and on its own shadow: neither may wash it out
	dn *= mix(0.40, 1.0, smoothstep(0.10, 0.80, o.y / max(-r.y, 0.04))) / (1.0 + dot(dn, vec3(0.30, 0.55, 0.15)) * 0.9 * (1.0 - day));
	vec3 c = mix(dn, up, smoothstep(-0.05, 0.04, r.y));
	c *= 1.0 - 0.45 * exp(-pow((r.y + 0.03) / 0.08, 2.0));
	c = balls_seen(c, o, r);
	// steel is a little grey, whatever stands round it, and brighter toward its edge
	c = mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))), 0.35) * vec3(0.95, 0.98, 1.03);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	c += vec3(0.62, 0.68, 0.78) * (0.09 + 0.40 * f) * (1.0 - 0.7 * day);
	// on a bright table it has to be the dark thing
	return c * mix(vec3(1.0), vec3(0.56, 0.61, 0.74), day);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	vec2 p0 = tbl(wp);
	float w = wiped(p0);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	float day = smoothstep(0.55, 0.95, env.x);
	float key = max(dot(n, normalize(vec3(-0.35, 0.85, 0.4))), 0.0);
	vec3 c = vec3(0.0);
	if (metal + stone <= 0.0) {
		// the light it carries falls on the table (Lamps). The ball itself is only warm from it
		c = steel(wp, n, v, r, w, env, sky, a, day) + glow.rgb * 0.05 * (1.0 - day) * lit;
	} else {
		vec3 up = sky_env(r, sky, a) * (0.30 + env.x * 0.9);
		vec3 dn = table_seen(p0, wp.y, r, w, env, 0.0);
		c = mix(dn, up, smoothstep(-0.06, 0.05, r.y));
		float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
		c = c * vec3(0.93, 0.95, 1.0) * (0.92 - 0.25 * f);
		if (metal > 0.0) {
			float y = dot(c, vec3(0.3, 0.55, 0.15));
			c = mix(c, vec3(y), 0.6) * coat.rgb * 1.9 + coat.rgb * (0.10 + 0.34 * env.x) * (0.35 + 0.65 * clamp(n.y * 0.6 + 0.5, 0.0, 1.0));
		}
		if (stone > 0.0) {
			// lapis lazuli: night, with a few veins of cloud and a lot of small gold stars
			vec3 o = op * 9.0;
			float cl2 = vnoise(o.xy * 0.9 + o.z) * vnoise(o.yz * 1.3 - o.x);
			vec3 deep = coat.rgb * (0.40 + 0.9 * vnoise(o.xz * 0.7 + 4.0)) + vec3(0.30, 0.40, 0.60) * smoothstep(0.42, 0.8, cl2);
			vec3 g3 = op * 21.0;
			vec3 id3 = floor(g3);
			float star = hash12(id3.xy + id3.z * 17.0);
			float fleck = step(0.86, star) * smoothstep(0.52, 0.20, length(fract(g3) - 0.5 - 0.2 * (star - 0.93) * 8.0));
			vec3 L = lamps_at(p0 + vec2(n.x, -n.z) * 0.4) * env.w;
			vec3 body = deep * (0.25 + 1.0 * env.x * (0.45 + 0.55 * key) + L * 0.6);
			body += vec3(1.0, 0.72, 0.22) * fleck * (0.35 + 1.1 * env.x + L);
			c = body + c * (0.10 + 0.55 * f);
		}
		// these two have a small sun behind them while it is dark
		float face = clamp(dot(n, v), 0.0, 1.0);
		c += glow.rgb * (pow(face, 3.0) * mix(0.78, 0.10, day) + f * mix(0.90, 0.0, day) + mix(0.10, 0.0, day)) * lit;
		c += pow(key, 60.0) * (0.9 + env.x);
	}
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p0) * 0.6;
	ALBEDO = expose(c * 1.15);
}
