shader_type spatial;
// Sea and lagoon. The sea floor is seen through the water (refraction) and fades with
// depth (Beer-Lambert absorption): clear turquoise over sand, deep blue offshore.
// Two scrolling normal maps for ripples, sky reflection from Godot's sky radiance
// (low roughness + Fresnel), soft foam where the water meets the shore.
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.16, 0.62, 0.6);
uniform vec3 deep_color : source_color = vec3(0.01, 0.12, 0.26);
uniform vec3 foam_color : source_color = vec3(0.92, 0.95, 0.94);
uniform vec3 absorption = vec3(0.7, 0.16, 0.11);  // per metre, red goes first
uniform float min_tint = 0.3;      // lagoon colour even over very shallow sand
uniform float deep_at = 14.0;      // metres where the water reads as fully deep
uniform float foam_depth = 0.45;   // metres
uniform float refraction = 0.03;
uniform sampler2D normal_a : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_b : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale_a = 0.045;  // repeats per metre
uniform float normal_scale_b = 0.012;
uniform vec2 flow_a = vec2(0.010, 0.006);
uniform vec2 flow_b = vec2(-0.004, 0.007);
uniform float normal_strength = 0.55;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

float floor_depth(vec2 screen_uv, vec3 vertex, mat4 inv_proj, mat4 inv_view) {
	float raw = texture(depth_texture, screen_uv).r;
	vec4 view = inv_proj * vec4(screen_uv * 2.0 - 1.0, raw, 1.0);
	view.xyz /= view.w;
	vec3 floor_world = (inv_view * vec4(view.xyz, 1.0)).xyz;
	vec3 surface = (inv_view * vec4(vertex, 1.0)).xyz;
	return max(surface.y - floor_world.y, 0.0);
}

void fragment() {
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 na = texture(normal_a, world.xz * normal_scale_a + TIME * flow_a).xyz;
	vec3 nb = texture(normal_b, world.xz * normal_scale_b + TIME * flow_b).xyz;
	vec3 n = normalize(mix(na, nb, 0.5));
	float dist = length(VERTEX);
	float detail = mix(normal_strength, normal_strength * 0.25, smoothstep(50.0, 900.0, dist));
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = detail;

	float depth = floor_depth(SCREEN_UV, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec2 offset = (n.xy - 0.5) * refraction * clamp(depth, 0.0, 1.0) * (1.0 - smoothstep(20.0, 200.0, dist));
	vec2 uv = SCREEN_UV + offset;
	// Don't pull in things above the water (e.g. the player's legs).
	if (floor_depth(uv, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX) <= 0.0) {
		uv = SCREEN_UV;
	}
	depth = floor_depth(uv, VERTEX, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	vec3 seabed = textureLod(screen_texture, uv, 0.0).rgb;
	vec3 transmit = exp(-absorption * depth);
	float t = smoothstep(0.0, deep_at, depth);
	vec3 water = mix(shallow_color, deep_color, t);
	vec3 see_through = transmit * (1.0 - t) * (1.0 - min_tint * smoothstep(0.0, 0.8, depth));
	vec3 col = seabed * see_through + water * (1.0 - see_through) * 0.9;
	// Fresnel: at grazing angles the surface reflects the sky (from specular) instead.
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	col *= 1.0 - fresnel;

	float foam = (1.0 - smoothstep(0.0, foam_depth, depth)) * smoothstep(0.35, 0.65, n.x + n.y * 0.5);
	foam += (1.0 - smoothstep(0.0, foam_depth * 0.35, depth)) * 0.6;
	EMISSION = mix(col, foam_color, clamp(foam, 0.0, 0.85)) * 0.55;
	ALBEDO = mix(vec3(0.0), foam_color, clamp(foam, 0.0, 0.85));
	ROUGHNESS = mix(0.03, 0.6, clamp(foam, 0.0, 1.0));
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = 1.0;
}
