shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform vec4 glow_color : source_color = vec4(0.2, 0.8, 1.0, 1.0);
uniform float glow_size : hint_range(0.0, 30.0) = 8.0;
uniform float glow_intensity : hint_range(0.0, 5.0) = 1.5;

void fragment() {
    // 1. Sample the combined sprite from the CanvasGroup
    vec4 tex = textureLod(screen_texture, SCREEN_UV, 0.0);
    if (tex.a > 0.0001) {
        tex.rgb /= tex.a;
    }

    // 2. Sample neighboring pixels in a circle to build a soft glow
    float alpha_sum = 0.0;
    const int SAMPLES = 16;
    const float RINGS = 3.0;
    
    for (float r = 1.0; r <= RINGS; r += 1.0) {
        float radius = (glow_size / RINGS) * r;
        for (int i = 0; i < SAMPLES; i++) {
            float angle = float(i) * (TAU / float(SAMPLES));
            vec2 offset = vec2(cos(angle), sin(angle)) * radius * SCREEN_PIXEL_SIZE;
            alpha_sum += textureLod(screen_texture, SCREEN_UV + offset, 0.0).a;
        }
    }

    // Average the samples and apply intensity
    float glow_alpha = (alpha_sum / (float(SAMPLES) * RINGS)) * glow_intensity;
    glow_alpha = clamp(glow_alpha, 0.0, 1.0);

    // 3. Place the glow behind the original sprite
    vec4 glow = vec4(glow_color.rgb, glow_alpha * glow_color.a);
    COLOR = mix(glow, tex, tex.a);
}
