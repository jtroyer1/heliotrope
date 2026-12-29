shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "common.gdshaderinc"
// Under the floor. UV: how far round the shaft, and how far down (0 at the wood, 1 at the
// bottom; more than 1 is the bottom itself, seen from above, with its middle at 0 in UV2)

uniform float power = 0.0;

varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec3 ca = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 cb = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 c;
	if (UV.y > 1.0) {
		// somebody said it was only a cellar
		float r = length(UV2);
		float a = atan(UV2.y, UV2.x) / 6.28318;
		float s = fract(a * 2.0 + log(r + 0.05) * 1.15 + TIME * 0.55);
		float on = smoothstep(0.02, 0.10, s) * smoothstep(0.56, 0.46, s);
		c = mix(cb * 0.03, ca, on) * (0.25 + 1.1 * smoothstep(0.0, 1.3, r)) * 0.8;
	} else {
		float d = UV.y;
		// boards at the top, then stripes that go down quicker than they should
		float s = fract(1.0 / (1.12 - d) * 1.35 - TIME * 0.55);
		float on = smoothstep(0.04, 0.12, s) * smoothstep(0.54, 0.44, s);
		c = mix(cb * 0.03, ca, on) * mix(0.10, 0.75, d) * smoothstep(0.10, 0.22, d);
		c += (mix(p_line0.rgb, p_line1.rgb, w) * 0.25 + 0.03) * (lamps_at(p) + 0.12) * smoothstep(0.16, 0.0, d);
	}
	ALBEDO = expose(c * power);
}
