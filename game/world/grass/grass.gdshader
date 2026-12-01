shader_type spatial;
// Grass clumps: alpha-cut blade cards that sway in the trade wind, vary in colour across
// the ground (world-space noise), take their lighting from straight up (soft, no harsh
// card edges), and dissolve out with distance so there is no visible pop.
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "res://world/foliage/variation.gdshaderinc"

uniform sampler2D blades : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint_a : source_color = vec3(0.6, 0.72, 0.38);
uniform vec3 tint_b : source_color = vec3(0.92, 0.82, 0.52);
uniform vec2 wind_dir = vec2(-0.6, 0.8);   // trade winds from the south-east
uniform float wind_strength = 0.12;
uniform float wind_speed = 1.3;
uniform float fade_start = 26.0;
uniform float fade_end = 40.0;
uniform float push_radius = 1.1;   // metres around the player where grass bends away
uniform float push_strength = 0.75;
global uniform vec3 player_position;

varying float v_tint;
varying vec4 v_clump;  // per clump: hue, saturation, brightness, dryness

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = UV.y < 1.0 ? pow(1.0 - UV.y, 2.0) : 0.0;  // UV.y = 1 at the root
	float gust = sin(TIME * wind_speed + dot(world.xz, wind_dir) * 0.35) * 0.6
		+ sin(TIME * wind_speed * 2.3 + world.x * 0.9) * 0.25;
	vec3 push = vec3(wind_dir.x, 0.0, wind_dir.y) * (gust + 0.5) * wind_strength * bend;
	// Bend away from the player and press down a little.
	vec2 away = world.xz - player_position.xz;
	float near = 1.0 - smoothstep(0.0, push_radius, length(away));
	near *= step(abs(world.y - player_position.y), 2.5);
	push += vec3(normalize(away + vec2(1e-4)).x, -0.6, normalize(away + vec2(1e-4)).y) * near * push_strength * bend;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(push, 0.0)).xyz;
	v_tint = noise(world.xz * 0.06) * 0.7 + noise(world.xz * 0.4) * 0.3;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float dry = var_hash(origin, 1.0) < 0.12 ? 0.5 + 0.5 * var_hash(origin, 2.0) : var_hash(origin, 2.0) * 0.25;
	v_clump = vec4((var_hash(origin, 3.0) - 0.5) * 0.25, 0.75 + var_hash(origin, 4.0) * 0.45, 0.8 + var_hash(origin, 8.0) * 0.4, dry);
	NORMAL = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec4 tex = texture(blades, UV);
	float dist = length(VERTEX);
	float keep = 1.0 - smoothstep(fade_start, fade_end, dist);
	float dither = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	if (tex.a < 0.5 || dither > keep) {
		discard;
	}
	vec3 col = tex.rgb * mix(tint_a, tint_b, v_tint);
	col = var_tint(col, v_clump.x, v_clump.y, v_clump.z);
	col = mix(col, vec3(dot(col, vec3(0.45, 0.45, 0.1))) * vec3(1.3, 1.08, 0.62), v_clump.w);  // straw
	col = mix(vec3(dot(col, vec3(0.3, 0.55, 0.15))), col, 0.95);
	ALBEDO = col * mix(0.55, 1.0, 1.0 - UV.y);  // darker at the root
	ROUGHNESS = 0.9;
	BACKLIGHT = vec3(0.25, 0.3, 0.12);
}
