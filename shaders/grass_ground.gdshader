shader_type spatial;
render_mode unshaded;

#include "res://shaders/grass.gdshaderinc"

varying vec2 v_game;

void vertex() {
	v_game = to_game((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
}

void fragment() {
	vec2 tone_band = tone_and_band(v_game);
	if (smooth_shading) {
		ALBEDO = pal_smooth(tone_band.x);
	} else {
		ALBEDO = pal(dithered(tone_band.x, dither_cell(SCREEN_UV, VIEWPORT_SIZE), tone_band.y));
	}
}