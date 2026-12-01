// Per-instance variation shared by leaves, bark, rocks and grass. Everything is derived
// from the instance position (MODEL_MATRIX origin), so it costs no extra data or draw calls.

float var_hash(vec3 p, float salt) {
	return fract(sin(dot(p.xz + vec2(salt * 17.13 + p.y * 0.31, salt * 3.7), vec2(12.9898, 78.233))) * 43758.5453);
}

// Smooth value noise in 3D (crown warp, moss patches, sparse crowns).
float var_h3(vec3 i) {
	return fract(sin(dot(i, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float var_noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(var_h3(i), var_h3(i + vec3(1, 0, 0)), u.x), mix(var_h3(i + vec3(0, 1, 0)), var_h3(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(var_h3(i + vec3(0, 0, 1)), var_h3(i + vec3(1, 0, 1)), u.x), mix(var_h3(i + vec3(0, 1, 1)), var_h3(i + vec3(1, 1, 1)), u.x), u.y),
		u.z);
}

// Hue rotation (radians), then saturation and brightness multipliers.
vec3 var_tint(vec3 c, float hue, float sat, float val) {
	const vec3 k = vec3(0.57735);
	float co = cos(hue);
	c = c * co + cross(k, c) * sin(hue) + k * dot(k, c) * (1.0 - co);
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	return max(mix(vec3(g), c, sat) * val, vec3(0.0));
}

// Crown warp: bends the upper part of a plant into a different silhouette per instance.
// Must be identical for bark and leaves so they stay attached.
vec3 var_warp(vec3 world, vec3 origin, float h, float strength) {
	// Cheap: a few per-instance-phased sine waves over the plant (no noise lookups).
	vec3 q = (world - origin) * 0.22;
	float s1 = var_hash(origin, 5.0) * 6.283;
	float s2 = var_hash(origin, 6.0) * 6.283;
	float s3 = var_hash(origin, 7.0) * 6.283;
	vec3 offs = vec3(sin(q.y * 1.3 + q.z * 0.7 + s1), 0.4 * sin(q.x * 1.1 + q.z * 0.9 + s2), sin(q.y * 1.2 + q.x * 0.6 + s3));
	vec2 lean = vec2(cos(s1), sin(s2)) * 0.6;
	return (offs + vec3(lean.x, 0.0, lean.y)) * strength * h * h;
}
