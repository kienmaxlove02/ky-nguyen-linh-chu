shader_type canvas_item;
render_mode blend_add, unshaded;

// Dành cho hợp đồng assets/vfx/*.png: trắng/xám trên NỀN ĐEN THUẦN, tô màu theo GameEnums.element_color()
uniform vec4 tint_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity : hint_range(0.2, 3.0) = 1.45;
uniform float alpha_mult : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float luma = max(src.r, max(src.g, src.b)) * src.a;
	// Cắt sạch vùng nền đen để không bị khung xám mờ trên nền tối
	float mask = smoothstep(0.04, 0.92, luma);
	// Phần lõi sáng trắng nhẹ, viền mang trọn màu hệ (blend_add tự nhân rgb * alpha)
	vec3 core = mix(tint_color.rgb, vec3(1.0, 0.99, 0.96), smoothstep(0.65, 1.0, luma) * 0.48);
	COLOR = vec4(core * intensity, mask * alpha_mult * COLOR.a);
}
