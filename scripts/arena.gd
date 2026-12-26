class_name CombatArena
extends Node2D

## 2.5D 竖屏单手战斗主世界：v0.2 手感精修(输入缓冲/PowerAuras/拖拽取消/轻引导) + v0.3 三系专精与 6 件传奇特效

signal anima_choice_requested(options: Array, heading: String)
signal run_victory(summary: Dictionary)
signal run_defeat(summary: Dictionary)
signal tip_triggered(message: String)
signal banner_requested(title: String, subtitle: String, accent: Color)

enum RunPhase {
	TITLE,
	FIGHTING,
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
var current_room: int = 1 # 1, 2, 3 = 战斗房(2波连战), 4 = Boss 房
var room_wave: int = 1
var room_max_waves: int = 2
var _wave_spawn_delay: float = 0.0
var _room_clear_delay: float = 0.0
var room_center_y: float = 0.0
var run_elapsed: float = 0.0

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
var _parry_cue_cd: float = 0.0
var _shield_block_sfx_cd: float = 0.0
var _thorns_recoil_cd: float = 0.0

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
	_ambient_mod.color = Color(0.84, 0.85, 0.92, 1.0)
	add_child(_ambient_mod)

	var light_tex := ArtAssets.tex_glow_soft
	if light_tex == null:
		return

	_torch_lights.clear()
	for i in range(6):
		var pl := PointLight2D.new()
		pl.name = "TorchLight_%d" % i
		pl.texture = light_tex
		pl.blend_mode = Light2D.BLEND_MODE_ADD
		pl.color = Color(1.0, 0.62, 0.26, 1.0)
		pl.energy = 0.92
		pl.height = 48.0
		pl.texture_scale = 3.35
		pl.range_z_min = -10
		pl.range_z_max = 10
		pl.enabled = false
		add_child(pl)
		_torch_lights.append(pl)

	_warrior_light = PointLight2D.new()
	_warrior_light.name = "WarriorSkillLight"
	_warrior_light.texture = light_tex
	_warrior_light.blend_mode = Light2D.BLEND_MODE_ADD
	_warrior_light.color = Color(1.0, 0.88, 0.66, 1.0)
	_warrior_light.energy = 0.56
	_warrior_light.height = 54.0
	_warrior_light.texture_scale = 2.35
	_warrior_light.range_z_min = -10
	_warrior_light.range_z_max = 10
	add_child(_warrior_light)

	_boss_light = PointLight2D.new()
	_boss_light.name = "BossAuraLight"
	_boss_light.texture = light_tex
	_boss_light.blend_mode = Light2D.BLEND_MODE_ADD
	_boss_light.color = Color(1.0, 0.30, 0.22, 1.0)
	_boss_light.energy = 0.88
	_boss_light.height = 58.0
	_boss_light.texture_scale = 2.95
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
	room_wave = 1
	room_max_waves = 2
	_wave_spawn_delay = 0.0
	_room_clear_delay = 0.0
	room_center_y = 0.0
	run_elapsed = 0.0
	volcanic_timer = 3.2
	phase = RunPhase.TITLE if start_in_title else RunPhase.FIGHTING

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
	buffered_action = ""
	buffer_timer = 0.0
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0
	hitstop_timer = 0.0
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
		var spec_name: String = str(GameData.get_spec_by_id(warrior.spec_id).get("name", "武器战"))
		banner_requested.emit("M+%d · %s" % [key_level, current_affix["name"]], "%s 冲锋入阵 · 房间 1/4" % spec_name, current_affix["color"])

func begin_run_from_title() -> void:
	if phase != RunPhase.TITLE:
		return
	warrior.sync_starting_talents()
	paused_by_menu = false
	phase = RunPhase.FIGHTING
	SfxManager.play("charge", 0.04, 1.5)
	SfxManager.play_bgm("dungeon")
	var spec_name: String = str(GameData.get_spec_by_id(warrior.spec_id).get("name", "武器战"))
	banner_requested.emit("M+%d · %s" % [key_level, current_affix["name"]], "%s 冲锋入阵 · 房1/4 · 波1/2" % spec_name, current_affix["color"])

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
	if phase == RunPhase.TITLE or phase == RunPhase.FIGHTING or phase == RunPhase.TRANSITIONING:
		_phase_before_armory = phase
		phase = RunPhase.ARMORY
		cancel_leap_aim()

func close_armory_pause() -> void:
	sync_loadout_preview()
	if phase == RunPhase.ARMORY:
		phase = _phase_before_armory

func apply_selected_anima(anima_id: String) -> void:
	# v0.10 非侵入实时生效：不暂停、不重设房间阶段，立即附魔战士并爆发金色光环
	warrior.add_anima(anima_id)
	var info := GameData.get_anima_by_id(anima_id)
	SfxManager.play("anima", 0.04, 1.0)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 125.0, Color(1.0, 0.84, 0.28), 0.36, 6.0))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 96.0, Color(1.0, 0.86, 0.34), 0.28))
	if not info.is_empty():
		_spawn_floating_text(warrior.pos + Vector2(0, -54), "★ 心能生效: " + str(info["name"]), Color(1.0, 0.88, 0.34), 22, 1.45, 1.42)

func _safe_wave2_pos(candidate: Vector2, cy: float) -> Vector2:
	var p := candidate
	var diff := p - warrior.pos
	if diff.length() < 118.0:
		var push_dir := diff.normalized() if diff.length_squared() > 1.0 else Vector2(0.0, -1.0)
		p = warrior.pos + push_dir * 130.0
	p.x = clampf(p.x, -GameData.ARENA_HALF_WIDTH + 28.0, GameData.ARENA_HALF_WIDTH - 28.0)
	p.y = clampf(p.y, cy - 210.0, cy + 160.0)
	return p

func _spawn_room_contents(room_idx: int) -> void:
	var cy := -float(room_idx - 1) * GameData.ROOM_LENGTH
	room_wave = 1
	room_max_waves = 1 if room_idx == 4 else 2
	_wave_spawn_delay = 0.0
	_room_clear_delay = 0.0

	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(-155, cy + 90)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(155, cy + 40)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(-145, cy - 110)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(145, cy - 120)))

	_spawn_room_wave(room_idx, 1)

func _spawn_room_wave(room_idx: int, wave_idx: int) -> void:
	var cy := -float(room_idx - 1) * GameData.ROOM_LENGTH
	var teeming: bool = has_affix("teeming")
	var tyrannical: bool = has_affix("tyrannical")
	var spawned_positions: Array[Vector2] = []

	match room_idx:
		1:
			if wave_idx == 1:
				# 第1房波1：爪牙 + 铁盾塔卫（冲锋破盾/绕背）+ 秘术师（紫条盾反/黄条打断）
				var melee_count := 4 if teeming else 3
				for i in range(melee_count):
					var angle := float(i) / float(melee_count) * TAU + 0.35
					var p := Vector2(cos(angle) * 86.0, cy + sin(angle) * 44.0 + 18.0)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(0.0, cy - 34.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(0.0, cy - 148.0), key_level))
			else:
				# 第1房波2：加入瘟疫自爆尸（斩杀拆弹/弹反清场）+ 碎颅重甲卫（含弹反重劈）
				var melee_count := 4 if teeming else 3
				for i in range(melee_count):
					var p := _safe_wave2_pos(Vector2(randf_range(-135.0, 135.0), cy + randf_range(-105.0, 30.0)), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
					spawned_positions.append(p)
				var bp := _safe_wave2_pos(Vector2(-88.0, cy - 72.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, bp, key_level))
				spawned_positions.append(bp)
				var ep := _safe_wave2_pos(Vector2(18.0, cy - 95.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, ep, key_level))
				spawned_positions.append(ep)
				var cp := _safe_wave2_pos(Vector2(105.0, cy - 165.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, cp, key_level))
				spawned_positions.append(cp)
		2:
			if wave_idx == 1:
				# 第2房波1：暗影祭司绿光奶前排铁盾/精英，逼迫冲锋穿阵或大跳切后排
				var melee_count := 3 if teeming else 2
				for i in range(melee_count):
					var p := Vector2(randf_range(-125.0, 125.0), cy + randf_range(-20.0, 55.0))
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(-72.0, cy - 42.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(56.0, cy - 58.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, Vector2(-95.0, cy - 162.0), key_level))
			else:
				var melee_count := 4 if teeming else 3
				for i in range(melee_count):
					var p := _safe_wave2_pos(Vector2(randf_range(-140.0, 140.0), cy + randf_range(-115.0, 35.0)), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
					spawned_positions.append(p)
				for bx: float in [-96.0, 96.0]:
					var bp := _safe_wave2_pos(Vector2(bx, cy - 58.0), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, bp, key_level))
					spawned_positions.append(bp)
				var ep := _safe_wave2_pos(Vector2(0.0, cy - 98.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, ep, key_level))
				spawned_positions.append(ep)
				var pp := _safe_wave2_pos(Vector2(-115.0, cy - 172.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, pp, key_level))
				spawned_positions.append(pp)
				var cp := _safe_wave2_pos(Vector2(115.0, cy - 172.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, cp, key_level))
				spawned_positions.append(cp)
		3:
			if wave_idx == 1:
				# 第3房波1：双铁盾阵线 + 后排祭司/秘术师协同
				var melee_count := 3 if teeming else 2
				for i in range(melee_count):
					var p := Vector2(randf_range(-135.0, 135.0), cy + randf_range(-15.0, 65.0))
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(-78.0, cy - 32.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(78.0, cy - 32.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(0.0, cy - 72.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, Vector2(-118.0, cy - 165.0), key_level))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(118.0, cy - 165.0), key_level))
			else:
				var melee_count := 3 if teeming else 2
				for i in range(melee_count):
					var p := _safe_wave2_pos(Vector2(randf_range(-145.0, 145.0), cy + randf_range(-120.0, 40.0)), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
					spawned_positions.append(p)
				for bx: float in [-110.0, 110.0]:
					var bp := _safe_wave2_pos(Vector2(bx, cy - 48.0), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, bp, key_level))
					spawned_positions.append(bp)
				for ex: float in [-74.0, 74.0]:
					var ep := _safe_wave2_pos(Vector2(ex, cy - 95.0), cy)
					enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, ep, key_level))
					spawned_positions.append(ep)
				var pp := _safe_wave2_pos(Vector2(-120.0, cy - 178.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, pp, key_level))
				spawned_positions.append(pp)
				var cp := _safe_wave2_pos(Vector2(120.0, cy - 178.0), cy)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, cp, key_level))
				spawned_positions.append(cp)
		4:
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOSS, Vector2(0.0, cy - 82.0), key_level, tyrannical))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, Vector2(-102.0, cy + 20.0), key_level))
			if key_level >= 2:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.PRIEST, Vector2(108.0, cy - 160.0), key_level))
			else:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, Vector2(102.0, cy + 20.0), key_level))
			if teeming:
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOMBER, Vector2(0.0, cy + 45.0), key_level))

	if wave_idx > 1:
		SfxManager.play("boss_horn", 0.06, -3.5)
		for sp_pos in spawned_positions:
			vfx_items.append(VfxItem.make_smoke(sp_pos, Vector2(0, -18), 16.0, 42.0, Color(0.55, 0.28, 0.65, 0.34), 0.42))
		vfx_items.append(VfxItem.make_shockwave(Vector2(0.0, cy - 90.0), 22.0, 145.0, Color(1.0, 0.56, 0.24), 0.38, 5.5))
		banner_requested.emit("援军压境 · 第 %d 房" % room_idx, "波次 %d/%d · 精英领衔突袭！" % [wave_idx, room_max_waves], Color(1.0, 0.62, 0.24))

