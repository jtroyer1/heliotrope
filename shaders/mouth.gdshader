shader_type spatial;
render_mode unshaded, cull_disabled;
#include "common.gdshaderinc"
// Its mouth. Lips and teeth know where along the mouth they are (UV.x, -1 .. 1) and which jaw
// they belong to (UV.y), and go where that jaw goes. What is behind them stays where it is.
// Vertex colour: r = lips, g = tongue, b = teeth, nothing = what is behind all that.
uniform vec4 mouth = vec4(0.0, 0.3, 1.0, 1.0);     // open, smile, wide, how much of it there is
uniform int lamp = 0;                               // the lamp that asks for it ..
uniform int knock = 0;                              // .. and three for whoever has knocked: a third of a smile each
uniform float lick = 0.0;
uniform float door = 0.0;                           // the round door below it is open: there is a shaft now, and no gum in it
varying vec3 wp;
varying vec3 wn;
varying vec4 paint;
varying float along;

void vertex() {
	along = UV.x;
	paint = COLOR;
	if (UV.y != 0.0) {
		float u = UV.x;
		float y = UV.y * (mouth.x * (1.0 - u * u) * MOUTH_HALF.y + UV2.x) + lip_mid(u, mouth.y) * MOUTH_HALF.y;
		VERTEX.x += u * MOUTH_HALF.x * mouth.z;
		VERTEX.z -= y;
		NORMAL = normalize(NORMAL + vec3(-u * 0.22 * UV.y * NORMAL.z, 0.0, 0.0));
	} else if (COLOR.g > 0.5) {
		VERTEX.y += lick * UV2.y * (0.30 + 0.08 * sin(TIME * 13.0));
		VERTEX.z += lick * UV2.y * 0.10 * sin(TIME * 6.0);
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (abs(along) > mouth.w * 1.02 && UV.y != 0.0) { discard; }
	vec2 p = tbl(wp);
	if (door > 0.0 && wp.y < -0.03 && distance(p, PALM) < PALM_R + 0.03) { discard; }
	float w = wiped(p);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	vec3 b = mix(p_b0.rgb, p_b1.rgb, w);
	vec3 cd = mix(p_deep0.rgb, p_deep1.rgb, w);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	if (dot(n, v) < 0.0) { n = -n; }
	vec3 L = texelFetch(lamp_tex, ivec2(lamp, 1), 0).rgb;
	if (paint.r > 0.5) {
		L += texelFetch(lamp_tex, ivec2(knock, 1), 0).rgb * smoothstep(-0.30, -0.36, along);
		L += texelFetch(lamp_tex, ivec2(knock + 1, 1), 0).rgb * smoothstep(0.36, 0.30, abs(along));
		L += texelFetch(lamp_tex, ivec2(knock + 2, 1), 0).rgb * smoothstep(0.30, 0.36, along);
	}
	vec3 c;
	if (paint.b > 0.5) {
		c = surf(wp, n, v, vec3(0.96, 0.93, 0.88), 1.6) * (0.55 + 0.45 * smoothstep(-0.24, -0.02, wp.y));
		c += L * 0.10 + vec3(0.90, 0.86, 0.80) * 0.055;      // porcelain, in whatever light
	} else if (paint.r > 0.5) {
		c = surf(wp, n, v, mix(a, vec3(0.75, 0.05, 0.06), 0.35) * 0.75, 2.6);
		float ridge = pow(max(n.y, 0.0), 3.0);
		c += L * (0.25 + 0.75 * ridge) + a * 0.06;
		c += (a + 0.3) * exp(-max(mouth.w * 1.02 - abs(along), 0.0) * 14.0) * smoothstep(1.0, 0.9, mouth.w) * 2.0;
	} else {
		// a warm light burns far down, and flares whenever it says something
		float deep = smoothstep(-0.10, -1.0, wp.y);
		vec3 skin = paint.g > 0.5 ? mix(b, vec3(0.86, 0.10, 0.14), 0.72) : mix(cd, vec3(0.42, 0.03, 0.05), 0.7);
		float wet = paint.g > 0.5 ? 1.5 : 0.7;
		c = surf(wp, n, v, skin * mix(1.0, 0.32, paint.g > 0.5 ? deep * 0.4 : deep), wet) * (1.0 - 0.45 * deep);
		c += mix(a, vec3(1.0, 0.35, 0.12), 0.5) * (0.10 + 0.9 * pulse.z + 0.10 * pulse.x) * deep * (paint.g > 0.5 ? 0.35 : 0.8);
		c += L * 0.25 * skin;
		if (paint.g > 0.5) { c += vec3(0.62, 0.05, 0.08) * (0.16 + 0.30 * dot(L, vec3(0.33))); }
	}
	ALBEDO = expose(c);
}
