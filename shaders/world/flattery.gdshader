shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Velvet, gold, applause. Every mistake that gets put right pulls the curtain back a
// little, and what is behind it is only the morning. It does not say anything nice.

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	// what is behind: a plain grey-blue early day, one true line across it
	float hz = -0.02;
	vec3 day = mix(vec3(0.95, 1.02, 1.02), vec3(0.20, 0.42, 0.62), smoothstep(hz, 0.55, p.y));
	day = mix(day, mix(vec3(0.34, 0.50, 0.56), vec3(0.10, 0.20, 0.27), smoothstep(hz, -0.5, p.y)), smoothstep(0.002, -0.002, p.y - hz));
	float g = smoothstep(0.5, 1.0, sin((p.y - hz) * 900.0 / (1.0 + 30.0 * (hz - p.y)) + nz(p * vec2(0.6, 3.0)).r * 8.0));
	day += vec3(0.35, 0.40, 0.40) * g * 0.18 * step(p.y, hz) * exp(-abs(p.x) * 2.4);
	float sun = length(p - vec2(0.0, 0.17 + 0.10 * rise));
	day += vec3(1.0, 0.98, 0.90) * (smoothstep(0.057, 0.053, sun) * 2.2 + exp(-sun * 5.0) * 0.45);
	// the curtain, in two halves
	float s = p.x < 0.0 ? -1.0 : 1.0;
	float open = rise * 0.86 + 0.012 * sin(t * 0.7);
	float ax = abs(p.x);
	float drape = open * (1.0 - 0.20 * smoothstep(0.1, -0.5, p.y)) + 0.05 * rise * sin(p.y * 4.0 + 1.0);
	float edge = ax - drape;
	float k = edge / max(1.0 - open * 0.80, 0.12);          // the folds are pushed together
	float sway = 0.030 * sin(p.y * 3.0 + t * 0.35 + s) + 0.012 * sin(p.y * 7.0 - t * 0.5);
	float x = (k + sway * (0.6 - p.y)) * 30.0 + 1.1 * sin(k * 9.0 + s * 2.0) + s;
	float fold = 0.5 + 0.5 * sin(x);
	float fine = 0.5 + 0.5 * sin(x * 2.7 + 1.0);
	vec3 vel = mix(vec3(0.030, 0.0, 0.006), vec3(0.62, 0.020, 0.070), pow(fold, 1.7));
	vel += vec3(1.0, 0.16, 0.20) * pow(fold, 9.0) * 0.32 + vec3(0.30, 0.01, 0.03) * fine * fold * 0.4;
	// two spotlights that cannot leave you alone
	for (int q = 0; q < 2; q++) {
		float fq = float(q) * 2.0 - 1.0;
		vec2 c1 = vec2(fq * 0.50 + 0.17 * sin(t * 0.37 + fq * 1.3), 0.05 + 0.15 * sin(t * 0.29 + fq * 2.0));
		float d = length((p - c1) * vec2(1.0, 0.86));
		vel *= 1.0 + (1.9 + 1.0 * flash + 0.5 * pulse.x) * smoothstep(0.20, 0.185, d) * 0.55;
		vel += vec3(1.0, 0.55, 0.30) * smoothstep(0.20, 0.185, d) * 0.030;
	}
	// footlights
	vel *= 0.62 + 1.0 * smoothstep(0.1, -0.55, p.y);
	vel += vec3(1.0, 0.50, 0.16) * exp(-(p.y + 0.50) * 7.0) * 0.16;
	// a gold hem down the edge that opens
	float hem = smoothstep(0.022, 0.018, edge) * smoothstep(0.0, 0.003, edge);
	vel = mix(vel, vec3(1.5, 0.92, 0.26) * (0.55 + 0.6 * abs(sin(p.y * 90.0))), hem * smoothstep(0.0, 0.05, rise));
	float cloth = smoothstep(-0.0015, 0.0015, edge);
	day *= 1.0 - 0.45 * exp(-max(-edge, 0.0) * 18.0);
	vec3 c = mix(day, vel, cloth);
	// swags along the top, with a fringe
	for (int q = 0; q < 2; q++) {
		float fq = float(q);
		float wide = 0.36 - 0.06 * fq;
		float u = p.x / wide + 0.5 * fq;
		float f = fract(u) - 0.5;
		float sag = 0.105 * (1.0 - pow(abs(f) * 2.0, 1.8)) + 0.012 * sin(t * 0.8 + floor(u));
		float low = 0.455 - 0.045 * fq - sag + 0.02;
		float in_ = smoothstep(-0.001, 0.001, p.y - low);
		float rib = 0.5 + 0.5 * sin((p.y - low) * 150.0 + f * f * 90.0);
		vec3 sw = mix(vec3(0.05, 0.0, 0.01), vec3(0.74, 0.03, 0.085), pow(rib, 1.4)) * (1.35 - 0.4 * fq);
		float fr = p.y - low;
		vec3 gold = vec3(1.6, 0.98, 0.28) * (0.45 + 0.65 * abs(sin(p.x * 420.0)));
		sw = mix(sw, gold, smoothstep(0.026, 0.024, fr));
		sw = mix(sw, vec3(1.8, 1.25, 0.45), smoothstep(0.004, 0.0, abs(fr - 0.027)));
		float under = exp(-max(low - p.y, 0.0) * 40.0) * (1.0 - in_);
		c *= 1.0 - 0.55 * under;
		c = mix(c, sw * (1.0 + 0.5 * flash), in_);
	}
	// what falls when everybody is delighted
	float glad = 1.0 - rise;
	c += vec3(1.0, 0.72, 0.25) * motes(p, 12.0, vec2(0.02, -0.16), 1.0, 0.11) * glad * 1.1;
	c += vec3(1.0, 0.45, 0.50) * motes(p, 8.0, vec2(-0.03, -0.11), 5.0, 0.11) * glad * 0.9;
	c += vec3(1.0, 0.75, 0.4) * flash * 0.07;
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
