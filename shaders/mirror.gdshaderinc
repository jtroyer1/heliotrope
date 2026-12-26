// What polished metal sees. A ray that bounces off it is followed down to the
// table, and the printed art and the lamps are looked up where it lands; on the
// way it may meet one of the balls. (These uniforms are filled by Mats.art and
// TableView.set_motif. Include common.gdshaderinc first.)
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

// A ray that leaves the table before it has come down to it meets the inside of the box it
// all stands in. That is darker than the room, but it is not nothing
vec3 box_seen(float w, vec4 env) {
	vec3 side = mix(mix(p_base0.rgb, p_base1.rgb, w), mix(p_deep0.rgb, p_deep1.rgb, w), 0.4);
	return (side + mix(p_line0.rgb, p_line1.rgb, w) * 0.06) * (0.08 + env.x * 0.55);
}

// the table, seen from `h` above the place `p0` in the direction `r`
vec3 table_seen(vec2 p0, float h, vec3 r, float w, vec4 env, float soft) {
	float t = max(h, 0.02) / max(-r.y, 0.04);
	vec2 at = p0 + vec2(r.x, -r.z) * t;
	vec2 uv = tuv(at);
	vec3 box = box_seen(w, env);
	if (uv.x <= 0.0 || uv.x >= 1.0 || uv.y <= 0.0 || uv.y >= 1.0) { return box; }
	float lod = clamp(log2(1.0 + t * 1.6) + soft, 0.0, 5.0);
	vec4 b = textureLod(base_tex, uv, lod);
	// (thirteen engravings lie in four pictures. Only one of them is out)
	float m = 0.0;
	if (mot_a1 != vec4(0.0)) { m = dot(textureLod(motif_a, uv, lod), mot_a1); }
	else if (mot_b1 != vec4(0.0)) { m = dot(textureLod(motif_b, uv, lod), mot_b1); }
	else if (mot_c1 != vec4(0.0)) { m = dot(textureLod(motif_c, uv, lod), mot_c1); }
	else { m = dot(textureLod(motif_d, uv, lod).rg, mot_d1.xy); }
	vec3 cl = mix(p_line0.rgb, p_line1.rgb, w);
	vec3 paint = mix(mix(p_base0.rgb, p_base1.rgb, w), mix(p_deep0.rgb, p_deep1.rgb, w), b.b);
	paint = mix(paint, cl, m * 0.6);
	vec3 lamp = textureLod(light_buf, uv, 0.0).rgb * LB_SCALE * env.w;
	vec3 c = paint * (env.x + lamp) * b.a;
	float ins = smoothstep(0.45, 0.6, b.g);
	if (ins > 0.01) {
		vec2 idk = textureLod(id_tex, uv, 0.0).rg;
		if (idk.g < 0.25 || idk.g > 0.75) { c = mix(c, texelFetch(lamp_tex, ivec2(int(idk.r * 255.0 + 0.5), idk.g > 0.5 ? 1 : 0), 0).rgb * 1.1 + 0.02, ins); }
	}
	return mix(box, c + lamp * 0.22, exp(-t * 0.10));
}

// and the room, for the rays that go up: chrome is only as good as what stands round it.
// Bright along the horizon, deeper overhead, the lit glass at the back of the machine,
// and two long lamps on the ceiling. `e` is how blurred: how far the ray turns from one dot
// of the picture to the next
vec3 room(vec3 r, vec3 sky, vec3 a, vec3 cl, float e) {
	float up = max(r.y, 0.0);
	float grey = dot(sky, vec3(0.35, 0.45, 0.20));
	vec3 air = mix(sky, vec3(grey * 1.4 + 0.05), 0.35);
	vec3 c = air * mix(1.15, 0.22, smoothstep(0.0, 0.85, up));
	c += (cl * 0.45 + 0.55) * exp(-up * 7.0) * 0.50;
	float back = smoothstep(0.10, 0.40, -r.z) * smoothstep(0.62, 0.44, abs(r.x));
	float glass = smoothstep(0.32 - e, 0.36 + e * 0.4, up) * smoothstep(0.72 + e, 0.66 - e * 0.4, up);
	c += (a * 0.75 + 0.35) * back * glass * mix(0.9, 0.55, e * 2.0);
	float s1 = smoothstep(0.07 + e, 0.02 - e * 0.1, abs(r.x + 0.35 * r.z - 0.42) - 0.05) * smoothstep(0.25, 0.60, up);
	float s2 = smoothstep(0.06 + e, 0.02 - e * 0.1, abs(r.x + 0.2 * r.z + 0.55) - 0.04) * smoothstep(0.30, 0.65, up);
	return c + vec3(1.0, 0.97, 0.92) * (s1 + s2 * 0.7) * mix(1.0, 0.45, e * 2.0);
}

float turning(vec3 r) { return clamp(length(fwidth(r)) * 0.8, 0.0, 0.5); }

// how much of the ray from `o` along `r` a ball fills, and how near its middle it goes
vec2 ball_seen(vec4 b, vec3 o, vec3 r) {
	vec3 c = vec3(b.x, b.z + 0.27, -b.y) - o;
	float along = dot(c, r);
	float d2 = max(dot(c, c) - along * along, 0.0) / (0.27 * 0.27);
	return vec2(smoothstep(1.25, 0.75, d2) * step(0.02, along) * step(-20.0, b.y), 1.0 - 0.75 * d2);
}

vec3 balls_seen(vec3 under, vec3 o, vec3 r) {
	vec2 a = ball_seen(ball0, o, r);
	vec2 b = ball_seen(ball1, o, r);
	vec2 c = ball_seen(ball2, o, r);
	vec2 d = ball_seen(ball3, o, r);
	vec2 k = a.x > b.x ? a : b;
	vec2 q = c.x > d.x ? c : d;
	k = k.x > q.x ? k : q;
	return mix(under, vec3(1.0, 0.92, 0.78) * (0.25 + 1.25 * clamp(k.y, 0.0, 1.0)), k.x);
}
