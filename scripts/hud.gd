class_name CombatHud
extends CanvasLayer

## 9:16 竖屏单手拇指热区 HUD：顶部大秘境/Boss条、底部 4 常驻键+动态斩杀键、拖拽大跳、心能三选一与结算

signal anima_picked(anima_id: String)
signal restart_requested(next_key: int)

var arena: CombatArena = null
var left_handed: bool = false

# 顶部控件
var _lbl_key: Label
var _lbl_room: Label
var _lbl_timer: Label
var _btn_hand: Button
var _btn_mute: Button
var _btn_restart: Button
var _anima_strip: HBoxContainer

# Boss 顶部血条 & 大号施法条
var _boss_box: VBoxContainer
var _boss_name_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_cast_bar: ProgressBar
var _boss_cast_lbl: Label

# 底部资源条
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _fury_bar: ProgressBar
var _fury_lbl: Label
var _rage_bar: ProgressBar
var _rage_lbl: Label

# 动态触发第 5 键【斩杀】
var _btn_execute: Button

# 4 个常驻大键
var _skill_buttons: Array[Button] = []
var _btn_charge: Button
var _btn_bladestorm: Button
var _btn_leap: Button
var _btn_reflect: Button

# 拖拽大跳状态
var _leap_pointer_down: bool = false
var _leap_drag_active: bool = false
var _leap_press_pos: Vector2 = Vector2.ZERO
var _leap_press_elapsed: float = 0.0

# 弹窗层：心能 3 选 1 & 通关/失败结算
var _modal_backdrop: ColorRect
var _anima_panel: PanelContainer
var _anima_cards_box: VBoxContainer
var _result_panel: PanelContainer
var _result_title: Label
var _result_stats: Label
var _result_primary_btn: Button
var _result_secondary_btn: Button
var _pending_next_key: int = 1
var _pending_retry_key: int = 1

var _pulse_t: float = 0.0

