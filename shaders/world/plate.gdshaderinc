#include "world.gdshaderinc"
// Photographs (tools/worlds). Every one of them was taken several times from the same spot,
// each time with other lamps on. So the game can still turn them up and down one by one,
// in the colours of the hour, in time with the music, and it stays a photograph.

uniform float tall = 0.0;       // the one for windows that are higher than they are wide
uniform vec2 lean = vec2(0.0);  // the eye has moved a little

// Where in the picture this bit of the window is. A wide window shows all of it or cuts
// something off. A tall one hangs it from the top: there is a table in front of the rest
vec2 see(vec2 uv, float near) {
	vec2 q = uv;
	if (tall > 0.5) { q.y *= 0.8 / aspect; }
	else {
		float k = aspect / 1.77778;
		if (k < 1.0) { q.x = (q.x - 0.5) * k + 0.5; }
		else { q.y = (q.y - 0.36) / k + 0.36; }
	}
	return (q - 0.5) * 0.965 + 0.5 + lean * near;
}

// more numbers were spent on the dark than on the light
float l1(sampler2D s, vec2 q, float top) { float v = texture(s, q).r; return v * v * top; }
vec3 l3(sampler2D s, vec2 q, float top) { vec3 v = texture(s, q).rgb; return v * v * top; }
vec3 lux(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

// onto paper: what is too bright gets paler instead of flat
vec4 paper(vec3 c, vec2 uv, vec2 fc) {
#ifndef LIT_FLOOR
	if (tall > 0.5) { c *= smoothstep(1.25, 0.80, uv.y * 0.8 / aspect); }
#endif
	float m = max(c.r, max(c.g, c.b));
	c = mix(c, vec3(m), smoothstep(0.9, 9.0, m) * 0.80);
	c = c / max(m, 0.00001) * (1.0 - exp(-m * 1.25));
	c = mix(12.92 * c, 1.055 * pow(max(c, vec3(0.00001)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
	return vec4(c + (h12(fc + fract(TIME) * 61.0) + h12(fc.yx + 17.0 + fract(TIME) * 37.0) - 1.0) / 255.0, 1.0);
}
