shader_type canvas_item;
render_mode unshaded;
#define LIT_FLOOR
#include "../plate.gdshaderinc"
#include "../plain.gdshaderinc"
// Babel, from the inside. One room, as often as it takes, and on every screen the same
// word. It was photographed twice from the same spot: like this, and as it is when
// everybody has gone home. Whoever gets out turns up in the second picture, and with
// every floor that comes down there is more of the sky.
uniform sampler2D grey : filter_linear, repeat_disable;
uniform sampler2D office : filter_linear, repeat_disable;
uniform sampler2D screen : filter_linear, repeat_disable;
uniform sampler2D free : filter_linear, repeat_disable;
uniform sampler2D glow : filter_linear, repeat_disable;
uniform sampler2D alpha : filter_linear, repeat_disable;
uniform sampler2D who : filter_nearest, repeat_disable;
uniform vec4 zone = vec4(0.5, 0.5, -1.0, 0.0);      // how far the colour has got: centre uv, radius, heat
uniform float floors = 7.0;                         // how much of the tower is standing
uniform vec4 out_a = vec4(0.0);                     // who has got out
uniform vec4 out_b = vec4(0.0);

float gone(ivec2 at, ivec2 size) {
	int v = int(texelFetch(who, clamp(at, ivec2(0), size - 1), 0).r * 255.0 + 0.5);
	int i = v / 16;
	int st = v - i * 16;
	float g = i == 0 ? 0.0 : (i <= 4 ? out_a[i - 1] : out_b[i - 5]);
	float on_ = st > 0 ? min(float(st), 7.0) : (at.y * 2 < size.y ? 7.0 : 1.0);      // no floor at all: over the roof, or under it
	return max(g, smoothstep(0.0, 0.7, on_ - floors));
}

void fragment() {
	vec2 q = see(UV, 1.0);
	vec2 p = space(UV);
	float t = TIME;
	// how much of this bit is still theirs, from the four nearest dots
	ivec2 size = textureSize(who, 0);
	vec2 d = q * vec2(size) - 0.5;
	ivec2 i = ivec2(floor(d));
	vec2 f = fract(d);
	float g = mix(mix(gone(i, size), gone(i + ivec2(1, 0), size), f.x), mix(gone(i + ivec2(0, 1), size), gone(i + ivec2(1, 1), size), f.x), f.y);
	float ring = zone.z > 8.0 ? 1.0 : smoothstep(-0.012, 0.012, zone.z - length((UV - zone.xy) * vec2(aspect, 1.0)));
	float w = max(g, ring);
	// as the company has it. Everything blinks at once
	float roof = l1(grey, q, 1.0);
	float on = 0.72 + 0.28 * step(0.5, fract(t * 0.25)) * step(0.9, 1.0 - fract(t * 0.25 * 2.0));
	vec3 corp = vec3(0.80, 0.92, 1.05) * (roof * 0.85 + l1(office, q, 4.0) * 0.50 * on);
	corp += vec3(0.42, 0.72, 1.15) * l1(screen, q, 6.0) * (0.45 + 0.65 * pulse.x);
	int sky_ = int(texelFetch(who, clamp(i, ivec2(0), size - 1), 0).r * 255.0 + 0.5);
	if (sky_ % 16 == 0) { corp = mix(corp, vec3(0.62, 0.70, 0.78), step(q.y, 0.5)); }
	vec3 c = corp;
	if (w > 0.001) {
		vec3 open = lux(clamp(plain(p), 0.0, 3.0));
		vec3 own = l3(free, q, 2.0) * 1.15 + vec3(1.0, 0.52, 0.18) * l1(glow, q, 4.0) * (0.55 + 0.25 * sin(t * 1.3 + q.x * 30.0) * sin(t * 0.9 + q.y * 21.0) + 0.3 * pulse.x);
		// it rains in one of these, and nowhere else, and that is how they like it
		own = mix(open, own, texture(alpha, q).r);
		int me = int(texelFetch(who, clamp(i, ivec2(0), size - 1), 0).r * 255.0 + 0.5) / 16;
		if (me == 2) {
			vec2 r = vec2(q.x * 420.0 + floor(q.y * 9.0), q.y * 26.0 - t * 5.5);
			own += vec3(0.55, 0.80, 1.0) * smoothstep(0.16, 0.0, abs(fract(r.x) - 0.5)) * smoothstep(0.55, 0.9, fract(r.y + h11(floor(r.x)) * 7.0)) * step(0.45, h11(floor(r.x) + 3.0)) * 0.7;
		}
		c = mix(corp, own, w);
	}
	c += vec3(1.0, 0.8, 0.45) * exp(-abs(zone.z - length((UV - zone.xy) * vec2(aspect, 1.0))) * 40.0) * zone.w * (zone.z > 8.0 ? 0.0 : 0.6);
	c *= 1.0 + 0.7 * flash * w;
	if (tall > 0.5) { c = mix(c, mix(vec3(0.25, 0.28, 0.31), vec3(0.16, 0.22, 0.05), w), smoothstep(0.90, 1.02, q.y)); }     // and further down there is only floor
	COLOR = paper(c, UV, FRAGCOORD.xy);
}
