shader_type canvas_item;
// A soft shadow (or, by day, a soft light) down both sides, so the words can be read
// whatever is drifting past behind them.
uniform vec4 tint = vec4(0.0, 0.0, 0.0, 1.0);
uniform float left = 0.28;        // how far in it reaches, as fractions of the width
uniform float right = 0.28;
uniform float strength = 0.6;
void fragment() {
	float l = 1.0 - smoothstep(left * 0.35, left, UV.x);
	float r = 1.0 - smoothstep(right * 0.35, right, 1.0 - UV.x);
	float v = smoothstep(0.02, 0.24, UV.y) * (1.0 - smoothstep(0.80, 1.0, UV.y) * 0.5);
	COLOR = vec4(tint.rgb, tint.a * max(l, r) * v * strength);
}
