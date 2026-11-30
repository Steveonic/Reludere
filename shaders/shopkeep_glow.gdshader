shader_type canvas_item;
render_mode blend_add;

uniform vec4 glow_color : source_color = vec4(1.0, 0.1, 0.0, 1.0);
uniform float glow_radius : hint_range(0.0, 30.0) = 6.0;
uniform float base_intensity : hint_range(0.0, 5.0) = 3;

uniform float pulse_speed : hint_range(0.0, 10.0) = 0.5;
uniform float pulse_amount : hint_range(0.0, 2.0) = 0.7;

void fragment() {
	vec2 pixel_size = TEXTURE_PIXEL_SIZE;
	vec4 original_color = texture(TEXTURE, UV);
	
	float alpha_sum = 0.0;
	int samples = 16;
	
	for (int i = 0; i < samples; i++) {
		float angle = float(i) * (6.283185 / float(samples));
		vec2 dir = vec2(cos(angle), sin(angle));
		
		alpha_sum += texture(TEXTURE, UV + dir * pixel_size * glow_radius * 0.33).a;
		alpha_sum += texture(TEXTURE, UV + dir * pixel_size * glow_radius * 0.66).a;
		alpha_sum += texture(TEXTURE, UV + dir * pixel_size * glow_radius).a;
	}
	
	float blur_alpha = alpha_sum / float(samples * 3);
	
	float pulse = sin(TIME * pulse_speed) * pulse_amount;
	float current_intensity = max(0.0, base_intensity + pulse);
	
	vec4 glow = glow_color * blur_alpha * current_intensity;
	COLOR = original_color + glow;
}
