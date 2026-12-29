shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// An arrow in the air: here! All of them look the same. The ones that are not there cannot
// quite keep themselves together, and take no light away from the wood (playfield: `real`)

uniform float power = 0.0;
uniform float fake = 0.0;
uniform float seed = 0.0;

varying vec3 wp;
varying vec3 wn;
varying vec3 own;

void vertex() {
	own = VERTEX;
	float row = floor(VERTEX.z * 11.0 + 40.0);
	float when = floor(TIME * 9.0 + seed * 7.0);
	float slip = step(0.80, hash12(vec2(row, when))) * (hash12(vec2(when, row + 3.0)) - 0.5);
	VERTEX.x += slip * 0.30 * fake;
	VERTEX *= 0.35 + 0.65 * power;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (vnoise(own.xz * 9.0 + own.y * 4.0 + seed) > power * 1.25) { discard; }
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float face = smoothstep(0.5, 0.9, abs(own.y) / 0.085);
	// stripes run down it, to where it points
	float s = smoothstep(0.35, 0.5, abs(fract(own.z * 2.2 - TIME * 1.3) - 0.5) * 2.0);
	vec3 skin = mix(b, a, s * face);
	float sun = clamp(dot(n, normalize(vec3(-0.45, 0.70, 0.55))), 0.0, 1.0);
	vec3 c = skin * (0.42 + 0.75 * sun + lamps_at(p) * 0.4) + skin * face * (0.45 + 0.35 * pulse.x);
	vec3 r = reflect(-v, n);
	c += vec3(1.0) * pow(clamp(dot(r, normalize(vec3(-0.4, 0.8, 0.35))), 0.0, 1.0), 40.0) * 1.2;
	c += (0.25 + 0.75 * skin) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * 0.6;
	ALBEDO = expose(c);
}
