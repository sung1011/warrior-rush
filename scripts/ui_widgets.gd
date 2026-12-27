class_name UiWidgets
extends RefCounted

## v0.6 高质感暗黑奇幻自定义 UI 控件库：
## 1) SkillOrbButton（锻铁金属圆环 + 专属图标 + 扇形冷却扫光 + 充能宝石 + 按压回弹）
## 2) TactileBar（金属倒角槽 + 缓降残影条 + 护盾叠加 + 80怒过载宝石刻度）

class SkillOrbButton extends Button:
	var icon_tex: Texture2D = null
	var accent_color: Color = Color(0.95, 0.72, 0.28)
	var skill_title: String = ""
	var sub_text: String = ""
	var cd_remaining: float = 0.0
	var cd_max: float = 1.0
	var lacking_resource: bool = false
	var highlight_active: bool = false
	var charges: int = 1
	var max_charges: int = 1
	var font_ref: Font = null

	var _pulse_t: float = 0.0
	var _press_scale: float = 1.0
	var _ready_flash: float = 0.0
	var _was_on_cd: bool = false

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("disabled", empty)
		add_theme_stylebox_override("focus", empty)
		button_down.connect(func(): _press_scale = 0.88)
		button_up.connect(func(): _press_scale = 1.07)

	func configure(p_icon: Texture2D, p_title: String, p_accent: Color, p_font: Font) -> void:
		icon_tex = p_icon
		skill_title = p_title
		accent_color = p_accent
		font_ref = p_font

	func update_state(dt: float, p_title: String, p_sub: String, p_cd: float, p_cd_max: float, p_lacking: bool, p_highlight: bool, p_charges: int = 1, p_max_charges: int = 1) -> void:
		_pulse_t += dt * 6.5
		skill_title = p_title
		sub_text = p_sub
		var on_cd := p_cd > 0.01
		if _was_on_cd and not on_cd:
			_ready_flash = 1.0
			_press_scale = 1.09
		_was_on_cd = on_cd
		cd_remaining = maxf(0.0, p_cd)
		cd_max = maxf(0.1, p_cd_max)
		lacking_resource = p_lacking
		highlight_active = p_highlight
		charges = p_charges
		max_charges = p_max_charges

		_ready_flash = maxf(0.0, _ready_flash - dt * 2.6)
		_press_scale = lerpf(_press_scale, 1.0, clampf(dt * 14.0, 0.0, 1.0))
		pivot_offset = size * 0.5
		var pulse_s := (1.0 + sin(_pulse_t * 1.6) * 0.035) if (highlight_active and not on_cd and not lacking_resource) else 1.0
		var s := _press_scale * pulse_s
		scale = Vector2(s, s)
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		var on_cd := cd_remaining > 0.01

		# 1. 底部柔和投影
		draw_circle(center + Vector2(0, 5.0), r + 3.0, Color(0.01, 0.01, 0.02, 0.65))

		# 2. 反应式流光外环（可打断/过载/来袭火球/可斩杀时呼吸发光）
		if highlight_active and not on_cd and not lacking_resource:
			var glow_a := 0.34 + 0.28 * sin(_pulse_t * 1.9)
			draw_circle(center, r + 9.0, Color(accent_color.r, accent_color.g, accent_color.b, glow_a * 0.48))
			draw_arc(center, r + 5.5, 0.0, TAU, 36, Color(accent_color.r, accent_color.g, accent_color.b, glow_a + 0.30), 3.6)

		# 3. 深锻铁圆盘底托
		draw_circle(center, r + 2.0, Color(0.08, 0.07, 0.11, 0.96))

		# 4. 暗黑专属技能图标贴图
		if icon_tex != null:
			var icon_r := r - 2.5
			var tint := Color(0.42, 0.44, 0.50, 0.92) if on_cd else (Color(0.56, 0.44, 0.46, 0.92) if lacking_resource else Color.WHITE)
			draw_texture_rect(icon_tex, Rect2(center - Vector2(icon_r, icon_r), Vector2(icon_r * 2.0, icon_r * 2.0)), false, tint)

		# 5. 真实顺时针扇形冷却扫光遮罩
		if on_cd:
			var frac := clampf(cd_remaining / cd_max, 0.0, 1.0)
			_draw_radial_cd_mask(center, r - 2.0, frac)

		# 6. 锻铁暗金多层次表圈 + 4 个方位铆钉 + 4 个对角锻金外棘
		var rim_col := Color(0.36, 0.34, 0.42) if on_cd else (accent_color.darkened(0.35) if lacking_resource else (accent_color.lightened(0.18) if highlight_active else Color(0.82, 0.64, 0.30)))
		draw_arc(center, r + 2.2, 0.0, TAU, 40, Color(0.04, 0.03, 0.06, 0.95), 3.2)
		draw_arc(center, r, 0.0, TAU, 40, rim_col, 3.8)
		draw_arc(center, r - 3.0, -PI * 0.82, -PI * 0.18, 18, Color(1.0, 0.96, 0.86, 0.32), 2.0)
		for k in range(4):
			var ang := float(k) * (PI * 0.5)
			var rp := center + Vector2(cos(ang), sin(ang)) * r
			draw_circle(rp, 3.2, Color(0.10, 0.08, 0.12))
			draw_circle(rp, 1.8, rim_col.lightened(0.25))
			# 45° 外缘锻金小棘，增强徽章暗黑金属浮雕轮廓
			var sa := ang + PI * 0.25
			var s_dir := Vector2(cos(sa), sin(sa))
			var s_tan := Vector2(-s_dir.y, s_dir.x)
			var spike := PackedVector2Array([
				center + s_dir * (r + 5.8),
				center + s_dir * (r - 0.5) + s_tan * 3.4,
				center + s_dir * (r - 0.5) - s_tan * 3.4,
			])
			draw_colored_polygon(spike, rim_col)

		# 7. 冷却转好瞬时白金闪光环
		if _ready_flash > 0.01:
			var fr := r + (1.0 - _ready_flash) * 14.0
			draw_arc(center, fr, 0.0, TAU, 36, Color(1.0, 0.96, 0.78, _ready_flash * 0.9), 4.0 * _ready_flash)

		# 8. 2 层充能宝石指示点（再度冲锋）
		if max_charges > 1:
			for ci in range(max_charges):
				var pip_pos := center + Vector2(r * 0.68 - float(ci) * 14.0, -r * 0.72)
				var filled := ci < charges
				draw_circle(pip_pos, 5.8, Color(0.06, 0.05, 0.08, 0.95))
				draw_circle(pip_pos, 4.0, Color(1.0, 0.78, 0.24) if filled else Color(0.26, 0.24, 0.30))

		# 9. 清晰的居中冷却读秒 / 底部固定技能铭牌 / 顶部可选战术热触发微胶囊
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			if on_cd:
				var cd_txt := "%.1f" % cd_remaining
				draw_string_outline(f, Vector2(0.0, center.y + 9.0), cd_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, 5, Color(0.04, 0.03, 0.05, 0.96))
				draw_string(f, Vector2(0.0, center.y + 9.0), cd_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(1.0, 0.96, 0.88))

			# 顶部热触发战术微胶囊（仅在打断/破盾/过载/盾反/破门/取消等有效窗口显示，绝不覆盖底部技能名）
			if highlight_active and not on_cd and not lacking_resource and sub_text != "":
				var hot_w := clampf(float(sub_text.length()) * 12.0 + 18.0, 52.0, size.x * 0.94)
				var hx := center.x - hot_w * 0.5
				var hy := center.y - r - 11.0
				var hh := 18.0
				var hch := 4.5
				var hot_poly := PackedVector2Array([
					Vector2(hx + hch, hy),
					Vector2(hx + hot_w - hch, hy),
					Vector2(hx + hot_w, hy + hch),
					Vector2(hx + hot_w, hy + hh - hch),
					Vector2(hx + hot_w - hch, hy + hh),
					Vector2(hx + hch, hy + hh),
					Vector2(hx, hy + hh - hch),
					Vector2(hx, hy + hch),
				])
				draw_colored_polygon(hot_poly, Color(0.07, 0.05, 0.10, 0.96))
				var hot_loop := PackedVector2Array(hot_poly)
				hot_loop.append(hot_poly[0])
				draw_polyline(hot_loop, accent_color.lightened(0.22), 1.8)
				draw_string_outline(f, Vector2(hx, hy + 13.5), sub_text, HORIZONTAL_ALIGNMENT_CENTER, hot_w, 11, 3, Color(0.03, 0.02, 0.05))
				draw_string(f, Vector2(hx, hy + 13.5), sub_text, HORIZONTAL_ALIGNMENT_CENTER, hot_w, 11, Color(1.0, 0.94, 0.54))

			# 底部固定切角锻铁铭牌（常驻 crisp 2-3 字技能名，贴合暗黑徽章）
			var pill_w := clampf(size.x * 0.72, 62.0, 92.0)
			var px := center.x - pill_w * 0.5
			var py := center.y + r - 10.0
			var ph := 20.0
			var ch := 5.0
			var plaque := PackedVector2Array([
				Vector2(px + ch, py),
				Vector2(px + pill_w - ch, py),
				Vector2(px + pill_w, py + ch),
				Vector2(px + pill_w, py + ph - ch),
				Vector2(px + pill_w - ch, py + ph),
				Vector2(px + ch, py + ph),
				Vector2(px, py + ph - ch),
				Vector2(px, py + ch),
			])
			draw_colored_polygon(plaque, Color(0.06, 0.05, 0.09, 0.94))
			draw_line(Vector2(px + ch, py + 1.5), Vector2(px + pill_w - ch, py + 1.5), Color(1.0, 0.94, 0.78, 0.22), 1.4)
			var border_loop := PackedVector2Array(plaque)
			border_loop.append(plaque[0])
			draw_polyline(border_loop, rim_col, 1.7)
			var t_col := Color(1.0, 0.94, 0.62) if (highlight_active and not on_cd) else (Color(0.68, 0.68, 0.76) if on_cd else Color(0.96, 0.94, 0.90))
			draw_string_outline(f, Vector2(px, py + 14.8), skill_title, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 12, 3, Color(0.03, 0.02, 0.05))
			draw_string(f, Vector2(px, py + 14.8), skill_title, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 12, t_col)

	func _draw_radial_cd_mask(center: Vector2, radius: float, frac: float) -> void:
		if frac <= 0.005 or radius <= 1.0:
			return
		if frac >= 0.995:
			draw_circle(center, radius, Color(0.04, 0.03, 0.07, 0.72))
			draw_line(center, center + Vector2(0.0, -radius), Color(1.0, 0.92, 0.65, 0.75), 2.0)
			return
		var segs := maxi(3, int(ceil(frac * 28.0)))
		var pts := PackedVector2Array()
		pts.append(center)
		var start_a := -PI * 0.5
		var end_a := start_a + frac * TAU
		for i in range(segs + 1):
			var a := lerpf(start_a, end_a, float(i) / float(segs))
			pts.append(center + Vector2(cos(a), sin(a)) * radius)
		draw_colored_polygon(pts, Color(0.04, 0.03, 0.07, 0.72))
		# 扫光前沿亮线
		var edge_pt := center + Vector2(cos(end_a), sin(end_a)) * radius
		draw_line(center, edge_pt, Color(1.0, 0.92, 0.65, 0.75), 2.0)

