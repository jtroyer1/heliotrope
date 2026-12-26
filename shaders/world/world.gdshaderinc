// The thirteen places. All of them but one are the same place: one horizon, one sun,
// and the sun is a little higher every time you get here. In the last one there is no
// horizon, and there are a few hundred billion suns.

uniform float aspect = 1.778;
uniform float rise = 0.0;       // how much of this level's sunflower is lit
uniform float flash = 0.0;      // something wonderful (or terrible) just happened
uniform vec3 c_base : source_color = vec3(0.02);
uniform vec3 c_deep : source_color = vec3(0.05);
uniform vec3 c_ink : source_color = vec3(1.0);
uniform vec3 c_a : source_color = vec3(1.0);
uniform vec3 c_b : source_color = vec3(1.0);
uniform vec3 c_c : source_color = vec3(1.0);
uniform vec3 c_sky : source_color = vec3(0.1);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
global uniform vec4 pulse;

const float TAU_ = 6.28318530718;

vec2 space(vec2 uv) {
	float k = max(1.0, 0.92 / aspect);
	return vec2((uv.x - 0.5) * aspect, 0.5 - uv.y - (k - 1.0) * 0.11) * k;
}
float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
vec4 nz(vec2 p) { return texture(noise_tex, p); }

// one row of the noise, curved between its dots instead of folded: anything with
// an edge (a root, a cloud, a curtain) would show every fold
float wander(float x, float row, int lod, vec4 pick) {
	float n = float(256 >> lod);
	float q = x * n;
	float i = floor(q);
	float f = q - i;
	int y = int(mod(floor(row * n), n));
	float a = dot(texelFetch(noise_tex, ivec2(int(mod(i - 1.0, n)), y), lod), pick);
	float b = dot(texelFetch(noise_tex, ivec2(int(mod(i, n)), y), lod), pick);
	float c = dot(texelFetch(noise_tex, ivec2(int(mod(i + 1.0, n)), y), lod), pick);
	return 0.5 * (1.0 - f) * (1.0 - f) * a + (0.75 - (f - 0.5) * (f - 0.5)) * b + 0.5 * f * f * c - 0.5;
}

// the same in both directions, for things that bend
vec4 soft(vec2 p, int lod) {
	float n = float(256 >> lod);
	vec2 q = p * n;
	vec2 i = floor(q);
	vec2 f = q - i;
	mat3 w = mat3(vec3(0.5 * (1.0 - f) * (1.0 - f), 0.0), vec3(0.75 - (f - 0.5) * (f - 0.5), 0.0), vec3(0.5 * f * f, 0.0));
	vec4 s = vec4(0.0);
	for (int y = 0; y < 3; y++) {
		for (int x = 0; x < 3; x++) {
			s += w[x].x * w[y].y * texelFetch(noise_tex, ivec2(mod(i + vec2(float(x), float(y)) - 1.0, n)), lod);
		}
	}
	return s;
}

vec3 finish(vec3 c, vec2 fc) {
	float m = max(c.r, max(c.g, c.b));
	c = mix(c, vec3(m), smoothstep(1.2, 7.0, m) * 0.7);
	m = max(c.r, max(c.g, c.b));
	vec3 each = vec3(1.0) - exp(-c * 1.2);
	c = mix(each, c / max(m, 0.0001) * (1.0 - exp(-m * 1.2)), 0.5);
	return c + (h12(fc + fract(TIME) * 61.0) + h12(fc.yx + 17.0 + fract(TIME) * 37.0) - 1.0) / 255.0;
}

// drifting specks of light
float motes(vec2 p, float sc, vec2 vel, float seed, float size) {
	vec2 q = p * sc - vel * TIME + seed * 7.3;
	vec2 i = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = h12(i + seed);
	vec2 o = vec2(h12(i + 3.1 + seed), h12(i + 9.7 + seed)) - 0.5;
	float tw = 0.5 + 0.5 * sin(TIME * (0.6 + h * 2.2) + h * 40.0);
	float d = length(f - o * 0.75);
	return smoothstep(size * (0.3 + h), 0.0, d) * tw * step(0.55, h);
}