func _process(delta: float) -> void:
	_torch_phase += delta * 6.0
	var raw_dt := minf(delta, 0.05)

	screen_flash_alpha = maxf(0.0, screen_flash_alpha - raw_dt * 3.8)
	execute_vignette = maxf(0.0, execute_vignette - raw_dt * 2.5)
	shake_intensity = maxf(0.0, shake_intensity - raw_dt * 38.0)
	cam_punch = cam_punch.lerp(Vector2.ZERO, clampf(raw_dt * 15.0, 0.0, 1.0))
	zoom_punch = lerpf(zoom_punch, 0.0, clampf(raw_dt * 12.0, 0.0, 1.0))
	_frame_shake = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity)) if shake_intensity > 0.25 else Vector2.ZERO

	if paused_by_menu or phase == RunPhase.TITLE or phase == RunPhase.ANIMA_SELECT or phase == RunPhase.ARMORY or phase == RunPhase.VICTORY or phase == RunPhase.DEFEAT:
		if phase == RunPhase.TITLE:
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
	if is_aiming_leap and leap_slowmo_remaining > 0.0:
		leap_slowmo_remaining = maxf(0.0, leap_slowmo_remaining - raw_dt)
		time_scale = GameData.LEAP_SLOWMO_SCALE

	var sim_dt := raw_dt * time_scale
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

	# 1. 收集当前屏幕内可见的壁柱火把与未碎火盆，按距离画面中心由近到远分配 6 盏动态 PointLight2D
	var candidates: Array[Dictionary] = []
	for r_idx in range(1, 5):
		var cy := -float(r_idx - 1) * GameData.ROOM_LENGTH
		for side: float in [-1.0, 1.0]:
			for ty_off: float in [-180.0, 0.0, 180.0]:
				var sp := _world_to_screen(Vector2(side * (GameData.ARENA_HALF_WIDTH + 2.0), cy + ty_off)) + Vector2(0.0, -6.0 * z)
				if sp.y < -140.0 or sp.y > vp.y + 140.0:
					continue
				candidates.append({
					"pos": sp,
					"dist": sp.distance_squared_to(center_screen),
					"phase": float(r_idx) * 1.3 + ty_off * 0.017 + side * 0.7,
					"scale": 3.35,
					"energy": 0.92,
				})
	for d in destructibles:
		if not d.broken and d.kind == DestructibleEntity.Kind.BRAZIER:
			var bp := _world_to_screen(d.pos) + Vector2(0.0, -6.0 * z)
			if bp.y < -120.0 or bp.y > vp.y + 120.0:
				continue
			candidates.append({
				"pos": bp,
				"dist": bp.distance_squared_to(center_screen) * 0.72,
				"phase": d.pos.x * 0.03 + d.pos.y * 0.01,
				"scale": 2.65,
				"energy": 0.86,
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))

	for i in range(_torch_lights.size()):
		var pl: PointLight2D = _torch_lights[i]
		if i < candidates.size():
			var item: Dictionary = candidates[i]
			var fl := 0.90 + 0.12 * sin(_torch_phase * 1.45 + float(item["phase"])) + 0.05 * sin(_torch_phase * 3.1 + float(item["phase"]) * 2.0)
			pl.enabled = true
			pl.position = item["pos"]
			pl.texture_scale = float(item["scale"]) * z * (0.96 + 0.05 * fl)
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
			var w_col := Color(1.0, 0.88, 0.68, 1.0)
			var w_energy := 0.58
			var w_scale := 2.35
			if warrior.state == WarriorEntity.State.BLADESTORM:
				w_col = Color(1.0, 0.50, 0.14, 1.0) if warrior.bladestorm_overloaded else Color(1.0, 0.78, 0.34, 1.0)
				w_energy = 1.42 if warrior.bladestorm_overloaded else 1.18
				w_scale = 3.55
			elif warrior.is_avatar_active():
				w_col = Color(1.0, 0.76, 0.24, 1.0)
				w_energy = 1.24 + 0.14 * sin(_torch_phase * 2.2)
				w_scale = 3.30
			elif warrior.is_reflecting() or warrior.recent_perfect_reflect_flash > 0.0:
				w_col = Color(0.36, 0.92, 1.0, 1.0)
				w_energy = 1.30
				w_scale = 2.95
			elif warrior.state == WarriorEntity.State.EXECUTING:
				w_col = Color(1.0, 0.24, 0.28, 1.0)
				w_energy = 1.32
				w_scale = 2.90
			elif warrior.state == WarriorEntity.State.CHARGING:
				w_col = Color(1.0, 0.68, 0.22, 1.0)
				w_energy = 1.12
				w_scale = 2.75
			elif warrior.weapon_id == "thunderfury":
				w_col = Color(0.76, 0.94, 1.0, 1.0)
				w_energy = 0.66
			elif warrior.weapon_id == "shadowmourne":
				w_col = Color(0.86, 0.66, 1.0, 1.0)
				w_energy = 0.66
			_warrior_light.color = w_col
			_warrior_light.energy = w_energy
			_warrior_light.texture_scale = w_scale * z
			_warrior_light.height = (54.0 + warrior.leap_height * 0.6) * z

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
					_boss_light.color = Color(1.0, 0.28, 0.12, 1.0)
					_boss_light.energy = 1.42 * pulse
					_boss_light.texture_scale = 3.65 * z
				else:
					match boss.boss_variant:
						"flame_weaver":
							_boss_light.color = Color(1.0, 0.50, 0.16, 1.0)
						"patchwerk":
							_boss_light.color = Color(0.45, 0.96, 0.34, 1.0)
						_:
							_boss_light.color = Color(1.0, 0.34, 0.24, 1.0)
					_boss_light.energy = 0.88 * pulse
					_boss_light.texture_scale = 2.95 * z
				_boss_light.height = 60.0 * z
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
		var crimson := maxf(execute_vignette, low_hp * (0.45 + 0.35 * sin(_torch_phase * 1.4)))
		_vignette_mat.set_shader_parameter("crimson_pulse", crimson)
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
	elif phase == RunPhase.FIGHTING:
		_consume_buffered_action()
		_update_warrior(dt, alive_enemies)
		_update_enemies(dt, alive_enemies)
		_update_projectiles(dt)
		_update_hazards(dt)
		_tick_volcanic_affix(dt, alive_enemies)
		_check_contextual_tips(alive_enemies)
		_check_room_completion(dt)

	_update_loot_orbs(dt)
	_check_warrior_procs()
	_update_vfx_and_text(dt)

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
			if tti <= 0.55:
				return true
	for e in enemies:
		if not e.is_alive():
			continue
		if e.is_heavy_windup and e.attack_windup_pending and e.attack_windup <= 0.55:
			return true
		if e.is_telegraphing:
			var rem := maxf(0.0, e.telegraph_duration - e.telegraph_elapsed)
			if rem <= 0.55 and warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + wr:
				return true
	for h in hazards:
		if h.kind == HazardEntity.Kind.VOLCANO_PLUME and h.life <= 0.55 and warrior.pos.distance_to(h.pos) <= h.radius + wr:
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

func _check_warrior_procs() -> void:
	if warrior.last_stand_just_triggered:
		warrior.last_stand_just_triggered = false
		warrior.avatar_just_triggered = false
		SfxManager.play("avatar", 0.02, 3.0)
		_trigger_hitstop(0.06)
		_add_shake(15.0)
		_add_cam_punch(Vector2.ZERO, 0.055)
		_flash_screen(Color(1.0, 0.85, 0.25), 0.34)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 198.0, Color(1.0, 0.86, 0.28), 0.48, 11.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 180.0, Color(1.0, 0.84, 0.30), 0.36))
		_spawn_sparks(warrior.pos, 24, Color(1.0, 0.85, 0.30))
		_spawn_floating_text(warrior.pos + Vector2(0, -68), "★ 破釜沉舟! 满怒天神! ★", Color(1.0, 0.88, 0.26), 25, 1.4, 1.65, true)
	elif warrior.avatar_just_triggered:
		warrior.avatar_just_triggered = false
		SfxManager.play("avatar", 0.02, 3.0)
		_add_shake(15.0)
		_add_cam_punch(Vector2.ZERO, 0.055)
		_flash_screen(Color(1.0, 0.74, 0.22), 0.30)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 198.0, Color(1.0, 0.78, 0.22), 0.48, 11.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 180.0, Color(1.0, 0.82, 0.30), 0.36))
		_spawn_sparks(warrior.pos, 24, Color(1.0, 0.85, 0.30))
		_spawn_floating_text(warrior.pos + Vector2(0, -64), "★ 满怒 · 天神下凡! ★", Color(1.0, 0.88, 0.25), 27, 1.4, 1.65, true)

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
		_emit_tip("parry_flash", "头顶【◆ 盾反!】闪星时按【盾反】，弹反并破防易伤+40%！")
	if not _seen_tips.has("interrupt"):
		for e in alive_enemies:
			if e.is_casting and e.cast_interruptible:
				_emit_tip("interrupt", "金色读条可打断！点【冲锋】立刻打断 +30怒并减半CD")
				break
	if not _seen_tips.has("priest"):
		for e in alive_enemies:
			if e.archetype == EnemyEntity.Archetype.PRIEST and e.heal_link_target_id > 0:
				_emit_tip("priest", "后排【暗影祭司】绿光护前排！用【冲锋】或【大跳】切奶")
				break
	if not _seen_tips.has("leap_red"):
		for e in alive_enemies:
			if e.is_telegraphing:
				_emit_tip("leap_red", "地面红圈蓄力！拖拽【大跳】躲避，或引爆前按【盾反】硬弹")
				break
	if not _seen_tips.has("overload") and warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		_emit_tip("overload", "怒气已达 80！点【大风车】触发过载（满 100 变身天神）")
	if not _seen_tips.has("execute") and find_execute_target() != null:
		_emit_tip("execute", "敌人进入斩杀线！点上方红色【处决!】连环斩杀（可拆自爆）")

func _emit_tip(tip_id: String, msg: String) -> void:
	if _seen_tips.has(tip_id):
		return
	_seen_tips[tip_id] = true
	tip_triggered.emit(msg)

func _update_transition(dt: float) -> void:
	var entry_y := room_center_y + 210.0
	var dest := Vector2(0.0, entry_y)
	var to_dest := dest - warrior.pos
	if to_dest.length() <= 14.0:
		warrior.pos = dest
		warrior.weapon_trail.clear()
		phase = RunPhase.FIGHTING
		var boss_info := GameData.get_boss_variant_for_key(key_level)
		if current_room == 4:
			SfxManager.play_bgm("boss")
			SfxManager.play("boss_horn", 0.02, 2.0)
			_add_shake(10.0)
			_flash_screen(Color(0.95, 0.22, 0.24), 0.20)
			banner_requested.emit("★ 守关首领 · %s ★" % str(boss_info["name"]), str(boss_info.get("subtitle", "大秘境最终决战")), Color(1.0, 0.34, 0.28))
		elif current_room == 2:
			banner_requested.emit("第 2 房 · 迎敌！", "2 波连战 · 击破可获战场赐福", Color(1.0, 0.82, 0.34))
		# 第 3 房入场紧接第 2 房通关的金色【战场赐福】横幅，不立刻顶掉赐福横幅，确保中段爽感完整读完
		return
	var dir := to_dest.normalized()
	warrior.facing_angle = dir.angle()
	warrior.stride_phase += dt * 11.5
	warrior.pos += dir * (warrior.get_move_speed() * 1.48) * dt

