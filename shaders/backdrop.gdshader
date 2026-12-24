shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// The world, hung behind the table. Two of them while one is becoming the other.
uniform sampler2D tex0 : source_color, filter_linear, repeat_disable;
uniform sampler2D tex1 : source_color, filter_linear, repeat_disable;
uniform vec4 ring = vec4(0.5, 0.5, -1.0, 0.0);   // centre uv, radius, heat
uniform float aspect = 1.778;
uniform vec3 glow : source_color = vec3(1.0);
uniform float dim = 1.0;
uniform vec4 body = vec4(0.5, 0.18, 0.27, 0.14);   // the machine's silhouette: x, half-width top, half-width bottom, top y
uniform float shoulder = 0.3;
uniform float shade = 0.55;
float h12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
void fragment() {
	vec2 u = SCREEN_UV;
	float d = ring.z - length((u - ring.xy) * vec2(aspect, 1.0));
	float w = smoothstep(-0.006, 0.006, d);
	vec2 bend = normalize(u - ring.xy + 0.0001) * exp(-abs(d) * 14.0) * 0.03 * ring.w;
	vec3 c = mix(texture(tex0, u - bend).rgb, texture(tex1, u - bend).rgb, w);
	c += glow * ring.w * (exp(-abs(d) * 60.0) * 0.8 + step(0.0, d) * exp(-d * 9.0) * 0.25);
	float qx = abs(u.x - body.x) * aspect;
	float dd;
	if (u.y < shoulder) {
		// how far outside the arch, measured along the line to its middle: the same
		// as the straight sides where the two meet, however flat the arch looks
		vec2 q = vec2(qx, shoulder - u.y);
		float k = length(q / vec2(body.y * aspect, max(shoulder - body.w, 0.01)));
		dd = (k - 1.0) * length(q) / max(k, 0.001);
	} else {
		dd = qx - mix(body.y, body.z, (u.y - shoulder) / (1.0 - shoulder)) * aspect;
	}
	c *= 1.0 - shade * exp(-max(dd, 0.0) * 22.0);
	ALBEDO = c * dim + (h12(FRAGCOORD.xy) - 0.5) / 255.0;
}
