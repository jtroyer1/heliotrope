shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Babel. Every cloud is the same cloud, every field is the same field, and everybody
// walks in step to the same address.
//
// Wherever somebody has been let go, the colour comes back in a circle, and what was
// there all the time is a plain between two rivers on a working day, with everyone
// talking at once.
uniform sampler2D hello_tex : filter_linear_mipmap, repeat_enable;
uniform vec4 zone = vec4(0.5, 0.5, -1.0, 0.0);      // how far that has got: centre uv, radius, heat
uniform float floors = 7.0;                         // how much of the tower is standing

float puffs(vec2 p, float sc, float seed, float t) {
	float x = p.x * sc + seed * 5.37 + t;
	float ci = floor(x);
	float h = 0.0;
	for (int j = -1; j <= 1; j++) {
		float id = ci + float(j);
		float r = 0.50 + 0.42 * h11(id + seed * 31.0);
		float dx = x - (id + 0.5 + 0.5 * (h11(id * 1.7 + seed) - 0.5));
		h = max(h, sqrt(max(r * r - dx * dx, 0.0)) / sc * 0.80);
	}
	return h;
}

vec3 plain(vec2 p) {
	float t = TIME;
	float hz = 0.085;
	vec3 zen = vec3(0.01, 0.36, 0.78);
	vec3 mid = vec3(0.22, 0.95, 1.05);
	vec3 low = vec3(1.75, 1.22, 0.66);
	vec3 c = mix(mid, zen, smoothstep(0.14, 0.56, p.y));
	c = mix(low, c, smoothstep(hz - 0.02, hz + 0.20, p.y));
	// the sun, as they used to carve it: four points, and water between them
	vec2 sc = vec2(0.0, 0.30);
	vec2 m = p - sc;
	float r = length(m);
	float ang = atan(m.x, m.y);
	float R = 0.265;
	c += vec3(1.0, 0.85, 0.50) * exp(-max(r - R, 0.0) * 3.6) * (0.55 + 0.12 * pulse.x + 0.3 * flash);
	// what everybody is saying, and every ring of them turns its own way
	float dr = 0.062;
	float rr = (r - R - 0.030) / dr;
	float ring = floor(rr);
	if (ring >= 0.0 && ring < 9.0) {
		float mid_r = R + 0.030 + (ring + 0.5) * dr;
		float n = max(1.0, floor(TAU_ * mid_r / (16.0 * dr) + 0.5));
		float own = (mod(ring, 2.0) < 0.5 ? 1.0 : -1.0) * (0.020 + 0.012 * h11(ring + 3.0));
		float turn = t * own + h11(ring) * 3.0;
		float u = ang / TAU_ * n + turn;
		float row = floor(h11(ring + 11.0) * 16.0);
		vec2 q = vec2(u, (row + 1.0 - fract(rr)) / 16.0);
		vec2 gx = vec2(dFdx(ang / TAU_ * n), dFdx(-rr / 16.0));
		vec2 gy = vec2(dFdy(ang / TAU_ * n), dFdy(-rr / 16.0));
		if (abs(ang) > 3.0) { gx.x = 0.004; gy.x = 0.004; }
		float w = textureGrad(hello_tex, q, gx, gy).r;
		float clear = 1.0 - 0.72 * smoothstep(0.46, 0.60, abs(p.x));
		c = mix(c, vec3(1.7, 1.45, 0.95), w * (0.34 + 0.34 * rise + 0.25 * flash) * clear * smoothstep(hz, hz + 0.05, p.y));
	}
	float star = abs(sin(ang * 2.0));
	float wave = 0.5 + 0.5 * sin(r * 70.0 - ang * 0.0 + 2.2 * cos(ang * 8.0) - t * 0.6);
	float disc = 1.0 - smoothstep(R - 0.003, R + 0.003, r);
	vec3 sunc = mix(vec3(1.0, 0.72, 0.24) * 2.0, vec3(1.0, 0.94, 0.66) * 3.0, smoothstep(R, 0.0, r));
	float pt = smoothstep(0.02, -0.02, star * r - (R - r) * 0.42);
	sunc = mix(sunc * (0.80 + 0.24 * wave), vec3(1.0, 0.97, 0.80) * 3.2, pt);
	c = mix(c, sunc, disc);
	// far hills
	float hill = hz + 0.018 + 0.030 * wander(p.x * 0.55 + 0.2, 0.31, 3, vec4(1.0, 0.0, 0.0, 0.0)) + 0.012 * wander(p.x * 1.9, 0.62, 3, vec4(0.0, 1.0, 0.0, 0.0));
	c = mix(c, vec3(0.55, 0.92, 1.05), smoothstep(0.003, -0.003, p.y - hill) * 0.75);
	// clouds stand on the horizon
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float base = hz + 0.150 - 0.060 * fk;
		float h = puffs(p, 4.6 - fk * 0.5, fk + 2.0, t * 0.010 * (1.0 + fk * 0.5)) * 0.72 * smoothstep(-0.05, 0.25, wander(p.x * 0.5 + fk * 0.31 + t * 0.001, 0.2 + 0.2 * fk, 4, vec4(0.0, 1.0, 0.0, 0.0)) + 0.14);
		float d = base + h - p.y;
		float a = smoothstep(0.0, 0.006, d) * smoothstep(-0.028, 0.012, p.y - base + 0.03);
		vec3 cc = mix(vec3(2.1, 1.95, 1.65), vec3(0.75, 1.10, 1.18), smoothstep(0.0, 0.11, d));
		c = mix(c, cc, a * 0.80);
	}
	// the plain. Farther is higher, so that is where the fields get small
	if (p.y < hz) {
		float z = 1.0 / (hz - p.y + 0.10);
		vec2 g = vec2(p.x * z, z);
		float px = fwidth(g.x) + fwidth(g.y);
		vec2 plot = g * vec2(3.4, 3.0);
		plot.x += 0.45 * floor(plot.y) + 0.10 * sin(g.y * 3.0);
		vec2 id = floor(plot);
		vec2 f = fract(plot);
		float h = h12(id + 3.0);
		vec3 land = mix(vec3(1.02, 0.72, 0.32), vec3(0.50, 0.70, 0.24), smoothstep(0.35, 0.62, h));
		land = mix(land, vec3(0.16, 0.58, 0.42), step(0.80, h));
		float far = smoothstep(7.5, 2.0, z);
		float rows = 0.5 + 0.5 * sin((h12(id + 9.0) > 0.5 ? f.x : f.y) * 50.0);
		land *= 1.0 - 0.20 * rows * far * smoothstep(0.05, 0.015, px);
		float hedge = smoothstep(0.07, 0.03, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		land = mix(land, vec3(0.34, 0.80, 0.84), hedge * 0.70 * far);
		land *= 1.30;
		// two rivers
		for (int k = 0; k < 2; k++) {
			float s = k == 0 ? -1.0 : 1.0;
			float x = s * (0.62 + 0.20 * z) + 0.20 * sin(z * 1.9 + s * 2.0) + 0.05 * sin(z * 5.1);
			float w = 0.085 + 0.012 * z;
			float d = abs(g.x - x);
			float glint = pow(0.5 + 0.5 * sin(g.y * 40.0 + g.x * 14.0 - t * 2.0 + 5.0 * nz(g * 0.5).r), 6.0);
			land = mix(land, vec3(1.25, 1.02, 0.60), smoothstep(w + 0.055, w + 0.010, d) * 0.7);
			land = mix(land, mix(vec3(0.05, 0.58, 0.86), vec3(1.8, 1.6, 1.15), glint * 0.5 + 0.30 * smoothstep(2.5, 9.0, z)), smoothstep(w, w - 0.02, d));
		}
		// every road there is, and people on it
		vec2 gate = vec2(0.375, -0.015);
		float gz = 1.0 / (hz - gate.y + 0.10);
		vec2 q = g - vec2(gate.x * gz, gz);
		float d = length(q);
		float a = atan(q.x, -q.y) / TAU_ * 17.0;
		a += 0.16 * sin(d * 1.7 + floor(a + 0.5) * 2.0) * smoothstep(0.0, 1.0, d);
		float lane = floor(a);
		float way = abs(fract(a) - 0.5) * d * TAU_ / 17.0;
		float road = smoothstep(0.052, 0.036, way) * smoothstep(0.1, 0.5, d);
		land = mix(land, vec3(1.75, 1.42, 0.92), road * 0.85);
		float walk = d * 8.0 + t * (0.55 + 0.30 * h11(lane + 2.0)) + h11(lane) * 9.0;
		float who = h12(vec2(floor(walk), lane));
		float body = smoothstep(0.30, 0.20, length(vec2(fract(walk) - 0.5, (way - 0.012) * 8.0)));
		vec3 robe = who > 0.80 ? vec3(1.5, 0.30, 0.12) : (who > 0.55 ? vec3(0.08, 0.20, 0.75) : vec3(0.45, 0.16, 0.10));
		land = mix(land, robe, body * step(0.42, who) * smoothstep(0.1, 0.5, d));
		// haze
		land = mix(land, vec3(1.40, 1.20, 0.88), smoothstep(3.6, 10.0, z) * 0.85);
		c = mix(c, land, smoothstep(0.0, 0.004, hz - p.y));
	}
	// birds, going the same way because they feel like it
	for (int k = 0; k < 9; k++) {
		float fk = float(k);
		vec2 lead = vec2(fract(t * 0.013 + 0.2) * 2.6 - 1.3, 0.36 + 0.03 * sin(t * 0.2));
		float s = mod(fk, 2.0) < 0.5 ? 1.0 : -1.0;
		vec2 b = lead + vec2(-0.034 * ceil(fk * 0.5), s * 0.020 * ceil(fk * 0.5));
		vec2 q = (p - b) / 0.0125;
		float fl = 0.35 + 0.45 * sin(t * 7.0 + fk * 0.6);
		float ax = abs(q.x);
		float yy = q.y - ax * fl + ax * ax * 0.38;
		c = mix(c, vec3(2.0, 1.95, 1.8), clamp(1.0 - smoothstep(0.12, 0.28, abs(yy) + max(ax - 1.35, 0.0) * 2.0), 0.0, 1.0) * 0.9);
	}
	c += vec3(1.0, 0.9, 0.6) * flash * 0.12;
	return c * 0.92;
}

