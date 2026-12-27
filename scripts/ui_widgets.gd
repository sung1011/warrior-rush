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
	## 经典魔兽单系 4 列 × 6 阶锻铁天赋树底板 (Demo 3): 四角描金饰角、左侧罗马阶位进度柱与发光能量导管
	var tree_id: String = "arms"
	var tree_label: String = "武器系"
	var tree_subtitle: String = ""
	var accent_color: Color = Color(0.98, 0.72, 0.22)
	var spent_points: int = 0
	var max_points: int = 40
	var col_centers: Array[float] = [101.0, 211.0, 321.0, 431.0]
	var row_centers: Array[float] = [54.0, 158.0, 262.0, 366.0, 470.0, 574.0]
	var tier_req_points: Array[int] = [0, 3, 7, 12, 17, 22]
	# links: Array of {from_pos: Vector2, to_pos: Vector2, from_rank: int, to_rank: int, unlocked: bool}
	var links: Array = []
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw_corner_filigree(origin: Vector2, sx: float, sy: float, gold: Color) -> void:
		var outer := PackedVector2Array([
			origin + Vector2(0.0, 22.0 * sy),
			origin,
			origin + Vector2(22.0 * sx, 0.0),
		])
		draw_polyline(outer, gold, 2.2)
		var inner := PackedVector2Array([
			origin + Vector2(5.0 * sx, 16.0 * sy),
			origin + Vector2(5.0 * sx, 5.0 * sy),
			origin + Vector2(16.0 * sx, 5.0 * sy),
		])
		draw_polyline(inner, Color(gold.r, gold.g, gold.b, 0.65), 1.3)
		var d := origin + Vector2(9.5 * sx, 9.5 * sy)
		draw_colored_polygon(PackedVector2Array([
			d + Vector2(0.0, -3.2), d + Vector2(3.2, 0.0), d + Vector2(0.0, 3.2), d + Vector2(-3.2, 0.0)
		]), gold.lightened(0.18))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var col := accent_color
		var bronze := Color(0.68, 0.54, 0.30, 0.92)

		# 1. 深石板暗黑凹槽底板 + 暖氛围微光 + 双层锻铜外框 + 四角金饰
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.056, 0.060, 0.082, 0.97))
		draw_rect(Rect2(Vector2(46.0, 5.0), Vector2(w - 52.0, h - 10.0)), Color(col.r, col.g, col.b, 0.036))
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), Color(0.02, 0.02, 0.03, 0.98), false, 3.0)
		draw_rect(Rect2(Vector2(2.5, 2.5), size - Vector2(5.0, 5.0)), Color(bronze.r, bronze.g, bronze.b, 0.68), false, 1.5)
		_draw_corner_filigree(Vector2(4.0, 4.0), 1.0, 1.0, bronze.lightened(0.12))
		_draw_corner_filigree(Vector2(w - 4.0, 4.0), -1.0, 1.0, bronze.lightened(0.12))
		_draw_corner_filigree(Vector2(4.0, h - 4.0), 1.0, -1.0, bronze.lightened(0.12))
		_draw_corner_filigree(Vector2(w - 4.0, h - 4.0), -1.0, -1.0, bronze.lightened(0.12))

		# 2. 阶层横带与暗幕分隔线
		for ri in range(row_centers.size()):
			var ry := row_centers[ri]
			var req_p: int = int(tier_req_points[ri]) if ri < tier_req_points.size() else 0
			var tier_open := (spent_points >= req_p)
			var is_cap := (ri == row_centers.size() - 1)
			var band_top := (6.0 if ri == 0 else (row_centers[ri - 1] + ry) * 0.5 + 3.0)
			var band_bot := (h - 6.0 if ri == row_centers.size() - 1 else (ry + row_centers[ri + 1]) * 0.5 + 3.0)
			if not tier_open:
				draw_rect(Rect2(Vector2(46.0, band_top), Vector2(w - 52.0, band_bot - band_top)), Color(0.015, 0.016, 0.026, 0.34))
			elif is_cap:
				draw_rect(Rect2(Vector2(46.0, band_top), Vector2(w - 52.0, band_bot - band_top)), Color(col.r, col.g, col.b, 0.06))
			if ri > 0:
				var div_col := Color(col.r, col.g, col.b, 0.30) if (is_cap and tier_open) else (Color(0.46, 0.44, 0.54, 0.18) if tier_open else Color(0.28, 0.28, 0.36, 0.16))
				draw_line(Vector2(48.0, band_top), Vector2(w - 14.0, band_top), div_col, 1.2)

		# 3. 左侧竖向青铜解锁进度柱 + 罗马数字徽章 (I..VI)
		var rail_x := 25.0
		var rail_top := row_centers[0]
		var rail_bot := row_centers[row_centers.size() - 1]
		draw_rect(Rect2(Vector2(rail_x - 4.5, rail_top), Vector2(9.0, rail_bot - rail_top)), Color(0.03, 0.03, 0.045, 0.96))
		draw_rect(Rect2(Vector2(rail_x - 4.5, rail_top), Vector2(9.0, rail_bot - rail_top)), Color(0.32, 0.28, 0.36, 0.72), false, 1.2)

		# 计算发光金色进度的填充高度（平滑插值到下一阶门槛）
		var fill_y := rail_top
		for ri in range(row_centers.size()):
			var req_cur: int = int(tier_req_points[ri]) if ri < tier_req_points.size() else 0
			if spent_points >= req_cur:
				fill_y = row_centers[ri]
				if ri + 1 < row_centers.size():
					var req_nxt: int = int(tier_req_points[ri + 1])
					if spent_points < req_nxt and req_nxt > req_cur:
						var frac := clampf(float(spent_points - req_cur) / float(req_nxt - req_cur), 0.0, 1.0)
						fill_y = lerpf(row_centers[ri], row_centers[ri + 1], frac)
		if fill_y > rail_top + 1.0:
			draw_rect(Rect2(Vector2(rail_x - 2.6, rail_top), Vector2(5.2, fill_y - rail_top)), col.lerp(Color(1.0, 0.84, 0.34), 0.45))
			draw_rect(Rect2(Vector2(rail_x - 1.0, rail_top), Vector2(2.0, fill_y - rail_top)), Color(1.0, 0.96, 0.78, 0.82))

		var tier_tags := ["I", "II", "III", "IV", "V", "VI"]
		for ri in range(row_centers.size()):
			var ry := row_centers[ri]
			var req_p: int = int(tier_req_points[ri]) if ri < tier_req_points.size() else 0
			var tier_open := (spent_points >= req_p)
			var is_cap := (ri == row_centers.size() - 1)
			var mc := Vector2(rail_x, ry)
			var mr := 14.5
			draw_circle(mc + Vector2(0.0, 2.0), mr + 1.0, Color(0.01, 0.01, 0.02, 0.72))
			draw_circle(mc, mr, Color(0.11, 0.10, 0.14, 0.98) if tier_open else Color(0.07, 0.07, 0.10, 0.96))
			var m_rim := Color(1.0, 0.84, 0.34) if (is_cap and tier_open) else (bronze.lightened(0.12) if tier_open else Color(0.32, 0.32, 0.40))
			draw_arc(mc, mr + 0.8, 0.0, TAU, 24, Color(0.02, 0.02, 0.04, 0.95), 2.2)
			draw_arc(mc, mr - 0.6, 0.0, TAU, 24, m_rim, 1.8)
			if f != null:
				var t_col := Color(1.0, 0.90, 0.48) if tier_open else Color(0.48, 0.48, 0.56)
				draw_string(f, Vector2(rail_x - 15.0, ry + 4.5), tier_tags[ri], HORIZONTAL_ALIGNMENT_CENTER, 30.0, 11, t_col)
				if not tier_open and req_p > 0:
					draw_string(f, Vector2(rail_x - 19.0, ry + 25.0), "%d点" % req_p, HORIZONTAL_ALIGNMENT_CENTER, 38.0, 9, Color(0.60, 0.54, 0.62, 0.90))

		# 4. 父子前置能量连接导管 + 箭簇（支持垂直直连与跨列直角折线）
		for lk in links:
			var p1: Vector2 = lk["from_pos"] + Vector2(0.0, 46.0)
			var p2: Vector2 = lk["to_pos"] - Vector2(0.0, 28.0)
			var r_from: int = int(lk["from_rank"])
			var r_to: int = int(lk["to_rank"])
			var both_lit := (r_from > 0 and r_to > 0)
			var half_lit := (r_from > 0 and r_to == 0)

			var pts: PackedVector2Array
			if absf(p1.x - p2.x) > 4.0:
				var mid_y := (p1.y + p2.y) * 0.5
				pts = PackedVector2Array([p1, Vector2(p1.x, mid_y), Vector2(p2.x, mid_y), p2])
			else:
				pts = PackedVector2Array([p1, p2])

			draw_polyline(pts, Color(0.02, 0.02, 0.04, 0.96), 7.6)
			draw_polyline(pts, Color(0.24, 0.24, 0.30, 0.92), 3.8)
			if both_lit:
				draw_polyline(pts, Color(col.r, col.g, col.b, 0.42), 8.5)
				draw_polyline(pts, col.lightened(0.20), 3.2)
				draw_polyline(pts, Color(1.0, 0.97, 0.84, 0.88), 1.3)
			elif half_lit:
				draw_polyline(pts, Color(col.r, col.g, col.b, 0.72), 2.8)

			var arrow_col := col.lightened(0.28) if both_lit else (col.lightened(0.08) if half_lit else Color(0.36, 0.36, 0.44))
			var tip := p2 + Vector2(0.0, 2.5)
			var arrow := PackedVector2Array([
				tip,
				tip + Vector2(-5.5, -8.0),
				tip + Vector2(5.5, -8.0),
			])
			draw_colored_polygon(arrow, arrow_col)