func setup(p_arena: CombatArena) -> void:
	arena = p_arena
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ==================== 顶部 12% 信息栏 ====================
	var top_bg := PanelContainer.new()
	top_bg.position = Vector2(10, 8)
	top_bg.size = Vector2(520, 56)
	top_bg.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.09, 0.13, 0.88), Color(0.32, 0.27, 0.36), 10))
	root.add_child(top_bg)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 8)
	top_bg.add_child(top_hbox)

	var left_meta := VBoxContainer.new()
	left_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(left_meta)

	_lbl_key = Label.new()
	_lbl_key.text = "M+1 · 常规"
	_lbl_key.add_theme_font_size_override("font_size", 16)
	_lbl_key.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	left_meta.add_child(_lbl_key)

	_lbl_room = Label.new()
	_lbl_room.text = "房间 1 / 4"
	_lbl_room.add_theme_font_size_override("font_size", 13)
	_lbl_room.add_theme_color_override("font_color", Color(0.78, 0.78, 0.86))
	left_meta.add_child(_lbl_room)

	_lbl_timer = Label.new()
	_lbl_timer.text = "00:00"
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_timer.custom_minimum_size = Vector2(96, 40)
	_lbl_timer.add_theme_font_size_override("font_size", 22)
	_lbl_timer.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
	top_hbox.add_child(_lbl_timer)

	_btn_hand = _make_small_icon_btn("右手")
	_btn_hand.pressed.connect(_toggle_hand_mode)
	top_hbox.add_child(_btn_hand)

	_btn_mute = _make_small_icon_btn("音效")
	_btn_mute.pressed.connect(_toggle_mute)
	top_hbox.add_child(_btn_mute)

	_btn_restart = _make_small_icon_btn("重开")
	_btn_restart.pressed.connect(func(): restart_requested.emit(arena.key_level if arena != null else 1))
	top_hbox.add_child(_btn_restart)

	# 已选心能条
	_anima_strip = HBoxContainer.new()
	_anima_strip.position = Vector2(12, 68)
	_anima_strip.size = Vector2(516, 24)
	_anima_strip.add_theme_constant_override("separation", 6)
	_anima_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_anima_strip)

	# Boss 顶部大血条 & 大号黄色施法条
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(24, 96)
	_boss_box.size = Vector2(492, 68)
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_box)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.text = "铁棘领主 · 莫格"
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_lbl.add_theme_font_size_override("font_size", 16)
	_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.72))
	_boss_box.add_child(_boss_name_lbl)

	_boss_hp_bar = _make_bar(Color(0.84, 0.16, 0.22), Color(0.14, 0.08, 0.10), 18)
	_boss_box.add_child(_boss_hp_bar)

	_boss_cast_bar = _make_bar(Color(1.0, 0.82, 0.14), Color(0.16, 0.12, 0.04), 20)
	_boss_cast_bar.visible = false
	_boss_box.add_child(_boss_cast_bar)

	_boss_cast_lbl = Label.new()
	_boss_cast_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_cast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_cast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_cast_lbl.add_theme_font_size_override("font_size", 13)
	_boss_cast_lbl.add_theme_color_override("font_color", Color(0.12, 0.08, 0.02))
	_boss_cast_bar.add_child(_boss_cast_lbl)

	# ==================== 动态弹出第 5 键：【斩杀】 ====================
	_btn_execute = Button.new()
	_btn_execute.position = Vector2(180, 588)
	_btn_execute.size = Vector2(180, 62)
	_btn_execute.text = "⚔ 斩杀! (20怒)"
	_btn_execute.visible = false
	_btn_execute.focus_mode = Control.FOCUS_NONE
	_btn_execute.add_theme_font_size_override("font_size", 20)
	_btn_execute.add_theme_color_override("font_color", Color(1.0, 0.94, 0.94))
	_apply_btn_style(_btn_execute, Color(0.76, 0.10, 0.18, 0.95), Color(1.0, 0.42, 0.46), 16)
	_btn_execute.pressed.connect(func():
		if arena != null:
			arena.try_execute()
	)
	root.add_child(_btn_execute)

	# ==================== 底部 30% 单手拇指热区 ====================
	var bottom_bg := PanelContainer.new()
	bottom_bg.position = Vector2(0, 668)
	bottom_bg.size = Vector2(540, 292)
	bottom_bg.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.07, 0.11, 0.92), Color(0.28, 0.24, 0.34), 0))
	root.add_child(bottom_bg)

	# 血条 + 战意条
	_hp_bar = _make_bar(Color(0.22, 0.78, 0.38), Color(0.12, 0.14, 0.14), 26)
	_hp_bar.position = Vector2(16, 680)
	_hp_bar.size = Vector2(308, 26)
	root.add_child(_hp_bar)

	_hp_lbl = _make_bar_label(_hp_bar, "1200 / 1200", 14)

	_fury_bar = _make_bar(Color(1.0, 0.64, 0.16), Color(0.16, 0.12, 0.10), 26)
	_fury_bar.position = Vector2(334, 680)
	_fury_bar.size = Vector2(190, 26)
	root.add_child(_fury_bar)

	_fury_lbl = _make_bar_label(_fury_bar, "战意 0%", 13)

	# 怒气条（含 80 过载标线）
	_rage_bar = _make_bar(Color(0.92, 0.32, 0.16), Color(0.16, 0.10, 0.10), 24)
	_rage_bar.position = Vector2(16, 714)
	_rage_bar.size = Vector2(508, 24)
	root.add_child(_rage_bar)

	_rage_lbl = _make_bar_label(_rage_bar, "怒气 40 / 100 (暴击 +6%)", 13)

	var overload_mark := ColorRect.new()
	overload_mark.color = Color(1.0, 0.90, 0.28, 0.95)
	overload_mark.position = Vector2(508 * 0.80, 0)
	overload_mark.size = Vector2(3, 24)
	overload_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rage_bar.add_child(overload_mark)

	# 4 个拇指弧形大技能键
	_btn_charge = _make_skill_btn("冲锋\n+25怒", Color(0.68, 0.30, 0.14), Color(1.0, 0.64, 0.26))
	_btn_charge.pressed.connect(func():
		if arena != null:
			arena.try_charge()
	)
	root.add_child(_btn_charge)

	_btn_bladestorm = _make_skill_btn("大风车\n30怒", Color(0.62, 0.42, 0.10), Color(1.0, 0.82, 0.24))
	_btn_bladestorm.pressed.connect(func():
		if arena != null:
			arena.try_bladestorm()
	)
	root.add_child(_btn_bladestorm)

	_btn_leap = _make_skill_btn("大跳\n点按/拖拽", Color(0.20, 0.46, 0.28), Color(0.42, 0.96, 0.56))
	_btn_leap.gui_input.connect(_on_leap_button_input)
	root.add_child(_btn_leap)

	_btn_reflect = _make_skill_btn("盾反\n弹反", Color(0.16, 0.38, 0.62), Color(0.45, 0.88, 1.0))
	_btn_reflect.pressed.connect(func():
		if arena != null:
			arena.try_reflect()
	)
	root.add_child(_btn_reflect)

	_skill_buttons = [_btn_charge, _btn_bladestorm, _btn_leap, _btn_reflect]
	_layout_skill_arc()

	# 底部操作提示
	var hint := Label.new()
	hint.position = Vector2(12, 926)
	hint.size = Vector2(516, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "按住【大跳】拖拽 0.35s 慢动作精准落点 · 快捷键 1/2/3/4/Space"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.62, 0.62, 0.72))
	root.add_child(hint)

	# ==================== 弹窗层（心能三选一 & 结算） ====================
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.03, 0.02, 0.05, 0.78)
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	_build_anima_modal()
	_build_result_modal()

