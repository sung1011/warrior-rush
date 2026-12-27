class_name CombatArena
extends Node2D

## 2.5D 竖屏单手战斗主世界：v0.2 手感精修(输入缓冲/PowerAuras/拖拽取消/轻引导) + v0.3 三系专精与 6 件传奇特效

signal anima_choice_requested(options: Array, heading: String, subtitle: String)
signal branch_choice_requested(options: Array, next_room_idx: int)
signal branch_choice_resolved()
signal altar_pact_requested(pacts: Array)
signal altar_pact_resolved()
signal run_victory(summary: Dictionary)
signal run_defeat(summary: Dictionary)
signal tip_triggered(message: String)
signal banner_requested(title: String, subtitle: String, accent: Color)

enum RunPhase {
	TITLE,
	FIGHTING,
	GATE_SELECT,
	TRANSITIONING,
	ANIMA_SELECT,
	ARMORY,
	VICTORY,
	DEFEAT,
}

var phase: RunPhase = RunPhase.TITLE
var _phase_before_armory: RunPhase = RunPhase.FIGHTING
var key_level: int = 1
var current_affix: Dictionary = {}
var current_room: int = 1 # 1 = 前厅, 2/3 = 分岔机制房, 4 = Boss 房
var current_room_type: String = "vanguard"
var room_wave: int = 1
var room_max_waves: int = 2
var _wave_spawn_delay: float = 0.0
var _room_clear_delay: float = 0.0
var room_center_x: float = 0.0
var room_center_y: float = 0.0
var run_elapsed: float = 0.0

# v0.12 分岔地牢拓扑与特殊机制房状态
var run_rooms: Array[Dictionary] = []
var _used_room_types: Array[String] = []
var _pending_gate_options: Array[Dictionary] = []
var _transition_waypoints: Array[Vector2] = []
var _anima_select_context: String = "" # "run_start" | "pre_boss"
var room_event_timer: float = 0.0
var room_event_max_time: float = 0.0
var room_event_kills: int = 0
var room_event_resolved: bool = false
var _horde_spawn_acc: float = 0.0
var _horde_bomber_spawned: bool = false
var _goblin_slain: bool = false
var altar_waiting: bool = false
var altar_resolved: bool = false

var warrior: WarriorEntity = WarriorEntity.new()
var enemies: Array[EnemyEntity] = []
var projectiles: Array[ProjectileEntity] = []
var hazards: Array[HazardEntity] = []
var destructibles: Array[DestructibleEntity] = []
var loot_orbs: Array[LootOrb] = []
var vfx_items: Array[VfxItem] = []
var decals: Array[VfxItem] = []
var floating_texts: Array[FloatingTextItem] = []

const MAX_DECALS := 48

# 分层渲染节点（地板 -> 贴花 -> 实体 -> Additive 辉光特效 -> 描边飘字）
var _floor_layer: ArenaRenderLayer
var _decal_layer: ArenaRenderLayer
var _entity_layer: ArenaRenderLayer
var _vfx_add_layer: ArenaRenderLayer
var _text_layer: ArenaRenderLayer

# v0.9 Godot 2D 法线贴图实时动态光照池（环境光压暗 + 6 盏动态火把/火盆点光 + 战士技能光 + Boss 光源）
var _ambient_mod: CanvasModulate = null
var _torch_lights: Array[PointLight2D] = []
var _warrior_light: PointLight2D = null
var _boss_light: PointLight2D = null

# 后处理着色器材质引用
var _vignette_mat: ShaderMaterial = null
var _power_aura_mat: ShaderMaterial = null
var _aura_overload: float = 0.0
var _aura_execute: float = 0.0
var _aura_reflect: float = 0.0
var _aura_avatar: float = 0.0

# 镜头 & 手感控制
var cam_pos: Vector2 = Vector2.ZERO
var cam_punch: Vector2 = Vector2.ZERO
var cam_zoom: float = 1.0
var target_cam_zoom: float = 1.0
var zoom_punch: float = 0.0
var shake_intensity: float = 0.0
var _frame_shake: Vector2 = Vector2.ZERO
var hitstop_timer: float = 0.0
var screen_flash_alpha: float = 0.0
var screen_flash_color: Color = Color.WHITE
var execute_vignette: float = 0.0
var _execute_slowmo_timer: float = 0.0
var _parry_cue_cd: float = 0.0
var _shield_block_sfx_cd: float = 0.0
var _thorns_recoil_cd: float = 0.0
var _crit_hitstop_cd: float = 0.0

# v0.2 技能输入缓冲 (0.18s)
var buffered_action: String = ""
var buffer_timer: float = 0.0

# v0.2 拖拽大跳慢动作瞄准（含防遮挡上移偏移 & 拖回取消区）
var is_aiming_leap: bool = false
var leap_aim_canceled: bool = false
var leap_aim_world_pos: Vector2 = Vector2.ZERO
var leap_slowmo_remaining: float = 0.0

# v0.4 火山词缀计时器
var volcanic_timer: float = 3.0

# v0.2 一次性轻引导标记
var _seen_tips: Dictionary = {}

# v0.5 连击与战斗评价系统 (D -> C -> B -> A -> S -> SS)
var combo_count: int = 0
var max_combo: int = 0
var combo_timer: float = 0.0
var style_score: float = 0.0
var max_style_grade: String = "D"
var _prev_style_grade: String = "D"
var _text_stagger_idx: int = 0

# 本局高光数据统计
var stat_kills: int = 0
var stat_interrupts: int = 0
var stat_perfect_reflects: int = 0
var stat_executes: int = 0
var run_gold_earned: int = 0
var run_mob_gear_drops: Array[Dictionary] = []
var run_unlocked_glyphs: Array[Dictionary] = []
var run_dmg_breakdown: Dictionary = {}
var run_telemetry: Dictionary = {}

var _torch_phase: float = 0.0
var _default_font: Font = null
var paused_by_menu: bool = false

func _ready() -> void:
	ArtAssets.ensure_loaded()
	if ResourceLoader.exists("res://assets/fonts/ui_font.otf"):
		_default_font = load("res://assets/fonts/ui_font.otf") as Font
	if _default_font == null:
		_default_font = ThemeDB.fallback_font
	_setup_render_layers()
	_setup_dynamic_lighting()
	_setup_post_process_layer()
	var init_key := maxi(1, GameData.current_key_level)
	start_new_run(init_key, true)

func _setup_render_layers() -> void:
	_floor_layer = ArenaRenderLayer.new()
	_floor_layer.name = "FloorLayer"
	_floor_layer.z_index = 0
	_floor_layer.draw_callback = _draw_floor_layer
	add_child(_floor_layer)

	_decal_layer = ArenaRenderLayer.new()
	_decal_layer.name = "DecalLayer"
	_decal_layer.z_index = 1
	_decal_layer.draw_callback = _draw_decal_layer
	add_child(_decal_layer)

	_entity_layer = ArenaRenderLayer.new()
	_entity_layer.name = "EntityLayer"
	_entity_layer.z_index = 2
	_entity_layer.draw_callback = _draw_entity_layer
	add_child(_entity_layer)

	_vfx_add_layer = ArenaRenderLayer.new()
	_vfx_add_layer.name = "VfxAdditiveLayer"
	_vfx_add_layer.z_index = 3
	_vfx_add_layer.material = ArtAssets.get_additive_material()
	_vfx_add_layer.draw_callback = _draw_vfx_additive_layer
	add_child(_vfx_add_layer)

	_text_layer = ArenaRenderLayer.new()
	_text_layer.name = "WorldTextLayer"
	_text_layer.z_index = 4
	_text_layer.material = ArtAssets.mat_unshaded
	_text_layer.draw_callback = _draw_world_text_layer
	add_child(_text_layer)

func _setup_dynamic_lighting() -> void:
	_ambient_mod = CanvasModulate.new()
	_ambient_mod.name = "DungeonAmbientModulate"
	_ambient_mod.color = Color(0.74, 0.76, 0.86, 1.0)
	add_child(_ambient_mod)

	var light_tex := ArtAssets.tex_glow_soft
	if light_tex == null:
		return

	# 4 盏紧凑动态 PointLight2D（WebGL2/移动端低过绘，专供法线金属高光；大范围暖火池由低开销 Additive 辉光层绘制）
	_torch_lights.clear()
	for i in range(4):
		var pl := PointLight2D.new()
		pl.name = "TorchLight_%d" % i
		pl.texture = light_tex
		pl.blend_mode = Light2D.BLEND_MODE_ADD
		pl.color = Color(1.0, 0.62, 0.24, 1.0)
		pl.energy = 1.08
		pl.height = 46.0
		pl.texture_scale = 2.55
		pl.range_z_min = -10
		pl.range_z_max = 10
		pl.enabled = false
		add_child(pl)
		_torch_lights.append(pl)

	_warrior_light = PointLight2D.new()
	_warrior_light.name = "WarriorSkillLight"
	_warrior_light.texture = light_tex
	_warrior_light.blend_mode = Light2D.BLEND_MODE_ADD
	_warrior_light.color = Color(1.0, 0.90, 0.70, 1.0)
	_warrior_light.energy = 0.72
	_warrior_light.height = 52.0
	_warrior_light.texture_scale = 2.25
	_warrior_light.range_z_min = -10
	_warrior_light.range_z_max = 10
	add_child(_warrior_light)

	_boss_light = PointLight2D.new()
	_boss_light.name = "BossAuraLight"
	_boss_light.texture = light_tex
	_boss_light.blend_mode = Light2D.BLEND_MODE_ADD
	_boss_light.color = Color(1.0, 0.30, 0.22, 1.0)
	_boss_light.energy = 0.96
	_boss_light.height = 56.0
	_boss_light.texture_scale = 2.75
	_boss_light.range_z_min = -10
	_boss_light.range_z_max = 10
	_boss_light.enabled = false
	add_child(_boss_light)

func _setup_post_process_layer() -> void:
	var post_layer := get_node_or_null("../PostProcessLayer") as CanvasLayer
	if post_layer == null:
		return
	var vig_rect := ColorRect.new()
	vig_rect.name = "VignetteRect"
	vig_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ArtAssets.make_vignette_material()
	vig_rect.material = _vignette_mat
	post_layer.add_child(vig_rect)

	var aura_rect := ColorRect.new()
	aura_rect.name = "PowerAuraRect"
	aura_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	aura_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_aura_mat = ArtAssets.make_power_aura_material()
	aura_rect.material = _power_aura_mat
	post_layer.add_child(aura_rect)

func _queue_redraw_all() -> void:
	if _floor_layer != null:
		_floor_layer.queue_redraw()
		_decal_layer.queue_redraw()
		_entity_layer.queue_redraw()
		_vfx_add_layer.queue_redraw()
		_text_layer.queue_redraw()

func has_affix(affix_id: String) -> bool:
	var ids: Array = current_affix.get("ids", [])
	return ids.has(affix_id) or str(current_affix.get("id", "")) == affix_id

func _record_career_feat(stat_key: String, delta: int = 1) -> void:
	var unlocked := GameData.add_career_stat(stat_key, delta)
	for g in unlocked:
		run_unlocked_glyphs.append(g)
		SfxManager.play("legendary_drop", 0.04, 2.0)
		var slot_meta: Dictionary = GameData.GLYPH_SLOT_META.get(str(g["slot"]), {})
		banner_requested.emit("★ 解锁铭文 · %s ★" % str(g["name"]), "%s · %s" % [str(slot_meta.get("label", "技能铭文")), str(g["desc"])], slot_meta.get("color", Color(1.0, 0.78, 0.24)))

func start_new_run(p_key_level: int, start_in_title: bool = false) -> void:
	key_level = maxi(1, p_key_level)
	current_affix = GameData.get_affix_for_key(key_level)
	current_room = 1
	current_room_type = "vanguard"
	room_wave = 1
	room_max_waves = 2
	_wave_spawn_delay = 0.0
	_room_clear_delay = 0.0
	room_center_x = 0.0
	room_center_y = 0.0
	run_elapsed = 0.0
	volcanic_timer = 3.2
	phase = RunPhase.TITLE if start_in_title else RunPhase.FIGHTING

	run_rooms.clear()
	_used_room_types.clear()
	_used_room_types.append("vanguard")
	_pending_gate_options.clear()
	_transition_waypoints.clear()
	_anima_select_context = ""
	room_event_timer = 0.0
	room_event_max_time = 0.0
	room_event_kills = 0
	room_event_resolved = false
	_horde_spawn_acc = 0.0
	_horde_bomber_spawned = false
	_goblin_slain = false
	altar_waiting = false
	altar_resolved = false

	# 预生成第 1 房及其北墙分岔双门预告（开局即可隐约窥见前方双门符文）
	var r1_gates := GameData.roll_branch_pair(2, _used_room_types, "vanguard")
	run_rooms.append({
		"index": 1,
		"type": "vanguard",
		"center": Vector2(0.0, 0.0),
		"half_w": GameData.ARENA_HALF_WIDTH,
		"branch_dir": 0.0,
		"entry_gate_world": Vector2(0.0, GameData.ROOM_LENGTH * 0.5),
		"entry_south_world": Vector2(0.0, GameData.ROOM_LENGTH * 0.5),
		"gate_options": r1_gates,
		"chosen_side": -1,
		"cleared": false,
		"altar_used": false,
	})

	enemies.clear()
	projectiles.clear()
	hazards.clear()
	destructibles.clear()
	loot_orbs.clear()
	vfx_items.clear()
	decals.clear()
	floating_texts.clear()

	combo_count = 0
	max_combo = 0
	combo_timer = 0.0
	style_score = 0.0
	max_style_grade = "D"
	_prev_style_grade = "D"
	stat_kills = 0
	stat_interrupts = 0
	stat_perfect_reflects = 0
	stat_executes = 0
	run_gold_earned = 0
	run_mob_gear_drops.clear()
	run_unlocked_glyphs.clear()
	run_dmg_breakdown = {
		"auto": 0.0, "mortal": 0.0, "charge": 0.0, "bladestorm": 0.0,
		"leap": 0.0, "reflect": 0.0, "execute": 0.0, "bleed": 0.0,
		"leg_proc": 0.0, "set_proc": 0.0, "proc": 0.0,
	}
	run_telemetry = {
		"set_procs": 0,
		"leg_procs": 0,
		"anima_procs": 0,
		"hazard_dodges": 0,
		"boss_staggers": 0,
		"exec_chains": 0,
		"boss_dmg": 0.0,
		"dmg_taken": 0.0,
		"healing_done": 0.0,
		"avatar_count": 0,
	}
	buffered_action = ""
	buffer_timer = 0.0
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0
	hitstop_timer = 0.0
	execute_vignette = 0.0
	_execute_slowmo_timer = 0.0
	shake_intensity = 0.0
	_frame_shake = Vector2.ZERO
	cam_punch = Vector2.ZERO
	cam_zoom = 1.0
	target_cam_zoom = 1.0
	zoom_punch = 0.0

	warrior.reset_for_run(Vector2(0.0, 220.0), false)
	warrior.weapon_trail.clear()
	cam_pos = warrior.pos + Vector2(0.0, -90.0)
	_spawn_room_contents(1)
	SfxManager.play_bgm("dungeon")
	if not start_in_title:
		_enter_anima_select("run_start")

func begin_run_from_title() -> void:
	if phase != RunPhase.TITLE:
		return
	warrior.sync_starting_talents()
	paused_by_menu = false
	SfxManager.play_bgm("dungeon")
	_enter_anima_select("run_start")

func return_to_title() -> void:
	paused_by_menu = false
	start_new_run(GameData.current_key_level, true)

func set_title_key_level(delta_lv: int) -> void:
	if phase != RunPhase.TITLE:
		return
	var next_lv := GameData.set_selected_key_level(GameData.current_key_level + delta_lv)
	if next_lv != key_level:
		start_new_run(next_lv, true)

func sync_loadout_preview() -> void:
	if phase == RunPhase.TITLE or (phase == RunPhase.ARMORY and _phase_before_armory == RunPhase.TITLE):
		warrior.sync_starting_talents()
	else:
		warrior.apply_loadout(GameData.selected_spec_id, GameData.equipped_weapon_id, GameData.equipped_trinket_id, false)

func open_armory_pause() -> void:
	if phase == RunPhase.TITLE or phase == RunPhase.FIGHTING or phase == RunPhase.TRANSITIONING or phase == RunPhase.GATE_SELECT:
		_phase_before_armory = phase
		phase = RunPhase.ARMORY
		cancel_leap_aim()

func close_armory_pause() -> void:
	sync_loadout_preview()
	if phase == RunPhase.ARMORY:
		phase = _phase_before_armory

func get_current_room_dict() -> Dictionary:
	if run_rooms.is_empty():
		return {}
	return run_rooms[run_rooms.size() - 1]

func get_current_room_half_width() -> float:
	var cur := get_current_room_dict()
	if cur.is_empty():
		return GameData.ARENA_HALF_WIDTH
	return float(cur.get("half_w", GameData.ARENA_HALF_WIDTH))

func get_gate_world_pos(room_dict: Dictionary, side: int) -> Vector2:
	var c: Vector2 = room_dict.get("center", Vector2.ZERO)
	var hw: float = float(room_dict.get("half_w", GameData.ARENA_HALF_WIDTH))
	var y_top := c.y - GameData.ROOM_LENGTH * 0.5
	var offset_x := minf(104.0, hw * 0.48)
	return Vector2(c.x + (-offset_x if side == 0 else offset_x), y_top)

func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var vp := get_viewport_size()
	var viewport_center := Vector2(vp.x * 0.5, vp.y * 0.5 - 42.0)
	var z := maxf(0.1, get_effective_zoom())
	return cam_pos + (screen_pos - viewport_center - cam_punch - _frame_shake) / z

func try_click_world_gate(screen_pos: Vector2) -> bool:
	if phase != RunPhase.GATE_SELECT or paused_by_menu or _pending_gate_options.size() < 2:
		return false
	var cur := get_current_room_dict()
	if cur.is_empty():
		return false
	var world_pt := _screen_to_world(screen_pos)
	var left_gate := get_gate_world_pos(cur, 0)
	var right_gate := get_gate_world_pos(cur, 1)
	# 上半战场点击左门或右门附近均直接破门进入，单手点门零误差
	if world_pt.y <= room_center_y - 40.0 and world_pt.y >= left_gate.y - 160.0:
		var d_left := world_pt.distance_to(left_gate + Vector2(0.0, 20.0))
		var d_right := world_pt.distance_to(right_gate + Vector2(0.0, 20.0))
		if minf(d_left, d_right) <= 185.0:
			return choose_branch_gate(0 if d_left <= d_right else 1, false)
	return false

func choose_branch_gate(side: int, via_skill: bool = false) -> bool:
	if phase != RunPhase.GATE_SELECT or _pending_gate_options.size() < 2:
		return false
	var clamped_side := clampi(side, 0, 1)
	var chosen_arch: Dictionary = _pending_gate_options[clamped_side]
	var prev_idx := run_rooms.size() - 1
	var prev_room: Dictionary = run_rooms[prev_idx]
	prev_room["chosen_side"] = clamped_side
	run_rooms[prev_idx] = prev_room

	var prev_center: Vector2 = prev_room["center"]
	var gate_world := get_gate_world_pos(prev_room, clamped_side)
	var branch_dir := -1.0 if clamped_side == 0 else 1.0
	var new_idx := current_room + 1
	var new_type := str(chosen_arch.get("id", "elite"))
	var new_hw := GameData.ARENA_HALF_WIDTH + float(chosen_arch.get("half_width_delta", 0.0))
	var new_center := Vector2(prev_center.x + branch_dir * 168.0, prev_center.y - GameData.ROOM_LENGTH)
	var new_south := Vector2(new_center.x, new_center.y + GameData.ROOM_LENGTH * 0.5)

	if not _used_room_types.has(new_type):
		_used_room_types.append(new_type)
	var next_gates: Array[Dictionary] = []
	if new_idx == 2:
		next_gates = GameData.roll_branch_pair(3, _used_room_types, new_type)

	run_rooms.append({
		"index": new_idx,
		"type": new_type,
		"center": new_center,
		"half_w": new_hw,
		"branch_dir": branch_dir,
		"entry_gate_world": gate_world,
		"entry_south_world": new_south,
		"gate_options": next_gates,
		"chosen_side": -1,
		"cleared": false,
		"altar_used": false,
	})

	# 破门物理反馈：能量门印碎裂 + 火花 + 镜头冲量
	var accent: Color = chosen_arch.get("color", Color(1.0, 0.82, 0.30))
	SfxManager.play("charge" if via_skill else "break", 0.04, 1.2)
	_add_shake(10.0 if via_skill else 6.5)
	_add_cam_punch(Vector2(branch_dir * 7.0, -10.0), 0.028)
	_flash_screen(accent, 0.14)
	vfx_items.append(VfxItem.make_shockwave(gate_world, 18.0, 145.0, accent, 0.40, 8.0))
	vfx_items.append(VfxItem.make_light_burst(gate_world, 125.0, accent.lightened(0.25), 0.30))
	_spawn_sparks(gate_world, 22, accent.lightened(0.20))
	_spawn_floating_text(gate_world + Vector2(0, -32), str(chosen_arch.get("name", "前厅")) + "!", accent.lightened(0.18), 21, 1.15, 1.45)

	current_room = new_idx
	current_room_type = new_type
	room_center_x = new_center.x
	room_center_y = new_center.y
	_pending_gate_options.clear()
	branch_choice_resolved.emit()

	var entry_y := new_center.y + (82.0 if new_type == "altar" else 208.0)
	_transition_waypoints = [
		gate_world + Vector2(0.0, -16.0),
		Vector2(new_center.x, new_south.y - 36.0),
		Vector2(new_center.x, entry_y),
	]
	phase = RunPhase.TRANSITIONING
	_spawn_room_contents(current_room)
	return true

func get_room_event_status() -> Dictionary:
	if phase != RunPhase.FIGHTING or current_room == 4 or current_room_type == "vanguard":
		return {}
	match current_room_type:
		"goblin":
			var gob: EnemyEntity = null
			for e in enemies:
				if e.is_alive() and e.archetype == EnemyEntity.Archetype.GOBLIN:
					gob = e
					break
			if gob == null:
				return {}
			return {
				"short_title": "财宝地精",
				"counter": "%ds · %d%%" % [maxi(0, int(ceilf(room_event_timer))), int(round(gob.hp_ratio() * 100.0))],
				"icon": "coin",
				"ratio": clampf(room_event_timer / maxf(0.1, room_event_max_time), 0.0, 1.0),
				"color": Color(0.96, 0.76, 0.18),
				"urgent": room_event_timer <= 4.5,
			}
		"crystal":
			var alive_cry := 0
			for e in enemies:
				if e.is_alive() and e.archetype == EnemyEntity.Archetype.CRYSTAL:
					alive_cry += 1
			return {
				"short_title": "邪能水晶阵",
				"counter": ("%d / 2" % alive_cry) if alive_cry > 0 else "已破除",
				"icon": "gem",
				"ratio": float(alive_cry) / 2.0,
				"color": Color(0.28, 0.88, 0.50),
				"urgent": alive_cry > 0,
			}
		"horde":
			if room_event_resolved:
				return {}
			var kill_str := ("%d/15" % room_event_kills) if room_event_kills < 15 else ("★%d" % room_event_kills)
			return {
				"short_title": "嗜血骷髅潮",
				"counter": "%ds · %s" % [maxi(0, int(ceilf(room_event_timer))), kill_str],
				"icon": "skull",
				"ratio": clampf(room_event_timer / maxf(0.1, room_event_max_time), 0.0, 1.0),
				"color": Color(0.88, 0.24, 0.20),
				"urgent": room_event_timer <= 3.5,
			}
		"altar":
			return {
				"short_title": "暗影血契坛",
				"counter": "三选一" if altar_waiting else "已生效",
				"icon": "altar",
				"ratio": 1.0 if altar_waiting else 0.0,
				"color": Color(0.70, 0.38, 0.96),
				"urgent": false,
			}
		"elite":
			var alive_elites := 0
			for e in enemies:
				if e.is_alive() and e.archetype == EnemyEntity.Archetype.ELITE:
					alive_elites += 1
			return {
				"short_title": "角斗精英",
				"counter": "%d / 2" % alive_elites,
				"icon": "crown",
				"ratio": float(alive_elites) / 2.0,
				"color": Color(0.94, 0.50, 0.16),
				"urgent": alive_elites > 0,
			}
	return {}


func apply_dark_pact(pact_id: String) -> void:
	if not altar_waiting or altar_resolved:
		return
	altar_waiting = false
	altar_resolved = true
	if not run_rooms.is_empty():
		run_rooms[run_rooms.size() - 1]["altar_used"] = true
	var info := GameData.get_dark_pact_by_id(pact_id)
	var accent: Color = info.get("color", Color(0.76, 0.44, 1.0))
	var res := warrior.apply_dark_pact(pact_id)
	var gold_bonus := int(res.get("gold", 0))
	if gold_bonus > 0:
		run_gold_earned += gold_bonus
	SfxManager.play("anima" if pact_id == "light_rest" else "shadow_burst", 0.03, 1.5)
	_add_shake(11.0 if pact_id != "light_rest" else 5.0)
	_flash_screen(accent, 0.22)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 175.0, accent, 0.44, 8.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 145.0, accent.lightened(0.25), 0.34))
	_spawn_sparks(warrior.pos, 22, accent.lightened(0.20))
	var msg := "★ %s · %s ★" % [str(info.get("name", "契约")), str(info.get("short", ""))]
	_spawn_floating_text(warrior.pos + Vector2(0, -60), msg, accent.lightened(0.18), 22, 1.65, 1.48, true)
	banner_requested.emit("★ 血契已成 · %s ★" % str(info.get("name", "")), str(info.get("short", "")), accent)
	altar_pact_resolved.emit()

func _enter_anima_select(context: String) -> void:
	_anima_select_context = context
	cancel_leap_aim()
	buffered_action = ""
	buffer_timer = 0.0
	var pref_arch := GameData.detect_preferred_archetype()
	var choices := GameData.pick_random_anima(warrior.anima_ids, 3, pref_arch)
	if choices.is_empty():
		_resume_after_anima_select()
		return
	phase = RunPhase.ANIMA_SELECT
	SfxManager.play("anima", 0.04, -2.5)
	var boss_info := GameData.get_boss_variant_for_key(key_level)
	var boss_name := str(boss_info.get("name", "深渊首领"))
	var affix_name := str(current_affix.get("name", "常规"))
	var heading := "开战赐福"
	var subtitle := ("M+%d · %s · %s" % [key_level, affix_name, boss_name]) if affix_name != "常规" else ("M+%d · %s" % [key_level, boss_name])
	if context == "pre_boss":
		heading = "决战赐福"
		subtitle = "即将迎战 %s" % boss_name
	anima_choice_requested.emit(choices, heading, subtitle)

func _begin_boss_room_transition() -> void:
	var prev_room := get_current_room_dict()
	var prev_center: Vector2 = prev_room.get("center", Vector2(room_center_x, room_center_y))
	var gate_world := Vector2(prev_center.x, prev_center.y - GameData.ROOM_LENGTH * 0.5)
	var boss_arch := GameData.get_room_archetype("boss")
	var new_center := Vector2(prev_center.x, prev_center.y - GameData.ROOM_LENGTH)
	var new_south := Vector2(new_center.x, new_center.y + GameData.ROOM_LENGTH * 0.5)
	run_rooms.append({
		"index": 4,
		"type": "boss",
		"center": new_center,
		"half_w": GameData.ARENA_HALF_WIDTH + float(boss_arch.get("half_width_delta", 10.0)),
		"branch_dir": 0.0,
		"entry_gate_world": gate_world,
		"entry_south_world": new_south,
		"gate_options": [],
		"chosen_side": -1,
		"cleared": false,
		"altar_used": false,
	})
	var boss_accent: Color = boss_arch.get("color", Color(1.0, 0.30, 0.24))
	SfxManager.play("charge", 0.04, 1.4)
	_add_shake(8.5)
	_flash_screen(boss_accent, 0.14)
	vfx_items.append(VfxItem.make_shockwave(gate_world, 20.0, 155.0, boss_accent, 0.42, 8.0))
	vfx_items.append(VfxItem.make_light_burst(gate_world, 130.0, boss_accent.lightened(0.24), 0.32))
	_spawn_sparks(gate_world, 22, boss_accent.lightened(0.18))
	current_room = 4
	current_room_type = "boss"
	room_center_x = new_center.x
	room_center_y = new_center.y
	_transition_waypoints = [
		gate_world + Vector2(0.0, -16.0),
		Vector2(new_center.x, new_center.y + 210.0),
	]
	phase = RunPhase.TRANSITIONING
	_spawn_room_contents(4)

func _resume_after_anima_select() -> void:
	var ctx := _anima_select_context
	_anima_select_context = ""
	if ctx == "pre_boss":
		_begin_boss_room_transition()
	else:
		phase = RunPhase.FIGHTING
		SfxManager.play("charge", 0.04, 1.5)
		var spec_name: String = str(GameData.get_spec_by_id(warrior.spec_id).get("name", "武器战"))
		banner_requested.emit("M+%d · %s" % [key_level, current_affix["name"]], "%s 冲锋入阵 · 清场后开启分岔双门" % spec_name, current_affix["color"])

func apply_selected_anima(anima_id: String) -> void:
	warrior.add_anima(anima_id)
	var info := GameData.get_anima_by_id(anima_id)
	SfxManager.play("anima", 0.04, 1.0)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 135.0, Color(1.0, 0.84, 0.28), 0.38, 6.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 108.0, Color(1.0, 0.86, 0.34), 0.30))
	_spawn_sparks(warrior.pos, 16, Color(1.0, 0.88, 0.38))
	if not info.is_empty():
		_spawn_floating_text(warrior.pos + Vector2(0, -54), str(info["name"]), Color(1.0, 0.88, 0.34), 21, 1.25, 1.40)
	if phase == RunPhase.ANIMA_SELECT:
		_resume_after_anima_select()

func _safe_wave2_pos(candidate: Vector2, cy: float) -> Vector2:
	var p := candidate
	var hw := get_current_room_half_width()
	var diff := p - warrior.pos
	if diff.length() < 118.0:
		var push_dir := diff.normalized() if diff.length_squared() > 1.0 else Vector2(0.0, -1.0)
		p = warrior.pos + push_dir * 130.0
	p.x = clampf(p.x, room_center_x - hw + 28.0, room_center_x + hw - 28.0)
	p.y = clampf(p.y, cy - 210.0, cy + 160.0)
	return p

