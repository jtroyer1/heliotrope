shader_type canvas_item;
render_mode unshaded;
#define LIT_FLOOR
#include "../plate.gdshaderinc"
// A valley, and nothing in it is for sale. When you come it lies under a cloud. Whoever is given
// light gets a hole in the cloud; whoever is given bread puts a table outside, and then there is
// time, and nobody can say afterwards what they did with it. Something with a kite.
uniform sampler2D base : filter_linear, repeat_disable;     // under the cloud
uniform sampler2D sun : filter_linear, repeat_disable;      // what the sun does to it
uniform sampler2D lamp : filter_linear, repeat_disable;     // and a lamp by every door
uniform sampler2D alpha : filter_linear, repeat_disable;
uniform sampler2D mist : filter_linear, repeat_disable;     // how much air is in front of it
uniform sampler2D things : filter_linear, repeat_disable;   // the same with everybody at the table
uniform sampler2D shine : filter_linear, repeat_disable;
uniform sampler2D who : filter_nearest, repeat_disable;     // whose table, and whose kite
uniform float gifts[21];

// (Valley.HOUSE) across, down, and how far round it the cloud opens
const vec3 WIDE[7] = vec3[7](vec3(0.095, 0.865, 0.30), vec3(0.080, 0.130, 0.24), vec3(0.248, 0.135, 0.24), vec3(0.768, 0.140, 0.24), vec3(0.918, 0.130, 0.24), vec3(0.775, 0.530, 0.26), vec3(0.890, 0.755, 0.26));
const vec3 TALL[7] = vec3[7](vec3(0.085, 0.640, 0.20), vec3(0.105, 0.465, 0.18), vec3(0.345, 0.295, 0.16), vec3(0.530, 0.280, 0.16), vec3(0.715, 0.295, 0.16), vec3(0.925, 0.420, 0.18), vec3(0.930, 0.630, 0.20));

float puffs(vec2 p, float sc, float seed, float t) {
	float x = p.x * sc + seed * 5.37 + t;
	float ci = floor(x);
	float h = 0.0;
	for (int j = -1; j <= 1; j++) {
		float id = ci + float(j);
		float r = 0.50 + 0.42 * h11(id + seed * 31.0);
		float dx = x - (id + 0.5 + 0.5 * (h11(id * 1.7 + seed) - 0.5));
		h = max(h, sqrt(max(r * r - dx * dx, 0.0)) / sc * 0.86);
	}
	return h;
}

