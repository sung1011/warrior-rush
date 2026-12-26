class_name CombatHud
extends CanvasLayer

## v0.7 锻铁质感 9:16 竖屏单手 HUD：实机地牢标题界面、电影感进场横幅、专属图标扇形冷却徽章、缓降金属资源条与哈迪斯风格心能卡

signal anima_picked(anima_id: String)
signal restart_requested(next_key: int)

var arena: CombatArena = null
var left_handed: bool = false
var _ui_font: Font = null
var _opened_armory_from_title: bool = false

# 战斗 HUD 根容器（在 TITLE 界面自动隐去，让实机火把地牢与战士完整展现）
var _combat_hud_root: Control

# 实机动态标题覆盖层
var _title_overlay: Control
var _title_crest_box: VBoxContainer
var _title_bot_veil: TextureRect
var _title_summary_card: PanelContainer
var _title_sec_row: HBoxContainer
var _title_hint_lbl: Label
var _title_loadout_lbl: Label
var _title_record_lbl: Label
var _title_key_prev_btn: Button
var _title_key_next_btn: Button
var _title_key_lbl: Label
var _title_start_btn: Button
var _title_armory_btn: Button
var _title_talent_btn: Button
var _title_mute_btn: Button

# 电影感非阻挡进场横幅（房间/首领入场/Boss P2 狂暴）
var _banner_panel: PanelContainer
var _banner_title_lbl: Label
var _banner_sub_lbl: Label
var _banner_tween: Tween = null

# 顶部去噪控件（钥匙牌 + 房间进度点 + 计时器 + 战备 + 音频 + 折叠设置菜单）
var _top_grad: TextureRect
var _key_crest: PanelContainer
var _timer_pill: PanelContainer
var _lbl_key: Label
var _lbl_room: Label
var _lbl_timer: Label
var _btn_armory: Button
var _btn_mute: Button
var _btn_more: Button
var _menu_backdrop: ColorRect
var _pause_badge: PanelContainer
var _more_drawer: PanelContainer
var _btn_hand: Button
var _btn_restart: Button
var _btn_return_title: Button
var _lbl_loadout: Label
var _anima_strip: HBoxContainer

# 非阻挡轻量引导浮条
var _tip_panel: PanelContainer
var _tip_label: Label
var _tip_timer: float = 0.0

# 右侧连击与战斗评价角标 (D -> SS)
var _combo_panel: PanelContainer
var _combo_grade_lbl: Label
var _combo_count_lbl: Label
var _combo_bar: UiWidgets.TactileBar

# Boss 顶部大血条（带缓降残影）& 黄色施法条
var _boss_box: VBoxContainer
var _boss_name_lbl: Label
var _boss_hp_bar: UiWidgets.TactileBar
var _boss_cast_bar: UiWidgets.TactileBar

# 底部锻铁金属缓降资源条 & 渐变底幕
var _bottom_grad: TextureRect
var _hp_bar: UiWidgets.TactileBar
var _rage_bar: UiWidgets.TactileBar
var _leap_cancel_badge: PanelContainer

# 动态触发第 5 键【斩杀】徽章
var _btn_execute: UiWidgets.SkillOrbButton

# 4 个常驻锻铁技能徽章大键
var _btn_charge: UiWidgets.SkillOrbButton
var _btn_bladestorm: UiWidgets.SkillOrbButton
var _btn_leap: UiWidgets.SkillOrbButton
var _btn_reflect: UiWidgets.SkillOrbButton

# 拖拽大跳状态（含拖回/取消区）
var _leap_pointer_down: bool = false
var _leap_drag_active: bool = false
var _leap_moved_far: bool = false
var _leap_in_cancel: bool = false
var _leap_press_pos: Vector2 = Vector2.ZERO
var _leap_press_elapsed: float = 0.0

# 非暂停悬浮心能快捷条（v0.10 拇指热区零打断方案）& 弹窗层（战备库 / 结算）
var _modal_backdrop: ColorRect
var _anima_panel: PanelContainer
var _anima_cards_box: HBoxContainer
var _anima_heading_lbl: Label
var _anima_timer_lbl: Label
var _anima_timer_bar: UiWidgets.TactileBar
var _anima_active: bool = false
var _anima_elevated: bool = false
var _anima_timer: float = 0.0
var _anima_duration: float = 10.0
var _anima_pending_ids: Array[String] = []

var _armory_panel: PanelContainer
var _armory_tab: String = "loadout" # "loadout" | "glyphs" | "talents"
var _armory_close_btn: Button
var _armory_stats_lbl: Label
var _btn_tab_loadout: Button
var _btn_tab_glyphs: Button
var _btn_tab_talents: Button
var _armory_loadout_scroll: ScrollContainer
var _armory_glyphs_scroll: ScrollContainer
var _armory_glyphs_box: VBoxContainer
var _armory_talent_root: VBoxContainer
var _armory_anima_header: Label
var _armory_anima_box: VBoxContainer
var _armory_spec_desc: Label
var _armory_spec_btns: Dictionary = {}
var _armory_spec_tag_lbls: Dictionary = {}
var _armory_weapons_box: VBoxContainer
var _armory_trinkets_box: VBoxContainer
var _talent_paragon_mode: bool = false
var _talent_header_lbl: Label
var _talent_mode_btn: Button
var _talent_refund_btn: Button
var _talent_tree_view: VBoxContainer
var _paragon_view: VBoxContainer
var _paragon_banner_lbl: Label
var _paragon_cards_box: VBoxContainer
var _talent_canvas: UiWidgets.TalentTreeCanvas
var _talent_node_btns: Dictionary = {}
var _selected_talent_id: String = "war_ready"
var _talent_detail_panel: PanelContainer
var _talent_detail_icon: TextureRect
var _talent_detail_name: Label
var _talent_detail_branch: Label
var _talent_detail_rank: Label
var _talent_detail_desc: Label
var _talent_upgrade_btn: Button

var _result_panel: PanelContainer
var _result_title: Label
var _result_stats: Label
var _result_primary_btn: Button
var _result_armory_btn: Button
var _result_secondary_btn: Button
var _result_armory_default_tab: String = "talents"
var _pending_next_key: int = 1
var _pending_retry_key: int = 1
var _reopen_result_after_armory: bool = false

var _pulse_t: float = 0.0
var _last_vp_h: float = -1.0
var _safe_top_inset: float = 0.0
var _safe_bot_inset: float = 0.0
var _last_armory_badge_mode: int = -1

func setup(p_arena: CombatArena) -> void:
	arena = p_arena
	left_handed = GameData.left_handed
	ArtAssets.ensure_loaded()
	if ResourceLoader.exists("res://assets/fonts/ui_font.otf"):
		_ui_font = load("res://assets/fonts/ui_font.otf") as Font
	if _ui_font == null:
		_ui_font = ThemeDB.fallback_font
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_combat_hud_root = Control.new()
	_combat_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_combat_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_combat_hud_root)

	# ==================== 顶部去噪浮雕信息栏 ====================
	# 顶部柔和暗色渐变，让顶部信息清晰可读又不压抑画面
	_top_grad = TextureRect.new()
	_top_grad.position = Vector2(0, 0)
	_top_grad.size = Vector2(540, 128)
	_top_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_grad.texture = _make_vertical_gradient(Color(0.03, 0.02, 0.05, 0.84), Color(0.03, 0.02, 0.05, 0.0))
	_combat_hud_root.add_child(_top_grad)

	# 左上：锻铁大秘境钥匙牌（层数/词缀 + 4 格房间宝石进度）
	_key_crest = PanelContainer.new()
	_key_crest.position = Vector2(12, 12)
	_key_crest.size = Vector2(218, 52)
	_key_crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_crest.add_theme_stylebox_override("panel", _make_box_style(Color(0.09, 0.08, 0.13, 0.86), Color(0.62, 0.48, 0.26, 0.85), 10))
	_combat_hud_root.add_child(_key_crest)

	var crest_v := VBoxContainer.new()
	crest_v.add_theme_constant_override("separation", 1)
	crest_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_key_crest.add_child(crest_v)

	_lbl_key = Label.new()
	_lbl_key.text = "M+1 · 常规"
	_lbl_key.add_theme_font_size_override("font_size", 15)
	_lbl_key.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_lbl_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_v.add_child(_lbl_key)

	_lbl_room = Label.new()
	_lbl_room.text = "◆ ◇ ◇ ★  房间 1/4"
	_lbl_room.add_theme_font_size_override("font_size", 11)
	_lbl_room.add_theme_color_override("font_color", Color(0.80, 0.78, 0.86))
	_lbl_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest_v.add_child(_lbl_room)

	# 中上：精致倒计时胶囊
	_timer_pill = PanelContainer.new()
	_timer_pill.position = Vector2(236, 15)
	_timer_pill.size = Vector2(96, 46)
	_timer_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_pill.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.07, 0.12, 0.84), Color(0.42, 0.36, 0.48, 0.80), 12))
	_combat_hud_root.add_child(_timer_pill)

	_lbl_timer = Label.new()
	_lbl_timer.text = "00:00"
	_lbl_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_timer.add_theme_font_size_override("font_size", 19)
	_lbl_timer.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
	_lbl_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_pill.add_child(_lbl_timer)

	# 右上：紧凑锻金【战备】 + 音频模式 + 【更多】气泡抽屉
	_btn_armory = _make_small_icon_btn("战备", Color(0.36, 0.22, 0.12, 0.94), Color(0.96, 0.74, 0.28))
	_btn_armory.position = Vector2(340, 16)
	_btn_armory.size = Vector2(68, 44)
	_btn_armory.add_theme_font_size_override("font_size", 13)
	_btn_armory.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_btn_armory.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_set_more_drawer(false)
		var tab := "loadout"
		if GameData.has_unseen_legendary():
			tab = "loadout"
		elif GameData.has_unseen_glyph():
			tab = "glyphs"
		elif GameData.can_star_up_any_legendary():
			tab = "loadout"
		elif GameData.can_upgrade_any_talent() or GameData.can_upgrade_paragon():
			tab = "talents"
		open_armory(false, tab)
	)
	_combat_hud_root.add_child(_btn_armory)

	_btn_mute = _make_small_icon_btn(SfxManager.get_audio_mode_label(), Color(0.14, 0.13, 0.20, 0.90), Color(0.54, 0.48, 0.62))
	_btn_mute.position = Vector2(414, 16)
	_btn_mute.size = Vector2(60, 44)
	_btn_mute.pressed.connect(_toggle_mute)
	_combat_hud_root.add_child(_btn_mute)

	_btn_more = _make_small_icon_btn("菜单", Color(0.14, 0.13, 0.20, 0.90), Color(0.54, 0.48, 0.62))
	_btn_more.position = Vector2(480, 16)
	_btn_more.size = Vector2(48, 44)
	_btn_more.pressed.connect(func():
		SfxManager.play("ui_click", 0.04, -3.0)
		_set_more_drawer(not _more_drawer.visible)
	)
	_combat_hud_root.add_child(_btn_more)

	# 菜单暂停暗罩（点击任意空白处关闭菜单并恢复战斗）+ 居中暂停提示徽标
	_menu_backdrop = ColorRect.new()
	_menu_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_backdrop.color = Color(0.02, 0.02, 0.04, 0.46)
	_menu_backdrop.visible = false
	_menu_backdrop.z_index = 23
	_menu_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu_backdrop.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			SfxManager.play("ui_click", 0.04, -3.0)
			_set_more_drawer(false)
	)
	_combat_hud_root.add_child(_menu_backdrop)

	_pause_badge = PanelContainer.new()
	_pause_badge.position = Vector2(115, 430)
	_pause_badge.size = Vector2(310, 48)
	_pause_badge.visible = false
	_pause_badge.z_index = 24
	_pause_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.add_theme_stylebox_override("panel", _make_box_style(Color(0.09, 0.08, 0.14, 0.94), Color(1.0, 0.80, 0.34), 12))
	var pause_lbl := Label.new()
	pause_lbl.text = "◆ 战斗已暂停 · 点击空白继续 ◆"
	pause_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pause_lbl.add_theme_font_size_override("font_size", 15)
	pause_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	pause_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_badge.add_child(pause_lbl)
	_combat_hud_root.add_child(_pause_badge)

	# 折叠辅助菜单气泡（展开时自动暂停战斗，确保单手切手型/重开不白挨打）
	_more_drawer = PanelContainer.new()
	_more_drawer.position = Vector2(372, 66)
	_more_drawer.size = Vector2(156, 142)
	_more_drawer.visible = false
	_more_drawer.z_index = 25
	_more_drawer.add_theme_stylebox_override("panel", _make_box_style(Color(0.10, 0.09, 0.15, 0.97), Color(0.76, 0.60, 0.30), 10))
	_combat_hud_root.add_child(_more_drawer)

	var drawer_v := VBoxContainer.new()
	drawer_v.add_theme_constant_override("separation", 6)
	_more_drawer.add_child(drawer_v)

	_btn_hand = _make_small_icon_btn("手型：左手" if left_handed else "手型：右手", Color(0.18, 0.16, 0.25), Color(0.58, 0.52, 0.68))
	_btn_hand.custom_minimum_size = Vector2(0, 38)
	_btn_hand.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_toggle_hand_mode()
		_set_more_drawer(false)
	)
	drawer_v.add_child(_btn_hand)

	_btn_restart = _make_small_icon_btn("重开本层", Color(0.28, 0.14, 0.18), Color(0.84, 0.36, 0.40))
	_btn_restart.custom_minimum_size = Vector2(0, 38)
	_btn_restart.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -1.0)
		_set_more_drawer(false)
		hide_modals()
		restart_requested.emit(arena.key_level if arena != null else 1)
	)
	drawer_v.add_child(_btn_restart)

	_btn_return_title = _make_small_icon_btn("返回标题", Color(0.16, 0.15, 0.24), Color(0.56, 0.52, 0.68))
	_btn_return_title.custom_minimum_size = Vector2(0, 38)
	_btn_return_title.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_set_more_drawer(false)
		hide_modals()
		if arena != null:
			arena.return_to_title()
	)
	drawer_v.add_child(_btn_return_title)

	# 专精/装备/勇气精简状态行
	_lbl_loadout = Label.new()
	_lbl_loadout.position = Vector2(16, 68)
	_lbl_loadout.size = Vector2(356, 20)
	_lbl_loadout.text = "武器战 · 风剑 + 蛋盾徽记"
	_lbl_loadout.add_theme_font_size_override("font_size", 12)
	_lbl_loadout.add_theme_color_override("font_color", Color(0.84, 0.80, 0.74, 0.90))
	_lbl_loadout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_hud_root.add_child(_lbl_loadout)

	_anima_strip = HBoxContainer.new()
	_anima_strip.position = Vector2(14, 90)
	_anima_strip.size = Vector2(512, 26)
	_anima_strip.add_theme_constant_override("separation", 6)
	_anima_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_hud_root.add_child(_anima_strip)

	# ==================== Boss 顶部锻铁大血条 & 施法条 ====================
	_boss_box = VBoxContainer.new()
	_boss_box.position = Vector2(28, 118)
	_boss_box.size = Vector2(484, 68)
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_theme_constant_override("separation", 4)
	_combat_hud_root.add_child(_boss_box)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.text = "铁棘领主 · 莫格"
	_boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name_lbl.add_theme_font_size_override("font_size", 15)
	_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.76))
	_boss_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.add_child(_boss_name_lbl)

	_boss_hp_bar = UiWidgets.TactileBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0, 20)
	_boss_hp_bar.configure(Color(0.84, 0.14, 0.22), Color(0.86, 0.64, 0.30), 12, _ui_font)
	_boss_box.add_child(_boss_hp_bar)

	_boss_cast_bar = UiWidgets.TactileBar.new()
	_boss_cast_bar.custom_minimum_size = Vector2(0, 20)
	_boss_cast_bar.visible = false
	_boss_cast_bar.configure(Color(1.0, 0.78, 0.14), Color(1.0, 0.90, 0.38), 12, _ui_font)
	_boss_box.add_child(_boss_cast_bar)

	# 非阻挡轻量引导提示条
	_tip_panel = PanelContainer.new()
	_tip_panel.position = Vector2(28, 190)
	_tip_panel.size = Vector2(484, 38)
	_tip_panel.custom_minimum_size = Vector2(484, 38)
	_tip_panel.visible = false
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.08, 0.14, 0.90), Color(0.95, 0.76, 0.28), 10))
	_combat_hud_root.add_child(_tip_panel)

	_tip_label = Label.new()
	_tip_label.custom_minimum_size = Vector2(460, 0)
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tip_label.add_theme_font_size_override("font_size", 13)
	_tip_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68))
	_tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_child(_tip_label)

	# 右侧连击与战斗评价浮雕角标 (非阻挡)
	_combo_panel = PanelContainer.new()
	_combo_panel.position = Vector2(368, 206)
	_combo_panel.size = Vector2(160, 74)
	_combo_panel.visible = false
	_combo_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.08, 0.07, 0.12, 0.86), Color(1.0, 0.78, 0.24), 10))
	_combat_hud_root.add_child(_combo_panel)

	var combo_v := VBoxContainer.new()
	combo_v.add_theme_constant_override("separation", 3)
	combo_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_panel.add_child(combo_v)

	_combo_grade_lbl = Label.new()
	_combo_grade_lbl.text = "S · 嗜血狂战"
	_combo_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_grade_lbl.add_theme_font_size_override("font_size", 16)
	_combo_grade_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_v.add_child(_combo_grade_lbl)

	_combo_count_lbl = Label.new()
	_combo_count_lbl.text = "12 连击"
	_combo_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_count_lbl.add_theme_font_size_override("font_size", 12)
	_combo_count_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.92))
	_combo_count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combo_v.add_child(_combo_count_lbl)

	_combo_bar = UiWidgets.TactileBar.new()
	_combo_bar.custom_minimum_size = Vector2(0, 8)
	_combo_bar.configure(Color(1.0, 0.78, 0.22), Color(0.55, 0.44, 0.24), 10, _ui_font)
	combo_v.add_child(_combo_bar)

	# ==================== 通透底部渐变底幕（贴底延展适配任意全面屏，杜绝底部穿帮） ====================
	_bottom_grad = TextureRect.new()
	_bottom_grad.position = Vector2(0, 646)
	_bottom_grad.size = Vector2(540, 314)
	_bottom_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_grad.texture = _make_vertical_gradient(Color(0.03, 0.02, 0.05, 0.0), Color(0.03, 0.02, 0.05, 0.94))
	_combat_hud_root.add_child(_bottom_grad)

	# 动态弹出第 5 键：【斩杀】猩红鎏金圆环徽章
	_btn_execute = UiWidgets.SkillOrbButton.new()
	_btn_execute.position = Vector2(216, 602)
	_btn_execute.size = Vector2(108, 108)
	_btn_execute.visible = false
	_btn_execute.configure(ArtAssets.icon_execute, "斩杀", Color(1.0, 0.20, 0.30), _ui_font)
	_btn_execute.pressed.connect(func():
		if arena != null:
			arena.try_execute()
	)
	_combat_hud_root.add_child(_btn_execute)

	# 拖拽大跳显式取消区角标（仅拖拽大跳时浮现，释放向下拖拽撤退能力）
	_leap_cancel_badge = PanelContainer.new()
	_leap_cancel_badge.position = Vector2(18, 668)
	_leap_cancel_badge.size = Vector2(120, 40)
	_leap_cancel_badge.visible = false
	_leap_cancel_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leap_cancel_badge.add_theme_stylebox_override("panel", _make_box_style(Color(0.32, 0.10, 0.14, 0.94), Color(1.0, 0.34, 0.36), 10))
	var cancel_lbl := Label.new()
	cancel_lbl.text = "× 拖此取消"
	cancel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cancel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cancel_lbl.add_theme_font_size_override("font_size", 13)
	cancel_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.86))
	cancel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_leap_cancel_badge.add_child(cancel_lbl)
	_combat_hud_root.add_child(_leap_cancel_badge)

	# 紧凑双层金属浮雕缓降资源条（全宽生命条 + 80 过载/满怒天神合一怒气条）
	_hp_bar = UiWidgets.TactileBar.new()
	_hp_bar.position = Vector2(18, 720)
	_hp_bar.size = Vector2(504, 22)
	_hp_bar.configure(Color(0.20, 0.74, 0.36), Color(0.62, 0.50, 0.30), 13, _ui_font)
	_combat_hud_root.add_child(_hp_bar)

	_rage_bar = UiWidgets.TactileBar.new()
	_rage_bar.position = Vector2(18, 746)
	_rage_bar.size = Vector2(504, 20)
	_rage_bar.configure(Color(0.92, 0.28, 0.14), Color(0.72, 0.52, 0.28), 12, _ui_font, 0.80)
	_combat_hud_root.add_child(_rage_bar)

	# 4 枚专属暗黑锻铁技能徽章（冲锋 / 大风车 / 大跳 / 盾反）
	_btn_charge = UiWidgets.SkillOrbButton.new()
	_btn_charge.configure(ArtAssets.icon_charge, "冲锋", Color(1.0, 0.56, 0.18), _ui_font)
	_btn_charge.pressed.connect(func():
		if arena != null:
			arena.try_charge()
	)
	_combat_hud_root.add_child(_btn_charge)

	_btn_bladestorm = UiWidgets.SkillOrbButton.new()
	_btn_bladestorm.configure(ArtAssets.icon_bladestorm, "大风车", Color(1.0, 0.78, 0.20), _ui_font)
	_btn_bladestorm.pressed.connect(func():
		if arena != null:
			arena.try_bladestorm()
	)
	_combat_hud_root.add_child(_btn_bladestorm)

	_btn_leap = UiWidgets.SkillOrbButton.new()
	_btn_leap.configure(ArtAssets.icon_leap, "大跳", Color(0.36, 0.94, 0.54), _ui_font)
	_btn_leap.gui_input.connect(_on_leap_button_input)
	_combat_hud_root.add_child(_btn_leap)

	_btn_reflect = UiWidgets.SkillOrbButton.new()
	_btn_reflect.configure(ArtAssets.icon_reflect, "盾反", Color(0.36, 0.88, 1.0), _ui_font)
	_btn_reflect.pressed.connect(func():
		if arena != null:
			arena.try_reflect()
	)
	_combat_hud_root.add_child(_btn_reflect)

	_layout_skill_arc()

	# ==================== 电影感房间 / 首领进场横幅（非阻挡） ====================
	_build_banner(root)

	# ==================== 实机火把地牢标题界面 ====================
	_build_title_overlay(root)

	# ==================== 弹窗层 ====================
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.02, 0.015, 0.04, 0.78)
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	_build_anima_modal()
	# 确保暂停暗罩、暂停徽标与菜单抽屉始终位于 _combat_hud_root 场景树最顶层，避免任何后添加控件拦截点击
	_combat_hud_root.move_child(_menu_backdrop, -1)
	_combat_hud_root.move_child(_pause_badge, -1)
	_combat_hud_root.move_child(_more_drawer, -1)
	_build_armory_modal()
	_build_result_modal()
	_apply_viewport_layout()

