extends Node

## Warrior Rush 主入口：串联战斗场、竖屏单手 HUD、主标题启动与桌面调试快捷键

@onready var arena: CombatArena = $CombatArena
@onready var hud: CombatHud = $CombatHud

var _key_leap_held: bool = false
var _key_leap_aiming: bool = false
var _key_leap_elapsed: float = 0.0
var _key_leap_start_mouse: Vector2 = Vector2.ZERO

func _ready() -> void:
	hud.setup(arena)
	arena.anima_choice_requested.connect(hud.show_anima_choices)
	arena.branch_choice_requested.connect(hud.show_branch_choices)
	arena.branch_choice_resolved.connect(hud.dismiss_branch_choices)
	arena.altar_pact_requested.connect(hud.show_altar_pacts)
	arena.altar_pact_resolved.connect(hud.dismiss_altar_pacts)
	arena.run_victory.connect(hud.show_victory)
	arena.run_defeat.connect(hud.show_defeat)
	arena.tip_triggered.connect(hud.show_tip)
	arena.banner_requested.connect(hud.show_banner)
	hud.anima_picked.connect(arena.apply_selected_anima)
	hud.branch_gate_picked.connect(func(side: int): arena.choose_branch_gate(side, false))
	hud.dark_pact_picked.connect(arena.apply_dark_pact)
	hud.restart_requested.connect(_on_restart_requested)

func _on_restart_requested(next_key: int) -> void:
	_cancel_key_leap(false)
	hud.hide_modals()
	arena.start_new_run(next_key, false)

func _cancel_key_leap(show_feedback: bool = true) -> void:
	var was_aiming := _key_leap_aiming
	_key_leap_held = false
	_key_leap_aiming = false
	_key_leap_elapsed = 0.0
	if was_aiming and arena != null:
		arena.cancel_leap_aim()
		if show_feedback:
			SfxManager.play("ui_click", 0.04, -3.0)

func _process(delta: float) -> void:
	if not _key_leap_held:
		return
	if arena == null or (arena.phase != CombatArena.RunPhase.FIGHTING and arena.phase != CombatArena.RunPhase.GATE_SELECT) or arena.paused_by_menu:
		_cancel_key_leap(false)
		return
	_key_leap_elapsed += delta
	var mpos := get_viewport().get_mouse_position()
	if not _key_leap_aiming and (_key_leap_elapsed >= 0.14 or mpos.distance_to(_key_leap_start_mouse) >= 12.0):
		if arena.can_use_leap():
			_key_leap_aiming = true
			arena.begin_leap_aim()
	if _key_leap_aiming:
		arena.set_leap_aim_screen_pos(mpos)

func _input(event: InputEvent) -> void:
	# Web 端首次点击/触屏/按键时自动唤醒挂起的 AudioContext，防止开局 BGM 延迟
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed) or (event is InputEventKey and event.pressed and not event.echo):
		SfxManager.ensure_bgm_playing()

	if _key_leap_held:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_key_leap(true)
			return
		if event is InputEventKey and not event.pressed and (event.keycode == KEY_3 or event.keycode == KEY_E):
			var use_aim := _key_leap_aiming
			_key_leap_held = false
			_key_leap_aiming = false
			_key_leap_elapsed = 0.0
			if arena != null:
				arena.commit_leap(use_aim)

func _unhandled_input(event: InputEvent) -> void:
	if arena == null or arena.phase != CombatArena.RunPhase.GATE_SELECT or arena.paused_by_menu:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if arena.try_click_world_gate(mb.position):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if arena.try_click_world_gate(st.position):
				get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey

	if k.keycode == KEY_ESCAPE:
		if _key_leap_held:
			_cancel_key_leap(true)
			return
		if hud.is_gm_modal_open():
			hud.close_gm_modal()
			return
		if arena.phase == CombatArena.RunPhase.ARMORY:
			hud._close_armory()
			return
		if hud.is_menu_drawer_open():
			hud.set_menu_drawer(false)
			return
		if arena.phase == CombatArena.RunPhase.FIGHTING or arena.phase == CombatArena.RunPhase.TRANSITIONING or arena.phase == CombatArena.RunPhase.GATE_SELECT:
			hud.set_menu_drawer(true)
			return
		return

	if arena.phase == CombatArena.RunPhase.TITLE:
		if hud.is_gm_modal_open():
			return
		if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
			arena.begin_run_from_title()
		elif k.keycode == KEY_TAB:
			hud.open_armory(false, "loadout")
		return

	# 停表战前/Boss前心能 3 选 1 快捷键：1/2/3 或 Z/X/C 直接点选，屏蔽战斗按键防误触
	if arena.phase == CombatArena.RunPhase.ANIMA_SELECT:
		match k.keycode:
			KEY_1, KEY_Z:
				hud.try_pick_anima_by_index(0)
			KEY_2, KEY_X:
				hud.try_pick_anima_by_index(1)
			KEY_3, KEY_C:
				hud.try_pick_anima_by_index(2)
			KEY_F5:
				_on_restart_requested(arena.key_level)
		return

	# 分岔双门快捷键：A / Left / Z = 左门，D / Right / X = 右门
	if arena.phase == CombatArena.RunPhase.GATE_SELECT:
		if k.keycode == KEY_A or k.keycode == KEY_LEFT or k.keycode == KEY_Z:
			if hud.try_pick_gate_by_index(0):
				return
		elif k.keycode == KEY_D or k.keycode == KEY_RIGHT or k.keycode == KEY_X:
			if hud.try_pick_gate_by_index(1):
				return

	# 暗影血契坛快捷选卡：Z / X / C
	match k.keycode:
		KEY_Z:
			if hud.try_pick_pact_by_index(0):
				return
		KEY_X:
			if hud.try_pick_pact_by_index(1):
				return
		KEY_C:
			if hud.try_pick_pact_by_index(2):
				return

	match k.keycode:
		KEY_1, KEY_Q:
			arena.try_charge()
		KEY_2, KEY_W:
			arena.try_bladestorm()
		KEY_3, KEY_E:
			if arena.can_use_leap():
				_key_leap_held = true
				_key_leap_aiming = false
				_key_leap_elapsed = 0.0
				_key_leap_start_mouse = get_viewport().get_mouse_position()
			else:
				arena.commit_leap(false, true)
		KEY_4, KEY_R:
			arena.try_reflect()
		KEY_SPACE:
			arena.try_execute()
		KEY_TAB:
			_cancel_key_leap(false)
			if arena.phase == CombatArena.RunPhase.ARMORY:
				hud._close_armory()
			elif arena.phase == CombatArena.RunPhase.VICTORY or arena.phase == CombatArena.RunPhase.DEFEAT:
				hud.open_armory(true, "loadout")
			else:
				hud.open_armory(false)
		KEY_F5:
			_on_restart_requested(arena.key_level)
