shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// The sun is still there. Something is standing in front of it.

// where a bolt is at height y, and where the branch that leaves it is
float way(float y, float id) {
	return (nz(vec2(y * 0.55, id * 0.137)).r - 0.5) * 0.55 + (nz(vec2(y * 0.95, id * 0.31)).g - 0.5) * 0.13;
}
float fork(float y, float id) {
	return way(y, id) + (0.30 - y) * 0.45 * (h11(id + 2.0) - 0.5) * 2.0 + (nz(vec2(y * 1.20, id * 0.7)).r - 0.5) * 0.12;
}
// how far x is from a line that passes a here and b a little higher up
float off(float x, float a, float b, float dy) {
	float s = (b - a) / dy;
	return abs(x - a) / sqrt(1.0 + s * s);
}

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	float f = nz(p * 0.42 + vec2(t * 0.020, t * 0.004)).r;
	float g = nz(p * 0.95 + vec2(t * 0.050, 0.0) + (f - 0.5) * 0.35).g;
	float dens = smoothstep(0.25, 0.85, f * 0.62 + g * 0.48);
	float zap = 0.0;
	float bolt = 0.0;
	for (int k = 0; k < 2; k++) {
		float rate = 0.55 + 0.33 * float(k);
		float id = floor(t * rate) + float(k) * 91.0;
		float ph = fract(t * rate);
		if (h11(id) < 0.62) { continue; }
		float env = exp(-ph * 9.0) + 0.55 * exp(-abs(ph - 0.16) * 60.0);
		float bx = (h11(id + 0.5) - 0.5) * 1.7;
		bx += sign(bx) * 0.12;
		float x = p.x - bx;
		float at = way(p.y, id);
		float d = off(x, at, way(p.y + 0.004, id), 0.004);
		// the hot air round it does not turn every corner the bolt does
		float lo = way(p.y - 0.05, id) + way(p.y - 0.025, id);
		float hi = way(p.y + 0.05, id) + way(p.y + 0.025, id);
		float mid = (lo + at + hi) * 0.2;
		float g0 = off(x, mid, mid + (hi - lo) * 0.5, 0.075);
		bolt += (exp(-d * 420.0) * 2.4 + exp(-g0 * 22.0) * 0.42) * env;
		float br = off(x, fork(p.y, id), fork(p.y + 0.004, id), 0.004);
		bolt += exp(-br * 520.0) * 1.2 * env * step(p.y, 0.30);
		zap += env * exp(-length(p - vec2(bx, 0.35)) * 1.5);
	}
	zap += pulse.w * 0.9 + flash * 0.4;
	vec3 c = mix(c_base * 0.45, c_sky * 0.50, dens * smoothstep(-0.6, 0.6, p.y + 0.2));
	c += (c_a * 0.55 + c_sky) * zap * dens * 0.85;
	// eclipse
	vec2 m = p - vec2(0.0, 0.10);
	float r = length(m);
	float R = 0.41;
	float ang = atan(m.y, m.x);
	float cor = nz(vec2(ang / TAU_ * 2.0, r * 0.35 - t * 0.02)).r * 0.6 + nz(vec2(ang / TAU_ * 6.0, r * 0.25 - t * 0.03)).g * 0.4;
	float edge = max(r - R, 0.0);
	c += mix(c_a, c_b, smoothstep(0.0, 0.10, edge)) * (exp(-edge * 60.0) * 1.3 + exp(-edge * 7.5) * cor * 0.95) * smoothstep(R - 0.005, R + 0.005, r) * (0.75 + 0.35 * pulse.y);
	c *= 1.0 - (1.0 - smoothstep(R - 0.009, R + 0.004, r)) * 0.94;
	c += c_a * bolt;
	// sea
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float x = p.x * (2.3 - fk * 0.35) + t * (0.16 + 0.07 * fk) * (mod(fk, 2.0) < 0.5 ? 1.0 : -1.0) + fk * 2.1;
		float w = (nz(vec2(x * 0.20, fk * 0.21)).r - 0.5) * 0.20 + 0.035 * abs(sin(x * 2.4 + fk)) ;
		float y = -0.24 - fk * 0.085 + w;
		float d = y - p.y;
		float in_ = smoothstep(0.0, 0.004, d);
		vec3 wc = mix(c_deep * (0.42 - 0.07 * fk), c_base * 0.4, smoothstep(0.0, 0.18, d)) * (1.0 + zap * 2.5);
		c = mix(c, wc, in_);
		c += c_c * exp(-abs(d) * 230.0) * (0.10 + 0.55 * zap) * smoothstep(0.0, 0.08, w + 0.03);
	}
	// rain, slanted the way the table is being pushed
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? 46.0 : 85.0;
		vec2 q = vec2(p.x + p.y * 0.26, p.y);
		vec2 u = vec2(q.x * s, q.y * 3.2 + t * (7.5 - 2.0 * float(k)));
		float col = floor(u.x);
		u.y += h11(col) * 13.0;
		float h = h12(vec2(col, floor(u.y)));
		float st = step(0.80, h) * (1.0 - smoothstep(0.02, 0.12, abs(fract(u.x) - 0.5))) * smoothstep(0.0, 0.5, fract(u.y)) * smoothstep(1.0, 0.92, fract(u.y));
		c += c_c * st * (k == 0 ? 0.20 : 0.10) * (1.0 + zap * 3.0);
	}
	c += c_b * flash * 0.05;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
