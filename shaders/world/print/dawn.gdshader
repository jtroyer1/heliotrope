shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// Oh. A field of them, and they all have their backs to you, because that is where the sun
// comes up. Then one of them notices that there is somebody behind it.
uniform sampler2D day : filter_linear, repeat_disable;      // looking at you
uniform sampler2D sun : filter_linear, repeat_disable;      // .. with the light behind them
uniform sampler2D you : filter_linear, repeat_disable;      // .. with the light that comes from here
uniform sampler2D alpha : filter_linear, repeat_disable;
uniform sampler2D base : filter_linear, repeat_disable;     // looking away
uniform sampler2D dawn : filter_linear, repeat_disable;
uniform sampler2D when : filter_nearest, repeat_disable;
uniform sampler2D mist : filter_linear, repeat_disable;

vec3 lit(vec3 amb, float back, float front, vec3 A, vec3 S, vec3 Y) {
	vec3 tint = amb / max(dot(amb, vec3(0.2126, 0.7152, 0.0722)), 0.004);
	return amb * A + tint * (back * S + front * Y);
}

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	vec2 p = space(UV);
	float up_ = tall > 0.5 ? 0.60 : 0.545;                    // where the ground begins
	float h = up_ - q.y;
	float open_ = smoothstep(0.0, 0.9, rise);
	// --- the sky, and the one they are all waiting for
	vec3 high = mix(vec3(0.32, 0.45, 0.80), vec3(0.42, 0.72, 1.10), open_);
	vec3 mid = mix(vec3(1.05, 0.62, 0.50), vec3(1.15, 0.90, 0.62), open_);
	vec3 low = mix(vec3(1.35, 0.62, 0.26), vec3(1.75, 1.18, 0.52), open_);
	vec3 c = mix(mid, high, smoothstep(0.16, 0.66, h + 0.03 * (nz(p * 0.5).r - 0.5)));
	c = mix(low, c, smoothstep(-0.02, 0.24, h));
	vec2 at = tall > 0.5 ? mix(vec2(0.88, 0.50), vec2(0.90, 0.26), rise) : mix(vec2(0.732, 0.50), vec2(0.782, 0.235), rise);
	vec2 d = vec2((q.x - at.x) * (tall > 0.5 ? 0.8 : 1.77778), at.y - q.y);
	float r = length(d);
	float ang = atan(d.y, d.x);
	float ray = smoothstep(-0.2, 0.8, sin(ang * 17.0 + t * 0.045) + 0.4 * sin(ang * 21.0 - t * 0.03));
	c += vec3(1.0, 0.72, 0.36) * (1.25 * exp(-r * 4.2) + 0.40 * ray * exp(-r * 1.9) * (0.7 + 0.3 * pulse.x + 0.4 * flash));
	c = mix(c, vec3(1.0, 0.93, 0.66) * 4.0, smoothstep(0.076, 0.072, r));
	// long thin clouds, lit from below
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		vec2 s = vec2(q.x * (1.5 + 0.7 * f) + t * (0.0022 + 0.0012 * f) + f * 0.37, h * (7.0 + 3.0 * f) + f * 2.3);
		float n = nz(s * 0.55).r * 0.62 + nz(s * 1.7 + 0.3).g * 0.28 + nz(s * 4.1).b * 0.10;
		float a = smoothstep(0.50, 0.74, n) * smoothstep(0.05, 0.16, h) * smoothstep(0.62, 0.30, h);
		float under = smoothstep(0.0, 0.10, nz(s * 0.55 + vec2(0.0, 0.05)).r - nz(s * 0.55).r + 0.05);
		c = mix(c, mix(vec3(1.05, 0.62, 0.62), vec3(1.55, 1.15, 0.80), under) * (0.9 + 0.35 * open_), a * 0.62);
	}
	// --- and the ground
	float a = texture(alpha, q).r;
	if (a > 0.004) {
		// the grass bends, and what stands in it: a hair to one side
		float w = texture(when, q).r * 1.02;
		vec2 sway = vec2(sin(t * 0.9 + q.x * 9.0 + w * 21.0) * 0.0007, 0.0) * smoothstep(-0.02, -0.4, h);
		vec2 b = q + sway;
		float level = rise * 1.06 - 0.03;
		float turned = w < 0.01 ? 1.0 : smoothstep(w - 0.010, w + 0.040, level);
		vec3 A = mix(vec3(0.80, 0.62, 0.80), vec3(1.00, 0.92, 0.88), open_) * 1.9;
		vec3 S = vec3(1.0, 0.60, 0.24) * (3.0 + 0.6 * pulse.x);
		vec3 Y = vec3(1.0, 0.88, 0.66) * (0.9 + 1.0 * open_);
		vec3 g = lit(l3(base, b, 0.4), l1(dawn, b, 0.8), 0.0, A, S, Y);
		if (turned > 0.0) {
			// it has seen something, and for a moment it is brighter for it
			float just = turned * (1.0 - smoothstep(w + 0.04, w + 0.22, level));
			g = mix(g, lit(l3(day, b, 0.4), l1(sun, b, 0.8), l1(you, b, 0.6), A, S, Y) * (1.0 + 0.30 * just * step(0.01, w)), turned);
		}
		// the morning lies on it
		float m = texture(mist, q).r;
		float bank = nz(vec2(q.x * 0.8 + t * 0.004, q.y * 2.6)).r;
		float haze = clamp(m * (0.80 + 0.30 * bank) + 0.22 * smoothstep(-0.34, -0.03, h) * (0.5 + bank) * smoothstep(0.02, 0.20, m), 0.085, 0.94);
		g = mix(g, mix(low, vec3(1.45, 1.10, 0.72), 0.5) * (0.80 + 0.45 * exp(-abs(q.x - at.x) * 4.0)), haze);
		c = mix(c, g, a);
	}
	c += vec3(1.0, 0.72, 0.36) * exp(-r * 3.2) * 0.30;
	c += vec3(1.0, 0.92, 0.70) * motes(p, 11.0, vec2(0.10, 0.05), 4.0, 0.05) * 0.55;
	c *= 1.0 + 0.35 * flash;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
