shader_type canvas_item;

uniform float x_rot : hint_range(-45.0, 45.0) = 0.0;
uniform float y_rot : hint_range(-45.0, 45.0) = 0.0;
uniform float fov : hint_range(1.0, 179.0) = 90.0;
uniform float shine_strength : hint_range(0.0, 1.0) = 0.25;

uniform bool outline_enabled = false;
uniform vec4 outline_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float outline_width : hint_range(0.0, 10.0) = 2.0;

varying vec2 o;
varying vec3 p;

void vertex() {
	float sin_b = sin(y_rot * PI / 180.0);
	float cos_b = cos(y_rot * PI / 180.0);
	float sin_c = sin(x_rot * PI / 180.0);
	float cos_c = cos(x_rot * PI / 180.0);
	
	mat3 inv_rot_mat;
	inv_rot_mat[0] = vec3(cos_b, 0.0, -sin_b);
	inv_rot_mat[1] = vec3(sin_b * sin_c, cos_c, cos_b * sin_c);
	inv_rot_mat[2] = vec3(sin_b * cos_c, -sin_c, cos_b * cos_c);
	
	float t = tan(fov * PI / 360.0);
	p = inv_rot_mat * vec3((UV - 0.5), 0.5 / t);
	float v = (0.5 / t) + 0.5;
	p.xy *= v * inv_rot_mat[2].z;
	o = v * inv_rot_mat[2].xy;

	VERTEX += (UV - 0.5) / TEXTURE_PIXEL_SIZE * 0.35;
}

void fragment() {
	vec2 uv = (p.xy / p.z).xy - o + 0.5;
	
	vec2 margin = TEXTURE_PIXEL_SIZE * (outline_width + 1.0);
	if (uv.x < -margin.x || uv.x > 1.0 + margin.x || uv.y < -margin.y || uv.y > 1.0 + margin.y) {
		discard;
	}
	
	vec4 tex = vec4(0.0);
	if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
		tex = texture(TEXTURE, uv);
	}
	
	if (outline_enabled && tex.a < 0.1) {
		vec2 size = TEXTURE_PIXEL_SIZE * outline_width;
		float a = 0.0;
		
		a += texture(TEXTURE, clamp(uv + vec2(-size.x, 0.0), 0.0, 1.0)).a * step(0.0, uv.x - size.x);
		a += texture(TEXTURE, clamp(uv + vec2(size.x, 0.0), 0.0, 1.0)).a * step(uv.x + size.x, 1.0);
		a += texture(TEXTURE, clamp(uv + vec2(0.0, -size.y), 0.0, 1.0)).a * step(0.0, uv.y - size.y);
		a += texture(TEXTURE, clamp(uv + vec2(0.0, size.y), 0.0, 1.0)).a * step(uv.y + size.y, 1.0);
		a += texture(TEXTURE, clamp(uv + vec2(-size.x, -size.y), 0.0, 1.0)).a * step(0.0, uv.x - size.x) * step(0.0, uv.y - size.y);
		a += texture(TEXTURE, clamp(uv + vec2(size.x, -size.y), 0.0, 1.0)).a * step(uv.x + size.x, 1.0) * step(0.0, uv.y - size.y);
		a += texture(TEXTURE, clamp(uv + vec2(-size.x, size.y), 0.0, 1.0)).a * step(0.0, uv.x - size.x) * step(uv.y + size.y, 1.0);
		a += texture(TEXTURE, clamp(uv + vec2(size.x, size.y), 0.0, 1.0)).a * step(uv.x + size.x, 1.0) * step(uv.y + size.y, 1.0);
		
		if (a > 0.0) {
			COLOR = outline_color;
		} else {
			discard;
		}
	} else {
		float light = (uv.x - 0.5) * (y_rot / 25.0) + (uv.y - 0.5) * (x_rot / 25.0);
		tex.rgb += vec3(light * shine_strength) * tex.a;
		COLOR = tex;
	}
}