func _spawn_room_contents(room_idx: int) -> void:
	enemies.clear()
	var cx := room_center_x
	var cy := room_center_y
	var hw := get_current_room_half_width()
	room_wave = 1
	room_max_waves = 2 if (current_room_type == "vanguard") else 1
	_wave_spawn_delay = 0.0
	_room_clear_delay = 0.0
	room_event_timer = 0.0
	room_event_max_time = 0.0
	room_event_kills = 0
	room_event_resolved = false
	_horde_spawn_acc = 0.0
	_horde_bomber_spawned = false
	_goblin_slain = false
	altar_waiting = false
	altar_resolved = false

	var prop_x := hw - 58.0
	if current_room_type == "goblin":
		# 财宝地精库多摆几只木桶，顺手旋风砸桶狂爆血/怒/金
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx - prop_x, cy + 100)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx + prop_x, cy + 95)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx - prop_x, cy - 110)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx + prop_x, cy - 110)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx - prop_x + 12, cy - 5)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx + prop_x - 12, cy - 5)))
	elif current_room_type == "altar":
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx - 120, cy - 42)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx + 120, cy - 42)))
	else:
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx - prop_x, cy + 90)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx + prop_x, cy + 40)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(cx - prop_x + 8, cy - 110)))
		destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(cx + prop_x - 8, cy - 120)))

	_spawn_room_wave(room_idx, 1)

func _spawn_skeleton_minion(pos_spawn: Vector2) -> void:
	var sk := EnemyEntity.create(EnemyEntity.Archetype.MELEE, pos_spawn, key_level)
	sk.display_name = "狂骨骷髅"
	sk.is_skeleton_swarm = true
	sk.radius = 14.5
	sk.max_hp = maxf(55.0, sk.max_hp * 0.28)
	sk.hp = sk.max_hp
	sk.atk *= 0.56
	sk.move_speed = 136.0
	enemies.append(sk)

func _spawn_room_wave(room_idx: int, wave_idx: int) -> void:
	var cx := room_center_x
	var cy := room_center_y
	var teeming: bool = has_affix("teeming")
	var tyrannical: bool = has_affix("tyrannical")
	var spawned_positions: Array[Vector2] = []

	match current_room_type:
		"vanguard":
			if wave_idx == 1:
				var melee_count := 4 if teeming else 3
				for i in range(melee_count):
					var angle := float(i) / float(melee_count) * TAU + 0.35
					var p := Vector2(cx + cos(angle) * 86.0, cy + sin(angle) * 44.0 + 18.0)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(cx, cy - 34.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(cx, cy - 148.0), key_level))
			else:
				var melee_count := 4 if teeming else 3
				for i in range(melee_count):
					var p := _safe_wave2_pos(Vector2(cx + randf_range(-135.0, 135.0), cy + randf_range(-105.0, 30.0)), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
					spawned_positions.append(p)
				var bp := _safe_wave2_pos(Vector2(cx - 88.0, cy - 72.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, bp, key_level))
				spawned_positions.append(bp)
				var ep := _safe_wave2_pos(Vector2(cx + 18.0, cy - 95.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, ep, key_level))
				spawned_positions.append(ep)
				var cp := _safe_wave2_pos(Vector2(cx + 105.0, cy - 165.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, cp, key_level))
				spawned_positions.append(cp)
		"goblin":
			# 财宝地精库：12.5 秒倒计时追杀乱窜撒金地精 + 3 名轻装护卫
			room_event_max_time = 12.5
			room_event_timer = 12.5
			var gob := EnemyEntity.create(EnemyEntity.Archetype.GOBLIN, Vector2(cx, cy - 88.0), key_level)
			enemies.append(gob)
			for gx: float in [-96.0, 0.0, 96.0]:
				var guard := EnemyEntity.create(EnemyEntity.Archetype.MELEE, Vector2(cx + gx, cy + 16.0), key_level)
				guard.display_name = "金库护卫"
				guard.max_hp *= 0.62
				guard.hp = guard.max_hp
				enemies.append(guard)
		"crystal":
			# 邪能水晶阵：北角双柱给前排铁盾/精英持续绿光减伤与回血，鼓励大跳/冲锋直切拆柱！
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CRYSTAL, Vector2(cx - 128.0, cy - 158.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CRYSTAL, Vector2(cx + 128.0, cy - 158.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(cx - 56.0, cy - 18.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(cx + 58.0, cy - 42.0), key_level))
			var c_melee := 3 if teeming else 2
			for i in range(c_melee):
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, Vector2(cx + (-95.0 + float(i) * 95.0), cy + 48.0), key_level))
		"horde":
			# 嗜血骷髅潮：11.5 秒高密解压割草狂欢，大风车一转 20 连杀！
			room_event_max_time = 11.5
			room_event_timer = 11.5
			_horde_spawn_acc = 0.0
			_horde_bomber_spawned = false
			for i in range(6):
				var ang := float(i) / 6.0 * TAU + 0.25
				_spawn_skeleton_minion(Vector2(cx + cos(ang) * 124.0, cy - 35.0 + sin(ang) * 76.0))
		"altar":
			# 暗影血契坛：零敌休整房，踏入中央后触发三选一血祭/休整契约
			pass
		"elite":
			# 角斗精英厅：单波硬核双精英 + 铁盾 + 祭司/秘术师，胜利必掉高品装备与双倍天赋点
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(cx - 72.0, cy - 68.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(cx + 72.0, cy - 68.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(cx, cy + 8.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, Vector2(cx - 108.0, cy - 166.0), key_level))
			if teeming or room_idx >= 3:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(cx + 108.0, cy - 166.0), key_level))
		"boss":
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOSS, Vector2(cx, cy - 82.0), key_level, tyrannical))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(cx - 102.0, cy + 20.0), key_level))
			if key_level >= 2:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, Vector2(cx + 108.0, cy - 160.0), key_level))
			else:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, Vector2(cx + 102.0, cy + 20.0), key_level))
			if teeming:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, Vector2(cx, cy + 45.0), key_level))

	if wave_idx > 1:
		SfxManager.play("boss_horn", 0.06, -3.5)
		for sp_pos in spawned_positions:
			vfx_items.append(VfxItem.make_smoke(sp_pos, Vector2(0, -18), 16.0, 42.0, Color(0.55, 0.28, 0.65, 0.34), 0.42))
		vfx_items.append(VfxItem.make_shockwave(Vector2(cx, cy - 90.0), 22.0, 145.0, Color(1.0, 0.56, 0.24), 0.38, 5.5))
		banner_requested.emit("援军压境 · 第 %d 房" % room_idx, "波次 %d/%d · 精英领衔突袭！" % [wave_idx, room_max_waves], Color(1.0, 0.62, 0.24))

func _process(delta: float) -> void:
	_torch_phase += delta * 6.0
	var raw_dt := minf(delta, 0.05)

	screen_flash_alpha = maxf(0.0, screen_flash_alpha - raw_dt * 3.8)
	execute_vignette = maxf(0.0, execute_vignette - raw_dt * 1.45)
	shake_intensity = maxf(0.0, shake_intensity - raw_dt * 38.0)
	cam_punch = cam_punch.lerp(Vector2.ZERO, clampf(raw_dt * 15.0, 0.0, 1.0))
	zoom_punch = lerpf(zoom_punch, 0.0, clampf(raw_dt * 10.5, 0.0, 1.0))
	_frame_shake = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity)) if shake_intensity > 0.25 else Vector2.ZERO

	if paused_by_menu or phase == RunPhase.TITLE or phase == RunPhase.ANIMA_SELECT or phase == RunPhase.ARMORY or phase == RunPhase.VICTORY or phase == RunPhase.DEFEAT:
		if phase == RunPhase.TITLE or phase == RunPhase.ANIMA_SELECT:
			warrior._update_cape_trail(raw_dt)
		_update_camera(raw_dt)
		_update_post_process(raw_dt)
		_update_dynamic_lighting()
		_queue_redraw_all()
		return

	if hitstop_timer > 0.0:
		hitstop_timer -= raw_dt
		_update_camera(raw_dt)
		_update_post_process(raw_dt)
		_update_dynamic_lighting()
		_queue_redraw_all()
		return

	var time_scale := 1.0
	if _execute_slowmo_timer > 0.0:
		_execute_slowmo_timer = maxf(0.0, _execute_slowmo_timer - raw_dt)
		if _execute_slowmo_timer < 0.08:
			time_scale = minf(time_scale, lerpf(0.26, 1.0, clampf(1.0 - _execute_slowmo_timer / 0.08, 0.0, 1.0)))
		else:
			time_scale = minf(time_scale, 0.26)
	if is_aiming_leap and leap_slowmo_remaining > 0.0:
		leap_slowmo_remaining = maxf(0.0, leap_slowmo_remaining - raw_dt)
		time_scale = minf(time_scale, GameData.LEAP_SLOWMO_SCALE)

	var sim_dt := raw_dt * time_scale
	# 在分岔选门和祭坛血契思考时不扣冲层计时，消除决策焦虑
	if phase != RunPhase.GATE_SELECT and not altar_waiting:
		run_elapsed += sim_dt

	_update_simulation(sim_dt)
	_update_camera(raw_dt)
	_update_post_process(raw_dt)
	_update_dynamic_lighting()
	_queue_redraw_all()

func _update_dynamic_lighting() -> void:
	if _torch_lights.is_empty():
		return
	var z := get_effective_zoom()
	var vp := get_viewport_size()
	var center_screen := Vector2(vp.x * 0.5, vp.y * 0.5 - 42.0)

	# 0. M2 生物群落电影级明暗对比环境光（冷石板阴影衬托暖火把光池与 Boss 殿堂氛围）
	if _ambient_mod != null:
		var target_amb := Color(0.74, 0.76, 0.86, 1.0)
		match current_room_type:
			"altar":
				target_amb = Color(0.64, 0.60, 0.88, 1.0)
			"goblin":
				target_amb = Color(0.86, 0.80, 0.66, 1.0)
			"crystal":
				target_amb = Color(0.64, 0.82, 0.72, 1.0)
			"horde":
				target_amb = Color(0.82, 0.64, 0.66, 1.0)
			"elite":
				target_amb = Color(0.84, 0.70, 0.62, 1.0)
			"boss":
				var b_id := str(GameData.get_boss_variant_for_key(key_level).get("id", "iron_lord"))
				var ab := get_active_boss()
				var p2 := (ab != null and ab.boss_phase2)
				match b_id:
					"flame_weaver":
						target_amb = Color(0.92, 0.66, 0.52, 1.0) if p2 else Color(0.86, 0.72, 0.62, 1.0)
					"patchwerk":
						target_amb = Color(0.60, 0.82, 0.62, 1.0) if p2 else Color(0.66, 0.80, 0.68, 1.0)
					_:
						target_amb = Color(0.84, 0.64, 0.60, 1.0) if p2 else Color(0.76, 0.70, 0.74, 1.0)
		_ambient_mod.color = _ambient_mod.color.lerp(target_amb, 0.06)

	# 1. 收集当前屏幕内最核心的 4 盏动态 PointLight2D（紧凑半径低过绘；大范围暖火池由 Additive 辉光层绘制）
	var candidates: Array[Dictionary] = []
	for rm in run_rooms:
		var r_idx: int = int(rm.get("index", 1))
		var r_type: String = str(rm.get("type", "vanguard"))
		var r_center: Vector2 = rm.get("center", Vector2.ZERO)
		var r_hw: float = float(rm.get("half_w", GameData.ARENA_HALF_WIDTH))
		var arch := GameData.get_room_archetype(r_type)
		var t_col: Color = arch.get("torch_color", Color(1.0, 0.62, 0.24))
		if r_type == "boss":
			var b_id := str(GameData.get_boss_variant_for_key(key_level).get("id", "iron_lord"))
			if b_id == "patchwerk":
				t_col = Color(0.46, 0.96, 0.36)
			elif b_id == "flame_weaver":
				t_col = Color(1.0, 0.58, 0.16)
			else:
				t_col = Color(1.0, 0.42, 0.20)
		for side: float in [-1.0, 1.0]:
			for ty_off: float in [-180.0, 0.0, 180.0]:
				var sp := _world_to_screen(Vector2(r_center.x + side * (r_hw + 2.0), r_center.y + ty_off)) + Vector2(0.0, -6.0 * z)
				if sp.y < -140.0 or sp.y > vp.y + 140.0 or sp.x < -140.0 or sp.x > vp.x + 140.0:
					continue
				candidates.append({
					"pos": sp,
					"dist": sp.distance_squared_to(center_screen),
					"phase": float(r_idx) * 1.3 + ty_off * 0.017 + side * 0.7,
					"scale": 2.55,
					"energy": 1.08,
					"color": t_col,
				})
		# 特殊房与 Boss 圣坛中央氛围聚光灯
		if r_type == "altar" and not bool(rm.get("altar_used", false)):
			var ap := _world_to_screen(r_center + Vector2(0.0, -24.0))
			if ap.y > -120.0 and ap.y < vp.y + 120.0:
				candidates.append({
					"pos": ap,
					"dist": 0.0,
					"phase": 2.4,
					"scale": 2.95,
					"energy": 1.24,
					"color": Color(0.80, 0.44, 1.0),
				})
		elif r_type == "goblin":
			var gp := _world_to_screen(r_center)
			if gp.y > -120.0 and gp.y < vp.y + 120.0:
				candidates.append({
					"pos": gp,
					"dist": 0.0,
					"phase": 1.1,
					"scale": 2.95,
					"energy": 1.15,
					"color": Color(1.0, 0.84, 0.28),
				})
		elif r_type == "crystal":
			var cp := _world_to_screen(r_center + Vector2(0.0, -80.0))
			if cp.y > -120.0 and cp.y < vp.y + 120.0:
				candidates.append({
					"pos": cp,
					"dist": 0.0,
					"phase": 1.5,
					"scale": 2.85,
					"energy": 1.12,
					"color": Color(0.28, 0.96, 0.54),
				})
		elif r_type == "elite":
			var ep := _world_to_screen(r_center)
			if ep.y > -120.0 and ep.y < vp.y + 120.0:
				candidates.append({
					"pos": ep,
					"dist": 0.0,
					"phase": 1.8,
					"scale": 2.85,
					"energy": 1.08,
					"color": Color(1.0, 0.48, 0.16),
				})
		elif r_type == "boss":
			var dp := _world_to_screen(r_center + Vector2(0.0, -80.0))
			if dp.y > -160.0 and dp.y < vp.y + 160.0:
				var ab := get_active_boss()
				var p2 := (ab != null and ab.boss_phase2)
				candidates.append({
					"pos": dp,
					"dist": 0.0,
					"phase": 2.9,
					"scale": 3.10 if p2 else 2.80,
					"energy": 1.28 if p2 else 1.04,
					"color": t_col,
				})
	for d in destructibles:
		if not d.broken and d.kind == DestructibleEntity.Kind.BRAZIER:
			var bp := _world_to_screen(d.pos) + Vector2(0.0, -6.0 * z)
			if bp.y < -120.0 or bp.y > vp.y + 120.0 or bp.x < -120.0 or bp.x > vp.x + 120.0:
				continue
			candidates.append({
				"pos": bp,
				"dist": bp.distance_squared_to(center_screen) * 0.65,
				"phase": d.pos.x * 0.03 + d.pos.y * 0.01,
				"scale": 2.15,
				"energy": 0.96,
				"color": Color(1.0, 0.58, 0.20),
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))

	var max_torch_active := 2 if current_room_type == "boss" else _torch_lights.size()
	for i in range(_torch_lights.size()):
		var pl: PointLight2D = _torch_lights[i]
		if i < max_torch_active and i < candidates.size():
			var item: Dictionary = candidates[i]
			var fl := 0.88 + 0.14 * sin(_torch_phase * 1.65 + float(item["phase"])) + 0.07 * sin(_torch_phase * 3.7 + float(item["phase"]) * 2.1)
			pl.enabled = true
			pl.position = item["pos"]
			pl.color = item.get("color", Color(1.0, 0.62, 0.24))
			pl.texture_scale = float(item["scale"]) * z * (0.95 + 0.05 * fl)
			pl.energy = float(item["energy"]) * fl
			pl.height = 46.0 * z
		else:
			pl.enabled = false

	# 2. 战士动态主光源（常态暖火把金属高光，释放大风车/天神/盾反/斩杀/冲锋时瞬间切色增能）
	if _warrior_light != null:
		if warrior.state == WarriorEntity.State.DEAD:
			_warrior_light.enabled = false
		else:
			_warrior_light.enabled = true
			_warrior_light.position = _world_to_screen(warrior.pos + warrior.lunge_offset) + Vector2(0.0, -warrior.leap_height * z)
			var w_col := Color(1.0, 0.90, 0.72, 1.0)
			var w_energy := 0.72
			var w_scale := 2.25
			if warrior.state == WarriorEntity.State.BLADESTORM:
				w_col = Color(1.0, 0.50, 0.14, 1.0) if warrior.bladestorm_overloaded else Color(1.0, 0.80, 0.36, 1.0)
				w_energy = 1.38 if warrior.bladestorm_overloaded else 1.18
				w_scale = 2.85
			elif warrior.is_avatar_active():
				w_col = Color(1.0, 0.76, 0.24, 1.0)
				w_energy = 1.24 + 0.14 * sin(_torch_phase * 2.2)
				w_scale = 2.75
			elif warrior.is_reflecting() or warrior.recent_perfect_reflect_flash > 0.0:
				w_col = Color(0.36, 0.94, 1.0, 1.0)
				w_energy = 1.32
				w_scale = 2.60
			elif warrior.state == WarriorEntity.State.EXECUTING:
				w_col = Color(1.0, 0.22, 0.26, 1.0)
				w_energy = 1.32
				w_scale = 2.55
			elif warrior.state == WarriorEntity.State.CHARGING:
				w_col = Color(1.0, 0.68, 0.22, 1.0)
				w_energy = 1.12
				w_scale = 2.45
			elif warrior.weapon_id == "thunderfury":
				w_col = Color(0.72, 0.94, 1.0, 1.0)
				w_energy = 0.80
			elif warrior.weapon_id == "shadowmourne":
				w_col = Color(0.86, 0.62, 1.0, 1.0)
				w_energy = 0.80
			elif warrior.weapon_id == "earthshaker":
				w_col = Color(1.0, 0.72, 0.36, 1.0)
				w_energy = 0.82
			_warrior_light.color = w_col
			_warrior_light.energy = w_energy
			_warrior_light.texture_scale = w_scale * z
			_warrior_light.height = (52.0 + warrior.leap_height * 0.6) * z

	# 3. 守关 Boss 动态压迫光源（二阶段狂暴化作熔岩怒焰）
	if _boss_light != null:
		var boss := get_active_boss()
		if boss != null and boss.is_alive():
			var bsp := _world_to_screen(boss.pos)
			if bsp.y > -180.0 and bsp.y < vp.y + 180.0:
				_boss_light.enabled = true
				_boss_light.position = bsp
				var pulse := 0.92 + 0.14 * sin(_torch_phase * 2.0)
				if boss.boss_phase2:
					_boss_light.color = Color(0.46, 1.0, 0.34, 1.0) if boss.boss_variant == "patchwerk" else Color(1.0, 0.28, 0.12, 1.0)
					_boss_light.energy = 1.38 * pulse
					_boss_light.texture_scale = 3.10 * z
				else:
					match boss.boss_variant:
						"flame_weaver":
							_boss_light.color = Color(1.0, 0.50, 0.16, 1.0)
						"patchwerk":
							_boss_light.color = Color(0.45, 0.96, 0.34, 1.0)
						_:
							_boss_light.color = Color(1.0, 0.34, 0.24, 1.0)
					_boss_light.energy = 0.96 * pulse
					_boss_light.texture_scale = 2.75 * z
				_boss_light.height = 56.0 * z
			else:
				_boss_light.enabled = false
		else:
			_boss_light.enabled = false

func _update_post_process(dt: float) -> void:
	var fighting := (phase == RunPhase.FIGHTING and warrior.state != WarriorEntity.State.DEAD)
	var t_overload := 1.0 if (fighting and warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD and not warrior.is_avatar_active()) else 0.0
	var t_execute := 1.0 if (fighting and find_execute_target() != null) else 0.0
	var t_reflect := 1.0 if (fighting and (warrior.is_reflecting() or warrior.recent_perfect_reflect_flash > 0.0)) else 0.0
	var t_avatar := 1.0 if (fighting and warrior.is_avatar_active()) else 0.0
	var speed := clampf(dt * 9.0, 0.0, 1.0)
	_aura_overload = lerpf(_aura_overload, t_overload, speed)
	_aura_execute = lerpf(_aura_execute, t_execute, speed)
	_aura_reflect = lerpf(_aura_reflect, t_reflect, speed)
	_aura_avatar = lerpf(_aura_avatar, t_avatar, speed)

	if _vignette_mat != null:
		var low_hp := clampf((0.32 - warrior.hp / maxf(1.0, warrior.max_hp)) / 0.32, 0.0, 1.0) if fighting else 0.0
		var crimson := maxf(execute_vignette * 0.72, low_hp * (0.45 + 0.35 * sin(_torch_phase * 1.4)))
		_vignette_mat.set_shader_parameter("crimson_pulse", crimson)
		_vignette_mat.set_shader_parameter("execute_focus", clampf(execute_vignette, 0.0, 1.0))
		_vignette_mat.set_shader_parameter("avatar_glow", _aura_avatar * (0.75 + 0.25 * sin(_torch_phase * 1.8)))
		_vignette_mat.set_shader_parameter("slowmo_tint", 1.0 if (is_aiming_leap and leap_slowmo_remaining > 0.0) else 0.0)
		_vignette_mat.set_shader_parameter("impact_flash", screen_flash_alpha)
		_vignette_mat.set_shader_parameter("impact_color", screen_flash_color)

	if _power_aura_mat != null:
		_power_aura_mat.set_shader_parameter("overload_intensity", _aura_overload)
		_power_aura_mat.set_shader_parameter("execute_intensity", _aura_execute)
		_power_aura_mat.set_shader_parameter("reflect_intensity", _aura_reflect)
		_power_aura_mat.set_shader_parameter("avatar_intensity", _aura_avatar)

func _update_simulation(dt: float) -> void:
	var alive_enemies := _get_alive_enemies()
	var in_combat := phase == RunPhase.FIGHTING and not alive_enemies.is_empty()
	warrior.tick_timers(dt, in_combat)
	_parry_cue_cd = maxf(0.0, _parry_cue_cd - dt)
	_shield_block_sfx_cd = maxf(0.0, _shield_block_sfx_cd - dt)
	_thorns_recoil_cd = maxf(0.0, _thorns_recoil_cd - dt)
	_crit_hitstop_cd = maxf(0.0, _crit_hitstop_cd - dt)

	if buffer_timer > 0.0:
		buffer_timer -= dt
		if buffer_timer <= 0.0:
			buffered_action = ""

	if combo_timer > 0.0:
		combo_timer -= dt
		if combo_timer <= 0.0:
			combo_count = 0
			style_score = maxf(0.0, style_score - 35.0)
			_prev_style_grade = str(get_style_rank()["grade"])
	else:
		style_score = maxf(0.0, style_score - dt * 6.0)

	if phase == RunPhase.TRANSITIONING:
		_update_transition(dt)
	elif phase == RunPhase.GATE_SELECT:
		_update_gate_select(dt)
	elif phase == RunPhase.FIGHTING:
		_consume_buffered_action()
		_update_warrior(dt, alive_enemies)
		_update_enemies(dt, alive_enemies)
		_update_projectiles(dt)
		_update_hazards(dt)
		_update_special_room_event(dt, alive_enemies)
		_tick_volcanic_affix(dt, alive_enemies)
		_check_contextual_tips(alive_enemies)
		_check_room_completion(dt)

	_update_loot_orbs(dt)
	_check_warrior_procs()
	_update_vfx_and_text(dt)

func _update_gate_select(dt: float) -> void:
	# 战士小跑至双门分岔口待命，随时响应点击左/右门、冲锋或大跳直接破门
	var threshold := Vector2(room_center_x, room_center_y - 165.0)
	var to_t := threshold - warrior.pos
	if to_t.length() > 12.0:
		var dir := to_t.normalized()
		warrior.facing_angle = dir.angle()
		warrior.stride_phase += dt * 11.8
		warrior.pos += dir * (warrior.get_move_speed() * 1.55) * dt
	else:
		warrior.facing_angle = -PI * 0.5
	warrior._update_cape_trail(dt)

func _update_special_room_event(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	match current_room_type:
		"goblin":
			if room_event_resolved:
				return
			var gob: EnemyEntity = null
			for e in alive_enemies:
				if e.archetype == EnemyEntity.Archetype.GOBLIN:
					gob = e
					break
			if gob == null:
				return
			room_event_timer = maxf(0.0, room_event_timer - dt)
			if room_event_timer <= 0.0:
				_escape_goblin(gob)
		"crystal":
			# 存活邪能水晶持续为所有非水晶友军套绿光守护，并周期触发脉冲回血
			var alive_crystals: Array[EnemyEntity] = []
			for e in alive_enemies:
				if e.archetype == EnemyEntity.Archetype.CRYSTAL:
					alive_crystals.append(e)
			if alive_crystals.is_empty():
				return
			for ally in alive_enemies:
				if ally.archetype != EnemyEntity.Archetype.CRYSTAL:
					ally.warded_timer = maxf(ally.warded_timer, 0.30)
			for cry in alive_crystals:
				cry.crystal_pulse_timer -= dt
				if cry.crystal_pulse_timer <= 0.0:
					cry.crystal_pulse_timer = 2.6
					vfx_items.append(VfxItem.make_shockwave(cry.pos, 16.0, 220.0, Color(0.30, 0.96, 0.54), 0.42, 6.0))
					for ally in alive_enemies:
						if ally.archetype != EnemyEntity.Archetype.CRYSTAL:
							ally.hp = minf(ally.max_hp, ally.hp + ally.max_hp * 0.06)
		"horde":
			if room_event_resolved:
				return
			room_event_timer = maxf(0.0, room_event_timer - dt)
			_horde_spawn_acc += dt
			if not _horde_bomber_spawned and room_event_timer <= room_event_max_time * 0.52:
				_horde_bomber_spawned = true
				var hw := get_current_room_half_width()
				var bp := Vector2(room_center_x + (hw - 68.0 if randf() < 0.5 else -(hw - 68.0)), room_center_y - 90.0)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, bp, key_level))
				vfx_items.append(VfxItem.make_smoke(bp, Vector2(0, -18), 14.0, 36.0, Color(0.45, 0.96, 0.36, 0.42), 0.38))
			if room_event_timer > 1.0 and _horde_spawn_acc >= 1.05 and alive_enemies.size() < 13:
				_horde_spawn_acc = 0.0
				var hw := get_current_room_half_width()
				var spawn_n := 5 if alive_enemies.size() <= 5 else 3
				for _si in range(spawn_n):
					var side := -1.0 if randf() < 0.5 else 1.0
					var sp := Vector2(room_center_x + side * randf_range(hw * 0.45, hw - 28.0), room_center_y + randf_range(-195.0, 125.0))
					if sp.distance_to(warrior.pos) < 88.0:
						sp = Vector2(room_center_x - side * (hw - 42.0), room_center_y - 125.0)
					_spawn_skeleton_minion(sp)
					vfx_items.append(VfxItem.make_smoke(sp, Vector2(0, -16), 10.0, 26.0, Color(0.86, 0.24, 0.24, 0.32), 0.30))
			if room_event_timer <= 0.0:
				_resolve_horde_event()

func _escape_goblin(gob: EnemyEntity) -> void:
	room_event_resolved = true
	SfxManager.play("anima", 0.04, -1.0)
	vfx_items.append(VfxItem.make_shockwave(gob.pos, 14.0, 130.0, Color(0.38, 0.86, 1.0), 0.42, 7.0))
	vfx_items.append(VfxItem.make_light_burst(gob.pos, 110.0, Color(0.42, 0.90, 1.0), 0.32))
	_spawn_floating_text(gob.pos + Vector2(0, -38), "地精溜进传送门!", Color(0.55, 0.92, 1.0), 21, 1.35, 1.4)
	banner_requested.emit("财宝地精逃脱！", "已保留沿途掉落的全部金币 · 继续冲锋", Color(0.48, 0.88, 1.0))
	# 地精溜走后清空护卫，直接顺滑收尾进下一分岔门
	enemies.clear()

func _resolve_horde_event() -> void:
	room_event_resolved = true
	SfxManager.play("avatar", 0.04, 1.8)
	_add_shake(12.0)
	_flash_screen(Color(1.0, 0.34, 0.24), 0.20)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 26.0, 240.0, Color(1.0, 0.36, 0.24), 0.48, 10.0))
	for e in _get_alive_enemies():
		_spawn_sparks(e.pos, 8, Color(1.0, 0.82, 0.65))
		e.hp = 0.0
	enemies.clear()
	var bonus_gold := maxi(24, room_event_kills * 3 + key_level * 6)
	var bonus_valor := 16
	GameData.add_valor(bonus_valor)
	for _gi in range(5):
		loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, warrior.pos + Vector2(randf_range(-65, 65), randf_range(-45, 45)), float(bonus_gold) / 5.0))
	var got_gear := room_event_kills >= 15
	if got_gear:
		_spawn_special_room_gear_drop(warrior.pos + Vector2(0, -32), "elite")
	var sub := "共斩杀 %d 只狂骨 · +%d金 +%d天赋点%s" % [room_event_kills, bonus_gold, bonus_valor, " · 必掉装备!" if got_gear else ""]
	_spawn_floating_text(warrior.pos + Vector2(0, -64), "清场! %d杀" % room_event_kills, Color(1.0, 0.78, 0.24), 23, 1.35, 1.5, true)
	banner_requested.emit("★ 嗜血狂欢 · 斩杀 %d ★" % room_event_kills, sub, Color(1.0, 0.42, 0.26))

