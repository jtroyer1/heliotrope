shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// The sun is still there. Something is standing in front of it, and the sea is not itself.
// Somebody has rowed out, and holds a lamp up. Two of them, then, with the one on the rock.
uniform sampler2D key : filter_linear, repeat_disable;       // what is left of the daylight
uniform sampler2D rim : filter_linear, repeat_disable;       // the ring round the sun, from behind
uniform sampler2D zapl : filter_linear, repeat_disable;      // lightning in the clouds on the left
uniform sampler2D zapr : filter_linear, repeat_disable;      // .. and on the right
uniform sampler2D lamp : filter_linear, repeat_disable;
uniform sampler2D cover : filter_linear, repeat_disable;     // whatever is in front of the sky
uniform sampler2D wave : filter_linear, repeat_disable;      // water, and a boat
uniform float roll = 0.0;                                    // the deck you stand on is not level

const vec4 SUN = vec4(0.5, 0.330, 0.37, 0.57);               // where, how large (in heights), and the horizon
const vec4 SUN_T = vec4(0.5, 0.400, 0.285, 0.60);
const vec2 TOWER = vec2(0.7762, 0.2848);
const vec2 TOWER_T = vec2(0.9173, 0.4070);

// where a bolt is at height y, and where the branch that leaves it is
float way(float y, float id) {
	return (nz(vec2(y * 0.55, id * 0.137)).r - 0.5) * 0.42 + (nz(vec2(y * 1.7, id * 0.31)).g - 0.5) * 0.10;
}
float fork(float y, float id) {
	return way(y, id) + max(y - 0.24, 0.0) * 0.8 * (h11(id + 2.0) - 0.5) * 2.0 + (nz(vec2(y * 1.9, id * 0.7)).r - 0.5) * 0.06 * smoothstep(0.24, 0.34, y);
}
float off(float x, float a, float b, float dy) {
	float s = (b - a) / dy;
	return abs(x - a) / sqrt(1.0 + s * s);
}