func _update_warrior(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	if warrior.state == WarriorEntity.State.DEAD:
		_trigger_defeat()
		return

	# v0.3/v0.5 传奇饰品【死神的意志】：天神下凡期间发射剑气斩（3★每0.75s双发，5★必暴）
	if warrior.is_avatar_active() and warrior.trinket_id == "deathbringers_will":
		var dw_stars := GameData.get_legendary_stars("deathbringers_will")
		var wave_interval := 0.75 if dw_stars >= 3 else 1.0
		warrior.avatar_wave_acc += dt
		if warrior.avatar_wave_acc >= wave_interval:
			warrior.avatar_wave_acc -= wave_interval
			_fire_avatar_sword_wave(alive_enemies, dw_stars)

	# v0.6 焚天旋风 7 件套：大风车与天神下凡期间每 0.6s 发射 2 道必暴焚天剑气
	if GameData.has_set_bonus("whirlwind_set", 7) and (warrior.state == WarriorEntity.State.BLADESTORM or warrior.is_avatar_active()):
		warrior.ww_set7_acc += dt
		if warrior.ww_set7_acc >= 0.60:
			warrior.ww_set7_acc -= 0.60
			_fire_whirlwind_set7_waves(alive_enemies)
	else:
		warrior.ww_set7_acc = 0.0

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

	warrior.pos.x = clampf(warrior.pos.x, -GameData.ARENA_HALF_WIDTH + 20.0, GameData.ARENA_HALF_WIDTH - 20.0)
	warrior.pos.y = clampf(warrior.pos.y, room_center_y - 260.0, room_center_y + 260.0)

func _fire_avatar_sword_wave(alive_enemies: Array[EnemyEntity], dw_stars: int = 1) -> void:
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var base_dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if base_dir.length_squared() < 0.01:
		base_dir = Vector2.UP
	var angles: Array[float] = [-0.20, 0.20] if dw_stars >= 3 else [0.0]
	for off in angles:
		var dir := base_dir.rotated(off)
		var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 500.0, warrior.atk * 1.45, 16.0, Color(1.0, 0.84, 0.28))
		wave.piercing = true
		wave.force_crit = (dw_stars >= 5)
		wave.life = 1.0
		projectiles.append(wave)
	SfxManager.play("cleave", 0.08, -2.0)

func _fire_whirlwind_set7_waves(alive_enemies: Array[EnemyEntity]) -> void:
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var base_dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if base_dir.length_squared() < 0.01:
		base_dir = Vector2.UP
	for off: float in [-0.26, 0.26]:
		var dir := base_dir.rotated(off)
		var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 520.0, warrior.atk * 1.30, 15.0, Color(1.0, 0.56, 0.18))
		wave.piercing = true
		wave.force_crit = true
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
	var arc_radius := (90.0 * (1.20 if warrior.spec_id == "arms" else 1.0)) if is_mortal else 72.0
	var arc_span := 2.45 if is_mortal else 1.65
	var slash_color := Color(1.0, 0.68, 0.18) if is_mortal else (Color(1.0, 0.42, 0.22) if warrior.spec_id == "fury" else (Color(0.55, 0.90, 1.0) if warrior.weapon_id == "thunderfury" else (Color(0.84, 0.44, 1.0) if warrior.weapon_id == "shadowmourne" else Color(0.95, 0.88, 0.72))))
	vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius, arc_span, slash_color, 0.24 if is_mortal else 0.17, 13.0 if is_mortal else 8.0, flip_slash))
	if is_mortal:
		# 致死重劈额外叠一层内环白金炽光刀气
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius * 0.78, arc_span * 0.92, Color(1.0, 0.92, 0.56), 0.20, 9.0, not flip_slash))
	elif warrior.spec_id == "fury":
		# 狂暴战双持交叉双弧刀光
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle + 0.24, arc_radius * 0.88, arc_span * 0.88, Color(1.0, 0.78, 0.26), 0.17, 7.0, not flip_slash))
	SfxManager.play_combo("cleave" if is_mortal else "slash", combo_count, 1.5 if is_mortal else 0.0)

	var hit_any := false
	var any_crit := false
	var total_dealt := 0.0
	var thunderfury_procced := false
	for e in _get_alive_enemies():
		var to_e := e.pos - warrior.pos
		if to_e.length() > arc_radius + e.radius:
			continue
		var angle_diff := absf(wrapf(to_e.angle() - warrior.facing_angle, -PI, PI))
		if e == primary or angle_diff <= arc_span * 0.58:
			var mult := (1.65 * arms_bonus) if is_mortal else 1.0
			var res := _deal_warrior_damage(e, warrior.atk * mult, false, is_mortal)
			total_dealt += float(res["damage"])
			if is_mortal:
				var bleed_mult := 1.0 + float(GameData.get_talent_rank("mortal_mastery")) * 0.35
				e.apply_bleed(warrior.atk * 0.35 * bleed_mult, 3.0)
				_apply_micro_knockback(e, warrior.pos, 20.0)
			else:
				_apply_micro_knockback(e, warrior.pos, 6.0)
			if not thunderfury_procced and warrior.weapon_id == "thunderfury" and randf() < 0.28:
				thunderfury_procced = true
				_trigger_chain_lightning(e)
			if res["crit"]:
				any_crit = true
				_gain_rage(6.0)
			else:
				_gain_rage(3.0)
			hit_any = true

	# v0.4 天赋【猝死】：普攻命中概率触发无视血线斩杀
	var sd_rank := GameData.get_talent_rank("sudden_death")
	if hit_any and sd_rank > 0 and warrior.free_execute_timer <= 0.0 and randf() < float(sd_rank) * 0.08:
		warrior.free_execute_timer = 3.5
		_spawn_floating_text(warrior.pos + Vector2(0, -60), "★ 猝死! 无视血线斩杀! ★", Color(1.0, 0.24, 0.34), 21, 1.05, 1.45)

	# v0.3/v0.6 狂暴战被动 + 装备普攻吸血词条
	var total_lifesteal := (0.09 if warrior.spec_id == "fury" else 0.0) + warrior.get_gear_bonus("lifesteal")
	if total_lifesteal > 0.0 and total_dealt > 0.0:
		var leech := warrior.heal(total_dealt * total_lifesteal)
		if leech >= 6.0:
			_spawn_floating_text(warrior.pos + Vector2(18, -16), "+%d" % int(round(leech)), Color(0.36, 0.94, 0.52), 13, 0.55, 1.05)

	# v0.3 传奇武器【裂地者战锤】：致死重劈额外劈出前方熔岩裂隙
	if is_mortal and warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if hit_any:
		var fdir := Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
		if is_mortal:
			_trigger_hitstop(0.032)
			_add_shake(5.5)
			_add_cam_punch(fdir * 7.5, 0.018)
		elif any_crit:
			_trigger_hitstop(0.016)
			_add_shake(2.6)
			_add_cam_punch(fdir * 4.0, 0.010)
	_break_destructibles_in_radius(warrior.pos, arc_radius)

# ======================== v0.3 传奇武器特效实现 ========================

func _trigger_chain_lightning(first_target: EnemyEntity) -> void:
	if not first_target.is_alive():
		return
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
		_deal_warrior_damage(curr, warrior.atk * dmg_mult, force_c, false, false, true)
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
		var dmg_mult := 3.6 if sm_stars >= 5 else 2.8
		var heal_pct := 0.18 if sm_stars >= 5 else 0.12
		SfxManager.play("shadow_burst", 0.04, 3.0)
		_trigger_hitstop(0.05)
		_add_shake(15.0)
		_flash_screen(Color(0.68, 0.22, 1.0), 0.26)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 26.0, 200.0, Color(0.78, 0.34, 1.0), 0.45, 11.0))
		_spawn_sparks(warrior.pos, 18, Color(0.78, 0.34, 1.0))
		var healed := warrior.heal(warrior.max_hp * heal_pct)
		_spawn_floating_text(warrior.pos + Vector2(0, -68), "★ 影之哀伤 · 暗影风暴! +%d" % int(round(healed)), Color(0.84, 0.46, 1.0), 23, 1.25, 1.55)
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 200.0 + e.radius:
				if sm_stars >= 5 and e.archetype != EnemyEntity.Archetype.BOSS:
					e.stun_timer = maxf(e.stun_timer, 1.2)
				_deal_warrior_damage(e, warrior.atk * dmg_mult, true, true, false, true)

func _spawn_earthshaker_fissure(origin: Vector2, angle: float) -> void:
	var es_stars := GameData.get_legendary_stars("earthshaker")
	var reach := 210.0 if es_stars >= 5 else 175.0
	var stun_dur := 1.4 if es_stars >= 5 else 0.8
	var dir := Vector2(cos(angle), sin(angle))
	var end_pt := origin + dir * reach
	end_pt.x = clampf(end_pt.x, -GameData.ARENA_HALF_WIDTH + 16.0, GameData.ARENA_HALF_WIDTH - 16.0)
	end_pt.y = clampf(end_pt.y, room_center_y - 245.0, room_center_y + 245.0)
	var line := HazardEntity.make_lava_line(origin, end_pt, warrior.atk * 0.55)
	line.life = 3.0
	line.max_life = 3.0
	hazards.append(line)
	for e in _get_alive_enemies():
		var c := Geometry2D.get_closest_point_to_segment(e.pos, origin, end_pt)
		if e.pos.distance_to(c) <= 34.0 + e.radius:
			if e.archetype != EnemyEntity.Archetype.BOSS:
				e.stun_timer = maxf(e.stun_timer, stun_dur)
			if es_stars >= 3:
				e.sunder_timer = maxf(e.sunder_timer, 3.5)
				if e.has_frontal_shield():
					e.shield_broken_timer = maxf(e.shield_broken_timer, 4.0)
					_spawn_floating_text(e.pos + Vector2(0, -38), "裂地破盾!", Color(1.0, 0.56, 0.18), 16, 0.85, 1.2)

# ======================== 技能 1：冲锋（Charge） ========================