class TalentNodeButton extends Button:
	## 单个经典魔兽暗黑锻铁图标天赋节点 (Demo 3): 厚涂图标 + 金属倒角框 + 锁定暗锁 + 角标(0/5) + 极简名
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

	func _draw_padlock(center: Vector2) -> void:
		# 居中暗铁小锁图标（清晰传达锁定状态，无需堆砌文字）
		var shackle_c := center + Vector2(0.0, -4.5)
		draw_arc(shackle_c, 6.2, PI, TAU, 14, Color(0.03, 0.03, 0.05, 0.95), 4.6)
		draw_arc(shackle_c, 6.2, PI, TAU, 14, Color(0.62, 0.64, 0.70, 0.95), 2.4)
		var body := Rect2(center + Vector2(-8.0, -3.5), Vector2(16.0, 13.0))
		draw_rect(body.grow(1.2), Color(0.03, 0.03, 0.05, 0.95))
		draw_rect(body, Color(0.46, 0.48, 0.54, 0.96))
		draw_rect(Rect2(body.position, Vector2(body.size.x, 3.5)), Color(0.72, 0.74, 0.80, 0.60))
		draw_rect(body, Color(0.74, 0.76, 0.82, 0.88), false, 1.2)
		draw_circle(center + Vector2(0.0, 1.5), 2.1, Color(0.07, 0.07, 0.10))
		draw_rect(Rect2(center + Vector2(-1.1, 2.2), Vector2(2.2, 4.4)), Color(0.07, 0.07, 0.10))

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
			draw_rect(box.grow(4.8), Color(accent_color.r, accent_color.g, accent_color.b, 0.28 + 0.10 * pulse))
		elif is_selected:
			draw_rect(box.grow(4.4), Color(1.0, 0.90, 0.45, 0.24 + 0.12 * pulse))
		elif can_buy:
			draw_rect(box.grow(3.2), Color(accent_color.r, accent_color.g, accent_color.b, 0.16 + 0.12 * pulse))

		# 2. 锻铁深色凹底
		draw_rect(box, Color(0.06, 0.05, 0.09, 0.98))

		# 3. 专属暗黑厚涂天赋图标
		var icon_rect := box.grow(-3.0)
		if icon_tex != null:
			var tint := Color.WHITE if (learned or can_buy) else (Color(0.38, 0.40, 0.46, 0.85) if is_locked else Color(0.60, 0.62, 0.68, 0.92))
			draw_texture_rect(icon_tex, icon_rect, false, tint)
			if is_locked:
				draw_rect(icon_rect, Color(0.03, 0.03, 0.06, 0.48))
			elif not learned and not can_buy:
				draw_rect(icon_rect, Color(0.04, 0.04, 0.08, 0.22))

		# 4. 金属倒角外框（特效解锁/基石加粗四角菱钻）
		var rim_col: Color
		if maxed:
			rim_col = accent_color.lightened(0.24)
		elif learned:
			rim_col = accent_color
		elif can_buy:
			rim_col = accent_color.lerp(Color(0.98, 0.88, 0.46), 0.38 + 0.30 * pulse)
		elif is_locked:
			rim_col = Color(0.26, 0.26, 0.32)
		else:
			rim_col = Color(0.44, 0.42, 0.50)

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

		# 5. 锁定态居中铁锁图标
		if is_locked and not learned:
			_draw_padlock(box.get_center() + Vector2(0.0, 1.0))

		# 6. 选中四角定位括弧
		if is_selected:
			var sel := box.grow(3.6)
			var arm := 10.0
			var sc := Color(1.0, 0.95, 0.65, 0.96)
			draw_polyline(PackedVector2Array([sel.position + Vector2(0, arm), sel.position, sel.position + Vector2(arm, 0)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.end.x - arm, sel.position.y), Vector2(sel.end.x, sel.position.y), Vector2(sel.end.x, sel.position.y + arm)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.position.x, sel.end.y - arm), Vector2(sel.position.x, sel.end.y), Vector2(sel.position.x + arm, sel.end.y)]), sc, 2.2)
			draw_polyline(PackedVector2Array([Vector2(sel.end.x - arm, sel.end.y), sel.end, Vector2(sel.end.x, sel.end.y - arm)]), sc, 2.2)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font

		# 7. 右上角可升级脉冲金点（+）
		if can_buy:
			var dot_p := Vector2(box.end.x - 1.5, box.position.y + 1.5)
			draw_circle(dot_p, 7.2, Color(0.05, 0.04, 0.07, 0.95))
			draw_circle(dot_p, 5.4, Color(1.0, 0.78, 0.18).lightened(0.15 * pulse))
			if f != null:
				draw_string(f, dot_p + Vector2(-5.0, 3.8), "+", HORIZONTAL_ALIGNMENT_CENTER, 10.0, 11, Color(0.08, 0.04, 0.02))

		# 8. 右下角暗黑等级角标 (0/5 .. 5/5, 或 1 点满级 ★；锁定时保持清爽不叠加多余角标)
		if not is_locked or learned:
			var pill_w := 26.0 if not ((is_capstone or is_unlock) and maxed) else 20.0
			var pill_h := 15.0
			var pill_rect := Rect2(Vector2(box.end.x - pill_w + 3.0, box.end.y - pill_h + 3.0), Vector2(pill_w, pill_h))
			draw_rect(pill_rect, Color(0.05, 0.04, 0.08, 0.96))
			draw_rect(pill_rect, rim_col, false, 1.3)
			if f != null:
				var r_txt := "★" if ((is_capstone or is_unlock) and maxed) else ("%d/%d" % [rank, max_rank])
				var r_col := Color(1.0, 0.90, 0.36) if maxed else (Color(0.54, 0.98, 0.62) if learned else (Color(0.95, 0.94, 0.90) if can_buy else Color(0.54, 0.54, 0.62)))
				draw_string(f, Vector2(pill_rect.position.x, pill_rect.position.y + 11.8), r_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 10, r_col)

		# 9. 图标下方极简天赋名
		if f != null:
			var ny := box.end.y + 14.0
			var n_col := Color(1.0, 0.92, 0.56) if maxed else (Color(0.98, 0.96, 0.92) if (learned or can_buy or is_selected) else (Color(0.54, 0.54, 0.62) if is_locked else Color(0.76, 0.76, 0.84)))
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
		var is_off := disabled
		var rim := accent_color.darkened(0.42) if is_off else (accent_color.lightened(0.14) if is_hovered() else accent_color)
		var fg := Color(0.46, 0.45, 0.50) if is_off else Color(0.95, 0.83, 0.58)

		if icon_kind == "reset":
			# 暗黑圆角方框重置键（Demo 3 洗点撤销键）
			var rect := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))
			draw_rect(Rect2(rect.position + Vector2(0.0, 2.0), rect.size), Color(0.01, 0.01, 0.02, 0.58))
			draw_rect(rect, Color(0.09, 0.08, 0.11, 0.94) if is_off else (Color(0.18, 0.15, 0.19, 0.96) if is_hovered() else Color(0.12, 0.10, 0.14, 0.96)))
			draw_rect(rect, Color(0.03, 0.02, 0.04, 0.96), false, 2.6)
			draw_rect(rect.grow(-1.0), rim, false, 1.6)
			var ar := minf(size.x, size.y) * 0.27
			draw_arc(c + Vector2(0.5, 0.5), ar, -PI * 0.78, PI * 0.85, 18, fg, 2.2)
			var tip := c + Vector2(0.5, 0.5) + Vector2(cos(-PI * 0.78), sin(-PI * 0.78)) * ar
			draw_colored_polygon(PackedVector2Array([
				tip + Vector2(-2.2, -3.2), tip + Vector2(4.2, -1.2), tip + Vector2(-0.6, 3.6)
			]), fg)
			return

		# 柔和阴影 + 锻铁圆盘底托 + 双层古铜表圈
		draw_circle(c + Vector2(0.0, 3.0), r + 1.5, Color(0.01, 0.01, 0.02, 0.62))
		if icon_kind == "close":
			# Demo 3 顶角圆盾关闭钮：四角锻铜羽饰 + 铆钉外圈
			for ang in [PI * 0.25, PI * 0.75, -PI * 0.75, -PI * 0.25]:
				var d := Vector2(cos(ang), sin(ang))
				var t := Vector2(-d.y, d.x)
				var fin := PackedVector2Array([
					c + d * (r + 4.8),
					c + d * (r - 2.0) + t * 4.2,
					c + d * (r - 2.0) - t * 4.2,
				])
				draw_colored_polygon(fin, rim.darkened(0.28))
				draw_polyline(PackedVector2Array([fin[1], fin[0], fin[2]]), rim, 1.3)
		draw_circle(c, r, Color(0.14, 0.11, 0.13, 0.96) if (icon_kind == "close" and is_hovered()) else Color(0.11, 0.09, 0.12, 0.94))
		draw_arc(c, r + 1.4, 0.0, TAU, 32, Color(0.03, 0.02, 0.05, 0.96), 2.4)
		draw_arc(c, r - 0.4, 0.0, TAU, 32, rim, 2.4)
		draw_arc(c, r - 3.4, -PI * 0.80, -PI * 0.20, 14, Color(1.0, 0.94, 0.80, 0.28), 1.5)

		match icon_kind:
			"close":
				var xr := r * 0.44
				draw_line(c + Vector2(-xr, -xr), c + Vector2(xr, xr), Color(0.04, 0.03, 0.04, 0.96), 5.2)
				draw_line(c + Vector2(xr, -xr), c + Vector2(-xr, xr), Color(0.04, 0.03, 0.04, 0.96), 5.2)
				draw_line(c + Vector2(-xr, -xr), c + Vector2(xr, xr), Color(1.0, 0.90, 0.62) if is_hovered() else fg, 3.0)
				draw_line(c + Vector2(xr, -xr), c + Vector2(-xr, xr), Color(1.0, 0.90, 0.62) if is_hovered() else fg, 3.0)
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
			"gear":
				for tk in range(8):
					var ga := float(tk) * (PI * 0.25)
					var gdir := Vector2(cos(ga), sin(ga))
					var gtan := Vector2(-gdir.y, gdir.x)
					var tooth := PackedVector2Array([
						c + gdir * 10.6 + gtan * 2.0,
						c + gdir * 10.6 - gtan * 2.0,
						c + gdir * 6.4 - gtan * 2.6,
						c + gdir * 6.4 + gtan * 2.6,
					])
					draw_colored_polygon(tooth, fg)
				draw_circle(c, 7.2, fg)
				draw_circle(c, 3.6, Color(0.11, 0.09, 0.12, 0.96))
				draw_arc(c, 3.8, 0.0, TAU, 16, fg.darkened(0.25), 1.2)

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


class TitleLogoCrest extends Control:
	## 首页锻铁鎏金主徽标 (Demo 1): 尖翼金属盾匾 + WARRIOR / RUSH 浮雕大字 + 极简英文副标
	var font_ref: Font = null
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font
		queue_redraw()

	func tick(dt: float) -> void:
		_t += dt * 1.8
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var cx := w * 0.5
		var glow := 0.5 + 0.5 * sin(_t)

		# 柔和多层渐隐暖琥珀背光，避免硬圆形边缘
		for gi in range(7):
			var frac := float(gi + 1) / 7.0
			var rad := lerpf(42.0, 138.0, frac)
			var a := (1.0 - frac) * (1.0 - frac) * (0.08 + glow * 0.04)
			draw_circle(Vector2(cx, 74.0), rad, Color(1.0, 0.62, 0.20, a))

		# 暗黑奇幻尖翼金属盾匾外轮廓
		var top_y := 22.0
		var bot_y := 130.0
		var mid_y := 64.0
		var plaque := PackedVector2Array([
			Vector2(cx, 8.0),
			Vector2(cx + 66.0, top_y),
			Vector2(w - 30.0, top_y + 2.0),
			Vector2(w - 8.0, mid_y),
			Vector2(w - 36.0, mid_y + 22.0),
			Vector2(w - 58.0, bot_y - 6.0),
			Vector2(cx + 52.0, bot_y),
			Vector2(cx, bot_y + 14.0),
			Vector2(cx - 52.0, bot_y),
			Vector2(58.0, bot_y - 6.0),
			Vector2(36.0, mid_y + 22.0),
			Vector2(8.0, mid_y),
			Vector2(30.0, top_y + 2.0),
			Vector2(cx - 66.0, top_y),
		])
		var sh := PackedVector2Array()
		for pt in plaque:
			sh.append(pt + Vector2(0.0, 5.0))
		draw_colored_polygon(sh, Color(0.01, 0.01, 0.02, 0.72))
		draw_colored_polygon(plaque, Color(0.09, 0.08, 0.11, 0.90))

		# 上半暗铜微光泽层 + 内描边
		var gloss := PackedVector2Array([
			Vector2(cx, 14.0),
			Vector2(cx + 60.0, top_y + 5.0),
			Vector2(w - 36.0, top_y + 7.0),
			Vector2(w - 18.0, mid_y),
			Vector2(18.0, mid_y),
			Vector2(36.0, top_y + 7.0),
			Vector2(cx - 60.0, top_y + 5.0),
		])
		draw_colored_polygon(gloss, Color(0.86, 0.66, 0.34, 0.09))

		var loop := PackedVector2Array(plaque)
		loop.append(plaque[0])
		draw_polyline(loop, Color(0.03, 0.02, 0.04, 0.98), 5.0)
		draw_polyline(loop, Color(0.76, 0.58, 0.30, 0.94), 2.4)

		# 顶部与底部鎏金菱形冠饰宝石 + 左右翼饰尖钻
		var top_gem := PackedVector2Array([
			Vector2(cx, 2.0),
			Vector2(cx + 8.0, 13.0),
			Vector2(cx, 24.0),
			Vector2(cx - 8.0, 13.0),
		])
		draw_colored_polygon(top_gem, Color(0.98, 0.72, 0.24))
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx, 6.0), Vector2(cx + 4.0, 13.0), Vector2(cx, 19.0), Vector2(cx - 4.0, 13.0)
		]), Color(1.0, 0.94, 0.64))

		var bot_gem := PackedVector2Array([
			Vector2(cx, bot_y + 4.0),
			Vector2(cx + 7.0, bot_y + 13.0),
			Vector2(cx, bot_y + 22.0),
			Vector2(cx - 7.0, bot_y + 13.0),
		])
		draw_colored_polygon(bot_gem, Color(0.92, 0.44, 0.16))
		draw_polyline(PackedVector2Array([bot_gem[0], bot_gem[1], bot_gem[2], bot_gem[3], bot_gem[0]]), Color(0.98, 0.80, 0.38), 1.4)

		for sx in [22.0, w - 22.0]:
			draw_circle(Vector2(sx, mid_y), 3.6, Color(0.96, 0.76, 0.34))

		# 浮雕双行大标题 WARRIOR / RUSH + 底部极简副标（带柔和深色衬带确保对比度）
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			draw_string_outline(f, Vector2(0.0, 74.0), "WARRIOR", HORIZONTAL_ALIGNMENT_CENTER, w, 46, 9, Color(0.07, 0.03, 0.02, 0.98))
			draw_string(f, Vector2(0.0, 76.0), "WARRIOR", HORIZONTAL_ALIGNMENT_CENTER, w, 46, Color(0.56, 0.34, 0.10, 0.90))
			draw_string(f, Vector2(0.0, 74.0), "WARRIOR", HORIZONTAL_ALIGNMENT_CENTER, w, 46, Color(1.0, 0.89, 0.48))

			draw_string_outline(f, Vector2(0.0, 120.0), "RUSH", HORIZONTAL_ALIGNMENT_CENTER, w, 42, 9, Color(0.07, 0.03, 0.02, 0.98))
			draw_string(f, Vector2(0.0, 122.0), "RUSH", HORIZONTAL_ALIGNMENT_CENTER, w, 42, Color(0.54, 0.30, 0.08, 0.90))
			draw_string(f, Vector2(0.0, 120.0), "RUSH", HORIZONTAL_ALIGNMENT_CENTER, w, 42, Color(0.98, 0.78, 0.30))

			var sub_pill := PackedVector2Array([
				Vector2(cx - 102.0, 150.0),
				Vector2(cx + 102.0, 150.0),
				Vector2(cx + 114.0, 158.0),
				Vector2(cx + 102.0, 166.0),
				Vector2(cx - 102.0, 166.0),
				Vector2(cx - 114.0, 158.0),
			])
			draw_colored_polygon(sub_pill, Color(0.04, 0.03, 0.06, 0.72))
			draw_string_outline(f, Vector2(0.0, 162.5), "DARK ACTION ROGUELITE", HORIZONTAL_ALIGNMENT_CENTER, w, 12, 4, Color(0.02, 0.02, 0.04, 0.98))
			draw_string(f, Vector2(0.0, 162.5), "DARK ACTION ROGUELITE", HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(0.88, 0.83, 0.74, 0.96))


