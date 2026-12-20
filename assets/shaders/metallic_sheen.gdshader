shader_type canvas_item;

// 用于技能按键/卡牌高光扫光的轻量级金属质感流光着色器
uniform float shine_speed : hint_range(0.0, 4.0) = 1.1;
uniform float shine_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 shine_color : source_color = vec4(1.0, 0.88, 0.45, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	if (shine_strength > 0.001) {
		float diag = UV.x * 0.8 + UV.y * 0.6;
		float wave = fract(TIME * shine_speed * 0.35);
		float band = smoothstep(0.14, 0.0, abs(diag - wave * 1.8 + 0.2));
		base.rgb += shine_color.rgb * band * shine_strength * 0.45 * base.a;
	}
	COLOR = base;
}