func is_menu_drawer_open() -> bool:
	return _more_drawer != null and _more_drawer.visible

func set_menu_drawer(open: bool) -> void:
	_set_more_drawer(open)

func try_pick_anima_by_index(idx: int) -> bool:
	if not _anima_active or idx < 0 or idx >= _anima_pending_ids.size():
		return false
	_pick_quick_anima(_anima_pending_ids[idx])
	return true

func _set_more_drawer(open: bool) -> void:
	if _more_drawer != null:
		_more_drawer.visible = open
	if _menu_backdrop != null:
		_menu_backdrop.visible = open
	if _pause_badge != null:
		_pause_badge.visible = open
	if open and _tip_panel != null:
		_tip_panel.visible = false
	if arena != null:
		arena.paused_by_menu = open

func _build_banner(root: Control) -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.position = Vector2(34, 126)
	_banner_panel.size = Vector2(472, 68)
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _make_box_style(Color(0.06, 0.05, 0.09, 0.92), Color(1.0, 0.78, 0.28), 12)
	sb.border_width_top = 3
	sb.border_width_bottom = 3
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	_banner_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_banner_panel)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 2)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.add_child(bv)

	_banner_title_lbl = Label.new()
	_banner_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title_lbl.add_theme_font_size_override("font_size", 21)
	_banner_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_banner_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.95))
	_banner_title_lbl.add_theme_constant_override("outline_size", 4)
	_banner_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(_banner_title_lbl)

	_banner_sub_lbl = Label.new()
	_banner_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub_lbl.add_theme_font_size_override("font_size", 13)
	_banner_sub_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.86))
	_banner_sub_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.92))
	_banner_sub_lbl.add_theme_constant_override("outline_size", 3)
	_banner_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(_banner_sub_lbl)

func show_banner(title_txt: String, subtitle_txt: String, accent: Color = Color(1.0, 0.82, 0.30)) -> void:
	if _banner_panel == null:
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_title_lbl.text = title_txt
	_banner_title_lbl.add_theme_color_override("font_color", accent.lightened(0.22))
	_banner_sub_lbl.text = subtitle_txt
	var sb := _banner_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sb != null:
		sb.border_color = accent
	var has_boss := (arena != null and arena.get_active_boss() != null) or (_boss_box != null and _boss_box.visible)
	var base_y := (192.0 if has_boss else 126.0) + _safe_top_inset
	var hold_sec := 2.45 if ("战场赐福" in title_txt) else 1.75
	_banner_panel.visible = true
	_banner_panel.position = Vector2(34, base_y)
	_banner_panel.pivot_offset = _banner_panel.size * 0.5
	_banner_panel.scale = Vector2(0.86, 0.86)
	_banner_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_banner_tween = create_tween()
	_banner_tween.set_parallel(true)
	_banner_tween.tween_property(_banner_panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 1.0, 0.18)
	_banner_tween.chain().tween_interval(hold_sec)
	_banner_tween.chain().set_parallel(true)
	_banner_tween.tween_property(_banner_panel, "modulate:a", 0.0, 0.40)
	_banner_tween.tween_property(_banner_panel, "position:y", base_y - 14.0, 0.40).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_banner_tween.chain().tween_callback(func(): _banner_panel.visible = false)

func _build_title_overlay(root: Control) -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_title_overlay)

	# 顶部/底部柔和暗角幕布，中央 y=195..605 完全留给实机火把地牢与战士立姿
	var top_veil := TextureRect.new()
	top_veil.position = Vector2(0, 0)
	top_veil.size = Vector2(540, 236)
	top_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_veil.texture = _make_vertical_gradient(Color(0.025, 0.02, 0.04, 0.90), Color(0.025, 0.02, 0.04, 0.0))
	_title_overlay.add_child(top_veil)

	_title_bot_veil = TextureRect.new()
	_title_bot_veil.position = Vector2(0, 560)
	_title_bot_veil.size = Vector2(540, 400)
	_title_bot_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_bot_veil.texture = _make_vertical_gradient(Color(0.025, 0.02, 0.04, 0.0), Color(0.025, 0.02, 0.04, 0.94))
	_title_overlay.add_child(_title_bot_veil)

	# 右上角音效切换快捷按钮
	_title_mute_btn = _make_small_icon_btn(SfxManager.get_audio_mode_label(), Color(0.14, 0.13, 0.20, 0.90), Color(0.62, 0.50, 0.30))
	_title_mute_btn.position = Vector2(458, 16)
	_title_mute_btn.size = Vector2(66, 40)
	_title_mute_btn.pressed.connect(_toggle_mute)
	_title_overlay.add_child(_title_mute_btn)

	# 顶部锻金主徽标
	_title_crest_box = VBoxContainer.new()
	_title_crest_box.position = Vector2(24, 48)
	_title_crest_box.size = Vector2(492, 146)
	_title_crest_box.add_theme_constant_override("separation", 4)
	_title_crest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_crest_box)

	var badge_lbl := Label.new()
	badge_lbl.text = "◆ 暗黑魔兽风 · 单手竖屏战士肉鸽 ◆"
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.add_theme_color_override("font_color", Color(0.95, 0.76, 0.34))
	badge_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.95))
	badge_lbl.add_theme_constant_override("outline_size", 3)
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_crest_box.add_child(badge_lbl)

	var main_title := Label.new()
	main_title.text = "WARRIOR RUSH"
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_title.add_theme_font_size_override("font_size", 46)
	main_title.add_theme_color_override("font_color", Color(1.0, 0.87, 0.38))
	main_title.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.02, 0.98))
	main_title.add_theme_constant_override("outline_size", 7)
	main_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	main_title.add_theme_constant_override("shadow_offset_y", 4)
	main_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_crest_box.add_child(main_title)

	# 锻金横条纹饰分割线
	var div_row := HBoxContainer.new()
	div_row.alignment = BoxContainer.ALIGNMENT_CENTER
	div_row.add_theme_constant_override("separation", 10)
	div_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_crest_box.add_child(div_row)

	var line_l := ColorRect.new()
	line_l.custom_minimum_size = Vector2(118, 2)
	line_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_l.color = Color(0.92, 0.72, 0.30, 0.78)
	line_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_row.add_child(line_l)

	var div_gem := Label.new()
	div_gem.text = "★"
	div_gem.add_theme_font_size_override("font_size", 11)
	div_gem.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	div_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_row.add_child(div_gem)

	var line_r := ColorRect.new()
	line_r.custom_minimum_size = Vector2(118, 2)
	line_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line_r.color = Color(0.92, 0.72, 0.30, 0.78)
	line_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	div_row.add_child(line_r)

	var sub_title := Label.new()
	sub_title.text = "冲锋打断 · 大风车割草 · 英雄飞跃 · 盾反斩杀"
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_title.add_theme_font_size_override("font_size", 14)
	sub_title.add_theme_color_override("font_color", Color(0.90, 0.86, 0.80))
	sub_title.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.92))
	sub_title.add_theme_constant_override("outline_size", 3)
	sub_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_crest_box.add_child(sub_title)

	# 底部锻铁战备卡与钥匙自由选层区
	_title_summary_card = PanelContainer.new()
	_title_summary_card.position = Vector2(32, 588)
	_title_summary_card.size = Vector2(476, 118)
	_title_summary_card.mouse_filter = Control.MOUSE_FILTER_PASS
	var sum_sb := _make_box_style(Color(0.08, 0.07, 0.12, 0.92), Color(0.68, 0.52, 0.26, 0.92), 12)
	sum_sb.content_margin_left = 12
	sum_sb.content_margin_right = 12
	sum_sb.content_margin_top = 8
	sum_sb.content_margin_bottom = 8
	_title_summary_card.add_theme_stylebox_override("panel", sum_sb)
	_title_overlay.add_child(_title_summary_card)

	var sum_v := VBoxContainer.new()
	sum_v.add_theme_constant_override("separation", 5)
	sum_v.mouse_filter = Control.MOUSE_FILTER_PASS
	_title_summary_card.add_child(sum_v)

	_title_loadout_lbl = Label.new()
	_title_loadout_lbl.text = "武器战 · 风剑 + 蛋盾徽记"
	_title_loadout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_loadout_lbl.add_theme_font_size_override("font_size", 15)
	_title_loadout_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
	_title_loadout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_v.add_child(_title_loadout_lbl)

	_title_record_lbl = Label.new()
	_title_record_lbl.text = "最高：未通关  |  勇气 0  |  传奇 2/6"
	_title_record_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_record_lbl.add_theme_font_size_override("font_size", 12)
	_title_record_lbl.add_theme_color_override("font_color", Color(0.80, 0.78, 0.86))
	_title_record_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sum_v.add_child(_title_record_lbl)

	# 自由选层栏：支持在 M+1 ~ 历史最高解锁层之间自由切层并实时预览词缀与守关首领
	var key_row := HBoxContainer.new()
	key_row.add_theme_constant_override("separation", 8)
	key_row.mouse_filter = Control.MOUSE_FILTER_PASS
	sum_v.add_child(key_row)

	_title_key_prev_btn = _make_small_icon_btn("◀ 降层", Color(0.18, 0.16, 0.25), Color(0.64, 0.54, 0.36))
	_title_key_prev_btn.custom_minimum_size = Vector2(78, 34)
	_title_key_prev_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		if arena != null:
			arena.set_title_key_level(-1)
	)
	key_row.add_child(_title_key_prev_btn)

	_title_key_lbl = Label.new()
	_title_key_lbl.text = "M+1 · 常规 · 铁棘领主 · 莫格"
	_title_key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_key_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_key_lbl.add_theme_font_size_override("font_size", 13)
	_title_key_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_title_key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_row.add_child(_title_key_lbl)

	_title_key_next_btn = _make_small_icon_btn("升层 ▶", Color(0.18, 0.16, 0.25), Color(0.64, 0.54, 0.36))
	_title_key_next_btn.custom_minimum_size = Vector2(78, 34)
	_title_key_next_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		if arena != null:
			arena.set_title_key_level(1)
	)
	key_row.add_child(_title_key_next_btn)

	# 主 CTA：锻金开始冲锋大键
	_title_start_btn = Button.new()
	_title_start_btn.position = Vector2(32, 718)
	_title_start_btn.size = Vector2(476, 68)
	_title_start_btn.focus_mode = Control.FOCUS_NONE
	_title_start_btn.text = "★ 开始冲锋 · 挑战 M+1 ★"
	_title_start_btn.add_theme_font_size_override("font_size", 22)
	_title_start_btn.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	_title_start_btn.add_theme_color_override("font_outline_color", Color(0.18, 0.06, 0.02, 0.95))
	_title_start_btn.add_theme_constant_override("outline_size", 4)
	_apply_btn_style(_title_start_btn, Color(0.76, 0.34, 0.10, 0.98), Color(1.0, 0.82, 0.32), 14)
	_title_start_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, 0.0)
		if arena != null:
			arena.begin_run_from_title()
	)
	_title_overlay.add_child(_title_start_btn)

	# 次级并排入口：战备库 & 战士天赋树
	_title_sec_row = HBoxContainer.new()
	_title_sec_row.position = Vector2(32, 800)
	_title_sec_row.size = Vector2(476, 54)
	_title_sec_row.add_theme_constant_override("separation", 12)
	_title_overlay.add_child(_title_sec_row)

	_title_armory_btn = Button.new()
	_title_armory_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_armory_btn.focus_mode = Control.FOCUS_NONE
	_title_armory_btn.text = "◆ 战备库 & 专精"
	_title_armory_btn.add_theme_font_size_override("font_size", 16)
	_title_armory_btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.86))
	_apply_btn_style(_title_armory_btn, Color(0.16, 0.14, 0.22, 0.95), Color(0.72, 0.56, 0.30), 12)
	_title_armory_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		var tab := "glyphs" if (GameData.has_unseen_glyph() and not GameData.has_unseen_legendary()) else "loadout"
		open_armory(false, tab)
	)
	_title_sec_row.add_child(_title_armory_btn)

	_title_talent_btn = Button.new()
	_title_talent_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_talent_btn.focus_mode = Control.FOCUS_NONE
	_title_talent_btn.text = "★ 战士天赋树"
	_title_talent_btn.add_theme_font_size_override("font_size", 16)
	_title_talent_btn.add_theme_color_override("font_color", Color(0.96, 0.88, 1.0))
	_apply_btn_style(_title_talent_btn, Color(0.24, 0.16, 0.34, 0.95), Color(0.74, 0.52, 0.96), 12)
	_title_talent_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		open_armory(false, "talents")
	)
	_title_sec_row.add_child(_title_talent_btn)

	# 底部操作说明小字
	_title_hint_lbl = Label.new()
	_title_hint_lbl.position = Vector2(24, 872)
	_title_hint_lbl.size = Vector2(492, 26)
	_title_hint_lbl.text = "单手点按 · 拖拽大跳 · 键鼠 1-4 / 空格 / Tab / Esc / ZXC"
	_title_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_hint_lbl.add_theme_font_size_override("font_size", 12)
	_title_hint_lbl.add_theme_color_override("font_color", Color(0.72, 0.70, 0.78, 0.85))
	_title_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.add_child(_title_hint_lbl)

