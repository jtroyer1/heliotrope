// Shared by every surface on the table.
//
// Two palettes are always loaded. The boundary between them is a ring that
// grows out of the sunflower when a level turns over, so the whole machine
// changes from the inside out.

global uniform vec4 p_base0 : source_color;
global uniform vec4 p_base1 : source_color;
global uniform vec4 p_deep0 : source_color;
global uniform vec4 p_deep1 : source_color;
global uniform vec4 p_line0 : source_color;
global uniform vec4 p_line1 : source_color;
global uniform vec4 p_a0 : source_color;
global uniform vec4 p_a1 : source_color;
global uniform vec4 p_b0 : source_color;
global uniform vec4 p_b1 : source_color;
global uniform vec4 p_sky0 : source_color;
global uniform vec4 p_sky1 : source_color;
global uniform vec4 p_env0;      // ambient, line glow, gloss, light gain
global uniform vec4 p_env1;
global uniform vec4 wipe;        // centre x, y, radius, heat
global uniform vec4 pulse;       // beat, bass, voice, storm flash
global uniform vec4 ball0;       // x, y, height, brightness
global uniform vec4 ball1;
global uniform vec4 ball2;
global uniform vec4 ball3;
global uniform highp sampler2D light_buf : filter_linear, repeat_disable;
global uniform highp sampler2D lamp_tex : filter_nearest, repeat_disable;

const float LB_SCALE = 4.0;

vec2 tbl(vec3 w) { return vec2(w.x, -w.z); }
vec2 tuv(vec2 p) { return vec2((p.x + 8.55) / 18.0, (26.0 - p.y) / 27.0); }     // Layout.MAP

// where its mouth is (Layout.MOUTH), and the line it follows when it smiles
const vec2 MOUTH = vec2(0.0, 12.62);
const vec2 MOUTH_HALF = vec2(0.90, 0.36);
float lip_mid(float u, float smile) { return smile * (u * u - 0.40); }

float wiped(vec2 p) { return smoothstep(-0.12, 0.12, wipe.z - distance(p, wipe.xy)); }
float wipe_edge(vec2 p) {
	float d = wipe.z - distance(p, wipe.xy);
	return wipe.w * (exp(-abs(d) * 5.0) * 2.2 + step(0.0, d) * exp(-d * 1.1) * 0.7);
}

vec3 lamps_at(vec2 p) { return texture(light_buf, tuv(p)).rgb * LB_SCALE; }

// soft shoulder: bright colours open toward white the way a lamp does
vec3 expose(vec3 c) {
	float m = max(c.r, max(c.g, c.b));
	c = mix(c, vec3(m), smoothstep(1.2, 7.0, m) * 0.75);
	// half the curve is applied to brightness alone, so colour survives being lit
	vec3 each = vec3(1.0) - exp(-c * 1.25);
	vec3 kept = c / max(m, 0.0001) * (1.0 - exp(-m * 1.25));
	return mix(each, kept, 0.6);
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}

// what a shiny thing sees when it looks away from the table
vec3 sky_env(vec3 r, vec3 sky, vec3 a) {
	float up = r.y;
	vec3 c = sky * (0.25 + 0.75 * smoothstep(-0.1, 0.9, up));
	// two long studio softboxes, because chrome needs something to be proud of
	float s1 = smoothstep(0.06, 0.0, abs(r.x + 0.35 * r.z - 0.42) - 0.05) * smoothstep(0.25, 0.7, up);
	float s2 = smoothstep(0.05, 0.0, abs(r.x + 0.2 * r.z + 0.55) - 0.03) * smoothstep(0.3, 0.8, up);
	return c + (a * 0.7 + 0.45) * (s1 * 0.9 + s2 * 0.5);
}

vec3 surf(vec3 wp, vec3 n, vec3 v, vec3 albedo, float gloss) {
	vec2 p = tbl(wp);
	float w = wiped(p);
	vec4 env = mix(p_env0, p_env1, w);
	vec3 sky = mix(p_sky0.rgb, p_sky1.rgb, w);
	vec3 a = mix(p_a0.rgb, p_a1.rgb, w);
	// lamps light a thing from the side it faces
	vec3 L = lamps_at(p + vec2(n.x, -n.z) * 0.45) * (0.45 + 0.55 * clamp(1.0 - n.y * 0.55, 0.0, 1.0)) * env.w;
	L *= exp(-max(wp.y, 0.0) * 0.38);
	vec3 amb = (sky * 0.8 + 0.2) * env.x * (0.45 + 0.55 * clamp(n.y, -0.2, 1.0));
	float key = pow(max(dot(n, normalize(vec3(-0.35, 0.8, 0.45))), 0.0), 2.0) * env.x * 0.9;
	vec3 c = albedo * (amb + L + key);
	vec3 r = reflect(-v, n);
	float f = 0.05 + 0.95 * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	vec3 rf = sky_env(r, sky, a) * (0.15 + env.x) + lamps_at(p + vec2(r.x, -r.z) * 0.9) * 0.8;
	c += rf * f * gloss;
	c += mix(p_a1.rgb, vec3(1.0), 0.4) * wipe_edge(p) * (0.25 + albedo);
	return c;
}
