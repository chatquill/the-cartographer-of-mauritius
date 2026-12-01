shader_type spatial;
// Placeholder sea and lagoon: colour from water depth (read from the depth buffer),
// turquoise in the shallow lagoon, deep blue offshore, light foam at the shore.
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;

uniform vec3 shallow_color : source_color = vec3(0.25, 0.78, 0.74);
uniform vec3 deep_color : source_color = vec3(0.02, 0.17, 0.38);
uniform vec3 foam_color : source_color = vec3(0.92, 0.96, 0.95);
uniform float deep_at = 12.0;      // metres of water where the colour is fully deep
uniform float foam_depth = 0.35;   // metres
uniform float wave_scale = 0.035;
uniform float wave_speed = 0.04;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear;

float wave(vec2 p, float t) {
	return sin(p.x * 0.9 + t) * 0.5 + sin(p.y * 1.3 - t * 1.2) * 0.3 + sin((p.x + p.y) * 2.1 + t * 0.7) * 0.2;
}

void fragment() {
	float raw = texture(depth_texture, SCREEN_UV).r;
	vec4 ndc = vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	vec4 view = INV_PROJECTION_MATRIX * ndc;
	view.xyz /= view.w;
	vec3 floor_world = (INV_VIEW_MATRIX * vec4(view.xyz, 1.0)).xyz;
	vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float depth = max(world.y - floor_world.y, 0.0);  // vertical water depth in metres
	float t = clamp(depth / deep_at, 0.0, 1.0);

	float w = wave(world.xz * wave_scale * 10.0, TIME * wave_speed * 25.0);
	vec3 col = mix(shallow_color, deep_color, smoothstep(0.0, 1.0, t));
	float foam = 1.0 - smoothstep(0.0, foam_depth, depth + w * 0.08);
	ALBEDO = mix(col, foam_color, foam * 0.8);
	ALPHA = clamp(mix(0.55, 0.95, t) + foam * 0.3, 0.0, 1.0);
	ROUGHNESS = 0.08;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	// fade ripples with distance so they do not alias into a moire pattern
	float near = 1.0 - smoothstep(30.0, 400.0, length(VERTEX));
	NORMAL_MAP = normalize(vec3(0.5 + w * 0.03 * near, 0.5 - w * 0.03 * near, 1.0));
}