func _build_anima_modal() -> void:
	# v0.10.1 拇指可达区非暂停悬浮心能快捷条：位于底部血条正上方，单手大拇指直接点选，绝不遮挡 Boss 与顶部横幅
	_anima_panel = PanelContainer.new()
	_anima_panel.position = Vector2(14, 592)
	_anima_panel.size = Vector2(512, 118)
	_anima_panel.visible = false
	_anima_panel.z_index = 15
	var sb := _make_box_style(Color(0.08, 0.07, 0.13, 0.94), Color(0.96, 0.76, 0.28, 0.94), 12)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 8
	_anima_panel.add_theme_stylebox_override("panel", sb)
	_combat_hud_root.add_child(_anima_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	_anima_panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(header)

	_anima_heading_lbl = Label.new()
	_anima_heading_lbl.text = "★ 流派心能 · 轻点即生效"
	_anima_heading_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_anima_heading_lbl.add_theme_font_size_override("font_size", 13)
	_anima_heading_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	_anima_heading_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_anima_heading_lbl)

	_anima_timer_lbl = Label.new()
	_anima_timer_lbl.text = "10s 自动选"
	_anima_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_anima_timer_lbl.add_theme_font_size_override("font_size", 11)
	_anima_timer_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.90))
	_anima_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(_anima_timer_lbl)

	_anima_timer_bar = UiWidgets.TactileBar.new()
	_anima_timer_bar.custom_minimum_size = Vector2(0, 5)
	_anima_timer_bar.configure(Color(1.0, 0.78, 0.24), Color(0.45, 0.36, 0.20), 8, _ui_font)
	vbox.add_child(_anima_timer_bar)

	_anima_cards_box = HBoxContainer.new()
	_anima_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_anima_cards_box.add_theme_constant_override("separation", 7)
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
	title.text = "★ 战士战备库 · 传奇 / 铭文 / 天赋巅峰"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	vbox.add_child(title)

	# 顶部三页签：专精&传奇 | 铭文&评分 | 天赋&巅峰
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	vbox.add_child(tab_row)

	_btn_tab_loadout = Button.new()
	_btn_tab_loadout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_loadout.custom_minimum_size = Vector2(0, 40)
	_btn_tab_loadout.focus_mode = Control.FOCUS_NONE
	_btn_tab_loadout.text = "专精 & 传奇"
	_btn_tab_loadout.add_theme_font_size_override("font_size", 13)
	_btn_tab_loadout.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_armory_tab = "loadout"
		_refresh_armory_ui()
	)
	tab_row.add_child(_btn_tab_loadout)

	_btn_tab_glyphs = Button.new()
	_btn_tab_glyphs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_glyphs.custom_minimum_size = Vector2(0, 40)
	_btn_tab_glyphs.focus_mode = Control.FOCUS_NONE
	_btn_tab_glyphs.text = "铭文 & 评分"
	_btn_tab_glyphs.add_theme_font_size_override("font_size", 13)
	_btn_tab_glyphs.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_armory_tab = "glyphs"
		_refresh_armory_ui()
	)
	tab_row.add_child(_btn_tab_glyphs)

	_btn_tab_talents = Button.new()
	_btn_tab_talents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tab_talents.custom_minimum_size = Vector2(0, 40)
	_btn_tab_talents.focus_mode = Control.FOCUS_NONE
	_btn_tab_talents.text = "天赋 & 巅峰"
	_btn_tab_talents.add_theme_font_size_override("font_size", 13)
	_btn_tab_talents.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -2.0)
		_armory_tab = "talents"
		if GameData.are_all_talents_maxed():
			_talent_paragon_mode = true
		_refresh_armory_ui()
	)
	tab_row.add_child(_btn_tab_talents)

	# 实时综合属性面板（切换专精、换传奇/升星或点天赋/巅峰时即时刷新）
	var stats_panel := PanelContainer.new()
	var st_sb := _make_box_style(Color(0.07, 0.06, 0.11, 0.94), Color(0.56, 0.44, 0.24, 0.85), 8)
	st_sb.content_margin_left = 10
	st_sb.content_margin_right = 10
	st_sb.content_margin_top = 5
	st_sb.content_margin_bottom = 5
	stats_panel.add_theme_stylebox_override("panel", st_sb)
	vbox.add_child(stats_panel)

	_armory_stats_lbl = Label.new()
	_armory_stats_lbl.text = "生命 1200  ·  攻击 80  ·  暴击 20%  ·  攻速 1.4/s  ·  斩杀线 25%"
	_armory_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_armory_stats_lbl.add_theme_font_size_override("font_size", 12)
	_armory_stats_lbl.add_theme_color_override("font_color", Color(0.95, 0.88, 0.66))
	stats_panel.add_child(_armory_stats_lbl)

	# --- 页签 1：专精 & 传奇装备（含装等、升星、3★/5★质变） ---
	_armory_loadout_scroll = ScrollContainer.new()
	_armory_loadout_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_loadout_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_armory_loadout_scroll)

	var loadout_box := VBoxContainer.new()
	loadout_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loadout_box.add_theme_constant_override("separation", 9)
	_armory_loadout_scroll.add_child(loadout_box)

	_armory_anima_header = Label.new()
	_armory_anima_header.text = "★ 本局已选流派心能"
	_armory_anima_header.add_theme_font_size_override("font_size", 14)
	_armory_anima_header.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	_armory_anima_header.visible = false
	loadout_box.add_child(_armory_anima_header)

	_armory_anima_box = VBoxContainer.new()
	_armory_anima_box.add_theme_constant_override("separation", 5)
	_armory_anima_box.visible = false
	loadout_box.add_child(_armory_anima_box)

	var spec_header := Label.new()
	spec_header.text = "一、选择战士专精（三系独立计入大秘境评分）"
	spec_header.add_theme_font_size_override("font_size", 14)
	spec_header.add_theme_color_override("font_color", Color(0.84, 0.84, 0.92))
	loadout_box.add_child(spec_header)

	var spec_row := HBoxContainer.new()
	spec_row.add_theme_constant_override("separation", 8)
	loadout_box.add_child(spec_row)

	_armory_spec_tag_lbls.clear()
	for s in GameData.SPECS:
		var sid: String = s["id"]
		var sb := Button.new()
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.custom_minimum_size = Vector2(0, 68)
		sb.focus_mode = Control.FOCUS_NONE
		sb.text = ""
		var row_in := HBoxContainer.new()
		row_in.set_anchors_preset(Control.PRESET_FULL_RECT)
		row_in.offset_left = 8
		row_in.offset_top = 6
		row_in.offset_right = -8
		row_in.offset_bottom = -6
		row_in.add_theme_constant_override("separation", 6)
		row_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sb.add_child(row_in)

		var icon_tr := TextureRect.new()
		icon_tr.texture = ArtAssets.get_warrior_sprite(sid)
		icon_tr.custom_minimum_size = Vector2(40, 40)
		icon_tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_in.add_child(icon_tr)

		var txt_v := VBoxContainer.new()
		txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		txt_v.add_theme_constant_override("separation", 1)
		txt_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_in.add_child(txt_v)

		var name_l := Label.new()
		name_l.text = str(s["name"])
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(name_l)

		var tag_l := Label.new()
		tag_l.text = str(s["weapon_tag"])
		tag_l.add_theme_font_size_override("font_size", 11)
		tag_l.add_theme_color_override("font_color", Color(0.82, 0.80, 0.88))
		tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_v.add_child(tag_l)
		_armory_spec_tag_lbls[sid] = tag_l

		sb.pressed.connect(func():
			SfxManager.play("ui_click", 0.03, -1.0)
			GameData.selected_spec_id = sid
			GameData.save_progress()
			if arena != null:
				arena.sync_loadout_preview()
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
	w_header.text = "二、传奇武器槽（高层刷装等 · 碎片升星解锁 3★/5★ 质变）"
	w_header.add_theme_font_size_override("font_size", 13)
	w_header.add_theme_color_override("font_color", Color(1.0, 0.76, 0.36))
	loadout_box.add_child(w_header)

	_armory_weapons_box = VBoxContainer.new()
	_armory_weapons_box.add_theme_constant_override("separation", 7)
	loadout_box.add_child(_armory_weapons_box)

	var t_header := Label.new()
	t_header.text = "三、传奇饰品槽（装等提生命 · 碎片升星强化质变）"
	t_header.add_theme_font_size_override("font_size", 13)
	t_header.add_theme_color_override("font_color", Color(1.0, 0.76, 0.36))
	loadout_box.add_child(t_header)

	_armory_trinkets_box = VBoxContainer.new()
	_armory_trinkets_box.add_theme_constant_override("separation", 7)
	loadout_box.add_child(_armory_trinkets_box)

	# --- 页签 2：大秘境评分榜 & 4 技能专精铭文槽 ---
	_armory_glyphs_scroll = ScrollContainer.new()
	_armory_glyphs_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_glyphs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_armory_glyphs_scroll.visible = false
	vbox.add_child(_armory_glyphs_scroll)

	_armory_glyphs_box = VBoxContainer.new()
	_armory_glyphs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_armory_glyphs_box.add_theme_constant_override("separation", 9)
	_armory_glyphs_scroll.add_child(_armory_glyphs_box)

	# --- 页签 3：战士天赋树 & 无限巅峰等级 ---
	_armory_talent_root = VBoxContainer.new()
	_armory_talent_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_armory_talent_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_armory_talent_root.add_theme_constant_override("separation", 8)
	_armory_talent_root.visible = false
	vbox.add_child(_armory_talent_root)

	var talent_top := HBoxContainer.new()
	talent_top.add_theme_constant_override("separation", 6)
	_armory_talent_root.add_child(talent_top)

	_talent_header_lbl = Label.new()
	_talent_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_header_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_talent_header_lbl.add_theme_font_size_override("font_size", 13)
	_talent_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	talent_top.add_child(_talent_header_lbl)

	_talent_mode_btn = Button.new()
	_talent_mode_btn.text = "巅峰预览"
	_talent_mode_btn.custom_minimum_size = Vector2(104, 32)
	_talent_mode_btn.focus_mode = Control.FOCUS_NONE
	_talent_mode_btn.add_theme_font_size_override("font_size", 12)
	_talent_mode_btn.pressed.connect(func():
		SfxManager.play("ui_click", 0.03, -1.5)
		_talent_paragon_mode = not _talent_paragon_mode
		_refresh_armory_ui()
	)
	talent_top.add_child(_talent_mode_btn)

	_talent_refund_btn = Button.new()
	_talent_refund_btn.text = "免费洗点"
	_talent_refund_btn.custom_minimum_size = Vector2(82, 32)
	_talent_refund_btn.focus_mode = Control.FOCUS_NONE
	_talent_refund_btn.add_theme_font_size_override("font_size", 12)
	_apply_btn_style(_talent_refund_btn, Color(0.24, 0.18, 0.32), Color(0.74, 0.56, 0.94), 8)
	_talent_refund_btn.pressed.connect(func():
		var refunded := GameData.refund_all_paragon() if _talent_paragon_mode else GameData.refund_all_talents()
		if arena != null:
			arena.sync_loadout_preview()
		if refunded > 0:
			SfxManager.play("anima", 0.06, -1.0)
			_refresh_armory_ui()
			_talent_header_lbl.text = "★ 已返还 %d 勇气  |  勇气 %d" % [refunded, GameData.valor_points]
	)
	talent_top.add_child(_talent_refund_btn)

	# 子视图 A：经典 3×4 图标天赋树
	_talent_tree_view = VBoxContainer.new()
	_talent_tree_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_talent_tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_tree_view.add_theme_constant_override("separation", 8)
	_armory_talent_root.add_child(_talent_tree_view)

	# 核心 3×4 图标天赋树底板（武器 / 狂暴 / 防护 三列 + 发光锻铁导管）
	var tree_holder := Control.new()
	tree_holder.custom_minimum_size = Vector2(480, 412)
	tree_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_tree_view.add_child(tree_holder)

	_talent_canvas = UiWidgets.TalentTreeCanvas.new()
	_talent_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_talent_canvas.font_ref = _ui_font
	_talent_canvas.col_centers = [100.0, 252.0, 404.0]
	_talent_canvas.row_centers = [80.0, 172.0, 264.0, 358.0]
	tree_holder.add_child(_talent_canvas)

	_talent_node_btns.clear()
	var branch_idx_map := {"arms": 0, "fury": 1, "prot": 2}
	for t in GameData.TALENTS:
		var tid: String = str(t["id"])
		var tree_id: String = str(t["tree"])
		var ci: int = int(branch_idx_map.get(tree_id, 0))
		var ri: int = clampi(int(t.get("tier", 1)) - 1, 0, 3)
		var meta: Dictionary = GameData.TALENT_TREES[tree_id]
		var col: Color = meta["color"]
		var is_cap: bool = bool(t.get("is_capstone", false))

		var node_btn := UiWidgets.TalentNodeButton.new()
		node_btn.size = Vector2(88, 86)
		node_btn.position = Vector2(_talent_canvas.col_centers[ci] - 44.0, _talent_canvas.row_centers[ri] - 34.0)
		node_btn.configure(tid, str(t["name"]), ArtAssets.get_talent_icon(tid), col, int(t["max_rank"]), is_cap, _ui_font)
		node_btn.pressed.connect(func():
			_on_talent_node_clicked(tid)
		)
		tree_holder.add_child(node_btn)
		_talent_node_btns[tid] = node_btn

	# 底部当前选中天赋详情与锻铁升级卡（点击节点检视，再次点击节点或点升级按钮立刻点亮）
	_talent_detail_panel = PanelContainer.new()
	_talent_detail_panel.custom_minimum_size = Vector2(0, 144)
	var detail_sb := _make_box_style(Color(0.085, 0.078, 0.13, 0.98), Color(0.86, 0.66, 0.28), 12)
	detail_sb.border_width_left = 5
	detail_sb.content_margin_left = 12
	detail_sb.content_margin_right = 12
	detail_sb.content_margin_top = 8
	detail_sb.content_margin_bottom = 8
	_talent_detail_panel.add_theme_stylebox_override("panel", detail_sb)
	_talent_tree_view.add_child(_talent_detail_panel)

	var detail_v := VBoxContainer.new()
	detail_v.add_theme_constant_override("separation", 6)
	_talent_detail_panel.add_child(detail_v)

	var detail_top := HBoxContainer.new()
	detail_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_top.add_theme_constant_override("separation", 12)
	detail_v.add_child(detail_top)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(64, 64)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ifr_sb := _make_box_style(Color(0.05, 0.04, 0.08), Color(0.92, 0.72, 0.30), 8)
	ifr_sb.content_margin_left = 3
	ifr_sb.content_margin_right = 3
	ifr_sb.content_margin_top = 3
	ifr_sb.content_margin_bottom = 3
	icon_frame.add_theme_stylebox_override("panel", ifr_sb)
	detail_top.add_child(icon_frame)

	_talent_detail_icon = TextureRect.new()
	_talent_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_talent_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(_talent_detail_icon)

	var info_v := VBoxContainer.new()
	info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_v.add_theme_constant_override("separation", 4)
	detail_top.add_child(info_v)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	info_v.add_child(title_row)

	_talent_detail_name = Label.new()
	_talent_detail_name.add_theme_font_size_override("font_size", 17)
	_talent_detail_name.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74))
	title_row.add_child(_talent_detail_name)

	_talent_detail_branch = Label.new()
	_talent_detail_branch.add_theme_font_size_override("font_size", 12)
	title_row.add_child(_talent_detail_branch)

	_talent_detail_rank = Label.new()
	_talent_detail_rank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_talent_detail_rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_talent_detail_rank.add_theme_font_size_override("font_size", 13)
	title_row.add_child(_talent_detail_rank)

	_talent_detail_desc = Label.new()
	_talent_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_talent_detail_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_talent_detail_desc.add_theme_font_size_override("font_size", 13)
	_talent_detail_desc.add_theme_color_override("font_color", Color(0.88, 0.88, 0.94))
	info_v.add_child(_talent_detail_desc)

	_talent_upgrade_btn = Button.new()
	_talent_upgrade_btn.custom_minimum_size = Vector2(0, 38)
	_talent_upgrade_btn.focus_mode = Control.FOCUS_NONE
	_talent_upgrade_btn.add_theme_font_size_override("font_size", 15)
	_talent_upgrade_btn.pressed.connect(func():
		if _selected_talent_id != "" and GameData.try_upgrade_talent(_selected_talent_id):
			if arena != null:
				arena.sync_loadout_preview()
			SfxManager.play("anima", 0.04, 1.0)
			_refresh_armory_ui()
	)
	detail_v.add_child(_talent_upgrade_btn)

	# 子视图 B：无限巅峰等级面板（21/21 满天赋后无限注入勇气，满级前可预览）
	_paragon_view = VBoxContainer.new()
	_paragon_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_paragon_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paragon_view.add_theme_constant_override("separation", 10)
	_paragon_view.visible = false
	_armory_talent_root.add_child(_paragon_view)

	var p_banner := PanelContainer.new()
	var pb_sb := _make_box_style(Color(0.11, 0.09, 0.18, 0.96), Color(0.88, 0.68, 0.28), 10)
	pb_sb.content_margin_left = 12
	pb_sb.content_margin_right = 12
	pb_sb.content_margin_top = 10
	pb_sb.content_margin_bottom = 10
	p_banner.add_theme_stylebox_override("panel", pb_sb)
	_paragon_view.add_child(p_banner)

	_paragon_banner_lbl = Label.new()
	_paragon_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_paragon_banner_lbl.add_theme_font_size_override("font_size", 13)
	_paragon_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	p_banner.add_child(_paragon_banner_lbl)

	var p_scroll := ScrollContainer.new()
	p_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_paragon_view.add_child(p_scroll)

	_paragon_cards_box = VBoxContainer.new()
	_paragon_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_paragon_cards_box.add_theme_constant_override("separation", 9)
	p_scroll.add_child(_paragon_cards_box)

	_armory_close_btn = Button.new()
	_armory_close_btn.custom_minimum_size = Vector2(0, 50)
	_armory_close_btn.focus_mode = Control.FOCUS_NONE
	_armory_close_btn.text = "确认生效 · 返回战斗"
	_armory_close_btn.add_theme_font_size_override("font_size", 18)
	_apply_btn_style(_armory_close_btn, Color(0.72, 0.34, 0.12), Color(1.0, 0.80, 0.30), 12)
	_armory_close_btn.pressed.connect(_close_armory)
	vbox.add_child(_armory_close_btn)

