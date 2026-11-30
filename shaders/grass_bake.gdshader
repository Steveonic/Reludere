shader_type canvas_item;

#include "res://shaders/grass.gdshaderinc"

void fragment() {
	vec2 p = UV * PERIOD_PATCHES * patch_size;
	float t = tone_procedural(p);

	float step_px = 3.0;
	float slope_x = tone_procedural(p + vec2(step_px, 0.0)) - tone_procedural(p - vec2(step_px, 0.0));
	float slope_y = tone_procedural(p + vec2(0.0, step_px)) - tone_procedural(p - vec2(0.0, step_px));
	float slope = length(vec2(slope_x, slope_y)) / (2.0 * step_px);
	float band = clamp(soft_zone * slope, 0.0, soft_max);

	COLOR = vec4(t / LEVELS, band / 4.0, 0.0, 1.0);
}