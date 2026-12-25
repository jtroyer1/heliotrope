shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// One lamp on its way to somebody. It has to be seen against a bright sky as well
// as a dark one, so it is painted, not added.
varying flat vec4 col;
void vertex() { col = INSTANCE_CUSTOM; }
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	// a seed: blunt in front, drawn out behind
	float r = length(vec2(d.x > 0.0 ? d.x * 1.35 : d.x, d.y * (1.0 + 0.5 * max(-d.x, 0.0))));
	float core = smoothstep(0.42, 0.12, r);
	float body = smoothstep(0.62, 0.46, r);
	float halo = pow(max(1.0 - r, 0.0), 2.0);
	vec3 c = pow(col.rgb, vec3(2.2));
	ALBEDO = mix(c * 0.85, vec3(1.0, 0.97, 0.86), core);
	ALPHA = clamp(body + halo * 0.45, 0.0, 1.0) * col.a;
}