class CurrencyStripWidget extends Control:
	## 首页底部悬浮货币与装等条 (Demo 1): [金币图标] 454  [宝石图标] 45  [盾徽] Lv.1
	var gold_val: int = 0
	var talent_val: int = 0
	var ilvl_val: int = 1
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font
		queue_redraw()

	func set_values(p_gold: int, p_talent: int, p_ilvl: int) -> void:
		if gold_val != p_gold or talent_val != p_talent or ilvl_val != p_ilvl:
			gold_val = p_gold
			talent_val = p_talent
			ilvl_val = p_ilvl
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var ch := 10.0
		var poly := PackedVector2Array([
			Vector2(ch, 1.0),
			Vector2(w - ch, 1.0),
			Vector2(w - 1.0, ch),
			Vector2(w - 1.0, h - ch),
			Vector2(w - ch, h - 1.0),
			Vector2(ch, h - 1.0),
			Vector2(1.0, h - ch),
			Vector2(1.0, ch),
		])
		var sh := PackedVector2Array()
		for pt in poly:
			sh.append(pt + Vector2(0.0, 3.0))
		draw_colored_polygon(sh, Color(0.01, 0.01, 0.02, 0.65))
		draw_colored_polygon(poly, Color(0.08, 0.08, 0.11, 0.96))
		draw_line(Vector2(ch + 4.0, 3.0), Vector2(w - ch - 4.0, 3.0), Color(1.0, 0.94, 0.80, 0.22), 1.4)
		var loop := PackedVector2Array(poly)
		loop.append(poly[0])
		draw_polyline(loop, Color(0.03, 0.02, 0.04, 0.98), 3.4)
		draw_polyline(loop, Color(0.68, 0.54, 0.32, 0.92), 1.8)

		var cy := h * 0.5
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var ty := cy + 6.0
		var col_w := w / 3.0

		# 1) 金币图标 + 数字
		var g_cx := col_w * 0.5 - 24.0
		draw_circle(Vector2(g_cx, cy), 8.2, Color(0.86, 0.62, 0.14))
		draw_circle(Vector2(g_cx, cy), 6.2, Color(1.0, 0.82, 0.26))
		draw_arc(Vector2(g_cx, cy), 8.2, 0.0, TAU, 18, Color(1.0, 0.94, 0.62), 1.2)
		draw_rect(Rect2(Vector2(g_cx - 2.0, cy - 2.2), Vector2(4.0, 4.4)), Color(0.66, 0.42, 0.08))
		if f != null:
			var g_txt := str(gold_val)
			draw_string_outline(f, Vector2(g_cx + 13.0, ty), g_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, 3, Color(0.03, 0.02, 0.04, 0.96))
			draw_string(f, Vector2(g_cx + 13.0, ty), g_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, Color(0.99, 0.96, 0.88))

		# 2) 天赋蓝宝石图标 + 数字
		var t_cx := col_w * 1.5 - 20.0
		var gem_pts := PackedVector2Array([
			Vector2(t_cx, cy - 9.0),
			Vector2(t_cx + 7.5, cy - 2.5),
			Vector2(t_cx + 5.2, cy + 7.5),
			Vector2(t_cx, cy + 9.2),
			Vector2(t_cx - 5.2, cy + 7.5),
			Vector2(t_cx - 7.5, cy - 2.5),
		])
		draw_colored_polygon(gem_pts, Color(0.18, 0.58, 0.98))
		draw_colored_polygon(PackedVector2Array([
			Vector2(t_cx, cy - 7.2), Vector2(t_cx + 4.4, cy - 2.0), Vector2(t_cx, cy + 3.0), Vector2(t_cx - 4.4, cy - 2.0)
		]), Color(0.56, 0.88, 1.0))
		var gloop := PackedVector2Array(gem_pts)
		gloop.append(gem_pts[0])
		draw_polyline(gloop, Color(0.76, 0.95, 1.0, 0.90), 1.2)
		if f != null:
			var t_txt := str(talent_val)
			draw_string_outline(f, Vector2(t_cx + 12.0, ty), t_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, 3, Color(0.03, 0.02, 0.04, 0.96))
			draw_string(f, Vector2(t_cx + 12.0, ty), t_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, Color(0.99, 0.96, 0.88))

		# 3) 装等盾徽 + Lv.N
		var s_cx := col_w * 2.5 - 24.0
		var sh_pts := PackedVector2Array([
			Vector2(s_cx - 7.0, cy - 7.5),
			Vector2(s_cx + 7.0, cy - 7.5),
			Vector2(s_cx + 6.5, cy + 2.5),
			Vector2(s_cx, cy + 8.8),
			Vector2(s_cx - 6.5, cy + 2.5),
		])
		draw_colored_polygon(sh_pts, Color(0.32, 0.30, 0.38))
		draw_colored_polygon(PackedVector2Array([
			Vector2(s_cx - 4.5, cy - 5.2), Vector2(s_cx, cy - 5.2), Vector2(s_cx, cy + 5.8), Vector2(s_cx - 4.2, cy + 1.5)
		]), Color(0.76, 0.68, 0.56, 0.72))
		var sloop := PackedVector2Array(sh_pts)
		sloop.append(sh_pts[0])
		draw_polyline(sloop, Color(0.88, 0.72, 0.38), 1.6)
		if f != null:
			var lv_txt := "Lv.%d" % ilvl_val
			draw_string_outline(f, Vector2(s_cx + 12.0, ty), lv_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, 3, Color(0.03, 0.02, 0.04, 0.96))
			draw_string(f, Vector2(s_cx + 12.0, ty), lv_txt, HORIZONTAL_ALIGNMENT_LEFT, col_w, 16, Color(0.99, 0.96, 0.88))

		# 细微古铜分隔刻度线
		for di in [1, 2]:
			var dx := col_w * float(di)
			draw_line(Vector2(dx, 9.0), Vector2(dx, h - 9.0), Color(0.52, 0.42, 0.28, 0.38), 1.2)


class ChevronArrowButton extends Button:
	## 选层器左右锻铜尖角箭头键 (< / >)
	var is_right: bool = false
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
		button_down.connect(func():
			if not disabled:
				_press_scale = 0.86
		)
		button_up.connect(func(): _press_scale = 1.05)

	func configure(p_is_right: bool) -> void:
		is_right = p_is_right
		queue_redraw()

	func tick(dt: float) -> void:
		_press_scale = lerpf(_press_scale, 1.0, clampf(dt * 15.0, 0.0, 1.0))
		pivot_offset = size * 0.5
		scale = Vector2(_press_scale, _press_scale)
		if absf(_press_scale - 1.0) > 0.004:
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var dir := 1.0 if is_right else -1.0
		var col := Color(0.36, 0.33, 0.38, 0.55) if disabled else (Color(1.0, 0.90, 0.58) if is_hovered() else Color(0.88, 0.72, 0.40))
		var outer := PackedVector2Array([
			c + Vector2(dir * 9.0, 0.0),
			c + Vector2(-dir * 5.0, -10.5),
			c + Vector2(-dir * 1.0, 0.0),
			c + Vector2(-dir * 5.0, 10.5),
		])
		draw_colored_polygon(outer, col)
		var loop := PackedVector2Array(outer)
		loop.append(outer[0])
		draw_polyline(loop, Color(0.05, 0.04, 0.06, 0.90), 1.4)


class KeyBadgePlate extends Control:
	## 选层器中央锻铁层数铭牌 ([有角骷髅] M+1 或 M+2 · 火山)
	var key_level: int = 1
	var affix_name: String = "常规"
	var affix_color: Color = Color(1.0, 0.90, 0.58)
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font
		queue_redraw()

	func set_key_info(p_key: int, p_affix: String, p_color: Color) -> void:
		if key_level != p_key or affix_name != p_affix or affix_color != p_color:
			key_level = p_key
			affix_name = p_affix
			affix_color = p_color
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var show_affix := (affix_name != "" and affix_name != "常规")
		var txt := ("M+%d · %s" % [key_level, affix_name]) if show_affix else ("M+%d" % key_level)
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x if f != null else 54.0
		var pill_w := clampf(tw + 52.0, 126.0, w - 8.0)
		var px := (w - pill_w) * 0.5
		var py := (h - 34.0) * 0.5
		var ph := 34.0
		var tip := 12.0

		var poly := PackedVector2Array([
			Vector2(px + tip, py),
			Vector2(px + pill_w - tip, py),
			Vector2(px + pill_w, py + ph * 0.5),
			Vector2(px + pill_w - tip, py + ph),
			Vector2(px + tip, py + ph),
			Vector2(px, py + ph * 0.5),
		])
		draw_colored_polygon(poly, Color(0.11, 0.10, 0.14, 0.96))
		var rim := affix_color.lerp(Color(0.76, 0.60, 0.34), 0.50) if show_affix else Color(0.76, 0.60, 0.34)
		var loop := PackedVector2Array(poly)
		loop.append(poly[0])
		draw_polyline(loop, Color(0.03, 0.02, 0.05, 0.96), 3.0)
		draw_polyline(loop, rim, 1.7)

		# 左侧有角暗黑骷髅图标
		var content_w := 22.0 + tw
		var start_x := w * 0.5 - content_w * 0.5
		var sk := Vector2(start_x + 9.0, cy)
		# 双弯角
		draw_polyline(PackedVector2Array([sk + Vector2(-5.5, -4.5), sk + Vector2(-9.5, -8.5), sk + Vector2(-7.0, -11.5)]), Color(0.88, 0.74, 0.48), 2.0)
		draw_polyline(PackedVector2Array([sk + Vector2(5.5, -4.5), sk + Vector2(9.5, -8.5), sk + Vector2(7.0, -11.5)]), Color(0.88, 0.74, 0.48), 2.0)
		# 颅骨与发光红眼
		draw_circle(sk + Vector2(0.0, -1.5), 6.4, Color(0.92, 0.86, 0.76))
		draw_rect(Rect2(sk + Vector2(-3.6, 2.5), Vector2(7.2, 4.2)), Color(0.86, 0.80, 0.70))
		draw_circle(sk + Vector2(-2.4, -1.2), 1.8, Color(0.96, 0.24, 0.22))
		draw_circle(sk + Vector2(2.4, -1.2), 1.8, Color(0.96, 0.24, 0.22))
		draw_line(sk + Vector2(-1.2, 4.0), sk + Vector2(-1.2, 6.2), Color(0.14, 0.08, 0.10), 1.1)
		draw_line(sk + Vector2(1.2, 4.0), sk + Vector2(1.2, 6.2), Color(0.14, 0.08, 0.10), 1.1)

		if f != null:
			var t_col := affix_color.lightened(0.24) if show_affix else Color(0.99, 0.96, 0.88)
			draw_string_outline(f, Vector2(start_x + 22.0, cy + 6.5), txt, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, 18, 4, Color(0.03, 0.02, 0.04, 0.98))
			draw_string(f, Vector2(start_x + 22.0, cy + 6.5), txt, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, 18, t_col)