// ------------------------------------------------------------------ the company
const float N = 9.0;          // storeys you can see
const float ARCH = 26.0;      // windows, once round

float cloud(vec2 q) {
	// one cloud. There is only one
	float d = length(q * vec2(1.0, 1.15) - vec2(-0.050, 0.010)) - 0.030;
	d = min(d, length(q - vec2(-0.008, 0.026)) - 0.041);
	d = min(d, length(q - vec2(0.044, 0.012)) - 0.031);
	d = min(d, max(abs(q.y + 0.004) - 0.016, abs(q.x) - 0.062));
	return max(d, -q.y - 0.019);
}

float logo(vec2 q) {
	// the sign they have all agreed on
	return min(max(abs(q.x) - 0.56, abs(abs(q.y) - 0.25) - 0.125), 9.0);
}

vec3 company(vec2 p, float px) {
	float t = TIME;
	float hz = 0.06;
	vec3 high = vec3(0.50, 0.55, 0.60);
	vec3 low = vec3(0.86, 0.885, 0.90);
	vec3 c = mix(low, high, smoothstep(hz, 0.55, p.y));
	// the sun has been replaced
	vec2 sc = vec2(min(0.60, 0.40 * aspect), 0.355);
	vec2 m = (p - sc) / 0.072;
	float disc = smoothstep(px, -px, (length(m) - 1.0) * 0.072);
	c = mix(c, vec3(1.35, 1.40, 1.45), exp(-max(length(m) - 1.0, 0.0) * 1.5) * 0.35);
	c = mix(c, vec3(0.10, 0.30, 0.72), disc);
	c = mix(c, vec3(1.55), smoothstep(px, -px, logo(m) * 0.072) * disc);
	// clouds, in rows
	vec2 cell = vec2(0.250, 0.115);
	vec2 q = p - vec2(t * 0.010, hz + 0.045);
	float row = floor(q.y / cell.y);
	if (row >= 0.0) {
		q.x += mod(row, 2.0) * cell.x * 0.5;
		vec2 f = (fract(q / cell) - 0.5) * cell;
		float d = cloud(f);
		c = mix(c, mix(vec3(0.74, 0.78, 0.82), vec3(1.10, 1.13, 1.16), smoothstep(-0.020, 0.040, f.y)), smoothstep(px, -px, d) * 0.80);
	}
	// the ground: one field, as often as it takes, and everybody on it going the same way
	if (p.y < hz) {
		float z = 1.0 / (hz - p.y + 0.085);
		vec2 g = vec2(p.x * z, z * 1.15);
		vec2 w = fwidth(g);
		vec2 f = abs(fract(g * 1.6) - 0.5);
		vec2 aa = w * 1.6;
		float edge = max(smoothstep(0.5 - 0.055 - aa.x, 0.5 - 0.055 + aa.x, f.x), smoothstep(0.5 - 0.055 - aa.y, 0.5 - 0.055 + aa.y, f.y));
		float far = smoothstep(1.0, 0.25, aa.y);
		vec3 land = mix(vec3(0.62, 0.655, 0.69), vec3(0.50, 0.535, 0.575), smoothstep(0.5 - 0.17, 0.5 - 0.17 - max(aa.x, 0.02), max(f.x, f.y)) * far);
		land = mix(land, vec3(0.80, 0.83, 0.85), edge * 0.9);
		// on every road, one step at a time
		float walk = g.y * 6.4 + floor(t * 1.733) + smoothstep(0.0, 0.35, fract(t * 1.733));
		vec2 h = vec2((fract(g.x * 1.6) - 0.5), (fract(walk) - 0.5) * 0.25);
		h.x = abs(h.x) - 0.5;
		float who = smoothstep(0.050, 0.034, length(h * vec2(1.0, 0.9)));
		land = mix(land, vec3(0.20, 0.23, 0.27), who * far);
		c = mix(land, low, smoothstep(4.0, 11.0, z));
	}
	// and there it is
	float wide = smoothstep(0.75, 1.25, aspect);
	vec2 at = vec2(mix(0.0, -0.30 * aspect, wide), hz - 0.115);
	vec2 k = (p - at) / mix(0.60, 0.80, wide);
	float gone = (7.0 - floors);
	k.y += gone * 0.082;
	vec3 wall = c;
	float hit = 0.0;
	float base = -0.02;
	for (int i = 0; i < int(N); i++) {
		float fi = float(i);
		float H = 0.082 * (1.0 - 0.030 * fi);
		float R = 0.375 * pow(1.0 - fi / (N + 1.4), 0.92);
		float x = k.x / R;
		if (abs(x) < 1.0) {
			float s = asin(x);                         // -pi/2 .. pi/2, left to right
			float sag = sqrt(1.0 - x * x) * R * 0.155;
			float lean = (s / PI) * H * 0.92;          // it is one ramp, all the way up
			float y0 = base - sag + lean;
			float y1 = base + H - sag + lean;
			float back = base + H + sag + lean;
			float n = s / TAU_ * ARCH;
			float light = 0.62 + 0.38 * cos(s + 0.75);
			vec3 stone = mix(vec3(0.42, 0.455, 0.50), vec3(0.80, 0.83, 0.86), light * light);
			if (k.y > y1 && k.y < back) {
				wall = vec3(0.90, 0.925, 0.945) * (0.70 + 0.30 * light);   // the ramp itself
				hit = 1.0;
			} else if (k.y >= y0 && k.y <= y1) {
				float v = (k.y - y0) / H;
				vec2 a = vec2(fract(n) - 0.5, v);
				float ex = max(fwidth(n), 0.001);
				float ey = px / H;
				// two rows of windows
				float r2 = v * 2.25;
				float fl = floor(min(r2, 1.0));
				vec2 b = vec2(a.x, r2 - fl);
				float top_ = b.y - 0.52;
				float d = top_ > 0.0 ? length(vec2(b.x, top_ * 0.62)) - 0.27 : abs(b.x) - 0.27;
				d = max(d, 0.14 - b.y);
				float hole = smoothstep(ex + ey, -(ex + ey), d) * step(r2, 2.0) * smoothstep(0.55, 0.20, ex);
				// they come on together and they go off together
				float beat_ = step(0.5, fract(t * 0.4333 + 0.125 * fl));
				vec3 room = mix(vec3(0.24, 0.27, 0.32), vec3(1.55, 1.62, 1.70), beat_ * 0.72);
				wall = mix(stone, room, hole);
				float band = smoothstep(ey, -ey, abs(v - 0.955) - 0.045);
				wall = mix(wall, vec3(1.0, 1.02, 1.04) * (0.62 + 0.38 * light), band);
				wall *= mix(0.80, 1.0, smoothstep(0.0, 0.30, v));
				hit = 1.0;
			}
		}
		base += H;
	}
	// farther up is farther into the fog, and it stands in some
	float foot = smoothstep(hz - 0.17, hz - 0.03, p.y);
	c = mix(c, mix(wall, low, 0.30 + 0.25 * smoothstep(0.1, 0.5, p.y)), hit * step(0.5, floors + 0.5) * foot);
	return c + flash * 0.10;
}

void fragment() {
	vec2 p = space(UV);
	float px = 1.4 * fwidth(p.y);
	float d = zone.z - length((UV - zone.xy) * vec2(aspect, 1.0));
	float inside = smoothstep(-0.004, 0.004, d);
	vec3 c = vec3(0.0);
	if (inside < 1.0) { c += company(p, px) * (1.0 - inside); }
	if (inside > 0.0) { c += plain(p) * inside; }
	c += vec3(1.0, 0.86, 0.55) * zone.w * (exp(-abs(d) * 46.0) * 0.9 + step(0.0, d) * exp(-d * 9.0) * 0.30);
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
