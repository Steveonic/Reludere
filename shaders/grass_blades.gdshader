shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/grass.gdshaderinc"
uniform sampler2D tuft_atlas : filter_nearest, repeat_disable;
uniform float sprite_count = 12.0;
uniform float stretch = 1.4142;
uniform float plant_dither = 1.0;
uniform float ground_y = 0.0;
uniform float fill_chance = 0.3;
uniform float cell_px = 8.0;
uniform vec2 grid_n = vec2(128.0);
uniform vec2 grid_origin = vec2(0.0);
uniform float margin_px = 3.0;
uniform float wind_strength = 1.5;
uniform float wind_speed = 30.0;
uniform float wind_scale = 140.0;
uniform float wind_fps = 8.0;
uniform vec2 wind_dir = vec2(1.0, 0.0);
uniform float blade_scale = 1.0;
const float BLADE_PERIOD = 65536.0;
const float WIND_PERIOD = 4096.0;
varying vec2 v_px;
varying flat float v_tone;
varying flat float v_band;
varying flat float v_sprite;
varying flat float v_flip;
varying flat float v_lean;
void vertex() {
	int cols = int(grid_n.x + 0.5);
	vec2 cell = grid_origin + vec2(float(INSTANCE_ID % cols), float(INSTANCE_ID / cols));
	vec3 rnd_a = lattice_hash(cell, BLADE_PERIOD, 11u);
	float chance = rnd_a.x;
	vec2 anchor = floor((cell + rnd_a.yz) * cell_px);
	float tone_at_root = 0.0;
	float band_at_root = 1.0;
	bool show_blade = chance <= fill_chance;
	if (show_blade) {
		vec2 tone_band = tone_and_band(anchor + 0.5);
		tone_at_root = tone_band.x;
		band_at_root = tone_band.y;
	}
	v_px = vec2(0.0);
	v_tone = 0.0;
	v_band = 1.0;
	v_sprite = 0.0;
	v_flip = 0.0;
	v_lean = 0.0;
	if (!show_blade) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	} else {
		float w_px = SPRITE + 2.0 * margin_px;
		vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
		vec3 root_world = vec3(anchor.x, 0.0, anchor.y / aspect) * pixel_size + vec3(0.0, ground_y, 0.0);
		vec3 offset_px = right * (VERTEX.x * w_px) + vec3(0.0, VERTEX.y * SPRITE * stretch, 0.0);
		vec3 world = root_world + offset_px * (pixel_size * blade_scale);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
		float lean = 0.0;
		if (wind_strength > 0.0) {
			float time_step = floor(TIME * wind_fps) / wind_fps;
			vec2 wind_pos = anchor / wind_scale - wind_dir * (wind_speed / wind_scale) * time_step;
			float gust = smooth_noise(wind_pos, WIND_PERIOD, 51u).x;
			lean = wind_strength * (0.2 + 0.8 * gust) * (wind_dir.x >= 0.0 ? 1.0 : -1.0);
		}
		vec3 rnd_b = lattice_hash(cell, BLADE_PERIOD, 5u);
		v_px = vec2(VERTEX.x * w_px + SPRITE * 0.5, (1.0 - VERTEX.y) * SPRITE);
		v_tone = tone_at_root;
		v_band = band_at_root;
		v_sprite = floor(rnd_b.x * sprite_count);
		v_flip = rnd_b.y < 0.5 ? 1.0 : 0.0;
		v_lean = lean;
	}
}
void fragment() {
	vec2 p = floor(v_px);
	float row_h = 1.0 - (p.y + 0.5) / SPRITE;
	float sx = p.x - floor(v_lean * row_h * row_h + 0.5);
	if (v_flip > 0.5) {
		sx = SPRITE - 1.0 - sx;
	}
	if (sx < 0.0 || sx >= SPRITE || p.y < 0.0 || p.y >= SPRITE) {
		discard;
	}
	float u = (v_sprite * SPRITE + sx + 0.5) / (SPRITE * sprite_count);
	if (textureLod(tuft_atlas, vec2(u, (p.y + 0.5) / SPRITE), 0.0).a < 0.5) {
		discard;
	}
	float lift_amount = plant_dither * row_h;
	vec3 color;
	if (smooth_shading) {
		color = pal_smooth(v_tone + lift_amount);
	} else {
		vec2 px = dither_cell(SCREEN_UV, VIEWPORT_SIZE);
		float base = dithered(v_tone, px, v_band);
		float lift = step(bayer4(px + vec2(2.0, 1.0)), lift_amount);
		color = pal(min(base + lift, LEVELS - 1.0));
		if (base >= LEVELS - 1.0) {
			color *= 1.15;
		}
	}
	ALBEDO = color;
}