void fragment() {
	vec2 q = see(UV, 1.0);
	q.y = 1.0 - abs(1.0 - q.y);                                    // (under the picture it goes on: there is more of this)
	float t = TIME;
	float wide_ = tall > 0.5 ? 0.8 : 1.77778;
	float all_ = smoothstep(0.10, 0.36, rise);                     // everybody has light: so there is no cloud any more
	float h = (tall > 0.5 ? 0.36 : 0.335) - q.y;                   // over the horizon
	// --- the sky
	vec3 c = mix(vec3(1.05, 1.40, 1.62), vec3(0.10, 0.46, 1.25), smoothstep(0.02, 0.42, h));
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		vec2 p = vec2((q.x - 0.5) * wide_, h);
		float up = puffs(p, 4.6 - fk * 0.9, fk + 7.0, t * 0.010 * (1.0 + fk * 0.6)) + 0.30 * puffs(p, 13.0, fk + 3.0, t * 0.022);
		up *= smoothstep(-0.10, 0.20, wander(p.x * 0.55 + fk * 0.27, 0.6 + 0.12 * fk, 4, vec4(0.0, 1.0, 0.0, 0.0)) + 0.12);
		float d = 0.235 - 0.055 * fk + up - h;
		c = mix(c, mix(vec3(2.1, 2.05, 1.95), vec3(0.95, 1.22, 1.50), smoothstep(0.0, 0.15, d)), smoothstep(0.0, 0.007, d) * 0.86);
	}
	// --- and the ground
	float a = texture(alpha, q).r;
	float air = texture(mist, q).r;
	float open_ = 0.0;
	float home = 0.0;
	float sum = 0.02;
	for (int i = 0; i < 7; i++) {
		vec3 H = tall > 0.5 ? TALL[i] : WIDE[i];
		vec2 d = (q - H.xy) * vec2(wide_, 1.25);
		float r = length(d) / H.z;
		float g = gifts[i];
		if (r < 2.2) {
			// a ragged hole, and it gets larger
			float n = nz(q * vec2(wide_, 1.0) * 0.55 + vec2(t * 0.004, float(i) * 0.37)).r - 0.5;
			open_ = max(open_, smoothstep(0.0, 0.42, g * 1.45 - r + n * 0.75));
			float w = exp(-r * r * 5.0);
			home += w * g;
			sum += w;
		}
	}
	open_ = mix(open_, 1.0, all_);
	if (a > 0.004) {
		vec3 amb = l3(base, q, 0.5);
		float s = l1(sun, q, 1.2);
		int k = int(texelFetch(who, ivec2(clamp(q, vec2(0.0), vec2(0.9999)) * vec2(textureSize(who, 0))), 0).r * 255.0 + 0.5);
		float came = 0.0;
		if (k > 0) {
			// bread first, and time after that
			float g = gifts[((k - 1) / 2) + (((k - 1) % 2) == 0 ? 7 : 14)];
			came = g * (1.0 - g) * 4.0;
			g = smoothstep(0.15, 0.85, g);
			amb = mix(amb, l3(things, q, 0.5), g);
			s = mix(s, l1(shine, q, 1.2), g);
		}
		float l = l1(lamp, q, 3.0);
		vec3 tint = amb / max(dot(amb, vec3(0.2126, 0.7152, 0.0722)), 0.004);
		// small clouds go over it even on the best of days
		vec2 cs = vec2(q.x * wide_ * 0.42 - t * 0.0042, (q.y - 0.2) * 0.95 + t * 0.0012);
		float over = smoothstep(0.56, 0.70, nz(cs).r * 0.72 + nz(cs * 2.3 + 0.4).g * 0.28) * smoothstep(0.75, 0.2, air);
		float day = open_ * (1.0 - 0.55 * over);
		vec3 g_ = amb * mix(vec3(1.30, 1.65, 2.00), vec3(1.45, 1.55, 1.70), day);
		g_ += tint * s * vec3(1.0, 0.88, 0.60) * mix(0.16, 3.1 + 0.25 * pulse.x + 0.5 * flash, day);
		g_ += tint * l * vec3(1.0, 0.62, 0.28) * (0.10 + 3.2 * clamp(home / sum, 0.0, 1.0)) * (0.92 + 0.10 * pulse.y);
		g_ *= 1.0 + 1.1 * came;
		// the air between here and there
		vec3 far_ = mix(vec3(0.60, 0.86, 1.06), vec3(0.78, 1.08, 1.26), day);
		g_ = mix(g_, far_, 0.82 * smoothstep(0.13, 1.05, air));
		c = mix(c, g_, a);
	}
	// a rainbow, because it would have been strange not to have one
	vec2 rb = (q - (tall > 0.5 ? vec2(0.62, 0.62) : vec2(0.50, 0.92))) * vec2(wide_, 1.0);
	float b = (length(rb) - (tall > 0.5 ? 0.47 : 0.83)) / 0.060;
	if (b > 0.0 && b < 1.0 && rb.y < 0.0) {
		vec3 bow = clamp(vec3(1.6 - abs(b - 0.92) * 4.2, 1.5 - abs(b - 0.55) * 4.2, 1.6 - abs(b - 0.20) * 4.2), 0.0, 1.2);
		c += bow * 0.75 * sin(b * PI) * smoothstep(0.30, 1.0, rise) * mix(0.75, smoothstep(0.12, 0.6, air), a);
	}
	// birds
	for (int k = 0; k < 7; k++) {
		float fk = float(k);
		vec2 b2 = vec2(fract(t * (0.014 + 0.004 * h11(fk)) + h11(fk + 5.0)) * 1.3 - 0.15, (tall > 0.5 ? 0.13 : 0.10) + 0.17 * h11(fk + 2.0) + 0.012 * sin(t * 0.5 + fk));
		vec2 e = (q - b2) * vec2(wide_, -1.0) / (0.009 + 0.006 * h11(fk + 3.0));
		float ax = abs(e.x);
		float yy = e.y - ax * (0.35 + 0.45 * sin(t * 6.0 + fk * 2.0)) + ax * ax * 0.38;
		c = mix(c, vec3(2.2, 2.2, 2.1), clamp(1.0 - smoothstep(0.12, 0.26, abs(yy) + max(ax - 1.35, 0.0) * 2.0), 0.0, 1.0) * 0.9);
	}
	vec2 p = space(UV);
	c += vec3(1.0, 0.92, 0.55) * motes(p, 9.0, vec2(0.05, 0.05), 4.0, 0.06) * (0.35 + 0.9 * rise);
	c += vec3(1.0, 0.95, 0.6) * flash * 0.06;
	COLOR = paper(c * 0.92, UV, FRAGCOORD.xy);
}
