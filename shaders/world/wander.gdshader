shader_type canvas_item;
render_mode unshaded;
#include "world.gdshaderinc"
// One galaxy, and you are passing over it. It is a picture on a very large plate
// (tools/make_sky.py), seen from close above: the near arms go by underneath.
uniform sampler2D galaxy_tex : filter_linear_mipmap, repeat_disable;
uniform float turn = 0.0;       // how far round it has gone
uniform float far = 0.0;        // 1: you have turned round, and are looking back at where you came from

const float F = 1.15;           // how wide this window is
const float R = 1.27;           // and how large the plate, when its middle is 1 away

// three sizes of star that stay where they are
vec3 stars(vec2 p, float t) {
	vec3 c = vec3(0.0);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		vec2 q = p * (30.0 + 25.0 * fk) + fk * 7.7 + 3.0;
		vec2 id = floor(q);
		float h = h12(id + fk * 3.0);
		vec2 o = vec2(h12(id + 4.7), h12(id + 8.3)) - 0.5;
		float d = length(fract(q) - 0.5 - o * 0.7);
		float tw = 0.7 + 0.3 * sin(t * (0.6 + 3.0 * h) + h * 60.0);
		float big = 0.05 + 0.17 * pow(fract(h * 37.0), 6.0);
		c += mix(vec3(0.62, 0.78, 1.4), vec3(1.4, 0.95, 0.66), fract(h * 91.0)) * step(0.74, h) * tw * smoothstep(big, 0.0, d);
	}
	return c;
}

// and the ones you pass. They come from where you are going, above the top of the window
vec3 passing(vec2 p, float t) {
	vec2 q = p - vec2(0.0, 1.15);
	vec3 c = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		float z = fract(t * 0.022 + float(k) * 0.25);
		float s = mix(15.0, 2.4, z);
		vec2 g = q * s + float(k) * 13.7;
		vec2 id = floor(g);
		float h = h12(id + float(k) * 5.0);
		vec2 o = vec2(h12(id + 2.7), h12(id + 6.3)) - 0.5;
		vec2 e = fract(g) - 0.5 - o * 0.8;
		// longer than wide, along the way it is going
		vec2 w = normalize(q);
		float a = dot(e, w);
		float b = dot(e, vec2(-w.y, w.x));
		float d = length(vec2(a * 0.45, b)) / (0.009 + 0.012 * z);
		c += mix(vec3(0.7, 0.85, 1.4), vec3(1.4, 1.0, 0.8), fract(h * 57.0)) * step(0.80, h) * exp(-d * d) * sin(z * PI) * (0.5 + 1.3 * z);
	}
	return c;
}