func _spawn_special_room_gear_drop(drop_pos: Vector2, drop_src: String = "elite") -> void:
	var cur_boss_id := str(GameData.get_boss_variant_for_key(key_level)["id"])
	var gear_item := GameData.roll_gear_item(key_level, drop_src, cur_boss_id, 1, false)
	var g_orb := LootOrb.make_gear(drop_pos, gear_item)
	loot_orbs.append(g_orb)
	var r_info := GameData.get_rarity_info(str(gear_item.get("rarity", "common")))
	var r_col: Color = r_info.get("color", Color.WHITE)
	vfx_items.append(VfxItem.make_light_burst(drop_pos, 96.0, r_col, 0.36))
	SfxManager.play("legendary_drop", 0.04, 1.0)

func _play_parry_cue() -> void:
	if _parry_cue_cd > 0.0 or warrior.is_reflecting() or warrior.state == WarriorEntity.State.DEAD:
		return
	_parry_cue_cd = 0.55
	SfxManager.play("parry_cue", 0.03, 1.5)

func is_reflect_window_optimal() -> bool:
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return false
	var wr := warrior.get_current_radius()
	for p in projectiles:
		if p.team != ProjectileEntity.OwnerTeam.ENEMY:
			continue
		var spd := p.vel.length()
		if spd < 10.0:
			continue
		var to_w := warrior.pos - p.pos
		var dir := p.vel / spd
		var forward := to_w.dot(dir)
		if forward < -wr:
			continue
		var perp := absf(to_w.x * (-dir.y) + to_w.y * dir.x)
		if perp <= wr + p.radius + 46.0:
			var tti := maxf(0.0, (forward - (wr + p.radius)) / spd)
			if tti <= 0.48:
				return true
	for e in enemies:
		if not e.is_alive():
			continue
		if e.is_heavy_windup and e.attack_windup_pending and e.attack_windup <= 0.48:
			return true
		if e.is_telegraphing:
			var rem := maxf(0.0, e.telegraph_duration - e.telegraph_elapsed)
			if rem <= 0.48 and warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + wr:
				return true
	for h in hazards:
		if h.kind == HazardEntity.Kind.VOLCANO_PLUME and h.life <= 0.48 and warrior.pos.distance_to(h.pos) <= h.radius + wr:
			return true
	return false

func add_combo_hit(hits: int = 1, style_pts: float = 3.5) -> void:
	combo_count += hits
	max_combo = maxi(max_combo, combo_count)
	combo_timer = 3.8
	style_score = clampf(style_score + style_pts, 0.0, 100.0)
	var g := str(get_style_rank()["grade"])
	var order := ["D", "C", "B", "A", "S", "SS"]
	if order.find(g) > order.find(_prev_style_grade):
		if g == "S" or g == "SS":
			SfxManager.play("rank_up", 0.03, 1.0)
		_prev_style_grade = g
	if order.find(g) > order.find(max_style_grade):
		max_style_grade = g

func get_style_rank() -> Dictionary:
	if style_score >= 92.0:
		return {"grade": "SS", "title": "战神降临", "color": Color(1.0, 0.24, 0.30)}
	elif style_score >= 75.0:
		return {"grade": "S", "title": "嗜血狂战", "color": Color(1.0, 0.78, 0.20)}
	elif style_score >= 56.0:
		return {"grade": "A", "title": "无畏督军", "color": Color(1.0, 0.56, 0.22)}
	elif style_score >= 36.0:
		return {"grade": "B", "title": "铁血勇士", "color": Color(0.45, 0.88, 1.0)}
	elif style_score >= 16.0:
		return {"grade": "C", "title": "战场斗士", "color": Color(0.55, 0.92, 0.55)}
	return {"grade": "D", "title": "初阵新兵", "color": Color(0.75, 0.76, 0.84)}

func _tick_volcanic_affix(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	if not has_affix("volcanic") or alive_enemies.is_empty():
		return
	volcanic_timer -= dt
	if volcanic_timer <= 0.0:
		volcanic_timer = 4.2
		var dmg := 125.0 * (1.0 + float(key_level - 1) * 0.14)
		hazards.append(HazardEntity.make_volcano_plume(warrior.pos, 64.0, 1.15, dmg))

func _bump_telemetry(key: String, delta: int = 1) -> void:
	run_telemetry[key] = int(run_telemetry.get(key, 0)) + delta

func _check_warrior_procs() -> void:
	if warrior.last_stand_just_triggered:
		warrior.last_stand_just_triggered = false
		warrior.avatar_just_triggered = false
		_bump_telemetry("avatar_count", 1)
		SfxManager.play("avatar", 0.02, 3.0)
		_trigger_hitstop(0.06)
		_add_shake(15.0)
		_add_cam_punch(Vector2.ZERO, 0.055)
		_flash_screen(Color(1.0, 0.85, 0.25), 0.34)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 198.0, Color(1.0, 0.86, 0.28), 0.48, 11.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 180.0, Color(1.0, 0.84, 0.30), 0.36))
		_spawn_sparks(warrior.pos, 24, Color(1.0, 0.85, 0.30))
		_spawn_floating_text(warrior.pos + Vector2(0, -68), "破釜沉舟!", Color(1.0, 0.88, 0.26), 25, 1.25, 1.65, true)
	elif warrior.avatar_just_triggered:
		warrior.avatar_just_triggered = false
		_bump_telemetry("avatar_count", 1)
		SfxManager.play("avatar", 0.02, 3.0)
		_add_shake(15.0)
		_add_cam_punch(Vector2.ZERO, 0.055)
		_flash_screen(Color(1.0, 0.74, 0.22), 0.30)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 198.0, Color(1.0, 0.78, 0.22), 0.48, 11.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 180.0, Color(1.0, 0.82, 0.30), 0.36))
		_spawn_sparks(warrior.pos, 24, Color(1.0, 0.85, 0.30))
		_spawn_floating_text(warrior.pos + Vector2(0, -64), "天神下凡!", Color(1.0, 0.88, 0.25), 27, 1.25, 1.65, true)

func _queue_action(action_name: String) -> void:
	buffered_action = action_name
	buffer_timer = GameData.INPUT_BUFFER_WINDOW

func _consume_buffered_action() -> void:
	if buffered_action == "":
		return
	var action := buffered_action
	var ok := false
	match action:
		"charge":
			ok = try_charge(false)
		"bladestorm":
			ok = try_bladestorm(false)
		"leap":
			ok = commit_leap(false, false)
		"reflect":
			ok = try_reflect(false)
		"execute":
			ok = try_execute(false)
	if ok:
		buffered_action = ""
		buffer_timer = 0.0

func _check_contextual_tips(alive_enemies: Array[EnemyEntity]) -> void:
	if not _seen_tips.has("parry_flash") and is_reflect_window_optimal():
		if warrior.has_perfect_reflect_unlocked():
			var stag_tip := "并破防易伤+40%" if GameData.has_talent("reflect_stagger") else "触发精准反击+20怒"
			_emit_tip("parry_flash", "头顶【◆ 盾反!】闪星时按【盾反】，弹反%s！" % stag_tip)
		else:
			_emit_tip("parry_flash", "高危来袭！按【盾反】反法术，点【精准弹反】可弹近战")
	if not _seen_tips.has("interrupt"):
		for e in alive_enemies:
			if e.is_casting and e.cast_interruptible:
				if GameData.has_talent("charge_interrupt"):
					_emit_tip("interrupt", "金色读条可打断！点【冲锋】立刻打断并眩晕敌人")
				else:
					_emit_tip("interrupt", "敌方金色读条！点武器系【拳击冲撞】天赋可开启冲锋打断")
				break
	if not _seen_tips.has("priest"):
		for e in alive_enemies:
			if e.archetype == EnemyEntity.Archetype.PRIEST and e.heal_link_target_id > 0:
				_emit_tip("priest", "后排【暗影祭司】绿光护前排！用【冲锋】或【大跳】切奶")
				break
	if not _seen_tips.has("leap_red"):
		for e in alive_enemies:
			if e.is_telegraphing:
				_emit_tip("leap_red", "地面红圈蓄力！拖拽【大跳】滞空躲避" + ("，或引爆前精准【盾反】硬弹" if warrior.has_perfect_reflect_unlocked() else ""))
				break
	if not _seen_tips.has("overload") and warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		if warrior.can_overload_bladestorm():
			_emit_tip("overload", "怒气已达 80！点【大风车】触发过载风暴（满 100 变身天神）")
		else:
			_emit_tip("overload", "怒气满 100 触发天神下凡！狂暴天赋【过载风暴】可解锁 80 怒过载风车")
	if not _seen_tips.has("execute") and find_execute_target() != null:
		_emit_tip("execute", "敌人进入斩杀线！点上方红色【处决!】强力斩杀" + ("（已解锁拆自爆）" if GameData.has_talent("execute_threshold") else ""))

func _emit_tip(tip_id: String, msg: String) -> void:
	if _seen_tips.has(tip_id):
		return
	_seen_tips[tip_id] = true
	tip_triggered.emit(msg)

func _update_transition(dt: float) -> void:
	var dest := Vector2(room_center_x, room_center_y + (82.0 if current_room_type == "altar" else 208.0))
	if not _transition_waypoints.is_empty():
		dest = _transition_waypoints[0]
	var to_dest := dest - warrior.pos
	if to_dest.length() <= 16.0:
		warrior.pos = dest
		if _transition_waypoints.size() > 1:
			_transition_waypoints.remove_at(0)
			return
		_transition_waypoints.clear()
		warrior.weapon_trail.clear()
		phase = RunPhase.FIGHTING
		var arch := GameData.get_room_archetype(current_room_type)
		var boss_info := GameData.get_boss_variant_for_key(key_level)
		if current_room == 4:
			SfxManager.play_bgm("boss")
			SfxManager.play("boss_horn", 0.02, 2.0)
			_add_shake(10.0)
			_flash_screen(Color(0.95, 0.22, 0.24), 0.20)
			banner_requested.emit("★ 守关首领 · %s ★" % str(boss_info["name"]), str(boss_info.get("subtitle", "大秘境最终决战")), Color(1.0, 0.34, 0.28))
		elif current_room_type == "altar":
			altar_waiting = true
			warrior.facing_angle = -PI * 0.5
			SfxManager.play("anima", 0.04, 0.5)
			vfx_items.append(VfxItem.make_shockwave(Vector2(room_center_x, room_center_y - 24.0), 16.0, 140.0, Color(0.76, 0.44, 1.0), 0.45, 7.0))
			banner_requested.emit("★ 暗影血契坛 · 抉择时刻 ★", "零战斗休整 · 选择血祭巨额增伤或圣光回血", Color(0.76, 0.44, 1.0))
			altar_pact_requested.emit(GameData.DARK_PACTS)
		else:
			banner_requested.emit("★ %s · 迎敌! ★" % str(arch.get("name", "战厅")), str(arch.get("reward_hint", "")), arch.get("color", Color(1.0, 0.82, 0.34)))
		return
	var dir := to_dest.normalized()
	warrior.facing_angle = dir.angle()
	warrior.stride_phase += dt * 13.8
	warrior.pos += dir * (warrior.get_move_speed() * 1.88) * dt
	warrior._update_cape_trail(dt)

func _update_warrior(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	if warrior.state == WarriorEntity.State.DEAD:
		_trigger_defeat()
		return
	if altar_waiting:
		warrior.facing_angle = -PI * 0.5
		warrior._update_cape_trail(dt)
		return

	# v0.3/v0.5 传奇饰品【死神的意志】：天神下凡期间发射剑气斩（3★每0.75s双发，5★必暴）
	if warrior.is_avatar_active() and warrior.trinket_id == "deathbringers_will":
		var dw_stars := GameData.get_legendary_stars("deathbringers_will")
		var wave_interval := 0.75 if dw_stars >= 3 else 1.0
		warrior.avatar_wave_acc += dt
		if warrior.avatar_wave_acc >= wave_interval:
			warrior.avatar_wave_acc -= wave_interval
			_fire_avatar_sword_wave(alive_enemies, dw_stars)

	# 狂暴系天赋【泰坦剑气】：天神下凡期间周期性向前劈出穿透金光剑气
	var aw_rank := GameData.get_talent_rank("avatar_waves")
	if warrior.is_avatar_active() and aw_rank > 0:
		var tw_interval := 1.1 if aw_rank >= 2 else 1.6
		warrior.talent_wave_acc += dt
		if warrior.talent_wave_acc >= tw_interval:
			warrior.talent_wave_acc -= tw_interval
			_fire_talent_avatar_wave(alive_enemies, aw_rank)

	# v0.6 焚天旋风 7 件套：大风车与天神下凡期间每 0.55s 发射 2 道必暴焚天剑气
	if GameData.has_set_bonus("whirlwind_set", 7) and (warrior.state == WarriorEntity.State.BLADESTORM or warrior.is_avatar_active()):
		warrior.ww_set7_acc += dt
		if warrior.ww_set7_acc >= 0.55:
			warrior.ww_set7_acc -= 0.55
			_fire_whirlwind_set7_waves(alive_enemies)
	else:
		warrior.ww_set7_acc = 0.0

	# M2 不朽壁垒 7 件套【壁垒圣盾光环】：持续 4.5s，每 0.65s 脉冲蓝金必暴反伤波并聚怪破甲
	if warrior.bastion_aura_timer > 0.0 and not alive_enemies.is_empty():
		warrior.bastion_aura_acc += dt
		if warrior.bastion_aura_acc >= 0.65:
			warrior.bastion_aura_acc -= 0.65
			_bump_telemetry("set_procs", 1)
			var ref_m := _get_reflect_dmg_mult()
			SfxManager.play("reflect_perfect", 0.08, -1.5)
			vfx_items.append(VfxItem.make_reflect_burst(warrior.pos, 168.0, 0.36))
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, 168.0, Color(0.28, 0.96, 0.88), 0.34, 8.0))
			_spawn_sparks(warrior.pos, 12, Color(0.38, 0.96, 0.92))
			for e in _get_alive_enemies():
				var d := warrior.pos.distance_to(e.pos)
				if d <= 165.0 + e.radius:
					e.sunder_timer = maxf(e.sunder_timer, 2.5)
					if e.archetype != EnemyEntity.Archetype.BOSS and d > 48.0:
						e.pos = e.pos.lerp(warrior.pos, 0.28)
					_deal_warrior_damage(e, warrior.atk * 1.55 * ref_m, true, true, false, false, false, true, "set_proc")

	# M2 心能【壁垒震荡】：盾反结束瞬间向周围 165 范围引爆 190% 必暴圣蓝反击波
	if warrior.reflect_just_ended:
		warrior.reflect_just_ended = false
		if warrior.has_anima("bastion_echo") and not alive_enemies.is_empty():
			_bump_telemetry("anima_procs", 1)
			var ref_m := _get_reflect_dmg_mult()
			SfxManager.play("guard_break", 0.05, 1.2)
			_add_shake(10.0)
			vfx_items.append(VfxItem.make_reflect_burst(warrior.pos, 172.0, 0.42))
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 170.0, Color(0.36, 0.92, 1.0), 0.38, 9.5))
			_spawn_sparks(warrior.pos, 16, Color(0.46, 0.95, 1.0))
			_spawn_floating_text(warrior.pos + Vector2(0, -64), "壁垒震荡!", Color(0.38, 0.94, 1.0), 20, 0.95, 1.4, true)
			for e in _get_alive_enemies():
				if warrior.pos.distance_to(e.pos) <= 165.0 + e.radius:
					e.sunder_timer = maxf(e.sunder_timer, 3.0)
					_deal_warrior_damage(e, warrior.atk * 1.90 * ref_m, true, true, false, false, false, true, "reflect")

	match warrior.state:
		WarriorEntity.State.CHARGING:
			_tick_charge(dt)
		WarriorEntity.State.BLADESTORM:
			_tick_bladestorm(dt, alive_enemies)
		WarriorEntity.State.LEAPING:
			_tick_leap(dt)
		WarriorEntity.State.EXECUTING:
			warrior.execute_anim_timer -= dt
			if warrior.execute_anim_timer <= 0.0:
				warrior.state = WarriorEntity.State.AUTO_ADVANCE
		WarriorEntity.State.AUTO_ADVANCE, WarriorEntity.State.AUTO_ATTACK:
			_tick_auto_combat(dt, alive_enemies)

	var hw := get_current_room_half_width()
	warrior.pos.x = clampf(warrior.pos.x, room_center_x - hw + 20.0, room_center_x + hw - 20.0)
	warrior.pos.y = clampf(warrior.pos.y, room_center_y - 260.0, room_center_y + 260.0)

func _fire_avatar_sword_wave(alive_enemies: Array[EnemyEntity], dw_stars: int = 1) -> void:
	_bump_telemetry("leg_procs", 1)
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var base_dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if base_dir.length_squared() < 0.01:
		base_dir = Vector2.UP
	var angles: Array = [-0.20, 0.20] if dw_stars >= 3 else [0.0]
	for off in angles:
		var dir := base_dir.rotated(float(off))
		var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 500.0, warrior.atk * 1.45, 16.0, Color(1.0, 0.84, 0.28))
		wave.piercing = true
		wave.force_crit = (dw_stars >= 5)
		wave.dmg_source = "leg_proc"
		wave.life = 1.0
		projectiles.append(wave)
	SfxManager.play("cleave", 0.08, -2.0)

func _fire_talent_avatar_wave(alive_enemies: Array[EnemyEntity], aw_rank: int) -> void:
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if dir.length_squared() < 0.01:
		dir = Vector2.UP
	var dmg_mult := 1.65 if aw_rank >= 2 else 1.20
	var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 510.0, warrior.atk * dmg_mult, 15.0, Color(1.0, 0.90, 0.36))
	wave.piercing = true
	wave.dmg_source = "proc"
	wave.life = 1.0
	projectiles.append(wave)
	SfxManager.play("cleave", 0.10, -2.5)

func _fire_whirlwind_set7_waves(alive_enemies: Array[EnemyEntity]) -> void:
	_bump_telemetry("set_procs", 1)
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var base_dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if base_dir.length_squared() < 0.01:
		base_dir = Vector2.UP
	for off: float in [-0.26, 0.26]:
		var dir := base_dir.rotated(off)
		var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 520.0, warrior.atk * 1.30, 15.0, Color(1.0, 0.56, 0.18))
		wave.piercing = true
		wave.force_crit = true
		wave.dmg_source = "set_proc"
		wave.life = 0.95
		projectiles.append(wave)
	SfxManager.play("cleave", 0.10, -2.5)

func _is_point_in_danger(pt: Vector2, pad: float = 12.0) -> bool:
	var wr := warrior.get_current_radius()
	for e in _get_alive_enemies():
		if e.is_telegraphing and pt.distance_to(e.telegraph_pos) <= e.telegraph_radius + wr + pad:
			return true
	for h in hazards:
		if h.kind == HazardEntity.Kind.VOLCANO_PLUME and pt.distance_to(h.pos) <= h.radius + wr + pad:
			return true
		if h.kind == HazardEntity.Kind.BLOOD_POOL and pt.distance_to(h.pos) <= h.radius + pad * 0.5:
			return true
	return false

func _tick_auto_combat(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	if target == null:
		warrior.state = WarriorEntity.State.AUTO_ADVANCE
		return

	var to_target := target.pos - warrior.pos
	var dist := to_target.length()
	if dist > 0.001:
		warrior.facing_angle = to_target.angle()

	var reach := GameData.MELEE_RANGE + target.radius
	if dist > reach:
		var step := to_target.normalized() * warrior.get_move_speed() * dt
		var next_pos := warrior.pos + step
		# 刚跳出或正处于安全区时，避免自动寻敌一头扎进正在蓄力的红圈/火山/血池
		if not _is_point_in_danger(warrior.pos, 4.0) and _is_point_in_danger(next_pos, 10.0):
			warrior.state = WarriorEntity.State.AUTO_ATTACK
			return
		warrior.state = WarriorEntity.State.AUTO_ADVANCE
		warrior.pos = next_pos
	else:
		warrior.state = WarriorEntity.State.AUTO_ATTACK
		warrior.attack_timer -= dt
		if warrior.attack_timer <= 0.0:
			warrior.attack_timer = warrior.get_attack_interval()
			_perform_auto_swing(target)

func _perform_auto_swing(primary: EnemyEntity) -> void:
	var is_mortal := (warrior.combo_step == 2) or warrior.forced_mortal_strike
	warrior.forced_mortal_strike = false
	warrior.combo_step = (warrior.combo_step + 1) % 3
	warrior.start_swing(is_mortal)
	var flip_slash := warrior.swing_dir < 0.0

	var arms_bonus := 1.25 if (is_mortal and warrior.spec_id == "arms") else 1.0
	var arc_radius := (94.0 * (1.20 if warrior.spec_id == "arms" else 1.0)) if is_mortal else 74.0
	var arc_span := 2.55 if is_mortal else 1.72
	var slash_color := Color(1.0, 0.68, 0.18) if is_mortal else (Color(1.0, 0.42, 0.22) if warrior.spec_id == "fury" else (Color(0.46, 0.84, 1.0) if warrior.spec_id == "prot" else (Color(0.55, 0.90, 1.0) if warrior.weapon_id == "thunderfury" else (Color(0.84, 0.44, 1.0) if warrior.weapon_id == "shadowmourne" else Color(0.96, 0.88, 0.72)))))
	vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius, arc_span, slash_color, 0.25 if is_mortal else 0.18, 14.0 if is_mortal else 8.5, flip_slash))
	if is_mortal:
		# 致死重劈额外叠一层内环白金炽光刀气
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius * 0.78, arc_span * 0.94, Color(1.0, 0.94, 0.62), 0.21, 9.5, not flip_slash))
	elif warrior.spec_id == "fury":
		# 狂暴战双持交叉双弧刀光
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle + 0.24, arc_radius * 0.88, arc_span * 0.90, Color(1.0, 0.78, 0.26), 0.18, 7.5, not flip_slash))
	elif warrior.spec_id == "prot":
		# 防战厚重盾缘震荡蓝弧
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius * 0.82, arc_span * 0.82, Color(0.68, 0.94, 1.0), 0.16, 6.5, not flip_slash))
	SfxManager.play_combo("cleave" if is_mortal else "slash", combo_count, 1.5 if is_mortal else 0.0)

	var hit_any := false
	var any_crit := false
	var total_dealt := 0.0
	var thunderfury_procced := false
	var dw_rank := GameData.get_talent_rank("deep_wounds")
	for e in _get_alive_enemies():
		var to_e := e.pos - warrior.pos
		if to_e.length() > arc_radius + e.radius:
			continue
		var angle_diff := absf(wrapf(to_e.angle() - warrior.facing_angle, -PI, PI))
		if e == primary or angle_diff <= arc_span * 0.58:
			var mult := (1.65 * arms_bonus) if is_mortal else 1.0
			var res := _deal_warrior_damage(e, warrior.atk * mult, false, is_mortal, false, false, false, false, "mortal" if is_mortal else "auto")
			total_dealt += float(res["damage"])
			if is_mortal:
				if dw_rank > 0:
					e.apply_bleed(warrior.atk * (0.12 + float(dw_rank) * 0.10), 3.0)
				_apply_micro_knockback(e, warrior.pos, 22.0)
			else:
				_apply_micro_knockback(e, warrior.pos, 7.0)
			if not thunderfury_procced and warrior.weapon_id == "thunderfury" and randf() < 0.28:
				thunderfury_procced = true
				_trigger_chain_lightning(e)
			if res["crit"]:
				any_crit = true
				_gain_rage(6.0)
			else:
				_gain_rage(3.0)
			hit_any = true

	# 武器系天赋【猝死】：普攻命中 6%/12%/18% 概率触发无视血线斩杀
	var sd_rank := GameData.get_talent_rank("sudden_death")
	if hit_any and sd_rank > 0 and warrior.free_execute_timer <= 0.0 and randf() < float(sd_rank) * 0.06:
		warrior.free_execute_timer = 3.5
		_spawn_floating_text(warrior.pos + Vector2(0, -60), "猝死!", Color(1.0, 0.24, 0.34), 21, 0.95, 1.45)

	# v0.3/v0.6 狂暴战被动 + 装备普攻吸血词条
	var total_lifesteal := (0.09 if warrior.spec_id == "fury" else 0.0) + warrior.get_gear_bonus("lifesteal")
	if total_lifesteal > 0.0 and total_dealt > 0.0:
		var leech := warrior.heal(total_dealt * total_lifesteal)
		if leech >= 28.0:
			_spawn_floating_text(warrior.pos + Vector2(18, -16), "+%d" % int(round(leech)), Color(0.36, 0.94, 0.52), 13, 0.55, 1.05)

	# 武器战被动【战意复苏】：致死重劈命中回复 4.5% 最大生命，补齐单挑 Boss 续航短板
	if is_mortal and hit_any and warrior.spec_id == "arms":
		var arms_heal := warrior.heal(warrior.max_hp * 0.045)
		if arms_heal >= 24.0:
			_spawn_floating_text(warrior.pos + Vector2(-18, -20), "+%d" % int(round(arms_heal)), Color(0.36, 0.94, 0.52), 14, 0.62, 1.08)

	# v0.3 传奇武器【裂地者战锤】：致死重劈额外劈出前方熔岩裂隙
	if is_mortal and warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if hit_any:
		var fdir := Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
		if is_mortal and any_crit:
			# 致死暴击重劈：强顿帧 + 炽金爆裂刀气 + 微闪屏，拳拳到肉
			_trigger_hitstop(0.044)
			_crit_hitstop_cd = 0.16
			_add_shake(7.8)
			_add_cam_punch(fdir * 10.5, 0.028)
			_flash_screen(Color(1.0, 0.80, 0.30), 0.08)
			vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius * 1.12, arc_span, Color(1.0, 0.92, 0.42), 0.22, 11.0, flip_slash))
		elif is_mortal:
			_trigger_hitstop(0.032)
			_add_shake(5.8)
			_add_cam_punch(fdir * 7.8, 0.019)
		elif any_crit:
			if _crit_hitstop_cd <= 0.0:
				_trigger_hitstop(0.024)
				_crit_hitstop_cd = 0.15
			_add_shake(3.4)
			_add_cam_punch(fdir * 5.2, 0.014)
	_break_destructibles_in_radius(warrior.pos, arc_radius)

# ======================== v0.3 传奇武器特效实现 ========================

func _trigger_chain_lightning(first_target: EnemyEntity) -> void:
	if not first_target.is_alive():
		return
	_bump_telemetry("leg_procs", 1)
	SfxManager.play("lightning", 0.12, -1.0)
	var tf_stars := GameData.get_legendary_stars("thunderfury")
	var max_jumps := 5 if tf_stars >= 3 else 3
	var force_c := tf_stars >= 3
	var dmg_mult := 1.10 if tf_stars >= 5 else 0.75
	var visited: Array[int] = []
	var prev_pos := warrior.pos
	var curr: EnemyEntity = first_target
	for _jump in range(max_jumps):
		if curr == null or not curr.is_alive():
			break
		visited.append(curr.id)
		vfx_items.append(VfxItem.make_lightning(prev_pos, curr.pos))
		curr.slow_timer = maxf(curr.slow_timer, 2.5)
		if tf_stars >= 5:
			curr.sunder_timer = maxf(curr.sunder_timer, 3.0)
		_deal_warrior_damage(curr, warrior.atk * dmg_mult, force_c, false, false, true, false, false, "leg_proc")
		prev_pos = curr.pos
		var next_target: EnemyEntity = null
		var best_d := 195.0
		for cand in _get_alive_enemies():
			if visited.has(cand.id):
				continue
			var d := prev_pos.distance_to(cand.pos)
			if d < best_d:
				best_d = d
				next_target = cand
		curr = next_target

func _add_shadowmourne_stack() -> void:
	if warrior.weapon_id != "shadowmourne":
		return
	var sm_stars := GameData.get_legendary_stars("shadowmourne")
	var need_stacks := 8 if sm_stars >= 3 else 10
	warrior.shadowmourne_stacks += 1
	if warrior.shadowmourne_stacks >= need_stacks:
		warrior.shadowmourne_stacks = 0
		_bump_telemetry("leg_procs", 1)
		var dmg_mult := 3.6 if sm_stars >= 5 else 2.8
		var heal_pct := 0.18 if sm_stars >= 5 else 0.12
		SfxManager.play("shadow_burst", 0.04, 3.0)
		_trigger_hitstop(0.05)
		_add_shake(15.0)
		_flash_screen(Color(0.68, 0.22, 1.0), 0.26)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 26.0, 200.0, Color(0.78, 0.34, 1.0), 0.45, 11.0))
		_spawn_sparks(warrior.pos, 18, Color(0.78, 0.34, 1.0))
		warrior.heal(warrior.max_hp * heal_pct)
		_spawn_floating_text(warrior.pos + Vector2(0, -68), "暗影风暴!", Color(0.84, 0.46, 1.0), 23, 1.15, 1.55)
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 200.0 + e.radius:
				if sm_stars >= 5 and e.archetype != EnemyEntity.Archetype.BOSS:
					e.stun_timer = maxf(e.stun_timer, 1.2)
				_deal_warrior_damage(e, warrior.atk * dmg_mult, true, true, false, true, false, false, "leg_proc")

func _spawn_earthshaker_fissure(origin: Vector2, angle: float) -> void:
	_bump_telemetry("leg_procs", 1)
	var es_stars := GameData.get_legendary_stars("earthshaker")
	var has_quake7 := GameData.has_set_bonus("quake_set", 7)
	var has_quake3 := GameData.has_set_bonus("quake_set", 3)
	var reach := 225.0 if (es_stars >= 5 or has_quake7) else 180.0
	var stun_dur := 1.4 if es_stars >= 5 else 0.8
	var dmg_mult := 0.58 * (1.0 + warrior.get_gear_bonus("leap_dmg") + (0.18 if has_quake3 else 0.0))
	var angles: Array = [angle - 0.36, angle, angle + 0.36] if has_quake7 else [angle]
	var hw := get_current_room_half_width()
	if has_quake7:
		_bump_telemetry("set_procs", 1)
		vfx_items.append(VfxItem.make_lava_crack(origin, 118.0, 1.8))
		_spawn_floating_text(origin + Vector2(0, -68), "三叉裂地!", Color(1.0, 0.50, 0.14), 19, 0.85, 1.35, true)
	var hit_ids: Dictionary = {}
	for fa_v in angles:
		var fa: float = float(fa_v)
		var dir := Vector2(cos(fa), sin(fa))
		var end_pt := origin + dir * reach
		end_pt.x = clampf(end_pt.x, room_center_x - hw + 16.0, room_center_x + hw - 16.0)
		end_pt.y = clampf(end_pt.y, room_center_y - 245.0, room_center_y + 245.0)
		var line := HazardEntity.make_lava_line(origin, end_pt, warrior.atk * dmg_mult)
		line.life = 3.2
		line.max_life = 3.2
		line.dmg_source = "leap"
		hazards.append(line)
		for e in _get_alive_enemies():
			var c := Geometry2D.get_closest_point_to_segment(e.pos, origin, end_pt)
			if e.pos.distance_to(c) <= 36.0 + e.radius:
				if e.archetype != EnemyEntity.Archetype.BOSS:
					e.stun_timer = maxf(e.stun_timer, stun_dur)
				if es_stars >= 3:
					e.sunder_timer = maxf(e.sunder_timer, 3.5)
					if e.has_frontal_shield():
						e.shield_broken_timer = maxf(e.shield_broken_timer, 4.0)
						_spawn_floating_text(e.pos + Vector2(0, -38), "裂地破盾!", Color(1.0, 0.56, 0.18), 16, 0.85, 1.2)
				if not hit_ids.has(e.id):
					hit_ids[e.id] = true
					_deal_warrior_damage(e, warrior.atk * (0.85 if has_quake7 else 0.58) * (1.0 + warrior.get_gear_bonus("leap_dmg")), has_quake7, false, false, true, false, es_stars >= 3, "leap")