func _build_anima_modal() -> void:
	_anima_panel = PanelContainer.new()
	_anima_panel.position = Vector2(26, 150)
	_anima_panel.size = Vector2(488, 620)
	_anima_panel.visible = false
	_anima_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.10, 0.15, 0.98), Color(0.95, 0.74, 0.28), 16))
	_modal_backdrop.add_child(_anima_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_anima_panel.add_child(vbox)

	var title := Label.new()
	title.text = "★ 房间清空 · 选择一项心能祝福 ★"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "每个词条都会改变战士技能形态与连招循环"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.76, 0.76, 0.84))
	vbox.add_child(sub)

	_anima_cards_box = VBoxContainer.new()
	_anima_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_anima_cards_box.add_theme_constant_override("separation", 14)
	vbox.add_child(_anima_cards_box)

func _build_result_modal() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.position = Vector2(40, 230)
	_result_panel.size = Vector2(460, 440)
	_result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.10, 0.15, 0.98), Color(0.95, 0.74, 0.28), 16))
	_modal_backdrop.add_child(_result_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	_result_panel.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_result_title)

	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_stats.add_theme_font_size_override("font_size", 16)
	_result_stats.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94))
	vbox.add_child(_result_stats)

	_result_primary_btn = Button.new()
	_result_primary_btn.custom_minimum_size = Vector2(0, 58)
	_result_primary_btn.focus_mode = Control.FOCUS_NONE
	_result_primary_btn.add_theme_font_size_override("font_size", 20)
	_apply_btn_style(_result_primary_btn, Color(0.76, 0.36, 0.12), Color(1.0, 0.80, 0.30), 12)
	_result_primary_btn.pressed.connect(func():
		hide_modals()
		restart_requested.emit(_pending_next_key)
	)
	vbox.add_child(_result_primary_btn)

	_result_secondary_btn = Button.new()
	_result_secondary_btn.custom_minimum_size = Vector2(0, 46)
	_result_secondary_btn.focus_mode = Control.FOCUS_NONE
	_result_secondary_btn.add_theme_font_size_override("font_size", 16)
	_apply_btn_style(_result_secondary_btn, Color(0.22, 0.22, 0.28), Color(0.55, 0.55, 0.68), 10)
	_result_secondary_btn.pressed.connect(func():
		hide_modals()
		restart_requested.emit(_pending_retry_key)
	)
	vbox.add_child(_result_secondary_btn)

func _layout_skill_arc() -> void:
	# 适配单手大拇指扫动的微弧形排布，支持一键左右手镜像
	var xs := [18.0, 146.0, 274.0, 402.0]
	var ys := [792.0, 766.0, 766.0, 792.0]
	var order: Array[Button] = [_btn_charge, _btn_bladestorm, _btn_leap, _btn_reflect]
	if left_handed:
		order.reverse()
	for i in range(4):
		order[i].position = Vector2(xs[i], ys[i])
		order[i].size = Vector2(118, 118)

func _toggle_hand_mode() -> void:
	left_handed = not left_handed
	_btn_hand.text = "左手" if left_handed else "右手"
	_layout_skill_arc()

