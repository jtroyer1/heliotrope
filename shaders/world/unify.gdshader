shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
#include "plain.gdshaderinc"
// Babel. Every cloud is the same cloud, every field is the same field, and everybody
// walks in step to the same address.
//
// Wherever somebody has been let go, the colour comes back in a circle, and what was
// there all the time is a plain between two rivers on a working day, with everyone
// talking at once.
uniform vec4 zone = vec4(0.5, 0.5, -1.0, 0.0);      // how far that has got: centre uv, radius, heat
uniform float floors = 7.0;                         // how much of the tower is standing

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
