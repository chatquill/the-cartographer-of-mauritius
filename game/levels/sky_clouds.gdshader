shader_type sky;
// Tropical day sky: blue gradient, sun disc with glow, and soft trade-wind clouds
// drifting from the south-east. Procedural, no textures.

uniform vec3 zenith_color : source_color = vec3(0.14, 0.36, 0.74);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.8, 0.92);
uniform vec3 ground_color : source_color = vec3(0.2, 0.3, 0.38);
uniform vec3 cloud_color : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shadow : source_color = vec3(0.62, 0.68, 0.78);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.42;
uniform float cloud_scale = 1.6;
uniform vec2 wind = vec2(-0.004, 0.003);
uniform float sun_size = 0.9995;
uniform float sun_glow = 6.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = EYEDIR;
	float up = dir.y;
	vec3 col = mix(horizon_color, zenith_color, pow(clamp(up, 0.0, 1.0), 0.55));
	if (up < 0.0) {
		col = mix(horizon_color, ground_color, clamp(-up * 4.0, 0.0, 1.0));
	}
	vec3 sun_dir = LIGHT0_DIRECTION;
	float sun_dot = dot(dir, sun_dir);
	col += LIGHT0_COLOR * pow(max(sun_dot, 0.0), 220.0) * 0.6;
	if (sun_dot > sun_size) {
		col = mix(col, vec3(1.0, 0.98, 0.9) * sun_glow, smoothstep(sun_size, sun_size + 0.0002, sun_dot));
	}
	if (up > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 uv = dir.xz / (up + 0.12) * cloud_scale + TIME * wind;
		float n = fbm(uv);
		float c = smoothstep(1.0 - cloud_cover, 1.0 - cloud_cover + 0.25, n);
		float shade = smoothstep(0.35, 0.9, fbm(uv + vec2(0.08, 0.06)));
		vec3 cloud = mix(cloud_color, cloud_shadow, shade * 0.7);
		cloud += LIGHT0_COLOR * pow(max(sun_dot, 0.0), 12.0) * 0.25;
		col = mix(col, cloud, c * smoothstep(0.0, 0.12, up));
	}
	COLOR = col;
}
