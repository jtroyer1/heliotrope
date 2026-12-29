shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Above the clouds, where nothing has to be true. The moon sleeps, and breathes. The bed, the
// whale, the door and the boat hang in the air on threads of their own, so each of them moves
// a little by itself, and the clouds move most where they are nearest.
uniform sampler2D key : filter_linear, repeat_disable;
uniform sampler2D rim : filter_linear, repeat_disable;
uniform sampler2D air : filter_linear, repeat_disable;
uniform sampler2D cover : filter_linear, repeat_disable;
uniform sampler2D things : filter_linear, repeat_disable;
uniform sampler2D shine : filter_linear, repeat_disable;
uniform sampler2D there : filter_linear, repeat_disable;
uniform sampler2D moon : filter_linear, repeat_disable;
uniform sampler2D disc : filter_linear, repeat_disable;

// whose thread this bit of the picture hangs on
float thread(vec2 q) {
	if (tall > 0.5) {
		if (q.x > 0.5) return q.y > 0.325 ? 5.0 : 0.0;
		return q.y < 0.16 ? 1.0 : (q.y < 0.255 ? 2.0 : (q.y < 0.485 ? 3.0 : 4.0));
	}
	if (q.x > 0.5) {
		if (q.y < 0.17 || (q.y < 0.25 && q.x > 0.765)) return 1.0;
		if (q.y < 0.385) return 2.0;
		return q.x < 0.773 || (q.x < 0.830 && q.y < 0.535) ? 4.0 : 5.0;
	}
	if (q.y > 0.50 && q.x < 0.300 && !(q.x > 0.245 && q.y < 0.572)) return 3.0;
	return q.x > 0.332 ? 2.0 : 0.0;
}

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	vec2 p = space(UV);
	float hz = tall > 0.5 ? 0.46 : 0.52;
	vec3 A = lux(c_a);
	vec3 B = lux(c_b);
	vec3 C = lux(c_c);
	// the sky is darkest where nobody has ever been
	float high = clamp((hz + 0.06 - q.y) / hz, 0.0, 1.0);
	vec3 c = mix(vec3(0.200, 0.060, 0.330), vec3(0.030, 0.012, 0.115), pow(high, 0.75));
	c += A * 0.10 * exp(-high * 9.0);
	c += vec3(0.80, 0.80, 1.0) * (motes(p, 24.0, vec2(0.0), 3.0, 0.040) + 0.5 * motes(p, 47.0, vec2(0.0), 6.0, 0.055)) * smoothstep(0.10, 0.45, high) * 0.55;
	// curtains, and a wind that is not from here
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		float x = p.x * (0.30 + 0.12 * fk) + fk * 0.37 + t * 0.005 * (1.0 + fk);
		float row = 0.11 * fk * 32.0 + t * 0.070;
		vec4 red = vec4(1.0, 0.0, 0.0, 0.0);
		float y0 = 0.10 + 0.13 * fk + mix(wander(x, floor(row) / 32.0 + 0.01, 3, red), wander(x, floor(row) / 32.0 + 0.04, 3, red), smoothstep(0.0, 1.0, fract(row))) * 0.62;
		float st = nz(vec2(x * 5.0 + (p.y - y0) * 0.12, 0.7 + fk * 0.2)).g;
		float h = p.y - y0;
		float cur = smoothstep(-0.03, 0.03, h) * exp(-max(h, 0.0) * (4.2 + fk)) * (0.15 + 1.2 * st * st);
		c += mix(B, A, clamp(h * 3.6 + 0.1 * fk, 0.0, 1.0)) * cur * (0.13 + 0.26 * rise + 0.10 * pulse.y);
	}
	// somebody is dreaming all this
	vec2 at = tall > 0.5 ? vec2(0.905, 0.075) : vec2(0.108, 0.122);
	float R = tall > 0.5 ? 0.118 : 0.128;                     // as a part of the height of the picture
	float side = tall > 0.5 ? 0.8 : 1.77778;
	float breath = sin(t * 0.62);
	vec2 m = (q - at) * vec2(side, 1.0) + vec2(0.0, 0.0022 * breath);
	float far = length(m) / R;
	c += (C * 0.55 + A * 0.30) * (exp(-max(far - 0.9, 0.0) * 2.1) * 0.34 + exp(-max(far - 0.9, 0.0) * 0.55) * 0.075) * (0.85 + 0.25 * rise + 0.12 * pulse.x);
	vec2 mq = m / (R * 2.24 * (1.0 + 0.010 * breath)) + 0.5;
	if (mq.x > 0.0 && mq.x < 1.0 && mq.y > 0.0 && mq.y < 1.0) {
		float a = texture(disc, mq).r;
		c = mix(c, l1(moon, mq, 2.0) * mix(vec3(1.0, 0.90, 0.86), C, 0.35) * (0.72 + 0.22 * rise + 0.06 * breath), a);
	}
	// a sea of clouds, and it does move
	float near = smoothstep(hz, 1.0, q.y);
	vec2 e = q + vec2(sin(t * 0.050 + q.y * 2.0) * 0.016 * near + sin(t * 0.021) * 0.004, sin(t * 0.17 + q.x * 5.0) * 0.0035 * near);
	float cov = texture(cover, e).r;
	c *= 1.0 - cov;
	c += l1(key, e, 0.4) * mix(vec3(0.52, 0.44, 1.0), C, 0.22) * (0.66 + 0.34 * rise);
	c += l1(rim, e, 0.15) * mix(A, vec3(1.0, 0.22, 0.62), 0.45) * (2.4 + 1.8 * rise + 0.8 * pulse.x);
	c += l1(air, e, 0.08) * mix(vec3(0.34, 0.16, 0.92), B, 0.10) * (1.9 + 0.8 * rise);
	// what hangs in it
	float who = thread(q);
	vec2 o = vec2(0.0);
	if (who > 0.5) {
		float f = who * 2.399;
		o = vec2(sin(t * 0.31 + f) * 0.0030, sin(t * (0.47 + 0.05 * who) + f * 1.7) * 0.0065);
		if (who == 1.0) { o.y += 0.006 * sin(t * 0.55 - (q.x - 0.7) * 9.0); }                  // it swims
		if (who == 2.0) { o += vec2(0.006 * sin(t * 0.8 + q.y * 40.0), 0.004 * sin(t * 1.7 + q.x * 60.0)); }
		if (who == 4.0) { o.y += 0.004 * sin(t * 0.9 + q.x * 14.0); }
	}
	// (.. and nothing comes over from its neighbour's thread)
	vec2 w = q + o;
	if (thread(w) == who) {
		float a = texture(there, w).r;
		c *= 1.0 - a;
		c += l3(things, w, 2.0) * vec3(0.60, 0.55, 0.92) * (0.52 + 0.20 * rise);
		c += l1(shine, w, 6.0) * mix(vec3(1.0, 0.62, 0.26), C, 0.25) * (0.60 + 0.55 * rise + 0.20 * pulse.x);
	}
	// bubbles. In a dream one can breathe those
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 4.0 : 7.5;
		vec2 g = p * s + vec2(sin(t * 0.3 + p.y * 3.0) * 0.12, -t * 0.10) + float(k) * 3.3;
		vec2 i = floor(g);
		float h = h12(i);
		vec2 f = fract(g) - 0.5 - (vec2(h12(i + 1.0), h12(i + 2.0)) - 0.5) * 0.5;
		float sz = 0.05 + 0.11 * h12(i + 5.0);
		float d = length(f);
		float b = step(0.70, h) * ((1.0 - smoothstep(0.0, 0.016, abs(d - sz))) * 0.30 + (1.0 - smoothstep(0.0, sz, d)) * 0.05 + smoothstep(0.028, 0.0, length(f - vec2(-0.35, 0.35) * sz)) * 0.8);
		c += mix(C, B, h12(i + 7.0)) * b * 0.20;
	}
	c += C * motes(p, 17.0, vec2(0.02, 0.05), 8.0, 0.045) * 0.35;
	c *= 1.0 + 0.8 * flash;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