class TactileBar extends Control:
	var value_ratio: float = 1.0
	var ghost_ratio: float = 1.0
	var shield_ratio: float = 0.0
	var fill_color: Color = Color(0.24, 0.78, 0.40)
	var bg_color: Color = Color(0.07, 0.06, 0.10, 0.94)
	var border_color: Color = Color(0.62, 0.50, 0.30)
	var text: String = ""
	var left_text: String = ""
	var right_text: String = ""
	var leading_icon: String = "" # "" | "skull" | "crown" | "gem" | "coin" | "flame" | "altar"
	var font_size: int = 13
	var font_ref: Font = null
	var threshold_mark: float = -1.0 # >0 时绘制过载宝石刻度（如怒气 0.80）
	var pulse_active: bool = false
	var show_endcaps: bool = true
	var _pulse_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_fill: Color, p_border: Color, p_font_size: int, p_font: Font, p_threshold: float = -1.0) -> void:
		fill_color = p_fill
		border_color = p_border
		font_size = p_font_size
		font_ref = p_font
		threshold_mark = p_threshold

	func set_state(dt: float, p_ratio: float, p_text: String, p_shield_ratio: float = 0.0, p_pulse: bool = false, p_icon: String = "") -> void:
		_pulse_t += dt * 6.0
		value_ratio = clampf(p_ratio, 0.0, 1.0)
		shield_ratio = clampf(p_shield_ratio, 0.0, 1.0)
		text = p_text
		left_text = ""
		right_text = ""
		leading_icon = p_icon
		pulse_active = p_pulse
		if ghost_ratio > value_ratio:
			ghost_ratio = maxf(value_ratio, ghost_ratio - dt * 0.48)
		else:
			ghost_ratio = lerpf(ghost_ratio, value_ratio, clampf(dt * 12.0, 0.0, 1.0))
		queue_redraw()

	func set_split_state(dt: float, p_ratio: float, p_left: String, p_right: String, p_icon: String = "", p_pulse: bool = false) -> void:
		_pulse_t += dt * 6.0
		value_ratio = clampf(p_ratio, 0.0, 1.0)
		shield_ratio = 0.0
		text = ""
		left_text = p_left
		right_text = p_right
		leading_icon = p_icon
		pulse_active = p_pulse
		if ghost_ratio > value_ratio:
			ghost_ratio = maxf(value_ratio, ghost_ratio - dt * 0.48)
		else:
			ghost_ratio = lerpf(ghost_ratio, value_ratio, clampf(dt * 12.0, 0.0, 1.0))
		queue_redraw()

	func _draw_mini_icon(center: Vector2, kind: String) -> void:
		match kind:
			"skull":
				draw_circle(center + Vector2(0.0, -1.2), 5.8, Color(0.95, 0.90, 0.80))
				draw_rect(Rect2(center + Vector2(-3.2, 2.2), Vector2(6.4, 3.6)), Color(0.90, 0.85, 0.74))
				draw_circle(center + Vector2(-2.2, -1.0), 1.6, Color(0.10, 0.05, 0.07))
				draw_circle(center + Vector2(2.2, -1.0), 1.6, Color(0.10, 0.05, 0.07))
				draw_line(center + Vector2(-1.1, 3.4), center + Vector2(-1.1, 5.5), Color(0.14, 0.08, 0.10), 1.1)
				draw_line(center + Vector2(1.1, 3.4), center + Vector2(1.1, 5.5), Color(0.14, 0.08, 0.10), 1.1)
			"crown":
				var pts := PackedVector2Array([
					center + Vector2(-6.0, 4.5),
					center + Vector2(-6.5, -2.5),
					center + Vector2(-2.5, 1.0),
					center + Vector2(0.0, -5.0),
					center + Vector2(2.5, 1.0),
					center + Vector2(6.5, -2.5),
					center + Vector2(6.0, 4.5),
				])
				draw_colored_polygon(pts, Color(1.0, 0.82, 0.28))
				draw_line(center + Vector2(-5.5, 4.8), center + Vector2(5.5, 4.8), Color(0.92, 0.62, 0.18), 1.6)
			"gem":
				var pts := PackedVector2Array([
					center + Vector2(0.0, -6.5),
					center + Vector2(5.5, 0.0),
					center + Vector2(0.0, 6.5),
					center + Vector2(-5.5, 0.0),
				])
				draw_colored_polygon(pts, Color(0.36, 1.0, 0.66))
				draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.84, 1.0, 0.90), 1.2)
			"coin":
				draw_circle(center, 6.0, Color(0.98, 0.78, 0.20))
				draw_arc(center, 6.0, 0.0, TAU, 16, Color(1.0, 0.94, 0.62), 1.3)
				draw_rect(Rect2(center + Vector2(-2.0, -2.0), Vector2(4.0, 4.0)), Color(0.58, 0.36, 0.06))
			"altar":
				var pts := PackedVector2Array([
					center + Vector2(0.0, -6.5),
					center + Vector2(5.0, -1.0),
					center + Vector2(3.5, 6.0),
					center + Vector2(-3.5, 6.0),
					center + Vector2(-5.0, -1.0),
				])
				draw_colored_polygon(pts, Color(0.78, 0.44, 1.0))
				draw_circle(center + Vector2(0.0, -0.5), 2.0, Color(1.0, 0.88, 1.0))
			"flame":
				var outer := PackedVector2Array([
					center + Vector2(0.0, -7.0),
					center + Vector2(4.4, -1.0),
					center + Vector2(4.8, 3.4),
					center + Vector2(0.0, 6.4),
					center + Vector2(-4.8, 3.4),
					center + Vector2(-4.2, -1.2),
				])
				var core := PackedVector2Array([
					center + Vector2(0.0, -3.0),
					center + Vector2(2.4, 2.0),
					center + Vector2(0.0, 5.2),
					center + Vector2(-2.4, 2.0),
				])
				draw_colored_polygon(outer, Color(1.0, 0.56, 0.12))
				draw_colored_polygon(core, Color(1.0, 0.94, 0.54))

	func _draw() -> void:
		var cap_pad := 6.0 if (show_endcaps and size.y >= 16.0) else 0.0
		var rect := Rect2(Vector2(cap_pad, 0.0), Vector2(maxf(8.0, size.x - cap_pad * 2.0), size.y))
		var inner := Rect2(rect.position + Vector2(2.0, 2.0), rect.size - Vector2(4.0, 4.0))

		# 外投影与锻铁槽底
		draw_rect(Rect2(rect.position + Vector2(0.0, 2.5), rect.size), Color(0.01, 0.01, 0.02, 0.68))
		draw_rect(rect, bg_color)

		# 缓降残影条（受伤/耗怒瞬间清晰可见）
		if ghost_ratio > value_ratio + 0.005:
			var gw := inner.size.x * ghost_ratio
			draw_rect(Rect2(inner.position, Vector2(gw, inner.size.y)), Color(1.0, 0.88, 0.72, 0.82))

		# 主填充（金属立体高光 + 底部暗影带）
		var fw := inner.size.x * value_ratio
		if fw > 1.0:
			var col := fill_color.lightened(0.10 * (0.5 + 0.5 * sin(_pulse_t * 2.0))) if pulse_active else fill_color
			draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y)), col)
			draw_rect(Rect2(inner.position, Vector2(fw, inner.size.y * 0.36)), Color(1.0, 0.98, 0.92, 0.22))
			draw_rect(Rect2(Vector2(inner.position.x, inner.position.y + inner.size.y * 0.65), Vector2(fw, inner.size.y * 0.35)), Color(0.0, 0.0, 0.0, 0.32))
			draw_rect(Rect2(Vector2(inner.position.x + fw - 2.5, inner.position.y), Vector2(2.5, inner.size.y)), Color(1.0, 0.98, 0.88, 0.82))

		# 护盾条叠层
		if shield_ratio > 0.005:
			var sw := inner.size.x * minf(1.0, shield_ratio)
			draw_rect(Rect2(Vector2(inner.position.x, inner.position.y), Vector2(sw, inner.size.y * 0.35)), Color(0.48, 0.94, 1.0, 0.88))

		# 过载阈值宝石刻度（如 80 怒）
		if threshold_mark > 0.0 and threshold_mark < 1.0:
			var mx := inner.position.x + inner.size.x * threshold_mark
			var lit := value_ratio >= threshold_mark
			draw_line(Vector2(mx, 0.0), Vector2(mx, size.y), Color(1.0, 0.92, 0.38, 0.95) if lit else Color(0.85, 0.72, 0.34, 0.65), 2.4)
			var cy := size.y * 0.5
			var diamond := PackedVector2Array([Vector2(mx, cy - 5.0), Vector2(mx + 4.5, cy), Vector2(mx, cy + 5.0), Vector2(mx - 4.5, cy)])
			draw_colored_polygon(diamond, Color(1.0, 0.90, 0.32) if lit else Color(0.45, 0.38, 0.24))

		# 锻铁外框与暗金描边 + 左右尖角锻铁端盖
		var rim := Color(1.0, 0.84, 0.30) if pulse_active else border_color
		draw_rect(rect, Color(0.03, 0.02, 0.05, 0.96), false, 3.0)
		draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), rect.size - Vector2(2.0, 2.0)), rim, false, 1.6)
		if cap_pad > 0.0:
			var cy := size.y * 0.5
			var l_cap := PackedVector2Array([
				Vector2(0.0, cy),
				Vector2(cap_pad + 1.0, 1.0),
				Vector2(cap_pad + 1.0, size.y - 1.0),
			])
			var r_cap := PackedVector2Array([
				Vector2(size.x, cy),
				Vector2(size.x - cap_pad - 1.0, 1.0),
				Vector2(size.x - cap_pad - 1.0, size.y - 1.0),
			])
			draw_colored_polygon(l_cap, Color(0.11, 0.10, 0.15, 0.96))
			draw_colored_polygon(r_cap, Color(0.11, 0.10, 0.15, 0.96))
			draw_polyline(PackedVector2Array([l_cap[1], l_cap[0], l_cap[2]]), rim, 1.6)
			draw_polyline(PackedVector2Array([r_cap[1], r_cap[0], r_cap[2]]), rim, 1.6)

		# 高对比粗描边文本（支持左右分栏模式 & 居中带图标模式）
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var ty := size.y * 0.5 + float(font_size) * 0.36
			if left_text != "" or right_text != "":
				var lx := rect.position.x + 10.0
				if leading_icon != "":
					_draw_mini_icon(Vector2(rect.position.x + 16.0, size.y * 0.5), leading_icon)
					lx = rect.position.x + 28.0
				if left_text != "":
					var lw := maxf(40.0, rect.size.x * 0.62)
					draw_string_outline(f, Vector2(lx, ty), left_text, HORIZONTAL_ALIGNMENT_LEFT, lw, font_size, 4, Color(0.03, 0.02, 0.05, 0.98))
					draw_string(f, Vector2(lx, ty), left_text, HORIZONTAL_ALIGNMENT_LEFT, lw, font_size, Color(0.99, 0.97, 0.93))
				if right_text != "":
					var rw := maxf(40.0, rect.size.x - 20.0)
					draw_string_outline(f, Vector2(rect.position.x + 10.0, ty), right_text, HORIZONTAL_ALIGNMENT_RIGHT, rw, font_size, 4, Color(0.03, 0.02, 0.05, 0.98))
					draw_string(f, Vector2(rect.position.x + 10.0, ty), right_text, HORIZONTAL_ALIGNMENT_RIGHT, rw, font_size, Color(1.0, 0.95, 0.80))
			elif text != "":
				if leading_icon != "":
					var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
					var total_w := tw + 18.0
					var start_x := size.x * 0.5 - total_w * 0.5
					_draw_mini_icon(Vector2(start_x + 6.0, size.y * 0.5), leading_icon)
					draw_string_outline(f, Vector2(start_x + 16.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, font_size, 4, Color(0.03, 0.02, 0.05, 0.98))
					draw_string(f, Vector2(start_x + 16.0, ty), text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, font_size, Color(0.99, 0.98, 0.95))
				else:
					draw_string_outline(f, Vector2(0.0, ty), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 4, Color(0.03, 0.02, 0.05, 0.98))
					draw_string(f, Vector2(0.0, ty), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.99, 0.98, 0.95))

