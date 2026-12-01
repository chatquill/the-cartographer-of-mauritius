shader_type spatial;
// Rocks and boulders as weathered volcanic basalt: darkened, desaturated photo-scan with a
// per-instance tone; moss on upward faces (more on low, wetter ground), lichen spots higher
// up, from world-space noise. Logs and stumps use it with basalt = 0 (moss only).
#include "res://world/foliage/variation.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool has_normal = true;
uniform float basalt = 0.7;         // 0 keeps the scan colour, 1 = dark grey basalt
uniform float moss = 0.5;           // overall moss amount
uniform vec3 moss_col : source_color = vec3(0.22, 0.3, 0.12);
uniform vec3 lichen_col : source_color = vec3(0.62, 0.62, 0.5);

varying vec3 v_world;
varying vec3 v_wnormal;
varying vec3 v_var;
varying float v_moss;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_wnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 origin = MODEL_MATRIX[3].xyz;
	v_var = vec3((var_hash(origin, 3.0) - 0.5) * 0.12, 0.6 + var_hash(origin, 4.0) * 0.5, 0.7 + var_hash(origin, 8.0) * 0.55);
	v_moss = moss * clamp(1.2 - origin.y / 400.0, 0.2, 1.2) * (0.3 + var_hash(origin, 11.0));
}

void fragment() {
	vec3 c = texture(albedo_tex, UV).rgb;
	float g = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, vec3(g * 0.32) * vec3(0.92, 0.95, 1.0), basalt);
	c = var_tint(c, v_var.x, v_var.y, v_var.z);
	float up = smoothstep(0.3, 0.85, v_wnormal.y);
	float patch = var_noise3(v_world * 1.7) * 0.7 + var_noise3(v_world * 6.0) * 0.3;
	float m = smoothstep(0.5, 0.65, patch * up * clamp(v_moss, 0.0, 1.2) + 0.15 * v_moss);
	float l = smoothstep(0.66, 0.7, var_noise3(v_world * 9.0 + 3.0)) * (1.0 - m) * 0.55;
	c = mix(c, lichen_col * (0.8 + patch * 0.3), l);
	c = mix(c, moss_col * (0.7 + patch * 0.6), m);
	ALBEDO = c;
	if (has_normal) {
		NORMAL_MAP = texture(normal_tex, UV).rgb;
	}
	ROUGHNESS = mix(0.85, 0.95, m);
}
