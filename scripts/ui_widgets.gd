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

		# 6. 锻铁暗金多层次表圈 + 4 个方位铆钉
		var rim_col := Color(0.36, 0.34, 0.42) if on_cd else (accent_color.darkened(0.35) if lacking_resource else (accent_color.lightened(0.18) if highlight_active else Color(0.82, 0.64, 0.30)))
		draw_arc(center, r + 2.2, 0.0, TAU, 40, Color(0.04, 0.03, 0.06, 0.95), 3.2)
		draw_arc(center, r, 0.0, TAU, 40, rim_col, 3.8)
		draw_arc(center, r - 3.0, -PI * 0.82, -PI * 0.18, 18, Color(1.0, 0.96, 0.86, 0.32), 2.0)
		for k in range(4):
			var ang := float(k) * (PI * 0.5)
			var rp := center + Vector2(cos(ang), sin(ang)) * r
			draw_circle(rp, 3.2, Color(0.10, 0.08, 0.12))
			draw_circle(rp, 1.8, rim_col.lightened(0.25))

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

		# 9. 清晰的居中冷却读秒 / 底部状态短标
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null:
			if on_cd:
				var cd_txt := "%.1f" % cd_remaining
				draw_string_outline(f, Vector2(0.0, center.y + 9.0), cd_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, 5, Color(0.04, 0.03, 0.05, 0.96))
				draw_string(f, Vector2(0.0, center.y + 9.0), cd_txt, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color(1.0, 0.96, 0.88))
			# 切角锻铁青铜铭牌（替代生硬直角矩形，与圆形徽章自然衔接）
			var badge_txt := sub_text if (highlight_active and not on_cd and sub_text != "") else skill_title
			var pill_w := clampf(size.x * 0.80, 68.0, 108.0)
			var px := center.x - pill_w * 0.5
			var py := center.y + r - 12.0
			var ph := 21.0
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
			draw_line(Vector2(px + ch, py + 1.5), Vector2(px + pill_w - ch, py + 1.5), Color(1.0, 0.94, 0.78, 0.22), 1.5)
			var border_loop := PackedVector2Array(plaque)
			border_loop.append(plaque[0])
			draw_polyline(border_loop, rim_col, 1.8)
			var t_col := Color(1.0, 0.92, 0.44) if (highlight_active and not on_cd) else (Color(0.68, 0.68, 0.76) if on_cd else Color(0.96, 0.94, 0.90))
			draw_string_outline(f, Vector2(px, py + 15.5), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 12, 3, Color(0.03, 0.02, 0.05))
			draw_string(f, Vector2(px, py + 15.5), badge_txt, HORIZONTAL_ALIGNMENT_CENTER, pill_w, 12, t_col)

	func _draw_radial_cd_mask(center: Vector2, radius: float, frac: float) -> void:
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
	var font_size: int = 13
	var font_ref: Font = null
	var threshold_mark: float = -1.0 # >0 时绘制过载宝石刻度（如怒气 0.80）
	var pulse_active: bool = false
	var _pulse_t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func configure(p_fill: Color, p_border: Color, p_font_size: int, p_font: Font, p_threshold: float = -1.0) -> void:
		fill_color = p_fill
		border_color = p_border
		font_size = p_font_size
		font_ref = p_font
		threshold_mark = p_threshold

	func set_state(dt: float, p_ratio: float, p_text: String, p_shield_ratio: float = 0.0, p_pulse: bool = false) -> void:
		_pulse_t += dt * 6.0
		value_ratio = clampf(p_ratio, 0.0, 1.0)
		shield_ratio = clampf(p_shield_ratio, 0.0, 1.0)
		text = p_text
		pulse_active = p_pulse
		if ghost_ratio > value_ratio:
			ghost_ratio = maxf(value_ratio, ghost_ratio - dt * 0.48)
		else:
			ghost_ratio = lerpf(ghost_ratio, value_ratio, clampf(dt * 12.0, 0.0, 1.0))
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var inner := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 4.0))

		# 外投影与锻铁槽底
		draw_rect(Rect2(Vector2(0, 2.5), size), Color(0.01, 0.01, 0.02, 0.68))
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

		# 锻铁外框与暗金描边
		var rim := Color(1.0, 0.84, 0.30) if pulse_active else border_color
		draw_rect(rect, Color(0.03, 0.02, 0.05, 0.96), false, 3.0)
		draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)), rim, false, 1.6)

		# 居中高对比粗描边数值文本
		var f := font_ref if font_ref != null else ThemeDB.fallback_font
		if f != null and text != "":
			var ty := size.y * 0.5 + float(font_size) * 0.36
			draw_string_outline(f, Vector2(0.0, ty), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 4, Color(0.03, 0.02, 0.05, 0.98))
			draw_string(f, Vector2(0.0, ty), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0.99, 0.98, 0.95))
