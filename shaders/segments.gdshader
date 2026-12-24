shader_type canvas_item;
// Two rows of sixteen sixteen-segment characters: the glass the machine talks through.
// Each texel of `segs` is one segment, already glowing up or dying away.
uniform sampler2D segs : filter_nearest, repeat_disable;
uniform sampler2D cells : filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec2 size = vec2(640.0, 140.0);
uniform vec4 inner = vec4(10.0, 10.0, 620.0, 120.0);    // x, y, w, h of the characters
uniform float gap = 8.0;                                // between the rows
uniform float gain = 1.0;

// ends of the sixteen strokes in a 1 x 1.62 cell
const vec4 S[16] = vec4[16](
	vec4(0.20, 0.14, 0.47, 0.14), vec4(0.53, 0.14, 0.80, 0.14),
	vec4(0.83, 0.18, 0.83, 0.76), vec4(0.83, 0.86, 0.83, 1.44),
	vec4(0.53, 1.48, 0.80, 1.48), vec4(0.20, 1.48, 0.47, 1.48),
	vec4(0.17, 0.86, 0.17, 1.44), vec4(0.17, 0.18, 0.17, 0.76),
	vec4(0.21, 0.81, 0.46, 0.81), vec4(0.54, 0.81, 0.79, 0.81),
	vec4(0.265, 0.27, 0.425, 0.68), vec4(0.50, 0.21, 0.50, 0.74), vec4(0.735, 0.27, 0.575, 0.68),
	vec4(0.265, 1.35, 0.425, 0.94), vec4(0.50, 0.88, 0.50, 1.41), vec4(0.735, 1.35, 0.575, 0.94));

float stroke(vec2 p, vec4 s, float th) {
	vec2 c = (s.xy + s.zw) * 0.5;
	vec2 d = s.zw - s.xy;
	float h = length(d) * 0.5;
	d /= h * 2.0;
	vec2 q = p - c;
	float along = abs(dot(q, d)) - h;
	float across = abs(q.x * d.y - q.y * d.x);
	return max(across - th, along + across - th * 0.4);
}

float box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * size;
	float card = box(px - size * 0.5, size * 0.5 - 2.0, min(size.y * 0.16, 18.0));
	float in_card = smoothstep(1.0, -1.0, card);
	float rowh = (inner.w - gap) * 0.5;
	vec2 q = px - inner.xy;
	float row = step(rowh + gap * 0.5, q.y);
	float y = (q.y - row * (rowh + gap)) / rowh * 1.62;
	float cw = inner.z / 16.0;
	float x = q.x / cw + (0.81 - y) * -0.105;       // lean forward a little
	float col = floor(x);
	float core = 0.0;
	float halo = 0.0;
	float ghost = 0.0;
	if (col >= 0.0 && col < 16.0 && y > -0.12 && y < 1.74) {
		vec2 p = vec2(x - col, y);
		float e = 1.62 / rowh * 0.8;
		for (int i = 0; i < 16; i++) {
			float v = texelFetch(segs, ivec2(int(col), int(row) * 18 + i), 0).r * 1.5;
			float d = stroke(p, S[i], 0.047);
			float k = smoothstep(e, -e, d);
			ghost += k;
			core += k * v;
			halo += v * exp(-max(d, 0.0) * 15.0);
		}
		// the point and the comma live in the corner between two characters
		for (int i = 0; i < 2; i++) {
			float v = texelFetch(segs, ivec2(int(col), int(row) * 18 + 16 + i), 0).r * 1.5;
			float d = i == 0 ? length(p - vec2(0.955, 1.49)) - 0.055 : stroke(p, vec4(0.955, 1.52, 0.90, 1.66), 0.03);
			float k = smoothstep(e, -e, d);
			ghost += k * (i == 0 ? 1.0 : 0.0);
			core += k * v;
			halo += v * exp(-max(d, 0.0) * 15.0);
		}
		// halos must be gone by the time the next character begins
		halo *= smoothstep(0.0, 0.10, p.x) * smoothstep(1.02, 0.92, p.x);
	}
	vec2 cuv = vec2(q.x / inner.z, (q.y / inner.w));
	float mist = texture(cells, clamp(cuv, vec2(0.0), vec2(1.0))).r;
	mist *= smoothstep(-0.10, 0.05, cuv.x) * smoothstep(1.10, 0.95, cuv.x) * smoothstep(-0.35, 0.15, cuv.y) * smoothstep(1.35, 0.85, cuv.y);
	vec3 t = tint.rgb;
	vec3 c = vec3(0.010, 0.009, 0.013) + t * 0.012;
	c += t * min(ghost, 1.0) * 0.045;
	c += t * mist * 0.13;
	c += t * halo * 0.42 * gain;
	c += mix(t, vec3(1.0), 0.38) * core * 1.05 * gain;
	// glass: one long reflection and a fine bright edge
	float sheen = smoothstep(0.0, 1.0, 1.0 - abs(UV.x * 1.15 + UV.y * 0.22 - 0.42) * 5.0);
	c += vec3(0.05, 0.05, 0.06) * sheen * (1.0 - UV.y) * 0.6;
	float edge = exp(-abs(card + 1.5) * 0.9);
	c += (t * 0.55 + 0.06) * edge * (0.55 + 0.45 * (1.0 - UV.y));
	COLOR = vec4(c, in_card * mix(0.86, 1.0, clamp(core, 0.0, 1.0)));
}