void fragment() {
	vec2 p = space(UV);
	float t = TIME;
	bool tall = aspect < 1.0;
	vec2 at = tall ? vec2(0.335, 0.335) : vec2(0.30 * aspect, 0.365);
	vec3 rd = normalize(vec3(p, -F));
	vec3 mid = normalize(vec3(at, -F));
	// tipped over: the far side of it is up there on the right, the near side under your feet
	const vec3 N = vec3(0.2801, 0.7696, 0.5738);
	const vec3 U = vec3(0.9397, -0.3420, 0.0);
	const vec3 V = vec3(0.1962, 0.5392, -0.8192);
	float down = dot(rd, N);
	float hit = dot(mid, N) / min(down, -0.0005);
	vec3 Q = rd * hit - mid;
	vec2 q = vec2(dot(Q, U), dot(Q, V)) / R;
	float r = length(q);
	// clouds between here and there
	vec4 n1 = nz(p * 0.31 + vec2(t * 0.0011, 0.2));
	vec4 n2 = nz(p * 0.83 + vec2(0.4, t * 0.0017) + n1.rg * 0.10);
	float haze = smoothstep(0.35, 0.85, n1.r * 0.6 + n2.g * 0.5);
	vec3 c = c_deep * (0.10 + 0.34 * haze) + c_a * 0.050 * smoothstep(0.52, 0.86, n2.b) + c_b * 0.055 * smoothstep(0.50, 0.84, n1.g);
	c += stars(p + vec2(0.0, t * 0.0012), t) * 1.5;

	float cs = cos(turn);
	float sn = sin(turn);
	vec2 qr = mat2(vec2(cs, -sn), vec2(sn, cs)) * q;
	float on = step(down, -0.0005) * smoothstep(1.02, 0.94, r);
	// how many dots of the picture go into one of these: worked out by hand, or there is a seam at the edge
	float lod = clamp(log2(max(hit, 0.05) * 1.35 / (R * max(-down, 0.08))), 0.0, 5.0);
	vec3 g = textureLod(galaxy_tex, qr * 0.5 + 0.5, lod).rgb;
	g *= g * 4.0;
	// up close there is more in it than there is in the picture
	float near = smoothstep(0.75, 0.25, hit);
	vec4 d1 = nz(qr * 3.1);
	vec4 d2 = nz(qr * 9.0 + 0.3);
	g *= mix(1.0, 0.45 + 1.15 * d1.g * (0.5 + d2.r), 0.75 * near);
	float lum = dot(g, vec3(0.3, 0.5, 0.2));
	for (int k = 0; k < 2; k++) {
		float sc = k == 0 ? 60.0 : 118.0;
		vec2 s = qr * sc + float(k) * 11.0;
		vec2 id = floor(s);
		float h = h12(id + float(k) * 9.0);
		vec2 o = vec2(h12(id + 1.7), h12(id + 5.3)) - 0.5;
		float d = length(fract(s) - 0.5 - o * 0.7);
		g += mix(vec3(0.7, 0.9, 1.5), vec3(1.5, 0.75, 0.9), fract(h * 71.0)) * step(0.80 - 0.45 * smoothstep(0.0, 0.5, lum), h) * smoothstep(0.11, 0.015, d) * (0.10 + 1.5 * lum) * smoothstep(1.15, 0.35, hit) * (0.6 + 0.4 * sin(t * (1.0 + 2.0 * h) + h * 50.0));
	}
	float gain = 0.80 + 0.45 * rise + 0.5 * flash;
	// it is thin where you look straight through it, and thick where you look along it
	c = c * (1.0 - on * clamp(lum * 1.6, 0.0, 0.85)) + g * on * gain * mix(1.0, 1.25, smoothstep(0.35, 0.05, -down));
	// all of those old stars together
	float m = length((p - at) * vec2(0.80, 1.35));
	c += vec3(1.0, 0.74, 0.44) * (exp(-m * 17.0) * 1.5 + exp(-m * 5.5) * 0.24) * (0.8 + 0.35 * rise + 0.8 * flash);
	c += passing(p, t) * 1.3;

	if (far > 0.001) {
		// The Earth from six billion kilometres away. Those bands are only sunlight in the lens
		float x = p.x * 0.985 - p.y * 0.17;
		vec2 home = tall ? vec2(0.06, 0.25) : vec2(0.335 * aspect, 0.20);
		float hx = home.x * 0.985 - home.y * 0.17;
		vec3 b = vec3(0.012, 0.012, 0.020);
		b += vec3(0.150, 0.085, 0.050) * exp(-pow((x - hx + 0.36) / 0.085, 2.0));
		b += vec3(0.075, 0.110, 0.070) * exp(-pow((x - hx + 0.17) / 0.055, 2.0));
		b += vec3(0.175, 0.120, 0.075) * exp(-pow((x - hx) / 0.040, 2.0));
		b += vec3(0.070, 0.080, 0.135) * exp(-pow((x - hx - 0.19) / 0.080, 2.0));
		b += vec3(0.110, 0.060, 0.080) * exp(-pow((x - hx + 0.78) / 0.150, 2.0));
		b *= 0.72 + 0.42 * (h12(floor(FRAGCOORD.xy)) + nz(p * 1.7).r - 0.5);
		float d = length(p - home);
		b += vec3(0.42, 0.75, 1.5) * (smoothstep(0.0052, 0.0022, d) * 3.2 + exp(-d * 150.0) * 0.8) * (0.86 + 0.14 * sin(t * 1.7));
		c = mix(c, b, smoothstep(0.15, 0.85, far));
	}
	COLOR = vec4(finish(c, FRAGCOORD.xy), 1.0);
}
