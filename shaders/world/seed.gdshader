shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// Underground. The machine has roots, and they are bringing it something.
void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	float n = nz(p * 0.55).r;
	float g = nz(vec2(p.x * 0.30, p.y * 1.4) + 0.3).g;
	vec3 c = c_base * 0.30 + c_deep * (0.10 + 0.75 * g * n) * smoothstep(0.75, -0.5, p.y);
	float s = p.y * 11.0 + (n - 0.5) * 3.2;
	c += c_ink * 0.030 * (1.0 - smoothstep(0.0, 0.07, abs(fract(s) - 0.5))) * g;
	// an ember that has not decided to be a sun
	float e = exp(-length((p - vec2(0.0, -0.80 + 0.10 * rise)) * vec2(0.72, 1.25)) * 2.7);
	c += c_a * e * (0.75 + 0.8 * rise + 0.25 * pulse.x) + c_b * e * e * 1.6;
	float side = p.x < 0.0 ? 0.0 : 17.0;
	float ax = abs(p.x);
	for (int i = 0; i < 9; i++) {
		float fi = float(i) + side;
		float r1 = h11(fi + 0.37);
		float y0 = mix(0.40, -0.50, (float(i) + 0.6 * r1) / 8.6);
		float s0 = 0.235 + 0.235 * (0.42 - y0);
		float u = (ax - s0) / (1.02 - s0);
		if (u < -0.04) { continue; }
		float grow = 0.55 + 0.60 * rise + 0.25 * r1;
		float ph = fract(u * 0.8 + t * 0.11 * (0.6 + r1) + h11(fi * 1.7));
		float sap = exp(-pow((ph - 0.5) * 10.0, 2.0));
		float w1 = wander(ax * 0.42 + fi * 0.31, fi * 0.137, 3, vec4(1.0, 0.0, 0.0, 0.0));
		float w2 = wander(ax * 1.1, fi * 0.271, 2, vec4(0.0, 1.0, 0.0, 0.0));
		// one root, and two that leave it
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float from = fk * (0.16 + 0.12 * h11(fi + fk * 5.0));
			float v = u - from;
			if (v < 0.0) { continue; }
			float yc = y0 + w1 * 0.62 * smoothstep(0.0, 0.35, u) + w2 * 0.10 * smoothstep(0.0, 0.1, u) - u * 0.12;
			float dirn = (h11(fi + fk * 2.3) > 0.45 ? -1.0 : 1.0) * step(0.5, fk);
			if (k > 0) { yc += dirn * (sqrt(v + 0.004) - 0.063) * 0.30 + wander(ax * 0.8 + fk * 0.4, fi * 0.33 + fk * 0.19, 2, vec4(1.0, 0.0, 0.0, 0.0)) * 0.25 * v; }
			float th = mix(0.0125, 0.0010, sqrt(clamp(u + 0.12 * fk, 0.0, 1.0))) * (0.55 + 0.9 * h11(fi + 3.0)) * (k == 0 ? 1.0 : 0.55);
			float d = abs(p.y - yc) * (k == 0 ? 0.9 : 0.75);
			float body = 1.0 - smoothstep(th, th + 0.0030, d);
			float reach = (1.0 - smoothstep(grow - 0.12, grow, u + 0.15 * fk)) * smoothstep(0.0, 0.14, u);
			c = mix(c, c_deep * 0.8 + c_ink * 0.16 * smoothstep(th, 0.0, d), body * reach * 0.9);
			c += c_a * sap * (body * 1.0 + exp(-d * 60.0) * 0.36) * reach * (0.55 + 0.8 * rise + 0.4 * pulse.x) * (k == 0 ? 1.0 : 0.6);
		}
	}
	c += c_a * motes(p, 9.0, vec2(0.05, 0.22), 1.0, 0.055) * 0.9;
	c += c_c * motes(p, 17.0, vec2(-0.05, 0.40), 5.0, 0.050) * 0.6;
	c += c_a * flash * 0.12 * (0.4 + g);
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