func _build_result_modal() -> void:
	_result_panel = PanelContainer.new()
	_result_panel.position = Vector2(32, 150)
	_result_panel.size = Vector2(476, 616)
	_result_panel.visible = false
	_result_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.10, 0.15, 0.98), Color(0.95, 0.74, 0.28), 16))
	_modal_backdrop.add_child(_result_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_result_panel.add_child(vbox)

	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 23)
	vbox.add_child(_result_title)

	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_result_stats.add_theme_font_size_override("font_size", 14)
	_result_stats.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94))
	vbox.add_child(_result_stats)

	_result_primary_btn = Button.new()
	_result_primary_btn.custom_minimum_size = Vector2(0, 52)
	_result_primary_btn.focus_mode = Control.FOCUS_NONE
	_result_primary_btn.add_theme_font_size_override("font_size", 18)
	_apply_btn_style(_result_primary_btn, Color(0.76, 0.36, 0.12), Color(1.0, 0.80, 0.30), 12)
	_result_primary_btn.pressed.connect(func():
		hide_modals()
		restart_requested.emit(_pending_next_key)
	)
	vbox.add_child(_result_primary_btn)

	_result_armory_btn = Button.new()
	_result_armory_btn.custom_minimum_size = Vector2(0, 46)
	_result_armory_btn.focus_mode = Control.FOCUS_NONE
	_result_armory_btn.text = "★ 战备库 · 升星 / 铭文 / 天赋巅峰"
	_result_armory_btn.add_theme_font_size_override("font_size", 15)
	_apply_btn_style(_result_armory_btn, Color(0.28, 0.20, 0.42), Color(0.78, 0.54, 1.0), 10)
	_result_armory_btn.pressed.connect(func(): open_armory(true, _result_armory_default_tab))
	vbox.add_child(_result_armory_btn)

	_result_secondary_btn = Button.new()
	_result_secondary_btn.custom_minimum_size = Vector2(0, 42)
	_result_secondary_btn.focus_mode = Control.FOCUS_NONE
	_result_secondary_btn.add_theme_font_size_override("font_size", 14)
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
	_set_more_drawer(false)
	_reset_leap_pointer()
	_reopen_result_after_armory = from_result
	_opened_armory_from_title = (arena.phase == CombatArena.RunPhase.TITLE)
	_armory_tab = default_tab
	if default_tab == "talents" and GameData.are_all_talents_maxed():
		_talent_paragon_mode = true
	if not from_result:
		arena.open_armory_pause()
	if _armory_close_btn != null:
		if _opened_armory_from_title:
			_armory_close_btn.text = "确认生效 · 返回标题"
		elif from_result:
			_armory_close_btn.text = "确认生效 · 返回结算"
		else:
			_armory_close_btn.text = "确认生效 · 返回战斗"
	_modal_backdrop.visible = true
	_anima_panel.visible = false
	_result_panel.visible = false
	_pop_modal(_armory_panel)
	_refresh_armory_ui()

func _close_armory() -> void:
	SfxManager.play("ui_click", 0.03, -2.0)
	if _armory_tab == "loadout" and GameData.has_unseen_legendary():
		GameData.mark_legendary_seen("")
	if _armory_tab == "glyphs" and GameData.has_unseen_glyph():
		GameData.mark_glyph_seen("")
	_armory_panel.visible = false
	_opened_armory_from_title = false
	if arena != null:
		arena.close_armory_pause()
	if _reopen_result_after_armory:
		_reopen_result_after_armory = false
		_result_panel.visible = true
	else:
		_modal_backdrop.visible = false
		if _anima_active and _anima_panel != null:
			_anima_panel.visible = true

func _refresh_armory_ui() -> void:
	var is_loadout := (_armory_tab == "loadout")
	var is_glyphs := (_armory_tab == "glyphs")
	var is_talents := (_armory_tab == "talents")
	_armory_loadout_scroll.visible = is_loadout
	_armory_glyphs_scroll.visible = is_glyphs
	_armory_talent_root.visible = is_talents

	var leg_dot := "★" if (GameData.has_unseen_legendary() or GameData.can_star_up_any_legendary()) else ""
	var gly_dot := "★" if GameData.has_unseen_glyph() else ""
	var p_total := GameData.get_paragon_total_level()
	_btn_tab_loadout.text = "专精 & 传奇%s" % leg_dot
	_btn_tab_glyphs.text = "铭文 & 评分%s" % gly_dot
	_btn_tab_talents.text = ("巅峰 Lv.%d" % p_total) if (GameData.are_all_talents_maxed() and p_total > 0) else ("天赋(勇%d)" % GameData.valor_points)
	_apply_btn_style(_btn_tab_loadout, Color(0.45, 0.28, 0.14) if is_loadout else Color(0.16, 0.15, 0.22), Color(1.0, 0.80, 0.30) if is_loadout else Color(0.35, 0.34, 0.44), 10)
	_apply_btn_style(_btn_tab_glyphs, Color(0.45, 0.28, 0.14) if is_glyphs else Color(0.16, 0.15, 0.22), Color(1.0, 0.80, 0.30) if is_glyphs else Color(0.35, 0.34, 0.44), 10)
	_apply_btn_style(_btn_tab_talents, Color(0.45, 0.28, 0.14) if is_talents else Color(0.16, 0.15, 0.22), Color(1.0, 0.80, 0.30) if is_talents else Color(0.35, 0.34, 0.44), 10)

	if _armory_stats_lbl != null and arena != null and arena.warrior != null:
		var w := arena.warrior
		var aps := 1.0 / maxf(0.15, w.get_attack_interval())
		var crit_pct := int(round(w.get_crit_chance() * 100.0))
		var exec_pct := int(round(w.get_execute_threshold() * 100.0))
		var p_tag := (" · 巅峰%d" % p_total) if p_total > 0 else ""
		var bless_txt := " · 赐福+12%" if w.battle_blessing_stacks > 0 else ""
		_armory_stats_lbl.text = "生命 %d · 攻击 %d · 暴击 %d%% · 攻速 %.2f/s · 斩杀 %d%%%s%s" % [int(round(w.max_hp)), int(round(w.atk)), crit_pct, aps, exec_pct, p_tag, bless_txt]

	if is_loadout:
		_rebuild_armory_anima_list()
		var cur_spec := GameData.get_spec_by_id(GameData.selected_spec_id)
		_armory_spec_desc.text = "当前专精被动：%s" % str(cur_spec.get("summary", ""))
		for s in GameData.SPECS:
			var sid: String = s["id"]
			var btn: Button = _armory_spec_btns[sid]
			var selected := (sid == GameData.selected_spec_id)
			var col: Color = s["color"]
			_apply_btn_style(btn, col.darkened(0.55) if selected else Color(0.16, 0.15, 0.22), col if selected else Color(0.36, 0.34, 0.44), 10)
			if _armory_spec_tag_lbls.has(sid):
				var best_k := GameData.get_spec_best_key(sid)
				var tag_lbl := _armory_spec_tag_lbls[sid] as Label
				tag_lbl.text = ("%s · M+%d" % [str(s["weapon_tag"]), best_k]) if best_k > 0 else str(s["weapon_tag"])
		_rebuild_legendary_slot_list(_armory_weapons_box, "weapon", GameData.equipped_weapon_id)
		_rebuild_legendary_slot_list(_armory_trinkets_box, "trinket", GameData.equipped_trinket_id)
	elif is_glyphs:
		_rebuild_glyphs_and_rating_ui()
	else:
		_rebuild_talent_tree_ui()

func _rebuild_armory_anima_list() -> void:
	if _armory_anima_box == null or _armory_anima_header == null:
		return
	for c in _armory_anima_box.get_children():
		_armory_anima_box.remove_child(c)
		c.queue_free()
	var ids: Array[String] = arena.warrior.anima_ids if (arena != null and arena.warrior != null) else []
	var has_any := not ids.is_empty()
	_armory_anima_header.visible = has_any
	_armory_anima_box.visible = has_any
	if not has_any:
		return
	for aid in ids:
		var info := GameData.get_anima_by_id(aid)
		if info.is_empty():
			continue
		var meta: Dictionary = GameData.ARCHETYPE_META.get(info["archetype"], {"short_label": "战士", "color": Color.WHITE})
		var col: Color = meta["color"]
		var card := PanelContainer.new()
		var csb := _make_box_style(Color(0.13, 0.12, 0.19, 0.94), col.darkened(0.1), 8)
		csb.border_width_left = 4
		csb.content_margin_left = 10
		csb.content_margin_right = 10
		csb.content_margin_top = 6
		csb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", csb)
		var lbl := Label.new()
		lbl.text = "◆ [%s] %s：%s" % [str(meta.get("short_label", "战士")), str(info["name"]), str(info["desc"])]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
		card.add_child(lbl)
		_armory_anima_box.add_child(card)