func _toggle_mute() -> void:
	SfxManager.muted = not SfxManager.muted
	_btn_mute.text = "静音" if SfxManager.muted else "音效"

# ======================== 大跳点按 / 长按拖拽慢动作 ========================

func _on_leap_button_input(event: InputEvent) -> void:
	if arena == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if arena.can_use_leap():
				_leap_pointer_down = true
				_leap_drag_active = false
				_leap_press_pos = mb.global_position
				_leap_press_elapsed = 0.0
		else:
			if _leap_pointer_down:
				_finish_leap_pointer()
	elif event is InputEventMouseMotion and _leap_pointer_down:
		var mm := event as InputEventMouseMotion
		var delta := mm.global_position - _leap_press_pos
		if not _leap_drag_active and delta.length() >= 16.0:
			_leap_drag_active = true
			arena.begin_leap_aim()
		if _leap_drag_active:
			arena.update_leap_aim_offset(delta)

func _finish_leap_pointer() -> void:
	_leap_pointer_down = false
	var was_drag := _leap_drag_active
	_leap_drag_active = false
	if arena != null:
		arena.commit_leap(was_drag)

func _input(event: InputEvent) -> void:
	if _leap_pointer_down and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_finish_leap_pointer()

# ======================== 弹窗展示 ========================

func show_anima_choices(options: Array) -> void:
	_modal_backdrop.visible = true
	_anima_panel.visible = true
	_result_panel.visible = false

	for child in _anima_cards_box.get_children():
		child.queue_free()

	for opt in options:
		var arch_id: String = opt["archetype"]
		var meta: Dictionary = GameData.ARCHETYPE_META.get(arch_id, {"label": "战士", "color": Color.WHITE})
		var accent: Color = meta["color"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 146)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "【%s】  %s\n\n%s" % [meta["label"], opt["name"], opt["desc"]]
		btn.add_theme_font_size_override("font_size", 17)
		btn.add_theme_color_override("font_color", Color(0.96, 0.95, 0.94))
		_apply_btn_style(btn, Color(0.16, 0.14, 0.21), accent, 14)

		var chosen_id: String = opt["id"]
		btn.pressed.connect(func():
			hide_modals()
			anima_picked.emit(chosen_id)
		)
		_anima_cards_box.add_child(btn)

func show_victory(summary: Dictionary) -> void:
	_modal_backdrop.visible = true
	_anima_panel.visible = false
	_result_panel.visible = true

	var key_lv: int = summary["key_level"]
	var up: int = summary["upgrade"]
	var next_k: int = summary["next_key"]
	_pending_next_key = next_k
	_pending_retry_key = key_lv

	_result_title.text = "★ M+%d 通关！钥匙 +%d ★" % [key_lv, up]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	_result_stats.text = (
		"通关耗时：%s\n" +
		"奖励宝箱：%d 个（下层 M+%d · %s）\n\n" +
		"击杀总数：%d\n" +
		"冲锋完美打断：%d 次\n" +
		"精准盾反：%d 次\n" +
		"连环斩杀：%d 次"
	) % [
		_format_time(float(summary["elapsed"])),
		up,
		next_k,
		GameData.get_affix_for_key(next_k)["name"],
		int(summary["kills"]),
		int(summary["interrupts"]),
		int(summary["perfect_reflects"]),
		int(summary["executes"]),
	]
	_result_primary_btn.text = "挑战 M+%d 钥匙" % next_k
	_result_secondary_btn.text = "重打 M+%d" % key_lv
	_result_secondary_btn.visible = true

func show_defeat(summary: Dictionary) -> void:
	_modal_backdrop.visible = true
	_anima_panel.visible = false
	_result_panel.visible = true

	var key_lv: int = summary["key_level"]
	_pending_next_key = key_lv
	_pending_retry_key = 1

	_result_title.text = "战死于 M+%d · 房 %d" % [key_lv, int(summary["room"])]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.32, 0.34))
	_result_stats.text = (
		"坚持时间：%s\n\n" +
		"击杀总数：%d\n" +
		"冲锋完美打断：%d 次\n" +
		"精准盾反：%d 次\n" +
		"连环斩杀：%d 次"
	) % [
		_format_time(float(summary["elapsed"])),
		int(summary["kills"]),
		int(summary["interrupts"]),
		int(summary["perfect_reflects"]),
		int(summary["executes"]),
	]
	_result_primary_btn.text = "再战 M+%d" % key_lv
	_result_secondary_btn.text = "回到 M+1 练手感"
	_result_secondary_btn.visible = key_lv > 1