class ForgedActionButton extends Button:
	## 暗黑锻铁主/次行动按钮 (Demo 1):
	## variant = "primary" (炽金尖角剑徽大键) | "secondary" (暗铁古铜框 + 图标 + 顶角脉冲红/金点)
	var variant: String = "secondary"
	var icon_kind: String = "shield" # "swords" | "shield" | "tree" | "retry" | "home" | ""
	var label_text: String = ""
	var badge_visible: bool = false
	var badge_color: Color = Color(1.0, 0.26, 0.26)
	var font_size: int = 18
	var font_ref: Font = null
	var idle_pulse: bool = false
	var _t: float = 0.0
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
		button_down.connect(func(): _press_scale = 0.94)
		button_up.connect(func(): _press_scale = 1.03)

	func configure(p_variant: String, p_icon: String, p_label: String, p_font: Font, p_font_size: int = 18, p_idle_pulse: bool = false) -> void:
		variant = p_variant
		icon_kind = p_icon
		label_text = p_label
		font_ref = p_font
		font_size = p_font_size
		idle_pulse = p_idle_pulse
		queue_redraw()

	func set_label(p_label: String) -> void:
		if label_text != p_label:
			label_text = p_label
			queue_redraw()

	func set_badge(p_visible: bool, p_color: Color = Color(1.0, 0.26, 0.26)) -> void:
		if badge_visible != p_visible or badge_color != p_color:
			badge_visible = p_visible
			badge_color = p_color
			queue_redraw()

	func tick(dt: float) -> void:
		_t += dt * 4.2
		_press_scale = lerpf(_press_scale, 1.0, clampf(dt * 15.0, 0.0, 1.0))
		pivot_offset = size * 0.5
		var ps := (1.0 + sin(_t * 0.7) * 0.012) if idle_pulse else 1.0
		scale = Vector2(_press_scale * ps, _press_scale * ps)
		if idle_pulse or badge_visible or absf(_press_scale - 1.0) > 0.003:
			queue_redraw()

	func _draw_btn_icon(c: Vector2, kind: String) -> void:
		var fg := Color(1.0, 0.94, 0.74) if variant == "primary" else Color(0.92, 0.78, 0.48)
		match kind:
			"swords":
				# 交叉双剑
				draw_line(c + Vector2(-9.5, -9.5), c + Vector2(8.5, 8.5), fg, 2.8)
				draw_line(c + Vector2(9.5, -9.5), c + Vector2(-8.5, 8.5), fg, 2.8)
				draw_line(c + Vector2(-8.5, 3.0), c + Vector2(-3.0, 8.5), Color(0.98, 0.76, 0.28), 2.4)
				draw_line(c + Vector2(8.5, 3.0), c + Vector2(3.0, 8.5), Color(0.98, 0.76, 0.28), 2.4)
				draw_circle(c + Vector2(-9.5, 9.5), 2.2, Color(1.0, 0.86, 0.38))
				draw_circle(c + Vector2(9.5, 9.5), 2.2, Color(1.0, 0.86, 0.38))
			"shield":
				# 战备剑盾徽章
				var sh := PackedVector2Array([
					c + Vector2(-8.5, -9.0),
					c + Vector2(8.5, -9.0),
					c + Vector2(8.0, 2.5),
					c + Vector2(0.0, 10.5),
					c + Vector2(-8.0, 2.5),
				])
				draw_colored_polygon(sh, Color(0.24, 0.22, 0.30))
				var sl := PackedVector2Array(sh)
				sl.append(sh[0])
				draw_polyline(sl, fg, 2.0)
				draw_line(c + Vector2(0.0, -7.0), c + Vector2(0.0, 7.0), Color(1.0, 0.90, 0.62), 2.2)
				draw_line(c + Vector2(-4.0, -2.5), c + Vector2(4.0, -2.5), Color(1.0, 0.90, 0.62), 2.0)
			"tree":
				# 发光三枝天赋树
				var gold := Color(1.0, 0.84, 0.34)
				draw_line(c + Vector2(0.0, 9.5), c + Vector2(0.0, -6.5), gold, 2.4)
				draw_line(c + Vector2(0.0, 3.0), c + Vector2(-7.5, -2.5), gold, 2.0)
				draw_line(c + Vector2(0.0, 3.0), c + Vector2(7.5, -2.5), gold, 2.0)
				draw_line(c + Vector2(-4.5, 9.5), c + Vector2(4.5, 9.5), gold, 2.0)
				draw_circle(c + Vector2(0.0, -8.0), 3.0, Color(1.0, 0.94, 0.62))
				draw_circle(c + Vector2(-8.2, -3.2), 2.6, Color(1.0, 0.88, 0.44))
				draw_circle(c + Vector2(8.2, -3.2), 2.6, Color(1.0, 0.88, 0.44))
			"retry":
				draw_arc(c, 7.8, -PI * 0.75, PI * 0.85, 18, fg, 2.2)
				var tip := c + Vector2(cos(-PI * 0.75), sin(-PI * 0.75)) * 7.8
				draw_colored_polygon(PackedVector2Array([
					tip + Vector2(-2.0, -3.5), tip + Vector2(4.5, -1.0), tip + Vector2(-0.5, 3.8)
				]), fg)
			"home":
				var roof := PackedVector2Array([c + Vector2(0.0, -8.5), c + Vector2(9.0, 0.0), c + Vector2(-9.0, 0.0)])
				draw_colored_polygon(roof, fg)
				draw_rect(Rect2(c + Vector2(-6.0, 0.0), Vector2(12.0, 8.0)), fg.darkened(0.18))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		var is_off := disabled
		var pulse := (0.5 + 0.5 * sin(_t)) if not is_off else 0.0

		if variant == "primary":
			# 炽热琥珀锻金尖角大键 (Demo 1「开始挑战」)
			var tip := 16.0
			var outer := PackedVector2Array([
				Vector2(tip, 2.0),
				Vector2(w - tip, 2.0),
				Vector2(w - 2.0, cy),
				Vector2(w - tip, h - 2.0),
				Vector2(tip, h - 2.0),
				Vector2(2.0, cy),
			])
			var sh := PackedVector2Array()
			for pt in outer:
				sh.append(pt + Vector2(0.0, 4.0))
			draw_colored_polygon(sh, Color(0.01, 0.01, 0.02, 0.72))

			if not is_off:
				var glow_a := 0.16 + 0.10 * pulse
				draw_rect(Rect2(Vector2(tip, 2.0), Vector2(w - tip * 2.0, h - 4.0)).grow(4.0), Color(1.0, 0.58, 0.14, glow_a))

			var bg_col := Color(0.24, 0.20, 0.20, 0.94) if is_off else (Color(0.84, 0.42, 0.10, 0.98) if is_hovered() else Color(0.74, 0.35, 0.08, 0.98))
			draw_colored_polygon(outer, bg_col)
			if not is_off:
				var hi := PackedVector2Array([
					Vector2(tip + 3.0, 5.0),
					Vector2(w - tip - 3.0, 5.0),
					Vector2(w - 8.0, cy - 2.0),
					Vector2(8.0, cy - 2.0),
				])
				draw_colored_polygon(hi, Color(1.0, 0.80, 0.34, 0.30 + 0.08 * pulse))
				var lo := PackedVector2Array([
					Vector2(8.0, cy + 5.0),
					Vector2(w - 8.0, cy + 5.0),
					Vector2(w - tip - 3.0, h - 5.0),
					Vector2(tip + 3.0, h - 5.0),
				])
				draw_colored_polygon(lo, Color(0.24, 0.08, 0.02, 0.38))

			var loop := PackedVector2Array(outer)
			loop.append(outer[0])
			draw_polyline(loop, Color(0.06, 0.02, 0.01, 0.98), 4.6)
			draw_polyline(loop, Color(0.46, 0.40, 0.36, 0.85) if is_off else Color(1.0, 0.84, 0.38, 0.98), 2.4)
			for sx in [10.0, w - 10.0]:
				draw_circle(Vector2(sx, cy), 3.4, Color(0.52, 0.46, 0.40) if is_off else Color(1.0, 0.90, 0.54))
		elif variant == "compact_primary":
			# 紧凑炽金锻铁方键 (Demo 3 天赋「学习 / 升级」与强化主行动键)
			var rect := Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h - 4.0))
			draw_rect(Rect2(Vector2(2.0, 4.5), Vector2(w - 4.0, h - 4.0)), Color(0.01, 0.01, 0.02, 0.68))
			if not is_off:
				draw_rect(rect.grow(2.5), Color(1.0, 0.56, 0.14, 0.16 + 0.08 * pulse))
			var bg := Color(0.14, 0.13, 0.18, 0.94) if is_off else (Color(0.84, 0.44, 0.12, 0.98) if is_hovered() else Color(0.72, 0.35, 0.08, 0.98))
			draw_rect(rect, bg)
			if not is_off:
				draw_rect(Rect2(rect.position + Vector2(2.0, 2.0), Vector2(rect.size.x - 4.0, rect.size.y * 0.40)), Color(1.0, 0.88, 0.48, 0.14 + 0.05 * pulse))
				draw_rect(Rect2(rect.position + Vector2(2.0, rect.size.y * 0.60), Vector2(rect.size.x - 4.0, rect.size.y * 0.36)), Color(0.22, 0.07, 0.02, 0.38))
			draw_rect(rect, Color(0.04, 0.02, 0.02, 0.98), false, 3.0)
			var rim := Color(0.34, 0.32, 0.40, 0.85) if is_off else Color(0.98, 0.80, 0.36, 0.98)
			draw_rect(rect.grow(-1.0), rim, false, 1.8)
			for rx in [rect.position.x + 5.0, rect.end.x - 5.0]:
				for ry in [rect.position.y + 5.0, rect.end.y - 5.0]:
					draw_circle(Vector2(rx, ry), 1.6, rim.lightened(0.12))
		else:
			# 暗铁古铜倒角次级按钮 (Demo 1「战备」/「天赋」及禁用态按钮)
			var rect := Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h - 4.0))
			draw_rect(Rect2(Vector2(2.0, 5.0), Vector2(w - 4.0, h - 4.0)), Color(0.01, 0.01, 0.02, 0.65))
			var bg := Color(0.10, 0.09, 0.14, 0.92) if is_off else (Color(0.18, 0.16, 0.22, 0.96) if is_hovered() else Color(0.12, 0.11, 0.16, 0.96))
			draw_rect(rect, bg)
			if not is_off:
				draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.42)), Color(1.0, 0.94, 0.82, 0.08))
			draw_rect(rect, Color(0.03, 0.02, 0.04, 0.96), false, 3.2)
			var rim := Color(0.32, 0.30, 0.38, 0.80) if is_off else (Color(0.72, 0.58, 0.34, 0.92) if is_hovered() else Color(0.56, 0.46, 0.28, 0.90))
			draw_rect(rect.grow(-1.0), rim, false, 1.8)
			for rx in [rect.position.x + 5.0, rect.end.x - 5.0]:
				for ry in [rect.position.y + 5.0, rect.end.y - 5.0]:
					draw_circle(Vector2(rx, ry), 1.8, Color(rim.r, rim.g, rim.b, 0.78))

		# 居中矢量图标 + 高对比粗描边文字
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var tw := f.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if (f != null and label_text != "") else 0.0
		var icon_w := 26.0 if icon_kind != "" else 0.0
		var total_w := icon_w + tw
		var start_x := w * 0.5 - total_w * 0.5
		if icon_kind != "":
			_draw_btn_icon(Vector2(start_x + 10.0, cy), icon_kind)
		if f != null and label_text != "":
			var tx := start_x + icon_w
			var ty := cy + float(font_size) * 0.36
			var is_prim := (variant == "primary" or variant == "compact_primary")
			var tcol := Color(0.58, 0.58, 0.66) if is_off else (Color(1.0, 0.96, 0.84) if is_prim else Color(0.96, 0.93, 0.86))
			draw_string_outline(f, Vector2(tx, ty), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 16.0, font_size, 4, Color(0.08, 0.03, 0.02, 0.96))
			draw_string(f, Vector2(tx, ty), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 16.0, font_size, tcol)

		# 右上角脉冲红点/金点角标（新装备/可强化/可点天赋，内收至边框内侧防裁切）
		if badge_visible:
			var bp := Vector2(w - 13.0, 13.0)
			draw_circle(bp, 6.8 + pulse * 1.2, Color(badge_color.r, badge_color.g, badge_color.b, 0.28 + pulse * 0.16))
			draw_circle(bp, 5.0, Color(0.05, 0.04, 0.07, 0.96))
			draw_circle(bp, 3.8, badge_color.lightened(0.14 * pulse))


class RewardChipWidget extends Control:
	## 结算页专用暗铁图标数值胶囊 ([金币] +185 / [蓝宝石] +40 / [奖杯] SS · 38x)
	var icon_kind: String = "coin" # "coin" | "gem" | "style" | "score"
	var value_text: String = ""
	var sub_text: String = ""
	var accent_color: Color = Color(1.0, 0.86, 0.34)
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_icon: String, p_accent: Color, p_font: Font) -> void:
		icon_kind = p_icon
		accent_color = p_accent
		font_ref = p_font
		queue_redraw()

	func set_data(p_val: String, p_sub: String = "", p_accent: Color = Color(-1.0, 0.0, 0.0)) -> void:
		value_text = p_val
		sub_text = p_sub
		if p_accent.r >= 0.0:
			accent_color = p_accent
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
		draw_rect(rect, Color(0.09, 0.08, 0.13, 0.94))
		draw_rect(rect, accent_color.darkened(0.35), false, 1.6)
		var cy := size.y * 0.5
		var ic := Vector2(18.0, cy)
		match icon_kind:
			"coin":
				draw_circle(ic, 7.2, Color(0.92, 0.68, 0.16))
				draw_circle(ic, 5.2, Color(1.0, 0.86, 0.32))
				draw_rect(Rect2(ic + Vector2(-1.8, -1.8), Vector2(3.6, 3.6)), Color(0.62, 0.38, 0.06))
			"gem":
				var gp := PackedVector2Array([
					ic + Vector2(0.0, -7.8), ic + Vector2(6.5, -1.8), ic + Vector2(4.4, 6.8),
					ic + Vector2(0.0, 8.2), ic + Vector2(-4.4, 6.8), ic + Vector2(-6.5, -1.8)
				])
				draw_colored_polygon(gp, Color(0.22, 0.62, 1.0))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(0.0, -5.8), ic + Vector2(3.6, -1.4), ic + Vector2(0.0, 2.8), ic + Vector2(-3.6, -1.4)]), Color(0.62, 0.92, 1.0))
			"style":
				draw_circle(ic, 7.6, Color(0.42, 0.08, 0.10))
				draw_arc(ic, 7.6, 0.0, TAU, 18, accent_color, 1.8)
				draw_circle(ic, 3.0, accent_color)
			"score":
				var pts := PackedVector2Array([
					ic + Vector2(0.0, -8.0), ic + Vector2(2.6, -2.6), ic + Vector2(8.0, -2.0),
					ic + Vector2(3.8, 1.8), ic + Vector2(5.0, 7.5), ic + Vector2(0.0, 4.4),
					ic + Vector2(-5.0, 7.5), ic + Vector2(-3.8, 1.8), ic + Vector2(-8.0, -2.0),
					ic + Vector2(-2.6, -2.6),
				])
				draw_colored_polygon(pts, accent_color)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var tx := 33.0
			var tw := maxf(24.0, size.x - 38.0)
			if sub_text != "":
				draw_string_outline(f, Vector2(tx, cy - 1.0), value_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 15, 3, Color(0.03, 0.02, 0.05))
				draw_string(f, Vector2(tx, cy - 1.0), value_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 15, accent_color.lightened(0.18))
				draw_string(f, Vector2(tx, cy + 14.0), sub_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 10, Color(0.76, 0.74, 0.82))
			else:
				draw_string_outline(f, Vector2(tx, cy + 5.5), value_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 16, 3, Color(0.03, 0.02, 0.05))
				draw_string(f, Vector2(tx, cy + 5.5), value_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 16, accent_color.lightened(0.18))


