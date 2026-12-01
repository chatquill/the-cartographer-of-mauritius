shader_type canvas_item;
// Sepia ink creeping in from the screen edges while the player is hurt.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.35, 0.22, 0.1, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 d = UV - 0.5;
	float edge = length(d * vec2(1.0, 0.8)) * 2.0;
	float grain = hash(floor(UV * 240.0)) * 0.15;
	float a = smoothstep(1.05 - strength * 0.55, 1.35, edge + grain);
	COLOR = vec4(ink.rgb, a * clamp(strength * 1.6, 0.0, 0.85));
}