func _rebuild_glyphs_and_rating_ui() -> void:
	if _armory_glyphs_box == null:
		return
	for c in _armory_glyphs_box.get_children():
		_armory_glyphs_box.remove_child(c)
		c.queue_free()

	# 1. 大秘境评分 & 段位卡（3 专精 × 3 首领独立累加）
	var rank_info := GameData.get_mythic_rank_info()
	var r_col: Color = rank_info["color"]
	var r_score := int(rank_info["score"])
	var next_score := int(rank_info["next_score"])
	var rating_card := PanelContainer.new()
	var rsb := _make_box_style(Color(0.10, 0.09, 0.16, 0.97), r_col, 11)
	rsb.border_width_left = 5
	rsb.content_margin_left = 12
	rsb.content_margin_right = 12
	rsb.content_margin_top = 9
	rsb.content_margin_bottom = 9
	rating_card.add_theme_stylebox_override("panel", rsb)
	_armory_glyphs_box.add_child(rating_card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rating_card.add_child(rv)

	var r_top := HBoxContainer.new()
	rv.add_child(r_top)

	var rank_title_l := Label.new()
	rank_title_l.text = "◆ %s" % str(rank_info["title"])
	rank_title_l.add_theme_font_size_override("font_size", 17)
	rank_title_l.add_theme_color_override("font_color", r_col.lightened(0.12))
	r_top.add_child(rank_title_l)

	var score_l := Label.new()
	score_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	score_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	score_l.text = "大秘境评分 %d" % r_score
	score_l.add_theme_font_size_override("font_size", 16)
	score_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
	r_top.add_child(score_l)

	var r_sub := Label.new()
	if next_score > 0:
		r_sub.text = "距【%s】还差 %d 分 · 三系专精 × 三位首领独立计分（M+7双词缀 / M+15三词缀）" % [str(rank_info["next_title"]), next_score - r_score]
	else:
		r_sub.text = "★ 已登顶钥石英雄 · 继续冲击更高层刷新三系极限评分！"
	r_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_sub.add_theme_font_size_override("font_size", 11)
	r_sub.add_theme_color_override("font_color", Color(0.82, 0.82, 0.90))
	rv.add_child(r_sub)

	var spec_scores_row := HBoxContainer.new()
	spec_scores_row.add_theme_constant_override("separation", 6)
	rv.add_child(spec_scores_row)

	for s in GameData.SPECS:
		var sid := str(s["id"])
		var scol: Color = s["color"]
		var s_best := GameData.get_spec_best_key(sid)
		var s_sum := 0
		for b in GameData.BOSS_VARIANTS:
			s_sum += GameData.get_spec_boss_score(sid, str(b["id"]))
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var psb := _make_box_style(Color(0.07, 0.06, 0.11, 0.94), scol.darkened(0.25), 7)
		psb.content_margin_left = 6
		psb.content_margin_right = 6
		psb.content_margin_top = 4
		psb.content_margin_bottom = 4
		pill.add_theme_stylebox_override("panel", psb)
		var pl := Label.new()
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.text = "%s\n%s · %d分" % [str(s["name"]), ("M+%d" % s_best) if s_best > 0 else "未通关", s_sum]
		pl.add_theme_font_size_override("font_size", 11)
		pl.add_theme_color_override("font_color", scol.lightened(0.20))
		pill.add_child(pl)
		spec_scores_row.add_child(pill)

	# 2. 4 技能专精铭文槽（每技能 2 枚，操作成就解锁，随时切换）
	var glyph_intro := Label.new()
	glyph_intro.text = "技能专精铭文（已解锁 %d/8 · 通过打断/盾反/过载等操作解锁）" % GameData.unlocked_glyphs.size()
	glyph_intro.add_theme_font_size_override("font_size", 13)
	glyph_intro.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	_armory_glyphs_box.add_child(glyph_intro)

	for slot in GameData.GLYPH_SLOTS:
		var meta: Dictionary = GameData.GLYPH_SLOT_META[slot]
		var slot_col: Color = meta["color"]
		var eq_id := GameData.get_equipped_glyph(slot)
		var eq_info := GameData.get_glyph_by_id(eq_id)
		var eq_name := str(eq_info.get("name", "未装配"))

		var sh := Label.new()
		sh.text = "◆ %s（当前：%s）" % [str(meta["label"]), eq_name]
		sh.add_theme_font_size_override("font_size", 13)
		sh.add_theme_color_override("font_color", slot_col.lightened(0.14))
		_armory_glyphs_box.add_child(sh)

		for g in GameData.get_glyphs_by_slot(slot):
			var gid := str(g["id"])
			var prog := GameData.get_glyph_progress(gid)
			var unlocked := bool(prog["unlocked"])
			var equipped := (gid == eq_id)
			var is_new := unlocked and GameData.unseen_glyphs.has(gid)

			var gbtn := Button.new()
			gbtn.custom_minimum_size = Vector2(0, 68 if unlocked else 78)
			gbtn.focus_mode = Control.FOCUS_NONE
			gbtn.text = ""
			if unlocked:
				var bg := Color(0.22, 0.16, 0.10, 0.96) if equipped else (Color(0.14, 0.22, 0.26, 0.96) if is_new else Color(0.13, 0.12, 0.19, 0.95))
				var bd := slot_col.lightened(0.20) if (equipped or is_new) else Color(0.42, 0.38, 0.48)
				var gsb := _make_box_style(bg, bd, 9)
				if equipped:
					gsb.border_width_left = 5
				var gsb_h := gsb.duplicate() as StyleBoxFlat
				gsb_h.bg_color = bg.lightened(0.08)
				var gsb_p := gsb.duplicate() as StyleBoxFlat
				gsb_p.bg_color = bg.darkened(0.12)
				gbtn.add_theme_stylebox_override("normal", gsb)
				gbtn.add_theme_stylebox_override("hover", gsb_h)
				gbtn.add_theme_stylebox_override("pressed", gsb_p)
				var slot_cap: String = slot
				var gid_cap: String = gid
				var eq_cap: bool = equipped
				gbtn.pressed.connect(func():
					SfxManager.play("ui_click", 0.03, -1.0)
					GameData.equip_glyph(slot_cap, "" if eq_cap else gid_cap)
					if arena != null:
						arena.sync_loadout_preview()
					_refresh_armory_ui()
				)
			else:
				gbtn.disabled = true
				_apply_btn_style(gbtn, Color(0.09, 0.09, 0.13, 0.94), Color(0.24, 0.24, 0.30), 9)

			var gv := VBoxContainer.new()
			gv.set_anchors_preset(Control.PRESET_FULL_RECT)
			gv.offset_left = 11
			gv.offset_top = 6
			gv.offset_right = -10
			gv.offset_bottom = -6
			gv.add_theme_constant_override("separation", 3)
			gv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gbtn.add_child(gv)

			var gr1 := HBoxContainer.new()
			gr1.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gv.add_child(gr1)

			var gname := Label.new()
			gname.text = str(g["name"])
			gname.add_theme_font_size_override("font_size", 14)
			gname.add_theme_color_override("font_color", slot_col.lightened(0.22) if equipped else (Color(0.96, 0.94, 0.88) if unlocked else Color(0.62, 0.62, 0.70)))
			gname.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gr1.add_child(gname)

			var gstat := Label.new()
			gstat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			gstat.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			gstat.add_theme_font_size_override("font_size", 11)
			if unlocked:
				if equipped:
					gstat.text = "★ 已装备（点击卸下）"
					gstat.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
				elif is_new:
					gstat.text = "★ 新解锁 · 点击装配"
					gstat.add_theme_color_override("font_color", Color(0.46, 0.98, 1.0))
				else:
					gstat.text = "◆ 点击装配"
					gstat.add_theme_color_override("font_color", Color(0.78, 0.78, 0.86))
			else:
				gstat.text = "进度 %d/%d" % [int(prog["current"]), int(prog["target"])]
				gstat.add_theme_color_override("font_color", Color(0.76, 0.68, 0.44))
			gstat.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gr1.add_child(gstat)

			var gdesc := Label.new()
			gdesc.text = str(g["desc"])
			gdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			gdesc.add_theme_font_size_override("font_size", 12)
			gdesc.add_theme_color_override("font_color", Color(0.90, 0.90, 0.95) if unlocked else Color(0.56, 0.56, 0.64))
			gdesc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gv.add_child(gdesc)

			if not unlocked:
				var gcond := Label.new()
				gcond.text = "解锁条件：%s" % str(g["cond"])
				gcond.add_theme_font_size_override("font_size", 11)
				gcond.add_theme_color_override("font_color", Color(0.86, 0.72, 0.40))
				gcond.mouse_filter = Control.MOUSE_FILTER_IGNORE
				gv.add_child(gcond)

			_armory_glyphs_box.add_child(gbtn)

func _on_talent_node_clicked(tid: String) -> void:
	if _selected_talent_id == tid:
		# 再次点击已选中的可升节点直接升级，单手零摩擦！
		if GameData.try_upgrade_talent(tid):
			if arena != null:
				arena.sync_loadout_preview()
			SfxManager.play("anima", 0.04, 1.0)
			_refresh_armory_ui()
			return
	_selected_talent_id = tid
	SfxManager.play("ui_click", 0.03, -1.5)
	_rebuild_talent_tree_ui()

func _rebuild_talent_tree_ui() -> void:
	var branch_idx_map := {"arms": 0, "fury": 1, "prot": 2}
	var branch_pts: Array[int] = [0, 0, 0]
	var branch_max: Array[int] = [0, 0, 0]
	var total_pts := 0
	var total_max := 0
	var ranks_grid := [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]]

	if _selected_talent_id == "" or GameData.get_talent_by_id(_selected_talent_id).is_empty():
		_selected_talent_id = "war_ready"

	for t in GameData.TALENTS:
		var tid: String = str(t["id"])
		var tree_id: String = str(t["tree"])
		var ci: int = int(branch_idx_map.get(tree_id, 0))
		var ri: int = clampi(int(t.get("tier", 1)) - 1, 0, 3)
		var rank := GameData.get_talent_rank(tid)
		var max_r: int = int(t["max_rank"])
		var cost := GameData.get_talent_next_cost(tid)
		var can_buy := (rank < max_r and cost > 0 and GameData.valor_points >= cost)

		branch_pts[ci] += rank
		branch_max[ci] += max_r
		total_pts += rank
		total_max += max_r
		ranks_grid[ci][ri] = rank

		if _talent_node_btns.has(tid):
			var node_btn := _talent_node_btns[tid] as UiWidgets.TalentNodeButton
			node_btn.set_node_state(rank, can_buy, tid == _selected_talent_id)

	var p_total := GameData.get_paragon_total_level()
	var maxed_all := GameData.are_all_talents_maxed()

	if _talent_tree_view != null:
		_talent_tree_view.visible = not _talent_paragon_mode
	if _paragon_view != null:
		_paragon_view.visible = _talent_paragon_mode

	if _talent_paragon_mode:
		_talent_header_lbl.text = "★ 勇气: %d  |  巅峰 Lv.%d" % [GameData.valor_points, p_total]
	else:
		_talent_header_lbl.text = "★ 勇气: %d  |  天赋 %d/%d" % [GameData.valor_points, total_pts, total_max]

	if _talent_mode_btn != null:
		if _talent_paragon_mode:
			_talent_mode_btn.text = "← 天赋树"
			_apply_btn_style(_talent_mode_btn, Color(0.22, 0.20, 0.32), Color(0.76, 0.72, 0.88), 8)
		elif maxed_all:
			_talent_mode_btn.text = "★ 巅峰 Lv.%d" % p_total
			_apply_btn_style(_talent_mode_btn, Color(0.56, 0.30, 0.10), Color(1.0, 0.84, 0.32), 8)
		else:
			_talent_mode_btn.text = "巅峰预览"
			_apply_btn_style(_talent_mode_btn, Color(0.20, 0.16, 0.32), Color(0.74, 0.56, 0.96), 8)

	if _talent_refund_btn != null:
		var has_pts := (p_total > 0) if _talent_paragon_mode else (total_pts > 0)
		_talent_refund_btn.disabled = not has_pts
		_talent_refund_btn.text = ("洗巅峰" if _talent_paragon_mode else "洗天赋") if has_pts else "免费洗点"
		_apply_btn_style(
			_talent_refund_btn,
			Color(0.24, 0.18, 0.34) if has_pts else Color(0.14, 0.13, 0.19),
			Color(0.76, 0.56, 0.96) if has_pts else Color(0.32, 0.30, 0.38),
			8
		)

	if _talent_paragon_mode:
		_rebuild_paragon_ui()
		return

	if _talent_canvas != null:
		_talent_canvas.branch_points = branch_pts
		_talent_canvas.branch_max_points = branch_max
		_talent_canvas.node_ranks = ranks_grid
		_talent_canvas.queue_redraw()

	_refresh_talent_inspector()

func _rebuild_paragon_ui() -> void:
	if _paragon_cards_box == null or _paragon_banner_lbl == null:
		return
	var unlocked := GameData.are_all_talents_maxed()
	var total_lv := GameData.get_paragon_total_level()
	var next_cost := GameData.get_paragon_next_cost()
	if unlocked:
		_paragon_banner_lbl.text = "★ 无限巅峰已开启 · 总巅峰 Lv.%d · 下一级消耗 %d 勇气（随时免费洗点重配）" % [total_lv, next_cost]
		_paragon_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	else:
		_paragon_banner_lbl.text = "◆ 点满全部 12 项天赋（当前 %d/%d）解锁无限巅峰！多余勇气可无限强化以下 4 项战力：" % [GameData.get_spent_talent_points(), GameData.get_max_talent_points()]
		_paragon_banner_lbl.add_theme_color_override("font_color", Color(0.86, 0.80, 1.0))

	for c in _paragon_cards_box.get_children():
		_paragon_cards_box.remove_child(c)
		c.queue_free()

	for stat in GameData.PARAGON_STATS:
		var sid := str(stat["id"])
		var col: Color = stat["color"]
		var lv := GameData.get_paragon_rank(sid)
		var can_buy := unlocked and GameData.valor_points >= next_cost

		var card := PanelContainer.new()
		var csb := _make_box_style(Color(0.11, 0.10, 0.17, 0.96), col if lv > 0 else Color(0.36, 0.34, 0.44), 10)
		csb.border_width_left = 5
		csb.content_margin_left = 12
		csb.content_margin_right = 10
		csb.content_margin_top = 10
		csb.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", csb)
		_paragon_cards_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var left_v := VBoxContainer.new()
		left_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_v.add_theme_constant_override("separation", 4)
		row.add_child(left_v)

		var head_r := HBoxContainer.new()
		head_r.add_theme_constant_override("separation", 8)
		left_v.add_child(head_r)

		var name_l := Label.new()
		name_l.text = "%s  Lv.%d" % [str(stat["name"]), lv]
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", col.lightened(0.18))
		head_r.add_child(name_l)

		var bonus_txt := ""
		match sid:
			"atk":
				bonus_txt = "当前：攻击 +%d%%" % (lv * 4)
			"hp":
				bonus_txt = "当前：生命 +%d%%" % (lv * 5)
			"crit":
				var c_pct := mini(lv, 15)
				var cd_pct := maxi(0, lv - 15) * 2
				bonus_txt = "当前：暴击 +%d%%%s" % [c_pct, (" · 暴伤 +%d%%" % cd_pct) if cd_pct > 0 else ""]
			"cdr":
				var h_pct := float(mini(lv, 20)) * 1.5
				var r_pct := maxi(0, lv - 20) * 4
				bonus_txt = "当前：急速 +%.1f%%%s" % [h_pct, (" · 怒气 +%d%%" % r_pct) if r_pct > 0 else ""]

		var cur_l := Label.new()
		cur_l.text = bonus_txt
		cur_l.add_theme_font_size_override("font_size", 12)
		cur_l.add_theme_color_override("font_color", Color(0.98, 0.92, 0.68) if lv > 0 else Color(0.68, 0.68, 0.76))
		left_v.add_child(cur_l)

		var desc_l := Label.new()
		desc_l.text = str(stat["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.78, 0.78, 0.86))
		left_v.add_child(desc_l)

		var up_btn := Button.new()
		up_btn.custom_minimum_size = Vector2(106, 48)
		up_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		up_btn.focus_mode = Control.FOCUS_NONE
		up_btn.add_theme_font_size_override("font_size", 12)
		if not unlocked:
			up_btn.disabled = true
			up_btn.text = "满21天赋解锁"
			_apply_btn_style(up_btn, Color(0.13, 0.12, 0.18), Color(0.32, 0.30, 0.40), 9)
		elif can_buy:
			up_btn.text = "+1 级\n消耗 %d 勇" % next_cost
			_apply_btn_style(up_btn, Color(0.72, 0.34, 0.10), Color(1.0, 0.82, 0.30), 9)
		else:
			up_btn.disabled = true
			up_btn.text = "需 %d 勇气" % next_cost
			_apply_btn_style(up_btn, Color(0.14, 0.13, 0.19), Color(0.34, 0.32, 0.42), 9)
		var sid_cap: String = sid
		up_btn.pressed.connect(func():
			if GameData.try_upgrade_paragon(sid_cap):
				SfxManager.play("anima", 0.04, 1.0)
				if arena != null:
					arena.sync_loadout_preview()
				_refresh_armory_ui()
		)
		row.add_child(up_btn)

func _refresh_talent_inspector() -> void:
	var t := GameData.get_talent_by_id(_selected_talent_id)
	if t.is_empty():
		return
	var tid: String = str(t["id"])
	var tree_id: String = str(t["tree"])
	var meta: Dictionary = GameData.TALENT_TREES[tree_id]
	var col: Color = meta["color"]
	var rank := GameData.get_talent_rank(tid)
	var max_r: int = int(t["max_rank"])
	var cost := GameData.get_talent_next_cost(tid)
	var maxed := (rank >= max_r)
	var can_buy := (not maxed and cost > 0 and GameData.valor_points >= cost)
	var is_cap := bool(t.get("is_capstone", false))

	var d_sb := _talent_detail_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if d_sb != null:
		d_sb.border_color = col

	_talent_detail_icon.texture = ArtAssets.get_talent_icon(tid)
	_talent_detail_name.text = str(t["name"])
	_talent_detail_branch.text = "◆ %s%s" % [str(meta["label"]), " · 核心基石" if is_cap else ""]
	_talent_detail_branch.add_theme_color_override("font_color", col.lightened(0.16))
	_talent_detail_rank.text = "★ 已满级" if maxed else ("%d / %d 级" % [rank, max_r])
	_talent_detail_rank.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if maxed else (Color(0.46, 0.96, 0.58) if rank > 0 else Color(0.76, 0.76, 0.84)))
	_talent_detail_desc.text = str(t["desc"])

	_talent_upgrade_btn.disabled = maxed or not can_buy
	if maxed:
		_talent_upgrade_btn.text = "★ 已达满级 · 天赋全面生效"
		_talent_upgrade_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54))
		_apply_btn_style(_talent_upgrade_btn, col.darkened(0.68), col, 10)
	elif can_buy:
		_talent_upgrade_btn.text = "★ 升级天赋 · 消耗 %d 勇气" % cost
		_talent_upgrade_btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
		_apply_btn_style(_talent_upgrade_btn, Color(0.76, 0.36, 0.12), Color(1.0, 0.82, 0.30), 10)
	else:
		_talent_upgrade_btn.text = "勇气不足 · 升级需 %d 勇气（当前 %d）" % [cost, GameData.valor_points]
		_talent_upgrade_btn.add_theme_color_override("font_color", Color(0.64, 0.64, 0.72))
		_apply_btn_style(_talent_upgrade_btn, Color(0.14, 0.13, 0.19), Color(0.32, 0.30, 0.40), 10)

func _get_legendary_icon(lid: String, slot_name: String) -> Texture2D:
	if slot_name == "weapon":
		return ArtAssets.get_weapon_sprite(lid)
	match lid:
		"bulwark_azzinoth":
			return ArtAssets.spr_shield_prot
		"deathbringers_will":
			return ArtAssets.icon_bladestorm
		"grim_toll":
			return ArtAssets.icon_execute
	return ArtAssets.spr_shield_prot