class ArmoryTabButton extends Button:
	## 战备库顶部锻铁图标页签 (Demo 3: [剑] 装备 / [铭文石] 铭文 / [金树] 天赋 + 发光底条 + 红金角标)
	var icon_kind: String = "sword" # "sword" | "rune" | "tree"
	var label_text: String = "装备"
	var is_active: bool = false
	var badge_visible: bool = false
	var badge_color: Color = Color(1.0, 0.28, 0.28)
	var font_ref: Font = null
	var _t: float = 0.0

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

	func configure(p_icon: String, p_label: String, p_font: Font) -> void:
		icon_kind = p_icon
		label_text = p_label
		font_ref = p_font
		queue_redraw()

	func set_tab_state(p_active: bool, p_badge: bool = false, p_badge_col: Color = Color(1.0, 0.28, 0.28)) -> void:
		is_active = p_active
		badge_visible = p_badge
		badge_color = p_badge_col
		queue_redraw()

	func tick(dt: float) -> void:
		if badge_visible or is_active:
			_t += dt * 4.5
			if badge_visible:
				queue_redraw()

	func _draw_tab_icon(c: Vector2, active: bool) -> void:
		match icon_kind:
			"sword":
				var blade := Color(0.96, 0.90, 0.72) if active else Color(0.68, 0.70, 0.76)
				var guard := Color(0.98, 0.78, 0.30) if active else Color(0.56, 0.50, 0.38)
				draw_line(c + Vector2(-8.0, 8.0), c + Vector2(8.5, -8.5), blade, 3.2)
				draw_line(c + Vector2(-2.0, 2.0), c + Vector2(8.5, -8.5), Color(1.0, 0.98, 0.92, 0.85 if active else 0.35), 1.2)
				draw_line(c + Vector2(-6.5, 1.5), c + Vector2(-1.5, 6.5), guard, 2.8)
				draw_circle(c + Vector2(-8.5, 8.5), 2.1, guard)
			"rune":
				var stone := PackedVector2Array([
					c + Vector2(-5.5, -8.5), c + Vector2(4.5, -9.5), c + Vector2(8.5, -2.0),
					c + Vector2(5.5, 8.5), c + Vector2(-4.5, 9.5), c + Vector2(-8.5, 2.0),
				])
				draw_colored_polygon(stone, Color(0.32, 0.28, 0.24) if active else Color(0.22, 0.22, 0.26))
				var sl := PackedVector2Array(stone)
				sl.append(stone[0])
				draw_polyline(sl, Color(0.96, 0.78, 0.34) if active else Color(0.54, 0.54, 0.60), 1.6)
				var glyph_c := Color(1.0, 0.88, 0.42) if active else Color(0.76, 0.66, 0.42)
				draw_line(c + Vector2(-1.0, -5.5), c + Vector2(-1.0, 5.5), glyph_c, 1.8)
				draw_line(c + Vector2(-1.0, -4.5), c + Vector2(3.8, -1.5), glyph_c, 1.6)
				draw_line(c + Vector2(-1.0, 0.0), c + Vector2(3.2, 2.5), glyph_c, 1.6)
			"tree":
				var gold := Color(1.0, 0.84, 0.32) if active else Color(0.70, 0.66, 0.54)
				var hi := Color(1.0, 0.95, 0.62) if active else Color(0.78, 0.76, 0.68)
				draw_line(c + Vector2(0.0, 9.0), c + Vector2(0.0, -6.5), gold, 2.4)
				draw_line(c + Vector2(0.0, 2.5), c + Vector2(-7.5, -2.5), gold, 1.9)
				draw_line(c + Vector2(0.0, 2.5), c + Vector2(7.5, -2.5), gold, 1.9)
				draw_line(c + Vector2(-4.8, 9.0), c + Vector2(4.8, 9.0), gold, 2.0)
				draw_circle(c + Vector2(0.0, -7.8), 2.8, hi)
				draw_circle(c + Vector2(-8.0, -3.2), 2.4, gold.lightened(0.14))
				draw_circle(c + Vector2(8.0, -3.2), 2.4, gold.lightened(0.14))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cy := h * 0.5
		if is_active:
			draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h - 4.0)), Color(0.24, 0.19, 0.11, 0.52))
			draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h * 0.40)), Color(1.0, 0.86, 0.44, 0.08))
			# 底部暖金发光指示条 (Demo 3)
			draw_rect(Rect2(Vector2(10.0, h - 4.0), Vector2(w - 20.0, 3.0)), Color(1.0, 0.82, 0.34, 0.98))
			draw_rect(Rect2(Vector2(18.0, h - 5.5), Vector2(w - 36.0, 5.0)), Color(1.0, 0.78, 0.24, 0.24))
		elif is_hovered():
			draw_rect(Rect2(Vector2(2.0, 2.0), Vector2(w - 4.0, h - 4.0)), Color(0.18, 0.17, 0.22, 0.42))

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var fsize := 17
		var tw := f.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x if f != null else 0.0
		var icon_w := 26.0
		var start_x := w * 0.5 - (icon_w + tw) * 0.5
		_draw_tab_icon(Vector2(start_x + 10.0, cy), is_active)
		if f != null:
			var tcol := Color(1.0, 0.92, 0.64) if is_active else (Color(0.88, 0.86, 0.82) if is_hovered() else Color(0.68, 0.68, 0.74))
			draw_string_outline(f, Vector2(start_x + icon_w, cy + 6.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, fsize, 3, Color(0.03, 0.02, 0.04, 0.95))
			draw_string(f, Vector2(start_x + icon_w, cy + 6.0), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, fsize, tcol)

		if badge_visible:
			var pulse := 0.5 + 0.5 * sin(_t * 1.4)
			var bp := Vector2(w - 11.0, 10.0)
			draw_circle(bp, 6.5 + pulse * 1.3, Color(badge_color.r, badge_color.g, badge_color.b, 0.28))
			draw_circle(bp, 4.4, Color(0.05, 0.04, 0.07, 0.96))
			draw_circle(bp, 3.3, badge_color.lightened(0.15 * pulse))


class StatPillStrip extends Control:
	## 战备库第二行 4 枚图标化暗黑属性胶囊 (Demo 3: [红心] HP  [银剑] ATK  [烈焰] 暴击%  [骷髅] 斩杀%)
	var hp_text: String = "1200"
	var atk_text: String = "75"
	var crit_text: String = "17%"
	var exec_text: String = "25%"
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font
		queue_redraw()

	func set_stats(hp_val: int, atk_val: int, crit_pct: int, exec_pct: int) -> void:
		var nh := str(hp_val)
		var na := str(atk_val)
		var nc := "%d%%" % crit_pct
		var ne := "%d%%" % exec_pct
		if nh != hp_text or na != atk_text or nc != crit_text or ne != exec_text:
			hp_text = nh
			atk_text = na
			crit_text = nc
			exec_text = ne
			queue_redraw()

	func _draw_stat_icon(c: Vector2, kind: String) -> void:
		match kind:
			"heart":
				draw_circle(c + Vector2(-2.6, -1.8), 3.1, Color(0.92, 0.22, 0.24))
				draw_circle(c + Vector2(2.6, -1.8), 3.1, Color(0.92, 0.22, 0.24))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-5.5, -0.8), c + Vector2(5.5, -0.8), c + Vector2(0.0, 5.8)
				]), Color(0.92, 0.22, 0.24))
				draw_circle(c + Vector2(-2.2, -2.5), 1.1, Color(1.0, 0.68, 0.68, 0.72))
			"sword":
				draw_line(c + Vector2(-4.8, 4.8), c + Vector2(5.4, -5.4), Color(0.84, 0.88, 0.94), 2.4)
				draw_line(c + Vector2(-4.2, 0.8), c + Vector2(-0.8, 4.2), Color(0.92, 0.74, 0.34), 2.1)
				draw_circle(c + Vector2(-5.2, 5.2), 1.5, Color(0.92, 0.74, 0.34))
			"flame":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, -6.2), c + Vector2(4.2, -0.5), c + Vector2(4.5, 3.2),
					c + Vector2(0.0, 5.8), c + Vector2(-4.5, 3.2), c + Vector2(-4.0, -0.8)
				]), Color(1.0, 0.46, 0.12))
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, -2.2), c + Vector2(2.2, 2.0), c + Vector2(0.0, 4.6), c + Vector2(-2.2, 2.0)
				]), Color(1.0, 0.90, 0.44))
			"skull":
				draw_circle(c + Vector2(0.0, -1.2), 4.8, Color(0.92, 0.88, 0.80))
				draw_rect(Rect2(c + Vector2(-2.6, 1.8), Vector2(5.2, 3.0)), Color(0.86, 0.82, 0.74))
				draw_circle(c + Vector2(-1.8, -1.0), 1.3, Color(0.10, 0.08, 0.12))
				draw_circle(c + Vector2(1.8, -1.0), 1.3, Color(0.10, 0.08, 0.12))

	func _draw() -> void:
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var gap := 5.0
		var weights := [0.295, 0.225, 0.24, 0.24]
		var kinds := ["heart", "sword", "flame", "skull"]
		var vals := [hp_text, atk_text, crit_text, exec_text]
		var avail_w := maxf(100.0, size.x - gap * 3.0)
		var x := 0.0
		var ph := minf(30.0, size.y - 2.0)
		var py := (size.y - ph) * 0.5

		for i in range(4):
			var pw := floorf(avail_w * float(weights[i]))
			var rect := Rect2(Vector2(x, py), Vector2(pw, ph))
			draw_rect(rect, Color(0.085, 0.088, 0.12, 0.96))
			draw_rect(rect, Color(0.28, 0.28, 0.34, 0.92), false, 1.4)
			var cy := rect.position.y + ph * 0.5
			_draw_stat_icon(Vector2(rect.position.x + 12.0, cy), kinds[i])
			if f != null:
				draw_string_outline(f, Vector2(rect.position.x + 21.0, cy + 4.8), vals[i], HORIZONTAL_ALIGNMENT_CENTER, pw - 24.0, 13, 2, Color(0.02, 0.02, 0.04, 0.95))
				draw_string(f, Vector2(rect.position.x + 21.0, cy + 4.8), vals[i], HORIZONTAL_ALIGNMENT_CENTER, pw - 24.0, 13, Color(0.96, 0.94, 0.90))
			x += pw + gap


class CurrencyMiniPill extends Control:
	## 紧凑单货币胶囊（蓝宝石天赋点 / 金币 / 装等盾徽）
	var icon_kind: String = "gem" # "gem" | "coin" | "ilvl"
	var value_text: String = "0"
	var accent_color: Color = Color(0.96, 0.78, 0.30)
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_kind: String, p_font: Font) -> void:
		icon_kind = p_kind
		font_ref = p_font
		queue_redraw()

	func set_value(p_kind: String, p_val: String) -> void:
		if icon_kind != p_kind or value_text != p_val:
			icon_kind = p_kind
			value_text = p_val
			queue_redraw()

	func _draw() -> void:
		var ph := minf(30.0, size.y - 2.0)
		var py := (size.y - ph) * 0.5
		var rect := Rect2(Vector2(0.0, py), Vector2(size.x, ph))
		draw_rect(rect, Color(0.095, 0.090, 0.125, 0.97))
		var rim := Color(0.36, 0.68, 0.98, 0.88) if icon_kind == "gem" else (Color(0.86, 0.68, 0.28, 0.90) if icon_kind == "coin" else Color(0.56, 0.62, 0.74, 0.85))
		draw_rect(rect, rim, false, 1.5)
		var cy := rect.position.y + ph * 0.5
		var ic := Vector2(14.0, cy)
		match icon_kind:
			"gem":
				var gp := PackedVector2Array([
					ic + Vector2(0.0, -7.2), ic + Vector2(6.0, -1.6), ic + Vector2(4.0, 6.4),
					ic + Vector2(0.0, 7.6), ic + Vector2(-4.0, 6.4), ic + Vector2(-6.0, -1.6)
				])
				draw_colored_polygon(gp, Color(0.22, 0.62, 1.0))
				draw_colored_polygon(PackedVector2Array([ic + Vector2(0.0, -5.2), ic + Vector2(3.2, -1.2), ic + Vector2(0.0, 2.4), ic + Vector2(-3.2, -1.2)]), Color(0.66, 0.94, 1.0))
			"coin":
				draw_circle(ic, 6.5, Color(0.92, 0.68, 0.16))
				draw_circle(ic, 4.6, Color(1.0, 0.86, 0.34))
				draw_rect(Rect2(ic + Vector2(-1.6, -1.6), Vector2(3.2, 3.2)), Color(0.60, 0.36, 0.06))
			"ilvl":
				var sh := PackedVector2Array([
					ic + Vector2(-5.5, -6.2), ic + Vector2(5.5, -6.2), ic + Vector2(5.0, 1.5),
					ic + Vector2(0.0, 7.0), ic + Vector2(-5.0, 1.5)
				])
				draw_colored_polygon(sh, Color(0.32, 0.42, 0.56))
				var sl := PackedVector2Array(sh)
				sl.append(sh[0])
				draw_polyline(sl, Color(0.82, 0.90, 0.98), 1.4)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var tcol := Color(0.76, 0.94, 1.0) if icon_kind == "gem" else (Color(1.0, 0.88, 0.42) if icon_kind == "coin" else Color(0.90, 0.94, 0.98))
			draw_string_outline(f, Vector2(24.0, cy + 5.0), value_text, HORIZONTAL_ALIGNMENT_CENTER, maxf(16.0, size.x - 28.0), 14, 3, Color(0.03, 0.02, 0.05, 0.96))
			draw_string(f, Vector2(24.0, cy + 5.0), value_text, HORIZONTAL_ALIGNMENT_CENTER, maxf(16.0, size.x - 28.0), 14, tcol)


class SpecTreeTabButton extends Button:
	## 天赋三系锻铁图标子页签 (Demo 3: [双剑] 武器 4/40 | [双斧] 狂暴 0/42 | [巨盾] 防护 0/40)
	var tree_kind: String = "arms" # "arms" | "fury" | "prot"
	var label_text: String = "武器 0/40"
	var accent_color: Color = Color(0.98, 0.72, 0.22)
	var is_active: bool = false
	var has_upgrade: bool = false
	var font_ref: Font = null
	var _t: float = 0.0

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

	func configure(p_tree: String, p_accent: Color, p_font: Font) -> void:
		tree_kind = p_tree
		accent_color = p_accent
		font_ref = p_font
		queue_redraw()

	func set_tree_state(p_label: String, p_active: bool, p_has_up: bool) -> void:
		label_text = p_label
		is_active = p_active
		has_upgrade = p_has_up
		queue_redraw()

	func tick(dt: float) -> void:
		if has_upgrade:
			_t += dt * 4.5
			queue_redraw()

	func _draw_spec_icon(c: Vector2, col: Color) -> void:
		var hi := col.lightened(0.28) if is_active else col.lightened(0.06)
		match tree_kind:
			"arms":
				draw_line(c + Vector2(-7.5, -7.5), c + Vector2(7.0, 7.0), hi, 2.4)
				draw_line(c + Vector2(7.5, -7.5), c + Vector2(-7.0, 7.0), hi, 2.4)
				draw_line(c + Vector2(-6.8, 2.2), c + Vector2(-2.2, 6.8), col, 2.0)
				draw_line(c + Vector2(6.8, 2.2), c + Vector2(2.2, 6.8), col, 2.0)
			"fury":
				# 交叉双战斧
				draw_line(c + Vector2(-7.0, 7.5), c + Vector2(6.5, -7.0), Color(0.76, 0.56, 0.36), 2.2)
				draw_line(c + Vector2(7.0, 7.5), c + Vector2(-6.5, -7.0), Color(0.76, 0.56, 0.36), 2.2)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(1.5, -8.0), c + Vector2(9.0, -5.0), c + Vector2(7.0, 0.5), c + Vector2(2.5, -3.5)
				]), hi)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-1.5, -8.0), c + Vector2(-9.0, -5.0), c + Vector2(-7.0, 0.5), c + Vector2(-2.5, -3.5)
				]), hi)
			"prot":
				var sh := PackedVector2Array([
					c + Vector2(-7.0, -7.5), c + Vector2(7.0, -7.5), c + Vector2(6.5, 2.0),
					c + Vector2(0.0, 8.8), c + Vector2(-6.5, 2.0)
				])
				draw_colored_polygon(sh, col.darkened(0.42))
				var sl := PackedVector2Array(sh)
				sl.append(sh[0])
				draw_polyline(sl, hi, 1.9)
				draw_line(c + Vector2(0.0, -5.5), c + Vector2(0.0, 6.2), hi, 1.6)

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.5, 2.0), Vector2(w - 3.0, h - 4.0))
		draw_rect(Rect2(rect.position + Vector2(0.0, 2.5), rect.size), Color(0.01, 0.01, 0.02, 0.60))

		var bg: Color
		var rim: Color
		if is_active:
			bg = accent_color.darkened(0.56)
			rim = accent_color.lightened(0.20)
		elif is_hovered():
			bg = accent_color.darkened(0.72)
			rim = accent_color.darkened(0.10)
		else:
			bg = Color(0.11, 0.11, 0.15, 0.96).lerp(accent_color.darkened(0.78), 0.35)
			rim = accent_color.darkened(0.32) if has_upgrade else Color(0.30, 0.30, 0.38, 0.92)

		draw_rect(rect, bg)
		if is_active:
			draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2(rect.size.x - 2.0, rect.size.y * 0.44)), Color(1.0, 0.94, 0.78, 0.16))
		draw_rect(rect, Color(0.02, 0.02, 0.04, 0.96), false, 2.8)
		draw_rect(rect.grow(-1.0), rim, false, 1.8 if is_active else 1.4)

		var cy := h * 0.5
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		var fsize := 13
		var tw := f.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x if f != null else 0.0
		var icon_w := 22.0
		var start_x := w * 0.5 - (icon_w + tw) * 0.5
		_draw_spec_icon(Vector2(start_x + 8.0, cy), accent_color)
		if f != null:
			var tcol := Color(1.0, 0.96, 0.86) if is_active else (accent_color.lightened(0.24) if has_upgrade else Color(0.78, 0.78, 0.84))
			draw_string_outline(f, Vector2(start_x + icon_w, cy + 4.8), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, fsize, 3, Color(0.03, 0.02, 0.05, 0.96))
			draw_string(f, Vector2(start_x + icon_w, cy + 4.8), label_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 12.0, fsize, tcol)

		if has_upgrade:
			var pulse := 0.5 + 0.5 * sin(_t * 1.4)
			var bp := Vector2(w - 8.5, 8.5)
			draw_circle(bp, 5.2 + pulse * 1.2, Color(1.0, 0.82, 0.24, 0.28))
			draw_circle(bp, 3.6, Color(0.05, 0.04, 0.07, 0.96))
			draw_circle(bp, 2.7, Color(1.0, 0.84, 0.30).lightened(0.14 * pulse))


