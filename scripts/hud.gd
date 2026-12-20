class_name CombatHud
extends CanvasLayer

## 9:16 竖屏单手拇指热区 HUD：v0.2 拖拽取消/轻引导 + v0.3 三系/传奇 + v0.4 战士天赋树(12节点/洗点/勇气存档)

signal anima_picked(anima_id: String)
signal restart_requested(next_key: int)

var arena: CombatArena = null
var left_handed: bool = false

# 顶部控件
var _lbl_key: Label
var _lbl_room: Label
var _lbl_timer: Label
var _btn_armory: Button
var _btn_hand: Button
var _btn_mute: Button
var _btn_restart: Button
var _lbl_loadout: Label
var _anima_strip: HBoxContainer

# 非阻挡轻量引导浮条
var _tip_panel: PanelContainer
var _tip_label: Label
var _tip_timer: float = 0.0

# v0.5 右上角连击与战斗评价角标 (D -> SS)
var _combo_panel: PanelContainer
var _combo_grade_lbl: Label
var _combo_count_lbl: Label
var _combo_bar: ProgressBar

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
var _btn_charge: Button
var _btn_bladestorm: Button
var _btn_leap: Button
var _btn_reflect: Button

# 拖拽大跳状态（含拖回取消区）
var _leap_pointer_down: bool = false
var _leap_drag_active: bool = false
var _leap_moved_far: bool = false
var _leap_in_cancel: bool = false
var _leap_press_pos: Vector2 = Vector2.ZERO
var _leap_press_elapsed: float = 0.0

# 弹窗层：心能 3 选 1 / 双页签战备库(专精传奇 + 战士天赋树) / 结算
var _modal_backdrop: ColorRect
var _anima_panel: PanelContainer
var _anima_cards_box: VBoxContainer

var _armory_panel: PanelContainer
var _armory_tab: String = "loadout" # "loadout" | "talents"
var _btn_tab_loadout: Button
var _btn_tab_talents: Button
var _armory_loadout_scroll: ScrollContainer
var _armory_talent_scroll: ScrollContainer
var _armory_spec_desc: Label
var _armory_spec_btns: Dictionary = {}
var _armory_weapons_box: VBoxContainer
var _armory_trinkets_box: VBoxContainer
var _talent_header_lbl: Label
var _talent_list_box: VBoxContainer

var _result_panel: PanelContainer
var _result_title: Label
var _result_stats: Label
var _result_primary_btn: Button
var _result_armory_btn: Button
var _result_secondary_btn: Button
var _pending_next_key: int = 1
var _pending_retry_key: int = 1
var _reopen_result_after_armory: bool = false

var _pulse_t: float = 0.0