func _rebuild_legendary_slot_list(container: VBoxContainer, slot_name: String, equipped_id: String) -> void:
	for c in container.get_children():
		container.remove_child(c)
		c.queue_free()
	for item in GameData.get_legendaries_by_slot(slot_name):
		var lid: String = item["id"]
		var unlocked := GameData.unlocked_legendaries.has(lid)
		var equipped := (lid == equipped_id)
		var is_new := unlocked and GameData.unseen_legendaries.has(lid)
		var leg_col: Color = GameData.LEGENDARY_QUALITY_COLOR
		var build_tag: String = str(item.get("build_tag", "传奇"))
		var stars := GameData.get_legendary_stars(lid)
		var ilvl := GameData.get_legendary_ilvl(lid)
		var shards := GameData.get_legendary_shards(lid)
		var stat_pct := int(round((GameData.get_legendary_stat_mult(lid) - 1.0) * 100.0))

		var card := PanelContainer.new()
		var border_col := leg_col.lightened(0.18) if (equipped or is_new) else (Color(0.46, 0.36, 0.24) if unlocked else Color(0.26, 0.24, 0.30))
		var bg_col := Color(0.22, 0.15, 0.08, 0.96) if equipped else (Color(0.19, 0.14, 0.09, 0.96) if is_new else (Color(0.13, 0.12, 0.18, 0.96) if unlocked else Color(0.09, 0.09, 0.13, 0.95)))
		var csb := _make_box_style(bg_col, border_col, 10)
		if equipped:
			csb.border_width_left = 5
		csb.content_margin_left = 8
		csb.content_margin_right = 8
		csb.content_margin_top = 7
		csb.content_margin_bottom = 7
		card.add_theme_stylebox_override("panel", csb)
		container.add_child(card)

		var card_v := VBoxContainer.new()
		card_v.add_theme_constant_override("separation", 5)
		card.add_child(card_v)

		# 上半区：整行点击装备（图标 + 名称/星级/装等 + 基础特效描述）
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 70)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = ""
		if unlocked:
			var b_norm := _make_box_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 8)
			b_norm.border_width_left = 0
			b_norm.border_width_right = 0
			b_norm.border_width_top = 0
			b_norm.border_width_bottom = 0
			var b_hov := _make_box_style(Color(1.0, 0.82, 0.34, 0.08), Color(0.0, 0.0, 0.0, 0.0), 8)
			b_hov.border_width_left = 0
			b_hov.border_width_right = 0
			b_hov.border_width_top = 0
			b_hov.border_width_bottom = 0
			var b_prs := _make_box_style(Color(0.0, 0.0, 0.0, 0.18), Color(0.0, 0.0, 0.0, 0.0), 8)
			b_prs.border_width_left = 0
			b_prs.border_width_right = 0
			b_prs.border_width_top = 0
			b_prs.border_width_bottom = 0
			btn.add_theme_stylebox_override("normal", b_norm)
			btn.add_theme_stylebox_override("hover", b_hov)
			btn.add_theme_stylebox_override("pressed", b_prs)
			var lid_cap: String = lid
			btn.pressed.connect(func():
				SfxManager.play("ui_click", 0.03, -1.0)
				if slot_name == "weapon":
					GameData.equipped_weapon_id = lid_cap
				else:
					GameData.equipped_trinket_id = lid_cap
				GameData.mark_legendary_seen(lid_cap)
				GameData.save_progress()
				if arena != null:
					arena.sync_loadout_preview()
				_refresh_armory_ui()
			)
		else:
			btn.disabled = true
			var b_dis := _make_box_style(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 8)
			b_dis.border_width_left = 0
			b_dis.border_width_right = 0
			b_dis.border_width_top = 0
			b_dis.border_width_bottom = 0
			btn.add_theme_stylebox_override("disabled", b_dis)
		card_v.add_child(btn)

		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 2
		row.offset_top = 2
		row.offset_right = -2
		row.offset_bottom = -2
		row.add_theme_constant_override("separation", 9)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)

		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(52, 52)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fsb := _make_box_style(Color(0.06, 0.05, 0.09, 0.96), leg_col if unlocked else Color(0.32, 0.28, 0.24), 8)
		fsb.content_margin_left = 4
		fsb.content_margin_right = 4
		fsb.content_margin_top = 4
		fsb.content_margin_bottom = 4
		frame.add_theme_stylebox_override("panel", fsb)
		row.add_child(frame)

		var icon_tr := TextureRect.new()
		icon_tr.texture = _get_legendary_icon(lid, slot_name)
		icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tr.modulate = Color.WHITE if unlocked else Color(0.42, 0.42, 0.48, 0.85)
		icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(icon_tr)

		var text_v := VBoxContainer.new()
		text_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_v.add_theme_constant_override("separation", 2)
		text_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text_v)

		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 5)
		title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_v.add_child(title_row)

		var title_l := Label.new()
		title_l.text = ("%s %d★" % [str(item["name"]), stars]) if unlocked else str(item["name"])
		title_l.add_theme_font_size_override("font_size", 14)
		title_l.add_theme_color_override("font_color", leg_col.lightened(0.24) if equipped else (leg_col.lightened(0.10) if unlocked else Color(0.64, 0.60, 0.62)))
		title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(title_l)

		var tag_pill := PanelContainer.new()
		tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tsb := _make_box_style(Color(0.08, 0.08, 0.12, 0.92), Color(0.42, 0.40, 0.48, 0.85), 5)
		tsb.content_margin_left = 5
		tsb.content_margin_right = 5
		tsb.content_margin_top = 1
		tsb.content_margin_bottom = 1
		tag_pill.add_theme_stylebox_override("panel", tsb)
		var tag_lbl := Label.new()
		tag_lbl.text = ("装%d" % ilvl) if unlocked else build_tag
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56) if unlocked else Color(0.56, 0.56, 0.64))
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_pill.add_child(tag_lbl)
		title_row.add_child(tag_pill)

		var status_l := Label.new()
		status_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_l.add_theme_font_size_override("font_size", 11)
		if unlocked:
			var stat_name := "攻" if slot_name == "weapon" else "血"
			var pct_s := (" +%d%%%s" % [stat_pct, stat_name]) if stat_pct > 0 else ""
			if equipped:
				status_l.text = "★已装备%s" % pct_s
				status_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
			elif is_new:
				status_l.text = "★新解锁%s" % pct_s
				status_l.add_theme_color_override("font_color", Color(0.46, 0.98, 1.0))
			else:
				status_l.text = "点击装备%s" % pct_s
				status_l.add_theme_color_override("font_color", Color(0.78, 0.76, 0.82))
		else:
			status_l.text = "Boss 掉落"
			status_l.add_theme_color_override("font_color", Color(0.56, 0.56, 0.64))
		status_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(status_l)

		var desc_l := Label.new()
		desc_l.text = str(item["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", Color(0.88, 0.87, 0.92) if unlocked else Color(0.54, 0.54, 0.62))
		desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_v.add_child(desc_l)

		# 下半区：3★/5★ 质变预览 + 独立升星按钮（避免按钮嵌套）
		var star_row := HBoxContainer.new()
		star_row.add_theme_constant_override("separation", 8)
		card_v.add_child(star_row)

		var bp_v := VBoxContainer.new()
		bp_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bp_v.add_theme_constant_override("separation", 2)
		star_row.add_child(bp_v)

		var s3_l := Label.new()
		var s3_on := unlocked and stars >= 3
		s3_l.text = ("%s%s" % ["✓ " if s3_on else "· ", str(item.get("star3_desc", ""))])
		s3_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s3_l.add_theme_font_size_override("font_size", 10)
		s3_l.add_theme_color_override("font_color", Color(0.42, 0.96, 0.58) if s3_on else Color(0.64, 0.62, 0.72))
		bp_v.add_child(s3_l)

		var s5_l := Label.new()
		var s5_on := unlocked and stars >= 5
		s5_l.text = ("%s%s" % ["✓ " if s5_on else "· ", str(item.get("star5_desc", ""))])
		s5_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		s5_l.add_theme_font_size_override("font_size", 10)
		s5_l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34) if s5_on else Color(0.58, 0.56, 0.66))
		bp_v.add_child(s5_l)

		if unlocked:
			var req := GameData.get_legendary_star_req(lid)
			if bool(req["maxed"]):
				var max_l := Label.new()
				max_l.text = "★ 满星 5★"
				max_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				max_l.add_theme_font_size_override("font_size", 12)
				max_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
				star_row.add_child(max_l)
			else:
				var can_up := GameData.can_star_up_legendary(lid)
				var star_btn := Button.new()
				star_btn.custom_minimum_size = Vector2(114, 38)
				star_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				star_btn.focus_mode = Control.FOCUS_NONE
				star_btn.disabled = not can_up
				star_btn.add_theme_font_size_override("font_size", 10)
				star_btn.text = "★ 升至 %d★\n碎%d/%d · 勇%d" % [stars + 1, shards, int(req["shards"]), int(req["valor"])]
				if can_up:
					_apply_btn_style(star_btn, Color(0.74, 0.36, 0.10), Color(1.0, 0.84, 0.32), 8)
				else:
					_apply_btn_style(star_btn, Color(0.14, 0.13, 0.20), Color(0.36, 0.34, 0.44), 8)
				var lid_up: String = lid
				star_btn.pressed.connect(func():
					if GameData.try_star_up_legendary(lid_up):
						SfxManager.play("anima", 0.04, 1.5)
						if arena != null:
							arena.sync_loadout_preview()
						_refresh_armory_ui()
				)
				star_row.add_child(star_btn)

func show_tip(message: String) -> void:
	_tip_label.text = message
	_tip_panel.visible = true
	_tip_timer = 3.2

func _get_vp_h() -> float:
	var vp := get_viewport()
	if vp == null:
		return GameData.VIEWPORT_HEIGHT
	var r := vp.get_visible_rect().size
	return maxf(GameData.VIEWPORT_HEIGHT, r.y)

func _detect_safe_insets() -> void:
	var top_px := 0.0
	var bot_px := 0.0
	if OS.has_feature("web"):
		var w_raw: Variant = JavaScriptBridge.eval("window.innerWidth || 540")
		var css_w := maxf(320.0, float(w_raw) if (w_raw is int or w_raw is float) else 540.0)
		var scale_to_vp := GameData.VIEWPORT_WIDTH / css_w
		var sat_raw: Variant = JavaScriptBridge.eval("parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--sat')) || 0")
		var sab_raw: Variant = JavaScriptBridge.eval("parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--sab')) || 0")
		if sat_raw is int or sat_raw is float:
			top_px = clampf(float(sat_raw) * scale_to_vp, 0.0, 56.0)
		if sab_raw is int or sab_raw is float:
			bot_px = clampf(float(sab_raw) * scale_to_vp, 0.0, 44.0)
	else:
		var win_sz := DisplayServer.window_get_size()
		var safe_rect := DisplayServer.get_display_safe_area()
		if win_sz.x > 0 and win_sz.y > 0 and safe_rect.size.y > 0 and safe_rect.size.y < win_sz.y:
			var sc := GameData.VIEWPORT_WIDTH / float(win_sz.x)
			top_px = clampf(float(safe_rect.position.y) * sc, 0.0, 56.0)
			bot_px = clampf(float(win_sz.y - (safe_rect.position.y + safe_rect.size.y)) * sc, 0.0, 44.0)
	_safe_top_inset = top_px
	_safe_bot_inset = bot_px

func _get_anima_target_y() -> float:
	var vp_h := _get_vp_h() - _safe_bot_inset
	return (vp_h - 480.0) if _anima_elevated else (vp_h - 368.0)

func _apply_viewport_layout() -> void:
	var vp_h := _get_vp_h()
	if absf(vp_h - _last_vp_h) < 1.0:
		return
	_last_vp_h = vp_h
	_detect_safe_insets()
	var top_in := _safe_top_inset
	var bot_in := _safe_bot_inset
	var extra_h := maxf(0.0, vp_h - GameData.VIEWPORT_HEIGHT) - bot_in

	# 0. 顶部刘海/灵动岛安全区适配
	if _top_grad != null:
		_top_grad.position = Vector2(0.0, 0.0)
		_top_grad.size = Vector2(540.0, 128.0 + top_in)
	if _lbl_loadout != null:
		_lbl_loadout.position = Vector2(16.0, 68.0 + top_in)
	if _anima_strip != null:
		_anima_strip.position = Vector2(14.0, 90.0 + top_in)
	if _boss_box != null:
		_boss_box.position = Vector2(28.0, 118.0 + top_in)
	if _title_crest_box != null:
		_title_crest_box.position = Vector2(24.0, 48.0 + top_in)

	# 1. 底部战斗热区紧贴屏幕底边（兼顾安全区，全面屏单手拇指自然落位，彻底消除底栏穿帮）
	if _bottom_grad != null:
		_bottom_grad.position = Vector2(0.0, 646.0 + extra_h)
		_bottom_grad.size = Vector2(540.0, 330.0 + bot_in)
	if _btn_execute != null:
		_btn_execute.position = Vector2(216.0, 602.0 + extra_h)
	if _hp_bar != null:
		_hp_bar.position = Vector2(18.0, 720.0 + extra_h)
	if _rage_bar != null:
		_rage_bar.position = Vector2(18.0, 746.0 + extra_h)
	if _pause_badge != null:
		_pause_badge.position = Vector2(115.0, maxf(260.0, vp_h * 0.45 - 24.0))
	_layout_skill_arc()

	# 2. 标题页底部战备卡与开战大键贴底对齐，消除全面屏下方大块死黑留白
	if _title_bot_veil != null:
		_title_bot_veil.position = Vector2(0.0, 540.0 + extra_h)
		_title_bot_veil.size = Vector2(540.0, 436.0 + bot_in)
	if _title_summary_card != null:
		_title_summary_card.position = Vector2(32.0, 588.0 + extra_h)
	if _title_start_btn != null:
		_title_start_btn.position = Vector2(32.0, 718.0 + extra_h)
	if _title_sec_row != null:
		_title_sec_row.position = Vector2(32.0, 800.0 + extra_h)
	if _title_hint_lbl != null:
		_title_hint_lbl.position = Vector2(24.0, 872.0 + extra_h)

	# 3. 战备库与结算弹窗按当前视口高度垂直居中
	if _armory_panel != null:
		_armory_panel.position = Vector2(16.0, maxf(24.0 + top_in, (vp_h - _armory_panel.size.y) * 0.5))
	if _result_panel != null:
		_result_panel.position = Vector2(32.0, maxf(48.0 + top_in, (vp_h - _result_panel.size.y) * 0.5))

func _layout_skill_arc() -> void:
	var top_in := _safe_top_inset
	var extra_h := maxf(0.0, _get_vp_h() - GameData.VIEWPORT_HEIGHT) - _safe_bot_inset

	# 底部 4 技能键单手拇指弧度排列（左手模式镜像翻转）
	var xs := [18.0, 147.0, 277.0, 406.0]
	var ys := [816.0 + extra_h, 788.0 + extra_h, 788.0 + extra_h, 816.0 + extra_h]
	var order: Array[Button] = [_btn_charge, _btn_bladestorm, _btn_leap, _btn_reflect]
	if left_handed:
		order.reverse()
	for i in range(4):
		order[i].position = Vector2(xs[i], ys[i])
		order[i].size = Vector2(116, 116)
	if _leap_cancel_badge != null:
		var cancel_x := 402.0 if left_handed else 18.0
		_leap_cancel_badge.position = Vector2(cancel_x, 668.0 + extra_h)

	# 顶部功能栏、菜单抽屉、连击角标与标题音量键全对称镜像适配左手单手握持
	if left_handed:
		if _btn_more != null:
			_btn_more.position = Vector2(12.0, 16.0 + top_in)
		if _btn_mute != null:
			_btn_mute.position = Vector2(66.0, 16.0 + top_in)
		if _btn_armory != null:
			_btn_armory.position = Vector2(132.0, 16.0 + top_in)
		if _timer_pill != null:
			_timer_pill.position = Vector2(208.0, 15.0 + top_in)
		if _key_crest != null:
			_key_crest.position = Vector2(310.0, 12.0 + top_in)
		if _more_drawer != null:
			_more_drawer.position = Vector2(12.0, 66.0 + top_in)
		if _combo_panel != null:
			_combo_panel.position.x = 12.0
		if _title_mute_btn != null:
			_title_mute_btn.position = Vector2(16.0, 16.0 + top_in)
	else:
		if _key_crest != null:
			_key_crest.position = Vector2(12.0, 12.0 + top_in)
		if _timer_pill != null:
			_timer_pill.position = Vector2(236.0, 15.0 + top_in)
		if _btn_armory != null:
			_btn_armory.position = Vector2(340.0, 16.0 + top_in)
		if _btn_mute != null:
			_btn_mute.position = Vector2(414.0, 16.0 + top_in)
		if _btn_more != null:
			_btn_more.position = Vector2(480.0, 16.0 + top_in)
		if _more_drawer != null:
			_more_drawer.position = Vector2(372.0, 66.0 + top_in)
		if _combo_panel != null:
			_combo_panel.position.x = 368.0
		if _title_mute_btn != null:
			_title_mute_btn.position = Vector2(458.0, 16.0 + top_in)

func _toggle_hand_mode() -> void:
	left_handed = not left_handed
	GameData.left_handed = left_handed
	GameData.save_progress()
	_btn_hand.text = "手型：左手" if left_handed else "手型：右手"
	_layout_skill_arc()

func _toggle_mute() -> void:
	var mode_txt := SfxManager.cycle_audio_mode()
	_btn_mute.text = mode_txt
	if _title_mute_btn != null:
		_title_mute_btn.text = mode_txt

func _pop_modal(panel: PanelContainer) -> void:
	panel.visible = true
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.90, 0.90)
	panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)

# ======================== 大跳点按 / 拖拽全向撤退 / 显式取消区 ========================

func _reset_leap_pointer() -> void:
	_leap_pointer_down = false
	_leap_drag_active = false
	_leap_moved_far = false
	_leap_in_cancel = false
	_leap_press_elapsed = 0.0
	if _leap_cancel_badge != null:
		_leap_cancel_badge.visible = false
	if arena != null:
		arena.cancel_leap_aim()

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
				# 支持过房预输入与 CD 末期 0.18s 输入缓冲
				arena.commit_leap(false, true)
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
			var over_cancel_badge := _leap_cancel_badge != null and _leap_cancel_badge.visible and _leap_cancel_badge.get_global_rect().grow(14.0).has_point(mm.global_position)
			_leap_in_cancel = (_leap_moved_far and delta.length() < 36.0) or over_cancel_badge
			arena.update_leap_aim_offset(delta, _leap_in_cancel)