class CostGemBadge extends Control:
	## 天赋详情卡右下消耗胶囊 (Demo 3: [蓝宝石] 18 / 已满级 / 未解锁)
	var mode: String = "cost" # "cost" | "maxed" | "locked"
	var cost_text: String = "18"
	var can_afford: bool = true
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_font: Font) -> void:
		font_ref = p_font
		queue_redraw()

	func set_cost_state(p_mode: String, p_text: String, p_affordable: bool = true) -> void:
		mode = p_mode
		cost_text = p_text
		can_afford = p_affordable
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
		draw_rect(rect, Color(0.07, 0.07, 0.10, 0.96))
		var rim := Color(0.84, 0.66, 0.28, 0.82) if mode == "maxed" else (Color(0.36, 0.64, 0.92, 0.78) if (mode == "cost" and can_afford) else Color(0.34, 0.32, 0.40, 0.78))
		draw_rect(rect, rim, false, 1.3)

		var cy := size.y * 0.5
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if mode == "cost":
			var tw := f.get_string_size(cost_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x if f != null else 0.0
			var icon_w := 18.0
			var sx := size.x * 0.5 - (icon_w + tw) * 0.5
			var ic := Vector2(sx + 6.0, cy)
			var gp := PackedVector2Array([
				ic + Vector2(0.0, -6.5), ic + Vector2(5.2, -1.4), ic + Vector2(3.5, 5.6),
				ic + Vector2(0.0, 6.8), ic + Vector2(-3.5, 5.6), ic + Vector2(-5.2, -1.4)
			])
			draw_colored_polygon(gp, Color(0.24, 0.64, 1.0) if can_afford else Color(0.36, 0.46, 0.62))
			draw_colored_polygon(PackedVector2Array([ic + Vector2(0.0, -4.6), ic + Vector2(2.8, -1.0), ic + Vector2(0.0, 2.2), ic + Vector2(-2.8, -1.0)]), Color(0.70, 0.95, 1.0) if can_afford else Color(0.56, 0.64, 0.76))
			if f != null:
				var col := Color(1.0, 0.92, 0.54) if can_afford else Color(0.96, 0.48, 0.46)
				draw_string(f, Vector2(sx + icon_w, cy + 5.0), cost_text, HORIZONTAL_ALIGNMENT_LEFT, tw + 10.0, 14, col)
		else:
			if f != null:
				var col := Color(1.0, 0.88, 0.38) if mode == "maxed" else Color(0.92, 0.64, 0.44)
				draw_string(f, Vector2(0.0, cy + 4.5), cost_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, col)


class GearSlotButton extends Button:
	## 纸娃娃 8 槽锻铁装备卡 (P0 统一视觉): 厚涂专属图标 + 品质发光金属框 + 强化/升星角标 + 绿色提升提示
	var slot_label: String = "武器"
	var sub_label: String = "装1 · 普通"
	var icon_tex: Texture2D = null
	var rarity_color: Color = Color(0.84, 0.86, 0.90)
	var rarity_rank: int = 0
	var enhance_lv: int = 0
	var legendary_stars: int = 0
	var is_selected: bool = false
	var has_upgrade: bool = false
	var font_ref: Font = null
	var _t: float = 0.0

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

	func configure(p_slot_label: String, p_sub: String, p_icon: Texture2D, p_rarity_col: Color, p_rarity_rank: int, p_enh: int, p_stars: int, p_selected: bool, p_has_upg: bool, p_font: Font) -> void:
		slot_label = p_slot_label
		sub_label = p_sub
		icon_tex = p_icon
		rarity_color = p_rarity_col
		rarity_rank = p_rarity_rank
		enhance_lv = p_enh
		legendary_stars = p_stars
		is_selected = p_selected
		has_upgrade = p_has_upg
		font_ref = p_font
		queue_redraw()

	func tick(dt: float) -> void:
		if is_selected or has_upgrade or rarity_rank >= 4:
			_t += dt * 4.5
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.0, 1.5), Vector2(w - 2.0, h - 3.0))
		var pulse := 0.5 + 0.5 * sin(_t * 1.4)

		# 1. 底部投影 + 暗黑锻铁卡片本体
		draw_rect(Rect2(rect.position + Vector2(0.0, 2.5), rect.size), Color(0.01, 0.01, 0.02, 0.62))
		var bg := Color(0.18, 0.145, 0.105, 0.98) if is_selected else (Color(0.14, 0.135, 0.185, 0.97) if is_hovered() else Color(0.088, 0.092, 0.130, 0.97))
		draw_rect(rect, bg)
		draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2(rect.size.x - 2.0, rect.size.y * 0.38)), Color(1.0, 0.94, 0.80, 0.09 if is_selected else 0.04))

		# 左侧品质能量竖条
		var stripe_col := Color(1.0, 0.86, 0.34) if is_selected else rarity_color
		draw_rect(Rect2(rect.position + Vector2(1.0, 2.0), Vector2(3.5, rect.size.y - 4.0)), stripe_col)

		# 双层锻铁边框
		var rim := Color(1.0, 0.84, 0.34, 0.96) if is_selected else (rarity_color.lerp(Color(0.60, 0.54, 0.42), 0.35) if rarity_rank >= 1 else Color(0.32, 0.33, 0.40, 0.92))
		draw_rect(rect, Color(0.02, 0.02, 0.03, 0.96), false, 2.4)
		draw_rect(rect.grow(-1.0), rim, false, 1.8 if is_selected else 1.3)

		# 2. 左侧 42x42 品质发光图标框（保留厚涂原画质地，以光晕+金属框+四角菱钻+传奇星芒流光区分品质）
		var ibox := Rect2(Vector2(8.0, (h - 42.0) * 0.5), Vector2(42.0, 42.0))
		var is_leg := (rarity_rank >= 5 or legendary_stars > 0)
		if rarity_rank >= 2:
			var glow_a := (0.24 + 0.14 * pulse) if is_leg else ((0.14 + 0.08 * pulse) if rarity_rank >= 4 else 0.12)
			draw_rect(ibox.grow(3.4 if is_leg else 2.2), Color(rarity_color.r, rarity_color.g, rarity_color.b, glow_a))
		draw_rect(ibox, Color(0.04, 0.04, 0.06, 0.98))
		if icon_tex != null:
			var tint := Color.WHITE if (rarity_rank == 0 or is_leg) else Color.WHITE.lerp(rarity_color.lightened(0.42), 0.12)
			draw_texture_rect(icon_tex, ibox.grow(-2.2), false, tint)
		# 传奇/套装对角金属高光扫光
		if rarity_rank >= 4:
			var sweep := fmod(_t * 0.34, 2.2)
			if sweep < 1.0:
				var sx := lerpf(ibox.position.x - 10.0, ibox.end.x + 10.0, sweep)
				var s_a := sin(sweep * PI) * (0.34 if is_leg else 0.20)
				draw_line(Vector2(clampf(sx, ibox.position.x + 2.0, ibox.end.x - 2.0), ibox.position.y + 2.0), Vector2(clampf(sx - 12.0, ibox.position.x + 2.0, ibox.end.x - 2.0), ibox.end.y - 2.0), Color(1.0, 0.96, 0.80, s_a), 5.0)
		draw_rect(ibox.grow(0.8), Color(0.02, 0.02, 0.04, 0.96), false, 2.0)
		draw_rect(ibox, rarity_color.lightened(0.18) if is_leg else (rarity_color.lightened(0.12) if rarity_rank >= 3 else rarity_color), false, 2.2 if rarity_rank >= 4 else 1.6)
		if rarity_rank >= 4:
			for cpos: Vector2 in [ibox.position, Vector2(ibox.end.x, ibox.position.y), ibox.end, Vector2(ibox.position.x, ibox.end.y)]:
				draw_colored_polygon(PackedVector2Array([
					cpos + Vector2(0.0, -2.8), cpos + Vector2(2.8, 0.0), cpos + Vector2(0.0, 2.8), cpos + Vector2(-2.8, 0.0)
				]), rarity_color.lightened(0.32))
		# 传奇环绕流光星尘
		if is_leg:
			var ic := ibox.get_center()
			for mi in range(4):
				var ma := _t * 0.72 + float(mi) * (PI * 0.5)
				var mp := ic + Vector2(cos(ma) * 21.5, sin(ma) * 21.5)
				draw_circle(mp, 2.2, Color(1.0, 0.92, 0.56, 0.55 + 0.35 * pulse))
				draw_circle(mp, 1.1, Color(1.0, 0.99, 0.90, 0.95))

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		# 图标右下角强化 (+N) 小暗底角标
		if enhance_lv > 0 and f != null:
			var ep_txt := "+%d" % enhance_lv
			var ep_w := maxf(20.0, f.get_string_size(ep_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x + 6.0)
			var ep_r := Rect2(Vector2(ibox.end.x - ep_w + 1.5, ibox.end.y - 12.5), Vector2(ep_w, 13.0))
			draw_rect(ep_r, Color(0.05, 0.04, 0.07, 0.96))
			draw_rect(ep_r, Color(1.0, 0.82, 0.30, 0.92), false, 1.0)
			draw_string(f, Vector2(ep_r.position.x, ep_r.position.y + 10.0), ep_txt, HORIZONTAL_ALIGNMENT_CENTER, ep_w, 9, Color(1.0, 0.88, 0.36))

		# 3. 右侧文字（极简 2 行：部位名 + 装等品质）
		var tx := ibox.end.x + 7.0
		var tw := maxf(30.0, w - tx - 6.0)
		if f != null:
			var title_col := Color(1.0, 0.94, 0.74) if is_selected else (Color(1.0, 0.84, 0.44) if is_leg else Color(0.95, 0.94, 0.92))
			draw_string_outline(f, Vector2(tx, h * 0.5 - 3.0), slot_label, HORIZONTAL_ALIGNMENT_LEFT, tw - (14.0 if has_upgrade else 0.0), 13, 2, Color(0.02, 0.02, 0.04, 0.95))
			draw_string(f, Vector2(tx, h * 0.5 - 3.0), slot_label, HORIZONTAL_ALIGNMENT_LEFT, tw - (14.0 if has_upgrade else 0.0), 13, title_col)

			# 品质微圆点 + 装等品质
			draw_circle(Vector2(tx + 3.2, h * 0.5 + 10.0), 2.8, rarity_color)
			draw_string(f, Vector2(tx + 9.0, h * 0.5 + 14.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, tw - 9.0, 10, rarity_color.lightened(0.14))

		# 右上角绿色可提升三角提示
		if has_upgrade:
			var ux := w - 11.0
			var uy := 13.0
			draw_circle(Vector2(ux, uy), 6.2 + pulse * 1.2, Color(0.24, 0.96, 0.46, 0.22 + 0.14 * pulse))
			draw_colored_polygon(PackedVector2Array([
				Vector2(ux, uy - 5.0), Vector2(ux + 5.0, uy + 4.0), Vector2(ux - 5.0, uy + 4.0)
			]), Color(0.36, 1.0, 0.54))


class HeroPedestalCard extends Control:
	## 纸娃娃中央战士锻铁神龛台座 (M1 升级): 四角描金饰角 + 旋转符文锻阵 + 2.5D 战士持武立姿 + 传奇武器动态辉光 + 飘升余烬
	var warrior_tex: Texture2D = null
	var weapon_tex: Texture2D = null
	var shield_tex: Texture2D = null
	var weapon_id: String = ""
	var spec_id: String = "arms"
	var spec_color: Color = Color(0.98, 0.72, 0.22)
	var atk_bonus: int = 0
	var hp_bonus: int = 0
	var set_lines: Array[Dictionary] = [] # [{text: String, color: Color}]
	var font_ref: Font = null
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_tex: Texture2D, p_spec_col: Color, p_atk: int, p_hp: int, p_sets: Array[Dictionary], p_font: Font, p_weapon_tex: Texture2D = null, p_weapon_id: String = "", p_spec_id: String = "arms", p_shield_tex: Texture2D = null) -> void:
		warrior_tex = p_tex
		weapon_tex = p_weapon_tex
		shield_tex = p_shield_tex
		weapon_id = p_weapon_id
		spec_id = p_spec_id
		spec_color = p_spec_col
		atk_bonus = p_atk
		hp_bonus = p_hp
		set_lines = p_sets
		font_ref = p_font
		queue_redraw()

	func tick(dt: float) -> void:
		_t += dt
		queue_redraw()

	func _draw_corner(origin: Vector2, sx: float, sy: float, gold: Color) -> void:
		draw_polyline(PackedVector2Array([
			origin + Vector2(0.0, 15.0 * sy), origin, origin + Vector2(15.0 * sx, 0.0)
		]), gold, 1.9)
		var d := origin + Vector2(6.8 * sx, 6.8 * sy)
		draw_colored_polygon(PackedVector2Array([
			d + Vector2(0.0, -2.4), d + Vector2(2.4, 0.0), d + Vector2(0.0, 2.4), d + Vector2(-2.4, 0.0)
		]), gold.lightened(0.18))

	func _get_legendary_glow_color() -> Color:
		match weapon_id:
			"thunderfury":
				return Color(0.32, 0.90, 1.0)
			"shadowmourne":
				return Color(0.84, 0.32, 1.0)
			"earthshaker":
				return Color(1.0, 0.50, 0.14)
		return spec_color

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.0, 1.5), Vector2(w - 2.0, h - 3.0))
		var bronze := Color(0.70, 0.56, 0.30, 0.92)
		var has_leg := (weapon_id != "")
		var aura_col := _get_legendary_glow_color()
		var pulse := 0.5 + 0.5 * sin(_t * 3.2)

		# 1. 深石板神龛背景 + 顶部微光斜坡 + 双层锻铁边框 + Demo 3 四角描金饰角
		draw_rect(rect, Color(0.052, 0.055, 0.082, 0.985))
		draw_rect(Rect2(rect.position + Vector2(2.0, 2.0), Vector2(rect.size.x - 4.0, rect.size.y * 0.28)), Color(aura_col.r, aura_col.g, aura_col.b, 0.055 if has_leg else 0.032))
		draw_rect(rect, Color(0.02, 0.02, 0.03, 0.98), false, 2.6)
		draw_rect(rect.grow(-1.2), Color(bronze.r, bronze.g, bronze.b, 0.72), false, 1.4)
		_draw_corner(Vector2(4.0, 4.5), 1.0, 1.0, bronze.lightened(0.14))
		_draw_corner(Vector2(w - 4.0, 4.5), -1.0, 1.0, bronze.lightened(0.14))
		_draw_corner(Vector2(4.0, h - 4.5), 1.0, -1.0, bronze.lightened(0.14))
		_draw_corner(Vector2(w - 4.0, h - 4.5), -1.0, -1.0, bronze.lightened(0.14))

		# 2. 战士背后旋转锻铁符文法阵 + 多层柔和能量辉光
		var hero_c := Vector2(w * 0.5, h * 0.40)
		var ring_r := minf(w * 0.42, 62.0)
		for ring_i in range(5):
			var frac := float(5 - ring_i) / 5.0
			draw_circle(hero_c, ring_r * 1.15 * frac, Color(aura_col.r, aura_col.g, aura_col.b, (0.065 if has_leg else 0.040) * (1.15 - frac * 0.45)))
		draw_arc(hero_c, ring_r, 0.0, TAU, 36, Color(bronze.r, bronze.g, bronze.b, 0.34), 1.3)
		draw_arc(hero_c, ring_r * 0.76, 0.0, TAU, 28, Color(aura_col.r, aura_col.g, aura_col.b, 0.36 if has_leg else 0.22), 1.2)
		for ti in range(8):
			var ta := _t * 0.22 + float(ti) * (TAU / 8.0)
			var p_in := hero_c + Vector2(cos(ta), sin(ta)) * (ring_r * 0.76)
			var p_out := hero_c + Vector2(cos(ta), sin(ta)) * (ring_r * 1.02)
			draw_line(p_in, p_out, Color(bronze.r, bronze.g, bronze.b, 0.44), 1.2)
			if ti % 2 == 0:
				var dp := hero_c + Vector2(cos(ta), sin(ta)) * (ring_r * 0.89)
				draw_circle(dp, 2.0, Color(aura_col.r, aura_col.g, aura_col.b, 0.65 + 0.30 * pulse))

		# 3. 脚底厚重锻铁石台
		var foot_c := Vector2(w * 0.5, h * 0.60)
		draw_set_transform(foot_c, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 46.0, Color(0.02, 0.02, 0.04, 0.78))
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 24, Color(bronze.r, bronze.g, bronze.b, 0.52), 2.4)
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 20, Color(aura_col.r, aura_col.g, aura_col.b, 0.34 if has_leg else 0.20), 1.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 4. 战士实装武器（带传奇元素辉光/电弧/魂火/熔岩光效）+ 2.5D 英雄立姿
		var bob := sin(_t * 2.1) * 2.2
		var spr_c := Vector2(w * 0.5, hero_c.y - 3.0 + bob)
		if weapon_tex != null:
			var wp_sz := minf(w - 22.0, 108.0)
			var wp_ang := -PI * 0.5 - 0.56 + sin(_t * 1.8) * 0.06
			var wp_orig := spr_c + Vector2(10.0, 6.0)
			if has_leg:
				var b_dir := Vector2(cos(wp_ang), sin(wp_ang))
				var b_mid := wp_orig + b_dir * (wp_sz * 0.42)
				var b_tip := wp_orig + b_dir * (wp_sz * 0.74)
				draw_circle(b_mid, 24.0 + pulse * 5.0, Color(aura_col.r, aura_col.g, aura_col.b, 0.26 + 0.12 * pulse))
				draw_line(wp_orig + b_dir * 12.0, b_tip, Color(aura_col.r, aura_col.g, aura_col.b, 0.48), 9.0)
				draw_line(wp_orig + b_dir * 14.0, b_tip, Color(1.0, 0.98, 0.92, 0.65), 3.0)
			draw_set_transform(wp_orig, wp_ang, Vector2.ONE)
			draw_texture_rect(weapon_tex, Rect2(-wp_sz * 0.18, -wp_sz * 0.50, wp_sz, wp_sz), false, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			if spec_id == "fury":
				var wp_ang2 := -PI * 0.5 + 0.58 - sin(_t * 1.8) * 0.06
				var wp_orig2 := spr_c + Vector2(-10.0, 6.0)
				draw_set_transform(wp_orig2, wp_ang2, Vector2.ONE)
				draw_texture_rect(weapon_tex, Rect2(-wp_sz * 0.18, -wp_sz * 0.50, wp_sz * 0.92, wp_sz * 0.92), false, Color.WHITE)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if warrior_tex != null:
			var sz := minf(w - 20.0, 114.0)
			draw_set_transform(spr_c, -PI * 0.5, Vector2.ONE)
			draw_texture_rect(warrior_tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if spec_id == "prot" and shield_tex != null:
			var sh_p := spr_c + Vector2(-24.0, -10.0)
			draw_set_transform(sh_p, 0.0, Vector2.ONE)
			draw_texture_rect(shield_tex, Rect2(-22.0, -22.0, 44.0, 44.0), false, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 传奇专属神龛环绕元素粒子（风剑电弧 / 影哀魂珠 / 裂地熔岩火星）
		if has_leg:
			if weapon_id == "shadowmourne":
				for oi in range(3):
					var oa := _t * 1.65 + float(oi) * (TAU / 3.0)
					var op := spr_c + Vector2(cos(oa) * 44.0, sin(oa) * 28.0)
					draw_circle(op, 6.5, Color(0.84, 0.30, 1.0, 0.32))
					draw_circle(op, 2.8, Color(0.98, 0.86, 1.0, 0.96))
			elif weapon_id == "thunderfury":
				for li in range(3):
					var la := _t * 2.4 + float(li) * 2.1
					var p0 := spr_c + Vector2(cos(la) * 32.0, sin(la) * 26.0)
					var p1 := spr_c + Vector2(cos(la + 0.55) * 44.0, sin(la + 0.55) * 34.0)
					var mid := p0.lerp(p1, 0.5) + Vector2(sin(_t * 14.0 + float(li)) * 6.0, cos(_t * 12.0) * 5.0)
					draw_polyline(PackedVector2Array([p0, mid, p1]), Color(0.42, 0.94, 1.0, 0.80), 1.8)
			elif weapon_id == "earthshaker":
				for ei in range(6):
					var ft := fmod(_t * 0.55 + float(ei) * 0.17, 1.0)
					var ep := Vector2(w * 0.5 + sin(_t * 2.0 + float(ei) * 1.7) * 36.0, h * 0.58 - ft * 84.0)
					draw_circle(ep, 2.5 * (1.0 - ft * 0.4), Color(1.0, 0.62, 0.16, (1.0 - ft) * 0.90))
		else:
			for ei in range(4):
				var ft := fmod(_t * 0.35 + float(ei) * 0.25, 1.0)
				var ep := Vector2(w * 0.5 + sin(_t * 1.3 + float(ei) * 2.1) * 34.0, h * 0.58 - ft * 72.0)
				draw_circle(ep, 1.8, Color(spec_color.r, spec_color.g, spec_color.b, (1.0 - ft) * 0.55))

		# 5. 底部装备总加成胶囊 & 套装状态
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var stat_r := Rect2(Vector2(8.0, h - 56.0), Vector2(w - 16.0, 22.0))
			draw_rect(stat_r, Color(0.085, 0.088, 0.125, 0.95))
			draw_rect(stat_r, Color(0.46, 0.38, 0.24, 0.88), false, 1.2)
			var s_txt := "+%d攻  +%d血" % [atk_bonus, hp_bonus]
			draw_string_outline(f, Vector2(stat_r.position.x, stat_r.position.y + 15.0), s_txt, HORIZONTAL_ALIGNMENT_CENTER, stat_r.size.x, 11, 2, Color(0.02, 0.02, 0.04))
			draw_string(f, Vector2(stat_r.position.x, stat_r.position.y + 15.0), s_txt, HORIZONTAL_ALIGNMENT_CENTER, stat_r.size.x, 11, Color(1.0, 0.90, 0.58))

			if set_lines.is_empty():
				draw_string(f, Vector2(6.0, h - 16.0), "套装 0/7 · 3/5/7 质变", HORIZONTAL_ALIGNMENT_CENTER, w - 12.0, 10, Color(0.60, 0.62, 0.70))
			else:
				var top_set: Dictionary = set_lines[0]
				var st_col: Color = top_set.get("color", Color(0.24, 0.94, 0.78))
				draw_string_outline(f, Vector2(6.0, h - 16.0), str(top_set.get("text", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 12.0, 11, 2, Color(0.02, 0.02, 0.04))
				draw_string(f, Vector2(6.0, h - 16.0), str(top_set.get("text", "")), HORIZONTAL_ALIGNMENT_CENTER, w - 12.0, 11, st_col)


class SpecCardButton extends Button:
	## 战备库顶部 3 系专精锻铁切换卡 (P0 匹配 SpecTreeTabButton): 2.5D 战士头像 + 鎏金激活光底 + 最高层徽标
	var spec_name: String = "武器战"
	var sub_text: String = "双手巨剑"
	var icon_tex: Texture2D = null
	var accent_color: Color = Color(0.98, 0.72, 0.22)
	var is_active: bool = false
	var font_ref: Font = null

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

	func configure(p_name: String, p_sub: String, p_tex: Texture2D, p_accent: Color, p_font: Font) -> void:
		spec_name = p_name
		sub_text = p_sub
		icon_tex = p_tex
		accent_color = p_accent
		font_ref = p_font
		queue_redraw()

	func set_spec_state(p_sub: String, p_active: bool) -> void:
		sub_text = p_sub
		is_active = p_active
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.0, 1.5), Vector2(w - 2.0, h - 3.0))
		draw_rect(Rect2(rect.position + Vector2(0.0, 2.5), rect.size), Color(0.01, 0.01, 0.02, 0.58))

		var bg := accent_color.darkened(0.62) if is_active else (accent_color.darkened(0.76) if is_hovered() else Color(0.095, 0.098, 0.135, 0.97))
		var rim := accent_color.lightened(0.18) if is_active else (accent_color.darkened(0.22) if is_hovered() else Color(0.28, 0.29, 0.36, 0.92))
		draw_rect(rect, bg)
		if is_active:
			draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2(rect.size.x - 2.0, rect.size.y * 0.42)), Color(1.0, 0.94, 0.78, 0.14))
			draw_rect(Rect2(Vector2(8.0, h - 4.0), Vector2(w - 16.0, 2.6)), accent_color.lightened(0.22))
		draw_rect(rect, Color(0.02, 0.02, 0.04, 0.96), false, 2.4)
		draw_rect(rect.grow(-1.0), rim, false, 1.8 if is_active else 1.3)

		var av := Rect2(Vector2(7.0, (h - 36.0) * 0.5), Vector2(36.0, 36.0))
		draw_rect(av, Color(0.04, 0.04, 0.06, 0.94))
		if icon_tex != null:
			var av_sz := 33.0
			draw_set_transform(av.get_center(), -PI * 0.5, Vector2.ONE)
			draw_texture_rect(icon_tex, Rect2(-av_sz * 0.5, -av_sz * 0.5, av_sz, av_sz), false, Color.WHITE if is_active else Color(0.76, 0.78, 0.84))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(av, rim, false, 1.3)

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			var tx := av.end.x + 7.0
			var tw := maxf(24.0, w - tx - 5.0)
			draw_string_outline(f, Vector2(tx, h * 0.5 - 2.5), spec_name, HORIZONTAL_ALIGNMENT_LEFT, tw, 14, 2, Color(0.03, 0.02, 0.05))
			draw_string(f, Vector2(tx, h * 0.5 - 2.5), spec_name, HORIZONTAL_ALIGNMENT_LEFT, tw, 14, Color(1.0, 0.95, 0.82) if is_active else Color(0.84, 0.84, 0.90))
			draw_string(f, Vector2(tx, h * 0.5 + 13.0), sub_text, HORIZONTAL_ALIGNMENT_LEFT, tw, 10, accent_color.lightened(0.28) if is_active else Color(0.62, 0.64, 0.72))


class GlyphCardButton extends Button:
	## 铭文页锻铁技能铭文卡 (P0 统一视觉): 左侧技能厚涂图标框 + 锁定暗锁 + 状态胶囊 + 金属进度条
	var glyph_name: String = ""
	var glyph_desc: String = ""
	var cond_text: String = ""
	var icon_tex: Texture2D = null
	var accent_color: Color = Color(1.0, 0.78, 0.30)
	var is_unlocked: bool = false
	var is_equipped: bool = false
	var is_new: bool = false
	var prog_cur: int = 0
	var prog_target: int = 1
	var font_ref: Font = null
	var _t: float = 0.0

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

	func configure(p_name: String, p_desc: String, p_cond: String, p_icon: Texture2D, p_accent: Color, p_unlocked: bool, p_equipped: bool, p_new: bool, p_cur: int, p_target: int, p_font: Font) -> void:
		glyph_name = p_name
		glyph_desc = p_desc
		cond_text = p_cond
		icon_tex = p_icon
		accent_color = p_accent
		is_unlocked = p_unlocked
		is_equipped = p_equipped
		is_new = p_new
		prog_cur = p_cur
		prog_target = maxi(1, p_target)
		font_ref = p_font
		disabled = not p_unlocked
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if p_unlocked else Control.CURSOR_ARROW
		queue_redraw()

	func tick(dt: float) -> void:
		if is_equipped or is_new:
			_t += dt * 2.8
			queue_redraw()

	func _draw_corner(origin: Vector2, sx: float, sy: float, col: Color) -> void:
		draw_polyline(PackedVector2Array([
			origin + Vector2(0.0, 9.0 * sy), origin, origin + Vector2(9.0 * sx, 0.0)
		]), col, 1.5)

	func _draw_mini_lock(center: Vector2) -> void:
		draw_arc(center + Vector2(0.0, -3.5), 4.6, PI, TAU, 12, Color(0.03, 0.03, 0.05, 0.95), 3.6)
		draw_arc(center + Vector2(0.0, -3.5), 4.6, PI, TAU, 12, Color(0.66, 0.68, 0.74, 0.95), 1.8)
		var b := Rect2(center + Vector2(-6.2, -2.5), Vector2(12.4, 10.0))
		draw_rect(b.grow(1.0), Color(0.03, 0.03, 0.05, 0.95))
		draw_rect(b, Color(0.48, 0.50, 0.56, 0.96))
		draw_rect(b, Color(0.76, 0.78, 0.84, 0.88), false, 1.0)
		draw_circle(center + Vector2(0.0, 1.6), 1.6, Color(0.07, 0.07, 0.10))

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.0, 1.5), Vector2(w - 2.0, h - 3.0))
		var pulse := 0.5 + 0.5 * sin(_t * 1.4)

		draw_rect(Rect2(rect.position + Vector2(0.0, 2.5), rect.size), Color(0.01, 0.01, 0.02, 0.56))
		var bg: Color
		var rim: Color
		if is_equipped:
			bg = Color(0.18, 0.14, 0.10, 0.98)
			rim = accent_color.lightened(0.20)
		elif is_new:
			bg = Color(0.11, 0.17, 0.21, 0.98)
			rim = Color(0.36, 0.94, 1.0)
		elif is_unlocked:
			bg = Color(0.145, 0.140, 0.195, 0.97) if is_hovered() else Color(0.102, 0.102, 0.145, 0.97)
			rim = accent_color.darkened(0.16) if is_hovered() else Color(0.46, 0.40, 0.28, 0.92)
		else:
			bg = Color(0.072, 0.074, 0.106, 0.96)
			rim = Color(0.24, 0.24, 0.30, 0.88)

		draw_rect(rect, bg)
		if is_equipped or is_new:
			draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2(rect.size.x - 2.0, rect.size.y * 0.36)), Color(1.0, 0.94, 0.80, 0.10))
		draw_rect(Rect2(rect.position + Vector2(1.0, 2.0), Vector2(4.0, rect.size.y - 4.0)), accent_color if is_unlocked else accent_color.darkened(0.55))
		draw_rect(rect, Color(0.02, 0.02, 0.04, 0.96), false, 2.4)
		draw_rect(rect.grow(-1.0), rim, false, 1.8 if (is_equipped or is_new) else 1.3)
		if is_unlocked:
			var cc := accent_color.lightened(0.26) if is_equipped else Color(0.68, 0.56, 0.32, 0.82)
			_draw_corner(Vector2(w - 4.0, 4.5), -1.0, 1.0, cc)
			_draw_corner(Vector2(w - 4.0, h - 4.5), -1.0, -1.0, cc)

		# 左侧 46x46 技能图标框（已装配带动态流光与四角菱钻）
		var ibox := Rect2(Vector2(11.0, (h - 46.0) * 0.5), Vector2(46.0, 46.0))
		if is_equipped:
			draw_rect(ibox.grow(2.8), Color(accent_color.r, accent_color.g, accent_color.b, 0.20 + 0.12 * pulse))
		draw_rect(ibox, Color(0.04, 0.04, 0.06, 0.98))
		if icon_tex != null:
			var tint := Color.WHITE if is_unlocked else Color(0.52, 0.54, 0.62, 0.90)
			draw_texture_rect(icon_tex, ibox.grow(-2.5), false, tint)
			if not is_unlocked:
				draw_rect(ibox.grow(-2.5), Color(0.03, 0.03, 0.06, 0.34))
				_draw_mini_lock(ibox.get_center() + Vector2(0.0, 1.0))
		if is_equipped:
			var sw := fmod(_t * 0.36, 2.0)
			if sw < 1.0:
				var sx := lerpf(ibox.position.x - 8.0, ibox.end.x + 8.0, sw)
				draw_line(Vector2(clampf(sx, ibox.position.x + 2.0, ibox.end.x - 2.0), ibox.position.y + 2.0), Vector2(clampf(sx - 10.0, ibox.position.x + 2.0, ibox.end.x - 2.0), ibox.end.y - 2.0), Color(1.0, 0.98, 0.86, sin(sw * PI) * 0.34), 5.0)
		draw_rect(ibox.grow(0.8), Color(0.02, 0.02, 0.04, 0.96), false, 2.0)
		draw_rect(ibox, rim, false, 1.9 if is_equipped else 1.4)
		if is_equipped:
			for cpos: Vector2 in [ibox.position, Vector2(ibox.end.x, ibox.position.y), ibox.end, Vector2(ibox.position.x, ibox.end.y)]:
				draw_colored_polygon(PackedVector2Array([
					cpos + Vector2(0.0, -2.5), cpos + Vector2(2.5, 0.0), cpos + Vector2(0.0, 2.5), cpos + Vector2(-2.5, 0.0)
				]), accent_color.lightened(0.28))

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f == null:
			return
		var tx := ibox.end.x + 10.0
		var right_pad := 10.0
		var content_w := maxf(80.0, w - tx - right_pad)

		# 右上角状态胶囊（已装配 / 新解锁 / 点击装配 / 进度数字）
		var badge_txt := ""
		var badge_bg := Color(0.14, 0.14, 0.20)
		var badge_bd := Color(0.40, 0.40, 0.48)
		var badge_fg := Color(0.80, 0.80, 0.88)
		if is_unlocked:
			if is_equipped:
				badge_txt = "已装配"
				badge_bg = Color(0.36, 0.24, 0.08)
				badge_bd = Color(1.0, 0.84, 0.32)
				badge_fg = Color(1.0, 0.92, 0.54)
			elif is_new:
				badge_txt = "新解锁"
				badge_bg = Color(0.10, 0.28, 0.34)
				badge_bd = Color(0.38, 0.96, 1.0)
				badge_fg = Color(0.68, 0.98, 1.0)
			else:
				badge_txt = "点击装配"
				badge_bg = Color(0.14, 0.14, 0.20)
				badge_bd = Color(0.46, 0.44, 0.56)
				badge_fg = Color(0.84, 0.84, 0.92)
		else:
			badge_txt = "%d/%d" % [prog_cur, prog_target]
			badge_bg = Color(0.10, 0.09, 0.14)
			badge_bd = Color(0.48, 0.40, 0.26)
			badge_fg = Color(0.92, 0.78, 0.44)

		var bw := maxf(46.0, f.get_string_size(badge_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 14.0)
		var b_rect := Rect2(Vector2(w - right_pad - bw, 9.0), Vector2(bw, 19.0))
		draw_rect(b_rect, badge_bg)
		draw_rect(b_rect, badge_bd, false, 1.2)
		draw_string(f, Vector2(b_rect.position.x, b_rect.position.y + 13.5), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 10, badge_fg)

		# 标题
		var name_col := accent_color.lightened(0.24) if is_equipped else (Color(0.98, 0.95, 0.88) if is_unlocked else Color(0.76, 0.78, 0.84))
		draw_string_outline(f, Vector2(tx, 22.0), glyph_name, HORIZONTAL_ALIGNMENT_LEFT, content_w - bw - 8.0, 14, 2, Color(0.03, 0.02, 0.05))
		draw_string(f, Vector2(tx, 22.0), glyph_name, HORIZONTAL_ALIGNMENT_LEFT, content_w - bw - 8.0, 14, name_col)

		# 效果描述（支持 2 行自动换行，杜绝截断）
		var desc_col := Color(0.92, 0.92, 0.96) if is_unlocked else Color(0.72, 0.74, 0.80)
		draw_multiline_string(f, Vector2(tx, 39.0), glyph_desc, HORIZONTAL_ALIGNMENT_LEFT, content_w, 11, 2, desc_col)

		# 锁定态金属进度条 + 简洁解锁条件
		if not is_unlocked:
			var ratio := clampf(float(prog_cur) / float(prog_target), 0.0, 1.0)
			var bar_r := Rect2(Vector2(tx, h - 14.0), Vector2(content_w, 7.0))
			draw_rect(bar_r, Color(0.04, 0.04, 0.06, 0.96))
			if ratio > 0.01:
				var fw := (bar_r.size.x - 2.0) * ratio
				draw_rect(Rect2(bar_r.position + Vector2(1.0, 1.0), Vector2(fw, bar_r.size.y - 2.0)), accent_color.lerp(Color(1.0, 0.82, 0.30), 0.35))
			draw_rect(bar_r, Color(0.36, 0.32, 0.26, 0.85), false, 1.1)
			draw_string(f, Vector2(tx, h - 18.0), cond_text, HORIZONTAL_ALIGNMENT_LEFT, content_w, 10, Color(0.86, 0.74, 0.44))


class ForgedMiniButton extends Button:
	## Demo 3 同级紧凑暗黑锻铁小按钮（消除装备/背包/过滤栏扁平矩形按钮感）
	var label_text: String = ""
	var tone: String = "iron" # "iron" | "gold" | "emerald" | "bronze" | "purple"
	var is_active: bool = false
	var font_size: int = 12
	var font_ref: Font = null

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

	func configure(p_text: String, p_tone: String, p_font: Font, p_fsize: int = 12, p_active: bool = false) -> void:
		label_text = p_text
		tone = p_tone
		font_ref = p_font
		font_size = p_fsize
		is_active = p_active
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var rect := Rect2(Vector2(1.0, 1.0), Vector2(w - 2.0, h - 2.0))
		var is_off := disabled

		var bg := Color(0.092, 0.095, 0.132, 0.96)
		var rim := Color(0.36, 0.35, 0.42, 0.90)
		var fg := Color(0.86, 0.86, 0.92)
		if is_off:
			bg = Color(0.072, 0.074, 0.102, 0.92)
			rim = Color(0.24, 0.25, 0.30, 0.80)
			fg = Color(0.48, 0.50, 0.58)
		else:
			match tone:
				"gold":
					bg = Color(0.32, 0.20, 0.08, 0.98) if is_active else Color(0.24, 0.15, 0.07, 0.97)
					rim = Color(0.96, 0.78, 0.34, 0.96) if is_active else Color(0.76, 0.58, 0.26, 0.92)
					fg = Color(1.0, 0.94, 0.72)
				"emerald":
					bg = Color(0.11, 0.26, 0.17, 0.98)
					rim = Color(0.36, 0.84, 0.52, 0.94)
					fg = Color(0.86, 1.0, 0.90)
				"bronze":
					bg = Color(0.18, 0.13, 0.095, 0.97)
					rim = Color(0.68, 0.50, 0.26, 0.92)
					fg = Color(0.98, 0.86, 0.62)
				"purple":
					bg = Color(0.28, 0.14, 0.34, 0.98)
					rim = Color(0.90, 0.58, 1.0, 0.96)
					fg = Color(1.0, 0.90, 1.0)
				_:
					if is_active:
						bg = Color(0.22, 0.17, 0.10, 0.98)
						rim = Color(0.90, 0.72, 0.32, 0.95)
						fg = Color(1.0, 0.92, 0.66)
			if is_hovered():
				bg = bg.lightened(0.10)
				rim = rim.lightened(0.14)

		draw_rect(Rect2(rect.position + Vector2(0.0, 2.0), rect.size), Color(0.01, 0.01, 0.02, 0.58))
		draw_rect(rect, bg)
		draw_rect(Rect2(rect.position + Vector2(1.0, 1.0), Vector2(rect.size.x - 2.0, rect.size.y * 0.42)), Color(1.0, 0.95, 0.84, 0.10 if not is_off else 0.03))
		draw_rect(rect, Color(0.02, 0.02, 0.04, 0.96), false, 2.0)
		draw_rect(rect.grow(-1.0), rim, false, 1.3)
		if is_active and not is_off:
			draw_rect(Rect2(Vector2(6.0, h - 3.2), Vector2(w - 12.0, 2.2)), rim.lightened(0.15))
		for rx: float in [4.5, w - 4.5]:
			draw_circle(Vector2(rx, h * 0.5), 1.4, rim.darkened(0.15))

		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null and label_text != "":
			var ty := h * 0.5 + float(font_size) * 0.36
			draw_string_outline(f, Vector2(0.0, ty), label_text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 2, Color(0.03, 0.02, 0.05, 0.95))
			draw_string(f, Vector2(0.0, ty), label_text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, fg)


class ForgedSectionDivider extends Control:
	## 铭文页/战备库锻铁描金分组分隔栏（左菱钻标题 + 金属横线 + 右装配状态）
	var left_text: String = ""
	var right_text: String = ""
	var accent_color: Color = Color(0.96, 0.78, 0.34)
	var right_active: bool = false
	var font_ref: Font = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_left: String, p_right: String, p_accent: Color, p_right_active: bool, p_font: Font) -> void:
		left_text = p_left
		right_text = p_right
		accent_color = p_accent
		right_active = p_right_active
		font_ref = p_font
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var cy := size.y * 0.5
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f == null:
			return
		var lw := f.get_string_size(left_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var rw := f.get_string_size(right_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x if right_text != "" else 0.0

		draw_colored_polygon(PackedVector2Array([
			Vector2(4.0, cy - 3.2), Vector2(7.2, cy), Vector2(4.0, cy + 3.2), Vector2(0.8, cy)
		]), accent_color)
		draw_string_outline(f, Vector2(12.0, cy + 4.5), left_text, HORIZONTAL_ALIGNMENT_LEFT, lw + 8.0, 12, 2, Color(0.03, 0.02, 0.05))
		draw_string(f, Vector2(12.0, cy + 4.5), left_text, HORIZONTAL_ALIGNMENT_LEFT, lw + 8.0, 12, accent_color.lightened(0.18))

		var lx0 := 18.0 + lw
		var lx1 := (w - rw - 10.0) if rw > 0.0 else (w - 4.0)
		if lx1 > lx0 + 16.0:
			draw_line(Vector2(lx0, cy), Vector2(lx1, cy), Color(0.54, 0.44, 0.26, 0.55), 1.2)
			draw_line(Vector2(lx0, cy + 1.0), Vector2(lx1, cy + 1.0), Color(0.02, 0.02, 0.04, 0.85), 1.0)

		if right_text != "":
			var rcol := Color(1.0, 0.88, 0.42) if right_active else Color(0.56, 0.58, 0.66)
			draw_string(f, Vector2(w - rw - 4.0, cy + 4.0), right_text, HORIZONTAL_ALIGNMENT_LEFT, rw + 6.0, 11, rcol)


class UprightMiniPortrait extends Control:
	## 紧凑正姿战士微立绘（规避容器内 TextureRect.rotation 布局失效问题）
	var tex: Texture2D = null
	var rim_color: Color = Color(0.84, 0.68, 0.34)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_tex: Texture2D, p_rim: Color) -> void:
		tex = p_tex
		rim_color = p_rim
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var c := size * 0.5
		var rad := minf(size.x, size.y) * 0.48
		draw_circle(c, rad, Color(0.04, 0.04, 0.07, 0.96))
		if tex != null:
			var s := minf(size.x, size.y) * 0.86
			draw_set_transform(c, -PI * 0.5, Vector2.ONE)
			draw_texture_rect(tex, Rect2(Vector2(-s * 0.5, -s * 0.5), Vector2(s, s)), false, Color.WHITE)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_arc(c, rad, 0.0, TAU, 20, rim_color.darkened(0.10), 1.4)
		var _unused := r
