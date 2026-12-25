shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, shadows_disabled;
// Somebody walked here.
void fragment() {
	vec2 u = (UV - 0.5) * 2.0;
	float d = length(u);
	float in_ = smoothstep(1.0, 0.62, d);
	float rim = smoothstep(0.55, 0.85, d) * smoothstep(1.0, 0.85, d) * smoothstep(-0.2, 0.7, u.y);
	ALBEDO = vec3(1.0) - vec3(0.34, 0.40, 0.42) * in_ + vec3(0.22, 0.20, 0.14) * rim;
}