func setup(p_arena: CombatArena) -> void:
	arena = p_arena
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# ==================== 顶部信息栏 ====================
	var top_bg := PanelContainer.new()
	top_bg.position = Vector2(10, 12)
	top_bg.size = Vector2(520, 56)
	top_bg.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.09, 0.13, 0.90), Color(0.32, 0.27, 0.36), 10))
	root.add_child(top_bg)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 5)
	top_bg.add_child(top_hbox)

	var left_meta := VBoxContainer.new()
	left_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hbox.add_child(left_meta)

	_lbl_key = Label.new()
	_lbl_key.text = "M+1 · 常规"
	_lbl_key.add_theme_font_size_override("font_size", 15)
	_lbl_key.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	left_meta.add_child(_lbl_key)

	_lbl_room = Label.new()
	_lbl_room.text = "房间 1 / 4"
	_lbl_room.add_theme_font_size_override("font_size", 12)
	_lbl_room.add_theme_color_override("font_color", Color(0.78, 0.78, 0.86))
	left_meta.add_child(_lbl_room)

	_lbl_timer = Label.new()
	_lbl_timer.text = "00:00"
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_timer.custom_minimum_size = Vector2(74, 38)
	_lbl_timer.add_theme_font_size_override("font_size", 20)
	_lbl_timer.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
	top_hbox.add_child(_lbl_timer)

	_btn_armory = _make_small_icon_btn("战备", Color(0.38, 0.24, 0.14), Color(0.98, 0.74, 0.26))
	_btn_armory.custom_minimum_size = Vector2(54, 36)
	_btn_armory.pressed.connect(func(): open_armory(false, "loadout"))
	top_hbox.add_child(_btn_armory)

	_btn_hand = _make_small_icon_btn("右手")
	_btn_hand.pressed.connect(_toggle_hand_mode)
	top_hbox.add_child(_btn_hand)

	_btn_mute = _make_small_icon_btn("全开")
	_btn_mute.pressed.connect(_toggle_mute)
	top_hbox.add_child(_btn_mute)

	_btn_restart = _make_small_icon_btn("重开")
	_btn_restart.pressed.connect(func():
		hide_modals()
		restart_requested.emit(arena.key_level if arena != null else 1)
	)
	top_hbox.add_child(_btn_restart)

	_lbl_loadout = Label.new()
	_lbl_loadout.position = Vector2(14, 72)
	_lbl_loadout.size = Vector2(512, 20)
	_lbl_loadout.text = "武器战 · 风剑 + 蛋盾徽记"
	_lbl_loadout.add_theme_font_size_override("font_size", 12)
	_lbl_loadout.add_theme_color_override("font_color", Color(0.84, 0.82, 0.92))
	_lbl_loadout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_lbl_loadout)

	_anima_strip = HBoxContainer.new()
	_anima_strip.position = Vector2(12, 92)
	_anima_strip.size = Vector2(516, 22)
	_anima_strip.add_theme_constant_override("separation", 6)
	_anima_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_anima_strip)

	# Boss 顶部大血条 & 大号黄色施法条
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(24, 114)
	_boss_box.size = Vector2(492, 66)
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_boss_box)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.text = "铁棘领主 · 莫格"
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_lbl.add_theme_font_size_override("font_size", 15)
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

	# 非阻挡轻量引导提示条
	_tip_panel = PanelContainer.new()
	_tip_panel.position = Vector2(24, 184)
	_tip_panel.size = Vector2(492, 38)
	_tip_panel.visible = false
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.12, 0.18, 0.90), Color(1.0, 0.82, 0.28), 10))
	root.add_child(_tip_panel)

	_tip_label = Label.new()
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tip_label.add_theme_font_size_override("font_size", 14)
	_tip_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65))
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_child(_tip_label)

	# v0.5 右侧连击与战斗评价角标 (非阻挡)
	_combo_panel = PanelContainer.new()
	_combo_panel.position = Vector2(372, 228)
	_combo_panel.size = Vector2(156, 72)
	_combo_panel.visible = false
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.09, 0.08, 0.13, 0.84), Color(1.0, 0.78, 0.24), 10))
	root.add_child(_combo_panel)

	var combo_v := VBoxContainer.new()
	combo_v.add_theme_constant_override("separation", 2)
	combo_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_child(combo_v)

	_combo_grade_lbl = Label.new()
	_combo_grade_lbl.text = "S · 嗜血狂战"
	_combo_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_grade_lbl.add_theme_font_size_override("font_size", 15)
	_combo_grade_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_v.add_child(_combo_grade_lbl)

	_combo_count_lbl = Label.new()
	_combo_count_lbl.text = "12 连击"
	_combo_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_count_lbl.add_theme_font_size_override("font_size", 13)
	_combo_count_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98))
	_combo_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_v.add_child(_combo_count_lbl)

	_combo_bar = _make_bar(Color(1.0, 0.78, 0.22), Color(0.14, 0.12, 0.18), 6)
	combo_v.add_child(_combo_bar)

	# ==================== 动态弹出第 5 键：【斩杀】 ====================
	_btn_execute = Button.new()
	_btn_execute.position = Vector2(180, 586)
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
	bottom_bg.position = Vector2(0, 666)
	bottom_bg.size = Vector2(540, 294)
	bottom_bg.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.07, 0.11, 0.92), Color(0.28, 0.24, 0.34), 0))
	root.add_child(bottom_bg)

	_hp_bar = _make_bar(Color(0.22, 0.78, 0.38), Color(0.12, 0.14, 0.14), 26)
	_hp_bar.position = Vector2(16, 678)
	_hp_bar.size = Vector2(308, 26)
	root.add_child(_hp_bar)
	_hp_lbl = _make_bar_label(_hp_bar, "1200 / 1200", 14)

	_fury_bar = _make_bar(Color(1.0, 0.64, 0.16), Color(0.16, 0.12, 0.10), 26)
	_fury_bar.position = Vector2(334, 678)
	_fury_bar.size = Vector2(190, 26)
	root.add_child(_fury_bar)
	_fury_lbl = _make_bar_label(_fury_bar, "战意 0%", 13)

	_rage_bar = _make_bar(Color(0.92, 0.32, 0.16), Color(0.16, 0.10, 0.10), 24)
	_rage_bar.position = Vector2(16, 712)
	_rage_bar.size = Vector2(508, 24)
	root.add_child(_rage_bar)
	_rage_lbl = _make_bar_label(_rage_bar, "怒气 40 / 100 (暴击 +6%)", 13)

	var overload_mark := ColorRect.new()
	overload_mark.color = Color(1.0, 0.90, 0.28, 0.95)
	overload_mark.position = Vector2(508 * 0.80, 0)
	overload_mark.size = Vector2(3, 24)
	overload_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rage_bar.add_child(overload_mark)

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

	_layout_skill_arc()

	var hint := Label.new()
	hint.position = Vector2(12, 922)
	hint.size = Vector2(516, 24)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "按住【大跳】拖拽慢动作选点 · 拖回原位取消 · 快捷键 1/2/3/4/Space/Tab"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.62, 0.62, 0.72))
	root.add_child(hint)

	# ==================== 弹窗层 ====================
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.03, 0.02, 0.05, 0.80)
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	_build_anima_modal()
	_build_armory_modal()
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