func hide_modals() -> void:
	_modal_backdrop.visible = false
	_anima_panel.visible = false
	_result_panel.visible = false

# ======================== 每帧刷新 HUD ========================

func _process(delta: float) -> void:
	if arena == null:
		return
	_pulse_t += delta * 7.0

	# 长按大跳 0.14s 自动进入慢动作瞄准
	if _leap_pointer_down and not _leap_drag_active:
		_leap_press_elapsed += delta
		if _leap_press_elapsed >= 0.14 and arena.can_use_leap():
			_leap_drag_active = true
			arena.begin_leap_aim()

	var w := arena.warrior

	# 顶部信息
	_lbl_key.text = "M+%d · %s" % [arena.key_level, arena.current_affix.get("name", "常规")]
	_lbl_key.add_theme_color_override("font_color", arena.current_affix.get("color", Color.WHITE))
	_lbl_room.text = "Boss 房 (4/4)" if arena.current_room == 4 else "房间 %d / 4" % arena.current_room

	_lbl_timer.text = _format_time(arena.run_elapsed)
	if arena.run_elapsed <= 150.0:
		_lbl_timer.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
	elif arena.run_elapsed <= 210.0:
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	else:
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))

	# 已选心能徽章同步
	if _anima_strip.get_child_count() != w.anima_ids.size():
		_refresh_anima_strip(w.anima_ids)

	# Boss 条
	var boss := arena.get_active_boss()
	if boss != null:
		_boss_box.visible = true
		_boss_name_lbl.text = "%s  (%d%%)" % [boss.display_name, int(round(boss.hp_ratio() * 100.0))]
		_boss_hp_bar.value = boss.hp_ratio() * 100.0
		if boss.is_casting:
			_boss_cast_bar.visible = true
			_boss_cast_bar.value = clampf(boss.cast_elapsed / boss.cast_duration, 0.0, 1.0) * 100.0
			var tip := "【冲锋打断!】" if boss.cast_kind != "boss_fireball" else "【盾反 / 打断!】"
			_boss_cast_lbl.text = "%s  %s" % [boss.cast_name, tip]
		else:
			_boss_cast_bar.visible = false
	else:
		_boss_box.visible = false

	# 血条 / 护盾
	_hp_bar.value = (w.hp / w.max_hp) * 100.0
	if w.shield_hp > 1.0:
		_hp_lbl.text = "%d (+%d) / %d" % [int(round(w.hp)), int(round(w.shield_hp)), int(round(w.max_hp))]
	else:
		_hp_lbl.text = "%d / %d" % [int(round(w.hp)), int(round(w.max_hp))]

	# 战意 / 天神下凡
	if w.is_avatar_active():
		_fury_bar.value = (w.avatar_timer / GameData.AVATAR_DURATION) * 100.0
		_fury_lbl.text = "★ 天神 %.1fs" % w.avatar_timer
	else:
		_fury_bar.value = w.fury
		_fury_lbl.text = "战意 %d%%" % int(round(w.fury))

	# 怒气条
	_rage_bar.value = w.rage
	var crit_pct := int(round(w.get_crit_chance() * 100.0))
	if w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		_rage_lbl.text = "怒气 %d/100 · ★过载就绪 (暴击 %d%%)" % [int(round(w.rage)), crit_pct]
	else:
		_rage_lbl.text = "怒气 %d/100 (暴击 %d%%)" % [int(round(w.rage)), crit_pct]

	# 动态弹出第 5 键：【斩杀】
	var exec_target := arena.find_execute_target()
	if exec_target != null and arena.phase == CombatArena.RunPhase.FIGHTING:
		_btn_execute.visible = true
		var pulse := 1.0 + sin(_pulse_t * 2.0) * 0.05
		_btn_execute.scale = Vector2(pulse, pulse)
		_btn_execute.pivot_offset = _btn_execute.size * 0.5
		if w.free_execute_timer > 0.0:
			_btn_execute.text = "⚔ 免费斩杀!"
		elif w.execute_chain_window > 0.0:
			_btn_execute.text = "⚔ 连环斩杀!"
		else:
			_btn_execute.text = "⚔ 斩杀! (20怒)"
		_btn_execute.disabled = not arena.can_use_execute()
	else:
		_btn_execute.visible = false

	# 4 个技能键文本与高亮
	_update_skill_button(_btn_charge, "冲锋", "+25怒/打断", w.charge_cd, false, _has_casting_enemy())
	var bs_overload := w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD and w.bladestorm_cd <= 0.0
	_update_skill_button(_btn_bladestorm, "大风车", "★过载!" if bs_overload else "耗30怒", w.bladestorm_cd, w.rage < GameData.BLADESTORM_RAGE_COST, bs_overload)
	_update_skill_button(_btn_leap, "大跳", "慢动作瞄准" if arena.is_aiming_leap else "点按/拖拽", w.leap_cd, false, _has_telegraph_enemy())
	_update_skill_button(_btn_reflect, "盾反", "精准弹反" if w.is_perfect_reflect() else "0.5s弹反", w.reflect_cd, false, _has_incoming_enemy_spell())

