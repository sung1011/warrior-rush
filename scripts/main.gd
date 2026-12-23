extends Node

## Warrior Rush 主入口：串联战斗场、竖屏单手 HUD、主标题启动与桌面调试快捷键

@onready var arena: CombatArena = $CombatArena
@onready var hud: CombatHud = $CombatHud

func _ready() -> void:
	hud.setup(arena)
	arena.anima_choice_requested.connect(hud.show_anima_choices)
	arena.run_victory.connect(hud.show_victory)
	arena.run_defeat.connect(hud.show_defeat)
	arena.tip_triggered.connect(hud.show_tip)
	arena.banner_requested.connect(hud.show_banner)
	hud.anima_picked.connect(arena.apply_selected_anima)
	hud.restart_requested.connect(_on_restart_requested)

func _on_restart_requested(next_key: int) -> void:
	hud.hide_modals()
	arena.start_new_run(next_key, false)

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if arena.phase == CombatArena.RunPhase.TITLE:
		if k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
			arena.begin_run_from_title()
		elif k.keycode == KEY_TAB:
			hud.open_armory(false, "loadout")
		return
	match k.keycode:
		KEY_1, KEY_Q:
			arena.try_charge()
		KEY_2, KEY_W:
			arena.try_bladestorm()
		KEY_3, KEY_E:
			arena.commit_leap(false)
		KEY_4, KEY_R:
			arena.try_reflect()
		KEY_SPACE:
			arena.try_execute()
		KEY_TAB:
			if arena.phase == CombatArena.RunPhase.ARMORY:
				hud._close_armory()
			elif arena.phase == CombatArena.RunPhase.VICTORY or arena.phase == CombatArena.RunPhase.DEFEAT:
				hud.open_armory(true, "loadout")
			else:
				hud.open_armory(false)
		KEY_F5:
			_on_restart_requested(arena.key_level)