func _build_armory_modal() -> void:
	_armory_panel = PanelContainer.new()
	_armory_panel.position = Vector2(16, 48)
	_armory_panel.size = Vector2(508, 864)
	_armory_panel.visible = false
	_armory_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.09, 0.14, 0.98), Color(0.96, 0.74, 0.28), 16))
	_modal_backdrop.add_child(_armory_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_armory_panel.add_child(vbox)

	var title := Label.new()
	title.text = "⚔ 战士战备库 · 专精 / 传奇 / 天赋树"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	vbox.add_child(title)

	# 顶部双页签
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	vbox.add_child(tab_row)

	_btn_tab_loadout = Button.new()
	_btn_tab_loadout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_loadout.custom_minimum_size = Vector2(0, 42)
	_btn_tab_loadout.focus_mode = Control.FOCUS_NONE
	_btn_tab_loadout.text = "专精 & 传奇装备"
	_btn_tab_loadout.add_theme_font_size_override("font_size", 15)
	_btn_tab_loadout.pressed.connect(func():
		_armory_tab = "loadout"
		_refresh_armory_ui()
	)
	tab_row.add_child(_btn_tab_loadout)

	_btn_tab_talents = Button.new()
	_btn_tab_talents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_talents.custom_minimum_size = Vector2(0, 42)
	_btn_tab_talents.focus_mode = Control.FOCUS_NONE
	_btn_tab_talents.text = "战士天赋树"
	_btn_tab_talents.add_theme_font_size_override("font_size", 15)
	_btn_tab_talents.pressed.connect(func():
		_armory_tab = "talents"
		_refresh_armory_ui()
	)
	tab_row.add_child(_btn_tab_talents)

	# --- 页签 1：专精 & 传奇装备 ---
	_armory_loadout_scroll = ScrollContainer.new()
	_armory_loadout_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_loadout_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_armory_loadout_scroll)

	var loadout_box := VBoxContainer.new()
	loadout_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loadout_box.add_theme_constant_override("separation", 9)
	_armory_loadout_scroll.add_child(loadout_box)

	var spec_header := Label.new()
	spec_header.text = "一、选择战士专精（随时切换、立即生效）"
	spec_header.add_theme_font_size_override("font_size", 14)
	spec_header.add_theme_color_override("font_color", Color(0.84, 0.84, 0.92))
	loadout_box.add_child(spec_header)

	var spec_row := HBoxContainer.new()
	spec_row.add_theme_constant_override("separation", 8)
	loadout_box.add_child(spec_row)

	for s in GameData.SPECS:
		var sid: String = s["id"]
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 56)
		sb.focus_mode = Control.FOCUS_NONE
		sb.text = "%s\n(%s)" % [s["name"], s["weapon_tag"]]
		sb.add_theme_font_size_override("font_size", 15)
		sb.pressed.connect(func():
			GameData.selected_spec_id = sid
			GameData.save_progress()
			_refresh_armory_ui()
		)
		spec_row.add_child(sb)
		_armory_spec_btns[sid] = sb

	_armory_spec_desc = Label.new()
	_armory_spec_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_armory_spec_desc.add_theme_font_size_override("font_size", 13)
	_armory_spec_desc.add_theme_color_override("font_color", Color(1.0, 0.90, 0.58))
	loadout_box.add_child(_armory_spec_desc)

	var w_header := Label.new()
	w_header.text = "二、传奇武器槽（击败守关 Boss 解锁更多）"
	w_header.add_theme_font_size_override("font_size", 14)
	w_header.add_theme_color_override("font_color", Color(0.84, 0.84, 0.92))
	loadout_box.add_child(w_header)

	_armory_weapons_box = VBoxContainer.new()
	_armory_weapons_box.add_theme_constant_override("separation", 7)
	loadout_box.add_child(_armory_weapons_box)

	var t_header := Label.new()
	t_header.text = "三、传奇饰品槽"
	t_header.add_theme_font_size_override("font_size", 14)
	t_header.add_theme_color_override("font_color", Color(0.84, 0.84, 0.92))
	loadout_box.add_child(t_header)

	_armory_trinkets_box = VBoxContainer.new()
	_armory_trinkets_box.add_theme_constant_override("separation", 7)
	loadout_box.add_child(_armory_trinkets_box)

	# --- 页签 2：战士天赋树（12 节点 + 免费洗点） ---
	_armory_talent_scroll = ScrollContainer.new()
	_armory_talent_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_talent_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_armory_talent_scroll.visible = false
	vbox.add_child(_armory_talent_scroll)

	var talent_root := VBoxContainer.new()
	talent_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	talent_root.add_theme_constant_override("separation", 8)
	_armory_talent_scroll.add_child(talent_root)

	var talent_top := HBoxContainer.new()
	talent_top.add_theme_constant_override("separation", 8)
	talent_root.add_child(talent_top)

	_talent_header_lbl = Label.new()
	_talent_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_header_lbl.add_theme_font_size_override("font_size", 14)
	_talent_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	talent_top.add_child(_talent_header_lbl)

	var refund_btn := Button.new()
	refund_btn.text = "免费洗点"
	refund_btn.custom_minimum_size = Vector2(92, 34)
	refund_btn.focus_mode = Control.FOCUS_NONE
	refund_btn.add_theme_font_size_override("font_size", 13)
	_apply_btn_style(refund_btn, Color(0.24, 0.18, 0.30), Color(0.72, 0.56, 0.90), 8)
	refund_btn.pressed.connect(func():
		GameData.refund_all_talents()
		SfxManager.play("anima", 0.06, -1.0)
		_refresh_armory_ui()
	)
	talent_top.add_child(refund_btn)

	_talent_list_box = VBoxContainer.new()
	_talent_list_box.add_theme_constant_override("separation", 7)
	talent_root.add_child(_talent_list_box)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 50)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.text = "确认生效 · 返回战斗"
	close_btn.add_theme_font_size_override("font_size", 18)
	_apply_btn_style(close_btn, Color(0.72, 0.34, 0.12), Color(1.0, 0.80, 0.30), 12)
	close_btn.pressed.connect(_close_armory)
	vbox.add_child(close_btn)

