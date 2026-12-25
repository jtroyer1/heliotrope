shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// The company's building. It is the same grey whatever anybody else is doing: it does not
// take part in the colours of the hour, only in its light.
//   UV2.x: 0 wall, 1 ramp, 2 the lit edge of it, 3 the sign, 4 the frame of the sign
uniform sampler2D signs : filter_linear_mipmap, repeat_disable;
uniform float call = 0.0;        // it would count, just now
uniform float hurt = 0.0;        // something hit it
uniform float arches = 13.0;
varying vec3 wp;
varying vec3 wn;
varying flat float kind;
varying flat float tier;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	kind = UV2.x;
	tier = UV2.y;
}
void fragment() {
	vec2 p = tbl(wp);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float w = wiped(p);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	float sun = clamp(dot(n, normalize(vec3(-0.55, 0.62, 0.56))), 0.0, 1.0);
	vec3 stone = vec3(0.60, 0.645, 0.69);
	vec3 glow = vec3(0.0);
	if (kind < 0.5) {
		// arches, all of them the same, and the lights go on and off together
		float u = UV.x * arches;
		float ex = max(fwidth(u), 0.001);
		float ey = max(fwidth(UV.y), 0.001);
		vec2 a = vec2(fract(u) - 0.5, UV.y);
		float top = a.y - 0.52;
		float d = top > 0.0 ? length(vec2(a.x, top * 0.95)) - 0.29 : abs(a.x) - 0.29;
		d = max(d, 0.13 - a.y);
		float hole = smoothstep(ex + ey, -(ex + ey), d);
		float on = 0.30 + 0.95 * smoothstep(0.15, 0.9, pulse.x) + hurt * 2.0;
		stone *= 0.80 + 0.20 * smoothstep(0.0, 0.25, UV.y);
		stone = mix(stone, vec3(0.13, 0.17, 0.23), hole);
		glow = vec3(0.80, 0.93, 1.10) * hole * on;
	} else if (kind < 1.5) {
		stone = vec3(0.80, 0.83, 0.86);
	} else if (kind < 2.5) {
		stone = vec3(0.92, 0.95, 0.98);
		glow = vec3(0.55, 0.70, 0.95) * (0.10 + hurt * 1.4 + call * (0.25 + 0.75 * pulse.x));
	} else if (kind < 3.5) {
		float t = texture(signs, UV).r;
		stone = vec3(0.035, 0.13, 0.42);
		float flick = 0.86 + 0.14 * pulse.x + hurt * 0.8 + call * 0.5 * (0.5 + 0.5 * sin(TIME * 9.0));
		glow = vec3(1.0, 1.06, 1.15) * t * 1.9 * flick + vec3(0.02, 0.10, 0.36) * (0.5 + call * 0.8);
		stone *= 1.0 - t;
	} else {
		stone = vec3(0.86, 0.89, 0.92);
	}
	vec3 L = lamps_at(p + vec2(n.x, -n.z) * 0.6) * env.w * exp(-max(wp.y, 0.0) * 0.30);
	vec3 c = stone * ((sky * 0.45 + 0.30) * env.x * (0.62 + 0.38 * n.y) + vec3(1.0, 0.97, 0.92) * sun * 0.62 * env.x + L * 0.9);
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	c += (sky * 0.5 + 0.3) * f * env.x * 0.35;
	// where one floor stands on the next it is dark, and at the very bottom as well
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.30, wp.y));
	c += glow;
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * 0.35;
	ALBEDO = expose(c);
}
