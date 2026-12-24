shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Oh.
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	vec3 zen = vec3(0.03, 0.42, 1.05);
	vec3 mid = vec3(1.30, 0.72, 0.42);
	vec3 low = vec3(1.7, 0.98, 0.26);
	vec3 c = mix(mid, zen, smoothstep(-0.02, 0.52, p.y + (nz(p * 0.3).r - 0.5) * 0.10));
	c = mix(low, c, smoothstep(-0.30, 0.16, p.y));
	c *= 1.05;
	vec2 sc = vec2(0.0, 0.05 + 0.07 * rise);
	vec2 m = p - sc;
	float r = length(m);
	float ang = atan(m.y, m.x);
	float R = 0.42;
	// rays: thirty-four of them, of course
	float ray = smoothstep(-0.15, 0.55, sin(ang * 17.0 + t * 0.05) + 0.35 * sin(ang * 21.0 - t * 0.031));
	c += vec3(1.0, 0.80, 0.42) * ray * exp(-max(r - R, 0.0) * 2.1) * (0.60 + 0.16 * pulse.x + 0.2 * flash);
	c += vec3(1.0, 0.62, 0.30) * exp(-max(r - R, 0.0) * 5.5) * 0.75;
	float disc = 1.0 - smoothstep(R - 0.004, R + 0.004, r);
	vec3 sunc = mix(vec3(1.0, 0.70, 0.22) * 1.9, vec3(1.0, 0.93, 0.62) * 3.4, smoothstep(R, 0.0, r));
	c = mix(c, sunc, disc);
	// clouds, lit from inside the morning
	for (int k = 0; k < 5; k++) {
		float fk = float(k);
		float sc1 = 3.4 - fk * 0.32;
		float x = p.x * sc1 + fk * 5.37 + t * 0.018 * (fk * 0.6 + 1.0);
		float hgt = 0.0;
		float base = wander(p.x * 0.33 + fk * 0.37 + t * 0.002, 0.17 * fk + 0.05, 3, vec4(1.0, 0.0, 0.0, 0.0)) * 0.42;
		float ci = floor(x);
		for (int j = -1; j <= 1; j++) {
			float id = ci + float(j);
			float rr = 0.52 + 0.42 * h11(id + fk * 31.0);
			float dx = x - (id + 0.5 + 0.5 * (h11(id * 1.7 + fk) - 0.5));
			hgt = max(hgt, sqrt(max(rr * rr - dx * dx, 0.0)) / sc1 * 0.86);
		}
		float x2 = x * 3.1 + 7.0;
		float c2 = floor(x2);
		for (int j = -1; j <= 1; j++) {
			float id = c2 + float(j);
			float rr = 0.50 + 0.40 * h11(id + fk * 17.0);
			float dx = x2 - (id + 0.5 + 0.4 * (h11(id * 2.3 + fk) - 0.5));
			hgt += 0.45 * max(0.0, sqrt(max(rr * rr - dx * dx, 0.0)) / (sc1 * 3.1)) * 0.6;
		}
		float y = -0.16 - fk * 0.115 + base * (1.0 - 0.1 * fk) + hgt;
		y -= 0.16 * exp(-p.x * p.x * 9.0) * (1.0 - fk * 0.12);
		float d = y - p.y;
		float a = smoothstep(0.0, 0.006, d);
		vec3 top = mix(vec3(1.0, 0.93, 0.80), vec3(1.0, 0.74, 0.60), fk * 0.20) * 2.2;
		vec3 und = mix(vec3(1.0, 0.60, 0.50), vec3(0.72, 0.40, 0.66), fk * 0.24) * 1.15;
		vec3 cc = mix(top, und, smoothstep(0.0, 0.17, d));
		cc += vec3(1.0, 0.86, 0.60) * exp(-d * 70.0) * 0.7;
		cc += vec3(1.0, 0.75, 0.40) * exp(-r * 2.4) * 0.5;
		c = mix(c, cc, a * (0.92 - 0.05 * fk));
	}
	// birds
	for (int k = 0; k < 7; k++) {
		float fk = float(k);
		float cyc = t * (0.018 + 0.004 * h11(fk)) + h11(fk + 5.0);
		vec2 b = vec2(fract(cyc) * 2.4 - 1.2, 0.20 + 0.22 * h11(fk + 2.0) + 0.03 * sin(t * 0.4 + fk));
		vec2 q = (p - b) / (0.014 + 0.010 * h11(fk + 3.0));
		float fl = 0.35 + 0.45 * sin(t * 6.0 + fk * 2.0);
		float ax = abs(q.x);
		float yy = q.y - ax * fl + ax * ax * 0.38;
		float bd = (1.0 - smoothstep(0.10, 0.24, abs(yy) + max(ax - 1.35, 0.0) * 2.0));
		c = mix(c, vec3(0.32, 0.12, 0.30), clamp(bd, 0.0, 1.0) * 0.85);
	}
	c += vec3(1.0, 0.95, 0.8) * motes(p, 11.0, vec2(0.10, 0.06), 4.0, 0.05) * 0.8;
	c += vec3(1.0, 0.8, 0.5) * flash * 0.12;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