void fragment() {
	float t = TIME;
	float shape = tall > 0.5 ? 0.8 : 1.77778;
	vec4 S = tall > 0.5 ? SUN_T : SUN;
	vec2 T = tall > 0.5 ? TOWER_T : TOWER;
	vec2 q = see(UV, 1.0);
	// the horizon does not hold still
	float r0 = roll;
	vec2 o = (q - vec2(0.5, S.w)) * vec2(shape, 1.0);
	o = mat2(vec2(cos(r0), sin(r0)), vec2(-sin(r0), cos(r0))) * o * (1.0 - 0.55 * abs(r0)) * 0.985;
	q = o / vec2(shape, 1.0) + vec2(0.5, S.w);

	// the sea lifts and drops, more so the nearer it is
	float deep = max(q.y - S.w, 0.0);
	float wet = texture(wave, q).r * smoothstep(0.0, 0.05, deep);
	vec2 h = vec2(sin(t * 0.9 + q.x * 7.0 + deep * 9.0) * 0.6 + sin(t * 1.53 - q.x * 4.0 + 1.7) * 0.4, sin(t * 0.72 + q.x * 3.5 + deep * 12.0) * 0.65 + sin(t * 1.27 + q.x * 9.0) * 0.35);
	vec2 sway = h * vec2(0.010, 0.020) * smoothstep(0.0, 0.35, deep) * (0.6 + 0.6 * rise);
	q += sway * wet;

	// lightning: when, on which side, and where it comes down
	float left = 0.0;
	float right = 0.0;
	float bolt = 0.0;
	for (int k = 0; k < 2; k++) {
		float rate = 0.42 + 0.27 * float(k);
		float id = floor(t * rate) + float(k) * 91.0;
		float ph = fract(t * rate) / rate;
		if (h11(id) < 0.52) { continue; }
		float env = exp(-ph * 6.5) + 0.65 * exp(-abs(ph - 0.23) * 26.0) + 0.35 * exp(-abs(ph - 0.41) * 30.0);
		float side = h11(id + 0.5) < 0.5 ? -1.0 : 1.0;
		if (side < 0.0) { left += env; } else { right += env; }
		if (h11(id + 0.8) < 0.35) { continue; }             // some of it stays up there
		float bx = side * (0.24 + 0.17 * h11(id + 0.3)) * (tall > 0.5 ? 0.62 : 1.0);
		float x = (q.x - 0.5 - bx) * shape;
		float at = way(q.y, id);
		float d = off(x, at, way(q.y + 0.004, id), 0.004);
		float in_ = smoothstep(0.10, 0.22, q.y) * step(q.y, S.w + 0.004);
		bolt += (exp(-d * 620.0) * 3.2 + exp(-d * 60.0) * 0.35 + exp(-d * 11.0) * 0.10) * env * in_;
		float br = off(x, fork(q.y, id), fork(q.y + 0.004, id), 0.004);
		bolt += exp(-br * 800.0) * 1.3 * env * in_ * smoothstep(0.24, 0.27, q.y) * smoothstep(S.w - 0.06, S.w - 0.14, q.y);
	}
	left += pulse.w * 0.8 + flash * 0.3;
	right += pulse.w * 0.8 + flash * 0.3;

	vec3 A = lux(c_a);
	vec3 B = lux(c_b);
	vec3 C = lux(c_c);
	vec3 K = lux(c_sky);

	// behind everything: a black sun, and what still gets past it
	vec2 m = (q - S.xy) * vec2(shape, 1.0);
	float r = length(m);
	float ang = atan(m.y, m.x);
	float R = S.z * 0.80;
	float edge = max(r - R, 0.0) / R;
	float cor = nz(vec2(ang / 6.28318 * 2.0, r * 0.35 - t * 0.012)).r * 0.6 + nz(vec2(ang / 6.28318 * 6.0, r * 0.25 - t * 0.02)).g * 0.4;
	float ring = smoothstep(R - 0.0015, R + 0.0015, r);
	vec3 sky = K * (0.016 + 0.05 * exp(-edge * 2.0)) + K * 0.02 * nz(q * vec2(1.2, 0.8) + vec2(t * 0.006, 0.0)).r;
	sky += mix(vec3(1.0, 0.92, 0.88), B, smoothstep(0.0, 0.22, edge)) * (exp(-edge * 75.0) * 3.4 + exp(-edge * 6.5) * cor * cor * 1.5) * ring * (0.72 + 0.35 * pulse.y);
	// one bead of it, where there is a valley in whatever that is
	sky += vec3(1.0, 0.95, 0.9) * exp(-length(m - R * vec2(0.62, -0.785)) * 42.0) * 1.6 * (0.7 + 0.5 * rise);
	sky *= mix(0.05, 1.0, max(ring, 0.0));

	float cov = texture(cover, q).r;
	vec3 c = sky * (1.0 - cov);
	float over = 1.0 - smoothstep(0.0, 0.02, q.y - S.w);
	c += l1(key, q, 0.16) * mix(K, C, 0.4) * mix(2.6, 1.55, over);
	float rm = l1(rim, q, 0.6);
	c += rm * mix(mix(vec3(0.9, 0.72, 0.66), B, 0.45), C * 1.3, 1.0 - over) * (0.95 + 0.30 * pulse.y);
	vec3 Z = mix(A, vec3(0.75, 0.86, 1.0), 0.5);
	c += Z * (l1(zapl, q, 60.0) * left + l1(zapr, q, 60.0) * right) * 0.052;
	c += Z * bolt * (1.0 - cov * 0.55) * 1.1;

	// the lamps: the one on the rock goes round, whoever is looking
	float lum = l1(lamp, q, 6.0);
	vec3 L = vec3(1.0, 0.80, 0.50);
	c += L * lum * (1.35 + 0.75 * rise) * (0.92 + 0.08 * sin(t * 7.0 + q.x * 20.0));
	vec2 e = (q - T) * vec2(shape, 1.0);
	float a = t * 0.62;
	float far = length(e);
	float air = 0.55 + 0.75 * nz(q * vec2(2.4, 1.6) + vec2(t * 0.03, 0.0)).r;
	for (int k = 0; k < 2; k++) {
		// two beams that turn: wide and pale when they come this way, a streak when they point aside
		float th = a + float(k) * 3.14159;
		float toward = sin(th);
		float x = cos(th);
		vec2 dir = normalize(vec2(x, 0.07 * toward));
		float along = dot(e, dir);
		float across = abs(dot(e, vec2(-dir.y, dir.x)));
		float w = 0.006 + max(along, 0.0) * mix(0.050, 0.17, smoothstep(0.2, 1.0, abs(toward)));
		float beam = smoothstep(0.0, 0.02, along) * exp(-pow(across / w, 2.0) * 1.6) * exp(-along * mix(0.9, 2.6, abs(toward))) * abs(x);
		c += L * beam * air * 0.62 * (0.65 + 0.6 * rise);
		// and once in every round it looks straight at you
		float you = pow(max(toward, 0.0), 26.0);
		c += L * you * (exp(-far * 26.0) * 2.2 + exp(-far * 5.0) * 0.30 + exp(-abs(e.y) * 220.0) * exp(-abs(e.x) * 3.5) * 0.5);
	}

	// rain, slanted the way the table is being pushed
	vec2 p = o;
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 52.0 : 96.0;
		vec2 u = vec2((p.x + p.y * (0.20 + 0.10 * sin(t * 0.21))) * s, -p.y * 3.4 + t * (7.5 - 2.0 * float(k)));
		float col = floor(u.x);
		u.y += h11(col) * 13.0;
		float g = h12(vec2(col, floor(u.y)));
		float st = step(0.82, g) * (1.0 - smoothstep(0.015, 0.10, abs(fract(u.x) - 0.5))) * smoothstep(0.0, 0.5, fract(u.y)) * smoothstep(1.0, 0.92, fract(u.y));
		c += C * st * (k == 0 ? 0.055 : 0.03) * (1.0 + (left + right) * 3.0);
	}
	c += B * flash * 0.02;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