class TalentTreeCanvas extends Control:
	## 经典魔兽单系 4 列 × 6 阶锻铁天赋树底板：绘制职业氛围底纹、阶级点数门槛、解锁分隔线与父子前置箭头导管
	var tree_id: String = "arms"
	var tree_label: String = "武器系"
	var tree_subtitle: String = "冲锋战术 · 致死重伤 · 连环斩杀"
	var accent_color: Color = Color(0.98, 0.72, 0.22)
	var spent_points: int = 0
	var max_points: int = 40
	var col_centers: Array[float] = [92.0, 198.0, 304.0, 410.0]
	var row_centers: Array[float] = [62.0, 152.0, 242.0, 332.0, 422.0, 514.0]
	var tier_req_points: Array[int] = [0, 3, 7, 12, 17, 22]
	# links: Array of {from_pos: Vector2, to_pos: Vector2, from_rank: int, to_rank: int, unlocked: bool}
	var links: Array = []
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var col := accent_color

		# 1. 深石板暗黑凹槽底板 + 细锻铁边框 + 流派氛围光柱
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.052, 0.048, 0.080, 0.96))
		draw_rect(Rect2(Vector2(44.0, 4.0), Vector2(w - 50.0, h - 8.0)), Color(col.r, col.g, col.b, 0.042))
		# 顶部流派标题微光带
		draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, 24.0)), Color(col.r, col.g, col.b, 0.11))
		draw_line(Vector2(8.0, 26.0), Vector2(w - 8.0, 26.0), Color(col.r, col.g, col.b, 0.52), 1.4)
		if f != null:
			draw_string(f, Vector2(12.0, 19.0), "%s · %s" % [tree_label, tree_subtitle], HORIZONTAL_ALIGNMENT_LEFT, w - 90.0, 11, col.lightened(0.24))
			draw_string(f, Vector2(w - 84.0, 19.0), "本系 %d/%d" % [spent_points, max_points], HORIZONTAL_ALIGNMENT_RIGHT, 74.0, 11, Color(0.98, 0.92, 0.72))

		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Color(col.r * 0.45, col.g * 0.45, col.b * 0.45, 0.80), false, 1.5)

		# 2. 左侧 6 阶门槛竖条 & 每阶横线（未解锁阶层叠微弱暗幕 + 点数门槛标示）
		var tier_tags := ["I", "II", "III", "IV", "V", "★"]
		draw_rect(Rect2(Vector2(2.0, 27.0), Vector2(40.0, h - 29.0)), Color(0.036, 0.032, 0.056, 0.85))
		draw_line(Vector2(42.0, 27.0), Vector2(42.0, h - 3.0), Color(0.32, 0.28, 0.42, 0.65), 1.2)

		for ri in range(row_centers.size()):
			var ry := row_centers[ri]
			var req_p: int = int(tier_req_points[ri]) if ri < tier_req_points.size() else 0
			var tier_open := (spent_points >= req_p)
			var is_cap := (ri == row_centers.size() - 1)
			var band_top := (28.0 if ri == 0 else (row_centers[ri - 1] + ry) * 0.5 + 4.0)
			var band_bot := (h - 4.0 if ri == row_centers.size() - 1 else (ry + row_centers[ri + 1]) * 0.5 + 4.0)
			if not tier_open:
				draw_rect(Rect2(Vector2(43.0, band_top), Vector2(w - 46.0, band_bot - band_top)), Color(0.02, 0.02, 0.04, 0.36))
			elif is_cap:
				draw_rect(Rect2(Vector2(43.0, band_top), Vector2(w - 46.0, band_bot - band_top)), Color(col.r, col.g, col.b, 0.07))
			if ri > 0:
				var div_col := Color(col.r, col.g, col.b, 0.36) if (is_cap and tier_open) else (Color(0.50, 0.46, 0.62, 0.22) if tier_open else Color(0.30, 0.28, 0.38, 0.20))
				draw_line(Vector2(44.0, band_top), Vector2(w - 10.0, band_top), div_col, 1.5 if is_cap else 1.0)
			if f != null:
				var t_col := Color(1.0, 0.86, 0.34) if (is_cap and tier_open) else (col.lightened(0.18) if tier_open else Color(0.46, 0.44, 0.54))
				draw_string(f, Vector2(3.0, ry + 1.0), tier_tags[ri], HORIZONTAL_ALIGNMENT_CENTER, 38.0, 12, t_col)
				var req_txt := "初始" if req_p == 0 else ("%d点" % req_p)
				var req_col := Color(0.56, 0.94, 0.64, 0.88) if tier_open else Color(0.62, 0.56, 0.64, 0.85)
				draw_string(f, Vector2(3.0, ry + 16.0), req_txt, HORIZONTAL_ALIGNMENT_CENTER, 38.0, 9, req_col)

		# 3. 4 列微弱竖向引导轴线
		for cx in col_centers:
			draw_line(Vector2(cx, 32.0), Vector2(cx, h - 10.0), Color(col.r, col.g, col.b, 0.055), 1.0)

		# 4. 父子前置能量连接导管 + 箭簇
		for lk in links:
			var p1: Vector2 = lk["from_pos"] + Vector2(0.0, 46.0)
			var p2: Vector2 = lk["to_pos"] - Vector2(0.0, 29.0)
			var r_from: int = int(lk["from_rank"])
			var r_to: int = int(lk["to_rank"])
			var both_lit := (r_from > 0 and r_to > 0)
			var half_lit := (r_from > 0 and r_to == 0)

			# 凹槽锻铁底管
			draw_line(p1, p2, Color(0.03, 0.025, 0.05, 0.96), 8.0)
			draw_line(p1, p2, Color(0.24, 0.22, 0.32, 0.90), 4.2)
			if both_lit:
				draw_line(p1, p2, Color(col.r, col.g, col.b, 0.46), 9.0)
				draw_line(p1, p2, col.lightened(0.20), 3.4)
				draw_line(p1, p2, Color(1.0, 0.98, 0.88, 0.85), 1.4)
			elif half_lit:
				draw_line(p1, p2, Color(col.r, col.g, col.b, 0.68), 2.8)

			# 指向子节点的实心箭簇
			var arrow_col := col.lightened(0.28) if both_lit else (col if half_lit else Color(0.36, 0.34, 0.46))
			var tip := p2 + Vector2(0.0, 2.0)
			var arrow := PackedVector2Array([
				tip,
				tip + Vector2(-5.5, -8.5),
				tip + Vector2(5.5, -8.5),
			])
			draw_colored_polygon(arrow, arrow_col)