func try_charge(allow_buffer: bool = true) -> bool:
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
	var best_tactical: EnemyEntity = null
	var best_tactical_dist := INF
	var best_any: EnemyEntity = null
	var best_any_dist := INF

	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.CHARGE_RANGE + 140.0:
			continue
		if e.is_casting and e.cast_interruptible and d < best_caster_dist:
			best_caster = e
			best_caster_dist = d
		if (e.archetype == EnemyEntity.Archetype.PRIEST or e.has_frontal_shield()) and d < best_tactical_dist:
			best_tactical = e
			best_tactical_dist = d
		if d < best_any_dist:
			best_any = e
			best_any_dist = d

	if best_caster != null:
		return best_caster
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
	_gain_rage(GameData.CHARGE_RAGE_GAIN)

	var charge_dir := (warrior.pos - warrior.charge_start).normalized()
	if charge_dir.length_squared() < 0.01:
		charge_dir = Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	_add_cam_punch(charge_dir * 13.0, 0.024)

	if warrior.has_anima("searing_path"):
		hazards.append(HazardEntity.make_lava_line(warrior.charge_start, warrior.pos, warrior.atk * 0.45))

	var interrupted := false
	var broke_shield := false
	var target := warrior.charge_target
	if target != null and target.is_alive():
		var exec_set3 := GameData.has_set_bonus("executioner_set", 3)
		target.root_timer = maxf(target.root_timer, GameData.CHARGE_ROOT_TIME)
		target.sunder_timer = maxf(target.sunder_timer, 6.0 if exec_set3 else GameData.CHARGE_SUNDER_TIME)
		if target.has_frontal_shield():
			broke_shield = true
			_stagger_enemy(target, 2.2, "冲锋破盾!")
			_record_career_feat("interrupts_and_breaks", 1)
			_record_career_feat("tactical_counters", 1)
		interrupted = target.interrupt_cast(GameData.CHARGE_INTERRUPT_STUN)
		var chg_mult := GameData.CHARGE_DMG_MULT * (1.25 if exec_set3 else 1.0)
		_deal_warrior_damage(target, warrior.atk * chg_mult, false, true, false, false, false, true)
		_apply_micro_knockback(target, warrior.charge_start, 28.0)
		_spawn_sparks(target.pos, 14, Color(1.0, 0.72, 0.22))
		vfx_items.append(VfxItem.make_hit_star(target.pos, 52.0, Color(1.0, 0.84, 0.34), 0.18))

	# v0.5 铭文【雷霆冲撞】：冲锋落点震出 130px 雷霆一击并减速 3s
	if GameData.has_glyph("charge_thunder"):
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 132.0, Color(0.55, 0.88, 1.0), 0.32, 7.5))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 130.0 + e.radius:
				e.slow_timer = maxf(e.slow_timer, 3.0)
				_deal_warrior_damage(e, warrior.atk * 1.0, false, false)

	# v0.3 防战专属被动：冲锋撞击触发 130px 震荡波并聚拢周围小怪！
	if warrior.spec_id == "prot":
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 148.0, Color(0.38, 0.88, 1.0), 0.36, 8.5))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 96.0, Color(0.35, 0.85, 1.0), 0.24))
		for e in _get_alive_enemies():
			var d := warrior.pos.distance_to(e.pos)
			if d <= 145.0:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				if e != target:
					_deal_warrior_damage(e, warrior.atk * 0.9, false, false)
				if e.archetype != EnemyEntity.Archetype.BOSS and d > 44.0:
					e.pos = e.pos.lerp(warrior.pos, 0.55)
		_spawn_floating_text(warrior.pos + Vector2(0, -62), "防战震荡聚怪!", Color(0.42, 0.88, 1.0), 17, 0.85, 1.25)

	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 16.0, 82.0, Color(1.0, 0.65, 0.22), 0.26, 6.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 72.0, Color(1.0, 0.68, 0.22), 0.18))
	_break_destructibles_in_radius(warrior.pos, 84.0)

	if interrupted:
		stat_interrupts += 1
		_record_career_feat("interrupts_and_breaks", 1)
		_record_career_feat("tactical_counters", 1)
		add_combo_hit(2, 18.0)
		_gain_rage(GameData.CHARGE_INTERRUPT_BONUS_RAGE)
		warrior.refund_charge_cd_half()
		SfxManager.play("interrupt", 0.03, 2.5)
		_trigger_hitstop(0.062)
		_add_shake(13.5)
		_add_cam_punch(charge_dir * 16.0, 0.042)
		_flash_screen(Color(1.0, 0.88, 0.30), 0.26)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, 155.0, Color(1.0, 0.92, 0.30), 0.38, 10.0))
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 130.0, Color(1.0, 0.92, 0.42), 0.28))
		vfx_items.append(VfxItem.make_hit_star(warrior.pos, 82.0, Color(1.0, 0.96, 0.55), 0.24))
		_spawn_sparks(warrior.pos, 18, Color(1.0, 0.92, 0.35))
		_spawn_floating_text(warrior.pos + Vector2(0, -48), "★ 完美打断! +30怒", Color(1.0, 0.92, 0.28), 24, 1.15, 1.60, true)
		if warrior.has_anima("intimidating_shout"):
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 175.0, Color(0.95, 0.28, 0.35), 0.36, 7.0))
			for e in _get_alive_enemies():
				if e.archetype != EnemyEntity.Archetype.BOSS and warrior.pos.distance_to(e.pos) <= 175.0:
					e.fear_timer = maxf(e.fear_timer, 2.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -72), "破胆怒吼!", Color(0.95, 0.35, 0.42), 19, 0.95, 1.3)
	else:
		SfxManager.play("charge_hit", 0.06, 1.0)
		_trigger_hitstop(0.04)
		_add_shake(8.5)
		if not broke_shield:
			_spawn_floating_text(warrior.pos + Vector2(0, -34), "+12怒 · 破甲", Color(1.0, 0.72, 0.28), 16, 0.8, 1.2)

	# v0.5 铭文【势能回流】：打断或破盾立刻缩短大风车与大跳 CD 2.0s
	if (interrupted or broke_shield) and GameData.has_glyph("charge_momentum"):
		warrior.bladestorm_cd = maxf(0.0, warrior.bladestorm_cd - 2.0)
		warrior.leap_cd = maxf(0.0, warrior.leap_cd - 2.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -76), "势能回流: 风车/大跳 -2s!", Color(1.0, 0.82, 0.30), 17, 0.9, 1.28)

	warrior.charge_target = null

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

	var overloaded := (warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD) or warrior.is_avatar_active()
	_gain_rage(10.0 if overloaded else 6.0)

	warrior.bladestorm_cd = warrior.get_bladestorm_cd_base()
	warrior.state = WarriorEntity.State.BLADESTORM
	warrior.bladestorm_overloaded = overloaded
	warrior.bladestorm_timer = GameData.BLADESTORM_DURATION
	warrior.bladestorm_bonus_time = 0.0
	warrior.bladestorm_tick_acc = 0.0
	warrior.bladestorm_axe_acc = 0.0

	if overloaded:
		_record_career_feat("overloaded_spins", 1)
		_spawn_floating_text(warrior.pos + Vector2(0, -52), "过载 · 剑刃风暴!", Color(1.0, 0.82, 0.18), 23, 1.1, 1.5)
		_add_shake(8.0)
		if warrior.has_anima("flame_blades") or GameData.has_set_bonus("whirlwind_set", 5):
			hazards.append(HazardEntity.make_fire_ring(warrior.pos, warrior.get_bladestorm_radius(), warrior.atk * 0.58))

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
	var has_ww5 := warrior.bladestorm_overloaded and GameData.has_set_bonus("whirlwind_set", 5)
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
		if warrior.has_anima("finale_blast"):
			var r := 155.0
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 32.0, r, Color(1.0, 0.78, 0.20), 0.35, 9.0))
			SfxManager.play("cleave", 0.05, 2.0)
			_add_shake(9.0)
			for e in _get_alive_enemies():
				if warrior.pos.distance_to(e.pos) <= r + e.radius:
					_deal_warrior_damage(e, warrior.atk * 1.9, false, true)

func _do_bladestorm_tick() -> void:
	var r := warrior.get_bladestorm_radius()
	SfxManager.play_combo("whirlwind", combo_count, -1.5)
	_break_destructibles_in_radius(warrior.pos, r)
	# 旋风边缘火星与尘浪
	var spark_col := Color(1.0, 0.56, 0.16) if warrior.bladestorm_overloaded else Color(1.0, 0.86, 0.48)
	for i in range(6 if warrior.bladestorm_overloaded else 4):
		var a := warrior.spin_angle + float(i) * (TAU / 4.0) + randf_range(-0.3, 0.3)
		var rim := warrior.pos + Vector2(cos(a), sin(a)) * (r * 0.82)
		var tang := Vector2(-sin(a), cos(a)) * 185.0 + Vector2(cos(a), sin(a)) * 60.0
		vfx_items.append(VfxItem.make_spark(rim, tang, spark_col, randf_range(3.0, 5.2), 0.28))
	vfx_items.append(VfxItem.make_smoke(warrior.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), Vector2(randf_range(-40, 40), randf_range(-40, 40)), 14.0, 34.0, Color(0.45, 0.38, 0.34, 0.24), 0.36))

	var lightning_procced := false
	var bs_sunder := GameData.has_glyph("bs_sunder")
	var bs_bloodspin := GameData.has_glyph("bs_bloodspin")
	var spin_mult := 1.0 + warrior.get_gear_bonus("spin_dmg") + (0.30 if GameData.has_set_bonus("whirlwind_set", 3) else 0.0)
	var bs_hits := 0
	for e in _get_alive_enemies():
		if warrior.pos.distance_to(e.pos) <= r + e.radius:
			bs_hits += 1
			var dmg := warrior.atk * GameData.BLADESTORM_DMG_MULT * (1.15 if warrior.bladestorm_overloaded else 1.0) * spin_mult
			var res := _deal_warrior_damage(e, dmg, false, false, false, false, true, bs_sunder)
			if warrior.bladestorm_overloaded:
				e.apply_bleed(warrior.atk * 0.40, 3.0)
			if bs_sunder and res["crit"]:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
			if not lightning_procced and warrior.weapon_id == "thunderfury" and randf() < 0.28:
				lightning_procced = true
				_trigger_chain_lightning(e)
			if res["crit"]:
				warrior.leap_cd = maxf(0.0, warrior.leap_cd - GameData.BLADESTORM_CRIT_LEAP_CDR)
				_gain_rage(2.0)
			if res["killed"] and warrior.has_anima("endless_spin") and warrior.bladestorm_bonus_time < 2.4:
				warrior.bladestorm_timer += 0.4
				warrior.bladestorm_bonus_time += 0.4
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "+0.4s 狂转", Color(1.0, 0.85, 0.28), 15, 0.65, 1.15)
	if bs_bloodspin and bs_hits > 0:
		warrior.heal(warrior.max_hp * minf(0.048, float(bs_hits) * 0.012))

func _spawn_flying_axes(alive_enemies: Array[EnemyEntity]) -> void:
	if alive_enemies.is_empty():
		return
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
		axe.life = 1.1
		projectiles.append(axe)

# ======================== 技能 3：英勇飞跃（大跳：点按/拖拽防遮挡/拖回取消） ========================

func can_use_leap() -> bool:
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
	# 向上拖时自动保留防拇指遮挡上移；向下拖时允许自由向身后/下方撤退躲圈
	var up_bias := clampf(-screen_drag_delta.y / 64.0, 0.0, 1.0) * -42.0
	var world_offset := screen_drag_delta * 1.55 + Vector2(0.0, up_bias)
	if world_offset.length() > GameData.LEAP_MAX_RANGE:
		world_offset = world_offset.normalized() * GameData.LEAP_MAX_RANGE
	var candidate := warrior.pos + world_offset
	candidate.x = clampf(candidate.x, -GameData.ARENA_HALF_WIDTH + 24.0, GameData.ARENA_HALF_WIDTH - 24.0)
	candidate.y = clampf(candidate.y, room_center_y - 245.0, room_center_y + 245.0)
	leap_aim_world_pos = candidate

func set_leap_aim_screen_pos(screen_pos: Vector2) -> void:
	if not is_aiming_leap:
		return
	leap_aim_canceled = false
	var vp := get_viewport_size()
	var viewport_center := Vector2(vp.x * 0.5, vp.y * 0.5 - 42.0)
	var z := maxf(0.1, get_effective_zoom())
	var world_pt := cam_pos + (screen_pos - viewport_center - cam_punch - _frame_shake) / z
	var world_offset := world_pt - warrior.pos
	if world_offset.length() > GameData.LEAP_MAX_RANGE:
		world_offset = world_offset.normalized() * GameData.LEAP_MAX_RANGE
	var candidate := warrior.pos + world_offset
	candidate.x = clampf(candidate.x, -GameData.ARENA_HALF_WIDTH + 24.0, GameData.ARENA_HALF_WIDTH - 24.0)
	candidate.y = clampf(candidate.y, room_center_y - 245.0, room_center_y + 245.0)
	leap_aim_world_pos = candidate

func cancel_leap_aim() -> void:
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0