func _finish_leap_pointer() -> void:
	_leap_pointer_down = false
	var was_drag := _leap_drag_active
	_leap_drag_active = false
	_leap_moved_far = false
	_leap_in_cancel = false
	if _leap_cancel_badge != null:
		_leap_cancel_badge.visible = false
	if arena != null:
		arena.commit_leap(was_drag)

func _input(event: InputEvent) -> void:
	if _leap_pointer_down and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_finish_leap_pointer()

# ======================== 弹窗展示 ========================

func show_anima_choices(options: Array, heading: String = "★ 流派心能 · 轻点即生效") -> void:
	if options.is_empty():
		return
	_set_more_drawer(false)
	_anima_active = true
	_anima_elevated = (_btn_execute != null and _btn_execute.visible)
	_anima_timer = _anima_duration
	_anima_pending_ids.clear()
	if _anima_heading_lbl != null:
		_anima_heading_lbl.text = heading
	if _anima_timer_lbl != null:
		_anima_timer_lbl.text = "%ds 自动选" % int(ceilf(_anima_timer))

	for child in _anima_cards_box.get_children():
		_anima_cards_box.remove_child(child)
		child.queue_free()

	for idx in range(options.size()):
		var opt: Dictionary = options[idx]
		var arch_id: String = str(opt.get("archetype", "whirlwind"))
		var meta: Dictionary = GameData.ARCHETYPE_META.get(arch_id, {"short_label": "战士", "color": Color.WHITE})
		var accent: Color = meta["color"]
		var chosen_id: String = str(opt["id"])
		_anima_pending_ids.append(chosen_id)

		# 极简一行可扫读的悬浮流派卡：左侧流派彩条 + 鎏金卡名 + 6~9字核心效果（首卡标明默认自动选）
		var card_btn := Button.new()
		card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_btn.custom_minimum_size = Vector2(0, 74)
		card_btn.focus_mode = Control.FOCUS_NONE
		card_btn.text = ""
		var card_sb := _make_box_style(Color(0.12, 0.11, 0.18, 0.96), accent, 10)
		card_sb.border_width_left = 4
		card_sb.content_margin_left = 8
		card_sb.content_margin_right = 6
		card_sb.content_margin_top = 6
		card_sb.content_margin_bottom = 6
		var card_hover := card_sb.duplicate() as StyleBoxFlat
		card_hover.bg_color = Color(0.18, 0.16, 0.27, 0.98)
		card_hover.border_color = accent.lightened(0.24)
		var card_press := card_sb.duplicate() as StyleBoxFlat
		card_press.bg_color = Color(0.08, 0.07, 0.13, 0.96)
		card_btn.add_theme_stylebox_override("normal", card_sb)
		card_btn.add_theme_stylebox_override("hover", card_hover)
		card_btn.add_theme_stylebox_override("pressed", card_press)

		var inner := VBoxContainer.new()
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 10
		inner.offset_top = 5
		inner.offset_right = -6
		inner.offset_bottom = -5
		inner.add_theme_constant_override("separation", 2)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_btn.add_child(inner)

		var arch_tag := Label.new()
		var key_tags := ["[Z]", "[X]", "[C]"]
		var k_hint: String = key_tags[idx] if idx < key_tags.size() else ""
		arch_tag.text = ("◆ %s·默认 %s" % [str(meta.get("short_label", "战士")), k_hint]) if idx == 0 else ("◆ %s %s" % [str(meta.get("short_label", "战士")), k_hint])
		arch_tag.add_theme_font_size_override("font_size", 10)
		arch_tag.add_theme_color_override("font_color", accent.lightened(0.18))
		arch_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(arch_tag)

		var card_title := Label.new()
		card_title.text = str(opt["name"])
		card_title.add_theme_font_size_override("font_size", 14)
		card_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
		card_title.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.06, 0.95))
		card_title.add_theme_constant_override("outline_size", 2)
		card_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(card_title)

		var card_short := Label.new()
		card_short.text = str(opt.get("short", opt["desc"]))
		card_short.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_short.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_short.add_theme_font_size_override("font_size", 11)
		card_short.add_theme_color_override("font_color", Color(0.88, 0.87, 0.94))
		card_short.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(card_short)

		card_btn.pressed.connect(func():
			_pick_quick_anima(chosen_id)
		)
		_anima_cards_box.add_child(card_btn)

	# 底部拇指热区平滑淡入（绝不冻结画面、不遮挡 Boss 与顶部横幅，且仅做透明度渐变不与 _process 争抢 Y 坐标）
	var target_y := _get_anima_target_y()
	_anima_panel.visible = true
	_anima_panel.scale = Vector2.ONE
	_anima_panel.position = Vector2(14.0, target_y + 14.0)
	_anima_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tw := create_tween()
	tw.tween_property(_anima_panel, "modulate:a", 1.0, 0.18)

func _pick_quick_anima(chosen_id: String) -> void:
	if not _anima_active:
		return
	SfxManager.play("ui_click", 0.03, 0.0)
	_dismiss_quick_anima()
	anima_picked.emit(chosen_id)

func _dismiss_quick_anima() -> void:
	_anima_active = false
	_anima_elevated = false
	_anima_timer = 0.0
	_anima_pending_ids.clear()
	if _anima_panel != null:
		_anima_panel.visible = false

func show_victory(summary: Dictionary) -> void:
	_set_more_drawer(false)
	_reset_leap_pointer()
	_dismiss_quick_anima()
	_modal_backdrop.visible = true
	_armory_panel.visible = false
	_pop_modal(_result_panel)

	var key_lv: int = summary["key_level"]
	var up: int = summary["upgrade"]
	var next_k: int = summary["next_key"]
	_pending_next_key = next_k
	_pending_retry_key = key_lv

	var drop_info: Dictionary = summary.get("drop_info", {})
	var drop_item: Dictionary = drop_info.get("item", summary.get("dropped_legendary", {}))
	var drop_line := ""
	_result_armory_default_tab = "talents"
	if not drop_item.is_empty():
		var d_name := str(drop_item.get("name", "传奇"))
		var d_ilvl := int(drop_info.get("ilvl", GameData.BASE_LEGENDARY_ILVL))
		if bool(drop_info.get("is_new", false)):
			drop_line = "\n★ Boss 掉落新传奇：【%s】装等 %d (1★)！★" % [d_name, d_ilvl]
			_result_armory_default_tab = "loadout"
		else:
			var up_tag := " ↑" if bool(drop_info.get("ilvl_up", false)) else ""
			var sh_gain := int(drop_info.get("shards_gained", 0))
			var sh_tot := int(drop_info.get("total_shards", 0))
			var conv_v := int(drop_info.get("converted_valor", 0))
			if conv_v > 0:
				drop_line = "\n★ 掉落【%s】装等 %d%s · 已满星折算 +%d 勇气" % [d_name, d_ilvl, up_tag, conv_v]
			else:
				var star_hint := " · 可升星!" if GameData.can_star_up_any_legendary() else ""
				drop_line = "\n★ 掉落【%s】装等 %d%s · 碎片 +%d (共%d)%s" % [d_name, d_ilvl, up_tag, sh_gain, sh_tot, star_hint]
				if GameData.can_star_up_any_legendary():
					_result_armory_default_tab = "loadout"

	var unlocked_glyphs: Array = summary.get("unlocked_glyphs", [])
	var glyph_line := ""
	if not unlocked_glyphs.is_empty():
		var g_names: Array[String] = []
		for g in unlocked_glyphs:
			g_names.append(str(g["name"]))
		glyph_line = "\n★ 解锁新铭文：%s（已自动装配）" % "、".join(g_names)
		if _result_armory_default_tab == "talents":
			_result_armory_default_tab = "glyphs"

	var rank_info: Dictionary = summary.get("rank_info", GameData.get_mythic_rank_info())
	var score_delta := int(summary.get("score_delta", 0))
	var delta_str := (" (+%d↑)" % score_delta) if score_delta > 0 else ""
	var next_boss := GameData.get_boss_variant_for_key(next_k)
	var next_affix := GameData.get_affix_for_key(next_k)
	var next_affix_tag := ""
	if int(next_affix.get("tier_count", 0)) >= 3:
		next_affix_tag = " [三词缀]"
	elif int(next_affix.get("tier_count", 0)) == 2:
		next_affix_tag = " [双词缀]"

	_result_title.text = "★ M+%d 通关！钥匙 +%d ★" % [key_lv, up]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	_result_stats.text = (
		"击败首领：%s  |  耗时：%s\n" +
		"大秘境评分：%d%s · %s\n" +
		"最高评价：%s (%d连击)  |  历史最高：M+%d\n" +
		"奖励勇气：+%d（当前 %d）\n" +
		"下层预告：M+%d · %s%s（%s）" +
		"%s%s\n\n" +
		"击杀：%d  |  打断：%d  |  盾反：%d  |  斩杀：%d"
	) % [
		str(summary.get("boss_name", "守关 Boss")),
		_format_time(float(summary["elapsed"])),
		int(rank_info.get("score", GameData.get_mythic_rating())),
		delta_str,
		str(rank_info.get("title", "新晋勇士")),
		str(summary.get("max_style_grade", "D")),
		int(summary.get("max_combo", 0)),
		int(summary.get("highest_key", GameData.highest_key_cleared)),
		int(summary.get("valor_earned", 0)),
		int(summary.get("valor_total", GameData.valor_points)),
		next_k,
		str(next_affix["name"]),
		next_affix_tag,
		str(next_boss["name"]),
		drop_line,
		glyph_line,
		int(summary["kills"]),
		int(summary["interrupts"]),
		int(summary["perfect_reflects"]),
		int(summary["executes"]),
	]
	_result_primary_btn.text = "挑战 M+%d 钥匙" % next_k
	_result_secondary_btn.text = "重打 M+%d" % key_lv
	_result_secondary_btn.visible = true

func show_defeat(summary: Dictionary) -> void:
	_set_more_drawer(false)
	_reset_leap_pointer()
	_dismiss_quick_anima()
	_modal_backdrop.visible = true
	_armory_panel.visible = false
	_result_armory_default_tab = "talents"
	_pop_modal(_result_panel)

	var key_lv: int = summary["key_level"]
	var step_down_key := maxi(1, key_lv - 1)
	_pending_next_key = key_lv
	_pending_retry_key = step_down_key

	var unlocked_glyphs: Array = summary.get("unlocked_glyphs", [])
	var glyph_line := ""
	if not unlocked_glyphs.is_empty():
		var g_names: Array[String] = []
		for g in unlocked_glyphs:
			g_names.append(str(g["name"]))
		glyph_line = "\n★ 本局解锁铭文：%s（已自动装配）\n" % "、".join(g_names)
		_result_armory_default_tab = "glyphs"

	_result_title.text = "战死于 M+%d · 房 %d" % [key_lv, int(summary["room"])]
	_result_title.add_theme_color_override("font_color", Color(1.0, 0.32, 0.34))
	_result_stats.text = (
		"坚持时间：%s  |  最高评价：%s（%d 连击）\n" +
		"获得勇气：+%d（当前 %d）\n" +
		"%s\n" +
		"击杀：%d  |  打断：%d  |  盾反：%d  |  斩杀：%d\n\n" +
		"提示：可在【战备库】给传奇升星、换技能铭文或点天赋/巅峰！"
	) % [
		_format_time(float(summary["elapsed"])),
		str(summary.get("max_style_grade", "D")),
		int(summary.get("max_combo", 0)),
		int(summary.get("valor_earned", 0)),
		int(summary.get("valor_total", GameData.valor_points)),
		glyph_line,
		int(summary["kills"]),
		int(summary["interrupts"]),
		int(summary["perfect_reflects"]),
		int(summary["executes"]),
	]
	_result_primary_btn.text = "再战 M+%d" % key_lv
	_result_secondary_btn.text = "降级打 M+%d (%s)" % [step_down_key, str(GameData.get_affix_for_key(step_down_key).get("name", "常规"))]
	_result_secondary_btn.visible = key_lv > 1

func hide_modals() -> void:
	_set_more_drawer(false)
	_reset_leap_pointer()
	_modal_backdrop.visible = false
	_dismiss_quick_anima()
	_armory_panel.visible = false
	_result_panel.visible = false
	_reopen_result_after_armory = false
	_opened_armory_from_title = false

# ======================== 每帧刷新 HUD ========================