class TalentNodeButton extends Button:
	## 单个经典魔兽暗黑锻铁图标天赋节点：厚涂图标 + 金属倒角框 + 技能解锁/基石饰钉 + 锁定暗幕 + 角标(0/5) + 极简名
	var talent_id: String = ""
	var talent_name: String = ""
	var icon_tex: Texture2D = null
	var accent_color: Color = Color(0.98, 0.72, 0.22)
	var rank: int = 0
	var max_rank: int = 5
	var can_buy: bool = false
	var is_locked: bool = false
	var is_selected: bool = false
	var is_unlock: bool = false
	var is_capstone: bool = false
	var font_ref: Font = null
	var _pulse_t: float = 0.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("disabled", empty)
		add_theme_stylebox_override("focus", empty)

	func configure(p_id: String, p_name: String, p_icon: Texture2D, p_accent: Color, p_max_rank: int, p_capstone: bool, p_font: Font, p_unlock: bool = false) -> void:
		talent_id = p_id
		talent_name = p_name
		icon_tex = p_icon
		accent_color = p_accent
		max_rank = p_max_rank
		is_capstone = p_capstone
		is_unlock = p_unlock
		font_ref = p_font

	func set_node_state(p_rank: int, p_can_buy: bool, p_selected: bool, p_locked: bool = false) -> void:
		rank = p_rank
		can_buy = p_can_buy
		is_selected = p_selected
		is_locked = p_locked
		queue_redraw()

	func tick_pulse(dt: float) -> void:
		if can_buy or is_selected or rank >= max_rank:
			_pulse_t += dt * 5.2
			queue_redraw()

	func _draw() -> void:
		var maxed := (rank >= max_rank)
		var learned := (rank > 0)
		var box_sz := 60.0 if is_capstone else (56.0 if is_unlock else 54.0)
		var bx := (size.x - box_sz) * 0.5
		var by := 4.0 if is_capstone else 6.0
		var box := Rect2(Vector2(bx, by), Vector2(box_sz, box_sz))
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 1.4)

		# 1. 底部阴影 + 满级/选中/可升脉冲光晕
		draw_rect(Rect2(box.position + Vector2(0, 3.5), box.size), Color(0.01, 0.01, 0.03, 0.72))
		if maxed:
			draw_rect(box.grow(4.5), Color(accent_color.r, accent_color.g, accent_color.b, 0.26 + 0.10 * pulse))
		elif is_selected:
			draw_rect(box.grow(4.0), Color(1.0, 0.90, 0.45, 0.22 + 0.12 * pulse))
		elif can_buy:
			draw_rect(box.grow(3.2), Color(accent_color.r, accent_color.g, accent_color.b, 0.16 + 0.12 * pulse))

		# 2. 锻铁深色凹底
		draw_rect(box, Color(0.06, 0.05, 0.09, 0.98))

		# 3. 专属暗黑厚涂天赋图标
		var icon_rect := box.grow(-3.0)
		if icon_tex != null:
			var tint := Color.WHITE if (learned or can_buy) else (Color(0.36, 0.37, 0.42, 0.85) if is_locked else Color(0.56, 0.58, 0.64, 0.90))
			draw_texture_rect(icon_tex, icon_rect, false, tint)
			if is_locked:
				draw_rect(icon_rect, Color(0.03, 0.03, 0.06, 0.44))
			elif not learned and not can_buy:
				draw_rect(icon_rect, Color(0.04, 0.04, 0.08, 0.24))

		# 4. 金属倒角外框（特效解锁节点用星银/金色加粗，基石加四角菱钻）
		var rim_col: Color
		if maxed:
			rim_col = accent_color.lightened(0.24)
		elif learned:
			rim_col = accent_color
		elif can_buy:
			rim_col = accent_color.lerp(Color(0.98, 0.88, 0.46), 0.38 + 0.30 * pulse)
		elif is_locked:
			rim_col = Color(0.24, 0.23, 0.30)
		else:
			rim_col = Color(0.42, 0.40, 0.50)

		draw_rect(box.grow(1.1), Color(0.03, 0.02, 0.05, 0.98), false, 2.6)
		draw_rect(box, rim_col, false, 2.5 if (maxed or is_capstone or is_unlock) else 1.9)
		draw_line(Vector2(box.position.x + 3.0, box.position.y + 2.0), Vector2(box.end.x - 3.0, box.position.y + 2.0), Color(1.0, 0.97, 0.88, 0.38 if (learned or can_buy) else 0.12), 1.3)

		if is_capstone or is_unlock:
			var d_sz := 4.4 if is_capstone else 3.2
			for corner: Vector2 in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
				var cd := PackedVector2Array([
					corner + Vector2(0, -d_sz),
					corner + Vector2(d_sz, 0),
					corner + Vector2(0, d_sz),
					corner + Vector2(-d_sz, 0),
				])
				draw_colored_polygon(cd, rim_col.lightened(0.22))

		# 5. 选中四角定位括弧
		if is_selected:
			var sel := box.grow(3.6)
			var arm := 10.0
			var sc := Color(1.0, 0.95, 0.65, 0.96)
			draw_polyline(PackedVector2Array([sel.position + Vector2(0, arm), sel.position, sel.position + Vector2(arm, 0)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.end.x - arm, sel.position.y), Vector2(sel.end.x, sel.position.y), Vector2(sel.end.x, sel.position.y + arm)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.position.x, sel.end.y - arm), Vector2(sel.position.x, sel.end.y), Vector2(sel.position.x + arm, sel.end.y)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.end.x - arm, sel.end.y), sel.end, Vector2(sel.end.x, sel.end.y - arm)]), sc, 2.2)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font

		# 6. 左上角关键技能特效解锁标识（「技」小金徽）
		if (is_unlock or is_capstone) and f != null:
			var tag_r := Rect2(Vector2(box.position.x - 2.0, box.position.y - 2.0), Vector2(16.0, 14.0))
			draw_rect(tag_r, Color(0.06, 0.04, 0.09, 0.96))
			draw_rect(tag_r, Color(1.0, 0.82, 0.28) if is_capstone else accent_color, false, 1.2)
			draw_string(f, Vector2(tag_r.position.x, tag_r.position.y + 11.0), "★" if is_capstone else "技", HORIZONTAL_ALIGNMENT_CENTER, 16.0, 9, Color(1.0, 0.90, 0.36) if is_capstone else accent_color.lightened(0.24))

		# 7. 右上角可升级脉冲金点（+）
		if can_buy:
			var dot_p := Vector2(box.end.x - 1.5, box.position.y + 1.5)
			draw_circle(dot_p, 7.6, Color(0.05, 0.04, 0.07, 0.95))
			draw_circle(dot_p, 5.8, Color(1.0, 0.78, 0.18).lightened(0.15 * pulse))
			if f != null:
				draw_string(f, dot_p + Vector2(-5.0, 4.0), "+", HORIZONTAL_ALIGNMENT_CENTER, 10.0, 11, Color(0.08, 0.04, 0.02))

		# 8. 右下角暗黑等级角标 (0/5 .. 5/5, 或 1 点满级 ★)
		var pill_w := 26.0 if not ((is_capstone or is_unlock) and maxed) else 20.0
		var pill_h := 15.0
		var pill_rect := Rect2(Vector2(box.end.x - pill_w + 3.0, box.end.y - pill_h + 3.0), Vector2(pill_w, pill_h))
		draw_rect(pill_rect, Color(0.05, 0.04, 0.08, 0.96))
		draw_rect(pill_rect, rim_col, false, 1.3)
		if f != null:
			var r_txt := "★" if ((is_capstone or is_unlock) and maxed) else ("%d/%d" % [rank, max_rank])
			var r_col := Color(1.0, 0.90, 0.36) if maxed else (Color(0.54, 0.98, 0.62) if learned else (Color(0.95, 0.94, 0.90) if can_buy else Color(0.54, 0.54, 0.62)))
			draw_string(f, Vector2(pill_rect.position.x, pill_rect.position.y + 11.8), r_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 10, r_col)

		# 9. 图标下方极简 4 字天赋名
		if f != null:
			var ny := box.end.y + 14.0
			var n_col := Color(1.0, 0.92, 0.56) if maxed else (Color(0.98, 0.96, 0.92) if (learned or can_buy or is_selected) else (Color(0.50, 0.50, 0.58) if is_locked else Color(0.72, 0.72, 0.80)))
			draw_string_outline(f, Vector2(0.0, ny), talent_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, 3, Color(0.03, 0.02, 0.05, 0.95))
			draw_string(f, Vector2(0.0, ny), talent_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, n_col)