func commit_leap(use_aim_pos: bool, allow_buffer: bool = true) -> bool:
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
		if e.archetype == EnemyEntity.Archetype.PRIEST:
			score += 2.6
		elif e.archetype == EnemyEntity.Archetype.CASTER:
			score += 1.5
		if score > best_score:
			best_score = score
			best_pos = e.pos
	best_pos.x = clampf(best_pos.x, -GameData.ARENA_HALF_WIDTH + 24.0, GameData.ARENA_HALF_WIDTH - 24.0)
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
	_gain_rage(GameData.LEAP_RAGE_GAIN)

	if GameData.get_talent_rank("bounding_stride") > 0:
		warrior.leap_haste_timer = 2.0

	var leap_quake := GameData.has_glyph("leap_quake")
	var leap_r := GameData.LEAP_RADIUS * (1.18 if leap_quake else 1.0)
	var jump_dist := warrior.leap_start.distance_to(warrior.leap_dest)
	var meteor := warrior.has_anima("meteor_drop")
	var dist_bonus := (clampf(jump_dist / GameData.LEAP_MAX_RANGE, 0.0, 1.0) * 1.2) if meteor else 0.0
	var dmg := warrior.atk * GameData.LEAP_DMG_MULT * (1.0 + dist_bonus)

	SfxManager.play("leap_land", 0.05, 2.5)
	_trigger_hitstop(0.050)
	_add_shake(14.5)
	_add_cam_punch(Vector2(0.0, 14.0), 0.042)
	_add_decal(VfxItem.make_crater(warrior.pos, leap_r * 1.1))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, leap_r * 1.22, Color(1.0, 0.56, 0.20), 0.38, 10.0))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 10.0, leap_r * 0.78, Color(1.0, 0.90, 0.45), 0.26, 6.0))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, leap_r * 1.25, Color(1.0, 0.66, 0.22), 0.26))
	vfx_items.append(VfxItem.make_hit_star(warrior.pos, 86.0, Color(1.0, 0.88, 0.45), 0.22))
	_spawn_sparks(warrior.pos, 20, Color(1.0, 0.65, 0.25))
	# 飞溅碎石块 + 环状尘浪
	for i in range(10):
		var ang := float(i) * (TAU / 10.0) + randf_range(-0.2, 0.2)
		var spd := randf_range(95.0, 210.0)
		vfx_items.append(VfxItem.make_debris(warrior.pos, Vector2(cos(ang), sin(ang)) * spd, Color(0.46, 0.42, 0.44), randf_range(4.0, 7.0), randf_range(0.42, 0.62)))
	for i in range(8):
		var ang := float(i) * (TAU / 8.0)
		vfx_items.append(VfxItem.make_smoke(warrior.pos + Vector2(cos(ang), sin(ang)) * 18.0, Vector2(cos(ang), sin(ang)) * 120.0, 16.0, 42.0, Color(0.60, 0.50, 0.42, 0.36), 0.42))
	_break_destructibles_in_radius(warrior.pos, leap_r * 1.1)

	var hits := 0
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d <= leap_r + e.radius:
			hits += 1
			if leap_quake and e.archetype != EnemyEntity.Archetype.BOSS:
				e.stun_timer = maxf(e.stun_timer, 1.5)
			_deal_warrior_damage(e, dmg, meteor, true, false, false, false, true)
			if e.archetype == EnemyEntity.Archetype.MELEE or e.archetype == EnemyEntity.Archetype.CASTER or e.archetype == EnemyEntity.Archetype.PRIEST or e.archetype == EnemyEntity.Archetype.BOMBER:
				_apply_micro_knockback(e, warrior.pos, 34.0)
	if hits > 0:
		_record_career_feat("leap_hits", hits)

	# 先引爆场上已有的熔岩线（心能【灼热路径】或 5★ 裂地者战锤），再劈出新熔岩裂隙
	if warrior.has_anima("searing_path") or (warrior.weapon_id == "earthshaker" and GameData.get_legendary_stars("earthshaker") >= 5):
		for h in hazards:
			if h.kind == HazardEntity.Kind.LAVA_LINE and not h.triggered:
				var closest := Geometry2D.get_closest_point_to_segment(warrior.pos, h.pos, h.end_pos)
				if warrior.pos.distance_to(closest) <= leap_r + 24.0:
					h.triggered = true
					h.life = 0.0
					_detonate_lava_line(h)

	if warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if GameData.has_glyph("leap_wind") and warrior.leap_wind_icd <= 0.0:
		warrior.leap_wind_icd = 12.0
		warrior.forced_mortal_strike = true
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -74), "乘风破阵: 免费斩杀+重劈!", Color(1.0, 0.42, 0.34), 19, 1.0, 1.35)

	# v0.6 血戮处决 5 件套：大跳命中重置 1 层冲锋 + 3s 免费斩杀(10s冷却)
	if hits > 0 and GameData.has_set_bonus("executioner_set", 5) and warrior.exec_set5_icd <= 0.0:
		warrior.exec_set5_icd = 10.0
		var max_chg := warrior.get_max_charge_charges()
		warrior.charge_charges = mini(max_chg, warrior.charge_charges + 1)
		if warrior.charge_charges >= max_chg:
			warrior.charge_cd = 0.0
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -90), "血戮处决(5): +1冲锋 · 免费斩杀!", Color(1.0, 0.34, 0.44), 19, 1.05, 1.38)

	if warrior.has_anima("unstoppable") and hits >= 3:
		warrior.reset_charge()
		_spawn_floating_text(warrior.pos + Vector2(0, -56), "势不可挡! 冲锋重置", Color(1.0, 0.78, 0.24), 20, 1.05, 1.35)

	if warrior.has_anima("titan_landing"):
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.20)
		warrior.shield_timer = 4.0
		_spawn_floating_text(warrior.pos + Vector2(0, -34), "+泰坦护盾", Color(0.45, 0.85, 1.0), 17, 0.85, 1.2)

	if warrior.has_anima("triple_quake"):
		hazards.append(HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.25, 0.6, warrior.atk * 1.35))
		hazards.append(HazardEntity.make_delayed_quake(warrior.pos, leap_r * 1.55, 1.2, warrior.atk * 1.65))

func _detonate_lava_line(h: HazardEntity) -> void:
	_add_shake(14.0)
	_flash_screen(Color(1.0, 0.42, 0.14), 0.24)
	_spawn_floating_text(warrior.pos + Vector2(0, -64), "熔岩引爆!", Color(1.0, 0.45, 0.15), 24, 1.0, 1.5)
	for i in range(4):
		var p := h.pos.lerp(h.end_pos, float(i) / 3.0)
		vfx_items.append(VfxItem.make_shockwave(p, 16.0, 105.0, Color(1.0, 0.35, 0.12), 0.34, 8.0))
		_spawn_sparks(p, 8, Color(1.0, 0.52, 0.18))
	for e in _get_alive_enemies():
		var closest := Geometry2D.get_closest_point_to_segment(e.pos, h.pos, h.end_pos)
		if e.pos.distance_to(closest) <= 95.0 + e.radius:
			_deal_warrior_damage(e, warrior.atk * 2.4, true, true)

# ======================== 技能 4：法术反射（盾反） ========================

func _get_reflect_dmg_mult() -> float:
	return 1.0 + warrior.get_gear_bonus("reflect_dmg") + (0.35 if GameData.has_set_bonus("bulwark_set", 3) else 0.0)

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
	warrior.reflect_timer = GameData.REFLECT_DURATION
	warrior.reflect_elapsed = 0.0
	warrior.reflect_used_spell = false
	warrior.reflect_perfect_icd = 0.0
	SfxManager.play("reflect_up", 0.05)
	_spawn_floating_text(warrior.pos + Vector2(0, -34), "法术反射!", Color(0.45, 0.85, 1.0), 18, 0.75, 1.25)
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
	_trigger_hitstop(0.058)
	_add_shake(12.0)
	_add_cam_punch(Vector2.ZERO, 0.045)
	_flash_screen(Color(0.42, 0.92, 1.0), 0.28)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 18.0, 145.0, Color(0.45, 0.96, 1.0), 0.36, 9.0))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 10.0, 92.0, Color(1.0, 0.92, 0.55), 0.24, 5.5))
	vfx_items.append(VfxItem.make_light_burst(warrior.pos, 128.0, Color(0.48, 0.96, 1.0), 0.26))
	vfx_items.append(VfxItem.make_hit_star(warrior.pos, 78.0, Color(0.75, 0.98, 1.0), 0.22))
	_spawn_sparks(warrior.pos, 16, Color(0.50, 0.95, 1.0))
	_spawn_floating_text(warrior.pos + Vector2(0, -56), "★ 完美盾反! +20怒", Color(0.45, 0.94, 1.0), 24, 1.1, 1.60, true)
	var sm_rank := GameData.get_talent_rank("spell_mastery")
	if sm_rank > 0:
		var healed := warrior.heal(warrior.max_hp * float(sm_rank) * 0.08)
		if healed > 1.0:
			_spawn_floating_text(warrior.pos + Vector2(22, -26), "+%d" % int(round(healed)), Color(0.35, 0.96, 0.56), 16, 0.8, 1.2)
	_apply_bulwark_trinket_proc()
	var ref_mult := _get_reflect_dmg_mult()
	if GameData.has_glyph("reflect_shock"):
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 155.0, Color(0.42, 0.94, 1.0), 0.36, 9.0))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 155.0 + e.radius:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				_deal_warrior_damage(e, warrior.atk * 1.8 * ref_mult, false, true, false, false, false, true)
	if GameData.has_glyph("reflect_bastion"):
		warrior.reflect_cd = maxf(0.0, warrior.reflect_cd - 2.5)
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.12)
		warrior.shield_timer = maxf(warrior.shield_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -78), "不屈壁垒: 盾反-2.5s + 护盾", Color(0.42, 0.90, 1.0), 17, 0.9, 1.25)
	if GameData.has_set_bonus("bulwark_set", 5):
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 175.0, Color(0.24, 0.96, 0.78), 0.40, 9.0))
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 170.0 + e.radius:
				e.break_guard(2.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -82), "不朽壁垒(5): 群体破防!", Color(0.24, 0.96, 0.78), 18, 0.95, 1.30)
	if GameData.has_set_bonus("bulwark_set", 7):
		_gain_rage(50.0)
		warrior.reflect_cd *= 0.5
		_spawn_floating_text(warrior.pos + Vector2(0, -104), "★ 不朽壁垒(7): +50怒 · 盾反减半CD!", Color(0.24, 0.98, 0.80), 19, 1.05, 1.38)
	if warrior.has_anima("turn_the_tables"):
		warrior.free_execute_timer = maxf(warrior.free_execute_timer, 3.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -96), "反客为主: 无视血线斩杀!", Color(1.0, 0.28, 0.38), 19, 1.05, 1.32)

func _stagger_enemy(e: EnemyEntity, duration: float = 2.5, reason: String = "破防!") -> void:
	if e == null or not e.is_alive():
		return
	e.break_guard(duration)
	SfxManager.play("guard_break", 0.04, 2.0)
	_add_shake(10.0)
	vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, e.radius * 3.8, Color(0.48, 0.96, 1.0), 0.36, 8.5))
	vfx_items.append(VfxItem.make_hit_star(e.pos, 76.0, Color(0.78, 0.98, 1.0), 0.22))
	_spawn_sparks(e.pos, 16, Color(0.52, 0.96, 1.0))
	_spawn_floating_text(e.pos + Vector2(0, -48), "★ %s 易伤+40%%" % reason, Color(0.48, 0.98, 1.0), 21, 1.1, 1.48, true)

func _apply_bulwark_trinket_proc() -> void:
	if warrior.trinket_id != "bulwark_azzinoth":
		return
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
	if healed > 1.0:
		_spawn_floating_text(warrior.pos + Vector2(0, -32), "蛋盾壁垒 +%d" % int(round(healed)), Color(0.35, 0.96, 0.64), 17, 0.9, 1.25)

# ======================== 触发第 5 键：连环斩杀（Execute） ========================

func find_execute_target() -> EnemyEntity:
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return null
	var threshold := warrior.get_execute_threshold()
	var free_any := warrior.free_execute_timer > 0.0
	var best: EnemyEntity = null
	var best_score := -INF
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.EXECUTE_RANGE:
			continue
		var exec_ready := e.is_executable(threshold) or (e.archetype == EnemyEntity.Archetype.BOMBER and e.is_bomb_fusing)
		if not free_any and not exec_ready:
			continue
		# 优先斩杀引爆中的自爆尸拆弹，其次残血连斩，再优先 Boss/祭司/精英
		var score := -d
		if e.archetype == EnemyEntity.Archetype.BOMBER and e.is_bomb_fusing:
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
	return find_execute_target() != null

