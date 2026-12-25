shader_type spatial;
render_mode unshaded;
#include "common.gdshaderinc"
// Chrome that really does reflect the table: the reflected ray is intersected
// with the playfield plane and the printed art and the lamps are looked up there.
uniform sampler2D base_tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D motif_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D motif_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D motif_c : filter_linear_mipmap, repeat_disable;
uniform sampler2D motif_d : filter_linear_mipmap, repeat_disable;
uniform highp sampler2D id_tex : filter_nearest, repeat_disable;
uniform vec4 mot_a1;
uniform vec4 mot_b1;
uniform vec4 mot_c1;
uniform vec4 mot_d1;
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
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 r = reflect(-v, n);
	vec2 p0 = tbl(wp);
	float w = wiped(p0);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 up = sky_env(r, sky, a) * (0.30 + env.x * 0.9);
	vec3 dn = vec3(0.0);
	float t = max(wp.y, 0.02) / max(-r.y, 0.04);
	vec2 h = p0 + vec2(r.x, -r.z) * t;
	vec2 uv = tuv(h);
	if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
		float lod = clamp(log2(1.0 + t * 1.6), 0.0, 5.0);
		vec4 b = textureLod(base_tex, uv, lod);
		float m = dot(textureLod(motif_a, uv, lod), mot_a1) + dot(textureLod(motif_b, uv, lod), mot_b1) + dot(textureLod(motif_c, uv, lod), mot_c1) + textureLod(motif_d, uv, lod).r * mot_d1.x;
		vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
		vec3 paint = mix(mix(p_base0.rgb, p_base1.rgb, w), mix(p_deep0.rgb, p_deep1.rgb, w), b.b);
		paint = mix(paint, cl, m * 0.6);
		vec3 lamp = lamps_at(h) * env.w;
		dn = paint * (env.x + lamp) * b.a;
		vec2 idk = texture(id_tex, uv).rg;
		float ins = smoothstep(0.45, 0.6, b.g);
		if (ins > 0.01 && (idk.g < 0.25 || idk.g > 0.75)) {
			dn = mix(dn, texelFetch(lamp_tex, ivec2(int(idk.r * 255.0 + 0.5), idk.g > 0.5 ? 1 : 0), 0).rgb * 1.1 + 0.02, ins);
		}
		dn += lamp * 0.22;
		dn *= exp(-t * 0.10);
	}
	float k = smoothstep(-0.06, 0.05, r.y);
	vec3 c = mix(dn, up, k);
	float f = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	c = c * vec3(0.93, 0.95, 1.0) * (0.92 - 0.25 * f);
	// you are the light in here: a small sun behind the chrome while it is dark,
	// and plain bright metal once it is day
	float day = smoothstep(0.55, 0.95, env.x);
	float face = clamp(dot(n, v), 0.0, 1.0);
	c = mix(c, c * vec3(0.50, 0.58, 0.80), day * (1.0 - max(metal, stone)));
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
		vec3 body = deep * (0.25 + 1.0 * env.x * (0.45 + 0.55 * clamp(dot(n, normalize(vec3(-0.35, 0.85, 0.4))), 0.0, 1.0)) + L * 0.6);
		body += vec3(1.0, 0.72, 0.22) * fleck * (0.35 + 1.1 * env.x + L);
		c = body + c * (0.10 + 0.55 * f);
	}
	c += glow.rgb * (pow(face, 3.0) * mix(0.78, 0.10, day) + f * mix(0.90, 0.0, day) + mix(0.10, 0.0, day)) * lit;
	c += pow(max(dot(n, normalize(vec3(-0.35, 0.85, 0.4))), 0.0), 60.0) * (0.9 + env.x);
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p0) * 0.6;
	ALBEDO = expose(c * 1.15);
}