func _build_result_modal() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.position = Vector2(32, 175)
	_result_panel.size = Vector2(476, 560)
	_result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.10, 0.15, 0.98), Color(0.95, 0.74, 0.28), 16))
	_modal_backdrop.add_child(_result_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_result_panel.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(_result_title)

	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_stats.add_theme_font_size_override("font_size", 15)
	_result_stats.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94))
	vbox.add_child(_result_stats)

	_result_primary_btn = Button.new()
	_result_primary_btn.custom_minimum_size = Vector2(0, 54)
	_result_primary_btn.focus_mode = Control.FOCUS_NONE
	_result_primary_btn.add_theme_font_size_override("font_size", 19)
	_apply_btn_style(_result_primary_btn, Color(0.76, 0.36, 0.12), Color(1.0, 0.80, 0.30), 12)
	_result_primary_btn.pressed.connect(func():
		hide_modals()
		restart_requested.emit(_pending_next_key)
	)
	vbox.add_child(_result_primary_btn)

	_result_armory_btn = Button.new()
	_result_armory_btn.custom_minimum_size = Vector2(0, 46)
	_result_armory_btn.focus_mode = Control.FOCUS_NONE
	_result_armory_btn.text = "⚔ 战备库 & 天赋树（点天赋 / 换传奇）"
	_result_armory_btn.add_theme_font_size_override("font_size", 16)
	_apply_btn_style(_result_armory_btn, Color(0.28, 0.20, 0.42), Color(0.78, 0.54, 1.0), 10)
	_result_armory_btn.pressed.connect(func(): open_armory(true, "talents"))
	vbox.add_child(_result_armory_btn)

	_result_secondary_btn = Button.new()
	_result_secondary_btn.custom_minimum_size = Vector2(0, 44)
	_result_secondary_btn.focus_mode = Control.FOCUS_NONE
	_result_secondary_btn.add_theme_font_size_override("font_size", 15)
	_apply_btn_style(_result_secondary_btn, Color(0.22, 0.22, 0.28), Color(0.55, 0.55, 0.68), 10)
	_result_secondary_btn.pressed.connect(func():
		hide_modals()
		restart_requested.emit(_pending_retry_key)
	)
	vbox.add_child(_result_secondary_btn)

