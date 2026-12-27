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

