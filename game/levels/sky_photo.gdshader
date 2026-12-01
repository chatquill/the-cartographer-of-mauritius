shader_type sky;
// Photographed sky (CC0 HDRI from Poly Haven) on the sky dome, rotatable so its sun
// can be lined up with the scene's DirectionalLight (see levels/sun_from_sky.gd).

uniform sampler2D panorama : source_color, filter_linear, hint_default_black;
uniform float yaw = 0.0;          // radians added to the panorama's longitude
uniform float exposure = 0.55;
uniform vec3 below_horizon : source_color = vec3(0.32, 0.42, 0.5);

void sky() {
	vec3 d = normalize(EYEDIR);
	float u = fract(atan(d.x, -d.z) / TAU + 0.5 + yaw / TAU);
	float v = acos(clamp(d.y, -1.0, 1.0)) / PI;
	vec3 c = texture(panorama, vec2(u, min(v, 0.499))).rgb * exposure;
	// The pure-sky HDRI has no ground: fade to a hazy sea colour below the horizon.
	COLOR = mix(c, below_horizon * exposure * 1.6, smoothstep(0.0, -0.08, d.y));
}