func try_execute(allow_buffer: bool = true) -> bool:
	var target := find_execute_target()
	if target == null:
		return false
	if warrior.state == WarriorEntity.State.LEAPING:
		if allow_buffer:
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
	var stack_bonus := float(warrior.execute_chain_stacks) * 0.30 if warrior.has_anima("bloodlust_chain") else 0.0
	var exec_gear_mult := 1.0 + warrior.get_gear_bonus("exec_dmg")
	var dmg := warrior.atk * GameData.EXECUTE_DMG_MULT * arms_exec_mult * (1.0 + stack_bonus) * exec_gear_mult

	stat_executes += 1
	SfxManager.play("execute", 0.04, 3.5)
	_trigger_hitstop(0.064)
	_add_shake(15.0)
	_add_cam_punch(dir * 16.0, 0.055)
	execute_vignette = 0.92
	_flash_screen(Color(1.0, 0.14, 0.24), 0.24)
	vfx_items.append(VfxItem.make_afterimage(origin, warrior.get_current_radius(), Color(1.0, 0.18, 0.28), 0.30, dir.angle()))
	vfx_items.append(VfxItem.make_execute_slash(origin, target.pos))
	# 处决目标身上交叉「×」字猩红绝命斩光
	var x_span := 46.0
	vfx_items.append(VfxItem.make_execute_slash(target.pos + Vector2(-x_span, -x_span), target.pos + Vector2(x_span, x_span), Color(1.0, 0.16, 0.26)))
	vfx_items.append(VfxItem.make_execute_slash(target.pos + Vector2(x_span, -x_span), target.pos + Vector2(-x_span, x_span), Color(1.0, 0.72, 0.28)))
	vfx_items.append(VfxItem.make_light_burst(target.pos, 128.0, Color(1.0, 0.20, 0.30), 0.28))
	vfx_items.append(VfxItem.make_hit_star(target.pos, 92.0, Color(1.0, 0.85, 0.65), 0.24))
	vfx_items.append(VfxItem.make_shockwave(target.pos, 14.0, 125.0, Color(1.0, 0.18, 0.28), 0.34, 8.0))
	_add_decal(VfxItem.make_blood_decal(target.pos, 38.0))
	_spawn_sparks(target.pos, 22, Color(1.0, 0.24, 0.32))

	var res := _deal_warrior_damage(target, dmg, true, true, true, false, false, true)
	_gain_rage(GameData.EXECUTE_RAGE_GAIN)

	if res["killed"]:
		target.is_bomb_fusing = false
		target.is_telegraphing = false
		_record_career_feat("total_executes", 1)
		if was_fusing_bomber:
			_record_career_feat("tactical_counters", 1)
		warrior.execute_chain_window = GameData.EXECUTE_CHAIN_WINDOW
		if warrior.has_anima("bloodlust_chain"):
			warrior.execute_chain_stacks = mini(5, warrior.execute_chain_stacks + 1)
		if warrior.trinket_id == "grim_toll":
			var gt_cdr := 3.0 if GameData.get_legendary_stars("grim_toll") >= 3 else 2.0
			warrior.reduce_all_cooldowns(gt_cdr)
			_spawn_floating_text(warrior.pos + Vector2(0, -78), "死亡之钟: 全CD -%ds!" % int(gt_cdr), Color(1.0, 0.34, 0.44), 18, 0.9, 1.35)
		if GameData.has_set_bonus("executioner_set", 7):
			vfx_items.append(VfxItem.make_shockwave(target.pos, 20.0, 170.0, Color(1.0, 0.20, 0.32), 0.40, 10.0))
			vfx_items.append(VfxItem.make_light_burst(target.pos, 140.0, Color(1.0, 0.22, 0.32), 0.30))
			_spawn_sparks(target.pos, 18, Color(1.0, 0.26, 0.36))
			warrior.reduce_all_cooldowns(2.0)
			for other in _get_alive_enemies():
				if other.id != target.id and target.pos.distance_to(other.pos) <= 165.0 + other.radius:
					_deal_warrior_damage(other, warrior.atk * 2.2, true, true, false, false, false, true)
			_spawn_floating_text(warrior.pos + Vector2(0, -98), "★ 血戮血爆! 全CD-2s!", Color(1.0, 0.28, 0.40), 20, 1.05, 1.45, true)
		var kill_lbl := "★ 处决拆弹! +15怒" if was_fusing_bomber else "★ 连环斩杀! +15怒"
		_spawn_floating_text(warrior.pos + Vector2(0, -56), kill_lbl, Color(1.0, 0.22, 0.30), 23, 0.95, 1.55, true)
	return true

# ======================== 伤害结算 / 死亡 / 怒气 ========================

func _deal_warrior_damage(target: EnemyEntity, base_dmg: float, force_crit: bool, heavy_hit: bool, is_execute: bool = false, suppress_shadowmourne: bool = false, is_rapid_tick: bool = false, ignore_shield: bool = false) -> Dictionary:
	var blocked := (not ignore_shield) and (not is_execute) and target.is_frontal_blocked(warrior.pos)
	var is_crit := (not blocked) and (force_crit or (randf() < warrior.get_crit_chance()))
	var raw := base_dmg * (0.30 if blocked else (warrior.get_crit_mult() if is_crit else 1.0))
	var final_dmg := target.apply_damage(raw)

	var style_gain := 14.0 if is_execute else (1.0 if blocked else (5.5 if is_crit else 2.8))
	add_combo_hit(1, style_gain)

	# 铁棘领主二阶段荆棘反甲：贴身普攻/大风车高频打击会触发轻微荆棘反伤警示，提醒等破防再倾泻大风车
	if target.thorns_timer > 0.0 and not is_execute and not ignore_shield and _thorns_recoil_cd <= 0.0:
		_thorns_recoil_cd = 0.45
		if not warrior.is_reflecting() and not warrior.is_airborne_invulnerable():
			var recoil := warrior.apply_damage(18.0 * (1.0 + float(key_level - 1) * 0.12))
			if recoil > 1.0:
				_spawn_floating_text(warrior.pos + Vector2(-24, -26), "荆棘 -%d" % int(round(recoil)), Color(1.0, 0.42, 0.22), 14, 0.6, 1.1)

	# 每次命中均产生锋利十字星芒与定向溅射火花
	var hit_col := Color(0.55, 0.85, 1.0) if blocked else (Color(1.0, 0.24, 0.32) if is_execute else (Color(1.0, 0.86, 0.28) if is_crit else Color(1.0, 0.94, 0.82)))
	var star_sz := 64.0 if is_execute else (46.0 if is_crit else (34.0 if heavy_hit else 24.0))
	vfx_items.append(VfxItem.make_hit_star(target.pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)), star_sz, hit_col, 0.16 if is_crit else 0.12))
	_spawn_directional_sparks(target.pos, (target.pos - warrior.pos).normalized(), 8 if is_crit else 4, hit_col)

	var txt := str(int(round(final_dmg)))
	if blocked:
		if _shield_block_sfx_cd <= 0.0:
			_shield_block_sfx_cd = 0.22
			SfxManager.play("shield_block", 0.06, -1.0)
		_spawn_floating_text(target.pos + Vector2(0, -18), "格挡 " + txt, Color(0.58, 0.86, 1.0), 14, 0.58, 1.08, false)
	elif is_execute:
		_spawn_floating_text(target.pos + Vector2(0, -24), "★ 斩杀 " + txt + "!", Color(1.0, 0.18, 0.28), 28, 1.08, 1.65, true)
	elif is_rapid_tick:
		# 大风车高频多段跳字沿外环放射分散，降噪非暴击白字，保留战士与 Boss 主体清晰轮廓
		var out_dir := (target.pos - warrior.pos).normalized()
		if out_dir.length_squared() < 0.01:
			out_dir = Vector2(cos(randf() * TAU), sin(randf() * TAU))
		var ring_off := out_dir * randf_range(26.0, 48.0) + Vector2(randf_range(-18.0, 18.0), randf_range(-24.0, -8.0))
		if is_crit:
			_spawn_floating_text(target.pos + ring_off, "★ " + txt + "!", Color(1.0, 0.86, 0.22), 19, 0.76, 1.35, true)
		else:
			_spawn_floating_text(target.pos + ring_off, txt, Color(0.92, 0.91, 0.88, 0.72), 13, 0.50, 1.08, false)
	elif is_crit:
		_spawn_floating_text(target.pos + Vector2(0, -20), "★ " + txt + "!", Color(1.0, 0.86, 0.18), 24 if heavy_hit else 21, 0.96, 1.52, true)
	else:
		_spawn_floating_text(target.pos + Vector2(0, -14), txt, Color(0.96, 0.95, 0.92), 16, 0.72, 1.18, false)

	if is_crit and not suppress_shadowmourne:
		_add_shadowmourne_stack()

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
	var e_col := e.get_body_color()
	_spawn_sparks(e.pos, 18, e_col.lightened(0.25))
	vfx_items.append(VfxItem.make_shockwave(e.pos, 10.0, e.radius * 2.4, e_col.lightened(0.2), 0.30, 5.0))
	vfx_items.append(VfxItem.make_light_burst(e.pos, e.radius * 3.0, e_col.lightened(0.35), 0.22))
	vfx_items.append(VfxItem.make_smoke(e.pos, Vector2(0, -35), e.radius * 0.6, e.radius * 1.9, Color(e_col.r, e_col.g, e_col.b, 0.42), 0.48))
	if e.archetype == EnemyEntity.Archetype.ELITE or e.archetype == EnemyEntity.Archetype.BOSS:
		vfx_items.append(VfxItem.make_hit_star(e.pos, e.radius * 3.4, Color(1.0, 0.86, 0.34), 0.24))
		vfx_items.append(VfxItem.make_shockwave(e.pos, 18.0, e.radius * 3.8, Color(1.0, 0.72, 0.22), 0.42, 8.0))
		_trigger_hitstop(0.075 if e.archetype == EnemyEntity.Archetype.BOSS else 0.032)
		_add_shake(14.0 if e.archetype == EnemyEntity.Archetype.BOSS else 7.5)
	# 飞溅护甲/碎骨片
	for i in range(6 if e.archetype == EnemyEntity.Archetype.BOSS else 4):
		var ang := randf() * TAU
		vfx_items.append(VfxItem.make_debris(e.pos, Vector2(cos(ang), sin(ang)) * randf_range(75.0, 175.0), e_col.darkened(0.2), randf_range(3.5, 6.0), randf_range(0.38, 0.56)))
	# 地面持久渐隐战斗痕迹贴花
	if e.archetype == EnemyEntity.Archetype.CASTER or e.boss_variant == "flame_weaver":
		_add_decal(VfxItem.make_scorch_decal(e.pos, e.radius * 1.6))
	else:
		_add_decal(VfxItem.make_blood_decal(e.pos, e.radius * 1.45))

	_gain_rage(5.0)
	if not suppress_shadowmourne:
		_add_shadowmourne_stack()

	if warrior.victory_rush_icd <= 0.0 and warrior.hp < warrior.max_hp:
		warrior.victory_rush_icd = warrior.get_victory_rush_icd()
		var healed := warrior.heal(warrior.max_hp * warrior.get_victory_rush_heal_pct())
		if healed > 1.0:
			SfxManager.play("heal", 0.06, -1.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -26), "乘胜追击 +%d" % int(round(healed)), Color(0.32, 0.95, 0.46), 18, 0.9, 1.3)

	# v0.6 金币掉落 & 散件装备低概率掉落（小怪 3% / 精英 18%；首领结算保底掉落）
	if e.archetype == EnemyEntity.Archetype.BOSS:
		var boss_gold_part := float(70 + key_level * 25) / 3.0
		for _gi in range(3):
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, boss_gold_part))
	elif e.archetype == EnemyEntity.Archetype.ELITE:
		var elite_gold_part := float(22 + key_level * 8) / 2.0
		for _gi in range(2):
			loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, elite_gold_part))
	else:
		loot_orbs.append(LootOrb.new(LootOrb.Kind.GOLD, e.pos, float(6 + key_level * 3)))

	if e.archetype != EnemyEntity.Archetype.BOSS:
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

	if has_affix("sanguine") and e.archetype != EnemyEntity.Archetype.BOSS:
		hazards.append(HazardEntity.make_blood_pool(e.pos, 42.0 * (1.0 + float(key_level - 1) * 0.12)))
	if has_affix("bolstering") and e.archetype != EnemyEntity.Archetype.BOSS:
		for ally in _get_alive_enemies():
			if ally.id != e.id and ally.archetype != EnemyEntity.Archetype.BOSS and e.pos.distance_to(ally.pos) <= 175.0:
				ally.apply_bolster()
				_spawn_floating_text(ally.pos + Vector2(0, -26), "激励!", Color(1.0, 0.68, 0.22), 14, 0.7, 1.2)

func _gain_rage(amount: float) -> void:
	var rank_bonus := 1.16 if style_score >= 92.0 else (1.08 if style_score >= 75.0 else 1.0)
	warrior.add_rage(amount * rank_bonus, phase == RunPhase.FIGHTING)

# ======================== 敌人 AI & 预警 ========================