class IconCircleButton extends Button:
	## 顶部锻铁圆形纯图标按钮（战备行囊 / 音效 / 暂停），含按压回弹与脉冲提示圆点
	var icon_kind: String = "bag" # "bag" | "sound_all" | "sound_low" | "sound_sfx" | "sound_mute" | "pause"
	var accent_color: Color = Color(0.84, 0.66, 0.34)
	var badge_visible: bool = false
	var badge_color: Color = Color(0.32, 0.96, 1.0)
	var _pulse_t: float = 0.0
	var _press_scale: float = 1.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty)
		add_theme_stylebox_override("hover", empty)
		add_theme_stylebox_override("pressed", empty)
		add_theme_stylebox_override("disabled", empty)
		add_theme_stylebox_override("focus", empty)
		button_down.connect(func(): _press_scale = 0.88)
		button_up.connect(func(): _press_scale = 1.06)

	func configure(p_kind: String, p_accent: Color = Color(0.84, 0.66, 0.34)) -> void:
		icon_kind = p_kind
		accent_color = p_accent
		queue_redraw()

	func set_icon_kind(p_kind: String) -> void:
		if icon_kind != p_kind:
			icon_kind = p_kind
			queue_redraw()

	func set_badge(p_visible: bool, p_color: Color = Color(0.32, 0.96, 1.0)) -> void:
		badge_visible = p_visible
		badge_color = p_color
		queue_redraw()

	func tick(dt: float) -> void:
		_pulse_t += dt * 5.2
		_press_scale = lerpf(_press_scale, 1.0, clampf(dt * 15.0, 0.0, 1.0))
		pivot_offset = size * 0.5
		scale = Vector2(_press_scale, _press_scale)
		if badge_visible or absf(_press_scale - 1.0) > 0.004:
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.45
		var rim := accent_color.lightened(0.14) if is_hovered() else accent_color

		# 柔和阴影 + 锻铁圆盘底托 + 双层古铜表圈
		draw_circle(c + Vector2(0.0, 3.0), r + 1.5, Color(0.01, 0.01, 0.02, 0.62))
		draw_circle(c, r, Color(0.11, 0.09, 0.12, 0.94))
		draw_arc(c, r + 1.4, 0.0, TAU, 32, Color(0.03, 0.02, 0.05, 0.96), 2.4)
		draw_arc(c, r - 0.4, 0.0, TAU, 32, rim, 2.4)
		draw_arc(c, r - 3.4, -PI * 0.80, -PI * 0.20, 14, Color(1.0, 0.94, 0.80, 0.28), 1.5)

		var fg := Color(0.95, 0.83, 0.58)
		match icon_kind:
			"bag":
				# 冒险行囊（弧形提手 + 皮囊主体 + 翻盖 + 金属扣）
				draw_arc(c + Vector2(0.0, -5.0), 4.6, PI, TAU, 12, fg, 2.0)
				var body := Rect2(c + Vector2(-8.2, -4.6), Vector2(16.4, 12.6))
				draw_rect(body, Color(0.42, 0.28, 0.16))
				draw_rect(body, fg, false, 1.8)
				var flap := PackedVector2Array([
					c + Vector2(-8.4, -4.6),
					c + Vector2(8.4, -4.6),
					c + Vector2(7.2, 1.4),
					c + Vector2(0.0, 3.0),
					c + Vector2(-7.2, 1.4),
				])
				draw_colored_polygon(flap, Color(0.58, 0.40, 0.22))
				draw_polyline(PackedVector2Array([flap[0], flap[4], flap[3], flap[2], flap[1]]), fg, 1.6)
				draw_rect(Rect2(c + Vector2(-2.2, 0.2), Vector2(4.4, 4.2)), Color(1.0, 0.88, 0.48))
			"sound_all", "sound_low", "sound_sfx", "sound_mute":
				var spk_col := Color(0.58, 0.56, 0.64) if icon_kind == "sound_mute" else fg
				var cone := PackedVector2Array([
					c + Vector2(-8.5, -3.5),
					c + Vector2(-4.2, -3.5),
					c + Vector2(1.0, -7.8),
					c + Vector2(1.0, 7.8),
					c + Vector2(-4.2, 3.5),
					c + Vector2(-8.5, 3.5),
				])
				draw_colored_polygon(cone, spk_col)
				if icon_kind == "sound_all":
					draw_arc(c + Vector2(2.0, 0.0), 4.5, -0.78, 0.78, 10, fg, 2.0)
					draw_arc(c + Vector2(2.0, 0.0), 8.2, -0.82, 0.82, 12, fg, 2.0)
				elif icon_kind == "sound_low":
					draw_arc(c + Vector2(2.0, 0.0), 4.8, -0.78, 0.78, 10, fg, 2.0)
					draw_arc(c + Vector2(2.0, 0.0), 8.2, -0.78, 0.78, 10, Color(fg.r, fg.g, fg.b, 0.28), 1.6)
				elif icon_kind == "sound_sfx":
					var bolt := PackedVector2Array([
						c + Vector2(6.5, -6.5),
						c + Vector2(3.2, 0.2),
						c + Vector2(6.4, 0.2),
						c + Vector2(3.8, 6.8),
					])
					draw_polyline(bolt, Color(1.0, 0.86, 0.34), 2.1)
				else:
					draw_line(c + Vector2(3.2, -4.5), c + Vector2(9.6, 4.5), Color(0.98, 0.36, 0.32), 2.3)
					draw_line(c + Vector2(9.6, -4.5), c + Vector2(3.2, 4.5), Color(0.98, 0.36, 0.32), 2.3)
			"pause":
				draw_rect(Rect2(c + Vector2(-5.8, -7.2), Vector2(4.2, 14.4)), fg)
				draw_rect(Rect2(c + Vector2(1.6, -7.2), Vector2(4.2, 14.4)), fg)

		# 右上角发光提示小圆点（新装备/可强化/天赋）
		if badge_visible:
			var bp := c + Vector2(r * 0.72, -r * 0.72)
			var pulse := 0.5 + 0.5 * sin(_pulse_t * 1.4)
			draw_circle(bp, 7.6 + pulse * 1.6, Color(badge_color.r, badge_color.g, badge_color.b, 0.26 + pulse * 0.16))
			draw_circle(bp, 5.4, Color(0.05, 0.04, 0.08, 0.96))
			draw_circle(bp, 4.0, badge_color.lightened(0.14 * pulse))


