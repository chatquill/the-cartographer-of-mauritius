shader_type canvas_item;
// Composes the parchment chart: aged paper, then the cached ink layers revealed by the
// player's map (unknown = blank paper with a faint coast, pencil = grey sketch,
// ink = full sepia ink with a light watercolour wash). Strengths come from ChartInk.

uniform sampler2D mask : filter_linear;                 // R8: 0 unknown, 1 pencil, 2 ink
uniform sampler2D heights : filter_linear;              // RF: metres above sea level
uniform sampler2D content : filter_linear_mipmap;       // land and water line work
uniform sampler2D coast : filter_linear_mipmap;
uniform sampler2D rhumbs : filter_linear_mipmap;
uniform sampler2D overlay : filter_linear_mipmap;       // border, rose, scale, cartouche
uniform sampler2D paper_noise : filter_linear, repeat_enable;
uniform bool has_layers = false;
uniform bool has_heights = false;
uniform vec3 content_strength = vec3(0.0, 0.8, 1.0);
uniform vec3 coast_strength = vec3(0.32, 0.85, 1.0);
uniform vec4 paper : source_color = vec4(0.93, 0.87, 0.72, 1.0);
uniform vec4 pencil : source_color = vec4(0.3, 0.29, 0.28, 1.0);
uniform vec4 wash_low : source_color = vec4(0.86, 0.78, 0.5, 1.0);
uniform vec4 wash_high : source_color = vec4(0.62, 0.7, 0.45, 1.0);
uniform vec4 wash_sea : source_color = vec4(0.68, 0.78, 0.74, 1.0);

float by_state(vec3 s, float m) {
	return m < 1.0 ? mix(s.x, s.y, m) : mix(s.y, s.z, m - 1.0);
}

// Ink where the paper is fully inked, graphite where it is only pencilled.
vec3 ink_or_pencil(vec3 ink_rgb, vec3 base, float m) {
	float dark = clamp(1.0 - dot(ink_rgb, vec3(0.333)) / dot(paper.rgb, vec3(0.333)), 0.0, 1.0);
	vec3 graphite = mix(base, pencil.rgb, dark);
	return mix(graphite, ink_rgb, clamp(m - 1.0, 0.0, 1.0));
}

void fragment() {
	float m = clamp(texture(mask, UV).r * 255.0, 0.0, 2.0);
	float h = has_heights ? texture(heights, UV).r : 1.0;

	// Aged paper: blotchy stains, two fold lines, darker worn edges.
	float stain = texture(paper_noise, UV * 1.3).r * 0.6 + texture(paper_noise, UV * 4.1).r * 0.4;
	vec3 col = paper.rgb * (0.88 + 0.16 * stain);
	col *= 1.0 - 0.06 * smoothstep(0.62, 0.8, texture(paper_noise, UV * 0.7 + 0.3).r);
	float fold = max(1.0 - smoothstep(0.0, 0.004, abs(UV.x - 0.5)), 1.0 - smoothstep(0.0, 0.004, abs(UV.y - 0.5)));
	col *= 1.0 - 0.07 * fold;

	// Pencilled ground gets a light graphite shading; surveyed ground a watercolour wash.
	float ink_amt = clamp(m - 1.0, 0.0, 1.0);
	float pencil_amt = clamp(m, 0.0, 1.0) * (1.0 - ink_amt);
	col = mix(col, col * mix(vec3(1.0), pencil.rgb * 2.4, 0.35), pencil_amt * (h > 0.0 ? 1.0 : 0.4));
	vec3 wash = h > 0.0 ? mix(wash_low.rgb, wash_high.rgb, clamp(h / 300.0, 0.0, 1.0)) : wash_sea.rgb;
	float near_land = h > 0.0 ? 1.0 : smoothstep(-25.0, -1.0, h);
	col = mix(col, col * wash * 1.12, ink_amt * 0.5 * near_land);

	if (has_layers) {
		vec4 r = texture(rhumbs, UV);
		col = mix(col, r.rgb, r.a * (h > 0.0 ? 0.25 : 1.0));
		vec4 c = texture(content, UV);
		col = mix(col, ink_or_pencil(c.rgb, col, m), c.a * by_state(content_strength, m));
		vec4 k = texture(coast, UV);
		col = mix(col, ink_or_pencil(k.rgb, col, max(m, 1.0)), k.a * by_state(coast_strength, m));
		vec4 o = texture(overlay, UV);
		col = mix(col, o.rgb, o.a);
	}

	vec2 e = min(UV, 1.0 - UV);
	col *= 0.78 + 0.22 * smoothstep(0.0, 0.05, min(e.x, e.y));
	COLOR = vec4(col, 1.0);
}
