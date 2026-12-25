shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The bloom you see round a bulb through glass. Billboarded, one per lamp.
global uniform highp sampler2D lamp_tex : filter_nearest, repeat_disable;
uniform float gain = 1.0;
varying flat vec3 col;
void vertex() {
	ivec2 id = ivec2(int(INSTANCE_CUSTOM.x + 0.5), int(INSTANCE_CUSTOM.y + 0.5));
	col = texelFetch(lamp_tex, id, 0).rgb;
	float size = abs(INSTANCE_CUSTOM.z) * (0.75 + 0.25 * clamp(max(col.r, max(col.g, col.b)), 0.0, 3.0));
	vec3 c = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 vc = VIEW_MATRIX * vec4(c, 1.0);
	// in front of a bulb, along the line of sight so that it stays on it;
	// behind a moon, and leaning back so it clears the table
	if (INSTANCE_CUSTOM.z > 0.0) vc.xyz *= 1.0 - 0.35 / max(length(vc.xyz), 1.0);
	else vc.z += -0.10 - VERTEX.y * size * 0.6;
	vc.xy += VERTEX.xy * size;
	POSITION = PROJECTION_MATRIX * vc;
	col *= INSTANCE_CUSTOM.w * gain;
}
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float f = max(1.0 - r, 0.0);
	float g = f * f * f * 0.75 + exp(-r * r * 22.0) * 0.55;
	ALBEDO = (vec3(1.0) - exp(-col * g * 1.3));
}
