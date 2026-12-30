shader_type canvas_item;

uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform float skill_glow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.35, 1.0);
uniform float grayscale : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
uniform float idle_amp : hint_range(0.0, 1.0) = 0.0;
uniform float lean_x : hint_range(-0.30, 0.30) = 0.0;
uniform float squash_y : hint_range(-0.20, 0.20) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	// Ghim chân ở đáy (UV.y >= 0.88), thân trên thở, đung đưa mềm và nghiêng người theo đòn đánh
	float foot_anchor = clamp((0.90 - UV.y) / 0.90, 0.0, 1.0);
	float upper_weight = foot_anchor * foot_anchor;

	vec2 uv = UV;
	// Nghiêng thân (shear) khi lấy đà, lao tới hoặc trúng đòn
	uv.x -= lean_x * foot_anchor;

	// Thở nhịp nhàng & gió thổi nhẹ áo choàng/tóc ở trạng thái đứng chờ
	if (idle_amp > 0.001) {
		float breath = sin(anim_time * 3.1) * 0.016 * idle_amp;
		float sway = sin(anim_time * 2.1 + UV.y * 3.2) * 0.009 * idle_amp;
		uv.x -= sway * upper_weight;
		uv.y = 1.0 - (1.0 - uv.y) * (1.0 - breath * foot_anchor);
	}

	// Ép giãn (squash & stretch) bám chân
	if (abs(squash_y) > 0.001) {
		uv.y = 1.0 - (1.0 - uv.y) * (1.0 + squash_y);
		uv.x = 0.5 + (uv.x - 0.5) * (1.0 - squash_y * 0.45);
	}

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec4 tex_col = texture(TEXTURE, uv);
		float alpha = tex_col.a;

		// Tan biến mượt từ chân lên đầu khi gục ngã
		if (dissolve > 0.001) {
			float n = fract(sin(dot(floor(uv * 64.0), vec2(12.9898, 78.233))) * 43758.5453);
			float cutoff = dissolve * 1.15 - (1.0 - uv.y) * 0.15;
			if (n < cutoff) {
				alpha = 0.0;
			}
		}

		float luma = dot(tex_col.rgb, vec3(0.299, 0.587, 0.114));
		vec3 col = mix(tex_col.rgb, vec3(luma), grayscale);

		// Viền sáng & hào quang nguyên tố khi tụ lực / đầy Nộ
		if (skill_glow > 0.01 && alpha > 0.05) {
			float edge_boost = 0.45 + 0.55 * upper_weight;
			col = mix(col, col + glow_color.rgb * (0.58 * edge_boost), skill_glow * 0.88);
		}

		// Chớp trắng sắc nét khi trúng đòn
		col = mix(col, vec3(1.0, 0.98, 0.95), hit_flash * 0.90);

		COLOR = vec4(col, alpha);
	}
}
