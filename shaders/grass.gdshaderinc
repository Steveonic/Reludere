uniform float patch_size = 60.0;
uniform float smooth_mix = 0.35;
uniform float edge_warp = 0.6;
uniform float cell_sharp = 12.0;
uniform float tone_gain = 1.8;
uniform int seed_salt = 0;
uniform float soft_zone = 40.0;
uniform float soft_max = 2.6;
const float LEVELS = 4.0;
const float PERIOD_PATCHES = 60.0;
const float WARP_NODES = 50.0;
const float SMOOTH_NODES = 24.0;
uint pcg(uint v) {
	uint s = v * 747796405u + 2891336453u;
	uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
	return (w >> 22u) ^ w;
}
vec3 lattice_hash(vec2 node, float period, uint salt) {
	node = mod(node, period);
	uint key = uint(node.x) * 1597334677u ^ uint(node.y) * 3812015801u
		^ (salt + uint(seed_salt) * 2654435761u);
	uint h = pcg(key);
	return vec3(float(h & 1023u), float((h >> 10u) & 1023u), float((h >> 20u) & 1023u)) * (1.0 / 1024.0);
}
vec3 smooth_noise(vec2 p, float period, uint salt) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec3 a = lattice_hash(i, period, salt);
	vec3 b = lattice_hash(i + vec2(1.0, 0.0), period, salt);
	vec3 c = lattice_hash(i + vec2(0.0, 1.0), period, salt);
	vec3 d = lattice_hash(i + vec2(1.0, 1.0), period, salt);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float tone_procedural(vec2 p) {
	p = mod(p, PERIOD_PATCHES * patch_size);
	if (edge_warp > 0.0) {
		vec2 w = smooth_noise(p / (patch_size * 1.2), WARP_NODES, 41u).xy - 0.5;
		p += w * 2.0 * edge_warp * patch_size;
	}
	vec2 g = p / patch_size;
	vec2 gi = floor(g);
	float acc = 0.0;
	float wsum = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 id = gi + vec2(float(i), float(j));
			vec3 h = lattice_hash(id, PERIOD_PATCHES, 21u);
			vec2 center = id + 0.5 + (h.xy - 0.5) * 0.8;
			vec2 d = g - center;
			float weight = exp(-cell_sharp * dot(d, d));
			acc += weight * h.z;
			wsum += weight;
		}
	}
	float patch_value = acc / max(wsum, 0.0001);
	float large = 0.5;
	if (smooth_mix > 0.0) {
		large = smooth_noise(p / (patch_size * 2.5), SMOOTH_NODES, 43u).x;
	}
	float f = mix(patch_value, large, smooth_mix);
	return clamp((f - 0.5) * tone_gain + 0.5, 0.0, 1.0) * LEVELS;
}
uniform sampler2D palette : source_color, filter_nearest, repeat_disable;
uniform sampler2D tone_tex : filter_linear, repeat_enable;
uniform bool tone_tex_ready = false;
uniform float aspect = 0.7071;
uniform float dither_band = 0.6;
uniform float pixel_size = 1.0;
uniform float base_height = 540.0;
uniform float dither_pixel = 1.0;
uniform bool smooth_shading = false;
const float SPRITE = 16.0;
vec2 to_game(vec2 world_xz) {
	return vec2(world_xz.x, world_xz.y * aspect) / pixel_size;
}
float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}
float bayer4(vec2 a) {
	return bayer2(a * 0.5) * 0.25 + bayer2(a);
}
float bayer8(vec2 a) {
	return bayer4(a * 0.5) * 0.25 + bayer2(a);
}

vec2 dither_cell(vec2 screen_uv, vec2 viewport_size) {
	float cell = max(dither_pixel * viewport_size.y / max(base_height, 1.0), 1.0);
	return floor(screen_uv * viewport_size / cell);
}
vec3 pal(float level) {
	return textureLod(palette, vec2((clamp(level, 0.0, LEVELS - 1.0) + 0.5) / LEVELS, 0.5), 0.0).rgb;
}
vec3 pal_smooth(float t) {
	float x = clamp(t - 0.5, 0.0, LEVELS - 1.0);
	float i = floor(x);
	return mix(pal(i), pal(i + 1.0), x - i);
}
vec2 tone_and_band(vec2 p) {
	if (tone_tex_ready) {
		vec2 packed_value = textureLod(tone_tex, p / (PERIOD_PATCHES * patch_size), 0.0).rg;
		return vec2(packed_value.r * LEVELS, max(packed_value.g * 4.0, dither_band));
	}
	return vec2(tone_procedural(p), dither_band);
}
float dithered(float v, vec2 px, float band) {
	return clamp(floor(v + (bayer8(px) - 0.5) * band), 0.0, LEVELS - 1.0);
}
