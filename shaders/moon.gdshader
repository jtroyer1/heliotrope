shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "common.gdshaderinc"
// Eight moons, each at its own phase.
uniform float phase = 0.5;       // 0 a sliver .. 1 full
uniform float wane = 0.0;        // lit from the other side
uniform float lit = 1.0;
uniform float seed = 0.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 on;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	on = NORMAL;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	vec3 n = normalize(wn);
	float w = wiped(tbl(wp));
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	// light it from the side, swinging round to the front as the moon grows
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), v)) * (1.0 - 2.0 * wane);
	float an = mix(2.25, 0.0, phase);
	vec3 l = normalize(v * cos(an) + side * sin(an) + vec3(0.0, 0.18, 0.0));
	float d = smoothstep(-0.06, 0.30, dot(n, l));
	float sea = vnoise(on.xy * 3.1 + seed * 13.0) * 0.6 + vnoise(on.yz * 6.3 + seed * 5.0) * 0.4;
	vec3 day = mix(vec3(1.0, 0.95, 0.86), a, 0.25) * (0.72 + 0.42 * smoothstep(0.35, 0.65, sea));
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5);
	// earthshine, and the glow of the aura coming round the edge
	vec3 c = day * d * 2.1 + mix(a, b, 0.5) * (0.16 + rim * 1.7);
	ALBEDO = expose(c * lit);
}
