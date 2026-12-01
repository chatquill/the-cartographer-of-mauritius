shader_type spatial;
// Trunks and branches: per-instance tint and the same crown warp as the leaves.
#include "res://world/foliage/variation.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = true;
uniform float plant_height = 6.0;
uniform float warp = 0.0;

varying vec3 v_var;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 origin = MODEL_MATRIX[3].xyz;
	float scale_y = length(MODEL_MATRIX[1].xyz);
	float h = clamp((world.y - origin.y) / (plant_height * scale_y), 0.0, 1.4);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(var_warp(world, origin, h, warp * scale_y), 0.0)).xyz;
	v_var = vec3((var_hash(origin, 3.0) - 0.5) * 0.15, 0.7 + var_hash(origin, 4.0) * 0.5, 0.7 + var_hash(origin, 8.0) * 0.45);
}

void fragment() {
	ALBEDO = var_tint(texture(albedo_tex, UV).rgb, v_var.x, v_var.y, v_var.z);
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = 0.9;
}