func _process(delta: float) -> void:
	if arena == null:
		return
	_apply_viewport_layout()
	_pulse_t += delta * 7.0

	if _armory_panel != null and _armory_panel.visible and _armory_tab == "talents" and not _talent_paragon_mode:
		for n_btn in _talent_node_btns.values():
			(n_btn as UiWidgets.TalentNodeButton).tick_pulse(delta)

	var in_title := (arena.phase == CombatArena.RunPhase.TITLE)
	var hide_combat_hud := in_title or (arena.phase == CombatArena.RunPhase.ARMORY and _opened_armory_from_title)
	_combat_hud_root.visible = not hide_combat_hud
	_title_overlay.visible = in_title

	var w := arena.warrior
	var spec_name: String = str(GameData.get_spec_by_id(w.spec_id).get("name", "武器战"))
	var w_short: String = str(GameData.get_legendary_by_id(w.weapon_id).get("short_name", "无武器"))
	var t_short: String = str(GameData.get_legendary_by_id(w.trinket_id).get("short_name", "无饰品"))
	var w_stars := GameData.get_legendary_stars(w.weapon_id)
	var t_stars := GameData.get_legendary_stars(w.trinket_id)

	if in_title:
		var best_str := ("M+%d" % GameData.highest_key_cleared) if GameData.highest_key_cleared > 0 else "未通关"
		var boss_info := GameData.get_boss_variant_for_key(arena.key_level)
		var affix_name: String = str(arena.current_affix.get("name", "常规"))
		var rank_info := GameData.get_mythic_rank_info()
		var p_lv := GameData.get_paragon_total_level()
		var p_str := (" · 巅峰%d" % p_lv) if p_lv > 0 else ""
		_title_loadout_lbl.text = "%s · %s%d★ + %s%d★%s" % [spec_name, w_short, w_stars, t_short, t_stars, p_str]
		_title_record_lbl.text = "%s(%d分) | 最高 %s | 勇气 %d | 铭文 %d/8" % [str(rank_info["title"]), int(rank_info["score"]), best_str, GameData.valor_points, GameData.unlocked_glyphs.size()]
		if _title_key_lbl != null:
			_title_key_lbl.text = "M+%d · %s · %s" % [arena.key_level, affix_name, str(boss_info["name"])]
			_title_key_lbl.add_theme_color_override("font_color", arena.current_affix.get("color", Color(1.0, 0.88, 0.48)))
		if _title_key_prev_btn != null:
			_title_key_prev_btn.disabled = (arena.key_level <= 1)
		if _title_key_next_btn != null:
			_title_key_next_btn.disabled = (arena.key_level >= GameData.max_key_unlocked)
		_title_start_btn.text = "★ 开始冲锋 · 挑战 M+%d (%s) ★" % [arena.key_level, affix_name]
		if _title_armory_btn != null:
			if GameData.has_unseen_legendary():
				_title_armory_btn.text = "◆ 战备库 · 新传奇!"
			elif GameData.has_unseen_glyph():
				_title_armory_btn.text = "◆ 战备库 · 新铭文!"
			elif GameData.can_star_up_any_legendary():
				_title_armory_btn.text = "◆ 战备库 · 可升星!"
			else:
				_title_armory_btn.text = "◆ 传奇 / 铭文 / 评分"
		if GameData.are_all_talents_maxed():
			_title_talent_btn.text = ("★ 巅峰 Lv.%d · 可升" % p_lv) if GameData.can_upgrade_paragon() else ("★ 巅峰 Lv.%d" % p_lv)
		else:
			_title_talent_btn.text = "★ 天赋树 · 可升级" if GameData.can_upgrade_any_talent() else "★ 天赋 & 巅峰"
		if _title_mute_btn != null:
			_title_mute_btn.text = SfxManager.get_audio_mode_label()
		var t_pulse := 1.0 + sin(_pulse_t * 0.55) * 0.015
		_title_start_btn.pivot_offset = _title_start_btn.size * 0.5
		_title_start_btn.scale = Vector2(t_pulse, t_pulse)
		return

	if _tip_timer > 0.0:
		_tip_timer -= delta
		if _tip_timer <= 0.0:
			_tip_panel.visible = false

	if _leap_pointer_down and not _leap_drag_active:
		_leap_press_elapsed += delta
		if _leap_press_elapsed >= 0.14 and arena.can_use_leap():
			_leap_drag_active = true
			arena.begin_leap_aim()

	if _leap_cancel_badge != null:
		_leap_cancel_badge.visible = arena.is_aiming_leap
		if arena.is_aiming_leap:
			var csb := _leap_cancel_badge.get_theme_stylebox("panel") as StyleBoxFlat
			if csb != null:
				csb.bg_color = Color(0.68, 0.14, 0.18, 0.98) if arena.leap_aim_canceled else Color(0.28, 0.10, 0.14, 0.90)
				csb.border_color = Color(1.0, 0.54, 0.54) if arena.leap_aim_canceled else Color(0.92, 0.34, 0.36)

	_lbl_key.text = "M+%d · %s" % [arena.key_level, arena.current_affix.get("name", "常规")]
	_lbl_key.add_theme_color_override("font_color", arena.current_affix.get("color", Color.WHITE))
	_lbl_room.text = _format_room_pips(arena.current_room)

	# 区分【新传奇 / 新铭文 / 传奇可升星 / 天赋或巅峰可升级】提示，点击直达对应页签
	var armory_badge_mode := 0
	if GameData.has_unseen_legendary():
		armory_badge_mode = 4
	elif GameData.has_unseen_glyph():
		armory_badge_mode = 3
	elif GameData.can_star_up_any_legendary():
		armory_badge_mode = 2
	elif GameData.can_upgrade_any_talent() or GameData.can_upgrade_paragon():
		armory_badge_mode = 1
	if armory_badge_mode != _last_armory_badge_mode:
		_last_armory_badge_mode = armory_badge_mode
		if armory_badge_mode == 4:
			_btn_armory.text = "新传奇!"
			_btn_armory.add_theme_color_override("font_color", Color(0.46, 0.98, 1.0))
			_apply_btn_style(_btn_armory, Color(0.12, 0.28, 0.34, 0.96), Color(0.38, 0.96, 1.0), 10)
		elif armory_badge_mode == 3:
			_btn_armory.text = "新铭文!"
			_btn_armory.add_theme_color_override("font_color", Color(0.46, 0.98, 1.0))
			_apply_btn_style(_btn_armory, Color(0.14, 0.26, 0.36, 0.96), Color(0.42, 0.92, 1.0), 10)
		elif armory_badge_mode == 2:
			_btn_armory.text = "可升星!"
			_btn_armory.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
			_apply_btn_style(_btn_armory, Color(0.48, 0.24, 0.08, 0.96), Color(1.0, 0.78, 0.26), 10)
		elif armory_badge_mode == 1:
			_btn_armory.text = "巅峰★" if GameData.are_all_talents_maxed() else "天赋★"
			_btn_armory.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
			_apply_btn_style(_btn_armory, Color(0.34, 0.20, 0.42, 0.95), Color(0.96, 0.74, 0.30), 10)
		else:
			_btn_armory.text = "战备"
			_btn_armory.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68))
			_apply_btn_style(_btn_armory, Color(0.36, 0.22, 0.12, 0.94), Color(0.96, 0.74, 0.28), 10)

	var sm_cap := 8 if GameData.get_legendary_stars("shadowmourne") >= 3 else 10
	var extra_stack := (" | 灵魂 %d/%d" % [w.shadowmourne_stacks, sm_cap]) if w.weapon_id == "shadowmourne" else ""
	var bless_tag := (" | 赐福+%d%%" % (w.battle_blessing_stacks * 12)) if w.battle_blessing_stacks > 0 else ""
	_lbl_loadout.text = "%s · %s%d★ + %s%d★%s%s | 勇气 %d" % [spec_name, w_short, w_stars, t_short, t_stars, extra_stack, bless_tag, GameData.valor_points]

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
		var phase_tag := " · ★狂暴P2" if boss.boss_phase2 else ""
		_boss_name_lbl.text = "%s%s  (%d%%)" % [boss.display_name, phase_tag, int(round(boss.hp_ratio() * 100.0))]
		_boss_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.46, 0.24) if boss.boss_phase2 else Color(1.0, 0.84, 0.76))
		_boss_hp_bar.set_state(delta, boss.hp_ratio(), "%d / %d" % [int(round(boss.hp)), int(round(boss.max_hp))], 0.0, boss.hp_ratio() <= w.get_execute_threshold() or boss.boss_phase2)
		if boss.stagger_timer > 0.0:
			_boss_cast_bar.visible = true
			_boss_cast_bar.fill_color = Color(0.32, 0.92, 1.0)
			_boss_cast_bar.set_state(delta, clampf(boss.stagger_timer / 2.5, 0.0, 1.0), "★ 破防眩晕 %.1fs · 易伤 +40%% ★" % boss.stagger_timer, 0.0, true)
		elif boss.is_heavy_windup and boss.attack_windup_pending:
			_boss_cast_bar.visible = true
			_boss_cast_bar.fill_color = Color(0.42, 0.96, 1.0)
			var wprog := clampf(1.0 - boss.attack_windup / maxf(0.05, boss.attack_windup_max), 0.0, 1.0)
			_boss_cast_bar.set_state(delta, wprog, "憎恨重劈  【◆ 立刻盾反破防!】", 0.0, true)
		elif boss.is_casting:
			_boss_cast_bar.visible = true
			if boss.cast_interruptible:
				_boss_cast_bar.fill_color = Color(1.0, 0.78, 0.14)
				_boss_cast_bar.set_state(delta, clampf(boss.cast_elapsed / maxf(0.01, boss.cast_duration), 0.0, 1.0), "%s  【冲锋打断!】" % boss.cast_name, 0.0, true)
			else:
				_boss_cast_bar.fill_color = Color(0.60, 0.42, 1.0)
				var unint_tip := "【大跳躲圈!】" if boss.cast_kind == "flame_meteors" else "【不可打断 · 准备盾反!】"
				_boss_cast_bar.set_state(delta, clampf(boss.cast_elapsed / maxf(0.01, boss.cast_duration), 0.0, 1.0), "%s  %s" % [boss.cast_name, unint_tip], 0.0, true)
		elif boss.thorns_timer > 0.0:
			_boss_cast_bar.visible = true
			_boss_cast_bar.fill_color = Color(0.98, 0.34, 0.18)
			_boss_cast_bar.set_state(delta, clampf(boss.thorns_timer / 2.6, 0.0, 1.0), "铁棘反甲 %.1fs  【留技能等破防】" % boss.thorns_timer, 0.0, true)
		else:
			_boss_cast_bar.visible = false
	else:
		_boss_box.visible = false

	# 引导条自动避让顶部横幅、Boss 血条与菜单抽屉，杜绝重叠
	if _more_drawer != null and _more_drawer.visible:
		_tip_panel.visible = false
	elif _tip_panel.visible:
		var tip_y := (192.0 if (boss != null) else 126.0) + _safe_top_inset
		if _banner_panel != null and _banner_panel.visible:
			tip_y += 74.0
		_tip_panel.position.y = tip_y

	# 右侧连击与战斗评价刷新（自动避让 Boss 血条、顶部横幅与引导条，绝不三方撞车）
	if arena.combo_count >= 2 and arena.phase == CombatArena.RunPhase.FIGHTING:
		_combo_panel.visible = true
		var combo_y := (272.0 if (boss != null) else 204.0) + _safe_top_inset
		if _tip_panel != null and _tip_panel.visible:
			var tip_bottom := _tip_panel.position.y + maxf(36.0, _tip_panel.size.y)
			combo_y = maxf(combo_y, tip_bottom + 8.0)
		_combo_panel.position.y = combo_y
		var rank: Dictionary = arena.get_style_rank()
		var rank_grade: String = str(rank["grade"])
		var rank_title: String = str(rank["title"])
		var rank_color: Color = rank["color"]
		_combo_grade_lbl.text = "%s · %s" % [rank_grade, rank_title]
		_combo_grade_lbl.add_theme_color_override("font_color", rank_color)
		var rage_bonus_tag := ""
		if rank_grade == "SS":
			rage_bonus_tag = " (+16%怒气)"
		elif rank_grade == "S":
			rage_bonus_tag = " (+8%怒气)"
		_combo_count_lbl.text = "%d 连击%s" % [arena.combo_count, rage_bonus_tag]
		_combo_bar.fill_color = rank_color
		_combo_bar.set_state(delta, arena.style_score / 100.0, "", 0.0, rank_grade == "S" or rank_grade == "SS")
		var combo_sb := _combo_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if combo_sb != null:
			combo_sb.border_color = rank_color
		if rank_grade == "S" or rank_grade == "SS":
			var c_pulse := 1.0 + sin(_pulse_t * 2.2) * 0.04
			_combo_panel.scale = Vector2(c_pulse, c_pulse)
			_combo_panel.pivot_offset = _combo_panel.size * 0.5
		else:
			_combo_panel.scale = Vector2.ONE
	else:
		_combo_panel.visible = false

	# 底部双层锻铁缓降资源条更新（全宽生命 + 怒气/过载/天神下凡合一槽）
	var hp_ratio := clampf(w.hp / maxf(1.0, w.max_hp), 0.0, 1.0)
	var shield_ratio := clampf(w.shield_hp / maxf(1.0, w.max_hp), 0.0, 1.0)
	var hp_txt := ("%d (+%d) / %d" % [int(round(w.hp)), int(round(w.shield_hp)), int(round(w.max_hp))]) if w.shield_hp > 1.0 else ("%d / %d" % [int(round(w.hp)), int(round(w.max_hp))])
	_hp_bar.fill_color = Color(0.88, 0.22, 0.24) if hp_ratio < 0.30 else Color(0.20, 0.74, 0.36)
	_hp_bar.set_state(delta, hp_ratio, hp_txt, shield_ratio, hp_ratio < 0.30)

	var crit_pct := int(round(w.get_crit_chance() * 100.0))
	if w.is_avatar_active():
		_rage_bar.threshold_mark = -1.0
		_rage_bar.fill_color = Color(1.0, 0.80, 0.22)
		_rage_bar.set_state(delta, w.avatar_timer / maxf(1.0, w.avatar_max_duration), "★ 天神下凡 %.1fs · 全程过载 (暴击%d%%)" % [w.avatar_timer, crit_pct], 0.0, true)
	else:
		_rage_bar.threshold_mark = 0.80
		var rage_over := w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD
		var rage_txt := ("怒气 %d · ★过载就绪 (暴击%d%%)" % [int(round(w.rage)), crit_pct]) if rage_over else ("怒气 %d/100 (暴击 %d%%)" % [int(round(w.rage)), crit_pct])
		_rage_bar.fill_color = Color(1.0, 0.44, 0.14) if rage_over else Color(0.88, 0.24, 0.14)
		_rage_bar.set_state(delta, w.rage / 100.0, rage_txt, 0.0, rage_over)

	# 动态第 5 键：【斩杀】猩红圆环徽章（无怒气门槛，亮起即可瞬发）
	var exec_target := arena.find_execute_target()
	if exec_target != null and arena.phase == CombatArena.RunPhase.FIGHTING:
		_btn_execute.visible = true
		var ex_sub := "无视血线!" if w.free_execute_timer > 0.0 else ("连环斩杀!" if w.execute_chain_window > 0.0 else "处决!")
		_btn_execute.disabled = false
		_btn_execute.update_state(delta, "斩杀", ex_sub, 0.0, 1.0, false, true)
	else:
		_btn_execute.visible = false

	# 底部拇指区非暂停悬浮心能快捷条倒计时与防抖上浮（一旦因斩杀键出现上移，本轮选卡期间锁定高位防止点卡瞬间回弹误触）
	if _anima_active and _anima_panel != null:
		if _btn_execute != null and _btn_execute.visible:
			_anima_elevated = true
		var anima_target_y := _get_anima_target_y()
		_anima_panel.position.y = lerpf(_anima_panel.position.y, anima_target_y, clampf(delta * 12.0, 0.0, 1.0))
		if not arena.paused_by_menu and (arena.phase == CombatArena.RunPhase.FIGHTING or arena.phase == CombatArena.RunPhase.TRANSITIONING):
			_anima_timer -= delta
			var ratio := clampf(_anima_timer / maxf(0.1, _anima_duration), 0.0, 1.0)
			if _anima_timer_lbl != null:
				_anima_timer_lbl.text = "%ds 自动选" % maxi(1, int(ceilf(_anima_timer)))
			if _anima_timer_bar != null:
				_anima_timer_bar.set_state(delta, ratio, "", 0.0, _anima_timer <= 3.0)
			if _anima_timer <= 0.0 and not _anima_pending_ids.is_empty():
				_pick_quick_anima(_anima_pending_ids[0])

	# 4 枚常驻锻铁圆环技能徽章（支持真实扇形冷却扫光 & 2层充能宝石）
	var max_chg := w.get_max_charge_charges()
	var charge_display_cd := w.charge_cd if w.charge_charges == 0 else 0.0
	var has_int := _has_casting_enemy()
	var charge_sub := "打断!" if has_int else ("破盾!" if _has_shielded_enemy() else ("聚怪" if w.spec_id == "prot" else "+12怒"))
	_btn_charge.update_state(delta, "冲锋", charge_sub, charge_display_cd, GameData.CHARGE_CD, false, has_int, w.charge_charges, max_chg)

	var bs_overload := (w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD or w.is_avatar_active()) and w.bladestorm_cd <= 0.0
	_btn_bladestorm.update_state(delta, "大风车", "★过载!" if bs_overload else "顺劈", w.bladestorm_cd, w.get_bladestorm_cd_base(), false, bs_overload)

	var leap_sub := "松手取消" if arena.leap_aim_canceled else ("慢动作" if arena.is_aiming_leap else "躲避!")
	_btn_leap.update_state(delta, "大跳", leap_sub, w.leap_cd, w.get_leap_cd_base(), false, _has_telegraph_enemy() or arena.is_aiming_leap)

	var ref_hot := arena.is_reflect_window_optimal()
	var ref_sub := "完美期!" if w.is_perfect_reflect() else ("★立刻盾反!" if (ref_hot and w.reflect_cd <= 0.0) else "弹反")
	_btn_reflect.update_state(delta, "盾反", ref_sub, w.reflect_cd, w.get_reflect_cd(), false, (ref_hot and w.reflect_cd <= 0.0) or w.is_perfect_reflect())

func _format_room_pips(room_idx: int) -> String:
	var parts: Array[String] = []
	for i in range(1, 5):
		if i == 4:
			parts.append("★" if room_idx == 4 else "○")
		elif i < room_idx:
			parts.append("●")
		elif i == room_idx:
			parts.append("◆")
		else:
			parts.append("◇")
	var label := "Boss 决战" if room_idx == 4 else ("房%d/4 · 波%d/%d" % [room_idx, arena.room_wave, arena.room_max_waves])
	return "%s  %s" % [" ".join(parts), label]

func _has_casting_enemy() -> bool:
	for e in arena.enemies:
		if e.is_alive() and e.is_casting and e.cast_interruptible:
			return true
	return false

func _has_shielded_enemy() -> bool:
	for e in arena.enemies:
		if e.is_alive() and e.has_frontal_shield():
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

func _refresh_anima_strip(ids: Array[String]) -> void:
	for c in _anima_strip.get_children():
		_anima_strip.remove_child(c)
		c.queue_free()
	for id in ids:
		var info := GameData.get_anima_by_id(id)
		if info.is_empty():
			continue
		var meta: Dictionary = GameData.ARCHETYPE_META.get(info["archetype"], {"color": Color.WHITE})
		var col: Color = meta["color"]
		var anima_name: String = str(info["name"])
		var anima_desc: String = str(info["desc"])
		var pill_btn := Button.new()
		pill_btn.text = anima_name
		pill_btn.focus_mode = Control.FOCUS_NONE
		pill_btn.custom_minimum_size = Vector2(0, 24)
		pill_btn.add_theme_font_size_override("font_size", 11)
		pill_btn.add_theme_color_override("font_color", col.lightened(0.18))
		var sb := _make_box_style(Color(0.08, 0.07, 0.12, 0.88), col.darkened(0.15), 6)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		var sb_hover := sb.duplicate() as StyleBoxFlat
		sb_hover.bg_color = Color(0.16, 0.14, 0.24, 0.96)
		sb_hover.border_color = col.lightened(0.20)
		pill_btn.add_theme_stylebox_override("normal", sb)
		pill_btn.add_theme_stylebox_override("hover", sb_hover)
		pill_btn.add_theme_stylebox_override("pressed", sb_hover)
		pill_btn.pressed.connect(func():
			SfxManager.play("ui_click", 0.04, -3.0)
			show_tip("【%s】%s" % [anima_name, anima_desc])
		)
		_anima_strip.add_child(pill_btn)

# ======================== UI 样式辅助 ========================

func _make_vertical_gradient(top_col: Color, bot_col: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.colors = PackedColorArray([top_col, bot_col])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 4
	tex.height = 64
	return tex

func _make_small_icon_btn(txt: String, bg: Color = Color(0.16, 0.15, 0.22), border: Color = Color(0.50, 0.44, 0.56)) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(44, 38)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color(0.95, 0.93, 0.90))
	_apply_btn_style(b, bg, border, 10)
	return b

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
	s.shadow_color = Color(0.01, 0.008, 0.02, 0.52)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _apply_btn_style(btn: Button, bg: Color, border: Color, radius: int) -> void:
	var normal := _make_box_style(bg, border, radius)
	var hover := _make_box_style(bg.lightened(0.12), border.lightened(0.16), radius)
	var pressed := _make_box_style(bg.darkened(0.16), border, radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", _make_box_style(bg.darkened(0.45), border.darkened(0.45), radius))

func _format_time(sec: float) -> String:
	var total := int(sec)
	return "%02d:%02d" % [total / 60, total % 60]
