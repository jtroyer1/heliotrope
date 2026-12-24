shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Five directions of wave make a floor that never repeats. A wheel is turning on it.
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	vec2 m = p - vec2(0.0, 0.05);
	float r = length(m);
	float ang = atan(m.y, m.x);
	vec3 c = mix(c_deep * 0.75, c_base * 0.40, smoothstep(0.1, 1.0, r));
	float q = 0.0;
	for (int i = 0; i < 5; i++) {
		float a = float(i) * TAU_ / 10.0 + 0.3141;
		q += cos(dot(m, vec2(cos(a), sin(a))) * 46.0 + t * 0.16);
	}
	float v = q * 0.2;
	float e = abs(fract(v * 2.5 + 0.12) - 0.5);
	c += mix(c_sky, c_ink, 0.35) * (1.0 - smoothstep(0.02, 0.09, e)) * 0.16 * smoothstep(0.15, 0.8, r);
	c += c_a * smoothstep(0.62, 0.95, v) * 0.55 * (0.4 + 0.6 * pulse.x);
	// the wheel: straight lines, every one of them, pretending to be flowers
	float hot = fract(t * 0.5) * 6.5 - 0.5;
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		float nn = k < 2 ? 10.0 : 20.0;
		float dir = mod(fk, 2.0) < 0.5 ? 1.0 : -1.0;
		float rho = 0.235 + 0.120 * fk;
		float outer = rho * (k < 2 ? 1.45 : 1.24);
		float w = TAU_ / nn;
		float a0 = ang + dir * t * 0.045 * (1.0 + fk * 0.10);
		float fa = mod(a0 + w * 0.5, w) - w * 0.5;
		float star = 9.0;
		float over = 0.0;
		for (int j = -3; j <= 3; j++) {
			float sd = abs(r * cos(fa + float(j) * w) - rho);
			over += 1.0 - smoothstep(0.0, 0.0045, sd);
			star = min(star, sd);
		}
		float inside = smoothstep(rho - 0.002, rho, r) * (1.0 - smoothstep(outer - 0.01, outer, r));
		vec3 col = k == 0 ? c_b : (k == 1 ? c_a : (k == 2 ? c_ink : (k == 3 ? c_a : c_ink)));
		float chase = exp(-abs(fk - hot) * 1.5);
		float on = 0.20 + 0.50 * smoothstep(fk - 0.5, fk + 0.5, rise * 5.0) + chase * 0.75;
		float ln = 1.0 - smoothstep(0.0010, 0.0034, star);
		c += col * ln * on * inside;
		c += col * exp(-star * 90.0) * 0.10 * on * inside;
		// a bead wherever two lines agree
		c += mix(col, vec3(1.0), 0.4) * smoothstep(1.05, 1.7, over) * inside * (0.35 + 1.4 * chase);
		c += mix(col, c_sky, 0.4) * (1.0 - smoothstep(0.0008, 0.0030, abs(r - outer - 0.012))) * 0.30 * on;
	}
	c += c_c * motes(p, 13.0, vec2(0.0), 2.0, 0.035) * 0.7;
	c += c_a * flash * 0.10;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
