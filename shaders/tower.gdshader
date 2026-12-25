shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// One course of bricks that goes round and round until it is a tower. It is laid
// along the ramp, brick by brick, and the band at the top of every wall says we.
//   UV = distance along the ramp, height up the wall;  UV2 = storey, what it is
uniform sampler2D we_tex : filter_linear_mipmap, repeat_disable;
uniform float built = 0.0;      // storeys, counting along the ramp
uniform float heat = 0.0;       // the newest bricks are still warm
uniform float green = 0.0;      // later on, somebody planted it
uniform float dream = 0.0;      // or it was never there
uniform float light = 0.0;      // somebody is home
uniform float seen = 1.0;
varying vec3 wp;
varying vec3 wn;
varying vec3 at;
const float H = 1.25;           // one storey
void vertex() {
	at = VERTEX;
	vec3 v = VERTEX;
	v.xz += dream * 0.16 * vec2(sin(v.y * 1.9 + TIME * 1.3), cos(v.y * 1.5 - TIME * 1.1));
	VERTEX = v;
	wp = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float kind = UV2.y;
	float s = UV.x;
	float y = UV.y;
	float a_px = fwidth(s) + fwidth(y);
	vec3 clay = vec3(0.80, 0.49, 0.25);
	vec3 pale = vec3(0.98, 0.86, 0.62);
	vec3 blue = vec3(0.015, 0.12, 0.42);
	vec3 gold = vec3(1.0, 0.66, 0.16);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	bool back = dot(n, v) < 0.0;
	vec3 alb = clay;
	float glow = 0.0;
	float shade = 1.0;
	float gloss = 0.0;
	float when = UV2.x;
	if (kind < 0.5) {
		// the wall: brick, an arcade, a glazed band, and steps along the top
		float course = 0.104;
		float row = floor(y / course);
		float off = mod(row, 2.0) * 0.13;
		float bx = floor((s + off) / 0.26);
		float rnd = hash12(vec2(bx, row));
		when += row / 14.0 * 0.12 + rnd * 0.05;
		float step_ = abs(fract(s / 0.42) - 0.5);
		float top = H + (step_ < 0.16 ? 0.24 : (step_ < 0.33 ? 0.13 : 0.02));
		if (y > top || when > built) { discard; }
		vec2 f = vec2(fract((s + off) / 0.26) * 0.26, mod(y, course));
		float line = smoothstep(0.016, 0.004, min(min(f.x, 0.26 - f.x), min(f.y, course - f.y)));
		line *= 1.0 - smoothstep(0.02, 0.08, a_px);
		alb = mix(clay, pale, 0.25 + 0.55 * rnd * rnd) * (0.86 + 0.24 * rnd);
		// arches
		float ax = (fract(s / 0.98) - 0.5) * 0.98;
		float ay = y - 0.56;
		float d = max(abs(ax) - 0.27, ay);
		d = ay > 0.0 ? length(vec2(ax, ay)) - 0.27 : d;
		d = max(d, 0.10 - y);
		float ed = max(a_px, 0.012);
		float hole = smoothstep(ed, -ed, d);
		float rim = smoothstep(ed, -ed, abs(d - 0.045) - 0.030);
		alb = mix(alb, blue * 1.5, rim);
		float id = hash12(vec2(floor(s / 0.98), 7.0));
		float lamp = exp(-dot(vec2(ax, y - 0.42) * vec2(3.4, 2.6), vec2(ax, y - 0.42) * vec2(3.4, 2.6))) * (0.75 + 0.25 * sin(TIME * (2.0 + 3.0 * id) + id * 40.0));
		alb = mix(alb, vec3(0.05, 0.03, 0.09), hole);
		glow += hole * lamp * (0.55 + 0.9 * light) * step(id, 0.30 + 0.7 * light);
		// the band
		float band = smoothstep(ed, -ed, abs(y - 0.985) - 0.105);
		float cell = floor(s / 0.47);
		vec2 cu = vec2(fract(s / 0.47), 1.0 - (y - 0.88) / 0.21);
		float w = mod(cell * 7.0 + floor(when) * 5.0, 35.0);
		vec2 g = (vec2(mod(w, 4.0), floor(w / 4.0)) + clamp(cu, 0.01, 0.99)) / vec2(4.0, 9.0);
		float ink = textureGrad(we_tex, g, dFdx(s) / 0.47 * vec2(0.25, 0.0), dFdy(vec2(0.0, y)) / 0.21 * 0.111).r;
		alb = mix(alb, mix(blue, vec3(1.0, 0.93, 0.74), smoothstep(0.25, 0.6, ink)), band);
		float trim = smoothstep(ed, -ed, abs(abs(y - 0.985) - 0.130) - 0.020);
		alb = mix(alb, gold, trim);
		gloss = band * 0.7 + trim;
		alb *= 1.0 - line * 0.42 * (1.0 - hole) * (1.0 - band);
		shade *= mix(0.66, 1.0, smoothstep(0.0, 0.30, y));
		if (back) { alb = vec3(0.30, 0.17, 0.12) * (0.7 + 0.5 * rnd); glow += 0.10; shade = 0.9; }
	} else if (kind < 1.5) {
		// the ramp: pale stone, worn down the middle by everybody
		if (when > built) { discard; }
		float slab = hash12(vec2(floor(s / 0.34), 3.0));
		alb = pale * (0.80 + 0.22 * slab) * mix(0.86, 1.05, smoothstep(0.42, 0.12, abs(y - 0.5)));
		alb *= 1.0 - 0.3 * smoothstep(0.03, 0.008, min(fract(s / 0.34), 1.0 - fract(s / 0.34)) * 0.34);
		shade *= mix(0.62, 1.0, smoothstep(0.0, 0.45, y));
	} else {
		// the floor they have got to: planks, and a light from below
		float r = length(at.xz);
		alb = vec3(0.42, 0.24, 0.13) * (0.8 + 0.3 * hash12(vec2(floor(at.x / 0.22), 1.0)));
		glow += 0.9 * exp(-r * r * 0.5) * (0.7 + 0.5 * light);
	}
	// what was planted: it starts on the ramps and hangs down the walls
	float leaf = 0.0;
	if (green > 0.0 && kind < 1.5 && !back) {
		float drop_ = kind < 0.5 ? smoothstep(0.15, 1.0, (y + (vnoise(vec2(s * 2.6, 3.0)) - 0.35) * 1.3) / H) : 1.0 - smoothstep(0.35, 0.8, abs(y - 0.8));
		float tuft = vnoise(vec2(s, y) * 9.0) * 0.6 + vnoise(vec2(s, y) * 21.0) * 0.4;
		leaf = smoothstep(0.42, 0.52, tuft * 0.55 + drop_ * 0.55 * green);
		vec3 lc = mix(vec3(0.05, 0.22, 0.05), vec3(0.36, 0.62, 0.12), tuft);
		float petal = step(0.86, hash12(floor(vec2(s, y) * 11.0)));
		lc = mix(lc, mix(vec3(1.0, 0.35, 0.40), vec3(1.0, 0.85, 0.35), hash12(floor(vec2(s, y) * 3.0))), petal * 0.9);
		alb = mix(alb, lc, leaf);
		gloss *= 1.0 - leaf;
	}
	float sun = clamp(dot(n, normalize(vec3(-0.62, 0.55, 0.56))), 0.0, 1.0);
	float w0 = wiped(tbl(wp));
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w0);
	vec3 c = alb * shade * (sky * 0.42 + 0.16 + vec3(1.0, 0.86, 0.66) * sun * 1.05);
	vec3 r = reflect(-v, n);
	c += gold * gloss * pow(max(dot(r, normalize(vec3(-0.4, 0.75, 0.5))), 0.0), 9.0) * 0.8;
	c += vec3(1.0, 0.62, 0.22) * glow;
	float warm = exp(-max(built - when, 0.0) * 5.0) * heat;
	c = mix(c, vec3(1.0, 0.72, 0.28) * 2.2, warm * 0.85);
	if (dream > 0.0) {
		// remembered from a picture: the right lines, in the wrong light
		float lum = dot(c, vec3(0.3, 0.6, 0.1));
		vec3 pa = mix(p_a0.rgb, p_a1.rgb, w0);
		vec3 pb = mix(p_b0.rgb, p_b1.rgb, w0);
		vec3 q = mix(pb * 0.34, pa * 1.25, smoothstep(0.16, 0.62, lum)) * (0.55 + 0.6 * lum);
		if (back) { q = pb * 0.16; }
		c = mix(c, q, dream);
		// it comes in slices, the way things over hot ground do
		if (abs(fract(at.y * 1.35 + TIME * 0.16) - 0.5) * 2.0 > seen) { discard; }
	}
	ALBEDO = expose(c);
}
