shader_type canvas_item;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float skill_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float grayscale : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Trong Godot 4, COLOR ở fragment() đã là texture(TEXTURE, UV) * vertex_color * modulate.
	// Không nhân lại texture(TEXTURE, UV) để tránh làm tối ảnh chân dung.
	vec4 tex_col = COLOR;
	float luma = dot(tex_col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 gray_rgb = vec3(luma);
	vec3 col = mix(tex_col.rgb, gray_rgb, grayscale);

	// Phát sáng nhẹ theo màu hệ khi tung chiêu hoặc đầy Nộ
	col = mix(col, col + glow_color.rgb * 0.55, skill_glow * 0.85);

	// Chớp trắng gọn khi trúng đòn (impact hit flash)
	col = mix(col, vec3(1.0, 0.98, 0.95), hit_flash * 0.88);

	COLOR = vec4(col, tex_col.a);
}
