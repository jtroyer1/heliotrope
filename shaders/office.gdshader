shader_type spatial;
render_mode unshaded, cull_back;
#include "common.gdshaderinc"
// Eight blocks, and they are the same block, until somebody who works in one of them
// remembers what colour they like. Then it runs down the walls.
//   UV2.x: 0 wall, 1 roof, 2 the rim round it
uniform float mine = 0.0;
uniform vec3 coat : source_color = vec3(1.0, 0.5, 0.2);
uniform vec3 roof : source_color = vec3(0.3, 0.7, 0.3);
uniform float dice = 0.0;
varying vec3 wp;
varying vec3 wn;
varying float down;
varying flat float kind;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	down = -VERTEX.y + 0.4 * length(VERTEX.xz);
	kind = UV2.x;
}
void fragment() {
	vec3 n = normalize(wn);
	float w = wiped(tbl(wp));
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	float run = mine * 11.0 - down;
	float m = smoothstep(-0.02, 0.10, run - 0.5 * sin(UV.x * 21.0 + dice) * smoothstep(0.02, 0.4, mine));
	vec3 a = vec3(0.60, 0.645, 0.69);
	vec3 b = coat;
	vec3 glow = vec3(0.0);
	if (kind < 0.5) {
		vec2 g = UV * vec2(6.0, 17.0);
		vec2 f = abs(fract(g) - 0.5);
		vec2 e = fwidth(g);
		float hole = smoothstep(0.32 + e.x, 0.32 - e.x, f.x) * smoothstep(0.30 + e.y, 0.30 - e.y, f.y);
		float h = hash12(floor(g) + dice * 7.0);
		a = mix(a, vec3(0.15, 0.19, 0.25), hole);
		b = mix(b, vec3(0.16, 0.10, 0.14), hole);
		vec3 warm = mix(vec3(1.3, 0.78, 0.30), vec3(1.2, 1.0, 0.70), fract(h * 7.0));
		glow = mix(vec3(0.80, 0.93, 1.10) * (0.22 + 0.70 * smoothstep(0.15, 0.9, pulse.x)), warm * step(0.42, h), m) * hole;
	} else if (kind < 1.5) {
		a = vec3(0.50, 0.54, 0.58);
		vec2 t = abs(fract(UV * 5.0) - 0.5);
		a *= 1.0 - 0.18 * smoothstep(0.44, 0.48, max(t.x, t.y));
		b = roof;
	} else {
		a = vec3(0.80, 0.83, 0.86);
		b = mix(coat, vec3(1.0), 0.45);
	}
	vec3 alb = mix(a, b, m);
	float sun = clamp(dot(n, normalize(vec3(-0.62, 0.55, 0.56))), 0.0, 1.0);
	vec3 c = alb * ((sky * 0.50 + 0.18) * (0.60 + 0.40 * n.y) + vec3(1.0, 0.94, 0.84) * sun * 0.85) * (0.25 + 0.75 * env.x);
	c *= mix(1.0, 0.55, smoothstep(1.0, 8.0, down));
	// wet paint
	c += mix(coat, vec3(1.0), 0.5) * exp(-abs(run) * 5.0) * step(0.001, mine) * step(mine, 0.999) * 0.9;
	ALBEDO = expose(c + glow);
}