func open_armory(from_result: bool = false, default_tab: String = "loadout") -> void:
	if arena == null:
		return
	if arena.phase == CombatArena.RunPhase.ANIMA_SELECT:
		return
	_reopen_result_after_armory = from_result
	_armory_tab = default_tab
	if not from_result:
		arena.open_armory_pause()
	_modal_backdrop.visible = true
	_anima_panel.visible = false
	_result_panel.visible = false
	_armory_panel.visible = true
	_refresh_armory_ui()

func _close_armory() -> void:
	_armory_panel.visible = false
	if arena != null:
		arena.close_armory_pause()
	if _reopen_result_after_armory:
		_reopen_result_after_armory = false
		_result_panel.visible = true
	else:
		_modal_backdrop.visible = false

func _refresh_armory_ui() -> void:
	var is_loadout := (_armory_tab == "loadout")
	_armory_loadout_scroll.visible = is_loadout
	_armory_talent_scroll.visible = not is_loadout

	_btn_tab_talents.text = "战士天赋树 (勇气 %d)" % GameData.valor_points
	_apply_btn_style(_btn_tab_loadout, Color(0.45, 0.28, 0.14) if is_loadout else Color(0.16, 0.15, 0.22), Color(1.0, 0.80, 0.30) if is_loadout else Color(0.35, 0.34, 0.44), 10)
	_apply_btn_style(_btn_tab_talents, Color(0.45, 0.28, 0.14) if not is_loadout else Color(0.16, 0.15, 0.22), Color(1.0, 0.80, 0.30) if not is_loadout else Color(0.35, 0.34, 0.44), 10)

	if is_loadout:
		var cur_spec := GameData.get_spec_by_id(GameData.selected_spec_id)
		_armory_spec_desc.text = "当前专精被动：%s" % str(cur_spec.get("summary", ""))
		for s in GameData.SPECS:
			var sid: String = s["id"]
			var btn: Button = _armory_spec_btns[sid]
			var selected := (sid == GameData.selected_spec_id)
			var col: Color = s["color"]
			_apply_btn_style(btn, col.darkened(0.55) if selected else Color(0.16, 0.15, 0.22), col if selected else Color(0.36, 0.34, 0.44), 10)
		_rebuild_legendary_slot_list(_armory_weapons_box, "weapon", GameData.equipped_weapon_id)
		_rebuild_legendary_slot_list(_armory_trinkets_box, "trinket", GameData.equipped_trinket_id)
	else:
		_rebuild_talent_tree_ui()

func _rebuild_talent_tree_ui() -> void:
	var best_txt := ("M+%d" % GameData.highest_key_cleared) if GameData.highest_key_cleared > 0 else "未通关"
	_talent_header_lbl.text = "勇气点数：%d  |  最高记录：%s" % [GameData.valor_points, best_txt]

	for c in _talent_list_box.get_children():
		c.queue_free()

	for tree_id in ["arms", "fury", "prot"]:
		var meta: Dictionary = GameData.TALENT_TREES[tree_id]
		var col: Color = meta["color"]
		var hdr := Label.new()
		hdr.text = "—— %s ——" % str(meta["label"])
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 14)
		hdr.add_theme_color_override("font_color", col)
		_talent_list_box.add_child(hdr)

		for t in GameData.TALENTS:
			if t["tree"] != tree_id:
				continue
			var tid: String = t["id"]
			var rank := GameData.get_talent_rank(tid)
			var max_r: int = t["max_rank"]
			var cost := GameData.get_talent_next_cost(tid)
			var maxed := (rank >= max_r)
			var can_buy := (not maxed and cost > 0 and GameData.valor_points >= cost)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(0, 68)
			btn.focus_mode = Control.FOCUS_NONE
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 13)
			var cost_tag := "【已满级】" if maxed else ("【点击升级 · %d勇气】" % cost)
			btn.text = "%s (%d/%d)   %s\n%s" % [t["name"], rank, max_r, cost_tag, t["desc"]]
			btn.disabled = maxed or not can_buy
			if maxed:
				btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
				_apply_btn_style(btn, col.darkened(0.68), col, 10)
			elif can_buy:
				btn.add_theme_color_override("font_color", Color(0.98, 0.97, 0.95))
				_apply_btn_style(btn, Color(0.18, 0.17, 0.24), col, 10)
			else:
				btn.add_theme_color_override("font_color", Color(0.65, 0.65, 0.72))
				_apply_btn_style(btn, Color(0.12, 0.11, 0.16), Color(0.28, 0.27, 0.34), 10)
			btn.pressed.connect(func():
				if GameData.try_upgrade_talent(tid):
					SfxManager.play("anima", 0.04, 1.0)
					_refresh_armory_ui()
			)
			_talent_list_box.add_child(btn)