class KeyCrestWidget extends Control:
	## 左上紧凑锻铜盾徽 (M+1) + 下方 4 颗发光房间进度圆珠
	var key_level: int = 1
	var affix_color: Color = Color(1.0, 0.88, 0.42)
	var has_affix: bool = false
	var current_room: int = 1
	var in_fork: bool = false
	var align_right: bool = false
	var font_ref: Font = null
	var _pulse_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font

	func update_state(dt: float, p_key: int, p_affix_col: Color, p_has_affix: bool, p_room: int, p_in_fork: bool) -> void:
		_pulse_t += dt * 4.8
		key_level = p_key
		affix_color = p_affix_col
		has_affix = p_has_affix
		current_room = clampi(p_room, 1, 4)
		in_fork = p_in_fork
		queue_redraw()

	func _draw() -> void:
		var shield_cx := (size.x - 32.0) if align_right else 32.0
		var sy := 2.0
		var sw := 58.0
		var sh := 46.0
		var sx := shield_cx - sw * 0.5

		# 纹章尖底古铜盾牌外轮廓
		var shield := PackedVector2Array([
			Vector2(sx, sy),
			Vector2(sx + sw, sy),
			Vector2(sx + sw, sy + sh * 0.64),
			Vector2(shield_cx, sy + sh),
			Vector2(sx, sy + sh * 0.64),
		])
		var shadow_pts := PackedVector2Array()
		for pt in shield:
			shadow_pts.append(pt + Vector2(0.0, 3.0))
		draw_colored_polygon(shadow_pts, Color(0.01, 0.01, 0.02, 0.68))
		draw_colored_polygon(shield, Color(0.14, 0.10, 0.09, 0.96))

		# 盾牌上部金属光泽与双层边框
		var inner_top := PackedVector2Array([
			Vector2(sx + 4.0, sy + 3.5),
			Vector2(sx + sw - 4.0, sy + 3.5),
			Vector2(sx + sw - 4.0, sy + sh * 0.34),
			Vector2(sx + 4.0, sy + sh * 0.34),
		])
		draw_colored_polygon(inner_top, Color(0.76, 0.58, 0.32, 0.16))
		var rim_col := Color(0.86, 0.66, 0.32) if not has_affix else affix_color.lerp(Color(0.92, 0.72, 0.34), 0.45)
		var loop := PackedVector2Array(shield)
		loop.append(shield[0])
		draw_polyline(loop, Color(0.04, 0.03, 0.06, 0.96), 4.0)
		draw_polyline(loop, rim_col, 2.2)

		# 盾牌内居中 M+层数 标识
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var k_txt := "M+%d" % key_level
			var k_col := Color(1.0, 0.93, 0.72) if not has_affix else affix_color.lightened(0.24)
			draw_string_outline(f, Vector2(sx, sy + 27.0), k_txt, HORIZONTAL_ALIGNMENT_CENTER, sw, 16, 4, Color(0.04, 0.02, 0.04, 0.96))
			draw_string(f, Vector2(sx, sy + 27.0), k_txt, HORIZONTAL_ALIGNMENT_CENTER, sw, 16, k_col)

		if has_affix:
			var gem_c := Vector2(shield_cx, sy + sh - 9.0)
			var gem := PackedVector2Array([
				gem_c + Vector2(0.0, -3.5),
				gem_c + Vector2(3.5, 0.0),
				gem_c + Vector2(0.0, 3.5),
				gem_c + Vector2(-3.5, 0.0),
			])
			draw_colored_polygon(gem, affix_color)

		# 下方 4 颗发光房间进度圆珠
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 1.4)
		var start_x := (size.x - 66.0) if align_right else 10.0
		var dot_y := 58.0
		var pitch := 18.0
		# 连接底槽细线
		draw_line(Vector2(start_x, dot_y), Vector2(start_x + pitch * 3.0, dot_y), Color(0.22, 0.19, 0.26, 0.70), 2.0)
		for i in range(1, 5):
			var dp := Vector2(start_x + float(i - 1) * pitch, dot_y)
			var is_cur := (i == current_room)
			var is_done := (i < current_room)
			var is_boss := (i == 4)
			if is_cur:
				var glow_c := Color(1.0, 0.42, 0.24) if is_boss else (Color(1.0, 0.84, 0.30) if in_fork else Color(0.32, 0.96, 1.0))
				draw_circle(dp, 8.6 + pulse * 1.4, Color(glow_c.r, glow_c.g, glow_c.b, 0.28 + pulse * 0.16))
				draw_circle(dp, 6.2, Color(0.06, 0.05, 0.09, 0.96))
				draw_circle(dp, 4.8, glow_c)
				draw_circle(dp + Vector2(-1.4, -1.4), 1.5, Color(1.0, 1.0, 1.0, 0.78))
			elif is_done:
				draw_circle(dp, 5.8, Color(0.06, 0.05, 0.09, 0.96))
				draw_circle(dp, 4.2, Color(0.92, 0.72, 0.28))
			else:
				draw_circle(dp, 5.8, Color(0.08, 0.07, 0.11, 0.92))
				draw_arc(dp, 5.2, 0.0, TAU, 16, Color(0.76, 0.34, 0.26, 0.82) if is_boss else Color(0.46, 0.42, 0.52, 0.72), 1.4)


