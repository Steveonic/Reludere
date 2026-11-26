shader_type canvas_item;

uniform sampler2D field_map : filter_linear, repeat_disable;
uniform sampler2D palette : filter_nearest, repeat_disable;

uniform vec2 field_size = vec2(512.0, 256.0);
uniform vec2 field_origin = vec2(0.0);

uniform float pixel_size = 1.0;
uniform float dither_band = 0.8;
uniform float tip_fade = 0.6;
uniform float blade_height = 8.0;
uniform float blade_width = 6.0;
uniform float tuft_chance = 0.08;

const int MAX_BLADE = 16;
const float LEVELS = 4.0;
const float TUFT_CELL = 20.0;

varying vec2 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y);
}

float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(a * 0.5) * 0.25 + bayer2(a);
}

vec2 to_uv(vec2 p) {
	return (p - field_origin) / field_size + 0.5;
}

float field_value(vec2 p) {
	return textureLod(field_map, to_uv(p), 0.0).r * LEVELS;
}

float level(vec2 p) {
	return min(floor(field_value(p)), LEVELS - 1.0);
}

vec3 pal(float l) {
	return textureLod(palette, vec2((clamp(l, 0.0, LEVELS - 1.0) + 0.5) / LEVELS, 0.5), 0.0).rgb;
}

float blade_h(vec2 r) {
	float x = r.x + 37.0 * hash(vec2(floor(r.y / 8.0), 5.0));
	float cell = floor(x / blade_width);
	float u = fract(x / blade_width);
	float peak = mix(0.2, 0.8, hash(vec2(cell, 7.0)));
	float tri = u < peak ? u / peak : (1.0 - u) / (1.0 - peak);
	float rnd = mix(0.4, 1.0, hash(vec2(cell, 3.0)));
	float zone = smoothstep(0.3, 0.6, vnoise(r * pixel_size / 70.0));
	return blade_height * tri * rnd * zone;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 ip = floor(v_world / pixel_size);
	vec2 wp = (ip + 0.5) * pixel_size;
	float b = bayer4(ip);

	float lvl = level(wp);
	float dl = clamp(floor(field_value(wp) + (b - 0.5) * dither_band), 0.0, LEVELS - 1.0);
	vec3 col = pal(dl);

	for (int k = 1; k <= MAX_BLADE; k++) {
		float fk = float(k);
		vec2 r = ip + vec2(0.0, fk);
		float h = blade_h(r);
		float c = clamp((h - fk) / max(h * tip_fade, 1.0), 0.0, 1.0);
		if (b >= c) {
			continue;
		}
		vec2 rw = (r + 0.5) * pixel_size;
		float lr = level(rw);
		if (lr != level(rw - vec2(0.0, pixel_size))) {
			float lift = step(0.85, hash(vec2(floor(r.x / blade_width), 11.0)));
			col = pal(lr + lift);
			break;
		}
	}

	vec2 cell = floor(ip / TUFT_CELL);
	if (hash(cell) < tuft_chance) {
		vec2 o = floor(vec2(hash(cell + 3.1), hash(cell + 7.7)) * (TUFT_CELL - 6.0)) + vec2(3.0, 5.0);
		vec2 d = ip - cell * TUFT_CELL - o;
		if (d.y <= 0.0 && d.y >= -3.0 && (abs(d.x) == -d.y || (d.x == 0.0 && d.y >= -2.0))) {
			col = pal(lvl < 2.0 ? lvl + 2.0 : lvl - 1.0);
		}
	}

	COLOR = vec4(col, 1.0);
}