func _rebuild_legendary_slot_list(container: VBoxContainer, slot_name: String, equipped_id: String) -> void:
	for c in container.get_children():
		c.queue_free()
	for item in GameData.get_legendaries_by_slot(slot_name):
		var lid: String = item["id"]
		var unlocked := GameData.unlocked_legendaries.has(lid)
		var equipped := (lid == equipped_id)
		var col: Color = item["color"]

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 74)
		btn.focus_mode = Control.FOCUS_NONE
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		if unlocked:
			var tag := "【已装备】" if equipped else "【点击装备】"
			btn.text = "%s %s\n%s" % [tag, item["name"], item["desc"]]
			btn.add_theme_color_override("font_color", Color(0.98, 0.96, 0.94))
			_apply_btn_style(btn, col.darkened(0.68) if equipped else Color(0.15, 0.14, 0.20), col if equipped else Color(0.38, 0.36, 0.48), 10)
			btn.pressed.connect(func():
				if slot_name == "weapon":
					GameData.equipped_weapon_id = lid
				else:
					GameData.equipped_trinket_id = lid
				GameData.save_progress()
				_refresh_armory_ui()
			)
		else:
			btn.text = "【未解锁 · 击败 Boss 掉落】 %s\n%s" % [item["name"], item["desc"]]
			btn.disabled = true
			btn.add_theme_color_override("font_color", Color(0.60, 0.60, 0.68))
			_apply_btn_style(btn, Color(0.11, 0.10, 0.14), Color(0.26, 0.25, 0.32), 10)
		container.add_child(btn)

func show_tip(message: String) -> void:
	_tip_label.text = message
	_tip_panel.visible = true
	_tip_timer = 3.2

func _layout_skill_arc() -> void:
	var xs := [18.0, 146.0, 274.0, 402.0]
	var ys := [790.0, 764.0, 764.0, 790.0]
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
	_btn_mute.text = SfxManager.cycle_audio_mode()

# ======================== 大跳点按 / 拖拽防遮挡 / 拖回取消 ========================

func _on_leap_button_input(event: InputEvent) -> void:
	if arena == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if arena.can_use_leap():
				_leap_pointer_down = true
				_leap_drag_active = false
				_leap_moved_far = false
				_leap_in_cancel = false
				_leap_press_pos = mb.global_position
				_leap_press_elapsed = 0.0
		else:
			if _leap_pointer_down:
				_finish_leap_pointer()
	elif event is InputEventMouseMotion and _leap_pointer_down:
		var mm := event as InputEventMouseMotion
		var delta := mm.global_position - _leap_press_pos
		if delta.length() >= 48.0:
			_leap_moved_far = true
		if not _leap_drag_active and delta.length() >= 16.0:
			_leap_drag_active = true
			arena.begin_leap_aim()
		if _leap_drag_active:
			_leap_in_cancel = (_leap_moved_far and delta.length() < 34.0) or (delta.y > 46.0)
			arena.update_leap_aim_offset(delta, _leap_in_cancel)