# ======================== 技能 1：冲锋（Charge） ========================

func try_charge(allow_buffer: bool = true) -> bool:
	if phase == RunPhase.GATE_SELECT and warrior.state != WarriorEntity.State.DEAD:
		# 分岔门前按冲锋，直接按战士朝向破门冲入左/右分岔！
		var side := 0 if cos(warrior.facing_angle) <= 0.12 else 1
		return choose_branch_gate(side, true)
	if phase == RunPhase.TRANSITIONING and allow_buffer and warrior.state != WarriorEntity.State.DEAD:
		_queue_action("charge")
		buffer_timer = 0.55
		return false
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return false
	if not warrior.can_charge() or warrior.state == WarriorEntity.State.LEAPING or warrior.state == WarriorEntity.State.CHARGING:
		if allow_buffer and warrior.charge_cd <= GameData.INPUT_BUFFER_WINDOW:
			_queue_action("charge")
		return false

	var target := _find_best_charge_target()
	if target == null:
		return false

	warrior.consume_charge()
	warrior.state = WarriorEntity.State.CHARGING
	warrior.charge_target = target
	warrior.charge_start = warrior.pos
	warrior.charge_dest = target.pos
	warrior.charge_afterimage_acc = 0.0
	warrior.facing_angle = (target.pos - warrior.pos).angle()
	SfxManager.play("charge", 0.05)
	return true

func _find_best_charge_target() -> EnemyEntity:
	var best_caster: EnemyEntity = null
	var best_caster_dist := INF
	var best_objective: EnemyEntity = null
	var best_objective_dist := INF
	var best_tactical: EnemyEntity = null
	var best_tactical_dist := INF
	var best_any: EnemyEntity = null
	var best_any_dist := INF
	var can_int := GameData.has_talent("charge_interrupt")
	var can_brk := GameData.has_talent("charge_shield_break")

	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.CHARGE_RANGE + 140.0:
			continue
		if can_int and e.is_casting and e.cast_interruptible and d < best_caster_dist:
			best_caster = e
			best_caster_dist = d
		if (e.archetype == EnemyEntity.Archetype.GOBLIN or e.archetype == EnemyEntity.Archetype.CRYSTAL) and d < best_objective_dist:
			best_objective = e
			best_objective_dist = d
		if (e.archetype == EnemyEntity.Archetype.PRIEST or (can_brk and e.has_frontal_shield())) and d < best_tactical_dist:
			best_tactical = e
			best_tactical_dist = d
		if d < best_any_dist:
			best_any = e
			best_any_dist = d

	if best_caster != null:
		return best_caster
	if best_objective != null:
		return best_objective
	return best_tactical if best_tactical != null else best_any

func _tick_charge(dt: float) -> void:
	if warrior.charge_target != null and warrior.charge_target.is_alive():
		warrior.charge_dest = warrior.charge_target.pos

	var to_dest := warrior.charge_dest - warrior.pos
	var dist := to_dest.length()
	var step := GameData.CHARGE_SPEED * dt

	warrior.apply_squash(1.22, 0.82)
	warrior.charge_afterimage_acc += dt
	if warrior.charge_afterimage_acc >= 0.025:
		warrior.charge_afterimage_acc = 0.0
		vfx_items.append(VfxItem.make_afterimage(warrior.pos, warrior.get_current_radius(), Color(1.0, 0.56, 0.18), 0.24, warrior.facing_angle))
		var back := -to_dest.normalized() if dist > 0.1 else Vector2.DOWN
		vfx_items.append(VfxItem.make_smoke(warrior.pos + back * 14.0, back * 55.0 + Vector2(randf_range(-20, 20), randf_range(-20, 20)), 10.0, 24.0, Color(0.55, 0.44, 0.36, 0.36), 0.32))

	var stop_dist := (warrior.charge_target.radius + warrior.radius + 6.0) if warrior.charge_target != null else 18.0
	if dist <= maxf(step, stop_dist):
		if dist > 0.001:
			warrior.pos = warrior.charge_dest - to_dest.normalized() * minf(stop_dist, dist)
		_on_charge_impact()
	else:
		warrior.facing_angle = to_dest.angle()
		warrior.pos += to_dest.normalized() * step

func _on_charge_impact() -> void:
	warrior.state = WarriorEntity.State.AUTO_ATTACK
	warrior.attack_timer = 0.08
	warrior.apply_squash(1.26, 0.78)
	var chg_haste_r := GameData.get_talent_rank("charge_haste")
	var base_rage := GameData.CHARGE_RAGE_GAIN + float(chg_haste_r) * 3.0
	_gain_rage(base_rage)

	var charge_dir := (warrior.pos - warrior.charge_start).normalized()
	if charge_dir.length_squared() < 0.01:
		charge_dir = Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	_add_cam_punch(charge_dir * 13.0, 0.024)

	var has_searing := warrior.has_anima("searing_path")
	var has_quake5 := GameData.has_set_bonus("quake_set", 5)
	if has_searing or has_quake5:
		if has_quake5:
			_bump_telemetry("set_procs", 1)
		if has_searing:
			_bump_telemetry("anima_procs", 1)
		var l_end := warrior.pos + charge_dir * 135.0 if warrior.charge_start.distance_to(warrior.pos) < 55.0 else warrior.pos
		var hw_c := get_current_room_half_width()
		l_end.x = clampf(l_end.x, room_center_x - hw_c + 18.0, room_center_x + hw_c - 18.0)
		l_end.y = clampf(l_end.y, room_center_y - 245.0, room_center_y + 245.0)
		var lava_dmg := warrior.atk * (0.68 if (has_searing and has_quake5) else 0.52) * (1.0 + warrior.get_gear_bonus("leap_dmg"))
		var lava_h := HazardEntity.make_lava_line(warrior.charge_start, l_end, lava_dmg)
		lava_h.dmg_source = "leap"
		hazards.append(lava_h)
		if has_quake5:
			vfx_items.append(VfxItem.make_lava_crack(warrior.pos, 76.0, 1.6))

	var interrupted := false
	var interrupted_kind := ""
	var broke_shield := false
	var int_mastery_r := GameData.get_talent_rank("charge_interrupt_mastery")
	var sunder_r := GameData.get_talent_rank("charge_sunder")
	var can_interrupt := GameData.has_talent("charge_interrupt")
	var can_shield_break := GameData.has_talent("charge_shield_break")
	var has_double_time := GameData.has_talent("double_time")
	var target := warrior.charge_target
	if target != null and target.is_alive():
		var was_bleed_or_sunder := (target.bleed_timer > 0.0 or target.sunder_timer > 0.0)
		var exec_set3 := GameData.has_set_bonus("executioner_set", 3)
		if sunder_r > 0:
			target.root_timer = maxf(target.root_timer, 0.5 + float(sunder_r) * 0.3)
			target.sunder_timer = maxf(target.sunder_timer, maxf(6.0 if exec_set3 else 0.0, 1.0 + float(sunder_r) * 1.5))
		elif exec_set3:
			target.sunder_timer = maxf(target.sunder_timer, 6.0)
		# M2 血戮处决 5 件套：冲锋命中流血/破甲目标亦可触发重置冲锋 + 3s 免费斩杀(8s冷却)
		if was_bleed_or_sunder and GameData.has_set_bonus("executioner_set", 5) and warrior.exec_set5_icd <= 0.0:
			_bump_telemetry("set_procs", 1)
			warrior.exec_set5_icd = 8.0
			var max_chg_e := warrior.get_max_charge_charges()
			warrior.charge_charges = mini(max_chg_e, warrior.charge_charges + 1)
			if warrior.charge_charges >= max_chg_e:
				warrior.charge_cd = 0.0
			warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -86), "血戮追击!", Color(1.0, 0.28, 0.42), 19, 0.95, 1.38)
		if target.archetype == EnemyEntity.Archetype.GOBLIN:
			target.stun_timer = maxf(target.stun_timer, 1.35)
			for _gi in range(2):
				loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, target.pos, float(8 + key_level * 3)))
			_spawn_floating_text(target.pos + Vector2(0, -40), "爆金!", Color(1.0, 0.88, 0.24), 18, 0.85, 1.3)
		if target.has_frontal_shield():
			if can_shield_break:
				broke_shield = true
				_stagger_enemy(target, 2.2, "破盾!")
				_record_career_feat("interrupts_and_breaks", 1)
				_record_career_feat("tactical_counters", 1)
			else:
				_emit_tip("need_shield_break", "正面格挡！点武器系【碎盾冲锋】天赋可冲锋破盾")
		if target.is_casting and target.cast_interruptible:
			if can_interrupt:
				interrupted_kind = target.cast_kind
				var stun_dur := 1.5 + float(int_mastery_r) * 0.3
				interrupted = target.interrupt_cast(stun_dur)
			else:
				_emit_tip("need_charge_int", "敌方读条！点武器系【拳击冲撞】天赋即可冲锋打断")
		var chg_mult := GameData.CHARGE_DMG_MULT * (1.25 if exec_set3 else 1.0) * (1.45 if has_double_time else 1.0)
		_deal_warrior_damage(target, warrior.atk * chg_mult, has_double_time, true, false, false, false, can_shield_break, "charge")
		_apply_micro_knockback(target, warrior.charge_start, 28.0)
		_spawn_sparks(target.pos, 14, Color(1.0, 0.72, 0.22))
		vfx_items.append(VfxItem.make_hit_star(target.pos, 52.0, Color(1.0, 0.84, 0.34), 0.18))

	# v0.5 铭文【雷霆冲撞】：冲锋落点震出 130px 雷霆一击并减速 3s
	if GameData.has_glyph("charge_thunder"):
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 132.0, Color(0.55, 0.88, 1.0), 0.32, 7.5))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 130.0 + e.radius:
				e.slow_timer = maxf(e.slow_timer, 3.0)
				_deal_warrior_damage(e, warrior.atk * 1.0, false, false, false, false, false, false, "charge")

	# v0.3 防战专属被动：冲锋撞击触发 130px 震荡波并聚拢周围小怪！
	if warrior.spec_id == "prot":
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 148.0, Color(0.38, 0.88, 1.0), 0.36, 8.5))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 96.0, Color(0.35, 0.85, 1.0), 0.24))
		for e in _get_alive_enemies():
			var d := warrior.pos.distance_to(e.pos)
			if d <= 145.0:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				if e != target:
					_deal_warrior_damage(e, warrior.atk * 0.9, false, false, false, false, false, false, "charge")
				if e.archetype != EnemyEntity.Archetype.BOSS and d > 44.0:
					e.pos = e.pos.lerp(warrior.pos, 0.55)
		_spawn_floating_text(warrior.pos + Vector2(0, -62), "聚怪!", Color(0.42, 0.88, 1.0), 17, 0.80, 1.25)

	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 16.0, 82.0, Color(1.0, 0.65, 0.22), 0.26, 6.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 72.0, Color(1.0, 0.68, 0.22), 0.18))
	_break_destructibles_in_radius(warrior.pos, 84.0)

	if interrupted:
		stat_interrupts += 1
		_record_career_feat("interrupts_and_breaks", 1)
		_record_career_feat("tactical_counters", 1)
		add_combo_hit(2, 18.0)
		var bonus_rage := float(int_mastery_r) * 8.0
		if bonus_rage > 0.0:
			_gain_rage(bonus_rage)
		var cd_refund_table := [0.0, 0.25, 0.40, 0.55]
		var cd_ratio := float(cd_refund_table[clampi(int_mastery_r, 0, 3)])
		if cd_ratio > 0.0:
			warrior.refund_charge_cd_ratio(cd_ratio)
		SfxManager.play("interrupt", 0.03, 2.5)
		_trigger_hitstop(0.062)
		_add_shake(13.5)
		_add_cam_punch(charge_dir * 16.0, 0.042)
		_flash_screen(Color(1.0, 0.88, 0.30), 0.26)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, 155.0, Color(1.0, 0.92, 0.30), 0.38, 10.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 130.0, Color(1.0, 0.92, 0.42), 0.28))
		vfx_items.append(VfxItem.make_hit_star(warrior.pos, 82.0, Color(1.0, 0.96, 0.55), 0.24))
		_spawn_sparks(warrior.pos, 18, Color(1.0, 0.92, 0.35))
		_spawn_floating_text(warrior.pos + Vector2(0, -48), "打断!", Color(1.0, 0.92, 0.28), 24, 1.05, 1.60, true)
		if target != null and target.is_alive() and target.archetype == EnemyEntity.Archetype.BOSS:
			_apply_boss_interrupt_punish(target, interrupted_kind)
		if warrior.has_anima("intimidating_shout"):
			_bump_telemetry("anima_procs", 1)
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 175.0, Color(0.95, 0.28, 0.35), 0.36, 7.0))
			for e in _get_alive_enemies():
				if warrior.pos.distance_to(e.pos) <= 175.0:
					e.sunder_timer = maxf(e.sunder_timer, 3.0)
					if e.archetype != EnemyEntity.Archetype.BOSS:
						e.fear_timer = maxf(e.fear_timer, 2.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -72), "破胆怒吼!", Color(0.95, 0.35, 0.42), 19, 0.90, 1.3)
	else:
		SfxManager.play("charge_hit", 0.06, 1.0)
		_trigger_hitstop(0.04)
		_add_shake(8.5)

	# v0.5 铭文【势能回流】：打断或破盾立刻缩短大风车与大跳 CD 2.0s
	if (interrupted or broke_shield) and GameData.has_glyph("charge_momentum"):
		warrior.bladestorm_cd = maxf(0.0, warrior.bladestorm_cd - 2.0)
		warrior.leap_cd = maxf(0.0, warrior.leap_cd - 2.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -76), "CD -2s", Color(1.0, 0.82, 0.30), 17, 0.85, 1.25)

	warrior.charge_target = null

func _apply_boss_interrupt_punish(boss: EnemyEntity, cast_kind: String) -> void:
	if boss == null or not boss.is_alive():
		return
	# M3 读条打断深度博弈：打断任何首领施法直接破防易伤 2.4s + 基础 16 怒 + 返还 25% 冲锋 CD + 首领专属反伤惩罚
	_gain_rage(16.0)
	warrior.refund_charge_cd_ratio(0.25)
	warrior.forced_mortal_strike = true
	var backlash_pct := 0.045
	var callout := "打断破防!"
	var b_col := Color(1.0, 0.86, 0.24)
	match cast_kind:
		"flame_shield":
			backlash_pct = 0.065
			callout = "法盾碎裂!"
			b_col = Color(1.0, 0.72, 0.22)
		"boss_heal":
			backlash_pct = 0.055
			callout = "断愈破防!"
			b_col = Color(0.42, 0.98, 0.78)
		"boss_summon":
			backlash_pct = 0.045
			callout = "断召破防!"
			b_col = Color(0.88, 0.56, 1.0)
		"meat_hook":
			backlash_pct = 0.055
			callout = "断钩破防!"
			b_col = Color(0.46, 0.98, 0.42)
		"ghoul_wave":
			backlash_pct = 0.045
			callout = "断潮破防!"
			b_col = Color(0.46, 0.98, 0.42)
	_stagger_enemy(boss, 2.4, callout)
	vfx_items.append(VfxItem.make_shockwave(boss.pos, 22.0, 165.0, b_col, 0.40, 9.5))
	vfx_items.append(VfxItem.make_light_burst(boss.pos, 148.0, b_col, 0.30))
	_spawn_sparks(boss.pos, 18, b_col)
	var b_dmg := boss.max_hp * backlash_pct
	var dealt := boss.apply_damage(b_dmg)
	run_dmg_breakdown["charge"] = float(run_dmg_breakdown.get("charge", 0.0)) + dealt
	run_telemetry["boss_dmg"] = float(run_telemetry.get("boss_dmg", 0.0)) + dealt
	_spawn_floating_text(boss.pos + Vector2(0, -24), "反伤 %d!" % int(round(dealt)), b_col, 22, 0.95, 1.48, true)
	if not boss.is_alive():
		_on_enemy_killed(boss)

# ======================== 技能 2：剑刃风暴（大风车） ========================

func try_bladestorm(allow_buffer: bool = true) -> bool:
	if phase == RunPhase.TRANSITIONING and allow_buffer and warrior.state != WarriorEntity.State.DEAD:
		_queue_action("bladestorm")
		buffer_timer = 0.55
		return false
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return false
	if warrior.bladestorm_cd > 0.0 or warrior.state == WarriorEntity.State.LEAPING or warrior.state == WarriorEntity.State.BLADESTORM:
		if allow_buffer and warrior.bladestorm_cd <= GameData.INPUT_BUFFER_WINDOW:
			_queue_action("bladestorm")
		return false

	var overloaded := warrior.can_overload_bladestorm() and ((warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD) or warrior.is_avatar_active())
	_gain_rage(10.0 if overloaded else 6.0)

	warrior.bladestorm_cd = warrior.get_bladestorm_cd_base()
	warrior.state = WarriorEntity.State.BLADESTORM
	warrior.bladestorm_overloaded = overloaded
	warrior.bladestorm_timer = warrior.get_bladestorm_duration()
	warrior.bladestorm_bonus_time = 0.0
	warrior.bladestorm_tick_acc = 0.0
	warrior.bladestorm_axe_acc = 0.0
	warrior.titan_fury_spin_stacks = 0

	var has_ww5_set := GameData.has_set_bonus("whirlwind_set", 5)
	if overloaded:
		_record_career_feat("overloaded_spins", 1)
		_spawn_floating_text(warrior.pos + Vector2(0, -52), "过载!", Color(1.0, 0.82, 0.18), 23, 1.0, 1.5)
		_add_shake(8.0)
	if has_ww5_set or (overloaded and warrior.has_anima("flame_blades")):
		if has_ww5_set:
			_bump_telemetry("set_procs", 1)
		if overloaded and warrior.has_anima("flame_blades"):
			_bump_telemetry("anima_procs", 1)
		var ring_mult := 0.96 if (overloaded and has_ww5_set) else 0.85
		var fr := HazardEntity.make_fire_ring(warrior.pos, warrior.get_bladestorm_radius(), warrior.atk * ring_mult)
		fr.dmg_source = "set_proc" if has_ww5_set else "bladestorm"
		hazards.append(fr)

	_do_bladestorm_tick()
	return true

func _tick_bladestorm(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	warrior.bladestorm_timer -= dt
	warrior.spin_angle += dt * 21.0
	warrior.bladestorm_tick_acc += dt
	warrior.bladestorm_axe_acc += dt

	var nearest := _find_nearest_enemy(warrior.pos, alive_enemies)
	if nearest != null:
		var to_n := nearest.pos - warrior.pos
		if to_n.length() > 26.0:
			warrior.pos += to_n.normalized() * warrior.get_move_speed() * dt

	var has_vortex := warrior.has_anima("vortex_pull")
	var has_ww5 := GameData.has_set_bonus("whirlwind_set", 5)
	if has_vortex or has_ww5:
		var pull_r := 220.0 if has_vortex else 210.0
		for e in alive_enemies:
			if e.archetype == EnemyEntity.Archetype.BOSS:
				continue
			var to_w := warrior.pos - e.pos
			var d := to_w.length()
			if d > 36.0 and d < pull_r:
				e.pos += to_w.normalized() * 145.0 * dt

	if warrior.bladestorm_tick_acc >= GameData.BLADESTORM_TICK:
		warrior.bladestorm_tick_acc -= GameData.BLADESTORM_TICK
		_do_bladestorm_tick()

	if warrior.has_anima("flying_axes") and warrior.bladestorm_axe_acc >= 0.5:
		warrior.bladestorm_axe_acc -= 0.5
		_spawn_flying_axes(alive_enemies)

	if warrior.bladestorm_timer <= 0.0:
		warrior.state = WarriorEntity.State.AUTO_ADVANCE
		warrior.titan_fury_spin_stacks = 0
		var detonate_ww5 := GameData.has_set_bonus("whirlwind_set", 5)
		var has_finale := warrior.has_anima("finale_blast")
		if detonate_ww5 or has_finale:
			# M2 焚天旋风 5 件套 / 终结震爆：引爆场上残留灼烧火环为烈焰终结冲击波！
			for h in hazards:
				if h.kind == HazardEntity.Kind.FIRE_RING and not h.triggered and h.dmg_source != "leap":
					h.triggered = true
					h.life = 0.0
					if detonate_ww5:
						_bump_telemetry("set_procs", 1)
					var nova_r := maxf(165.0, h.radius * 1.18)
					SfxManager.play("leap_land", 0.06, 1.4)
					_add_shake(11.5)
					_flash_screen(Color(1.0, 0.54, 0.16), 0.16)
					vfx_items.append(VfxItem.make_shockwave(h.pos, 26.0, nova_r, Color(1.0, 0.56, 0.16), 0.40, 10.5))
					vfx_items.append(VfxItem.make_light_burst(h.pos, nova_r * 1.1, Color(1.0, 0.72, 0.24), 0.28))
					_spawn_sparks(h.pos, 18, Color(1.0, 0.64, 0.20))
					_spawn_floating_text(h.pos + Vector2(0, -64), "烈焰终结!", Color(1.0, 0.66, 0.18), 21, 0.95, 1.45, true)
					for e in _get_alive_enemies():
						if h.pos.distance_to(e.pos) <= nova_r + e.radius:
							_deal_warrior_damage(e, warrior.atk * 2.20, true, true, false, false, false, false, "set_proc" if detonate_ww5 else "bladestorm")
		if has_finale:
			_bump_telemetry("anima_procs", 1)
			var r := 155.0
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 32.0, r, Color(1.0, 0.78, 0.20), 0.35, 9.0))
			SfxManager.play("cleave", 0.05, 2.0)
			_add_shake(9.0)
			for e in _get_alive_enemies():
				if warrior.pos.distance_to(e.pos) <= r + e.radius:
					_deal_warrior_damage(e, warrior.atk * 1.9, false, true, false, false, false, false, "bladestorm")

func _do_bladestorm_tick() -> void:
	var r := warrior.get_bladestorm_radius()
	SfxManager.play_combo("whirlwind", combo_count, -1.5)
	_break_destructibles_in_radius(warrior.pos, r)
	# M3 剑刃风暴离心金属钢屑与烈焰火星（普通寒钢银、过载熔金橙、嗜血猩红）
	var is_blood := GameData.has_glyph("bs_bloodspin")
	var spark_col := Color(1.0, 0.54, 0.14) if warrior.bladestorm_overloaded else (Color(1.0, 0.26, 0.34) if is_blood else Color(0.84, 0.93, 1.0))
	var spark_cnt := 8 if warrior.bladestorm_overloaded else 6
	for i in range(spark_cnt):
		var a := warrior.spin_angle + float(i) * (TAU / float(spark_cnt)) + randf_range(-0.22, 0.22)
		var rim := warrior.pos + Vector2(cos(a), sin(a)) * (r * randf_range(0.76, 0.96))
		var tang := Vector2(-sin(a), cos(a)) * randf_range(210.0, 275.0) + Vector2(cos(a), sin(a)) * 75.0
		vfx_items.append(VfxItem.make_spark(rim, tang, spark_col, randf_range(3.2, 5.4), 0.30))
	vfx_items.append(VfxItem.make_smoke(warrior.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), Vector2(randf_range(-45, 45), randf_range(-45, 45)), 16.0, 38.0, Color(0.46, 0.42, 0.40, 0.24), 0.36))

	var lightning_procced := false
	var bs_sunder := GameData.has_glyph("bs_sunder")
	var bs_bloodspin := GameData.has_glyph("bs_bloodspin")
	var ww_pow_r := GameData.get_talent_rank("whirlwind_power")
	var ww_leap_r := GameData.get_talent_rank("whirlwind_leap_cdr")
	var ww_dur_r := GameData.get_talent_rank("whirlwind_duration")
	var has_ww3 := GameData.has_set_bonus("whirlwind_set", 3)
	var has_ww7 := GameData.has_set_bonus("whirlwind_set", 7)
	var has_titan_fury := GameData.has_talent("titan_fury")
	var titan_mult := (1.0 + float(warrior.titan_fury_spin_stacks) * 0.04) if has_titan_fury else 1.0
	var spin_mult := (1.0 + warrior.get_gear_bonus("spin_dmg") + float(ww_pow_r) * 0.08 + (0.42 if has_ww3 else 0.0)) * titan_mult
	var tf_chance := 0.46 if has_ww3 else 0.28
	var ww7_cdr_done := false
	var bs_hits := 0
	for e in _get_alive_enemies():
		if warrior.pos.distance_to(e.pos) <= r + e.radius:
			bs_hits += 1
			var dmg := warrior.atk * GameData.BLADESTORM_DMG_MULT * (1.18 if warrior.bladestorm_overloaded else 1.0) * spin_mult
			var res := _deal_warrior_damage(e, dmg, false, false, false, false, true, bs_sunder)
			if warrior.bladestorm_overloaded:
				e.apply_bleed(warrior.atk * 0.40, 3.0)
			if bs_sunder and res["crit"]:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
			if not lightning_procced and warrior.weapon_id == "thunderfury" and randf() < tf_chance:
				lightning_procced = true
				if has_ww3:
					vfx_items.append(VfxItem.make_shockwave(warrior.pos, r * 0.45, r * 1.12, Color(0.45, 0.94, 1.0), 0.24, 5.5))
				_trigger_chain_lightning(e)
			if res["crit"]:
				if has_titan_fury:
					warrior.titan_fury_spin_stacks = mini(10, warrior.titan_fury_spin_stacks + 1)
				if has_ww7 and not ww7_cdr_done:
					ww7_cdr_done = true
					warrior.bladestorm_cd = maxf(0.0, warrior.bladestorm_cd - 0.25)
				if ww_leap_r > 0:
					warrior.leap_cd = maxf(0.0, warrior.leap_cd - float(ww_leap_r) * 0.15)
					_gain_rage(float(ww_leap_r) * 1.0)
			if res["killed"] and warrior.has_anima("endless_spin") and warrior.bladestorm_bonus_time < 2.4:
				_bump_telemetry("anima_procs", 1)
				warrior.bladestorm_timer += 0.4
				warrior.bladestorm_bonus_time += 0.4
	if bs_hits > 0:
		var leech_pct := 0.0
		if bs_bloodspin:
			leech_pct += minf(0.048, float(bs_hits) * 0.012)
		if ww_dur_r > 0:
			leech_pct += minf(0.048, float(bs_hits) * float(ww_dur_r) * 0.004)
		if leech_pct > 0.0:
			warrior.heal(warrior.max_hp * minf(0.075, leech_pct))

func _spawn_flying_axes(alive_enemies: Array[EnemyEntity]) -> void:
	if alive_enemies.is_empty():
		return
	_bump_telemetry("anima_procs", 1)
	for i in range(2):
		var target := alive_enemies[randi() % alive_enemies.size()]
		var dir := (target.pos - warrior.pos).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector2.UP
		var axe := ProjectileEntity.new(
			ProjectileEntity.OwnerTeam.PLAYER,
			warrior.pos,
			dir * 460.0,
			warrior.atk * 0.95,
			12.0,
			Color(1.0, 0.78, 0.25)
		)
		axe.piercing = true
		axe.is_axe = true
		axe.dmg_source = "bladestorm"
		axe.life = 1.1
		projectiles.append(axe)

# ======================== 技能 3：英勇飞跃（大跳：点按/拖拽防遮挡/拖回取消） ========================

func can_use_leap() -> bool:
	if phase == RunPhase.GATE_SELECT and warrior.state != WarriorEntity.State.DEAD:
		return true
	return phase == RunPhase.FIGHTING and warrior.state != WarriorEntity.State.DEAD and warrior.leap_cd <= 0.0 and warrior.state != WarriorEntity.State.LEAPING

func begin_leap_aim() -> void:
	if not can_use_leap():
		return
	is_aiming_leap = true
	leap_aim_canceled = false
	leap_slowmo_remaining = GameData.LEAP_SLOWMO_DURATION
	leap_aim_world_pos = _compute_auto_leap_dest()

func update_leap_aim_offset(screen_drag_delta: Vector2, is_in_cancel_zone: bool = false) -> void:
	if not is_aiming_leap:
		return
	leap_aim_canceled = is_in_cancel_zone
	if leap_aim_canceled:
		return
	# 单手拇指全向微操：1.65x 阻尼映射让单手轻松覆满最大射程；上推保留防遮挡偏移，下拉自由后撤躲圈
	var up_bias := clampf(-screen_drag_delta.y / 58.0, 0.0, 1.0) * -44.0
	var world_offset := screen_drag_delta * 1.65 + Vector2(0.0, up_bias)
	if world_offset.length() > GameData.LEAP_MAX_RANGE:
		world_offset = world_offset.normalized() * GameData.LEAP_MAX_RANGE
	var candidate := warrior.pos + world_offset
	var hw := get_current_room_half_width()
	candidate.x = clampf(candidate.x, room_center_x - hw + 24.0, room_center_x + hw - 24.0)
	candidate.y = clampf(candidate.y, room_center_y - 360.0 if phase == RunPhase.GATE_SELECT else room_center_y - 245.0, room_center_y + 245.0)
	leap_aim_world_pos = candidate