class TimerPillWidget extends Control:
	## 顶部居中暗铁切角计时铭牌 (00:15)
	var time_text: String = "00:00"
	var text_color: Color = Color(0.96, 0.94, 0.88)
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font

	func set_time(p_text: String, p_color: Color) -> void:
		if time_text != p_text or text_color != p_color:
			time_text = p_text
			text_color = p_color
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var tip := 12.0
		var poly := PackedVector2Array([
			Vector2(tip, 1.0),
			Vector2(w - tip, 1.0),
			Vector2(w - 1.0, h * 0.5),
			Vector2(w - tip, h - 1.0),
			Vector2(tip, h - 1.0),
			Vector2(1.0, h * 0.5),
		])
		var sh := PackedVector2Array()
		for pt in poly:
			sh.append(pt + Vector2(0.0, 2.5))
		draw_colored_polygon(sh, Color(0.01, 0.01, 0.02, 0.62))
		draw_colored_polygon(poly, Color(0.09, 0.08, 0.12, 0.92))
		draw_line(Vector2(tip + 3.0, 3.0), Vector2(w - tip - 3.0, 3.0), Color(1.0, 0.94, 0.80, 0.20), 1.4)
		var loop := PackedVector2Array(poly)
		loop.append(poly[0])
		draw_polyline(loop, Color(0.03, 0.02, 0.05, 0.96), 3.4)
		draw_polyline(loop, Color(0.68, 0.54, 0.32, 0.92), 1.8)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var ty := h * 0.5 + 7.2
			draw_string_outline(f, Vector2(0.0, ty), time_text, HORIZONTAL_ALIGNMENT_CENTER, w, 19, 4, Color(0.03, 0.02, 0.05, 0.96))
			draw_string(f, Vector2(0.0, ty), time_text, HORIZONTAL_ALIGNMENT_CENTER, w, 19, text_color)


