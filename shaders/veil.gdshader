shader_type canvas_item;
// Dims the room while the title speaks, most of all behind the words.
uniform float amount = 1.0;
uniform float veil = 0.0;
uniform float aspect = 1.78;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.52)) * vec2(min(aspect, 1.6), 1.0);
	float d = length(p * vec2(0.62, 1.0));
	float a = mix(0.62, 0.14, smoothstep(0.10, 0.70, d));
	COLOR = vec4(0.012, 0.004, 0.020, max(a * amount, veil));
}
