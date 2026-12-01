shader_type canvas_item;
// Draws the reveal mask as a hand-drawn chart. Blank parchment where unknown,
// light pencil where walked, sepia ink (with a faint wash) where surveyed.

uniform sampler2D mask : filter_linear;        // R8: 0 unknown, 1 pencil, 2 ink
uniform sampler2D heights : filter_linear;     // RF: metres above sea level
uniform bool has_heights = true;
uniform sampler2D paper_noise : filter_linear, repeat_enable;
uniform float contour_step = 10.0;
uniform vec4 paper : source_color = vec4(0.93, 0.87, 0.72, 1.0);
uniform vec4 pencil : source_color = vec4(0.42, 0.41, 0.4, 1.0);
uniform vec4 ink : source_color = vec4(0.25, 0.15, 0.07, 1.0);
uniform vec4 wash_low : source_color = vec4(0.83, 0.74, 0.45, 1.0);
uniform vec4 wash_high : source_color = vec4(0.55, 0.66, 0.4, 1.0);
uniform vec4 wash_sea : source_color = vec4(0.62, 0.74, 0.74, 1.0);

// 1 on a thin line where v crosses a multiple of step.
float iso_line(float v, float step_size, float width) {
	float f = abs(fract(v / step_size + 0.5) - 0.5) * step_size;
	return 1.0 - smoothstep(0.0, fwidth(v) * width, f);
}

void fragment() {
	float m = texture(mask, UV).r * 255.0;
	float pencil_amt = clamp(m, 0.0, 1.0);
	float ink_amt = clamp(m - 1.0, 0.0, 1.0);
	float h = has_heights ? texture(heights, UV).r : 1.0;

	// Paper with stains.
	float stain = texture(paper_noise, UV).r * 0.6 + texture(paper_noise, UV * 3.7).r * 0.4;
	vec3 col = paper.rgb * (0.9 + 0.12 * stain);

	float coast = iso_line(h, 1000.0, 1.6);           // h == 0 only
	float contour = h > 0.5 ? iso_line(h, contour_step, 1.0) : 0.0;
	float shore_lines = (h < 0.0 && h > -4.0) ? iso_line(h, 1.0, 1.0) * (1.0 + h / 4.0) : 0.0;
	float hatch = h > 0.0 ? step(0.82, fract((UV.x + UV.y) * 220.0)) * 0.25 : 0.0;

	// Pencil layer.
	float pencil_lines = max(max(coast, contour * 0.6), max(shore_lines * 0.5, hatch));
	col = mix(col, pencil.rgb, pencil_amt * (1.0 - ink_amt) * pencil_lines * 0.75);

	// Ink layer with a watercolour wash.
	vec3 wash = h > 0.0 ? mix(wash_low.rgb, wash_high.rgb, clamp(h / 60.0, 0.0, 1.0)) : wash_sea.rgb;
	col = mix(col, col * wash * 1.12, ink_amt * 0.55);
	float ink_lines = max(max(coast, contour * 0.8), shore_lines * 0.7);
	col = mix(col, ink.rgb, ink_amt * ink_lines);

	// Darken the paper edge.
	vec2 e = min(UV, 1.0 - UV);
	col *= 0.82 + 0.18 * smoothstep(0.0, 0.06, min(e.x, e.y));
	COLOR = vec4(col, 1.0);
}
