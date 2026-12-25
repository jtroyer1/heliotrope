shader_type canvas_item;
render_mode blend_add, unshaded;
// One soft pool of light per lamp, drawn into the light buffer.
global uniform highp sampler2D lamp_tex : filter_nearest, repeat_disable;
varying flat vec3 col;
void vertex() {
	ivec2 id = ivec2(int(INSTANCE_CUSTOM.x + 0.5), int(INSTANCE_CUSTOM.y + 0.5));
	vec4 lamp = texelFetch(lamp_tex, id, 0);
	col = lamp.rgb * lamp.a * INSTANCE_CUSTOM.z;
}
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r2 = dot(d, d);
	float f = max(1.0 - r2, 0.0);
	COLOR = vec4(col * f * f * (0.35 + 0.65 / (1.0 + r2 * 14.0)) * 0.25, 1.0);
}