func _update_skill_button(btn: Button, title: String, sub: String, cd: float, lacking_resource: bool, highlight: bool) -> void:
	if cd > 0.0:
		btn.text = "%s\n%.1fs" % [title, cd]
		btn.modulate = Color(0.55, 0.55, 0.62, 0.90)
	elif lacking_resource:
		btn.text = "%s\n%s" % [title, sub]
		btn.modulate = Color(0.68, 0.55, 0.55, 0.92)
	elif highlight:
		btn.text = "★%s★\n%s" % [title, sub]
		var glow := 1.0 + sin(_pulse_t * 2.2) * 0.08
		btn.modulate = Color(glow, glow, 0.95, 1.0)
	else:
		btn.text = "%s\n%s" % [title, sub]
		btn.modulate = Color.WHITE

func _has_casting_enemy() -> bool:
	for e in arena.enemies:
		if e.is_alive() and e.is_casting and e.cast_interruptible:
			return true
	return false

func _has_telegraph_enemy() -> bool:
	for e in arena.enemies:
		if e.is_alive() and e.is_telegraphing:
			return true
	return false

func _has_incoming_enemy_spell() -> bool:
	for p in arena.projectiles:
		if p.team == ProjectileEntity.OwnerTeam.ENEMY:
			return true
	return false

func _refresh_anima_strip(ids: Array[String]) -> void:
	for c in _anima_strip.get_children():
		c.queue_free()
	for id in ids:
		var info := GameData.get_anima_by_id(id)
		if info.is_empty():
			continue
		var meta: Dictionary = GameData.ARCHETYPE_META.get(info["archetype"], {"color": Color.WHITE})
		var pill := Label.new()
		pill.text = " %s " % info["name"]
		pill.add_theme_font_size_override("font_size", 12)
		pill.add_theme_color_override("font_color", meta["color"])
		_anima_strip.add_child(pill)

# ======================== UI 样式辅助 ========================

func _make_small_icon_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(54, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	_apply_btn_style(b, Color(0.18, 0.17, 0.24), Color(0.45, 0.42, 0.56), 8)
	return b

func _make_skill_btn(txt: String, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color(0.98, 0.96, 0.94))
	_apply_btn_style(b, bg, border, 28)
	return b

func _make_bar(fill_col: Color, bg_col: Color, h: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, h)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.corner_radius_top_left = 6
	bg.corner_radius_top_right = 6
	bg.corner_radius_bottom_left = 6
	bg.corner_radius_bottom_right = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	return bar

func _make_bar_label(parent: Control, txt: String, font_sz: int) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.text = txt
	l.add_theme_font_size_override("font_size", font_sz)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _make_box_style(bg_col: Color, border_col: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = border_col
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _apply_btn_style(btn: Button, bg: Color, border: Color, radius: int) -> void:
	var normal := _make_box_style(bg, border, radius)
	var hover := _make_box_style(bg.lightened(0.12), border.lightened(0.15), radius)
	var pressed := _make_box_style(bg.darkened(0.16), border, radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", _make_box_style(bg.darkened(0.4), border.darkened(0.4), radius))

func _format_time(sec: float) -> String:
	var total := int(sec)
	return "%02d:%02d" % [total / 60, total % 60]
