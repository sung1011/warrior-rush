shader_type canvas_item;

// WebGL2 / GL Compatibility 友好的电影级暗角、氛围调色与动态受击边缘高光着色器
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.62;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.55;
uniform vec4 vignette_color : source_color = vec4(0.03, 0.02, 0.05, 1.0);

uniform float crimson_pulse : hint_range(0.0, 1.0) = 0.0;
uniform float execute_focus : hint_range(0.0, 1.0) = 0.0;
uniform float avatar_glow : hint_range(0.0, 1.0) = 0.0;
uniform float slowmo_tint : hint_range(0.0, 1.0) = 0.0;
uniform float impact_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 impact_color : source_color = vec4(1.0, 0.88, 0.55, 1.0);

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	// 适配 9:16 竖屏椭圆暗角比例
	vec2 scaled = vec2(centered.x * 0.92, centered.y * 0.78);
	float dist = length(scaled);

	float vig = smoothstep(1.0 - vignette_softness, 1.25, dist) * vignette_strength;
	vec3 col = vignette_color.rgb;
	float alpha = vig;

	// 斩杀/低血量边缘猩红脉动
	if (crimson_pulse > 0.001) {
		float edge = smoothstep(0.55, 1.18, dist) * crimson_pulse;
		col = mix(col, vec3(0.95, 0.10, 0.18), clamp(edge * 1.1, 0.0, 1.0));
		alpha = max(alpha, edge * 0.62);
	}

	// M3 斩杀处决电影级猩红深黑聚光暗角（中央通透聚焦处决十字，外环压暗染血）
	if (execute_focus > 0.001) {
		float tunnel = smoothstep(0.42, 1.12, dist) * execute_focus;
		float blood_rim = smoothstep(0.50, 0.92, dist) * (1.0 - smoothstep(0.92, 1.28, dist)) * execute_focus;
		vec3 exec_col = mix(vec3(0.14, 0.015, 0.035), vec3(0.92, 0.12, 0.20), clamp(blood_rim * 1.45, 0.0, 1.0));
		col = mix(col, exec_col, clamp(tunnel * 1.25, 0.0, 1.0));
		alpha = max(alpha, tunnel * 0.84);
	}

	// 天神下凡金焰边缘光晕
	if (avatar_glow > 0.001) {
		float a_edge = smoothstep(0.62, 1.22, dist) * avatar_glow;
		col = mix(col, vec3(1.0, 0.68, 0.16), clamp(a_edge * 0.95, 0.0, 1.0));
		alpha = max(alpha, a_edge * 0.42);
	}

	// 大跳子弹时间微冷青色调
	if (slowmo_tint > 0.001) {
		col = mix(col, vec3(0.06, 0.22, 0.30), slowmo_tint * 0.65);
		alpha = max(alpha, slowmo_tint * 0.22);
	}

	// 重击/打断/弹反瞬间高光闪耀（中心弱、外环强，保留视觉可读性）
	if (impact_flash > 0.001) {
		float flash_mask = mix(0.28, 1.0, smoothstep(0.2, 1.1, dist)) * impact_flash;
		col = mix(col, impact_color.rgb, clamp(flash_mask * 1.4, 0.0, 1.0));
		alpha = clamp(alpha + flash_mask * 0.55, 0.0, 0.92);
	}

	COLOR = vec4(col, clamp(alpha, 0.0, 0.92));
}