func _update_enemies(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	for e in alive_enemies:
		e.tick_visuals(dt, room_center_y)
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
		if dist > 0.001:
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
				a.pos -= push
				b.pos += push
		# 战士与敌人（尤其是 Boss）保持柔和体积分离，避免双方完全叠成一团看不清轮廓
		if warrior.state != WarriorEntity.State.LEAPING and warrior.state != WarriorEntity.State.CHARGING and warrior.state != WarriorEntity.State.DEAD:
			var wdiff := a.pos - warrior.pos
			var wmin := a.radius + warrior.get_current_radius() + 4.0
			var wd := wdiff.length()
			if wd > 0.01 and wd < wmin:
				var overlap := wmin - wd
				var dir_sep := wdiff.normalized()
				var enemy_share := 0.28 if a.archetype == EnemyEntity.Archetype.BOSS else 0.72
				a.pos += dir_sep * overlap * enemy_share
				warrior.pos -= dir_sep * overlap * (1.0 - enemy_share)
				warrior.pos.x = clampf(warrior.pos.x, -GameData.ARENA_HALF_WIDTH + warrior.get_current_radius(), GameData.ARENA_HALF_WIDTH - warrior.get_current_radius())
				warrior.pos.y = clampf(warrior.pos.y, room_center_y - 250.0, room_center_y + 250.0)
				_clamp_enemy_pos(a)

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
		e.special_cd = (2.85 if e.boss_phase2 else 3.25) if e.boss_variant == "flame_weaver" else (3.15 if e.boss_phase2 else 3.55)
		match e.boss_variant:
			"flame_weaver":
				match step:
					0:
						# 二阶段先闪现到房间对角再放五连炎爆扇（不可打断 → 精准盾反全反弹爆杀！）
						if e.boss_phase2:
							var blink_x := -135.0 if warrior.pos.x >= 0.0 else 135.0
							var blink_y := room_center_y - 165.0 if warrior.pos.y > room_center_y - 40.0 else room_center_y + 125.0
							vfx_items.append(VfxItem.make_shockwave(e.pos, 14.0, 72.0, Color(1.0, 0.54, 0.16), 0.28, 6.0))
							e.pos = Vector2(blink_x, blink_y)
							vfx_items.append(VfxItem.make_light_burst(e.pos, 96.0, Color(1.0, 0.65, 0.20), 0.26))
							_spawn_floating_text(e.pos + Vector2(0, -44), "烈焰闪现!", Color(1.0, 0.64, 0.20), 19, 0.85, 1.25)
						e.start_cast("flame_volley", "五连炎爆扇" if e.boss_phase2 else "三连炎爆术", 1.45, false)
						return
					1:
						e.start_cast("flame_meteors", "烈焰流星雨", 1.25, false)
						return
					2:
						e.start_cast("flame_shield", "奥术护盾", 1.80, true)
						return
					3:
						e.start_telegraph(e.pos, 148.0, 1.35, 2.5)
						return
			"patchwerk":
				match step:
					0:
						# 不可打断憎恨重劈（二阶段升级二连劈！精准盾反直接破防 2.5s +40% 易伤）
						if dist <= 135.0:
							e.boss_followup_cleaves = 1 if e.boss_phase2 else 0
							e.start_melee_windup(e.atk * 2.15, 0.90, true)
							_spawn_floating_text(e.pos + Vector2(0, -46), "憎恨重劈!", Color(0.55, 0.98, 1.0), 20, 0.9, 1.3)
						else:
							e.start_telegraph(warrior.pos, 138.0, 1.35, 2.7)
						return
					1:
						e.start_cast("poison_spit", "剧毒喷吐", 1.40, false)
						return
					2:
						e.start_cast("meat_hook", "血肉钩锁", 1.65, true)
						return
					3:
						e.start_cast("ghoul_wave", "自爆食尸鬼潮" if e.boss_phase2 else "食尸鬼狂潮", 1.55, true)
						return
			_:
				match step:
					0:
						e.start_cast("boss_fireball", "双发暗影核弹" if e.boss_phase2 else "暗影核弹", 1.48, false)
						return
					1:
						if e.boss_phase2:
							e.thorns_timer = 2.6
							_spawn_floating_text(e.pos + Vector2(0, -52), "★ 铁棘反甲! 等破防爆发!", Color(1.0, 0.42, 0.22), 19, 1.05, 1.35)
						e.start_telegraph(warrior.pos, 128.0, 1.40, 2.55)
						return
					2:
						if e.hp_ratio() < 0.85:
							e.start_cast("boss_heal", "黑暗愈合", 2.0, true)
						else:
							e.start_cast("boss_fireball", "暗影核弹", 1.45, false)
						return
					3:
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
			var offsets: Array[float] = [-0.18, 0.18] if e.boss_phase2 else [0.0]
			for off in offsets:
				var dir := Vector2(cos(base_ang + off), sin(base_ang + off))
				var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 295.0, e.atk * 2.1, 16.0, Color(0.76, 0.28, 1.0))
				p.source_enemy = e
				p.staggers_on_reflect = true
				projectiles.append(p)
		"boss_heal":
			var amt := e.max_hp * 0.12
			e.hp = minf(e.max_hp, e.hp + amt)
			_spawn_floating_text(e.pos + Vector2(0, -34), "+%d 愈合" % int(round(amt)), Color(0.35, 0.95, 0.50), 20, 1.0, 1.3)
		"boss_summon":
			_spawn_floating_text(e.pos + Vector2(0, -38), "召唤铁卫!", Color(0.95, 0.45, 0.85), 20, 1.0, 1.3)
			var sh := EnemyEntity.create(EnemyEntity.Archetype.SHIELD_BEARER, e.pos + Vector2(0.0, 78.0), key_level)
			sh.max_hp *= 0.72
			sh.hp = sh.max_hp
			enemies.append(sh)
			for side_x: float in [-88.0, 88.0]:
				var add := EnemyEntity.create(EnemyEntity.Archetype.MELEE, e.pos + Vector2(side_x, 58.0), key_level)
				add.max_hp *= 0.65
				add.hp = add.max_hp
				enemies.append(add)
		"flame_volley":
			var base_ang := (warrior.pos - e.pos).angle()
			var offsets: Array[float] = [-0.42, -0.21, 0.0, 0.21, 0.42] if e.boss_phase2 else [-0.26, 0.0, 0.26]
			for offset in offsets:
				var dir := Vector2(cos(base_ang + offset), sin(base_ang + offset))
				var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 310.0, e.atk * 1.65, 13.0, Color(1.0, 0.46, 0.12))
				p.source_enemy = e
				p.staggers_on_reflect = true
				projectiles.append(p)
		"flame_meteors":
			_spawn_floating_text(e.pos + Vector2(0, -38), "烈焰流星雨!", Color(1.0, 0.56, 0.18), 20, 1.0, 1.3)
			hazards.append(HazardEntity.make_volcano_plume(warrior.pos, 78.0, 1.15, e.atk * 2.1))
			var extra_plumes := 2 if e.boss_phase2 else 1
			for pi in range(extra_plumes):
				var alt := warrior.pos + Vector2(randf_range(-105.0, 105.0), randf_range(-85.0, 85.0))
				alt.x = clampf(alt.x, -GameData.ARENA_HALF_WIDTH + 40.0, GameData.ARENA_HALF_WIDTH - 40.0)
				alt.y = clampf(alt.y, room_center_y - 210.0, room_center_y + 210.0)
				hazards.append(HazardEntity.make_volcano_plume(alt, 82.0, 1.40 + float(pi) * 0.25, e.atk * 2.1))
		"flame_shield":
			var amt := e.max_hp * 0.10
			e.hp = minf(e.max_hp, e.hp + amt)
			e.boss_haste_timer = 3.5
			_spawn_floating_text(e.pos + Vector2(0, -36), "奥术护盾 +%d" % int(round(amt)), Color(1.0, 0.78, 0.28), 19, 1.0, 1.3)
		"poison_spit":
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 290.0, e.atk * 1.85, 15.0, Color(0.32, 0.92, 0.30))
			p.source_enemy = e
			p.staggers_on_reflect = true
			projectiles.append(p)
			hazards.append(HazardEntity.make_blood_pool(warrior.pos, e.atk * 0.52))
		"meat_hook":
			var pull_dir := (warrior.pos - e.pos).normalized()
			if pull_dir.length_squared() < 0.01:
				pull_dir = Vector2.DOWN
			vfx_items.append(VfxItem.make_execute_slash(e.pos, warrior.pos, Color(0.45, 0.95, 0.35)))
			if not warrior.is_cc_immune():
				warrior.pos = e.pos + pull_dir * (e.radius + warrior.radius + 14.0)
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "血肉钩锁!", Color(0.45, 0.95, 0.38), 20, 0.9, 1.35)
			else:
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "霸体免疫钩锁!", Color(1.0, 0.85, 0.30), 18, 0.85, 1.25)
			e.start_telegraph(e.pos, 108.0, 0.95, 2.2)
		"ghoul_wave":
			_spawn_floating_text(e.pos + Vector2(0, -38), "自爆食尸鬼潮!" if e.boss_phase2 else "食尸鬼狂潮!", Color(0.40, 0.95, 0.36), 20, 1.0, 1.3)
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

func _complete_enemy_telegraph(e: EnemyEntity) -> void:
	var was_bomb := e.is_bomb_fusing
	e.is_bomb_fusing = false
	vfx_items.append(VfxItem.make_shockwave(e.telegraph_pos, 18.0, e.telegraph_radius, Color(1.0, 0.48, 0.14) if was_bomb else Color(0.98, 0.22, 0.22), 0.36, 9.0))
	_add_shake(12.0 if was_bomb else 10.0)
	SfxManager.play("leap_land", 0.10, -1.0)

	var parried_bomb := false
	if warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + warrior.get_current_radius():
		if warrior.is_airborne_invulnerable():
			_spawn_floating_text(warrior.pos + Vector2(0, -45), "大跳闪避!", Color(0.55, 0.95, 1.0), 19, 0.85, 1.3)
		elif warrior.is_perfect_reflect():
			_trigger_perfect_reflect_bonus(true)
			var ref_mult := _get_reflect_dmg_mult()
			if was_bomb:
				parried_bomb = true
				vfx_items.append(VfxItem.make_shockwave(e.telegraph_pos, 24.0, 155.0, Color(0.48, 0.98, 1.0), 0.40, 10.0))
				_spawn_floating_text(warrior.pos + Vector2(0, -76), "★ 弹反引爆清场!", Color(0.48, 0.98, 1.0), 22, 1.1, 1.5, true)
				for other in _get_alive_enemies():
					if other.id != e.id and other.pos.distance_to(e.telegraph_pos) <= 155.0 + other.radius:
						_deal_warrior_damage(other, warrior.atk * 2.6 * ref_mult, true, true, false, false, false, true)
			else:
				_deal_warrior_damage(e, e.atk * e.telegraph_dmg_mult * 1.4 * ref_mult, true, true, false, false, false, true)
		else:
			var taken := warrior.apply_damage(e.atk * e.telegraph_dmg_mult)
			if taken > 0.0:
				SfxManager.play("hurt", 0.08)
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
	if warrior.is_airborne_invulnerable():
		return
	var perfect := warrior.is_perfect_reflect()
	var ref_mult := _get_reflect_dmg_mult()
	if perfect:
		_trigger_perfect_reflect_bonus(is_heavy or e.archetype == EnemyEntity.Archetype.BOSS or e.archetype == EnemyEntity.Archetype.ELITE)
		_deal_warrior_damage(e, raw_dmg * GameData.REFLECT_PERFECT_MULT * ref_mult, true, true, false, false, false, true)
		if is_heavy and e.is_alive():
			_stagger_enemy(e, 2.5, "弹反破防!")
	else:
		var taken := warrior.apply_damage(raw_dmg)
		if taken > 0.0:
			SfxManager.play("hurt", 0.10, -2.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -20), ("重劈 -%d" % int(round(taken))) if is_heavy else ("-%d" % int(round(taken))), Color(1.0, 0.35, 0.32), 20 if is_heavy else 16, 0.75, 1.25 if is_heavy else 1.15)

	if warrior.is_reflecting() and warrior.has_anima("revenge_bash"):
		var ang := (e.pos - warrior.pos).angle()
		vfx_items.append(VfxItem.make_slash(warrior.pos, ang, 82.0, 1.7, Color(0.45, 0.88, 1.0), 0.20, 10.0))
		SfxManager.play("cleave", 0.08, -1.0)
		for other in _get_alive_enemies():
			if warrior.pos.distance_to(other.pos) <= 84.0 + other.radius:
				_deal_warrior_damage(other, warrior.atk * 1.25 * ref_mult, false, true, false, false, false, true)
				_apply_micro_knockback(other, warrior.pos, 18.0)