class StyleGradeBadge extends Control:
	## 右侧紧凑悬浮连击战神圆徽（SS / S / A / B / C / D + 16x + 细衰减条）
	var grade: String = "D"
	var combo_count: int = 0
	var style_ratio: float = 0.0
	var grade_color: Color = Color(1.0, 0.78, 0.24)
	var font_ref: Font = null
	var _pulse_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font

	func update_state(dt: float, p_grade: String, p_combo: int, p_ratio: float, p_color: Color) -> void:
		_pulse_t += dt * 5.8
		grade = p_grade
		combo_count = p_combo
		style_ratio = clampf(p_ratio, 0.0, 1.0)
		grade_color = p_color
		pivot_offset = size * 0.5
		if grade == "S" or grade == "SS":
			var ps := 1.0 + sin(_pulse_t * 1.6) * 0.045
			scale = Vector2(ps, ps)
		else:
			scale = Vector2.ONE
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 34.0)
		var r := 25.0
		var is_high := (grade == "S" or grade == "SS")
		var pulse := 0.5 + 0.5 * sin(_pulse_t * 1.6)

		# 高段位绯红流光外晕
		if is_high:
			draw_circle(c, r + 10.0 + pulse * 2.5, Color(grade_color.r, grade_color.g, grade_color.b, 0.24 + pulse * 0.14))

		# 外投影与 8 向锻铜棘刺
		draw_circle(c + Vector2(0.0, 3.0), r + 3.0, Color(0.01, 0.01, 0.02, 0.66))
		var rim_col := Color(0.94, 0.74, 0.30) if is_high else grade_color.lerp(Color(0.76, 0.62, 0.36), 0.55)
		for k in range(8):
			var ang := float(k) * (PI * 0.25)
			var sp_len := (r + 8.5) if (k % 2 == 0) else (r + 5.2)
			var dir := Vector2(cos(ang), sin(ang))
			var tan_v := Vector2(-dir.y, dir.x)
			var sp := PackedVector2Array([
				c + dir * sp_len,
				c + dir * (r - 1.0) + tan_v * 4.2,
				c + dir * (r - 1.0) - tan_v * 4.2,
			])
			draw_colored_polygon(sp, rim_col)

		# 徽章内核（SS/S 为暗红绒面，低阶为深锻铁）
		var core_col := Color(0.42, 0.07, 0.08, 0.96) if grade == "SS" else (Color(0.30, 0.09, 0.10, 0.95) if grade == "S" else Color(0.11, 0.09, 0.14, 0.94))
		draw_circle(c, r, core_col)
		draw_arc(c, r + 1.2, 0.0, TAU, 36, Color(0.04, 0.02, 0.05, 0.96), 2.8)
		draw_arc(c, r - 0.5, 0.0, TAU, 36, rim_col, 2.8)
		draw_arc(c, r - 4.0, -PI * 0.80, -PI * 0.20, 14, Color(1.0, 0.94, 0.76, 0.34), 1.6)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var g_size := 23 if grade.length() >= 2 else 26
			var g_y := c.y + float(g_size) * 0.37
			var g_col := Color(1.0, 0.92, 0.44) if is_high else grade_color.lightened(0.22)
			draw_string_outline(f, Vector2(0.0, g_y), grade, HORIZONTAL_ALIGNMENT_CENTER, size.x, g_size, 5, Color(0.06, 0.02, 0.03, 0.98))
			draw_string(f, Vector2(0.0, g_y), grade, HORIZONTAL_ALIGNMENT_CENTER, size.x, g_size, g_col)

			# 下方紧凑连击数 (16x)
			var cnt_txt := "%dx" % combo_count
			draw_string_outline(f, Vector2(0.0, 77.0), cnt_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, 4, Color(0.03, 0.02, 0.05, 0.98))
			draw_string(f, Vector2(0.0, 77.0), cnt_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color(0.99, 0.96, 0.88))

		# 最底部极细风格槽衰减条
		var bw := 54.0
		var bh := 6.0
		var bx := (size.x - bw) * 0.5
		var by := 84.0
		var bar_r := Rect2(Vector2(bx, by), Vector2(bw, bh))
		draw_rect(bar_r, Color(0.06, 0.05, 0.09, 0.94))
		var fw := maxf(0.0, (bw - 2.0) * style_ratio)
		if fw > 0.5:
			draw_rect(Rect2(Vector2(bx + 1.0, by + 1.0), Vector2(fw, bh - 2.0)), grade_color)
		draw_rect(bar_r, Color(0.62, 0.50, 0.30, 0.90), false, 1.2)