func set_leap_aim_screen_pos(screen_pos: Vector2) -> void:
	if not is_aiming_leap:
		return
	leap_aim_canceled = false
	var world_pt := _screen_to_world(screen_pos)
	var world_offset := world_pt - warrior.pos
	if world_offset.length() > GameData.LEAP_MAX_RANGE:
		world_offset = world_offset.normalized() * GameData.LEAP_MAX_RANGE
	var candidate := warrior.pos + world_offset
	var hw := get_current_room_half_width()
	candidate.x = clampf(candidate.x, room_center_x - hw + 24.0, room_center_x + hw - 24.0)
	candidate.y = clampf(candidate.y, room_center_y - 360.0 if phase == RunPhase.GATE_SELECT else room_center_y - 245.0, room_center_y + 245.0)
	leap_aim_world_pos = candidate

func cancel_leap_aim() -> void:
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0

func commit_leap(use_aim_pos: bool, allow_buffer: bool = true) -> bool:
	if phase == RunPhase.GATE_SELECT and warrior.state != WarriorEntity.State.DEAD:
		if use_aim_pos and leap_aim_canceled:
			cancel_leap_aim()
			return false
		var side := 0
		if use_aim_pos and is_aiming_leap:
			side = 0 if leap_aim_world_pos.x <= room_center_x else 1
		else:
			side = 1
		cancel_leap_aim()
		return choose_branch_gate(side, true)
	if phase == RunPhase.TRANSITIONING and allow_buffer and warrior.state != WarriorEntity.State.DEAD:
		cancel_leap_aim()
		_queue_action("leap")
		buffer_timer = 0.55
		return false
	if use_aim_pos and leap_aim_canceled:
		cancel_leap_aim()
		_spawn_floating_text(warrior.pos + Vector2(0, -30), "已取消大跳", Color(0.76, 0.78, 0.85), 15, 0.6, 1.1)
		return false
	var dest := leap_aim_world_pos if (use_aim_pos and is_aiming_leap) else _compute_auto_leap_dest()
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0
	if not can_use_leap():
		if allow_buffer and warrior.leap_cd <= GameData.INPUT_BUFFER_WINDOW:
			_queue_action("leap")
		return false

	warrior.leap_cd = warrior.get_leap_cd_base()
	warrior.leap_evade_armed = _is_point_in_danger(warrior.pos, 14.0)
	warrior.state = WarriorEntity.State.LEAPING
	warrior.leap_start = warrior.pos
	warrior.leap_dest = dest
	warrior.leap_elapsed = 0.0
	warrior.leap_duration = GameData.LEAP_AIR_TIME
	warrior.leap_height = 0.0
	warrior.apply_squash(0.82, 1.24)
	if dest.distance_to(warrior.pos) > 1.0:
		warrior.facing_angle = (dest - warrior.pos).angle()
	# 起跳烟尘爆裂环
	for i in range(6):
		var ang := float(i) * (TAU / 6.0)
		vfx_items.append(VfxItem.make_smoke(warrior.pos, Vector2(cos(ang), sin(ang)) * 70.0, 12.0, 28.0, Color(0.62, 0.56, 0.48, 0.38), 0.34))
	SfxManager.play("leap_jump", 0.06)
	return true

func _compute_auto_leap_dest() -> Vector2:
	var hw := get_current_room_half_width()
	if phase == RunPhase.GATE_SELECT:
		return Vector2(room_center_x, room_center_y - 310.0)
	var alive := _get_alive_enemies()
	var best_pos := warrior.pos + Vector2(0, -140.0)
	var best_score := -INF
	for e in alive:
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.LEAP_MAX_RANGE + 40.0:
			continue
		var score := 0.0
		for other in alive:
			if e.pos.distance_to(other.pos) <= GameData.LEAP_RADIUS:
				score += 1.0
		if e.archetype == EnemyEntity.Archetype.GOBLIN:
			score += 4.2
		elif e.archetype == EnemyEntity.Archetype.CRYSTAL:
			score += 3.8
		elif e.archetype == EnemyEntity.Archetype.PRIEST:
			score += 2.6
		elif e.archetype == EnemyEntity.Archetype.CASTER:
			score += 1.5
		if score > best_score:
			best_score = score
			best_pos = e.pos
	best_pos.x = clampf(best_pos.x, room_center_x - hw + 24.0, room_center_x + hw - 24.0)
	best_pos.y = clampf(best_pos.y, room_center_y - 245.0, room_center_y + 245.0)
	return best_pos

func _tick_leap(dt: float) -> void:
	warrior.leap_elapsed += dt
	var t := clampf(warrior.leap_elapsed / warrior.leap_duration, 0.0, 1.0)
	warrior.pos = warrior.leap_start.lerp(warrior.leap_dest, t)
	warrior.leap_height = sin(t * PI) * 118.0
	if t >= 1.0:
		warrior.leap_height = 0.0
		_on_leap_land()

func _on_leap_land() -> void:
	warrior.state = WarriorEntity.State.AUTO_ADVANCE
	warrior.post_leap_grace = 0.60
	warrior.apply_squash(1.34, 0.68)
	var lc_rank := GameData.get_talent_rank("leap_cooldown")
	_gain_rage(GameData.LEAP_RAGE_GAIN + float(lc_rank) * 4.0)

	# M3 地形躲避正反馈：从红圈/火山/毒池起跳并精准落入安全区触发「身法闪避!」(+16怒、+6%回血、强化致死重劈、返还 35% 冲锋CD)
	if warrior.leap_evade_armed:
		warrior.leap_evade_armed = false
		if not _is_point_in_danger(warrior.pos, 4.0):
			_bump_telemetry("hazard_dodges", 1)
			_record_career_feat("tactical_counters", 1)
			add_combo_hit(1, 14.0)
			_gain_rage(16.0)
			warrior.heal(warrior.max_hp * 0.06)
			warrior.forced_mortal_strike = true
			warrior.refund_charge_cd_ratio(0.35)
			SfxManager.play("reflect_up", 0.08, 1.0)
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 14.0, 128.0, Color(0.42, 0.96, 1.0), 0.34, 7.5))
			vfx_items.append(VfxItem.make_light_burst(warrior.pos, 92.0, Color(0.55, 0.98, 1.0), 0.22))
			_spawn_floating_text(warrior.pos + Vector2(0, -64), "身法闪避!", Color(0.46, 0.96, 1.0), 21, 0.95, 1.48, true)

	var bs_rank := GameData.get_talent_rank("bounding_stride")
	if bs_rank > 0:
		warrior.leap_haste_timer = 2.0
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * float(bs_rank) * 0.06)
		warrior.shield_timer = maxf(warrior.shield_timer, 3.0)

	var leap_quake := GameData.has_glyph("leap_quake")
	var has_quake3 := GameData.has_set_bonus("quake_set", 3)
	var has_quake5 := GameData.has_set_bonus("quake_set", 5)
	var has_quake7 := GameData.has_set_bonus("quake_set", 7)
	var li_rank := GameData.get_talent_rank("leap_impact")
	var ls_rank := GameData.get_talent_rank("leap_stun")
	var leap_r := GameData.LEAP_RADIUS * (1.18 if leap_quake else 1.0) * (1.18 if has_quake3 else 1.0) * (1.0 + float(li_rank) * 0.05)
	var jump_dist := warrior.leap_start.distance_to(warrior.leap_dest)
	var meteor := warrior.has_anima("meteor_drop")
	var dist_bonus := (clampf(jump_dist / GameData.LEAP_MAX_RANGE, 0.0, 1.0) * 1.2) if meteor else 0.0
	var leap_bonus_mult := 1.0 + warrior.get_gear_bonus("leap_dmg") + (0.18 if has_quake3 else 0.0)
	var dmg := warrior.atk * GameData.LEAP_DMG_MULT * (1.0 + float(li_rank) * 0.10) * leap_bonus_mult * (1.0 + dist_bonus)
	if has_quake3 or warrior.weapon_id == "earthshaker":
		warrior.quake_surge_timer = 3.2

	SfxManager.play("leap_land", 0.05, 2.5)
	_trigger_hitstop(0.054)
	_add_shake(15.5)
	_add_cam_punch(Vector2(0.0, 16.0), 0.052)
	_flash_screen(Color(1.0, 0.46, 0.14), 0.16)
	_add_decal(VfxItem.make_crater(warrior.pos, leap_r * 1.12))
	# M3 大跳裂地熔岩：6 道放射状炽热岩浆裂隙 + 双地震冲击波 + 炽红飞石与熔岩火星
	vfx_items.append(VfxItem.make_lava_crack(warrior.pos, leap_r * 1.06, 2.8))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, leap_r * 1.28, Color(1.0, 0.48, 0.14), 0.40, 11.5))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 10.0, leap_r * 0.84, Color(1.0, 0.90, 0.42), 0.28, 6.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, leap_r * 1.38, Color(1.0, 0.56, 0.16), 0.30))
	vfx_items.append(VfxItem.make_hit_star(warrior.pos, 96.0, Color(1.0, 0.88, 0.42), 0.24))
	_spawn_sparks(warrior.pos, 24, Color(1.0, 0.58, 0.18))
	# 飞溅滚烫碎石块 + 炽热尘浪
	for i in range(12):
		var ang := float(i) * (TAU / 12.0) + randf_range(-0.18, 0.18)
		var spd := randf_range(105.0, 225.0)
		var rock_col := Color(0.95, 0.44, 0.14) if (i % 3 == 0) else Color(0.46, 0.40, 0.42)
		vfx_items.append(VfxItem.make_debris(warrior.pos, Vector2(cos(ang), sin(ang)) * spd, rock_col, randf_range(4.5, 7.5), randf_range(0.45, 0.65)))
	for i in range(8):
		var ang := float(i) * (TAU / 8.0)
		vfx_items.append(VfxItem.make_smoke(warrior.pos + Vector2(cos(ang), sin(ang)) * 18.0, Vector2(cos(ang), sin(ang)) * 130.0, 18.0, 46.0, Color(0.72, 0.42, 0.28, 0.36), 0.44))
	_break_destructibles_in_radius(warrior.pos, leap_r * 1.1)

	var hits := 0
	var hit_boss := false
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d <= leap_r + e.radius:
			hits += 1
			if e.archetype == EnemyEntity.Archetype.BOSS:
				hit_boss = true
			if ls_rank > 0:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				if e.is_casting and e.cast_interruptible:
					var lk := e.cast_kind
					if e.interrupt_cast(1.3 + float(ls_rank) * 0.3):
						stat_interrupts += 1
						_record_career_feat("interrupts_and_breaks", 1)
						_record_career_feat("tactical_counters", 1)
						if e.archetype == EnemyEntity.Archetype.BOSS:
							_apply_boss_interrupt_punish(e, lk)
				if e.archetype != EnemyEntity.Archetype.BOSS:
					e.stun_timer = maxf(e.stun_timer, 0.3 + float(ls_rank) * 0.5)
			if leap_quake and e.archetype != EnemyEntity.Archetype.BOSS:
				e.stun_timer = maxf(e.stun_timer, 1.5)
			_deal_warrior_damage(e, dmg, meteor, true, false, false, false, true, "leap")
			if li_rank > 0 and (e.archetype == EnemyEntity.Archetype.MELEE or e.archetype == EnemyEntity.Archetype.CASTER or e.archetype == EnemyEntity.Archetype.PRIEST or e.archetype == EnemyEntity.Archetype.BOMBER):
				_apply_micro_knockback(e, warrior.pos, 34.0)
	if hits > 0:
		_record_career_feat("leap_hits", hits)

	# M2 裂地震岳 3 件套：落地留 3s 灼热熔岩池持续灼烧敌军
	if has_quake3:
		_bump_telemetry("set_procs", 1)
		var q_pool := HazardEntity.make_fire_ring(warrior.pos, leap_r * 0.92, warrior.atk * 0.48 * leap_bonus_mult)
		q_pool.dmg_source = "leap"
		hazards.append(q_pool)

	# 先引爆场上已有的熔岩线（心能【灼热路径】、裂地5件或 5★ 裂地者战锤），再劈出新熔岩裂隙
	if warrior.has_anima("searing_path") or has_quake5 or (warrior.weapon_id == "earthshaker" and GameData.get_legendary_stars("earthshaker") >= 5):
		for h in hazards:
			if h.kind == HazardEntity.Kind.LAVA_LINE and not h.triggered:
				var closest := Geometry2D.get_closest_point_to_segment(warrior.pos, h.pos, h.end_pos)
				if warrior.pos.distance_to(closest) <= leap_r + 32.0:
					h.triggered = true
					h.life = 0.0
					_detonate_lava_line(h)

	if warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if has_quake5 and (hits >= 2 or hit_boss):
		_bump_telemetry("set_procs", 1)
		warrior.leap_cd = maxf(0.0, warrior.leap_cd - 2.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -82), "震岳急跃!", Color(1.0, 0.56, 0.16), 18, 0.90, 1.32)

	if has_quake7:
		_bump_telemetry("set_procs", 1)
		var max_chg_q := warrior.get_max_charge_charges()
		warrior.charge_charges = mini(max_chg_q, warrior.charge_charges + 1)
		if warrior.charge_charges >= max_chg_q:
			warrior.charge_cd = 0.0
		var q1 := HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.22, 0.42, warrior.atk * 0.95 * leap_bonus_mult)
		q1.force_crit = true
		q1.dmg_source = "set_proc"
		var q2 := HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.52, 0.84, warrior.atk * 1.20 * leap_bonus_mult)
		q2.force_crit = true
		q2.dmg_source = "set_proc"
		hazards.append(q1)
		hazards.append(q2)
		_spawn_floating_text(warrior.pos + Vector2(0, -98), "震岳连震!", Color(1.0, 0.48, 0.12), 20, 0.98, 1.44, true)

	if GameData.has_glyph("leap_wind") and warrior.leap_wind_icd <= 0.0:
		warrior.leap_wind_icd = 12.0
		warrior.forced_mortal_strike = true
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -74), "免费斩杀!", Color(1.0, 0.42, 0.34), 19, 0.95, 1.35)

	# v0.6/M2 血戮处决 5 件套：大跳命中重置 1 层冲锋 + 3s 免费斩杀(8s冷却)
	if hits > 0 and GameData.has_set_bonus("executioner_set", 5) and warrior.exec_set5_icd <= 0.0:
		_bump_telemetry("set_procs", 1)
		warrior.exec_set5_icd = 8.0
		var max_chg := warrior.get_max_charge_charges()
		warrior.charge_charges = mini(max_chg, warrior.charge_charges + 1)
		if warrior.charge_charges >= max_chg:
			warrior.charge_cd = 0.0
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -90), "免费斩杀!", Color(1.0, 0.34, 0.44), 19, 0.95, 1.38)

	if warrior.has_anima("unstoppable") and (hits >= 3 or hit_boss):
		_bump_telemetry("anima_procs", 1)
		warrior.reset_charge()
		_spawn_floating_text(warrior.pos + Vector2(0, -56), "冲锋重置!", Color(1.0, 0.78, 0.24), 19, 0.95, 1.35)

	if warrior.has_anima("titan_landing"):
		_bump_telemetry("anima_procs", 1)
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.20)
		warrior.shield_timer = 4.0
		_spawn_floating_text(warrior.pos + Vector2(0, -34), "护盾!", Color(0.45, 0.85, 1.0), 17, 0.80, 1.2)

	if warrior.has_anima("triple_quake"):
		_bump_telemetry("anima_procs", 1)
		var tq1 := HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.25, 0.55, warrior.atk * 1.35 * leap_bonus_mult)
		tq1.dmg_source = "leap"
		var tq2 := HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.55, 1.10, warrior.atk * 1.65 * leap_bonus_mult)
		tq2.dmg_source = "leap"
		hazards.append(tq1)
		hazards.append(tq2)

func _detonate_lava_line(h: HazardEntity) -> void:
	_bump_telemetry("anima_procs", 1)
	_add_shake(14.0)
	_flash_screen(Color(1.0, 0.42, 0.14), 0.24)
	_spawn_floating_text(warrior.pos + Vector2(0, -64), "熔岩引爆!", Color(1.0, 0.45, 0.15), 24, 1.0, 1.5)
	var det_mult := 1.95 * (1.0 + warrior.get_gear_bonus("leap_dmg") + (0.18 if GameData.has_set_bonus("quake_set", 3) else 0.0))
	for i in range(4):
		var p := h.pos.lerp(h.end_pos, float(i) / 3.0)
		vfx_items.append(VfxItem.make_shockwave(p, 16.0, 105.0, Color(1.0, 0.35, 0.12), 0.34, 8.0))
		_spawn_sparks(p, 8, Color(1.0, 0.52, 0.18))
	for e in _get_alive_enemies():
		var closest := Geometry2D.get_closest_point_to_segment(e.pos, h.pos, h.end_pos)
		if e.pos.distance_to(closest) <= 95.0 + e.radius:
			_deal_warrior_damage(e, warrior.atk * det_mult, true, true, false, false, false, true, "leap")

# ======================== 技能 4：法术反射（盾反） ========================

func _get_reflect_dmg_mult() -> float:
	return 1.0 + warrior.get_gear_bonus("reflect_dmg") + float(GameData.get_talent_rank("reflect_cd")) * 0.15 + (0.45 if GameData.has_set_bonus("bulwark_set", 3) else 0.0)

func try_reflect(allow_buffer: bool = true) -> bool:
	if phase == RunPhase.TRANSITIONING and allow_buffer and warrior.state != WarriorEntity.State.DEAD:
		_queue_action("reflect")
		buffer_timer = 0.55
		return false
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return false
	if warrior.reflect_cd > 0.0:
		if allow_buffer and warrior.reflect_cd <= GameData.INPUT_BUFFER_WINDOW:
			_queue_action("reflect")
		return false

	warrior.reflect_cd = warrior.get_reflect_cd()
	warrior.reflect_timer = warrior.get_reflect_duration()
	warrior.reflect_elapsed = 0.0
	warrior.reflect_used_spell = false
	warrior.reflect_perfect_icd = 0.0
	warrior.reflect_just_ended = false
	SfxManager.play("reflect_up", 0.05)
	if warrior.has_anima("thorns_aegis"):
		_bump_telemetry("anima_procs", 1)
		var ref_m := _get_reflect_dmg_mult()
		vfx_items.append(VfxItem.make_reflect_burst(warrior.pos, 185.0, 0.38))
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, 185.0, Color(0.32, 0.90, 1.0), 0.36, 8.5))
		_spawn_sparks(warrior.pos, 14, Color(0.44, 0.94, 1.0))
		_spawn_floating_text(warrior.pos + Vector2(0, -52), "荆棘壁垒!", Color(0.36, 0.92, 1.0), 19, 0.90, 1.35)
		for e in _get_alive_enemies():
			var d := warrior.pos.distance_to(e.pos)
			if d <= 185.0 + e.radius:
				e.sunder_timer = maxf(e.sunder_timer, 2.5)
				if e.archetype != EnemyEntity.Archetype.BOSS and d > 44.0:
					e.pos = e.pos.lerp(warrior.pos, 0.45)
				_deal_warrior_damage(e, warrior.atk * 1.40 * ref_m, false, true, false, false, false, true, "reflect")
	return true

func _trigger_perfect_reflect_bonus(is_high_threat: bool = false) -> void:
	if not is_high_threat and warrior.reflect_perfect_icd > 0.0:
		return
	if not is_high_threat:
		warrior.reflect_perfect_icd = 0.38
	stat_perfect_reflects += 1
	_record_career_feat("perfect_reflects", 1)
	add_combo_hit(2, 18.0)
	_gain_rage(GameData.REFLECT_PERFECT_RAGE)
	warrior.forced_mortal_strike = true
	warrior.recent_perfect_reflect_flash = 0.85
	warrior.apply_squash(1.22, 0.84)
	SfxManager.play("reflect_perfect", 0.03, 3.0)
	_trigger_hitstop(0.062)
	_add_shake(13.5)
	_add_cam_punch(Vector2.ZERO, 0.056)
	_flash_screen(Color(0.42, 0.92, 1.0), 0.30)
	# M3 完美盾反冲击波：湛蓝鎏金棱镜穹顶爆发 + 双谐波冲击环 + 炽亮星芒与飞溅金蓝火星
	vfx_items.append(VfxItem.make_reflect_burst(warrior.pos, 182.0, 0.48))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 155.0, Color(0.45, 0.96, 1.0), 0.38, 9.5))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 10.0, 98.0, Color(1.0, 0.92, 0.55), 0.26, 5.8))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 146.0, Color(0.48, 0.96, 1.0), 0.28))
	vfx_items.append(VfxItem.make_hit_star(warrior.pos, 92.0, Color(0.82, 0.99, 1.0), 0.24))
	_spawn_sparks(warrior.pos, 18, Color(0.50, 0.95, 1.0))
	_spawn_sparks(warrior.pos, 10, Color(1.0, 0.90, 0.45))
	_spawn_floating_text(warrior.pos + Vector2(0, -56), "弹反!", Color(0.45, 0.94, 1.0), 24, 1.05, 1.60, true)
	var sm_rank := GameData.get_talent_rank("spell_mastery")
	if sm_rank > 0:
		var healed := warrior.heal(warrior.max_hp * float(sm_rank) * 0.06)
		if healed >= 25.0:
			_spawn_floating_text(warrior.pos + Vector2(22, -26), "+%d" % int(round(healed)), Color(0.35, 0.96, 0.56), 16, 0.8, 1.2)
	_apply_bulwark_trinket_proc()
	var ref_mult := _get_reflect_dmg_mult()
	var rt_rank := GameData.get_talent_rank("reflect_thorns")
	if rt_rank > 0:
		warrior.reflect_cd = maxf(0.0, warrior.reflect_cd - float(rt_rank) * 1.2)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 140.0, Color(0.48, 0.96, 1.0), 0.34, 8.0))
		var rt_mult := 0.60 + float(rt_rank) * 0.60 # 120% / 180%
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 140.0 + e.radius:
				_deal_warrior_damage(e, warrior.atk * rt_mult * ref_mult, false, true, false, false, false, true, "reflect")
		_spawn_floating_text(warrior.pos + Vector2(0, -74), "复仇盾猛!", Color(0.46, 0.96, 1.0), 17, 0.85, 1.25)
	if GameData.has_glyph("reflect_shock"):
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 155.0, Color(0.42, 0.94, 1.0), 0.36, 9.0))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 155.0 + e.radius:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				_deal_warrior_damage(e, warrior.atk * 1.8 * ref_mult, false, true, false, false, false, true, "reflect")
	if GameData.has_glyph("reflect_bastion"):
		warrior.reflect_cd = maxf(0.0, warrior.reflect_cd - 2.5)
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.12)
		warrior.shield_timer = maxf(warrior.shield_timer, 3.0)
	if GameData.has_set_bonus("bulwark_set", 5):
		_bump_telemetry("set_procs", 1)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 175.0, Color(0.24, 0.96, 0.78), 0.40, 9.0))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 175.0 + e.radius:
				e.break_guard(2.5)
				if e.archetype == EnemyEntity.Archetype.BOSS:
					_bump_telemetry("boss_staggers", 1)
		_spawn_floating_text(warrior.pos + Vector2(0, -82), "群体破防!", Color(0.24, 0.96, 0.78), 18, 0.90, 1.30)
	if GameData.has_set_bonus("bulwark_set", 7):
		_bump_telemetry("set_procs", 1)
		_gain_rage(50.0)
		warrior.reflect_cd *= 0.5
		warrior.bastion_aura_timer = 4.5
		warrior.bastion_aura_acc = 0.65
		_spawn_floating_text(warrior.pos + Vector2(0, -104), "壁垒圣盾!", Color(0.24, 0.98, 0.80), 20, 1.05, 1.42, true)
	if warrior.has_anima("turn_the_tables"):
		_bump_telemetry("anima_procs", 1)
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -96), "免费斩杀!", Color(1.0, 0.28, 0.38), 19, 1.0, 1.32)

func _stagger_enemy(e: EnemyEntity, duration: float = 2.5, reason: String = "破防!") -> void:
	if e == null or not e.is_alive():
		return
	e.break_guard(duration)
	if e.archetype == EnemyEntity.Archetype.BOSS:
		_bump_telemetry("boss_staggers", 1)
	SfxManager.play("guard_break", 0.04, 2.0)
	_add_shake(10.0)
	vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, e.radius * 3.8, Color(0.48, 0.96, 1.0), 0.36, 8.5))
	vfx_items.append(VfxItem.make_hit_star(e.pos, 76.0, Color(0.78, 0.98, 1.0), 0.22))
	_spawn_sparks(e.pos, 16, Color(0.52, 0.96, 1.0))
	_spawn_floating_text(e.pos + Vector2(0, -48), reason, Color(0.48, 0.98, 1.0), 21, 1.05, 1.48, true)

func _apply_bulwark_trinket_proc() -> void:
	if warrior.trinket_id != "bulwark_azzinoth":
		return
	_bump_telemetry("leg_procs", 1)
	var b_stars := GameData.get_legendary_stars("bulwark_azzinoth")
	var heal_pct := 0.20 if b_stars >= 5 else 0.14
	var healed := warrior.heal(warrior.max_hp * heal_pct)
	if b_stars >= 3:
		warrior.reflect_cd = maxf(0.0, warrior.reflect_cd - 2.0)
	if b_stars >= 5:
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.15)
		warrior.shield_timer = maxf(warrior.shield_timer, 3.0)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, 165.0, Color(0.35, 0.96, 0.64), 0.38, 7.0))
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d <= 165.0:
			e.sunder_timer = maxf(e.sunder_timer, 4.0)
			if e.archetype != EnemyEntity.Archetype.BOSS and d > 44.0:
				e.pos = e.pos.lerp(warrior.pos, 0.5)
	if healed >= 25.0:
		_spawn_floating_text(warrior.pos + Vector2(0, -32), "+%d" % int(round(healed)), Color(0.35, 0.96, 0.64), 17, 0.85, 1.25)

# ======================== 触发第 5 键：连环斩杀（Execute） ========================

func find_execute_target() -> EnemyEntity:
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return null
	var threshold := warrior.get_execute_threshold()
	var exec_range := warrior.get_execute_range()
	var can_defuse := GameData.has_talent("execute_threshold")
	var free_any := warrior.free_execute_timer > 0.0
	var best: EnemyEntity = null
	var best_score := -INF
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > exec_range:
			continue
		var exec_ready := e.is_executable(threshold) or (can_defuse and e.archetype == EnemyEntity.Archetype.BOMBER and e.is_bomb_fusing)
		if not free_any and not exec_ready:
			continue
		# 优先斩杀引爆中的自爆尸拆弹，其次残血连斩，再优先 Boss/祭司/精英
		var score := -d
		if can_defuse and e.archetype == EnemyEntity.Archetype.BOMBER and e.is_bomb_fusing:
			score += 720.0
		elif exec_ready:
			score += 600.0
		elif e.archetype == EnemyEntity.Archetype.BOSS:
			score += 320.0
		elif e.archetype == EnemyEntity.Archetype.PRIEST:
			score += 240.0
		elif e.archetype == EnemyEntity.Archetype.ELITE:
			score += 180.0
		if score > best_score:
			best = e
			best_score = score
	return best

func can_use_execute() -> bool:
	if warrior.execute_anim_timer > 0.0:
		return false
	if warrior.execute_cd > 0.0 and warrior.free_execute_timer <= 0.0:
		return false
	return find_execute_target() != null