func _finish_leap_pointer() -> void:
	_leap_pointer_down = false
	var was_drag := _leap_drag_active
	_leap_drag_active = false
	_leap_moved_far = false
	_leap_in_cancel = false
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
	_armory_panel.visible = false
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
	_armory_panel.visible = false
	_result_panel.visible = true

	var key_lv: int = summary["key_level"]
	var up: int = summary["upgrade"]
	var next_k: int = summary["next_key"]
	_pending_next_key = next_k
	_pending_retry_key = key_lv

	var drop: Dictionary = summary.get("dropped_legendary", {})
	var drop_line := ""
	if not drop.is_empty():
		drop_line = "\n★ Boss 掉落传奇：【%s】已解锁！★\n" % str(drop["name"])
	else:
		drop_line = "\n（6 件传奇已全部收藏！）\n"

	var next_boss := GameData.get_boss_variant_for_key(next_k)
	_result_title.text = "★ M+%d 通关！钥匙 +%d ★" % [key_lv, up]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	_result_stats.text = (
		"击败首领：%s  |  耗时：%s\n" +
		"最高评价：%s  |  最高连击：%d\n" +
		"奖励勇气：+%d（当前 %d） | 历史最高：M+%d\n" +
		"下层预告：M+%d · %s（%s）" +
		"%s\n" +
		"击杀：%d  |  打断：%d  |  盾反：%d  |  斩杀：%d"
	) % [
		str(summary.get("boss_name", "守关 Boss")),
		_format_time(float(summary["elapsed"])),
		str(summary.get("max_style_grade", "D")),
		int(summary.get("max_combo", 0)),
		int(summary.get("valor_earned", 0)),
		int(summary.get("valor_total", GameData.valor_points)),
		int(summary.get("highest_key", GameData.highest_key_cleared)),
		next_k,
		GameData.get_affix_for_key(next_k)["name"],
		str(next_boss["name"]),
		drop_line,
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
	_armory_panel.visible = false
	_result_panel.visible = true

	var key_lv: int = summary["key_level"]
	_pending_next_key = key_lv
	_pending_retry_key = 1

	_result_title.text = "战死于 M+%d · 房 %d" % [key_lv, int(summary["room"])]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.32, 0.34))
	_result_stats.text = (
		"坚持时间：%s  |  最高评价：%s（%d 连击）\n" +
		"获得勇气：+%d（当前 %d）\n\n" +
		"击杀：%d  |  打断：%d  |  盾反：%d  |  斩杀：%d\n\n" +
		"提示：可点下方【战备库 & 天赋树】强化天赋或切防战再战！"
	) % [
		_format_time(float(summary["elapsed"])),
		str(summary.get("max_style_grade", "D")),
		int(summary.get("max_combo", 0)),
		int(summary.get("valor_earned", 0)),
		int(summary.get("valor_total", GameData.valor_points)),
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
	_armory_panel.visible = false
	_result_panel.visible = false
	_reopen_result_after_armory = false

# ======================== 每帧刷新 HUD ========================

func _process(delta: float) -> void:
	if arena == null:
		return
	_pulse_t += delta * 7.0

	if _tip_timer > 0.0:
		_tip_timer -= delta
		if _tip_timer <= 0.0:
			_tip_panel.visible = false

	if _leap_pointer_down and not _leap_drag_active:
		_leap_press_elapsed += delta
		if _leap_press_elapsed >= 0.14 and arena.can_use_leap():
			_leap_drag_active = true
			arena.begin_leap_aim()

	var w := arena.warrior

	_lbl_key.text = "M+%d · %s" % [arena.key_level, arena.current_affix.get("name", "常规")]
	_lbl_key.add_theme_color_override("font_color", arena.current_affix.get("color", Color.WHITE))
	_lbl_room.text = "Boss 房 (4/4)" if arena.current_room == 4 else "房间 %d / 4" % arena.current_room
	_btn_armory.text = "战备★" if GameData.can_upgrade_any_talent() else "战备"

	var spec_name: String = str(GameData.get_spec_by_id(w.spec_id).get("name", "武器战"))
	var w_short: String = str(GameData.get_legendary_by_id(w.weapon_id).get("short_name", "无武器"))
	var t_short: String = str(GameData.get_legendary_by_id(w.trinket_id).get("short_name", "无饰品"))
	var extra_stack := (" | 灵魂 %d/10" % w.shadowmourne_stacks) if w.weapon_id == "shadowmourne" else ""
	_lbl_loadout.text = "%s · %s + %s%s  |  勇气 %d" % [spec_name, w_short, t_short, extra_stack, GameData.valor_points]

	_lbl_timer.text = _format_time(arena.run_elapsed)
	if arena.run_elapsed <= 150.0:
		_lbl_timer.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
	elif arena.run_elapsed <= 210.0:
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.84, 0.28))
	else:
		_lbl_timer.add_theme_color_override("font_color", Color(1.0, 0.42, 0.36))

	if _anima_strip.get_child_count() != w.anima_ids.size():
		_refresh_anima_strip(w.anima_ids)

	var boss := arena.get_active_boss()
	if boss != null:
		_boss_box.visible = true
		_boss_name_lbl.text = "%s  (%d%%)" % [boss.display_name, int(round(boss.hp_ratio() * 100.0))]
		_boss_hp_bar.value = boss.hp_ratio() * 100.0
		if boss.is_casting:
			_boss_cast_bar.visible = true
			_boss_cast_bar.value = clampf(boss.cast_elapsed / boss.cast_duration, 0.0, 1.0) * 100.0
			var tip := "【盾反 / 打断!】" if (boss.cast_kind == "boss_fireball" or boss.cast_kind == "flame_volley" or boss.cast_kind == "poison_spit") else "【冲锋打断!】"
			_boss_cast_lbl.text = "%s  %s" % [boss.cast_name, tip]
		else:
			_boss_cast_bar.visible = false
	else:
		_boss_box.visible = false

	# v0.5 右侧连击与战斗评价刷新
	if arena.combo_count >= 2 and arena.phase == CombatArena.RunPhase.FIGHTING:
		_combo_panel.visible = true
		var rank: Dictionary = arena.get_style_rank()
		var rank_grade: String = str(rank["grade"])
		var rank_title: String = str(rank["title"])
		var rank_color: Color = rank["color"]
		_combo_grade_lbl.text = "%s · %s" % [rank_grade, rank_title]
		_combo_grade_lbl.add_theme_color_override("font_color", rank_color)
		var fury_bonus_tag := ""
		if rank_grade == "SS":
			fury_bonus_tag = " (+16%战意)"
		elif rank_grade == "S":
			fury_bonus_tag = " (+8%战意)"
		_combo_count_lbl.text = "%d 连击%s" % [arena.combo_count, fury_bonus_tag]
		_combo_bar.value = arena.style_score
		var combo_sb := _combo_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if combo_sb != null:
			combo_sb.border_color = rank_color
		var combo_fill := _combo_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if combo_fill != null:
			combo_fill.bg_color = rank_color
		if rank_grade == "S" or rank_grade == "SS":
			var c_pulse := 1.0 + sin(_pulse_t * 2.2) * 0.04
			_combo_panel.scale = Vector2(c_pulse, c_pulse)
			_combo_panel.pivot_offset = _combo_panel.size * 0.5
		else:
			_combo_panel.scale = Vector2.ONE
	else:
		_combo_panel.visible = false

	_hp_bar.value = (w.hp / w.max_hp) * 100.0
	if w.shield_hp > 1.0:
		_hp_lbl.text = "%d (+%d) / %d" % [int(round(w.hp)), int(round(w.shield_hp)), int(round(w.max_hp))]
	else:
		_hp_lbl.text = "%d / %d" % [int(round(w.hp)), int(round(w.max_hp))]

	if w.is_avatar_active():
		_fury_bar.value = (w.avatar_timer / maxf(1.0, w.avatar_max_duration)) * 100.0
		_fury_lbl.text = "★ 天神 %.1fs" % w.avatar_timer
	else:
		_fury_bar.value = w.fury
		_fury_lbl.text = "战意 %d%%" % int(round(w.fury))

	_rage_bar.value = w.rage
	var crit_pct := int(round(w.get_crit_chance() * 100.0))
	if w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		_rage_lbl.text = "怒气 %d/100 · ★过载就绪 (暴击 %d%%)" % [int(round(w.rage)), crit_pct]
	else:
		_rage_lbl.text = "怒气 %d/100 (暴击 %d%%)" % [int(round(w.rage)), crit_pct]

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

	# 冲锋按钮（支持 2 层充能显示）
	var max_chg := w.get_max_charge_charges()
	var charge_title := ("冲锋 (%d/%d)" % [w.charge_charges, max_chg]) if max_chg > 1 else "冲锋"
	var charge_sub := "聚怪/+25怒" if w.spec_id == "prot" else "+25怒/打断"
	var charge_display_cd := w.charge_cd if w.charge_charges == 0 else 0.0
	_update_skill_button(_btn_charge, charge_title, charge_sub, charge_display_cd, false, _has_casting_enemy())

	var bs_overload := w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD and w.bladestorm_cd <= 0.0
	_update_skill_button(_btn_bladestorm, "大风车", "★过载!" if bs_overload else "耗30怒", w.bladestorm_cd, w.rage < GameData.BLADESTORM_RAGE_COST, bs_overload)
	var leap_sub := "松手取消" if arena.leap_aim_canceled else ("慢动作瞄准" if arena.is_aiming_leap else "点按/拖拽")
	_update_skill_button(_btn_leap, "大跳", leap_sub, w.leap_cd, false, _has_telegraph_enemy())
	_update_skill_button(_btn_reflect, "盾反", "精准弹反" if w.is_perfect_reflect() else ("%.2fs弹反" % w.get_reflect_perfect_window()), w.reflect_cd, false, _has_incoming_enemy_spell())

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
	for h in arena.hazards:
		if h.kind == HazardEntity.Kind.VOLCANO_PLUME:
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

func _make_small_icon_btn(txt: String, bg: Color = Color(0.18, 0.17, 0.24), border: Color = Color(0.45, 0.42, 0.56)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(44, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	_apply_btn_style(b, bg, border, 8)
	return b

func _make_skill_btn(txt: String, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 16)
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
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _apply_btn_style(btn: Button, bg: Color, border: Color, radius: int) -> void:
	var normal := _make_box_style(bg, border, radius)
	var hover := _make_box_style(bg.lightened(0.12), border.lightened(0.15), radius)
	var pressed := _make_box_style(bg.darkened(0.16), border, radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", _make_box_style(bg.darkened(0.45), border.darkened(0.45), radius))

func _format_time(sec: float) -> String:
	var total := int(sec)
	return "%02d:%02d" % [total / 60, total % 60]
