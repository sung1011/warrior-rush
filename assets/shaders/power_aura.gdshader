shader_type canvas_item;
render_mode blend_add;

// 魔兽 WeakAuras / Power Auras 风格流光能量翼弧（纯数学流光，WebGL2 零开销）
uniform float overload_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float execute_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float reflect_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float avatar_intensity : hint_range(0.0, 1.0) = 0.0;

float arc_band(vec2 p, float cx, float radius, float thickness, float y_limit) {
	vec2 d = vec2(abs(p.x) - cx, p.y);
	float dist = abs(length(d) - radius);
	float band = smoothstep(thickness, 0.0, dist);
	// 限制仅在左右两侧弯曲弧段显示，两头柔和尖细收尾
	float side_mask = smoothstep(0.0, 0.14, abs(p.x) - 0.30);
	float y_fade = smoothstep(y_limit, y_limit * 0.25, abs(p.y));
	return band * side_mask * y_fade;
}

void fragment() {
	// 居中坐标，中心放在战场中上部 (y = 0.43)
	vec2 p = vec2((UV.x - 0.5) * 2.0, (UV.y - 0.43) * 2.0 * (960.0 / 540.0));
	float t = TIME;

	float flow_a = 0.65 + 0.35 * sin(p.y * 12.0 - t * 6.5 + sin(p.x * 8.0 + t * 2.0));
	float flow_b = 0.65 + 0.35 * sin(p.y * 16.0 + t * 8.0);

	vec3 accum = vec3(0.0);

	// 1. 外侧金橙弧：天神下凡或 80 怒过载
	float gold_lvl = max(overload_intensity * 0.65, avatar_intensity);
	if (gold_lvl > 0.01) {
		float b = arc_band(p, 0.22, 0.72, 0.075, 0.68);
		float core = arc_band(p, 0.22, 0.72, 0.022, 0.62);
		vec3 c = mix(vec3(1.0, 0.52, 0.10), vec3(1.0, 0.88, 0.36), avatar_intensity);
		accum += (c * b * flow_a + vec3(1.0, 0.96, 0.78) * core * 0.75) * gold_lvl * 0.78;
	}

	// 2. 内侧猩红刃弧：可斩杀目标
	if (execute_intensity > 0.01) {
		float b = arc_band(p, 0.18, 0.60, 0.068, 0.56);
		float core = arc_band(p, 0.18, 0.60, 0.020, 0.50);
		accum += (vec3(1.0, 0.14, 0.24) * b * flow_b + vec3(1.0, 0.76, 0.72) * core * 0.85) * execute_intensity * 0.85;
	}

	// 3. 中层冰蓝奥术弧：盾反 / 精准弹反
	if (reflect_intensity > 0.01) {
		float b = arc_band(p, 0.20, 0.66, 0.070, 0.60);
		float core = arc_band(p, 0.20, 0.66, 0.022, 0.54);
		accum += (vec3(0.24, 0.84, 1.0) * b * flow_a + vec3(0.86, 0.98, 1.0) * core * 0.9) * reflect_intensity * 0.90;
	}

	float a = clamp(max(accum.r, max(accum.g, accum.b)), 0.0, 1.0);
	COLOR = vec4(accum, a);
}