func try_execute(allow_buffer: bool = true) -> bool:
	var target := find_execute_target()
	if target == null:
		return false
	if warrior.state == WarriorEntity.State.LEAPING or warrior.execute_anim_timer > 0.0:
		if allow_buffer:
			_queue_action("execute")
		return false
	if warrior.execute_cd > 0.0 and warrior.free_execute_timer <= 0.0:
		if allow_buffer and warrior.execute_cd <= 0.20:
			_queue_action("execute")
		return false

	if warrior.free_execute_timer > 0.0:
		warrior.free_execute_timer = 0.0

	var was_fusing_bomber := (target.archetype == EnemyEntity.Archetype.BOMBER and target.is_bomb_fusing)
	var origin := warrior.pos
	var dir := (target.pos - origin).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.UP
	warrior.pos = target.pos - dir * (target.radius + warrior.radius + 4.0)
	warrior.facing_angle = dir.angle()
	warrior.visual_facing = dir.angle()
	warrior.start_swing(true)
	warrior.state = WarriorEntity.State.EXECUTING
	warrior.execute_anim_timer = 0.18

	var arms_exec_mult := 1.25 if warrior.spec_id == "arms" else 1.0
	var exec_pow_mult := 1.0 + float(GameData.get_talent_rank("execute_power")) * 0.10
	var stack_bonus := float(warrior.execute_chain_stacks) * 0.30 if warrior.has_anima("bloodlust_chain") else 0.0
	var exec_gear_mult := 1.0 + warrior.get_gear_bonus("exec_dmg")
	var dmg := warrior.atk * GameData.EXECUTE_DMG_MULT * arms_exec_mult * exec_pow_mult * (1.0 + stack_bonus) * exec_gear_mult

	stat_executes += 1
	SfxManager.play("execute", 0.04, 3.5)
	_trigger_hitstop(0.068)
	_execute_slowmo_timer = 0.24
	_crit_hitstop_cd = 0.24
	_add_shake(18.0)
	_add_cam_punch(dir * 20.0, 0.095)
	execute_vignette = 1.0
	_flash_screen(Color(1.0, 0.14, 0.24), 0.30)
	vfx_items.append(VfxItem.make_afterimage(origin, warrior.get_current_radius(), Color(1.0, 0.18, 0.28), 0.38, dir.angle()))
	vfx_items.append(VfxItem.make_execute_slash(origin, target.pos))
	# M3 处决目标交叉「×」字菱形猩红绝命斩光 + 血雾爆裂 + 双侧斩杀弧刃
	var x_span := 64.0
	vfx_items.append(VfxItem.make_execute_slash(target.pos + Vector2(-x_span, -x_span), target.pos + Vector2(x_span, x_span), Color(1.0, 0.16, 0.26)))
	vfx_items.append(VfxItem.make_execute_slash(target.pos + Vector2(x_span, -x_span), target.pos + Vector2(-x_span, x_span), Color(1.0, 0.80, 0.28)))
	vfx_items.append(VfxItem.make_slash(warrior.pos, dir.angle(), 114.0, 2.7, Color(1.0, 0.18, 0.28), 0.30, 16.0, false))
	vfx_items.append(VfxItem.make_slash(warrior.pos, dir.angle(), 92.0, 2.3, Color(1.0, 0.86, 0.36), 0.25, 11.0, true))
	vfx_items.append(VfxItem.make_light_burst(target.pos, 162.0, Color(1.0, 0.18, 0.28), 0.34))
	vfx_items.append(VfxItem.make_hit_star(target.pos, 116.0, Color(1.0, 0.90, 0.72), 0.30))
	vfx_items.append(VfxItem.make_shockwave(target.pos, 16.0, 158.0, Color(1.0, 0.18, 0.28), 0.40, 10.5))
	vfx_items.append(VfxItem.make_shockwave(target.pos, 10.0, 104.0, Color(1.0, 0.84, 0.34), 0.28, 6.0))
	for bi in range(6):
		var ba := float(bi) * (TAU / 6.0) + randf_range(-0.2, 0.2)
		vfx_items.append(VfxItem.make_smoke(target.pos + Vector2(cos(ba), sin(ba)) * 12.0, Vector2(cos(ba), sin(ba)) * 115.0, 14.0, 40.0, Color(0.76, 0.08, 0.16, 0.44), 0.42))
	_add_decal(VfxItem.make_blood_decal(target.pos, 46.0))
	_spawn_sparks(target.pos, 26, Color(1.0, 0.22, 0.32))
	_spawn_directional_sparks(target.pos, dir, 16, Color(1.0, 0.86, 0.34))

	var res := _deal_warrior_damage(target, dmg, true, true, true, false, false, true, "execute")
	_gain_rage(GameData.EXECUTE_RAGE_GAIN)
	if warrior.spec_id == "arms":
		var exec_heal := warrior.heal(warrior.max_hp * 0.05)
		if exec_heal >= 24.0:
			_spawn_floating_text(warrior.pos + Vector2(18, -28), "+%d" % int(round(exec_heal)), Color(0.36, 0.94, 0.52), 14, 0.62, 1.08)

	# M2 重伤流血/血爆裂伤联动：斩杀命中流血目标立刻引爆剩余流血伤害并叠 2 层影之哀伤灵魂！
	if target.bleed_timer > 0.0 and target.bleed_dps > 0.0:
		var has_rend := warrior.has_anima("crimson_rend")
		var rem_bleed := target.bleed_dps * target.bleed_timer
		target.bleed_timer = 0.0
		var rend_mult := 3.0 if has_rend else 1.6
		if has_rend:
			_bump_telemetry("anima_procs", 1)
			var rh := warrior.heal(warrior.max_hp * 0.08)
			if rh >= 24.0:
				_spawn_floating_text(warrior.pos + Vector2(-24, -30), "+%d" % int(round(rh)), Color(0.36, 0.96, 0.52), 16, 0.72, 1.2)
		vfx_items.append(VfxItem.make_shockwave(target.pos, 14.0, 128.0, Color(1.0, 0.16, 0.30), 0.34, 8.5))
		_spawn_sparks(target.pos, 16, Color(1.0, 0.24, 0.34))
		_spawn_floating_text(target.pos + Vector2(0, -48), "血爆裂伤!", Color(1.0, 0.24, 0.36), 20, 0.95, 1.45, true)
		if target.is_alive():
			var r_res := _deal_warrior_damage(target, rem_bleed * rend_mult, true, true, false, true, false, true, "execute")
			if bool(r_res["killed"]):
				res["killed"] = true
		if warrior.weapon_id == "shadowmourne":
			_add_shadowmourne_stack()
			_add_shadowmourne_stack()

	# M2 血戮处决 3 件套：斩杀命中后刷新重伤流血，衔接下一轮血爆裂伤
	if target.is_alive() and GameData.has_set_bonus("executioner_set", 3):
		target.apply_bleed(warrior.atk * 0.48, 3.5)

	if res["killed"]:
		warrior.execute_cd = 0.0
		target.is_bomb_fusing = false
		target.is_telegraphing = false
		_record_career_feat("total_executes", 1)
		if was_fusing_bomber:
			_record_career_feat("tactical_counters", 1)
		warrior.execute_chain_window = GameData.EXECUTE_CHAIN_WINDOW
		_bump_telemetry("exec_chains", 1)
		if warrior.has_anima("bloodlust_chain"):
			_bump_telemetry("anima_procs", 1)
			warrior.execute_chain_stacks = mini(5, warrior.execute_chain_stacks + 1)
		var ecc_r := GameData.get_talent_rank("execute_chain_cdr")
		if ecc_r > 0:
			warrior.reduce_all_cooldowns(float(ecc_r) * 0.8)
			_gain_rage(float(ecc_r) * 8.0)
		if warrior.trinket_id == "grim_toll":
			_bump_telemetry("leg_procs", 1)
			var gt_cdr := 3.0 if GameData.get_legendary_stars("grim_toll") >= 3 else 2.0
			warrior.reduce_all_cooldowns(gt_cdr)
			_spawn_floating_text(warrior.pos + Vector2(0, -78), "全CD -%ds" % int(gt_cdr), Color(1.0, 0.34, 0.44), 17, 0.85, 1.30)
		if GameData.has_set_bonus("executioner_set", 7):
			_bump_telemetry("set_procs", 1)
			vfx_items.append(VfxItem.make_shockwave(target.pos, 20.0, 170.0, Color(1.0, 0.20, 0.32), 0.40, 10.0))
			vfx_items.append(VfxItem.make_light_burst(target.pos, 140.0, Color(1.0, 0.22, 0.32), 0.30))
			_spawn_sparks(target.pos, 18, Color(1.0, 0.26, 0.36))
			warrior.reduce_all_cooldowns(2.0)
			for other in _get_alive_enemies():
				if other.id != target.id and target.pos.distance_to(other.pos) <= 165.0 + other.radius:
					_deal_warrior_damage(other, warrior.atk * 2.4, true, true, false, false, false, true, "set_proc")
			_spawn_floating_text(warrior.pos + Vector2(0, -98), "血爆!", Color(1.0, 0.28, 0.40), 20, 0.95, 1.45, true)
		var kill_lbl := "拆弹!" if was_fusing_bomber else "连环斩杀!"
		_spawn_floating_text(warrior.pos + Vector2(0, -56), kill_lbl, Color(1.0, 0.22, 0.30), 23, 0.95, 1.55, true)
	else:
		# 对 Boss/高血精英未击杀时进入 1.45s 终结节奏冷却（受急速/天神加速），杜绝残血 Boss 0.15s 机枪连点瞬间蒸发
		warrior.execute_cd = 1.45
		# M2 血戮处决 7 件套：斩杀首领/精英未击杀亦触发 150% 血色回响并缩减全技能 CD 1.0s
		if GameData.has_set_bonus("executioner_set", 7) and target.is_alive() and (target.archetype == EnemyEntity.Archetype.BOSS or target.archetype == EnemyEntity.Archetype.ELITE):
			_bump_telemetry("set_procs", 1)
			warrior.reduce_all_cooldowns(1.0)
			vfx_items.append(VfxItem.make_shockwave(target.pos, 16.0, 128.0, Color(1.0, 0.20, 0.36), 0.34, 8.5))
			_spawn_sparks(target.pos, 14, Color(1.0, 0.28, 0.40))
			_spawn_floating_text(target.pos + Vector2(0, -68), "血色重斩!", Color(1.0, 0.30, 0.44), 19, 0.90, 1.40, true)
			_deal_warrior_damage(target, warrior.atk * 1.50, true, true, false, true, false, true, "set_proc")
	return true

# ======================== 伤害结算 / 死亡 / 怒气 ========================

func _deal_warrior_damage(target: EnemyEntity, base_dmg: float, force_crit: bool, heavy_hit: bool, is_execute: bool = false, suppress_shadowmourne: bool = false, is_rapid_tick: bool = false, ignore_shield: bool = false, dmg_source: String = "") -> Dictionary:
	var blocked := (not ignore_shield) and (not is_execute) and target.is_frontal_blocked(warrior.pos)
	var is_crit := (not blocked) and (force_crit or (randf() < warrior.get_crit_chance()))
	var raw := base_dmg * (0.30 if blocked else (warrior.get_crit_mult() if is_crit else 1.0))
	var final_dmg := target.apply_damage(raw)
	var src_key := dmg_source
	if src_key == "":
		src_key = "execute" if is_execute else ("bladestorm" if is_rapid_tick else "proc")
	run_dmg_breakdown[src_key] = float(run_dmg_breakdown.get(src_key, 0.0)) + final_dmg
	if target.archetype == EnemyEntity.Archetype.BOSS:
		run_telemetry["boss_dmg"] = float(run_telemetry.get("boss_dmg", 0.0)) + final_dmg

	# M2 不朽壁垒 5 件套：攻击破防/破甲目标额外附加 45% 盾猛碎甲伤害！
	if not blocked and target.is_alive() and (target.stagger_timer > 0.0 or target.sunder_timer > 0.0) and src_key != "set_proc" and src_key != "bleed" and not is_rapid_tick and GameData.has_set_bonus("bulwark_set", 5):
		var crush_dmg := target.apply_damage(final_dmg * 0.45)
		run_dmg_breakdown["set_proc"] = float(run_dmg_breakdown.get("set_proc", 0.0)) + crush_dmg
		if target.archetype == EnemyEntity.Archetype.BOSS:
			run_telemetry["boss_dmg"] = float(run_telemetry.get("boss_dmg", 0.0)) + crush_dmg
		_spawn_sparks(target.pos, 4, Color(0.28, 0.96, 0.88))

	var style_gain := 14.0 if is_execute else (1.0 if blocked else (5.5 if is_crit else 2.8))
	add_combo_hit(1, style_gain)

	# 铁棘领主二阶段荆棘反甲：按首领攻击力比例反伤，提醒精准盾反或打断破防直接清甲再倾泻大风车
	if target.thorns_timer > 0.0 and not is_execute and not ignore_shield and _thorns_recoil_cd <= 0.0:
		_thorns_recoil_cd = 0.45
		if not warrior.is_reflecting() and not warrior.is_airborne_invulnerable():
			var recoil := warrior.apply_damage(target.atk * 0.42)
			if recoil > 1.0:
				run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + recoil
				_spawn_floating_text(warrior.pos + Vector2(-24, -26), "荆棘 -%d" % int(round(recoil)), Color(1.0, 0.42, 0.22), 14, 0.6, 1.1)

	# 每次命中均产生锋利十字星芒与定向溅射火花；暴击额外爆出炽金受击环
	var hit_col := Color(0.55, 0.85, 1.0) if blocked else (Color(1.0, 0.24, 0.32) if is_execute else (Color(1.0, 0.86, 0.28) if is_crit else Color(1.0, 0.94, 0.82)))
	var star_sz := 68.0 if is_execute else (52.0 if is_crit else (36.0 if heavy_hit else 26.0))
	vfx_items.append(VfxItem.make_hit_star(target.pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)), star_sz, hit_col, 0.18 if is_crit else 0.13))
	_spawn_directional_sparks(target.pos, (target.pos - warrior.pos).normalized(), 10 if is_crit else 4, hit_col)
	if is_crit and not is_rapid_tick and not is_execute:
		vfx_items.append(VfxItem.make_shockwave(target.pos, 8.0, 48.0, Color(1.0, 0.88, 0.32), 0.20, 5.0))
		vfx_items.append(VfxItem.make_light_burst(target.pos, 58.0, Color(1.0, 0.84, 0.28), 0.17))
	elif blocked and not is_rapid_tick:
		vfx_items.append(VfxItem.make_shockwave(target.pos, 6.0, 32.0, Color(0.56, 0.90, 1.0), 0.17, 4.2))

	var txt := str(int(round(final_dmg)))
	if blocked:
		if _shield_block_sfx_cd <= 0.0:
			_shield_block_sfx_cd = 0.22
			SfxManager.play("shield_block", 0.06, -1.0)
		_spawn_floating_text(target.pos + Vector2(0, -18), "格挡 " + txt, Color(0.58, 0.86, 1.0), 14, 0.58, 1.08, false)
	elif is_execute:
		_spawn_floating_text(target.pos + Vector2(0, -24), "斩杀 " + txt + "!", Color(1.0, 0.18, 0.28), 28, 1.05, 1.65, true)
	elif is_rapid_tick:
		# 大风车高频多段跳字沿外环放射分散，保留 crisp 金色暴击数字 (186!)，降噪非暴击白字
		var out_dir := (target.pos - warrior.pos).normalized()
		if out_dir.length_squared() < 0.01:
			out_dir = Vector2(cos(randf() * TAU), sin(randf() * TAU))
		var ring_off := out_dir * randf_range(26.0, 48.0) + Vector2(randf_range(-18.0, 18.0), randf_range(-24.0, -8.0))
		if is_crit:
			_spawn_floating_text(target.pos + ring_off, txt + "!", Color(1.0, 0.86, 0.22), 20, 0.76, 1.35, true)
		else:
			_spawn_floating_text(target.pos + ring_off, txt, Color(0.92, 0.91, 0.88, 0.72), 13, 0.48, 1.08, false)
	elif is_crit:
		_spawn_floating_text(target.pos + Vector2(0, -20), txt + "!", Color(1.0, 0.86, 0.18), 24 if heavy_hit else 21, 0.92, 1.52, true)
	else:
		_spawn_floating_text(target.pos + Vector2(0, -14), txt, Color(0.96, 0.95, 0.92), 16, 0.70, 1.18, false)

	if is_crit and not suppress_shadowmourne:
		_add_shadowmourne_stack()

	if target.archetype == EnemyEntity.Archetype.GOBLIN and target.is_alive():
		var cur_step := int(floorf(target.hp_ratio() * 5.0))
		if cur_step < target.goblin_last_hp_step:
			target.goblin_last_hp_step = cur_step
			for _gi in range(2):
				loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, target.pos, float(8 + key_level * 3)))
			_spawn_sparks(target.pos, 10, Color(1.0, 0.88, 0.26))

	var killed := not target.is_alive()
	if killed:
		_on_enemy_killed(target, suppress_shadowmourne)
	return {"damage": final_dmg, "crit": is_crit, "killed": killed}

func _apply_micro_knockback(e: EnemyEntity, from_pos: Vector2, force: float) -> void:
	var push := (e.pos - from_pos).normalized()
	if push.length_squared() > 0.01:
		e.apply_knockback(push * force * 11.5)

func _on_enemy_killed(e: EnemyEntity, suppress_shadowmourne: bool = false) -> void:
	stat_kills += 1
	_record_career_feat("total_kills", 1)
	if e.is_skeleton_swarm:
		room_event_kills += 1
	var e_col := e.get_body_color()
	_spawn_sparks(e.pos, 12 if e.is_skeleton_swarm else 18, e_col.lightened(0.25))
	vfx_items.append(VfxItem.make_shockwave(e.pos, 10.0, e.radius * 2.4, e_col.lightened(0.2), 0.30, 5.0))
	vfx_items.append(VfxItem.make_light_burst(e.pos, e.radius * 3.0, e_col.lightened(0.35), 0.22))
	vfx_items.append(VfxItem.make_smoke(e.pos, Vector2(0, -35), e.radius * 0.6, e.radius * 1.9, Color(e_col.r, e_col.g, e_col.b, 0.42), 0.48))
	if e.archetype == EnemyEntity.Archetype.ELITE or e.archetype == EnemyEntity.Archetype.BOSS or e.archetype == EnemyEntity.Archetype.GOBLIN or e.archetype == EnemyEntity.Archetype.CRYSTAL:
		vfx_items.append(VfxItem.make_hit_star(e.pos, e.radius * 3.4, e_col.lightened(0.22), 0.26))
		vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, e.radius * 4.2, e_col.lightened(0.15), 0.44, 8.5))
		_trigger_hitstop(0.075 if e.archetype == EnemyEntity.Archetype.BOSS else 0.036)
		_add_shake(14.0 if e.archetype == EnemyEntity.Archetype.BOSS else 9.0)
	# 飞溅护甲/碎骨片
	for i in range(6 if e.archetype == EnemyEntity.Archetype.BOSS else (2 if e.is_skeleton_swarm else 4)):
		var ang := randf() * TAU
		vfx_items.append(VfxItem.make_debris(e.pos, Vector2(cos(ang), sin(ang)) * randf_range(75.0, 175.0), e_col.darkened(0.2), randf_range(3.5, 6.0), randf_range(0.38, 0.56)))
	# 地面持久渐隐战斗痕迹贴花
	if e.archetype == EnemyEntity.Archetype.CASTER or e.boss_variant == "flame_weaver" or e.archetype == EnemyEntity.Archetype.CRYSTAL:
		_add_decal(VfxItem.make_scorch_decal(e.pos, e.radius * 1.6))
	elif not e.is_skeleton_swarm:
		_add_decal(VfxItem.make_blood_decal(e.pos, e.radius * 1.45))

	_gain_rage(8.5 if e.is_skeleton_swarm else 5.0)
	if not suppress_shadowmourne:
		_add_shadowmourne_stack()

	if warrior.can_victory_rush() and warrior.victory_rush_icd <= 0.0 and warrior.hp < warrior.max_hp:
		warrior.victory_rush_icd = warrior.get_victory_rush_icd()
		var healed := warrior.heal(warrior.max_hp * warrior.get_victory_rush_heal_pct())
		if healed > 1.0:
			SfxManager.play("heal", 0.06, -1.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -26), "+%d" % int(round(healed)), Color(0.32, 0.95, 0.46), 17, 0.80, 1.25)

	# 特殊机制怪击杀专属反馈（财宝地精大爆金 / 邪能水晶过载碎裂震晕全场）
	if e.archetype == EnemyEntity.Archetype.GOBLIN:
		_goblin_slain = true
		room_event_resolved = true
		var bonus_valor := 15
		GameData.add_valor(bonus_valor)
		var g_each := float(10 + key_level * 4)
		for _gi in range(10):
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, g_each))
		_spawn_special_room_gear_drop(e.pos, "elite")
		_flash_screen(Color(1.0, 0.86, 0.24), 0.24)
		_spawn_floating_text(e.pos + Vector2(0, -56), "地精伏诛!", Color(1.0, 0.90, 0.28), 23, 1.35, 1.50, true)
		banner_requested.emit("★ 财宝地精伏诛! ★", "狂爆 10 堆金币 · 必掉高品装备 · +%d 天赋点" % bonus_valor, Color(1.0, 0.84, 0.24))
		# 顺手震退并溃散剩余金库护卫，直接享受吸金狂欢
		for other in _get_alive_enemies():
			if other.id != e.id:
				_spawn_sparks(other.pos, 8, Color(1.0, 0.84, 0.30))
				other.hp = 0.0
		return
	elif e.archetype == EnemyEntity.Archetype.CRYSTAL:
		SfxManager.play("shadow_burst", 0.04, 1.6)
		_flash_screen(Color(0.30, 0.98, 0.56), 0.18)
		vfx_items.append(VfxItem.make_shockwave(e.pos, 22.0, 235.0, Color(0.30, 0.98, 0.56), 0.46, 10.0))
		_spawn_floating_text(e.pos + Vector2(0, -48), "水晶碎裂!", Color(0.34, 1.0, 0.60), 21, 1.25, 1.45, true)
		loot_orbs.append(LootOrb.new(LootOrb.Kind.RAGE, e.pos, 12.0))
		loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, e.pos, warrior.max_hp * 0.10))
		for other in _get_alive_enemies():
			if other.id != e.id and other.archetype != EnemyEntity.Archetype.CRYSTAL:
				other.warded_timer = 0.0
				other.stun_timer = maxf(other.stun_timer, 1.8)
				other.sunder_timer = maxf(other.sunder_timer, 4.0)
				var burst := other.apply_damage(other.max_hp * 0.20)
				_spawn_floating_text(other.pos + Vector2(0, -24), "过载 -%d" % int(round(burst)), Color(0.34, 0.98, 0.58), 17, 0.85, 1.25)
				if not other.is_alive():
					_on_enemy_killed(other, true)
		return

	# v0.6 金币掉落 & 散件装备低概率掉落（小怪 3% / 精英 18%；首领结算保底掉落）
	if e.archetype == EnemyEntity.Archetype.BOSS:
		var boss_gold_part := float(70 + key_level * 25) / 3.0
		for _gi in range(3):
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, boss_gold_part))
	elif e.archetype == EnemyEntity.Archetype.ELITE:
		var elite_gold_part := float(22 + key_level * 8) / 2.0
		for _gi in range(2):
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, elite_gold_part))
	elif e.is_skeleton_swarm:
		loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, float(2 + key_level)))
	else:
		loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, float(6 + key_level * 3)))

	if e.archetype != EnemyEntity.Archetype.BOSS and not e.is_skeleton_swarm:
		var drop_chance := 0.18 if e.archetype == EnemyEntity.Archetype.ELITE else 0.03
		if randf() < drop_chance:
			var cur_boss_id := str(GameData.get_boss_variant_for_key(key_level)["id"])
			var drop_src := "elite" if e.archetype == EnemyEntity.Archetype.ELITE else "mob"
			var gear_item := GameData.roll_gear_item(key_level, drop_src, cur_boss_id, 1, false)
			var g_orb := LootOrb.make_gear(e.pos, gear_item)
			loot_orbs.append(g_orb)
			var r_info := GameData.get_rarity_info(str(gear_item.get("rarity", "common")))
			var r_col: Color = r_info.get("color", Color.WHITE)
			vfx_items.append(VfxItem.make_light_burst(e.pos, 68.0, r_col, 0.30))
			if int(r_info.get("rank", 0)) >= 2:
				SfxManager.play("legendary_drop", 0.06, -1.5)

	if has_affix("sanguine") and e.archetype != EnemyEntity.Archetype.BOSS and not e.is_skeleton_swarm:
		hazards.append(HazardEntity.make_blood_pool(e.pos, 42.0 * (1.0 + float(key_level - 1) * 0.12)))
	if has_affix("bolstering") and e.archetype != EnemyEntity.Archetype.BOSS and not e.is_skeleton_swarm:
		for ally in _get_alive_enemies():
			if ally.id != e.id and ally.archetype != EnemyEntity.Archetype.BOSS and e.pos.distance_to(ally.pos) <= 175.0:
				ally.apply_bolster()
				_spawn_floating_text(ally.pos + Vector2(0, -26), "激励!", Color(1.0, 0.68, 0.22), 14, 0.7, 1.2)

func _gain_rage(amount: float) -> void:
	var rank_bonus := 1.16 if style_score >= 92.0 else (1.08 if style_score >= 75.0 else 1.0)
	warrior.add_rage(amount * rank_bonus, phase == RunPhase.FIGHTING)

# ======================== 敌人 AI & 预警 ========================

func _update_enemies(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	var hw := get_current_room_half_width()
	for e in alive_enemies:
		e.tick_visuals(dt, room_center_y, room_center_x, hw)
		if e.boss_enrage_just_triggered:
			e.boss_enrage_just_triggered = false
			SfxManager.play("boss_horn", 0.06, 2.5)
			_trigger_hitstop(0.055)
			_add_shake(14.0)
			_flash_screen(Color(1.0, 0.22, 0.14), 0.26)
			vfx_items.append(VfxItem.make_shockwave(e.pos, 26.0, 220.0, Color(1.0, 0.26, 0.16), 0.50, 11.0))
			vfx_items.append(VfxItem.make_light_burst(e.pos, 185.0, Color(1.0, 0.36, 0.16), 0.38))
			_spawn_sparks(e.pos, 24, Color(1.0, 0.38, 0.16))
			var p2_sub := "解锁二阶段杀招！把握青紫盾反、金色打断与红圈大跳"
			if e.boss_variant == "iron_lord":
				p2_sub = "解锁【荆棘反甲】与双发暗影核弹！盾反破防再爆发"
			elif e.boss_variant == "flame_weaver":
				p2_sub = "解锁【闪现对角】与五连炎爆扇！精准盾反一键反杀"
			elif e.boss_variant == "patchwerk":
				p2_sub = "解锁【憎恨二连劈】与自爆食尸鬼潮！盾反破防 + 斩杀拆弹"
			banner_requested.emit("★ %s · 血怒二阶段! ★" % e.display_name, p2_sub, Color(1.0, 0.26, 0.18))
		e.hit_flash = maxf(0.0, e.hit_flash - dt)
		e.sunder_timer = maxf(0.0, e.sunder_timer - dt)
		e.stagger_timer = maxf(0.0, e.stagger_timer - dt)
		e.shield_broken_timer = maxf(0.0, e.shield_broken_timer - dt)
		e.warded_timer = maxf(0.0, e.warded_timer - dt)
		e.thorns_timer = maxf(0.0, e.thorns_timer - dt)
		e.root_timer = maxf(0.0, e.root_timer - dt)
		e.slow_timer = maxf(0.0, e.slow_timer - dt)
		e.boss_haste_timer = maxf(0.0, e.boss_haste_timer - dt)

		if e.bleed_timer > 0.0:
			e.bleed_timer -= dt
			e.bleed_acc += dt
			if e.bleed_acc >= 0.5:
				e.bleed_acc -= 0.5
				var b_dmg := e.apply_damage(e.bleed_dps * 0.5)
				run_dmg_breakdown["bleed"] = float(run_dmg_breakdown.get("bleed", 0.0)) + b_dmg
				_spawn_floating_text(e.pos + Vector2(0, -10), str(int(round(b_dmg))), Color(0.95, 0.32, 0.30), 13, 0.55, 1.05)
				if not e.is_alive():
					_on_enemy_killed(e)
					continue

		if e.stun_timer > 0.0:
			e.cancel_melee_windup()
			e.heal_link_target_id = -1
			e.stun_timer -= dt
			continue

		if e.fear_timer > 0.0:
			e.cancel_melee_windup()
			e.heal_link_target_id = -1
			e.fear_timer -= dt
			if e.archetype != EnemyEntity.Archetype.CRYSTAL:
				var away := (e.pos - warrior.pos).normalized()
				e.pos += away * e.get_effective_speed() * 0.85 * dt
				_clamp_enemy_pos(e)
			continue

		if e.is_casting:
			e.cancel_melee_windup()
			e.cast_elapsed += dt
			if e.cast_elapsed >= e.cast_duration:
				e.is_casting = false
				_complete_enemy_cast(e)
			continue

		if e.is_telegraphing:
			e.cancel_melee_windup()
			if e.is_bomb_fusing:
				e.telegraph_pos = e.pos
			e.telegraph_elapsed += dt
			var rem := maxf(0.0, e.telegraph_duration - e.telegraph_elapsed)
			if not e.telegraph_cue_played and rem <= 0.48 and warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + warrior.get_current_radius():
				e.telegraph_cue_played = true
				_play_parry_cue()
			if e.telegraph_elapsed >= e.telegraph_duration:
				e.is_telegraphing = false
				_complete_enemy_telegraph(e)
			continue

		if e.attack_windup_pending:
			var to_w_wu := warrior.pos - e.pos
			if to_w_wu.length() > 0.001:
				e.facing_angle = to_w_wu.angle()
			e.attack_windup -= dt
			if e.is_heavy_windup and not e.windup_cue_played and e.attack_windup <= 0.48:
				e.windup_cue_played = true
				_play_parry_cue()
			if e.attack_windup <= 0.0:
				var dmg_to_deal := e.attack_windup_dmg
				var was_heavy := e.is_heavy_windup
				e.cancel_melee_windup()
				var hit_reach := e.attack_range + warrior.get_current_radius() + (38.0 if was_heavy else 26.0)
				if warrior.pos.distance_to(e.pos) <= hit_reach:
					_enemy_melee_hit_warrior(e, dmg_to_deal, was_heavy)
				if was_heavy and e.is_alive() and e.stagger_timer <= 0.0 and e.boss_followup_cleaves > 0:
					e.boss_followup_cleaves -= 1
					e.start_melee_windup(e.atk * 2.1, 0.72, true)
					_spawn_floating_text(e.pos + Vector2(0, -44), "憎恨连劈!", Color(0.55, 0.98, 1.0), 19, 0.8, 1.25)
			continue

		var to_w := warrior.pos - e.pos
		var dist := to_w.length()
		if dist > 0.001 and e.archetype != EnemyEntity.Archetype.GOBLIN and e.archetype != EnemyEntity.Archetype.CRYSTAL:
			e.facing_angle = to_w.angle()

		e.special_cd -= dt
		e.attack_timer -= dt

		match e.archetype:
			EnemyEntity.Archetype.MELEE:
				_ai_melee(e, to_w, dist, dt)
			EnemyEntity.Archetype.CASTER:
				_ai_caster(e, to_w, dist, dt)
			EnemyEntity.Archetype.SHIELD_BEARER:
				_ai_shield_bearer(e, to_w, dist, dt)
			EnemyEntity.Archetype.PRIEST:
				_ai_priest(e, to_w, dist, dt, alive_enemies)
			EnemyEntity.Archetype.BOMBER:
				_ai_bomber(e, to_w, dist, dt)
			EnemyEntity.Archetype.ELITE:
				_ai_elite(e, to_w, dist, dt)
			EnemyEntity.Archetype.BOSS:
				_ai_boss(e, to_w, dist, dt)
			EnemyEntity.Archetype.GOBLIN:
				_ai_goblin(e, to_w, dist, dt)
			EnemyEntity.Archetype.CRYSTAL:
				pass

		_clamp_enemy_pos(e)

	for i in range(alive_enemies.size()):
		var a := alive_enemies[i]
		if not a.is_alive():
			continue
		for j in range(i + 1, alive_enemies.size()):
			var b := alive_enemies[j]
			if not b.is_alive():
				continue
			var diff := b.pos - a.pos
			var min_d := a.radius + b.radius + 4.0
			var d := diff.length()
			if d > 0.01 and d < min_d:
				var push := diff.normalized() * (min_d - d) * 0.45
				if a.archetype != EnemyEntity.Archetype.CRYSTAL:
					a.pos -= push
				if b.archetype != EnemyEntity.Archetype.CRYSTAL:
					b.pos += push
		# 战士与敌人（尤其是 Boss）保持柔和体积分离，避免双方完全叠成一团看不清轮廓
		if warrior.state != WarriorEntity.State.LEAPING and warrior.state != WarriorEntity.State.CHARGING and warrior.state != WarriorEntity.State.DEAD:
			var wdiff := a.pos - warrior.pos
			var wmin := a.radius + warrior.get_current_radius() + 4.0
			var wd := wdiff.length()
			if wd > 0.01 and wd < wmin:
				var overlap := wmin - wd
				var dir_sep := wdiff.normalized()
				var enemy_share := 0.0 if a.archetype == EnemyEntity.Archetype.CRYSTAL else (0.28 if a.archetype == EnemyEntity.Archetype.BOSS else 0.72)
				a.pos += dir_sep * overlap * enemy_share
				warrior.pos -= dir_sep * overlap * (1.0 - enemy_share)
				warrior.pos.x = clampf(warrior.pos.x, room_center_x - hw + warrior.get_current_radius(), room_center_x + hw - warrior.get_current_radius())
				warrior.pos.y = clampf(warrior.pos.y, room_center_y - 250.0, room_center_y + 250.0)
				_clamp_enemy_pos(a)

func _ai_goblin(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	# 财宝地精绕场逃窜 + 沿途狂撒闪亮金币，冲锋或大跳拦截爽感爆棚！
	e.goblin_gold_timer -= dt
	if e.goblin_gold_timer <= 0.0:
		e.goblin_gold_timer = 1.05
		loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, float(5 + key_level * 2)))
		_spawn_sparks(e.pos, 4, Color(1.0, 0.88, 0.28))

	if e.root_timer > 0.0:
		return

	var hw := get_current_room_half_width() - 48.0
	var away := (-to_w.normalized()) if dist > 1.0 else Vector2(1.0, -0.4).normalized()
	var tangent := Vector2(-away.y, away.x) * (1.0 if sin(_torch_phase * 0.28) >= 0.0 else -1.0)
	var steer := away * 0.72 + tangent * 0.68
	# 靠近墙壁时平滑折回场内绕圈，避免卡死墙角或无脑直线逃跑
	var rel_x := e.pos.x - room_center_x
	var rel_y := e.pos.y - room_center_y
	if absf(rel_x) > hw * 0.76:
		steer.x -= signf(rel_x) * 1.45
	if absf(rel_y) > 185.0:
		steer.y -= signf(rel_y) * 1.45
	if steer.length_squared() < 0.01:
		steer = Vector2(0.0, -1.0)
	e.goblin_flee_dir = e.goblin_flee_dir.lerp(steer.normalized(), clampf(dt * 4.5, 0.0, 1.0)).normalized()
	e.facing_angle = e.goblin_flee_dir.angle()
	e.pos += e.goblin_flee_dir * e.get_effective_speed() * dt

