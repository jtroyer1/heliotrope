shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	ALBEDO = COLOR.rgb * (e * 0.5 + pow(e, 6.0) * 1.8) * COLOR.a;
}
