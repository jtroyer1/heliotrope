shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
// The light around a light.
uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.24, 1.0);
uniform float power = 1.0;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float a = exp(-d * d * 9.0) * 0.55 + exp(-d * d * 60.0) * 1.2;
	ALBEDO = tint.rgb * a * smoothstep(1.0, 0.7, d) * power;
}