func _ai_melee(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		e.start_melee_windup(e.atk, 0.34, false)

func _ai_caster(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if dist > e.attack_range and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif dist < 120.0 and e.root_timer <= 0.0:
		e.pos -= to_w.normalized() * e.get_effective_speed() * 0.6 * dt
	if e.special_cd <= 0.0 and dist <= 345.0:
		e.special_cd = 3.25
		var is_pyro := (e.caster_alt_index % 2 == 0)
		e.caster_alt_index += 1
		if is_pyro:
			# 青紫不可打断高能炎爆：鼓励玩家看闪星按【盾反】直接弹死秘术师！
			e.start_cast("pyroblast", "高能炎爆", 1.50, false)
		else:
			# 金色可打断烈焰新星：鼓励玩家用【冲锋】打断 +30怒
			e.start_cast("caster_nova", "烈焰新星", 1.75, true)

func _ai_shield_bearer(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		e.start_melee_windup(e.atk, 0.42, false)

func _ai_priest(e: EnemyEntity, to_w: Vector2, dist: float, dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	if dist > e.attack_range and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif dist < 155.0 and e.root_timer <= 0.0:
		e.pos -= to_w.normalized() * e.get_effective_speed() * 0.68 * dt

	# 持续绿光连线守护高优先级前排（Boss > 精英 > 铁盾 > 残血怪），回血 + 35% 减伤
	var best_ally: EnemyEntity = null
	var best_prio := -1.0
	for ally in alive_enemies:
		if ally.id == e.id or not ally.is_alive():
			continue
		var d_a := e.pos.distance_to(ally.pos)
		if d_a > 360.0:
			continue
		var prio := (1.0 - ally.hp_ratio()) * 50.0
		if ally.archetype == EnemyEntity.Archetype.BOSS:
			prio += 120.0
		elif ally.archetype == EnemyEntity.Archetype.ELITE:
			prio += 80.0
		elif ally.archetype == EnemyEntity.Archetype.SHIELD_BEARER:
			prio += 55.0
		if prio > best_prio:
			best_prio = prio
			best_ally = ally

	if best_ally != null:
		e.heal_link_target_id = best_ally.id
		best_ally.warded_timer = maxf(best_ally.warded_timer, 0.35)
		best_ally.hp = minf(best_ally.max_hp, best_ally.hp + best_ally.max_hp * 0.032 * dt)
	else:
		e.heal_link_target_id = -1

	if e.special_cd <= 0.0 and best_ally != null:
		e.special_cd = 5.4
		e.start_cast("priest_heal_wave", "暗影治疗波", 1.85, true)

func _ai_bomber(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if not e.is_bomb_fusing and (dist <= 84.0 or e.hp_ratio() <= 0.38):
		e.is_bomb_fusing = true
		e.start_telegraph(e.pos, 106.0, 1.25, 2.55)
		_spawn_floating_text(e.pos + Vector2(0, -34), "引爆倒计时!", Color(1.0, 0.54, 0.16), 16, 0.85, 1.2)
		return
	if e.root_timer <= 0.0 and dist > 32.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt

func _ai_elite(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if e.special_cd <= 0.0 and dist <= 155.0:
		e.special_cd = 4.2
		var use_heavy_cleave := (e.elite_alt_index % 2 == 1) and dist <= 112.0
		e.elite_alt_index += 1
		if use_heavy_cleave:
			# 高危不可打断重劈：蓝白弹反闪星，精准盾反直接破防眩晕 2.5s + 易伤 40%！
			e.start_melee_windup(e.atk * 1.95, 0.88, true)
		else:
			e.start_telegraph(warrior.pos, 96.0, 1.35, 2.35)
		return
	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		e.start_melee_windup(e.atk, 0.38, false)

func _ai_boss(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if e.special_cd <= 0.0:
		var step := e.boss_pattern_index % 4
		e.boss_pattern_index += 1
		e.special_cd = (2.55 if e.boss_phase2 else 2.95) if e.boss_variant == "flame_weaver" else (2.65 if e.boss_phase2 else 3.05)
		match e.boss_variant:
			"flame_weaver":
				match step:
					0:
						# 二阶段先闪现到房间对角再放五连炎爆扇（不可打断 → 精准盾反全反弹爆杀！）
						if e.boss_phase2:
							var old_pos := e.pos
							var blink_x := -135.0 if warrior.pos.x >= 0.0 else 135.0
							var blink_y := room_center_y - 165.0 if warrior.pos.y > room_center_y - 40.0 else room_center_y + 125.0
							vfx_items.append(VfxItem.make_shockwave(old_pos, 14.0, 84.0, Color(1.0, 0.54, 0.16), 0.30, 7.0))
							_spawn_sparks(old_pos, 14, Color(1.0, 0.62, 0.18))
							e.pos = Vector2(blink_x, blink_y)
							vfx_items.append(VfxItem.make_execute_slash(old_pos, e.pos, Color(1.0, 0.52, 0.14)))
							vfx_items.append(VfxItem.make_light_burst(e.pos, 128.0, Color(1.0, 0.65, 0.20), 0.30))
							vfx_items.append(VfxItem.make_shockwave(e.pos, 16.0, 96.0, Color(1.0, 0.72, 0.24), 0.32, 6.5))
							_spawn_sparks(e.pos, 14, Color(1.0, 0.78, 0.28))
							_spawn_floating_text(e.pos + Vector2(0, -44), "烈焰闪现!", Color(1.0, 0.64, 0.20), 19, 0.85, 1.25)
						e.start_cast("flame_volley", "五连炎爆扇" if e.boss_phase2 else "三连炎爆术", 1.40, false)
						return
					1:
						e.start_cast("flame_meteors", "烈焰流星雨", 1.20, false)
						return
					2:
						e.start_cast("flame_shield", "奥术护盾", 1.85, true)
						return
					3:
						if dist <= 135.0:
							e.start_melee_windup(e.atk * 2.25, 0.88, true)
							_spawn_floating_text(e.pos + Vector2(0, -46), "烈焰重劈!", Color(0.55, 0.98, 1.0), 20, 0.9, 1.3)
						else:
							e.start_telegraph(warrior.pos, 140.0, 1.25, 2.65)
						return
			"patchwerk":
				match step:
					0:
						# 不可打断憎恨重劈（二阶段升级二连劈！盾反直接破防 +40% 易伤并爆治疗球）
						if dist <= 170.0:
							e.boss_followup_cleaves = 1 if e.boss_phase2 else 0
							e.start_melee_windup(e.atk * 2.30, 0.88, true)
							_spawn_floating_text(e.pos + Vector2(0, -46), "憎恨重劈!", Color(0.55, 0.98, 1.0), 20, 0.9, 1.3)
						else:
							e.start_telegraph(warrior.pos, 126.0, 1.25, 2.35)
						return
					1:
						e.start_cast("poison_spit", "剧毒喷吐", 1.35, false)
						return
					2:
						e.start_cast("meat_hook", "血肉钩锁", 1.70, true)
						return
					3:
						e.start_cast("ghoul_wave", "自爆食尸鬼潮" if e.boss_phase2 else "食尸鬼狂潮", 1.60, true)
						return
			_:
				match step:
					0:
						e.start_cast("boss_fireball", "双发暗影核弹" if e.boss_phase2 else "暗影核弹", 1.42, false)
						return
					1:
						if e.boss_phase2:
							e.thorns_timer = 2.8
							vfx_items.append(VfxItem.make_shockwave(e.pos, 22.0, 128.0, Color(1.0, 0.34, 0.14), 0.38, 8.5))
							vfx_items.append(VfxItem.make_light_burst(e.pos, 120.0, Color(1.0, 0.44, 0.18), 0.28))
							_spawn_sparks(e.pos, 16, Color(1.0, 0.60, 0.22))
							_spawn_floating_text(e.pos + Vector2(0, -52), "铁棘反甲!", Color(1.0, 0.42, 0.22), 19, 0.95, 1.35)
						if dist <= 145.0:
							e.start_melee_windup(e.atk * 2.65, 0.90, true)
							_spawn_floating_text(e.pos + Vector2(0, -46), "裂铁重劈!", Color(0.55, 0.98, 1.0), 20, 0.9, 1.3)
						else:
							e.start_telegraph(warrior.pos, 134.0, 1.30, 2.85)
						return
					2:
						e.start_telegraph(warrior.pos, 136.0, 1.32, 2.85)
						if e.boss_phase2:
							var hw_i := get_current_room_half_width()
							for flank_s: float in [-1.0, 1.0]:
								var fp := warrior.pos + Vector2(flank_s * 104.0, randf_range(-52.0, 52.0))
								fp.x = clampf(fp.x, room_center_x - hw_i + 44.0, room_center_x + hw_i - 44.0)
								fp.y = clampf(fp.y, room_center_y - 210.0, room_center_y + 210.0)
								hazards.append(HazardEntity.make_volcano_plume(fp, 78.0, 1.55, e.atk * 2.25, e.atk * 0.48, "fire"))
						return
					3:
						if e.hp_ratio() < 0.90:
							e.start_cast("boss_heal", "黑暗愈合", 1.95, true)
						else:
							e.start_cast("boss_summon", "召唤铁卫", 1.65, true)
						return

	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		if e.boss_variant == "flame_weaver" and dist > 95.0:
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 285.0, e.atk * 1.15, 11.0, Color(1.0, 0.56, 0.16))
			p.source_enemy = e
			projectiles.append(p)
		else:
			e.start_melee_windup(e.atk, 0.38, false)

func _complete_enemy_cast(e: EnemyEntity) -> void:
	match e.cast_kind:
		"pyroblast":
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 280.0, e.atk * 1.65, 13.0, Color(0.76, 0.34, 1.0))
			p.source_enemy = e
			p.staggers_on_reflect = true
			projectiles.append(p)
		"caster_nova":
			e.start_telegraph(warrior.pos, 92.0, 0.95, 2.0)
			_spawn_floating_text(e.pos + Vector2(0, -34), "烈焰新星!", Color(1.0, 0.56, 0.16), 17, 0.85, 1.2)
		"priest_heal_wave":
			vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, 210.0, Color(0.32, 0.96, 0.58), 0.42, 7.5))
			for ally in _get_alive_enemies():
				if e.pos.distance_to(ally.pos) <= 240.0:
					var h_amt := ally.max_hp * 0.14
					ally.hp = minf(ally.max_hp, ally.hp + h_amt)
			_spawn_floating_text(e.pos + Vector2(0, -38), "全军愈合!", Color(0.35, 0.98, 0.58), 19, 0.95, 1.28)
		"boss_fireball":
			var base_ang := (warrior.pos - e.pos).angle()
			var offsets: Array = [-0.18, 0.18] if e.boss_phase2 else [0.0]
			vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, 108.0, Color(0.76, 0.30, 1.0), 0.34, 7.5))
			vfx_items.append(VfxItem.make_light_burst(e.pos, 118.0, Color(0.84, 0.44, 1.0), 0.26))
			_spawn_sparks(e.pos, 14, Color(0.82, 0.42, 1.0))
			for off in offsets:
				var dir := Vector2(cos(base_ang + float(off)), sin(base_ang + float(off)))
				var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 295.0, e.atk * 2.75, 16.0, Color(0.76, 0.28, 1.0))
				p.source_enemy = e
				p.staggers_on_reflect = true
				projectiles.append(p)
		"boss_heal":
			var amt := e.max_hp * 0.16
			e.hp = minf(e.max_hp, e.hp + amt)
			vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, 124.0, Color(0.34, 0.96, 0.52), 0.36, 7.0))
			_spawn_floating_text(e.pos + Vector2(0, -34), "+%d 愈合" % int(round(amt)), Color(0.35, 0.95, 0.50), 20, 1.0, 1.3)
		"boss_summon":
			_spawn_floating_text(e.pos + Vector2(0, -38), "召唤铁卫!", Color(0.95, 0.45, 0.85), 20, 1.0, 1.3)
			var sh_pos := e.pos + Vector2(0.0, 78.0)
			var sh := EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, sh_pos, key_level)
			sh.max_hp *= 0.72
			sh.hp = sh.max_hp
			enemies.append(sh)
			vfx_items.append(VfxItem.make_shockwave(sh_pos, 10.0, 68.0, Color(0.92, 0.44, 0.98), 0.38, 6.5))
			vfx_items.append(VfxItem.make_light_burst(sh_pos, 84.0, Color(0.88, 0.46, 1.0), 0.28))
			for side_x: float in [-88.0, 88.0]:
				var ap := e.pos + Vector2(side_x, 58.0)
				var add := EnemyEntity.create(EnemyEntity.Archetype.MELEE, ap, key_level)
				add.max_hp *= 0.65
				add.hp = add.max_hp
				enemies.append(add)
				vfx_items.append(VfxItem.make_shockwave(ap, 8.0, 56.0, Color(0.92, 0.44, 0.98), 0.34, 5.5))
		"flame_volley":
			var base_ang := (warrior.pos - e.pos).angle()
			var offsets: Array = [-0.42, -0.21, 0.0, 0.21, 0.42] if e.boss_phase2 else [-0.26, 0.0, 0.26]
			vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, 114.0, Color(1.0, 0.50, 0.14), 0.32, 7.5))
			_spawn_sparks(e.pos, 16, Color(1.0, 0.68, 0.20))
			for offset in offsets:
				var dir := Vector2(cos(base_ang + float(offset)), sin(base_ang + float(offset)))
				var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 310.0, e.atk * 1.80, 13.0, Color(1.0, 0.46, 0.12))
				p.source_enemy = e
				p.staggers_on_reflect = true
				projectiles.append(p)
		"flame_meteors":
			_spawn_floating_text(e.pos + Vector2(0, -38), "烈焰流星雨!", Color(1.0, 0.56, 0.18), 20, 1.0, 1.3)
			vfx_items.append(VfxItem.make_light_burst(e.pos, 130.0, Color(1.0, 0.52, 0.16), 0.30))
			hazards.append(HazardEntity.make_volcano_plume(warrior.pos, 82.0, 1.15, e.atk * 2.30, e.atk * 0.52, "fire"))
			var extra_plumes := 2 if e.boss_phase2 else 1
			var m_hw := get_current_room_half_width()
			for pi in range(extra_plumes):
				var alt := warrior.pos + Vector2(randf_range(-105.0, 105.0), randf_range(-85.0, 85.0))
				alt.x = clampf(alt.x, room_center_x - m_hw + 40.0, room_center_x + m_hw - 40.0)
				alt.y = clampf(alt.y, room_center_y - 210.0, room_center_y + 210.0)
				hazards.append(HazardEntity.make_volcano_plume(alt, 84.0, 1.40 + float(pi) * 0.25, e.atk * 2.30, e.atk * 0.52, "fire"))
		"flame_shield":
			var amt := e.max_hp * 0.15
			e.hp = minf(e.max_hp, e.hp + amt)
			e.boss_haste_timer = 4.0
			vfx_items.append(VfxItem.make_shockwave(e.pos, 22.0, 132.0, Color(1.0, 0.78, 0.26), 0.38, 8.0))
			_spawn_floating_text(e.pos + Vector2(0, -36), "奥术护盾 +%d" % int(round(amt)), Color(1.0, 0.78, 0.28), 19, 1.0, 1.3)
		"poison_spit":
			var dir := (warrior.pos - e.pos).normalized()
			vfx_items.append(VfxItem.make_shockwave(e.pos, 16.0, 96.0, Color(0.36, 0.96, 0.32), 0.32, 6.5))
			_spawn_sparks(e.pos, 14, Color(0.46, 0.98, 0.36))
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 290.0, e.atk * 2.10, 15.0, Color(0.32, 0.92, 0.30))
			p.source_enemy = e
			p.staggers_on_reflect = true
			projectiles.append(p)
			hazards.append(HazardEntity.make_blood_pool(warrior.pos, e.atk * 0.56, 64.0, 4.2, "acid"))
		"meat_hook":
			var pull_dir := (warrior.pos - e.pos).normalized()
			if pull_dir.length_squared() < 0.01:
				pull_dir = Vector2.DOWN
			var perp_h := Vector2(-pull_dir.y, pull_dir.x) * 5.0
			vfx_items.append(VfxItem.make_execute_slash(e.pos, warrior.pos, Color(0.45, 0.95, 0.35)))
			vfx_items.append(VfxItem.make_execute_slash(e.pos + perp_h, warrior.pos + perp_h, Color(0.86, 1.0, 0.62)))
			_spawn_sparks(warrior.pos, 14, Color(0.46, 0.98, 0.38))
			if not warrior.is_cc_immune():
				warrior.pos = e.pos + pull_dir * (e.radius + warrior.radius + 14.0)
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "血肉钩锁!", Color(0.45, 0.95, 0.38), 20, 0.85, 1.35)
			else:
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "霸体免疫!", Color(1.0, 0.85, 0.30), 18, 0.80, 1.25)
			e.start_telegraph(e.pos, 118.0, 0.95, 2.65)
		"ghoul_wave":
			_spawn_floating_text(e.pos + Vector2(0, -38), "食尸鬼潮!", Color(0.40, 0.95, 0.36), 20, 0.90, 1.3)
			for i in range(4):
				var ang := float(i) / 4.0 * TAU
				var sp := e.pos + Vector2(cos(ang), sin(ang)) * 90.0
				var g_type := EnemyEntity.Archetype.BOMBER if (e.boss_phase2 and i < 2) else EnemyEntity.Archetype.MELEE
				var g := EnemyEntity.create(g_type, sp, key_level)
				if g_type == EnemyEntity.Archetype.MELEE:
					g.display_name = "剧毒食尸鬼"
				g.max_hp *= 0.55
				g.hp = g.max_hp
				enemies.append(g)
				vfx_items.append(VfxItem.make_shockwave(sp, 8.0, 56.0, Color(0.38, 0.96, 0.34), 0.34, 5.5))
				_spawn_sparks(sp, 8, Color(0.44, 0.98, 0.38))

func _complete_enemy_telegraph(e: EnemyEntity) -> void:
	var was_bomb := e.is_bomb_fusing
	e.is_bomb_fusing = false
	var wave_col := Color(1.0, 0.48, 0.14) if was_bomb else (Color(0.42, 0.96, 0.34) if e.boss_variant == "patchwerk" else (Color(1.0, 0.52, 0.14) if e.boss_variant == "flame_weaver" else Color(0.98, 0.24, 0.20)))
	vfx_items.append(VfxItem.make_shockwave(e.telegraph_pos, 18.0, e.telegraph_radius, wave_col, 0.38, 9.5))
	vfx_items.append(VfxItem.make_light_burst(e.telegraph_pos, e.telegraph_radius * 1.15, wave_col, 0.26))
	_spawn_sparks(e.telegraph_pos, 16 if e.archetype == EnemyEntity.Archetype.BOSS else 10, wave_col.lightened(0.18))
	if e.archetype == EnemyEntity.Archetype.BOSS or e.archetype == EnemyEntity.Archetype.ELITE:
		_add_decal(VfxItem.make_crater(e.telegraph_pos, e.telegraph_radius * 0.55))
		for di in range(6):
			var dang := randf() * TAU
			vfx_items.append(VfxItem.make_debris(e.telegraph_pos, Vector2(cos(dang), sin(dang)) * randf_range(85.0, 175.0), Color(0.46, 0.42, 0.48), randf_range(4.0, 7.0), 0.55))
	_add_shake(13.0 if was_bomb else (12.0 if e.archetype == EnemyEntity.Archetype.BOSS else 9.5))
	SfxManager.play("leap_land", 0.10, -1.0)

	var parried_bomb := false
	if warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + warrior.get_current_radius():
		if warrior.is_airborne_invulnerable():
			_bump_telemetry("hazard_dodges", 1)
			_gain_rage(12.0)
			warrior.forced_mortal_strike = true
			_spawn_floating_text(warrior.pos + Vector2(0, -45), "闪避!", Color(0.55, 0.95, 1.0), 19, 0.80, 1.3)
		elif warrior.is_perfect_reflect():
			_trigger_perfect_reflect_bonus(true)
			var ref_mult := _get_reflect_dmg_mult()
			if was_bomb and GameData.has_talent("reflect_stagger"):
				parried_bomb = true
				vfx_items.append(VfxItem.make_shockwave(e.telegraph_pos, 24.0, 155.0, Color(0.48, 0.98, 1.0), 0.40, 10.0))
				_spawn_floating_text(warrior.pos + Vector2(0, -76), "弹反清场!", Color(0.48, 0.98, 1.0), 22, 1.0, 1.5, true)
				for other in _get_alive_enemies():
					if other.id != e.id and other.pos.distance_to(e.telegraph_pos) <= 155.0 + other.radius:
						_deal_warrior_damage(other, warrior.atk * 2.6 * ref_mult, true, true, false, false, false, true, "reflect")
			else:
				_deal_warrior_damage(e, e.atk * e.telegraph_dmg_mult * 1.4 * ref_mult, true, true, false, false, false, true, "reflect")
		else:
			var taken := warrior.apply_damage(e.atk * e.telegraph_dmg_mult)
			if taken > 0.0:
				run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + taken
				SfxManager.play("hurt", 0.08)
				_spawn_directional_sparks(warrior.pos, (warrior.pos - e.telegraph_pos).normalized(), 10, Color(1.0, 0.28, 0.24))
				_spawn_floating_text(warrior.pos + Vector2(0, -24), ("自爆 -%d" % int(round(taken))) if was_bomb else ("-%d" % int(round(taken))), Color(1.0, 0.25, 0.25), 21, 0.85, 1.35)

	if was_bomb and e.is_alive():
		# 自爆尸引爆后同归于尽，若未被弹反则也对周围敌军造成 25% 溅射伤害
		if not parried_bomb:
			for other in _get_alive_enemies():
				if other.id != e.id and other.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + other.radius:
					other.apply_damage(e.atk * 0.75)
					if not other.is_alive():
						_on_enemy_killed(other)
		e.hp = 0.0
		_on_enemy_killed(e)

func _enemy_melee_hit_warrior(e: EnemyEntity, raw_dmg: float, is_heavy: bool = false) -> void:
	if is_heavy:
		var cl_col := Color(0.44, 0.98, 0.34) if e.boss_variant == "patchwerk" else Color(1.0, 0.36, 0.20)
		vfx_items.append(VfxItem.make_slash(e.pos, e.visual_facing, e.attack_range + 34.0, 2.05, cl_col, 0.26, 14.0, false))
		vfx_items.append(VfxItem.make_shockwave(e.pos + Vector2(cos(e.visual_facing), sin(e.visual_facing)) * 34.0, 12.0, 74.0, cl_col, 0.28, 6.0))
	if warrior.is_airborne_invulnerable():
		return
	var perfect := warrior.is_perfect_reflect()
	var boss_parry := (not perfect) and is_heavy and e.archetype == EnemyEntity.Archetype.BOSS and warrior.is_boss_guard_parry()
	var ref_mult := _get_reflect_dmg_mult()
	if perfect:
		_trigger_perfect_reflect_bonus(is_heavy or e.archetype == EnemyEntity.Archetype.BOSS or e.archetype == EnemyEntity.Archetype.ELITE)
		_deal_warrior_damage(e, raw_dmg * GameData.REFLECT_PERFECT_MULT * ref_mult, true, true, false, false, false, true, "reflect")
		if is_heavy and e.is_alive():
			var has_stag_t := GameData.has_talent("reflect_stagger")
			if has_stag_t or e.archetype == EnemyEntity.Archetype.BOSS:
				_stagger_enemy(e, 2.6 if has_stag_t else 2.0, "弹反破防!")
				if e.boss_variant == "patchwerk":
					loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, e.pos + Vector2(0, 26.0), warrior.max_hp * 0.10))
	elif boss_parry:
		# M3 首领重劈基础精准格挡：三系专精均可在 0.45s 窗口内格挡首领重劈、反击 2.2x 并触发 1.8s 破防（防护系天赋继续大幅强化）
		stat_perfect_reflects += 1
		_record_career_feat("perfect_reflects", 1)
		add_combo_hit(2, 16.0)
		_gain_rage(15.0)
		warrior.forced_mortal_strike = true
		warrior.recent_perfect_reflect_flash = 0.72
		warrior.apply_squash(1.20, 0.86)
		SfxManager.play("reflect_perfect", 0.04, 2.2)
		_trigger_hitstop(0.056)
		_add_shake(11.5)
		_flash_screen(Color(0.42, 0.92, 1.0), 0.24)
		vfx_items.append(VfxItem.make_reflect_burst(warrior.pos, 156.0, 0.40))
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 140.0, Color(0.45, 0.96, 1.0), 0.34, 8.5))
		_spawn_sparks(warrior.pos, 16, Color(0.55, 0.96, 1.0))
		_spawn_floating_text(warrior.pos + Vector2(0, -56), "精准格挡!", Color(0.48, 0.96, 1.0), 23, 0.98, 1.52, true)
		_apply_bulwark_trinket_proc()
		_deal_warrior_damage(e, raw_dmg * 2.6 * ref_mult, true, true, false, false, false, true, "reflect")
		if e.is_alive():
			_stagger_enemy(e, 2.4, "破防!")
			if e.boss_variant == "patchwerk":
				loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, e.pos + Vector2(0, 26.0), warrior.max_hp * 0.10))
	else:
		var taken := warrior.apply_damage(raw_dmg)
		if taken > 0.0:
			run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + taken
			SfxManager.play("hurt", 0.10, -2.0)
			if is_heavy:
				_add_shake(8.5)
				_spawn_directional_sparks(warrior.pos, (warrior.pos - e.pos).normalized(), 12, Color(1.0, 0.30, 0.26))
			else:
				_spawn_directional_sparks(warrior.pos, (warrior.pos - e.pos).normalized(), 5, Color(1.0, 0.42, 0.32))
			_spawn_floating_text(warrior.pos + Vector2(0, -20), ("重劈 -%d" % int(round(taken))) if is_heavy else ("-%d" % int(round(taken))), Color(1.0, 0.35, 0.32), 20 if is_heavy else 16, 0.75, 1.25 if is_heavy else 1.15)

	if warrior.is_reflecting() and warrior.has_anima("revenge_bash"):
		_bump_telemetry("anima_procs", 1)
		var ang := (e.pos - warrior.pos).angle()
		vfx_items.append(VfxItem.make_slash(warrior.pos, ang, 86.0, 1.75, Color(0.45, 0.88, 1.0), 0.20, 10.5))
		SfxManager.play("cleave", 0.08, -1.0)
		for other in _get_alive_enemies():
			if warrior.pos.distance_to(other.pos) <= 86.0 + other.radius:
				_deal_warrior_damage(other, warrior.atk * 1.50 * ref_mult, false, true, false, false, false, true, "reflect")
				_apply_micro_knockback(other, warrior.pos, 18.0)

	# M2 不朽壁垒 3 件套：盾反开启期间每次受击自动回敬 110% 蓝金荆棘反刺（0.38s 触发间隔）
	if warrior.is_reflecting() and warrior.reflect_thorns_icd <= 0.0 and GameData.has_set_bonus("bulwark_set", 3):
		warrior.reflect_thorns_icd = 0.38
		_bump_telemetry("set_procs", 1)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 16.0, 138.0, Color(0.28, 0.96, 0.84), 0.28, 7.0))
		_spawn_sparks(warrior.pos, 10, Color(0.38, 0.96, 0.88))
		for other in _get_alive_enemies():
			if warrior.pos.distance_to(other.pos) <= 135.0 + other.radius:
				_deal_warrior_damage(other, warrior.atk * 1.10 * ref_mult, false, true, false, false, false, true, "set_proc")

func _clamp_enemy_pos(e: EnemyEntity) -> void:
	var hw := get_current_room_half_width()
	e.pos.x = clampf(e.pos.x, room_center_x - hw + e.radius, room_center_x + hw - e.radius)
	e.pos.y = clampf(e.pos.y, room_center_y - 250.0, room_center_y + 250.0)

# ======================== 弹道 / 地面区域 / 可破坏物 ========================