func _clamp_enemy_pos(e: EnemyEntity) -> void:
	e.pos.x = clampf(e.pos.x, -GameData.ARENA_HALF_WIDTH + e.radius, GameData.ARENA_HALF_WIDTH - e.radius)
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
					p.life = 2.5
					p.damage *= (GameData.REFLECT_PERFECT_MULT if perfect else 1.8) * _get_reflect_dmg_mult()
					p.color = Color(0.42, 0.94, 1.0)
					if p.source_enemy != null and p.source_enemy.is_alive():
						p.vel = (p.source_enemy.pos - p.pos).normalized() * 580.0
					else:
						p.vel = -p.vel.normalized() * 580.0
					if perfect:
						_trigger_perfect_reflect_bonus(true)
					else:
						SfxManager.play("reflect_perfect", 0.06, 0.0)
						_spawn_floating_text(warrior.pos + Vector2(0, -40), "法术反射!", Color(0.45, 0.90, 1.0), 20, 0.9, 1.35)
						_apply_bulwark_trinket_proc()
				else:
					var taken := warrior.apply_damage(p.damage)
					if taken > 0.0:
						SfxManager.play("hurt", 0.08)
						_spawn_floating_text(warrior.pos + Vector2(0, -24), "-%d" % int(round(taken)), Color(1.0, 0.28, 0.25), 19, 0.8, 1.25)
					_spawn_sparks(p.pos, 8, p.color)
					consumed = true
		else:
			for e in _get_alive_enemies():
				if p.hit_enemy_ids.has(e.id):
					continue
				if e.pos.distance_to(p.pos) <= e.radius + p.radius:
					p.hit_enemy_ids.append(e.id)
					_deal_warrior_damage(e, p.damage, p.is_reflected or p.force_crit, p.is_reflected or p.force_crit, false, false, false, true)
					if p.is_reflected and p.staggers_on_reflect and e.is_alive() and (e == p.source_enemy or e.archetype == EnemyEntity.Archetype.BOSS):
						_stagger_enemy(e, 2.5, "弹反破防!")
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
				_add_shake(8.0)
				vfx_items.append(VfxItem.make_shockwave(h.pos, 24.0, h.radius, Color(1.0, 0.55, 0.20), 0.34, 7.0))
				for e in _get_alive_enemies():
					if h.pos.distance_to(e.pos) <= h.radius + e.radius:
						_deal_warrior_damage(e, h.damage, false, true, false, false, false, true)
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
						_spawn_floating_text(warrior.pos + Vector2(0, -45), "大跳躲火山!", Color(0.55, 0.95, 1.0), 18, 0.85, 1.25)
					elif warrior.is_perfect_reflect():
						_trigger_perfect_reflect_bonus(true)
					else:
						var taken := warrior.apply_damage(h.damage)
						if taken > 0.0:
							SfxManager.play("hurt", 0.08)
							_spawn_floating_text(warrior.pos + Vector2(0, -24), "喷发 -%d" % int(round(taken)), Color(1.0, 0.34, 0.16), 20, 0.85, 1.35)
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
					for e in _get_alive_enemies():
						var c := Geometry2D.get_closest_point_to_segment(e.pos, h.pos, h.end_pos)
						if e.pos.distance_to(c) <= h.radius + e.radius:
							_deal_warrior_damage(e, h.damage, false, false)
				HazardEntity.Kind.FIRE_RING:
					for e in _get_alive_enemies():
						if h.pos.distance_to(e.pos) <= h.radius + e.radius:
							_deal_warrior_damage(e, h.damage, false, false)
				HazardEntity.Kind.BLOOD_POOL:
					if not warrior.is_airborne_invulnerable() and warrior.pos.distance_to(h.pos) <= h.radius:
						var taken := warrior.apply_damage(h.damage)
						if taken > 0.0:
							_spawn_floating_text(warrior.pos + Vector2(0, -18), "血池 -%d" % int(round(taken)), Color(0.95, 0.25, 0.35), 15, 0.6, 1.1)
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
			_spawn_floating_text(warrior.pos + Vector2(0, -44), "自动拆解 +%d金" % sg, Color(0.98, 0.84, 0.34), 16, 0.90, 1.20)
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
		var upg_tag := (" ▲+%d" % diff) if (is_upg and diff > 0) else (" ▲升" if is_upg else "")
		if r_rank >= 3:
			SfxManager.play("legendary_drop", 0.04, 1.5)
		else:
			SfxManager.play("orb_pickup", 0.06, 0.5)
		vfx_items.append(VfxItem.make_light_burst(warrior.pos, 76.0 if r_rank >= 3 else 56.0, r_col, 0.28))
		_spawn_floating_text(warrior.pos + Vector2(0, -54), "★ %s·%s 装%d%s" % [str(r_info["name"]), str(item["name"]), ilvl, upg_tag], r_col, 19 if r_rank >= 3 else 17, 1.30, 1.42, r_rank >= 3)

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
					_spawn_floating_text(warrior.pos + Vector2(18, -22), "+%d怒" % int(round(orb.value)), Color(1.0, 0.76, 0.24), 14, 0.65, 1.15)
				LootOrb.Kind.HEAL:
					SfxManager.play("orb_pickup", 0.10, -1.0)
					var h := warrior.heal(orb.value)
					vfx_items.append(VfxItem.make_light_burst(warrior.pos, 48.0, Color(0.32, 0.98, 0.52), 0.18))
					if h > 1.0:
						_spawn_floating_text(warrior.pos + Vector2(-18, -22), "+%d" % int(round(h)), Color(0.35, 0.96, 0.50), 15, 0.65, 1.15)
				LootOrb.Kind.GOLD:
					SfxManager.play("orb_pickup", 0.10, -1.5)
					var g_amt := maxi(1, int(round(orb.value)))
					GameData.add_gold(g_amt)
					run_gold_earned += g_amt
					vfx_items.append(VfxItem.make_light_burst(warrior.pos, 42.0, Color(1.0, 0.86, 0.26), 0.15))
					_spawn_floating_text(warrior.pos + Vector2(randf_range(-16.0, 16.0), -28.0), "+%d金" % g_amt, Color(1.0, 0.88, 0.28), 14, 0.65, 1.12)
				LootOrb.Kind.GEAR:
					_collect_gear_orb(orb.gear_item, true)
	loot_orbs = kept

func _check_room_completion(dt: float) -> void:
	if not _get_alive_enemies().is_empty():
		_wave_spawn_delay = 0.0
		_room_clear_delay = 0.0
		return

	# 1. 同一房间内还有后续增援波次：留 0.55s 击杀与吸球呼吸，再无缝刷出下一波
	if room_wave < room_max_waves:
		if _wave_spawn_delay <= 0.0:
			_wave_spawn_delay = 0.55
			return
		_wave_spawn_delay -= dt
		if _wave_spawn_delay <= 0.0:
			room_wave += 1
			_spawn_room_wave(current_room, room_wave)
		return

	# 2. 本房全部波次清空：留 0.65s 战利品磁吸与收尾喘息，再不暂停直接开门推进
	if _room_clear_delay <= 0.0:
		projectiles.clear()
		cancel_leap_aim()
		_room_clear_delay = 0.65
		return
	_room_clear_delay -= dt
	if _room_clear_delay > 0.0:
		return

	if current_room >= 4:
		phase = RunPhase.VICTORY
		_collect_all_pending_loot_orbs()
		var upgrade := 1
		if run_elapsed <= 150.0:
			upgrade = 3
		elif run_elapsed <= 210.0:
			upgrade = 2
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
	else:
		# v0.10 AB 零打断心流：开门直接奔跑进下房！
		# 第 1 房后 -> 顶部非暂停悬浮【流派心能 3 选 1】；第 2 房后 -> 即时【战场赐福】；第 3 房后 -> 顶部非暂停悬浮【Boss 决战心能】
		var cleared_room := current_room
		current_room += 1
		room_center_y = -float(current_room - 1) * GameData.ROOM_LENGTH
		phase = RunPhase.TRANSITIONING
		_spawn_room_contents(current_room)

		if cleared_room == 2:
			warrior.grant_battle_blessing()
			SfxManager.play("anima", 0.03, 1.5)
			SfxManager.play("heal", 0.04, 0.5)
			_flash_screen(Color(1.0, 0.86, 0.34), 0.16)
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 165.0, Color(1.0, 0.84, 0.28), 0.48, 8.0))
			vfx_items.append(VfxItem.make_shockwave(warrior.pos, 12.0, 118.0, Color(0.32, 0.96, 0.54), 0.38, 6.0))
			vfx_items.append(VfxItem.make_light_burst(warrior.pos, 130.0, Color(1.0, 0.88, 0.36), 0.38))
			_spawn_sparks(warrior.pos, 18, Color(1.0, 0.88, 0.38))
			_spawn_floating_text(warrior.pos + Vector2(0, -56), "★ 战场赐福! 攻击+12% · 回血25% ★", Color(1.0, 0.88, 0.30), 22, 1.85, 1.48)
			banner_requested.emit("★ 战场赐福 · 势如破竹 ★", "攻击 +12% 持续至首领 · 回复 25% 生命 · +25 怒气", Color(1.0, 0.84, 0.28))
		else:
			var choices := GameData.pick_random_anima(warrior.anima_ids, 3)
			var heading := "★ 决战心能 · Boss 战前强化" if cleared_room == 3 else "★ 流派心能 · 轻点即生效"
			anima_choice_requested.emit(choices, heading)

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
	# 视野微前瞻（向最近目标/行进前方偏移），自然保留上方战场视野；标题界面居中取景避免怪物遮挡副标题
	var look_ahead := Vector2(0.0, -34.0) if phase == RunPhase.TITLE else Vector2(0.0, -56.0)
	if phase != RunPhase.TITLE:
		var alive := _get_alive_enemies()
		var nearest := _find_nearest_enemy(warrior.pos, alive)
		if nearest != null:
			var delta := nearest.pos - warrior.pos
			if delta.length() > 10.0:
				look_ahead += delta.normalized() * minf(delta.length() * 0.22, 34.0)
	var desired_pos := warrior.pos + look_ahead
	cam_pos = cam_pos.lerp(desired_pos, clampf(dt * 7.2, 0.0, 1.0))

	if warrior.state == WarriorEntity.State.BLADESTORM:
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
	var spawn_pos := p_pos
	# 抗重叠错位：大号机制提示垂直分层，普攻数字扇形错位，避免重叠糊成一团
	var is_callout := (p_size >= 19 or p_text.length() >= 5)
	var nearby := 0
	for existing in floating_texts:
		var age := existing.max_life - existing.life
		var age_win := 0.45 if is_callout else 0.24
		var dist_win := 56.0 if is_callout else 36.0
		if age < age_win and existing.pos.distance_to(spawn_pos) < dist_win:
			nearby += 1
	if nearby > 0:
		if is_callout:
			spawn_pos += Vector2(0.0, -float(nearby) * 28.0)
		else:
			_text_stagger_idx = (_text_stagger_idx + 1) % 6
			var side := -1.0 if (_text_stagger_idx % 2 == 0) else 1.0
			var ring := float((_text_stagger_idx / 2) + 1)
			spawn_pos += Vector2(side * (20.0 + ring * 14.0), -float(nearby) * 18.0)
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
