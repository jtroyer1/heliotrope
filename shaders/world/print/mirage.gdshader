shader_type canvas_item;
render_mode unshaded;
#include "../plate.gdshaderinc"
// A house in which every wall is somebody's floor. There are two photographs of it that do not
// quite agree, and which of them you see is decided for each thing by itself, now and then,
// while you are looking at the ball. It will not admit that anything has changed.
uniform sampler2D key : filter_linear, repeat_disable;
uniform sampler2D rim : filter_linear, repeat_disable;
uniform sampler2D lamp : filter_linear, repeat_disable;
uniform sampler2D keyb : filter_linear, repeat_disable;
uniform sampler2D rimb : filter_linear, repeat_disable;
uniform sampler2D lampb : filter_linear, repeat_disable;
uniform sampler2D which : filter_nearest, repeat_disable;

void fragment() {
	vec2 q = see(UV, 1.0);
	float t = TIME;
	vec2 p = space(UV);
	// the whole of it is a little too sure of itself: it sways, and says it does not
	q += vec2(sin(t * 0.23 + q.y * 3.0), cos(t * 0.19 + q.x * 2.5)) * 0.0016;
	ivec2 n = textureSize(which, 0);
	int id = int(round(texelFetch(which, clamp(ivec2(q * vec2(n)), ivec2(0), n - 1), 0).r * 255.0));
	vec3 g = vec3(l1(key, q, 1.2), l1(rim, q, 1.2), l1(lamp, q, 6.0));
	if (id > 0) {
		// everything has a clock of its own
		float k = float(id);
		float every = 7.0 + 5.0 * h11(k * 3.7);
		float u = t / every + h11(k * 1.9) * 9.0;
		float now = step(0.5 - 0.22 * rise, h11(floor(u) * 7.13 + k * 13.7));
		float was = step(0.5 - 0.22 * rise, h11(floor(u - 1.0) * 7.13 + k * 13.7));
		// (if you do happen to look just then, you see it tear)
		float f = fract(u) * every;
		float w = mix(was, now, step(h12(vec2(floor(q.y * 90.0), k + floor(t * 24.0))), f * 5.0));
		if (w > 0.5) {
			float tear = f < 0.2 ? (h12(vec2(floor(q.y * 60.0), floor(t * 24.0))) - 0.5) * 0.012 : 0.0;
			vec2 v = q + vec2(tear, 0.0);
			g = vec3(l1(keyb, v, 1.2), l1(rimb, v, 1.2), l1(lampb, v, 6.0));
		}
	}
	vec3 A = lux(c_a);
	vec3 B = lux(c_b);
	vec3 C = lux(c_c);
	// two lights that will not agree about the colour of anything
	g.xy = pow(g.xy, vec2(1.25));
	float beat = 0.5 + 0.5 * sin(t * 0.37);
	vec3 c = g.x * mix(A, vec3(0.45, 0.62, 0.02), 0.35) * (0.62 + 0.42 * rise + 0.10 * pulse.x);
	c += g.y * mix(B, vec3(0.62, 0.0, 0.42), 0.30) * (0.60 + 0.50 * rise * beat + 0.10 * pulse.y);
	c += g.z * mix(C, A, 0.35) * (0.34 + 0.12 * sin(t * 13.0 + floor(q.x * 5.0) * 7.0) * step(0.97, h11(floor(t * 3.0) + floor(q.x * 5.0))));
	c += B * 0.006;
	c *= 1.0 + 0.9 * flash;
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