func _update_projectiles(dt: float) -> void:
	var kept: Array[ProjectileEntity] = []
	var wr := warrior.get_current_radius()
	for p in projectiles:
		if not p.update(dt):
			continue
		var consumed := false
		if p.team == ProjectileEntity.OwnerTeam.ENEMY:
			# 敌方法术进入 ≤0.48s 撞脸窗口时播放清脆弹反提示音，即使在大风车里也能听声盾反
			if not p.parry_cue_played and p.vel.length() > 10.0:
				var spd := p.vel.length()
				var to_w := warrior.pos - p.pos
				var dir := p.vel / spd
				var forward := to_w.dot(dir)
				var perp := absf(to_w.x * (-dir.y) + to_w.y * dir.x)
				if forward >= -wr and perp <= wr + p.radius + 46.0:
					var tti := maxf(0.0, (forward - (wr + p.radius)) / spd)
					if tti <= 0.48:
						p.parry_cue_played = true
						_play_parry_cue()
			if warrior.pos.distance_to(p.pos) <= wr + p.radius:
				var perfect := warrior.is_perfect_reflect()
				if warrior.is_airborne_invulnerable():
					pass
				elif warrior.is_reflecting() and (perfect or not warrior.reflect_used_spell):
					# 精准盾反窗口内可反弹整轮齐射（如三连/五连炎爆），常规盾反反弹首枚法术
					if not perfect:
						warrior.reflect_used_spell = true
					p.team = ProjectileEntity.OwnerTeam.PLAYER
					p.is_reflected = true
					p.dmg_source = "reflect"
					p.life = 2.5
					p.damage *= (GameData.REFLECT_PERFECT_MULT if perfect else 2.0) * _get_reflect_dmg_mult()
					p.color = Color(0.42, 0.94, 1.0)
					if p.source_enemy != null and p.source_enemy.is_alive():
						p.vel = (p.source_enemy.pos - p.pos).normalized() * 580.0
					else:
						p.vel = -p.vel.normalized() * 580.0
					if perfect:
						_trigger_perfect_reflect_bonus(true)
					else:
						if p.staggers_on_reflect and p.source_enemy != null and p.source_enemy.archetype == EnemyEntity.Archetype.BOSS:
							stat_perfect_reflects += 1
							_gain_rage(14.0)
							warrior.forced_mortal_strike = true
						SfxManager.play("reflect_perfect", 0.06, 0.5)
						_spawn_floating_text(warrior.pos + Vector2(0, -40), "弹反!", Color(0.45, 0.90, 1.0), 20, 0.85, 1.35)
						_apply_bulwark_trinket_proc()
				else:
					var taken := warrior.apply_damage(p.damage)
					if taken > 0.0:
						run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + taken
						SfxManager.play("hurt", 0.08)
						_spawn_floating_text(warrior.pos + Vector2(0, -24), "-%d" % int(round(taken)), Color(1.0, 0.28, 0.25), 19, 0.8, 1.25)
					if p.staggers_on_reflect and p.source_enemy != null and p.source_enemy.boss_variant == "iron_lord":
						hazards.append(HazardEntity.make_blood_pool(warrior.pos, p.source_enemy.atk * 0.52, 68.0, 3.6, "fire"))
					_spawn_sparks(p.pos, 8, p.color)
					consumed = true
		else:
			for e in _get_alive_enemies():
				if p.hit_enemy_ids.has(e.id):
					continue
				if e.pos.distance_to(p.pos) <= e.radius + p.radius:
					p.hit_enemy_ids.append(e.id)
					var p_src := p.dmg_source if p.dmg_source != "" else ("reflect" if p.is_reflected else "bladestorm")
					_deal_warrior_damage(e, p.damage, p.is_reflected or p.force_crit, p.is_reflected or p.force_crit, false, false, false, true, p_src)
					if p.is_reflected and p.staggers_on_reflect and e.is_alive() and (e == p.source_enemy or e.archetype == EnemyEntity.Archetype.BOSS):
						var has_rs := GameData.has_talent("reflect_stagger")
						if has_rs or e.archetype == EnemyEntity.Archetype.BOSS:
							_stagger_enemy(e, 2.6 if has_rs else 2.2, "破防!")
					_spawn_sparks(p.pos, 8, p.color)
					if not p.piercing:
						consumed = true
						break
		if not consumed:
			kept.append(p)
	projectiles = kept

func _update_hazards(dt: float) -> void:
	var kept: Array[HazardEntity] = []
	for h in hazards:
		h.life -= dt
		if h.kind == HazardEntity.Kind.DELAYED_QUAKE:
			if h.life <= 0.0:
				SfxManager.play("leap_land", 0.10, -1.0)
				_add_shake(9.5 if h.force_crit else 8.0)
				vfx_items.append(VfxItem.make_shockwave(h.pos, 24.0, h.radius, Color(1.0, 0.48, 0.16), 0.36, 8.0 if h.force_crit else 7.0))
				if h.force_crit:
					vfx_items.append(VfxItem.make_lava_crack(h.pos, h.radius * 0.85, 1.5))
					_spawn_sparks(h.pos, 14, Color(1.0, 0.60, 0.18))
				var q_src := h.dmg_source if h.dmg_source != "" else "leap"
				for e in _get_alive_enemies():
					if h.pos.distance_to(e.pos) <= h.radius + e.radius:
						_deal_warrior_damage(e, h.damage, h.force_crit, true, false, false, false, true, q_src)
			else:
				kept.append(h)
			continue

		if h.kind == HazardEntity.Kind.VOLCANO_PLUME:
			if h.life <= 0.48 and h.life > 0.36 and warrior.pos.distance_to(h.pos) <= h.radius + warrior.get_current_radius():
				_play_parry_cue()
			if h.life <= 0.0:
				SfxManager.play("leap_land", 0.15, -1.5)
				_add_shake(9.0)
				vfx_items.append(VfxItem.make_shockwave(h.pos, 16.0, h.radius, Color(1.0, 0.42, 0.12), 0.34, 8.0))
				_spawn_sparks(h.pos, 12, Color(1.0, 0.56, 0.16))
				if warrior.pos.distance_to(h.pos) <= h.radius + warrior.get_current_radius():
					if warrior.is_airborne_invulnerable():
						_bump_telemetry("hazard_dodges", 1)
						_gain_rage(12.0)
						warrior.forced_mortal_strike = true
						_spawn_floating_text(warrior.pos + Vector2(0, -45), "闪避!", Color(0.55, 0.95, 1.0), 18, 0.80, 1.25)
					elif warrior.is_perfect_reflect():
						_trigger_perfect_reflect_bonus(true)
					else:
						var taken := warrior.apply_damage(h.damage)
						if taken > 0.0:
							run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + taken
							SfxManager.play("hurt", 0.08)
							_spawn_floating_text(warrior.pos + Vector2(0, -24), "喷发 -%d" % int(round(taken)), Color(1.0, 0.34, 0.16), 20, 0.85, 1.35)
				if h.leave_pool_dmg > 0.0:
					kept.append(HazardEntity.make_blood_pool(h.pos, h.leave_pool_dmg, h.radius * 0.86, 3.6, h.leave_pool_style))
			else:
				kept.append(h)
			continue

		if h.life <= 0.0:
			continue

		h.tick_timer += dt
		if h.tick_timer >= h.tick_interval:
			h.tick_timer -= h.tick_interval
			match h.kind:
				HazardEntity.Kind.LAVA_LINE:
					var l_src := h.dmg_source if h.dmg_source != "" else "leap"
					for e in _get_alive_enemies():
						var c := Geometry2D.get_closest_point_to_segment(e.pos, h.pos, h.end_pos)
						if e.pos.distance_to(c) <= h.radius + e.radius:
							_deal_warrior_damage(e, h.damage, false, false, false, false, false, false, l_src)
				HazardEntity.Kind.FIRE_RING:
					var f_src := h.dmg_source if h.dmg_source != "" else "bladestorm"
					for e in _get_alive_enemies():
						if h.pos.distance_to(e.pos) <= h.radius + e.radius:
							_deal_warrior_damage(e, h.damage, false, false, false, false, false, false, f_src)
				HazardEntity.Kind.BLOOD_POOL:
					if not warrior.is_airborne_invulnerable() and warrior.pos.distance_to(h.pos) <= h.radius:
						var taken := warrior.apply_damage(h.damage)
						if taken > 0.0:
							run_telemetry["dmg_taken"] = float(run_telemetry.get("dmg_taken", 0.0)) + taken
							var pl_lbl := "毒池 -%d" if h.pool_style == "acid" else ("灼烧 -%d" if h.pool_style == "fire" else "血池 -%d")
							var pl_col := Color(0.42, 0.96, 0.32) if h.pool_style == "acid" else (Color(1.0, 0.50, 0.16) if h.pool_style == "fire" else Color(0.95, 0.25, 0.35))
							_spawn_floating_text(warrior.pos + Vector2(0, -18), pl_lbl % int(round(taken)), pl_col, 15, 0.6, 1.1)
		kept.append(h)
	hazards = kept

func _break_destructibles_in_radius(center: Vector2, radius: float) -> void:
	for d in destructibles:
		if d.broken:
			continue
		if center.distance_to(d.pos) <= radius + d.radius:
			d.broken = true
			SfxManager.play("break", 0.12, -1.0)
			var is_brazier := (d.kind == DestructibleEntity.Kind.BRAZIER)
			_spawn_sparks(d.pos, 12, Color(1.0, 0.56, 0.16) if is_brazier else Color(0.85, 0.60, 0.30))
			vfx_items.append(VfxItem.make_smoke(d.pos, Vector2(0, -24), 10.0, 28.0, Color(0.48, 0.38, 0.32, 0.38), 0.36))
			for i in range(5):
				var ang := randf() * TAU
				var dcol := Color(0.32, 0.28, 0.36) if is_brazier else Color(0.56, 0.34, 0.18)
				vfx_items.append(VfxItem.make_debris(d.pos, Vector2(cos(ang), sin(ang)) * randf_range(70.0, 155.0), dcol, randf_range(3.5, 5.5), 0.48))
			if is_brazier:
				loot_orbs.append(LootOrb.new(LootOrb.Kind.RAGE, d.pos, 5.0))
				loot_orbs.append(LootOrb.new(LootOrb.Kind.RAGE, d.pos, 5.0))
			else:
				loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, d.pos, warrior.max_hp * 0.035))
				loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, d.pos, warrior.max_hp * 0.035))
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, d.pos, float(4 + key_level * 2)))

func _collect_gear_orb(item: Dictionary, show_fx: bool = true) -> void:
	if item.is_empty():
		return
	var res := GameData.add_dropped_gear(item)
	run_mob_gear_drops.append(res)
	if str(res.get("status", "")) == "salvaged":
		var sg := int(res.get("gold", 0))
		run_gold_earned += sg
		if show_fx:
			SfxManager.play("orb_pickup", 0.08, -0.5)
			_spawn_floating_text(warrior.pos + Vector2(0, -44), "+%d金" % sg, Color(0.98, 0.84, 0.34), 15, 0.80, 1.18)
		return
	var og := int(res.get("gold", 0))
	if og > 0:
		run_gold_earned += og
	if show_fx:
		var rarity := str(item.get("rarity", "common"))
		var r_info := GameData.get_rarity_info(rarity)
		var r_col: Color = r_info.get("color", Color.WHITE)
		var r_rank := int(r_info.get("rank", 0))
		var ilvl := int(item.get("ilvl", 1))
		var diff := int(res.get("ilvl_diff", 0))
		var is_upg := bool(res.get("is_upgrade", false))
		var upg_tag := (" ▲+%d" % diff) if (is_upg and diff > 0) else (" ▲" if is_upg else "")
		if r_rank >= 3:
			SfxManager.play("legendary_drop", 0.04, 1.5)
		else:
			SfxManager.play("orb_pickup", 0.06, 0.5)
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 76.0 if r_rank >= 3 else 56.0, r_col, 0.28))
		_spawn_floating_text(warrior.pos + Vector2(0, -54), "%s %d%s" % [str(item["name"]), ilvl, upg_tag], r_col, 18 if r_rank >= 3 else 16, 1.25, 1.38, r_rank >= 3)

func _collect_all_pending_loot_orbs() -> void:
	for orb in loot_orbs:
		if orb.kind == LootOrb.Kind.GOLD:
			var g_amt := maxi(1, int(round(orb.value)))
			GameData.add_gold(g_amt)
			run_gold_earned += g_amt
		elif orb.kind == LootOrb.Kind.GEAR:
			_collect_gear_orb(orb.gear_item, false)
	loot_orbs.clear()

func _update_loot_orbs(dt: float) -> void:
	if loot_orbs.is_empty():
		return
	var kept: Array[LootOrb] = []
	for orb in loot_orbs:
		if orb.update(dt, warrior.pos):
			kept.append(orb)
		elif orb.collected and warrior.state != WarriorEntity.State.DEAD:
			match orb.kind:
				LootOrb.Kind.RAGE:
					SfxManager.play("orb_pickup", 0.10, -1.0)
					_gain_rage(orb.value)
					vfx_items.append(VfxItem.make_light_burst(warrior.pos, 46.0, Color(1.0, 0.62, 0.16), 0.16))
				LootOrb.Kind.HEAL:
					SfxManager.play("orb_pickup", 0.10, -1.0)
					var h := warrior.heal(orb.value)
					vfx_items.append(VfxItem.make_light_burst(warrior.pos, 48.0, Color(0.32, 0.98, 0.52), 0.18))
					if h >= 25.0:
						_spawn_floating_text(warrior.pos + Vector2(-18, -22), "+%d" % int(round(h)), Color(0.35, 0.96, 0.50), 15, 0.65, 1.15)
				LootOrb.Kind.GOLD:
					SfxManager.play("orb_pickup", 0.10, -1.5)
					var g_amt := maxi(1, int(round(orb.value)))
					GameData.add_gold(g_amt)
					run_gold_earned += g_amt
					vfx_items.append(VfxItem.make_light_burst(warrior.pos, 42.0, Color(1.0, 0.86, 0.26), 0.15))
				LootOrb.Kind.GEAR:
					_collect_gear_orb(orb.gear_item, true)
	loot_orbs = kept

func _check_room_completion(dt: float) -> void:
	if current_room_type == "altar":
		if not altar_resolved:
			return
	elif current_room_type == "horde":
		if not room_event_resolved:
			return
	elif not _get_alive_enemies().is_empty():
		_wave_spawn_delay = 0.0
		_room_clear_delay = 0.0
		return

	# 1. 同一房间内还有后续增援波次：留 0.40s 击杀与吸球呼吸，再无缝刷出下一波
	if room_wave < room_max_waves:
		if _wave_spawn_delay <= 0.0:
			_wave_spawn_delay = 0.40
			return
		_wave_spawn_delay -= dt
		if _wave_spawn_delay <= 0.0:
			room_wave += 1
			_spawn_room_wave(current_room, room_wave)
		return

	# 1b. 水晶阵与角斗精英厅清场瞬间发放专属战利品爆发，留给后续 0.45s 磁吸收集
	if not room_event_resolved and (current_room_type == "crystal" or current_room_type == "elite"):
		room_event_resolved = true
		var bonus_valor := 18 if current_room_type == "crystal" else 24
		GameData.add_valor(bonus_valor)
		_spawn_special_room_gear_drop(warrior.pos + Vector2(0.0, -34.0), "elite")
		if current_room_type == "elite":
			loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, warrior.pos + Vector2(-42.0, -18.0), warrior.max_hp * 0.16))
			loot_orbs.append(LootOrb.new(LootOrb.Kind.HEAL, warrior.pos + Vector2(42.0, -18.0), warrior.max_hp * 0.16))
			_spawn_floating_text(warrior.pos + Vector2(0, -64), "精英通关! +%d点" % bonus_valor, Color(1.0, 0.72, 0.26), 21, 1.35, 1.45, true)
		else:
			_spawn_floating_text(warrior.pos + Vector2(0, -64), "水晶破除! +%d点" % bonus_valor, Color(0.36, 1.0, 0.62), 21, 1.35, 1.45, true)

	# 2. 本房全部波次清空：留 0.45s 战利品磁吸与收尾喘息，再开启分岔双门或首领王座
	if _room_clear_delay <= 0.0:
		projectiles.clear()
		cancel_leap_aim()
		_room_clear_delay = 0.45
		return
	_room_clear_delay -= dt
	if _room_clear_delay > 0.0:
		return

	if not run_rooms.is_empty():
		run_rooms[run_rooms.size() - 1]["cleared"] = true

	if current_room >= 4:
		phase = RunPhase.VICTORY
		_collect_all_pending_loot_orbs()
		var upgrade := 1
		if run_elapsed <= 50.0:
			upgrade = 3
		elif run_elapsed <= 85.0:
			upgrade = 2
		# 新手前两层平滑过渡：M+1 最多跳 +1（直面 2 号 Boss 织焰者），M+2 最多跳 +2，消除首局后直跳 M+4 卡关断崖
		if key_level == 1:
			upgrade = mini(upgrade, 1)
		elif key_level == 2:
			upgrade = mini(upgrade, 2)
		var boss_info := GameData.get_boss_variant_for_key(key_level)
		var clear_gold := 45 + key_level * 22 + upgrade * 15
		GameData.add_gold(clear_gold)
		run_gold_earned += clear_gold
		var valor_earned := GameData.record_run_result(true, key_level, upgrade, 4, run_elapsed, str(boss_info["id"]))
		for g in GameData.last_unlocked_glyphs:
			run_unlocked_glyphs.append(g)
		var was_first_boss := (GameData.total_boss_kills == 0)
		var raw_boss_drops := GameData.roll_boss_gear_drops(key_level, upgrade, str(boss_info["id"]))
		var boss_drop_results: Array[Dictionary] = []
		for b_item in raw_boss_drops:
			var b_res := GameData.add_dropped_gear(b_item)
			var extra_g := int(b_res.get("gold", 0))
			if extra_g > 0:
				run_gold_earned += extra_g
			boss_drop_results.append(b_res)
		SfxManager.play("legendary_drop", 0.02, 2.5)
		run_victory.emit({
			"key_level": key_level,
			"next_key": key_level + upgrade,
			"upgrade": upgrade,
			"elapsed": run_elapsed,
			"kills": stat_kills,
			"interrupts": stat_interrupts,
			"perfect_reflects": stat_perfect_reflects,
			"executes": stat_executes,
			"anima_count": warrior.anima_ids.size(),
			"boss_drops": boss_drop_results,
			"mob_drops": run_mob_gear_drops.duplicate(),
			"was_first_boss": was_first_boss,
			"gold_earned": run_gold_earned,
			"gold_total": GameData.gold,
			"avg_ilvl": GameData.get_average_ilvl(),
			"score_delta": GameData.last_score_delta,
			"mythic_rating": GameData.get_mythic_rating(),
			"rank_info": GameData.get_mythic_rank_info(),
			"unlocked_glyphs": run_unlocked_glyphs.duplicate(),
			"valor_earned": valor_earned,
			"valor_total": GameData.valor_points,
			"highest_key": GameData.highest_key_cleared,
			"boss_name": str(boss_info["name"]),
			"max_combo": max_combo,
			"max_style_grade": max_style_grade,
		})
	elif current_room < 3:
		# v0.12 Hades 式分岔双门：第 1 / 2 房清场后点燃北墙左/右双符文门，直接点门/选卡/大跳破门！
		var cleared_room := current_room
		if cleared_room == 2:
			warrior.grant_battle_blessing()
			SfxManager.play("anima", 0.03, 1.5)
			SfxManager.play("heal", 0.04, 0.5)
			_flash_screen(Color(1.0, 0.86, 0.34), 0.16)
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 165.0, Color(1.0, 0.84, 0.28), 0.48, 8.0))
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 12.0, 118.0, Color(0.32, 0.96, 0.54), 0.38, 6.0))
			vfx_items.append(VfxItem.make_light_burst(warrior.pos, 130.0, Color(1.0, 0.88, 0.36), 0.38))
			_spawn_sparks(warrior.pos, 18, Color(1.0, 0.88, 0.38))
			_spawn_floating_text(warrior.pos + Vector2(0, -56), "战场赐福!", Color(1.0, 0.88, 0.30), 22, 1.45, 1.48)
			banner_requested.emit("★ 战场赐福 · 开启分岔双门 ★", "攻击+12% · 回血25% · 请选择前方左门或右门", Color(1.0, 0.84, 0.28))

		var cur_room := get_current_room_dict()
		var opts: Array = cur_room.get("gate_options", [])
		if opts.size() < 2:
			opts = GameData.roll_branch_pair(current_room + 1, _used_room_types, current_room_type)
			cur_room["gate_options"] = opts
			run_rooms[run_rooms.size() - 1] = cur_room
		_pending_gate_options.clear()
		for o in opts:
			if o is Dictionary:
				_pending_gate_options.append(o)
		phase = RunPhase.GATE_SELECT
		SfxManager.play("anima", 0.04, 0.5)
		for side_i in range(2):
			var gp := get_gate_world_pos(cur_room, side_i)
			var g_col: Color = _pending_gate_options[side_i].get("color", Color(1.0, 0.84, 0.30))
			vfx_items.append(VfxItem.make_shockwave(gp, 16.0, 110.0, g_col, 0.42, 6.0))
			vfx_items.append(VfxItem.make_light_burst(gp, 90.0, g_col, 0.32))
		branch_choice_requested.emit(_pending_gate_options, current_room + 1)
	else:
		# 第 3 房清场后：先在无怪安全状态下停表弹出 Boss 决战心能 3 选 1，选完后立刻破开猩红首领大门
		_collect_all_pending_loot_orbs()
		_enter_anima_select("pre_boss")

func _trigger_defeat() -> void:
	if phase == RunPhase.DEFEAT:
		return
	phase = RunPhase.DEFEAT
	cancel_leap_aim()
	_collect_all_pending_loot_orbs()
	var consolation_gold := 12 + current_room * 8 + key_level * 5
	GameData.add_gold(consolation_gold)
	run_gold_earned += consolation_gold
	var valor_earned := GameData.record_run_result(false, key_level, 0, current_room, run_elapsed)
	for g in GameData.last_unlocked_glyphs:
		run_unlocked_glyphs.append(g)
	run_defeat.emit({
		"key_level": key_level,
		"room": current_room,
		"elapsed": run_elapsed,
		"kills": stat_kills,
		"interrupts": stat_interrupts,
		"perfect_reflects": stat_perfect_reflects,
		"executes": stat_executes,
		"mob_drops": run_mob_gear_drops.duplicate(),
		"gold_earned": run_gold_earned,
		"gold_total": GameData.gold,
		"avg_ilvl": GameData.get_average_ilvl(),
		"unlocked_glyphs": run_unlocked_glyphs.duplicate(),
		"rank_info": GameData.get_mythic_rank_info(),
		"valor_earned": valor_earned,
		"valor_total": GameData.valor_points,
		"highest_key": GameData.highest_key_cleared,
		"max_combo": max_combo,
		"max_style_grade": max_style_grade,
	})

# ======================== 镜头与特效辅助 ========================

func _add_decal(d: VfxItem) -> void:
	decals.append(d)
	if decals.size() > MAX_DECALS:
		decals.pop_front()

func _add_cam_punch(dir_vec: Vector2, z_kick: float = 0.0) -> void:
	cam_punch += dir_vec
	if cam_punch.length() > 26.0:
		cam_punch = cam_punch.normalized() * 26.0
	zoom_punch = clampf(zoom_punch + z_kick, -0.06, 0.08)

func get_effective_zoom() -> float:
	return clampf(cam_zoom + zoom_punch, 0.78, 1.18)

func _update_vfx_and_text(dt: float) -> void:
	var next_vfx: Array[VfxItem] = []
	for v in vfx_items:
		if v.update(dt):
			next_vfx.append(v)
	vfx_items = next_vfx

	var next_decals: Array[VfxItem] = []
	for d in decals:
		if d.update(dt):
			next_decals.append(d)
	decals = next_decals

	var next_txt: Array[FloatingTextItem] = []
	for t in floating_texts:
		if t.update(dt):
			next_txt.append(t)
	floating_texts = next_txt

func _update_camera(dt: float) -> void:
	# 视野微前瞻（向最近目标/行进前方偏移）；分岔选门时聚焦双拱门，让左右符文门清晰入画
	var look_ahead := Vector2(0.0, -34.0) if phase == RunPhase.TITLE else Vector2(0.0, -56.0)
	if phase == RunPhase.GATE_SELECT:
		var fork_focus := Vector2(room_center_x, room_center_y - 252.0)
		cam_pos = cam_pos.lerp(fork_focus, clampf(dt * 6.4, 0.0, 1.0))
	else:
		if phase != RunPhase.TITLE:
			var alive := _get_alive_enemies()
			var nearest := _find_nearest_enemy(warrior.pos, alive)
			if nearest != null:
				var delta := nearest.pos - warrior.pos
				if delta.length() > 10.0:
					look_ahead += delta.normalized() * minf(delta.length() * 0.22, 34.0)
		var desired_pos := warrior.pos + look_ahead
		if phase != RunPhase.TRANSITIONING:
			# 战斗/选赐福/标题期将水平镜头柔和锚定在当前房间中轴 ±26px 内，保证左右双墙与火把始终对称入画、绝不露出大片黑边
			desired_pos.x = clampf(room_center_x + (desired_pos.x - room_center_x) * 0.24, room_center_x - 26.0, room_center_x + 26.0)
		cam_pos = cam_pos.lerp(desired_pos, clampf(dt * 7.2, 0.0, 1.0))

	if phase == RunPhase.GATE_SELECT:
		target_cam_zoom = 0.94
	elif warrior.state == WarriorEntity.State.BLADESTORM:
		target_cam_zoom = 0.90
	elif warrior.state == WarriorEntity.State.EXECUTING:
		target_cam_zoom = 1.06
	elif is_aiming_leap:
		target_cam_zoom = 0.91
	else:
		target_cam_zoom = 1.0
	cam_zoom = lerpf(cam_zoom, target_cam_zoom, clampf(dt * 8.0, 0.0, 1.0))

func _trigger_hitstop(duration: float) -> void:
	hitstop_timer = maxf(hitstop_timer, duration)

func _add_shake(amount: float) -> void:
	shake_intensity = maxf(shake_intensity, amount)

func _flash_screen(col: Color, alpha: float) -> void:
	screen_flash_color = col
	screen_flash_alpha = maxf(screen_flash_alpha, alpha)

func _spawn_sparks(p_pos: Vector2, count: int, col: Color) -> void:
	for i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(110.0, 290.0)
		vfx_items.append(VfxItem.make_spark(p_pos, Vector2(cos(ang), sin(ang)) * spd, col, randf_range(2.6, 5.2), randf_range(0.22, 0.40)))

func _spawn_directional_sparks(p_pos: Vector2, base_dir: Vector2, count: int, col: Color) -> void:
	var base_ang := base_dir.angle() if base_dir.length_squared() > 0.01 else 0.0
	for i in range(count):
		var ang := base_ang + randf_range(-0.95, 0.95)
		var spd := randf_range(140.0, 320.0)
		vfx_items.append(VfxItem.make_spark(p_pos, Vector2(cos(ang), sin(ang)) * spd, col, randf_range(2.4, 4.8), randf_range(0.18, 0.34)))

func _spawn_floating_text(p_pos: Vector2, p_text: String, p_color: Color, p_size: int = 18, p_life: float = 0.85, p_pop: float = 1.35, p_arc_burst: bool = false) -> void:
	if p_text == "":
		return
	var is_callout := (p_size >= 19 or p_text.length() >= 4)
	# 屏幕同时飘字软上限：保留全部高光暴击与战术触发词，仅在大风车满屏割草时跳过极小次要白字
	if floating_texts.size() >= 22 and not is_callout and not p_arc_burst and p_size <= 16:
		return
	var spawn_pos := p_pos
	# 垂直通道抗重叠：检查水平 76px / 垂直 28px 内的近期飘字，逐层向上拉开清晰间距，杜绝互相遮挡
	var x_win := 76.0 if is_callout else 48.0
	var y_win := 28.0 if is_callout else 22.0
	var age_win := 0.58 if is_callout else 0.30
	for _attempt in range(6):
		var collided := false
		for existing in floating_texts:
			var age := existing.max_life - existing.life
			if age < age_win and absf(existing.pos.x - spawn_pos.x) < x_win and absf(existing.pos.y - spawn_pos.y) < y_win:
				collided = true
				break
		if not collided:
			break
		if is_callout:
			spawn_pos.y -= 28.0
		else:
			_text_stagger_idx = (_text_stagger_idx + 1) % 6
			var side := -1.0 if (_text_stagger_idx % 2 == 0) else 1.0
			var ring := float((_text_stagger_idx / 2) + 1)
			spawn_pos += Vector2(side * (16.0 + ring * 10.0), -22.0)
	floating_texts.append(FloatingTextItem.new(spawn_pos, p_text, p_color, p_size, p_life, p_pop, p_arc_burst))

func _get_alive_enemies() -> Array[EnemyEntity]:
	var out: Array[EnemyEntity] = []
	for e in enemies:
		if e.is_alive():
			out.append(e)
	return out

func _find_nearest_enemy(origin: Vector2, list: Array[EnemyEntity]) -> EnemyEntity:
	var best: EnemyEntity = null
	var best_d := INF
	for e in list:
		var d := origin.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	return best

func get_active_boss() -> EnemyEntity:
	for e in enemies:
		if e.archetype == EnemyEntity.Archetype.BOSS and e.is_alive():
			return e
	return null

func get_viewport_size() -> Vector2:
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	return vp

# ======================== 分层 2.5D 渲染桥接 ========================

func _world_to_screen(world_pos: Vector2) -> Vector2:
	var vp := get_viewport_size()
	var viewport_center := Vector2(vp.x * 0.5, vp.y * 0.5 - 42.0)
	var z := get_effective_zoom()
	return viewport_center + (world_pos - cam_pos) * z + cam_punch + _frame_shake

func _draw_floor_layer(c: CanvasItem) -> void:
	ArenaRenderer.draw_floor_layer(self, c)

func _draw_decal_layer(c: CanvasItem) -> void:
	ArenaRenderer.draw_decal_layer(self, c)

func _draw_entity_layer(c: CanvasItem) -> void:
	ArenaRenderer.draw_entity_layer(self, c)

func _draw_vfx_additive_layer(c: CanvasItem) -> void:
	ArenaRenderer.draw_vfx_additive_layer(self, c)

func _draw_world_text_layer(c: CanvasItem) -> void:
	ArenaRenderer.draw_world_text_layer(self, c)
