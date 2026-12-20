class_name CombatArena
extends Node2D

## 2.5D 竖屏单手战斗主世界：v0.2 手感精修(输入缓冲/PowerAuras/拖拽取消/轻引导) + v0.3 三系专精与 6 件传奇特效

signal anima_choice_requested(options: Array)
signal run_victory(summary: Dictionary)
signal run_defeat(summary: Dictionary)
signal tip_triggered(message: String)

enum RunPhase {
	FIGHTING,
	TRANSITIONING,
	ANIMA_SELECT,
	ARMORY,
	VICTORY,
	DEFEAT,
}

var phase: RunPhase = RunPhase.FIGHTING
var _phase_before_armory: RunPhase = RunPhase.FIGHTING
var key_level: int = 1
var current_affix: Dictionary = {}
var current_room: int = 1 # 1, 2, 3 = 战斗房, 4 = Boss 房
var room_center_y: float = 0.0
var run_elapsed: float = 0.0

var warrior: WarriorEntity = WarriorEntity.new()
var enemies: Array[EnemyEntity] = []
var projectiles: Array[ProjectileEntity] = []
var hazards: Array[HazardEntity] = []
var destructibles: Array[DestructibleEntity] = []
var vfx_items: Array[VfxItem] = []
var floating_texts: Array[FloatingTextItem] = []

# 镜头 & 手感控制
var cam_pos: Vector2 = Vector2.ZERO
var cam_zoom: float = 1.0
var target_cam_zoom: float = 1.0
var shake_intensity: float = 0.0
var hitstop_timer: float = 0.0
var screen_flash_alpha: float = 0.0
var screen_flash_color: Color = Color.WHITE
var execute_vignette: float = 0.0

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

# 本局高光数据统计
var stat_kills: int = 0
var stat_interrupts: int = 0
var stat_perfect_reflects: int = 0
var stat_executes: int = 0

var _torch_phase: float = 0.0
var _default_font: Font = null

func _ready() -> void:
	if ResourceLoader.exists("res://assets/fonts/ui_font.otf"):
		_default_font = load("res://assets/fonts/ui_font.otf") as Font
	if _default_font == null:
		_default_font = ThemeDB.fallback_font
	start_new_run(1)

func start_new_run(p_key_level: int) -> void:
	key_level = maxi(1, p_key_level)
	current_affix = GameData.get_affix_for_key(key_level)
	current_room = 1
	room_center_y = 0.0
	run_elapsed = 0.0
	volcanic_timer = 3.2
	phase = RunPhase.FIGHTING

	enemies.clear()
	projectiles.clear()
	hazards.clear()
	destructibles.clear()
	vfx_items.clear()
	floating_texts.clear()

	combo_count = 0
	max_combo = 0
	combo_timer = 0.0
	style_score = 0.0
	max_style_grade = "D"
	stat_kills = 0
	stat_interrupts = 0
	stat_perfect_reflects = 0
	stat_executes = 0
	buffered_action = ""
	buffer_timer = 0.0
	is_aiming_leap = false
	leap_aim_canceled = false
	leap_slowmo_remaining = 0.0
	hitstop_timer = 0.0
	shake_intensity = 0.0
	cam_zoom = 1.0
	target_cam_zoom = 1.0

	warrior.reset_for_run(Vector2(0.0, 220.0), false)
	cam_pos = warrior.pos + Vector2(0.0, -90.0)
	_spawn_room_contents(1)
	SfxManager.play_bgm("dungeon")
	var spec_name: String = str(GameData.get_spec_by_id(warrior.spec_id).get("name", "武器战"))
	_spawn_floating_text(warrior.pos + Vector2(0, -40), "M+%d · %s (%s)" % [key_level, current_affix["name"], spec_name], current_affix["color"], 21, 1.4, 1.3)

func open_armory_pause() -> void:
	if phase == RunPhase.FIGHTING or phase == RunPhase.TRANSITIONING:
		_phase_before_armory = phase
		phase = RunPhase.ARMORY
		cancel_leap_aim()

func close_armory_pause() -> void:
	warrior.apply_loadout(GameData.selected_spec_id, GameData.equipped_weapon_id, GameData.equipped_trinket_id, false)
	if phase == RunPhase.ARMORY:
		phase = _phase_before_armory

func apply_selected_anima(anima_id: String) -> void:
	warrior.add_anima(anima_id)
	var info := GameData.get_anima_by_id(anima_id)
	SfxManager.play("anima", 0.04, 1.0)
	if not info.is_empty():
		_spawn_floating_text(warrior.pos + Vector2(0, -48), "心能: " + str(info["name"]), Color(1.0, 0.85, 0.35), 22, 1.4, 1.4)
	current_room += 1
	room_center_y = -float(current_room - 1) * GameData.ROOM_LENGTH
	phase = RunPhase.TRANSITIONING
	_spawn_room_contents(current_room)

func _spawn_room_contents(room_idx: int) -> void:
	var cy := -float(room_idx - 1) * GameData.ROOM_LENGTH
	var teeming: bool = str(current_affix.get("id", "")) == "teeming"
	var tyrannical: bool = str(current_affix.get("id", "")) == "tyrannical"

	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(-155, cy + 90)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(155, cy + 40)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BARREL, Vector2(-145, cy - 110)))
	destructibles.append(DestructibleEntity.new(DestructibleEntity.Kind.BRAZIER, Vector2(145, cy - 120)))

	match room_idx:
		1:
			var melee_count := 6 if teeming else 4
			for i in range(melee_count):
				var angle := float(i) / float(melee_count) * TAU
				var p := Vector2(cos(angle) * 85.0, cy + sin(angle) * 45.0 + 10.0)
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(0.0, cy - 135.0), key_level))
		2:
			var melee_count := 6 if teeming else 4
			for i in range(melee_count):
				var p := Vector2(randf_range(-130.0, 130.0), cy + randf_range(-30.0, 60.0))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(0.0, cy - 55.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(-105.0, cy - 150.0), key_level))
		3:
			var melee_count := 8 if teeming else 5
			for i in range(melee_count):
				var p := Vector2(randf_range(-140.0, 140.0), cy + randf_range(-20.0, 75.0))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, p, key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.ELITE, Vector2(45.0, cy - 40.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(-120.0, cy - 155.0), key_level))
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.CASTER, Vector2(120.0, cy - 155.0), key_level))
		4:
			enemies.append(EnemyEntity.create(EnemyEntity.Archetype.BOSS, Vector2(0.0, cy - 80.0), key_level, tyrannical))
			var add_count := 3 if teeming else 2
			for i in range(add_count):
				var x_off := -110.0 + float(i) * (220.0 / maxf(1.0, float(add_count - 1)))
				enemies.append(EnemyEntity.create(EnemyEntity.Archetype.MELEE, Vector2(x_off, cy + 25.0), key_level))

func _process(delta: float) -> void:
	_torch_phase += delta * 6.0
	var raw_dt := minf(delta, 0.05)

	screen_flash_alpha = maxf(0.0, screen_flash_alpha - raw_dt * 3.8)
	execute_vignette = maxf(0.0, execute_vignette - raw_dt * 2.5)
	shake_intensity = maxf(0.0, shake_intensity - raw_dt * 36.0)

	if phase == RunPhase.ANIMA_SELECT or phase == RunPhase.ARMORY or phase == RunPhase.VICTORY or phase == RunPhase.DEFEAT:
		_update_camera(raw_dt)
		queue_redraw()
		return

	if hitstop_timer > 0.0:
		hitstop_timer -= raw_dt
		_update_camera(raw_dt)
		queue_redraw()
		return

	var time_scale := 1.0
	if is_aiming_leap and leap_slowmo_remaining > 0.0:
		leap_slowmo_remaining = maxf(0.0, leap_slowmo_remaining - raw_dt)
		time_scale = GameData.LEAP_SLOWMO_SCALE

	var sim_dt := raw_dt * time_scale
	run_elapsed += sim_dt

	_update_simulation(sim_dt)
	_update_camera(raw_dt)
	queue_redraw()

func _update_simulation(dt: float) -> void:
	var alive_enemies := _get_alive_enemies()
	var in_combat := phase == RunPhase.FIGHTING and not alive_enemies.is_empty()
	warrior.tick_timers(dt, in_combat)

	if buffer_timer > 0.0:
		buffer_timer -= dt
		if buffer_timer <= 0.0:
			buffered_action = ""

	if combo_timer > 0.0:
		combo_timer -= dt
		if combo_timer <= 0.0:
			combo_count = 0
			style_score = maxf(0.0, style_score - 35.0)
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
		_check_last_stand_feedback()
		_check_contextual_tips(alive_enemies)
		_check_room_completion()

	_update_vfx_and_text(dt)

func add_combo_hit(hits: int = 1, style_pts: float = 3.5) -> void:
	combo_count += hits
	max_combo = maxi(max_combo, combo_count)
	combo_timer = 3.8
	style_score = clampf(style_score + style_pts, 0.0, 100.0)
	var g := str(get_style_rank()["grade"])
	var order := ["D", "C", "B", "A", "S", "SS"]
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
	if str(current_affix.get("id", "")) != "volcanic" or alive_enemies.is_empty():
		return
	volcanic_timer -= dt
	if volcanic_timer <= 0.0:
		volcanic_timer = 4.2
		var dmg := 125.0 * (1.0 + float(key_level - 1) * 0.14)
		hazards.append(HazardEntity.make_volcano_plume(warrior.pos, 64.0, 1.15, dmg))

func _check_last_stand_feedback() -> void:
	if not warrior.last_stand_just_triggered:
		return
	warrior.last_stand_just_triggered = false
	SfxManager.play("avatar", 0.02, 3.0)
	_trigger_hitstop(0.06)
	_add_shake(15.0)
	_flash_screen(Color(1.0, 0.85, 0.25), 0.34)
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 185.0, Color(1.0, 0.86, 0.28), 0.45, 10.0))
	_spawn_floating_text(warrior.pos + Vector2(0, -68), "★ 破釜沉舟! 满怒重生! ★", Color(1.0, 0.88, 0.26), 25, 1.4, 1.65)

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
	if not _seen_tips.has("interrupt"):
		for e in alive_enemies:
			if e.is_casting and e.cast_interruptible:
				_emit_tip("interrupt", "提示：发现黄色施法条！点【冲锋】立刻打断 +25怒并减半CD")
				break
	if not _seen_tips.has("leap_red"):
		for e in alive_enemies:
			if e.is_telegraphing:
				_emit_tip("leap_red", "提示：地面红圈蓄力！按住【大跳】拖拽慢动作跳出红圈")
				break
	if not _seen_tips.has("overload") and warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		_emit_tip("overload", "提示：怒气已达 80！点【大风车】触发过载范围+25%与流血")
	if not _seen_tips.has("execute") and find_execute_target() != null:
		_emit_tip("execute", "提示：敌人进入斩杀线！点上方红色【斩杀】触发连环处决")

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
		phase = RunPhase.FIGHTING
		if current_room == 4:
			SfxManager.play_bgm("boss")
		var boss_info := GameData.get_boss_variant_for_key(key_level)
		var label := "Boss 战 · %s" % str(boss_info["name"]) if current_room == 4 else "第 %d 房 · 迎敌！" % current_room
		_spawn_floating_text(warrior.pos + Vector2(0, -45), label, Color(1.0, 0.82, 0.35), 22, 1.3, 1.35)
		return
	var dir := to_dest.normalized()
	warrior.facing_angle = dir.angle()
	warrior.pos += dir * (warrior.get_move_speed() * 1.65) * dt

func _update_warrior(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	if warrior.state == WarriorEntity.State.DEAD:
		_trigger_defeat()
		return

	# v0.3 传奇饰品【死神的意志】：天神下凡期间每秒发射剑气斩
	if warrior.is_avatar_active() and warrior.trinket_id == "deathbringers_will":
		warrior.avatar_wave_acc += dt
		if warrior.avatar_wave_acc >= 1.0:
			warrior.avatar_wave_acc -= 1.0
			_fire_avatar_sword_wave(alive_enemies)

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

func _fire_avatar_sword_wave(alive_enemies: Array[EnemyEntity]) -> void:
	var target := _find_nearest_enemy(warrior.pos, alive_enemies)
	var dir := (target.pos - warrior.pos).normalized() if target != null else Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	if dir.length_squared() < 0.01:
		dir = Vector2.UP
	var wave := ProjectileEntity.new(ProjectileEntity.OwnerTeam.PLAYER, warrior.pos, dir * 500.0, warrior.atk * 1.45, 16.0, Color(1.0, 0.84, 0.28))
	wave.piercing = true
	wave.life = 1.0
	projectiles.append(wave)
	SfxManager.play("cleave", 0.08, -2.0)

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
		warrior.state = WarriorEntity.State.AUTO_ADVANCE
		warrior.pos += to_target.normalized() * warrior.get_move_speed() * dt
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
	warrior.swing_anim_timer = 0.22 if is_mortal else 0.14

	var arms_bonus := 1.25 if (is_mortal and warrior.spec_id == "arms") else 1.0
	var arc_radius := (86.0 * (1.20 if warrior.spec_id == "arms" else 1.0)) if is_mortal else 68.0
	var arc_span := 2.35 if is_mortal else 1.55
	var slash_color := Color(1.0, 0.72, 0.25) if is_mortal else (Color(1.0, 0.45, 0.25) if warrior.spec_id == "fury" else Color(0.92, 0.94, 0.98))
	vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle, arc_radius, arc_span, slash_color, 0.20 if is_mortal else 0.14, 12.0 if is_mortal else 7.0))
	if warrior.spec_id == "fury":
		# 狂暴战双持交叉斩击视觉
		vfx_items.append(VfxItem.make_slash(warrior.pos, warrior.facing_angle + 0.28, arc_radius * 0.85, arc_span * 0.85, Color(1.0, 0.78, 0.30), 0.14, 6.0))
	SfxManager.play("cleave" if is_mortal else "slash", 0.10)

	var hit_any := false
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
				_apply_micro_knockback(e, warrior.pos, 16.0)
			if not thunderfury_procced and warrior.weapon_id == "thunderfury" and randf() < 0.35:
				thunderfury_procced = true
				_trigger_chain_lightning(e)
			if res["crit"]:
				warrior.add_rage(12.0)
				_gain_fury(5.0)
			else:
				warrior.add_rage(6.0)
				_gain_fury(2.5)
			hit_any = true

	# v0.4 天赋【猝死】：普攻命中概率触发免费无视血线斩杀
	var sd_rank := GameData.get_talent_rank("sudden_death")
	if hit_any and sd_rank > 0 and warrior.free_execute_timer <= 0.0 and randf() < float(sd_rank) * 0.08:
		warrior.free_execute_timer = 3.5
		_spawn_floating_text(warrior.pos + Vector2(0, -60), "★ 猝死! 免费斩杀! ★", Color(1.0, 0.24, 0.34), 21, 1.05, 1.45)

	# v0.3 狂暴战被动：普攻 9% 吸血
	if warrior.spec_id == "fury" and total_dealt > 0.0:
		var leech := warrior.heal(total_dealt * 0.09)
		if leech >= 8.0:
			_spawn_floating_text(warrior.pos + Vector2(18, -16), "+%d" % int(round(leech)), Color(0.36, 0.94, 0.52), 13, 0.55, 1.05)

	# v0.3 传奇武器【裂地者战锤】：致死重劈额外劈出前方熔岩裂隙
	if is_mortal and warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if hit_any and is_mortal:
		_trigger_hitstop(0.025)
		_add_shake(4.5)
	_break_destructibles_in_radius(warrior.pos, arc_radius)

# ======================== v0.3 传奇武器特效实现 ========================

func _trigger_chain_lightning(first_target: EnemyEntity) -> void:
	if not first_target.is_alive():
		return
	SfxManager.play("lightning", 0.12, -1.0)
	var visited: Array[int] = []
	var prev_pos := warrior.pos
	var curr: EnemyEntity = first_target
	for _jump in range(3):
		if curr == null or not curr.is_alive():
			break
		visited.append(curr.id)
		vfx_items.append(VfxItem.make_lightning(prev_pos, curr.pos))
		curr.slow_timer = maxf(curr.slow_timer, 2.5)
		_deal_warrior_damage(curr, warrior.atk * 0.95, false, false, false, true)
		prev_pos = curr.pos
		var next_target: EnemyEntity = null
		var best_d := 190.0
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
	warrior.shadowmourne_stacks += 1
	if warrior.shadowmourne_stacks >= 10:
		warrior.shadowmourne_stacks = 0
		SfxManager.play("shadow_burst", 0.04, 3.0)
		_trigger_hitstop(0.05)
		_add_shake(15.0)
		_flash_screen(Color(0.68, 0.22, 1.0), 0.26)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 26.0, 200.0, Color(0.78, 0.34, 1.0), 0.45, 11.0))
		_spawn_sparks(warrior.pos, 18, Color(0.78, 0.34, 1.0))
		var healed := warrior.heal(warrior.max_hp * 0.12)
		_spawn_floating_text(warrior.pos + Vector2(0, -68), "★ 影之哀伤 · 暗影风暴! +%d" % int(round(healed)), Color(0.84, 0.46, 1.0), 23, 1.25, 1.55)
		for e in _get_alive_enemies():
			if warrior.pos.distance_to(e.pos) <= 200.0 + e.radius:
				_deal_warrior_damage(e, warrior.atk * 2.8, true, true, false, true)

func _spawn_earthshaker_fissure(origin: Vector2, angle: float) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var end_pt := origin + dir * 175.0
	end_pt.x = clampf(end_pt.x, -GameData.ARENA_HALF_WIDTH + 16.0, GameData.ARENA_HALF_WIDTH - 16.0)
	end_pt.y = clampf(end_pt.y, room_center_y - 245.0, room_center_y + 245.0)
	var line := HazardEntity.make_lava_line(origin, end_pt, warrior.atk * 0.55)
	line.life = 3.0
	line.max_life = 3.0
	hazards.append(line)
	for e in _get_alive_enemies():
		var c := Geometry2D.get_closest_point_to_segment(e.pos, origin, end_pt)
		if e.pos.distance_to(c) <= 34.0 + e.radius and e.archetype != EnemyEntity.Archetype.BOSS:
			e.stun_timer = maxf(e.stun_timer, 0.8)

# ======================== 技能 1：冲锋（Charge） ========================

func try_charge(allow_buffer: bool = true) -> bool:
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
	var best_any: EnemyEntity = null
	var best_any_dist := INF

	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.CHARGE_RANGE + 140.0:
			continue
		if e.is_casting and e.cast_interruptible and d < best_caster_dist:
			best_caster = e
			best_caster_dist = d
		if d < best_any_dist:
			best_any = e
			best_any_dist = d

	return best_caster if best_caster != null else best_any

func _tick_charge(dt: float) -> void:
	if warrior.charge_target != null and warrior.charge_target.is_alive():
		warrior.charge_dest = warrior.charge_target.pos

	var to_dest := warrior.charge_dest - warrior.pos
	var dist := to_dest.length()
	var step := GameData.CHARGE_SPEED * dt

	warrior.charge_afterimage_acc += dt
	if warrior.charge_afterimage_acc >= 0.028:
		warrior.charge_afterimage_acc = 0.0
		vfx_items.append(VfxItem.make_afterimage(warrior.pos, warrior.get_current_radius(), Color(1.0, 0.55, 0.20), 0.22))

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
	warrior.add_rage(GameData.CHARGE_RAGE_GAIN)
	_gain_fury(8.0)

	if warrior.has_anima("searing_path"):
		hazards.append(HazardEntity.make_lava_line(warrior.charge_start, warrior.pos, warrior.atk * 0.45))

	var interrupted := false
	var target := warrior.charge_target
	if target != null and target.is_alive():
		target.root_timer = maxf(target.root_timer, GameData.CHARGE_ROOT_TIME)
		target.sunder_timer = maxf(target.sunder_timer, GameData.CHARGE_SUNDER_TIME)
		interrupted = target.interrupt_cast(GameData.CHARGE_INTERRUPT_STUN)
		_deal_warrior_damage(target, warrior.atk * GameData.CHARGE_DMG_MULT, false, true)
		_apply_micro_knockback(target, warrior.charge_start, 22.0)
		_spawn_sparks(target.pos, 10, Color(1.0, 0.72, 0.25))

	# v0.3 防战专属被动：冲锋撞击触发 130px 震荡波并聚拢周围小怪！
	if warrior.spec_id == "prot":
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 20.0, 140.0, Color(0.38, 0.84, 1.0), 0.34, 8.0))
		for e in _get_alive_enemies():
			var d := warrior.pos.distance_to(e.pos)
			if d <= 145.0:
				e.sunder_timer = maxf(e.sunder_timer, 3.0)
				if e != target:
					_deal_warrior_damage(e, warrior.atk * 0.9, false, false)
				if e.archetype != EnemyEntity.Archetype.BOSS and d > 44.0:
					e.pos = e.pos.lerp(warrior.pos, 0.55)
		_spawn_floating_text(warrior.pos + Vector2(0, -62), "防战震荡聚怪!", Color(0.42, 0.88, 1.0), 17, 0.85, 1.25)

	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 16.0, 72.0, Color(1.0, 0.65, 0.22), 0.25, 6.0))
	_break_destructibles_in_radius(warrior.pos, 84.0)

	if interrupted:
		stat_interrupts += 1
		add_combo_hit(2, 18.0)
		warrior.add_rage(GameData.CHARGE_INTERRUPT_BONUS_RAGE)
		warrior.refund_charge_cd_half()
		_gain_fury(16.0)
		SfxManager.play("interrupt", 0.03, 2.0)
		_trigger_hitstop(0.055)
		_add_shake(12.0)
		_flash_screen(Color(1.0, 0.88, 0.30), 0.22)
		_spawn_floating_text(warrior.pos + Vector2(0, -48), "完美打断! +25怒", Color(1.0, 0.92, 0.28), 23, 1.15, 1.55)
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
		_spawn_floating_text(warrior.pos + Vector2(0, -34), "+25怒 · 破甲", Color(1.0, 0.72, 0.28), 16, 0.8, 1.2)

	warrior.charge_target = null

# ======================== 技能 2：剑刃风暴（大风车） ========================

func try_bladestorm(allow_buffer: bool = true) -> bool:
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return false
	if warrior.bladestorm_cd > 0.0 or warrior.state == WarriorEntity.State.LEAPING or warrior.state == WarriorEntity.State.BLADESTORM:
		if allow_buffer and warrior.bladestorm_cd <= GameData.INPUT_BUFFER_WINDOW:
			_queue_action("bladestorm")
		return false
	if warrior.rage < GameData.BLADESTORM_RAGE_COST:
		if allow_buffer:
			_spawn_floating_text(warrior.pos + Vector2(0, -34), "怒气不足!", Color(0.95, 0.42, 0.36), 17, 0.65, 1.2)
		return false

	var overloaded := warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD
	warrior.spend_rage(GameData.BLADESTORM_RAGE_COST)
	_gain_fury(14.0 if overloaded else 9.0)

	warrior.bladestorm_cd = warrior.get_bladestorm_cd_base()
	warrior.state = WarriorEntity.State.BLADESTORM
	warrior.bladestorm_overloaded = overloaded
	warrior.bladestorm_timer = GameData.BLADESTORM_DURATION
	warrior.bladestorm_bonus_time = 0.0
	warrior.bladestorm_tick_acc = 0.0
	warrior.bladestorm_axe_acc = 0.0

	if overloaded:
		_spawn_floating_text(warrior.pos + Vector2(0, -52), "过载 · 剑刃风暴!", Color(1.0, 0.82, 0.18), 23, 1.1, 1.5)
		_add_shake(8.0)
		if warrior.has_anima("flame_blades"):
			hazards.append(HazardEntity.make_fire_ring(warrior.pos, warrior.get_bladestorm_radius(), warrior.atk * 0.55))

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

	if warrior.has_anima("vortex_pull"):
		for e in alive_enemies:
			if e.archetype == EnemyEntity.Archetype.BOSS:
				continue
			var to_w := warrior.pos - e.pos
			var d := to_w.length()
			if d > 36.0 and d < 220.0:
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
	SfxManager.play("whirlwind", 0.12, -2.0)
	_break_destructibles_in_radius(warrior.pos, r)

	var lightning_procced := false
	for e in _get_alive_enemies():
		if warrior.pos.distance_to(e.pos) <= r + e.radius:
			var dmg := warrior.atk * GameData.BLADESTORM_DMG_MULT * (1.15 if warrior.bladestorm_overloaded else 1.0)
			var res := _deal_warrior_damage(e, dmg, false, false)
			if warrior.bladestorm_overloaded:
				e.apply_bleed(warrior.atk * 0.40, 3.0)
			if not lightning_procced and warrior.weapon_id == "thunderfury" and randf() < 0.35:
				lightning_procced = true
				_trigger_chain_lightning(e)
			if res["crit"]:
				warrior.leap_cd = maxf(0.0, warrior.leap_cd - GameData.BLADESTORM_CRIT_LEAP_CDR)
				_gain_fury(3.0)
			if res["killed"] and warrior.has_anima("endless_spin") and warrior.bladestorm_bonus_time < 2.4:
				warrior.bladestorm_timer += 0.4
				warrior.bladestorm_bonus_time += 0.4
				_spawn_floating_text(warrior.pos + Vector2(0, -40), "+0.4s 狂转", Color(1.0, 0.85, 0.28), 15, 0.65, 1.15)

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
	# v0.2 防手指遮挡：拖拽落点自动上移 56px，确保拇指不挡住落点圆圈
	var world_offset := screen_drag_delta * 1.45 + Vector2(0.0, -56.0)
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
	if dest.distance_to(warrior.pos) > 1.0:
		warrior.facing_angle = (dest - warrior.pos).angle()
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
		if e.archetype == EnemyEntity.Archetype.CASTER:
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
	warrior.add_rage(GameData.LEAP_RAGE_GAIN)
	_gain_fury(10.0)

	if GameData.get_talent_rank("bounding_stride") > 0:
		warrior.leap_haste_timer = 2.0

	var jump_dist := warrior.leap_start.distance_to(warrior.leap_dest)
	var meteor := warrior.has_anima("meteor_drop")
	var dist_bonus := (clampf(jump_dist / GameData.LEAP_MAX_RANGE, 0.0, 1.0) * 1.2) if meteor else 0.0
	var dmg := warrior.atk * GameData.LEAP_DMG_MULT * (1.0 + dist_bonus)

	SfxManager.play("leap_land", 0.05, 2.0)
	_trigger_hitstop(0.045)
	_add_shake(13.0)
	vfx_items.append(VfxItem.make_crater(warrior.pos, GameData.LEAP_RADIUS))
	vfx_items.append(VfxItem.make_shockwave(warrior.pos, 22.0, GameData.LEAP_RADIUS * 1.15, Color(1.0, 0.56, 0.22), 0.36, 9.0))
	_spawn_sparks(warrior.pos, 16, Color(1.0, 0.65, 0.25))
	_break_destructibles_in_radius(warrior.pos, GameData.LEAP_RADIUS * 1.1)

	var hits := 0
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d <= GameData.LEAP_RADIUS + e.radius:
			hits += 1
			_deal_warrior_damage(e, dmg, meteor, true)
			if e.archetype == EnemyEntity.Archetype.MELEE or e.archetype == EnemyEntity.Archetype.CASTER:
				_apply_micro_knockback(e, warrior.pos, 34.0)

	if warrior.weapon_id == "earthshaker":
		_spawn_earthshaker_fissure(warrior.pos, warrior.facing_angle)

	if warrior.has_anima("unstoppable") and hits >= 3:
		warrior.reset_charge()
		_spawn_floating_text(warrior.pos + Vector2(0, -56), "势不可挡! 冲锋重置", Color(1.0, 0.78, 0.24), 20, 1.05, 1.35)

	if warrior.has_anima("titan_landing"):
		warrior.shield_hp = maxf(warrior.shield_hp, warrior.max_hp * 0.20)
		warrior.shield_timer = 4.0
		_spawn_floating_text(warrior.pos + Vector2(0, -34), "+泰坦护盾", Color(0.45, 0.85, 1.0), 17, 0.85, 1.2)

	if warrior.has_anima("triple_quake"):
		hazards.append(HazardEntity.make_delayed_quake(warrior.pos, GameData.LEAP_RADIUS * 1.25, 0.6, warrior.atk * 1.35))
		hazards.append(HazardEntity.make_delayed_quake(warrior.pos, GameData.LEAP_RADIUS * 1.55, 1.2, warrior.atk * 1.65))

	if warrior.has_anima("searing_path"):
		for h in hazards:
			if h.kind == HazardEntity.Kind.LAVA_LINE and not h.triggered:
				var closest := Geometry2D.get_closest_point_to_segment(warrior.pos, h.pos, h.end_pos)
				if warrior.pos.distance_to(closest) <= GameData.LEAP_RADIUS + 20.0:
					h.triggered = true
					h.life = 0.0
					_detonate_lava_line(h)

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

func try_reflect(allow_buffer: bool = true) -> bool:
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
	SfxManager.play("reflect_up", 0.05)
	_spawn_floating_text(warrior.pos + Vector2(0, -34), "法术反射!", Color(0.45, 0.85, 1.0), 18, 0.75, 1.25)
	return true

func _trigger_perfect_reflect_bonus() -> void:
	stat_perfect_reflects += 1
	add_combo_hit(2, 18.0)
	warrior.add_rage(GameData.REFLECT_PERFECT_RAGE)
	warrior.forced_mortal_strike = true
	warrior.recent_perfect_reflect_flash = 0.85
	_gain_fury(18.0)
	SfxManager.play("reflect_perfect", 0.03, 2.5)
	_trigger_hitstop(0.05)
	_add_shake(11.0)
	_flash_screen(Color(0.48, 0.88, 1.0), 0.24)
	_spawn_floating_text(warrior.pos + Vector2(0, -56), "完美盾反! +30怒", Color(0.45, 0.94, 1.0), 23, 1.1, 1.55)
	var sm_rank := GameData.get_talent_rank("spell_mastery")
	if sm_rank > 0:
		var healed := warrior.heal(warrior.max_hp * float(sm_rank) * 0.08)
		if healed > 1.0:
			_spawn_floating_text(warrior.pos + Vector2(22, -26), "+%d" % int(round(healed)), Color(0.35, 0.96, 0.56), 16, 0.8, 1.2)
	_apply_bulwark_trinket_proc()
	if warrior.has_anima("turn_the_tables"):
		warrior.free_execute_timer = 3.0
		_spawn_floating_text(warrior.pos + Vector2(0, -78), "反客为主: 免费斩杀!", Color(1.0, 0.28, 0.38), 19, 1.0, 1.35)

func _apply_bulwark_trinket_proc() -> void:
	if warrior.trinket_id != "bulwark_azzinoth":
		return
	var healed := warrior.heal(warrior.max_hp * 0.14)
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
	var best_dist := INF
	for e in _get_alive_enemies():
		var d := warrior.pos.distance_to(e.pos)
		if d > GameData.EXECUTE_RANGE:
			continue
		if (free_any or e.is_executable(threshold)) and d < best_dist:
			best = e
			best_dist = d
	return best

func can_use_execute() -> bool:
	var target := find_execute_target()
	if target == null:
		return false
	if warrior.free_execute_timer > 0.0:
		return true
	return warrior.rage >= GameData.EXECUTE_RAGE_COST

func try_execute(allow_buffer: bool = true) -> bool:
	var target := find_execute_target()
	if target == null:
		return false
	if warrior.state == WarriorEntity.State.LEAPING:
		if allow_buffer:
			_queue_action("execute")
		return false

	var is_free := warrior.free_execute_timer > 0.0
	if is_free:
		warrior.free_execute_timer = 0.0
	elif not warrior.spend_rage(GameData.EXECUTE_RAGE_COST):
		if allow_buffer:
			_spawn_floating_text(warrior.pos + Vector2(0, -34), "斩杀需20怒!", Color(1.0, 0.35, 0.35), 17, 0.65, 1.2)
		return false

	var origin := warrior.pos
	var dir := (target.pos - origin).normalized()
	if dir.length_squared() < 0.01:
		dir = Vector2.UP
	warrior.pos = target.pos - dir * (target.radius + warrior.radius + 4.0)
	warrior.facing_angle = dir.angle()
	warrior.state = WarriorEntity.State.EXECUTING
	warrior.execute_anim_timer = 0.16

	var arms_exec_mult := 1.25 if warrior.spec_id == "arms" else 1.0
	var stack_bonus := float(warrior.execute_chain_stacks) * 0.30 if warrior.has_anima("bloodlust_chain") else 0.0
	var dmg := warrior.atk * GameData.EXECUTE_DMG_MULT * arms_exec_mult * (1.0 + stack_bonus)

	stat_executes += 1
	SfxManager.play("execute", 0.04, 3.0)
	_trigger_hitstop(0.055)
	_add_shake(13.5)
	execute_vignette = 0.85
	_flash_screen(Color(1.0, 0.14, 0.22), 0.18)
	vfx_items.append(VfxItem.make_afterimage(origin, warrior.get_current_radius(), Color(1.0, 0.18, 0.28), 0.26))
	vfx_items.append(VfxItem.make_execute_slash(origin, target.pos))
	_spawn_sparks(target.pos, 14, Color(1.0, 0.20, 0.28))

	var res := _deal_warrior_damage(target, dmg, true, true, true)
	_gain_fury(14.0)

	if res["killed"]:
		warrior.add_rage(GameData.EXECUTE_RAGE_COST)
		warrior.execute_chain_window = GameData.EXECUTE_CHAIN_WINDOW
		if warrior.has_anima("bloodlust_chain"):
			warrior.execute_chain_stacks = mini(5, warrior.execute_chain_stacks + 1)
		if warrior.trinket_id == "grim_toll":
			warrior.reduce_all_cooldowns(2.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -78), "死亡之钟: 全CD -2s!", Color(1.0, 0.34, 0.44), 18, 0.9, 1.35)
		_spawn_floating_text(warrior.pos + Vector2(0, -56), "连环斩杀! +20怒", Color(1.0, 0.22, 0.30), 22, 0.95, 1.5)
	return true

# ======================== 伤害结算 / 死亡 / 战意 ========================

func _deal_warrior_damage(target: EnemyEntity, base_dmg: float, force_crit: bool, heavy_hit: bool, is_execute: bool = false, suppress_shadowmourne: bool = false) -> Dictionary:
	var is_crit := force_crit or (randf() < warrior.get_crit_chance())
	var raw := base_dmg * (warrior.get_crit_mult() if is_crit else 1.0)
	var final_dmg := target.apply_damage(raw)

	var style_gain := 14.0 if is_execute else (5.5 if is_crit else 2.8)
	add_combo_hit(1, style_gain)

	var txt := str(int(round(final_dmg)))
	if is_execute:
		_spawn_floating_text(target.pos + Vector2(0, -24), "斩杀 " + txt + "!", Color(1.0, 0.18, 0.26), 27, 1.05, 1.65)
	elif is_crit:
		_spawn_floating_text(target.pos + Vector2(0, -18), txt + "!", Color(1.0, 0.88, 0.20), 23 if heavy_hit else 20, 0.92, 1.50)
	else:
		_spawn_floating_text(target.pos + Vector2(0, -14), txt, Color(0.96, 0.95, 0.92), 16, 0.72, 1.15)

	if is_crit and not suppress_shadowmourne:
		_add_shadowmourne_stack()

	var killed := not target.is_alive()
	if killed:
		_on_enemy_killed(target, suppress_shadowmourne)
	return {"damage": final_dmg, "crit": is_crit, "killed": killed}

func _apply_micro_knockback(e: EnemyEntity, from_pos: Vector2, force: float) -> void:
	if e.archetype == EnemyEntity.Archetype.BOSS:
		return
	var push := (e.pos - from_pos).normalized()
	if push.length_squared() > 0.01:
		e.pos += push * force
		_clamp_enemy_pos(e)

func _on_enemy_killed(e: EnemyEntity, suppress_shadowmourne: bool = false) -> void:
	stat_kills += 1
	_spawn_sparks(e.pos, 14, e.get_body_color())
	vfx_items.append(VfxItem.make_shockwave(e.pos, 10.0, e.radius * 2.1, e.get_body_color(), 0.26, 4.0))
	_gain_fury(6.0)
	if not suppress_shadowmourne:
		_add_shadowmourne_stack()

	if warrior.victory_rush_icd <= 0.0 and warrior.hp < warrior.max_hp:
		warrior.victory_rush_icd = warrior.get_victory_rush_icd()
		var healed := warrior.heal(warrior.max_hp * warrior.get_victory_rush_heal_pct())
		if healed > 1.0:
			SfxManager.play("heal", 0.06, -1.0)
			_spawn_floating_text(warrior.pos + Vector2(0, -26), "乘胜追击 +%d" % int(round(healed)), Color(0.32, 0.95, 0.46), 18, 0.9, 1.3)

	var affix_id := str(current_affix.get("id", ""))
	if affix_id == "sanguine" and e.archetype != EnemyEntity.Archetype.BOSS:
		hazards.append(HazardEntity.make_blood_pool(e.pos, 42.0 * (1.0 + float(key_level - 1) * 0.12)))
	elif affix_id == "bolstering" and e.archetype != EnemyEntity.Archetype.BOSS:
		for ally in _get_alive_enemies():
			if ally.id != e.id and ally.archetype != EnemyEntity.Archetype.BOSS and e.pos.distance_to(ally.pos) <= 175.0:
				ally.apply_bolster()
				_spawn_floating_text(ally.pos + Vector2(0, -26), "激励!", Color(1.0, 0.68, 0.22), 14, 0.7, 1.2)

func _gain_fury(amount: float) -> void:
	var rank_bonus := 1.16 if style_score >= 92.0 else (1.08 if style_score >= 75.0 else 1.0)
	var proc := warrior.add_fury(amount * rank_bonus)
	if proc:
		SfxManager.play("avatar", 0.02, 3.0)
		_add_shake(14.0)
		_flash_screen(Color(1.0, 0.72, 0.20), 0.28)
		vfx_items.append(VfxItem.make_shockwave(warrior.pos, 24.0, 185.0, Color(1.0, 0.78, 0.22), 0.45, 10.0))
		_spawn_floating_text(warrior.pos + Vector2(0, -64), "★ 天神下凡! ★", Color(1.0, 0.85, 0.25), 27, 1.4, 1.65)

# ======================== 敌人 AI & 预警 ========================

func _update_enemies(dt: float, alive_enemies: Array[EnemyEntity]) -> void:
	for e in alive_enemies:
		e.hit_flash = maxf(0.0, e.hit_flash - dt)
		e.sunder_timer = maxf(0.0, e.sunder_timer - dt)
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
			e.stun_timer -= dt
			continue

		if e.fear_timer > 0.0:
			e.fear_timer -= dt
			var away := (e.pos - warrior.pos).normalized()
			e.pos += away * e.get_effective_speed() * 0.85 * dt
			_clamp_enemy_pos(e)
			continue

		if e.is_casting:
			e.cast_elapsed += dt
			if e.cast_elapsed >= e.cast_duration:
				e.is_casting = false
				_complete_enemy_cast(e)
			continue

		if e.is_telegraphing:
			e.telegraph_elapsed += dt
			if e.telegraph_elapsed >= e.telegraph_duration:
				e.is_telegraphing = false
				_complete_enemy_telegraph(e)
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

func _ai_melee(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		_enemy_melee_hit_warrior(e, e.atk)

func _ai_caster(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if dist > e.attack_range and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif dist < 120.0 and e.root_timer <= 0.0:
		e.pos -= to_w.normalized() * e.get_effective_speed() * 0.6 * dt
	if e.special_cd <= 0.0 and dist <= 340.0:
		e.special_cd = 3.2
		e.start_cast("fireball", "火球术", 1.75, true)

func _ai_elite(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if e.special_cd <= 0.0 and dist <= 150.0:
		e.special_cd = 4.6
		e.start_telegraph(warrior.pos, 96.0, 1.35, 2.35)
		return
	var reach := e.attack_range + warrior.get_current_radius()
	if dist > reach and e.root_timer <= 0.0:
		e.pos += to_w.normalized() * e.get_effective_speed() * dt
	elif e.attack_timer <= 0.0:
		e.attack_timer = e.attack_cd
		_enemy_melee_hit_warrior(e, e.atk)

func _ai_boss(e: EnemyEntity, to_w: Vector2, dist: float, dt: float) -> void:
	if e.special_cd <= 0.0:
		var step := e.boss_pattern_index % 4
		e.boss_pattern_index += 1
		e.special_cd = 3.2 if e.boss_variant == "flame_weaver" else 3.6
		match e.boss_variant:
			"flame_weaver":
				match step:
					0:
						e.start_cast("flame_volley", "三连炎爆术", 1.50, true)
						return
					1:
						e.start_cast("flame_meteors", "烈焰流星雨", 1.25, true)
						return
					2:
						e.start_cast("flame_shield", "奥术护盾", 1.80, true)
						return
					3:
						e.start_telegraph(e.pos, 145.0, 1.35, 2.5)
						return
			"patchwerk":
				match step:
					0:
						e.start_telegraph(warrior.pos, 138.0, 1.35, 2.8)
						return
					1:
						e.start_cast("poison_spit", "剧毒喷吐", 1.40, true)
						return
					2:
						e.start_cast("meat_hook", "血肉钩锁", 1.65, true)
						return
					3:
						e.start_cast("ghoul_wave", "食尸鬼狂潮", 1.55, true)
						return
			_:
				match step:
					0:
						e.start_cast("boss_fireball", "暗影烈焰球", 1.55, true)
						return
					1:
						e.start_telegraph(warrior.pos, 128.0, 1.40, 2.6)
						return
					2:
						if e.hp_ratio() < 0.85:
							e.start_cast("boss_heal", "黑暗愈合", 2.0, true)
						else:
							e.start_cast("boss_fireball", "暗影烈焰球", 1.45, true)
						return
					3:
						e.start_cast("boss_summon", "召唤爪牙", 1.6, true)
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
			_enemy_melee_hit_warrior(e, e.atk)

func _complete_enemy_cast(e: EnemyEntity) -> void:
	match e.cast_kind:
		"fireball":
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 275.0, e.atk * 1.45, 11.0, Color(1.0, 0.45, 0.14))
			p.source_enemy = e
			projectiles.append(p)
		"boss_fireball":
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 300.0, e.atk * 2.1, 16.0, Color(0.82, 0.22, 0.96))
			p.source_enemy = e
			projectiles.append(p)
		"boss_heal":
			var amt := e.max_hp * 0.12
			e.hp = minf(e.max_hp, e.hp + amt)
			_spawn_floating_text(e.pos + Vector2(0, -34), "+%d 愈合" % int(round(amt)), Color(0.35, 0.95, 0.50), 20, 1.0, 1.3)
		"boss_summon":
			_spawn_floating_text(e.pos + Vector2(0, -38), "召唤爪牙!", Color(0.95, 0.45, 0.85), 20, 1.0, 1.3)
			for i in range(4):
				var ang := float(i) / 4.0 * TAU + randf_range(-0.2, 0.2)
				var sp := e.pos + Vector2(cos(ang), sin(ang)) * 85.0
				var add := EnemyEntity.create(EnemyEntity.Archetype.MELEE, sp, key_level)
				add.max_hp *= 0.65
				add.hp = add.max_hp
				enemies.append(add)
		"flame_volley":
			var base_ang := (warrior.pos - e.pos).angle()
			for offset in [-0.26, 0.0, 0.26]:
				var dir := Vector2(cos(base_ang + offset), sin(base_ang + offset))
				var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 315.0, e.atk * 1.65, 13.0, Color(1.0, 0.46, 0.12))
				p.source_enemy = e
				projectiles.append(p)
		"flame_meteors":
			_spawn_floating_text(e.pos + Vector2(0, -38), "烈焰流星雨!", Color(1.0, 0.56, 0.18), 20, 1.0, 1.3)
			hazards.append(HazardEntity.make_volcano_plume(warrior.pos, 78.0, 1.15, e.atk * 2.1))
			var alt := warrior.pos + Vector2(randf_range(-95.0, 95.0), randf_range(-80.0, 80.0))
			alt.x = clampf(alt.x, -GameData.ARENA_HALF_WIDTH + 40.0, GameData.ARENA_HALF_WIDTH - 40.0)
			alt.y = clampf(alt.y, room_center_y - 210.0, room_center_y + 210.0)
			hazards.append(HazardEntity.make_volcano_plume(alt, 82.0, 1.45, e.atk * 2.1))
		"flame_shield":
			var amt := e.max_hp * 0.10
			e.hp = minf(e.max_hp, e.hp + amt)
			e.boss_haste_timer = 3.5
			_spawn_floating_text(e.pos + Vector2(0, -36), "奥术护盾 +%d" % int(round(amt)), Color(1.0, 0.78, 0.28), 19, 1.0, 1.3)
		"poison_spit":
			var dir := (warrior.pos - e.pos).normalized()
			var p := ProjectileEntity.new(ProjectileEntity.OwnerTeam.ENEMY, e.pos, dir * 290.0, e.atk * 1.85, 15.0, Color(0.32, 0.92, 0.30))
			p.source_enemy = e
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
			e.start_telegraph(e.pos, 108.0, 0.90, 2.2)
		"ghoul_wave":
			_spawn_floating_text(e.pos + Vector2(0, -38), "食尸鬼狂潮!", Color(0.40, 0.95, 0.36), 20, 1.0, 1.3)
			for i in range(5):
				var ang := float(i) / 5.0 * TAU
				var sp := e.pos + Vector2(cos(ang), sin(ang)) * 90.0
				var g := EnemyEntity.create(EnemyEntity.Archetype.MELEE, sp, key_level)
				g.display_name = "剧毒食尸鬼"
				g.max_hp *= 0.55
				g.hp = g.max_hp
				enemies.append(g)

func _complete_enemy_telegraph(e: EnemyEntity) -> void:
	vfx_items.append(VfxItem.make_shockwave(e.telegraph_pos, 18.0, e.telegraph_radius, Color(0.98, 0.22, 0.22), 0.35, 8.0))
	_add_shake(10.0)
	SfxManager.play("leap_land", 0.12, -2.0)

	if warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + warrior.get_current_radius():
		if warrior.is_airborne_invulnerable():
			_spawn_floating_text(warrior.pos + Vector2(0, -45), "大跳闪避!", Color(0.55, 0.95, 1.0), 19, 0.85, 1.3)
		elif warrior.is_perfect_reflect():
			_trigger_perfect_reflect_bonus()
			_deal_warrior_damage(e, e.atk * e.telegraph_dmg_mult * 1.4, true, true)
		else:
			var taken := warrior.apply_damage(e.atk * e.telegraph_dmg_mult)
			if taken > 0.0:
				SfxManager.play("hurt", 0.08)
				_spawn_floating_text(warrior.pos + Vector2(0, -24), "-%d" % int(round(taken)), Color(1.0, 0.25, 0.25), 21, 0.85, 1.35)

func _enemy_melee_hit_warrior(e: EnemyEntity, raw_dmg: float) -> void:
	if warrior.is_airborne_invulnerable():
		return
	var perfect := warrior.is_perfect_reflect()
	if perfect:
		_trigger_perfect_reflect_bonus()
		_deal_warrior_damage(e, raw_dmg * GameData.REFLECT_PERFECT_MULT, true, true)
		return

	var taken := warrior.apply_damage(raw_dmg)
	if taken > 0.0:
		SfxManager.play("hurt", 0.10, -2.0)
		_spawn_floating_text(warrior.pos + Vector2(0, -20), "-%d" % int(round(taken)), Color(1.0, 0.35, 0.32), 16, 0.7, 1.15)

	if warrior.is_reflecting() and warrior.has_anima("revenge_bash"):
		var ang := (e.pos - warrior.pos).angle()
		vfx_items.append(VfxItem.make_slash(warrior.pos, ang, 82.0, 1.7, Color(0.45, 0.88, 1.0), 0.20, 10.0))
		SfxManager.play("cleave", 0.08, -1.0)
		for other in _get_alive_enemies():
			if warrior.pos.distance_to(other.pos) <= 84.0 + other.radius:
				_deal_warrior_damage(other, warrior.atk * 1.25, false, true)
				_apply_micro_knockback(other, warrior.pos, 18.0)

func _clamp_enemy_pos(e: EnemyEntity) -> void:
	e.pos.x = clampf(e.pos.x, -GameData.ARENA_HALF_WIDTH + e.radius, GameData.ARENA_HALF_WIDTH - e.radius)
	e.pos.y = clampf(e.pos.y, room_center_y - 250.0, room_center_y + 250.0)

# ======================== 弹道 / 地面区域 / 可破坏物 ========================

func _update_projectiles(dt: float) -> void:
	var kept: Array[ProjectileEntity] = []
	for p in projectiles:
		if not p.update(dt):
			continue
		var consumed := false
		if p.team == ProjectileEntity.OwnerTeam.ENEMY:
			if warrior.pos.distance_to(p.pos) <= warrior.get_current_radius() + p.radius:
				if warrior.is_airborne_invulnerable():
					pass
				elif warrior.is_reflecting() and not warrior.reflect_used_spell:
					warrior.reflect_used_spell = true
					p.team = ProjectileEntity.OwnerTeam.PLAYER
					p.is_reflected = true
					p.life = 2.5
					var perfect := warrior.is_perfect_reflect()
					p.damage *= (GameData.REFLECT_PERFECT_MULT if perfect else 1.8)
					p.color = Color(0.42, 0.94, 1.0)
					if p.source_enemy != null and p.source_enemy.is_alive():
						p.vel = (p.source_enemy.pos - p.pos).normalized() * 560.0
					else:
						p.vel = -p.vel.normalized() * 560.0
					if perfect:
						_trigger_perfect_reflect_bonus()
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
					_deal_warrior_damage(e, p.damage, p.is_reflected, p.is_reflected)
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
						_deal_warrior_damage(e, h.damage, false, true)
			else:
				kept.append(h)
			continue

		if h.kind == HazardEntity.Kind.VOLCANO_PLUME:
			if h.life <= 0.0:
				SfxManager.play("leap_land", 0.15, -1.5)
				_add_shake(9.0)
				vfx_items.append(VfxItem.make_shockwave(h.pos, 16.0, h.radius, Color(1.0, 0.42, 0.12), 0.34, 8.0))
				_spawn_sparks(h.pos, 12, Color(1.0, 0.56, 0.16))
				if warrior.pos.distance_to(h.pos) <= h.radius + warrior.get_current_radius():
					if warrior.is_airborne_invulnerable():
						_spawn_floating_text(warrior.pos + Vector2(0, -45), "大跳躲火山!", Color(0.55, 0.95, 1.0), 18, 0.85, 1.25)
					elif warrior.is_perfect_reflect():
						_trigger_perfect_reflect_bonus()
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
			SfxManager.play("break", 0.12, -2.0)
			_spawn_sparks(d.pos, 8, Color(0.85, 0.58, 0.28) if d.kind == DestructibleEntity.Kind.BARREL else Color(1.0, 0.55, 0.18))
			if d.kind == DestructibleEntity.Kind.BRAZIER:
				warrior.add_rage(12.0)
				_spawn_floating_text(d.pos + Vector2(0, -16), "+12怒", Color(1.0, 0.72, 0.25), 15, 0.7, 1.2)
			else:
				var h := warrior.heal(warrior.max_hp * 0.05)
				if h > 1.0:
					_spawn_floating_text(d.pos + Vector2(0, -16), "+%d 血球" % int(round(h)), Color(0.35, 0.95, 0.45), 15, 0.7, 1.2)

func _check_room_completion() -> void:
	if not _get_alive_enemies().is_empty():
		return
	projectiles.clear()
	cancel_leap_aim()

	if current_room >= 4:
		phase = RunPhase.VICTORY
		var upgrade := 1
		if run_elapsed <= 150.0:
			upgrade = 3
		elif run_elapsed <= 210.0:
			upgrade = 2
		var valor_earned := GameData.record_run_result(true, key_level, upgrade, 4, run_elapsed)
		var dropped_legendary := GameData.unlock_random_locked_legendary()
		var boss_info := GameData.get_boss_variant_for_key(key_level)
		SfxManager.play("legendary_drop" if not dropped_legendary.is_empty() else "avatar", 0.02, 2.5)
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
			"dropped_legendary": dropped_legendary,
			"valor_earned": valor_earned,
			"valor_total": GameData.valor_points,
			"highest_key": GameData.highest_key_cleared,
			"boss_name": str(boss_info["name"]),
			"max_combo": max_combo,
			"max_style_grade": max_style_grade,
		})
	else:
		phase = RunPhase.ANIMA_SELECT
		var choices := GameData.pick_random_anima(warrior.anima_ids, 3)
		anima_choice_requested.emit(choices)

func _trigger_defeat() -> void:
	if phase == RunPhase.DEFEAT:
		return
	phase = RunPhase.DEFEAT
	cancel_leap_aim()
	var valor_earned := GameData.record_run_result(false, key_level, 0, current_room, run_elapsed)
	run_defeat.emit({
		"key_level": key_level,
		"room": current_room,
		"elapsed": run_elapsed,
		"kills": stat_kills,
		"interrupts": stat_interrupts,
		"perfect_reflects": stat_perfect_reflects,
		"executes": stat_executes,
		"valor_earned": valor_earned,
		"valor_total": GameData.valor_points,
		"highest_key": GameData.highest_key_cleared,
		"max_combo": max_combo,
		"max_style_grade": max_style_grade,
	})

# ======================== 镜头与特效辅助 ========================

func _update_vfx_and_text(dt: float) -> void:
	var next_vfx: Array[VfxItem] = []
	for v in vfx_items:
		if v.update(dt):
			next_vfx.append(v)
	vfx_items = next_vfx

	var next_txt: Array[FloatingTextItem] = []
	for t in floating_texts:
		if t.update(dt):
			next_txt.append(t)
	floating_texts = next_txt

func _update_camera(dt: float) -> void:
	var desired_pos := warrior.pos + Vector2(0.0, -72.0)
	cam_pos = cam_pos.lerp(desired_pos, clampf(dt * 7.5, 0.0, 1.0))

	if warrior.state == WarriorEntity.State.BLADESTORM:
		target_cam_zoom = 0.88
	elif warrior.state == WarriorEntity.State.EXECUTING:
		target_cam_zoom = 1.07
	elif is_aiming_leap:
		target_cam_zoom = 0.90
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
		var spd := randf_range(95.0, 260.0)
		vfx_items.append(VfxItem.make_spark(p_pos, Vector2(cos(ang), sin(ang)) * spd, col, randf_range(2.5, 5.0), randf_range(0.22, 0.38)))

func _spawn_floating_text(p_pos: Vector2, p_text: String, p_color: Color, p_size: int = 18, p_life: float = 0.85, p_pop: float = 1.35) -> void:
	floating_texts.append(FloatingTextItem.new(p_pos, p_text, p_color, p_size, p_life, p_pop))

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

# ======================== 2.5D 程序化渲染 ========================

func _world_to_screen(world_pos: Vector2) -> Vector2:
	var viewport_center := Vector2(GameData.VIEWPORT_WIDTH * 0.5, GameData.VIEWPORT_HEIGHT * 0.44)
	var shake := Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity)) if shake_intensity > 0.2 else Vector2.ZERO
	return viewport_center + (world_pos - cam_pos) * cam_zoom + shake

func _draw() -> void:
	_draw_dungeon_floor()
	_draw_transition_arrows()
	_draw_hazards()
	_draw_enemy_telegraphs()
	_draw_destructibles()
	_draw_craters_and_afterimages()
	_draw_enemies()
	_draw_warrior()
	_draw_leap_aim_guide()
	_draw_projectiles()
	_draw_foreground_vfx()
	_draw_enemy_overhead_bars()
	_draw_floating_texts()
	_draw_power_auras()
	_draw_screen_overlays()

func _draw_dungeon_floor() -> void:
	var vp := Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.05, 0.04, 0.07))

	for r_idx in range(1, 5):
		var cy := -float(r_idx - 1) * GameData.ROOM_LENGTH
		var y_top := cy - GameData.ROOM_LENGTH * 0.5
		var y_bot := cy + GameData.ROOM_LENGTH * 0.5
		var tl := _world_to_screen(Vector2(-GameData.ARENA_HALF_WIDTH, y_top))
		var br := _world_to_screen(Vector2(GameData.ARENA_HALF_WIDTH, y_bot))
		var rect := Rect2(tl, br - tl)
		if rect.end.y < -80 or rect.position.y > vp.y + 80:
			continue

		# 底层石板基底
		var base_col := Color(0.14, 0.11, 0.14) if r_idx == 4 else Color(0.12, 0.11, 0.14)
		draw_rect(rect, base_col)

		# 确定性石砖明暗拼接纹理（无闪烁）
		var tile_sz := 64.0
		var cols := int(ceil((GameData.ARENA_HALF_WIDTH * 2.0) / tile_sz))
		var rows := int(ceil(GameData.ROOM_LENGTH / tile_sz))
		for row in range(rows):
			for col_i in range(cols):
				var tx := -GameData.ARENA_HALF_WIDTH + float(col_i) * tile_sz
				var ty := y_top + float(row) * tile_sz
				var h := fmod(absf(sin(float(col_i * 19 + row * 37 + r_idx * 53)) * 43758.5), 1.0)
				if h > 0.55:
					var t_tl := _world_to_screen(Vector2(tx + 2.0, ty + 2.0))
					var t_br := _world_to_screen(Vector2(minf(tx + tile_sz - 2.0, GameData.ARENA_HALF_WIDTH), minf(ty + tile_sz - 2.0, y_bot)))
					draw_rect(Rect2(t_tl, t_br - t_tl), Color(1.0, 0.96, 0.92, (h - 0.55) * 0.07))

		# 石砖缝隙线
		var gx := -GameData.ARENA_HALF_WIDTH + tile_sz
		while gx < GameData.ARENA_HALF_WIDTH:
			draw_line(_world_to_screen(Vector2(gx, y_top)), _world_to_screen(Vector2(gx, y_bot)), Color(0.07, 0.06, 0.09, 0.72), 1.5)
			gx += tile_sz
		var gy := y_top
		while gy <= y_bot:
			draw_line(_world_to_screen(Vector2(-GameData.ARENA_HALF_WIDTH, gy)), _world_to_screen(Vector2(GameData.ARENA_HALF_WIDTH, gy)), Color(0.07, 0.06, 0.09, 0.72), 1.5)
			gy += tile_sz

		# Boss 房中央皇家猩红地毯 + 金边纹饰
		if r_idx == 4:
			var c_tl := _world_to_screen(Vector2(-58.0, y_top + 60.0))
			var c_br := _world_to_screen(Vector2(58.0, y_bot - 40.0))
			draw_rect(Rect2(c_tl, c_br - c_tl), Color(0.36, 0.08, 0.12, 0.78))
			draw_rect(Rect2(c_tl, c_br - c_tl), Color(0.88, 0.68, 0.24, 0.65), false, 3.0)
			var boss_ring := _world_to_screen(Vector2(0.0, cy - 80.0))
			draw_arc(boss_ring, 96.0 * cam_zoom, 0.0, TAU, 36, Color(0.92, 0.24, 0.28, 0.28), 3.0)

		# 立体石墙垛（左右厚重护墙）
		var wall_w := 18.0 * cam_zoom
		draw_rect(Rect2(Vector2(rect.position.x - wall_w, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.22, 0.19, 0.25))
		draw_rect(Rect2(Vector2(rect.end.x, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.22, 0.19, 0.25))
		draw_line(rect.position, Vector2(rect.position.x, rect.end.y), Color(0.42, 0.36, 0.46), 3.5)
		draw_line(Vector2(rect.end.x, rect.position.y), rect.end, Color(0.42, 0.36, 0.46), 3.5)

		# 动态火把柱 + 多层暖色摇曳光晕 + 上升火星
		var flicker := 1.0 + sin(_torch_phase * 1.3 + float(r_idx)) * 0.13
		for side in [-1.0, 1.0]:
			for ty_off in [-180.0, 0.0, 180.0]:
				var tp := _world_to_screen(Vector2(side * (GameData.ARENA_HALF_WIDTH - 2.0), cy + ty_off))
				draw_circle(tp, 74.0 * cam_zoom * flicker, Color(1.0, 0.46, 0.14, 0.06))
				draw_circle(tp, 42.0 * cam_zoom * flicker, Color(1.0, 0.58, 0.18, 0.12))
				draw_circle(tp, 11.0 * cam_zoom, Color(0.28, 0.22, 0.26))
				draw_circle(tp, 7.5 * cam_zoom * flicker, Color(1.0, 0.58, 0.16))
				draw_circle(tp, 3.8 * cam_zoom, Color(1.0, 0.94, 0.65))
				# 缓慢飘升的火星粒子
				var ember_t := fmod(_torch_phase * 0.22 + absf(ty_off) * 0.01 + (0.4 if side > 0 else 0.0), 1.0)
				var ember_pos := tp + Vector2(sin(_torch_phase + ty_off) * 7.0, -ember_t * 36.0 * cam_zoom)
				draw_circle(ember_pos, 2.2 * cam_zoom, Color(1.0, 0.78, 0.28, (1.0 - ember_t) * 0.85))

		# 房间北侧铁栅门（通关亮起翡翠符文敞开）
		if r_idx < 4:
			var g1 := _world_to_screen(Vector2(-74.0, y_top))
			var g2 := _world_to_screen(Vector2(74.0, y_top))
			var gate_open := r_idx < current_room
			draw_circle(g1, 9.0 * cam_zoom, Color(0.32, 0.28, 0.36))
			draw_circle(g2, 9.0 * cam_zoom, Color(0.32, 0.28, 0.36))
			if gate_open:
				draw_line(g1, g2, Color(0.30, 0.92, 0.58, 0.45), 6.0 * cam_zoom)
			else:
				draw_line(g1, g2, Color(0.75, 0.22, 0.24, 0.92), 8.0 * cam_zoom)
				for bar_i in range(5):
					var bp := g1.lerp(g2, float(bar_i + 1) / 6.0)
					draw_circle(bp, 3.5 * cam_zoom, Color(0.95, 0.72, 0.30))

func _draw_transition_arrows() -> void:
	if phase != RunPhase.TRANSITIONING:
		return
	for i in range(4):
		var wy := warrior.pos.y - 70.0 - float(i) * 56.0
		var sp := _world_to_screen(Vector2(0.0, wy))
		var pulse := 0.35 + 0.55 * absf(sin(_torch_phase * 1.4 - float(i) * 0.8))
		var col := Color(0.36, 0.96, 0.62, pulse)
		draw_line(sp + Vector2(-20, 10), sp + Vector2(0, -10), col, 4.0)
		draw_line(sp + Vector2(20, 10), sp + Vector2(0, -10), col, 4.0)

func _draw_hazards() -> void:
	for h in hazards:
		match h.kind:
			HazardEntity.Kind.LAVA_LINE:
				var p1 := _world_to_screen(h.pos)
				var p2 := _world_to_screen(h.end_pos)
				draw_line(p1, p2, Color(1.0, 0.32, 0.10, 0.45), 34.0 * cam_zoom)
				draw_line(p1, p2, Color(1.0, 0.72, 0.18, 0.85), 12.0 * cam_zoom)
			HazardEntity.Kind.FIRE_RING:
				var c := _world_to_screen(h.pos)
				var r := h.radius * cam_zoom
				draw_circle(c, r, Color(1.0, 0.36, 0.10, 0.18))
				draw_arc(c, r, 0.0, TAU, 36, Color(1.0, 0.62, 0.16, 0.85), 5.0 * cam_zoom)
			HazardEntity.Kind.BLOOD_POOL:
				var c := _world_to_screen(h.pos)
				var r := h.radius * cam_zoom
				draw_circle(c, r, Color(0.75, 0.08, 0.18, 0.36))
				draw_arc(c, r, 0.0, TAU, 28, Color(0.95, 0.20, 0.30, 0.8), 3.0 * cam_zoom)
			HazardEntity.Kind.DELAYED_QUAKE:
				var c := _world_to_screen(h.pos)
				var r := h.radius * cam_zoom
				draw_arc(c, r, 0.0, TAU, 32, Color(1.0, 0.65, 0.20, 0.55), 3.0 * cam_zoom)
			HazardEntity.Kind.VOLCANO_PLUME:
				var c := _world_to_screen(h.pos)
				var r := h.radius * cam_zoom
				var prog := clampf(1.0 - (h.life / maxf(0.01, h.max_life)), 0.0, 1.0)
				draw_circle(c, r, Color(1.0, 0.30, 0.10, 0.16))
				draw_circle(c, r * prog, Color(1.0, 0.42, 0.12, 0.42))
				draw_arc(c, r, 0.0, TAU, 32, Color(1.0, 0.60, 0.18, 0.95), 3.5 * cam_zoom)

func _draw_enemy_telegraphs() -> void:
	for e in _get_alive_enemies():
		if not e.is_telegraphing:
			continue
		var c := _world_to_screen(e.telegraph_pos)
		var max_r := e.telegraph_radius * cam_zoom
		var prog := clampf(e.telegraph_elapsed / e.telegraph_duration, 0.0, 1.0)
		draw_circle(c, max_r, Color(0.95, 0.16, 0.18, 0.16))
		draw_circle(c, max_r * prog, Color(0.98, 0.22, 0.22, 0.34))
		draw_arc(c, max_r, 0.0, TAU, 36, Color(1.0, 0.30, 0.28, 0.95), 3.5 * cam_zoom)

func _draw_destructibles() -> void:
	for d in destructibles:
		if d.broken:
			continue
		var sp := _world_to_screen(d.pos)
		var r := d.radius * cam_zoom
		draw_circle(sp + Vector2(0, 6.0 * cam_zoom), r * 0.9, Color(0, 0, 0, 0.35))
		if d.kind == DestructibleEntity.Kind.BARREL:
			draw_circle(sp, r, Color(0.54, 0.34, 0.18))
			draw_arc(sp, r, 0.0, TAU, 16, Color(0.30, 0.18, 0.10), 2.5)
		else:
			draw_circle(sp, r, Color(0.32, 0.28, 0.34))
			draw_circle(sp, r * 0.58, Color(1.0, 0.58, 0.16))

func _draw_craters_and_afterimages() -> void:
	for v in vfx_items:
		var a := 1.0 - v.progress()
		if v.kind == VfxItem.Kind.CRATER:
			var c := _world_to_screen(v.pos)
			var r := v.radius * cam_zoom
			draw_circle(c, r * 0.85, Color(0.05, 0.04, 0.05, a * 0.45))
			for i in range(6):
				var ang := float(i) * (TAU / 6.0) + 0.3
				draw_line(c, c + Vector2(cos(ang), sin(ang)) * r * 0.92, Color(0.98, 0.48, 0.18, a * 0.7), 2.5)
		elif v.kind == VfxItem.Kind.AFTERIMAGE:
			var c := _world_to_screen(v.pos)
			var col := v.color
			col.a = a * 0.55
			draw_circle(c, v.radius * cam_zoom, col)

func _draw_enemies() -> void:
	var threshold := warrior.get_execute_threshold()
	var free_exec := warrior.free_execute_timer > 0.0
	for e in _get_alive_enemies():
		var bob := sin(_torch_phase * 2.0 + float(e.id)) * 2.2 * cam_zoom
		var sp := _world_to_screen(e.pos) + Vector2(0.0, bob)
		var ground_sp := _world_to_screen(e.pos)
		var r := e.radius * cam_zoom

		# 地面阴影
		draw_circle(ground_sp + Vector2(0, 7.0 * cam_zoom), r * 0.96, Color(0, 0, 0, 0.44))

		# 法师读条脚下旋转符文法阵
		if e.is_casting and e.cast_interruptible:
			var c_ang := _torch_phase * 1.4
			draw_arc(ground_sp, r * 1.55, c_ang, c_ang + 4.4, 24, Color(1.0, 0.84, 0.16, 0.78), 2.8)

		if free_exec or e.is_executable(threshold):
			var pulse := 1.0 + sin(_torch_phase * 2.0) * 0.12
			draw_arc(ground_sp, (r + 8.0 * cam_zoom) * pulse, 0.0, TAU, 24, Color(1.0, 0.16, 0.24, 0.95), 3.0)

		if e.bolster_stacks > 0:
			draw_arc(ground_sp, r + 6.0 * cam_zoom, 0.0, TAU, 20, Color(1.0, 0.62, 0.16, 0.85), 2.5)
		if e.sunder_timer > 0.0:
			draw_arc(ground_sp, r + 4.0 * cam_zoom, 0.0, TAU, 20, Color(1.0, 0.72, 0.20, 0.85), 2.2)
		if e.slow_timer > 0.0:
			draw_arc(ground_sp, r + 2.0 * cam_zoom, 0.0, TAU, 18, Color(0.38, 0.88, 1.0, 0.85), 2.0)

		var body_col := Color.WHITE if e.hit_flash > 0.0 else e.get_body_color()
		var dir := Vector2(cos(e.facing_angle), sin(e.facing_angle))
		var perp := Vector2(-dir.y, dir.x)

		# 身体与装甲细节
		draw_circle(sp, r, body_col)
		draw_circle(sp + Vector2(-r * 0.24, -r * 0.24), r * 0.42, Color(1, 1, 1, 0.14))
		draw_arc(sp, r, 0.0, TAU, 24, Color(0.10, 0.07, 0.10), 2.5)

		match e.archetype:
			EnemyEntity.Archetype.BOSS:
				# Boss 脚下威压光环 + 专属形态
				draw_arc(ground_sp, r * 1.25, 0.0, TAU, 28, Color(body_col.r, body_col.g, body_col.b, 0.38), 3.0)
				match e.boss_variant:
					"flame_weaver":
						draw_circle(sp, r * 0.56, Color(0.28, 0.10, 0.14))
						draw_arc(sp, r * 0.65, 0.0, TAU, 20, Color(1.0, 0.88, 0.30), 3.2)
						for orb_i in range(3):
							var oa := _torch_phase * 0.9 + float(orb_i) * (TAU / 3.0)
							var op := sp + Vector2(cos(oa), sin(oa)) * (r * 1.45)
							draw_circle(op, 12.0 * cam_zoom, Color(1.0, 0.48, 0.12, 0.28))
							draw_circle(op, 7.0 * cam_zoom, Color(1.0, 0.56, 0.14))
							draw_circle(op, 3.5 * cam_zoom, Color(1.0, 0.96, 0.72))
					"patchwerk":
						draw_circle(sp + perp * r * 0.76, r * 0.40, Color(0.42, 0.82, 0.34))
						draw_circle(sp - perp * r * 0.76, r * 0.40, Color(0.42, 0.82, 0.34))
						draw_line(sp - perp * r * 0.4, sp + perp * r * 0.4, Color(0.14, 0.22, 0.12), 3.0)
						draw_line(sp + perp * r * 0.5, sp + perp * r * 0.5 + dir * r * 1.50, Color(0.84, 0.88, 0.82), 8.0 * cam_zoom)
						draw_line(sp - perp * r * 0.5, sp - perp * r * 0.5 + dir * r * 1.50, Color(0.84, 0.88, 0.82), 8.0 * cam_zoom)
					_:
						draw_circle(sp + perp * r * 0.75, r * 0.38, Color(0.95, 0.78, 0.32))
						draw_circle(sp - perp * r * 0.75, r * 0.38, Color(0.95, 0.78, 0.32))
						# 黑曜王冠双角
						draw_line(sp + perp * r * 0.32, sp + perp * r * 0.72 - dir * r * 0.55, Color(0.95, 0.88, 0.70), 4.0 * cam_zoom)
						draw_line(sp - perp * r * 0.32, sp - perp * r * 0.72 - dir * r * 0.55, Color(0.95, 0.88, 0.70), 4.0 * cam_zoom)
						draw_line(sp, sp + dir * r * 1.55, Color(0.92, 0.25, 0.32), 7.5 * cam_zoom)
			EnemyEntity.Archetype.ELITE:
				draw_circle(sp + perp * r * 0.74, r * 0.38, Color(0.42, 0.22, 0.18))
				draw_circle(sp - perp * r * 0.74, r * 0.38, Color(0.42, 0.22, 0.18))
				var maul_tip := sp + dir * r * 1.45
				draw_line(sp, maul_tip, Color(0.68, 0.62, 0.58), 5.0 * cam_zoom)
				draw_circle(maul_tip, 8.5 * cam_zoom, Color(1.0, 0.38, 0.22) if e.is_telegraphing else Color(0.56, 0.52, 0.56))
			EnemyEntity.Archetype.CASTER:
				# 尖顶兜帽 + 发光法杖
				draw_circle(sp, r * 0.62, Color(0.26, 0.14, 0.44))
				var staff_tip := sp + dir * r * 1.15
				draw_line(sp + perp * r * 0.4, staff_tip, Color(0.55, 0.38, 0.24), 3.2 * cam_zoom)
				draw_circle(staff_tip, 9.5 * cam_zoom, Color(1.0, 0.78, 0.20, 0.30) if e.is_casting else Color(0.72, 0.45, 1.0, 0.25))
				draw_circle(staff_tip, 5.5 * cam_zoom, Color(1.0, 0.86, 0.26) if e.is_casting else Color(0.76, 0.52, 1.0))
			_:
				# 兽人小兵双肩与锯齿斧
				draw_circle(sp + perp * r * 0.65, r * 0.30, Color(0.36, 0.46, 0.22))
				draw_circle(sp - perp * r * 0.65, r * 0.30, Color(0.36, 0.46, 0.22))
				draw_line(sp, sp + dir * r * 1.28, Color(0.84, 0.82, 0.78), 4.0 * cam_zoom)

		# 发光双眼
		var eye_col := Color(1.0, 0.88, 0.24) if e.archetype == EnemyEntity.Archetype.BOSS else Color(1.0, 0.36, 0.26)
		draw_circle(sp + dir * r * 0.42 + perp * r * 0.22, 2.2 * cam_zoom, eye_col)
		draw_circle(sp + dir * r * 0.42 - perp * r * 0.22, 2.2 * cam_zoom, eye_col)

		if e.stun_timer > 0.0:
			draw_arc(sp + Vector2(0, -r - 8.0), 8.0, 0.0, TAU, 12, Color(1.0, 0.92, 0.25), 2.5)
		elif e.fear_timer > 0.0:
			draw_arc(sp + Vector2(0, -r - 8.0), 8.0, 0.0, TAU, 12, Color(0.85, 0.28, 0.95), 2.5)

func _draw_warrior() -> void:
	if warrior.state == WarriorEntity.State.DEAD:
		return
	var ground_sp := _world_to_screen(warrior.pos)
	var walk_bob := (sin(_torch_phase * 2.6) * 2.5 * cam_zoom) if (warrior.state == WarriorEntity.State.AUTO_ADVANCE or phase == RunPhase.TRANSITIONING) else 0.0
	var sp := ground_sp + Vector2(0.0, -warrior.leap_height * cam_zoom + walk_bob)
	var r := warrior.get_current_radius() * cam_zoom

	var shadow_scale := clampf(1.0 - warrior.leap_height / 240.0, 0.45, 1.0)
	draw_circle(ground_sp + Vector2(0, 7.0 * cam_zoom), r * shadow_scale, Color(0, 0, 0, 0.50))

	# 影之哀伤环绕灵魂碎片
	if warrior.weapon_id == "shadowmourne" and warrior.shadowmourne_stacks > 0:
		for i in range(warrior.shadowmourne_stacks):
			var ang := _torch_phase * 0.7 + float(i) * (TAU / 10.0)
			var orb := sp + Vector2(cos(ang), sin(ang)) * (r * 1.68)
			draw_circle(orb, 7.5 * cam_zoom, Color(0.78, 0.30, 1.0, 0.25))
			draw_circle(orb, 4.0 * cam_zoom, Color(0.86, 0.46, 1.0, 0.95))

	if warrior.is_avatar_active():
		var pulse := 1.0 + sin(_torch_phase * 2.5) * 0.08
		draw_circle(sp, r * 1.72 * pulse, Color(1.0, 0.62, 0.14, 0.24))
		draw_arc(sp, r * 1.50 * pulse, 0.0, TAU, 28, Color(1.0, 0.88, 0.28, 0.95), 3.8)

	if warrior.state == WarriorEntity.State.BLADESTORM:
		var bs_r := warrior.get_bladestorm_radius() * cam_zoom
		var bs_col := Color(1.0, 0.68, 0.16) if warrior.bladestorm_overloaded else Color(0.95, 0.88, 0.65)
		draw_circle(sp, bs_r, Color(bs_col.r, bs_col.g, bs_col.b, 0.14))
		for i in range(3):
			var a0 := warrior.spin_angle + float(i) * (TAU / 3.0)
			draw_arc(sp, bs_r * 0.88, a0, a0 + 1.35, 18, Color(bs_col.r, bs_col.g, bs_col.b, 0.94), 7.5 * cam_zoom)
			draw_arc(sp, bs_r * 0.62, a0 + 0.4, a0 + 1.4, 14, Color(1.0, 0.95, 0.82, 0.68), 4.2 * cam_zoom)

	var dir := Vector2(cos(warrior.facing_angle), sin(warrior.facing_angle))
	var perp := Vector2(-dir.y, dir.x)
	var cape_col := Color(0.20, 0.46, 0.82) if warrior.spec_id == "prot" else (Color(0.86, 0.22, 0.14) if warrior.spec_id == "fury" else Color(0.75, 0.14, 0.18))
	var sway := sin(_torch_phase * 2.1) * 4.5 * cam_zoom
	var cape := PackedVector2Array([
		sp + perp * r * 0.68,
		sp - perp * r * 0.68,
		sp - dir * r * 1.62 - perp * (r * 0.38 - sway),
		sp - dir * r * 1.62 + perp * (r * 0.38 + sway),
	])
	draw_colored_polygon(cape, cape_col.darkened(0.25))
	var inner_cape := PackedVector2Array([
		sp + perp * r * 0.50,
		sp - perp * r * 0.50,
		sp - dir * r * 1.38 - perp * (r * 0.25 - sway * 0.7),
		sp - dir * r * 1.38 + perp * (r * 0.25 + sway * 0.7),
	])
	draw_colored_polygon(inner_cape, cape_col)

	var base_armor := Color(0.24, 0.36, 0.52) if warrior.spec_id == "prot" else (Color(0.38, 0.24, 0.24) if warrior.spec_id == "fury" else Color(0.28, 0.34, 0.44))
	var body_col := Color.WHITE if warrior.hit_flash > 0.0 else (Color(0.95, 0.72, 0.28) if warrior.is_avatar_active() else base_armor)
	var trim_col := Color(0.45, 0.85, 1.0) if warrior.spec_id == "prot" else Color(0.92, 0.74, 0.32)

	# 立体肩甲 + 主战甲 + 金属高光
	draw_circle(sp + perp * r * 0.82, r * 0.44, cape_col.lightened(0.08))
	draw_arc(sp + perp * r * 0.82, r * 0.44, 0.0, TAU, 16, trim_col, 2.2)
	draw_circle(sp - perp * r * 0.82, r * 0.44, cape_col.lightened(0.08))
	draw_arc(sp - perp * r * 0.82, r * 0.44, 0.0, TAU, 16, trim_col, 2.2)

	draw_circle(sp, r, body_col)
	draw_circle(sp + Vector2(-r * 0.24, -r * 0.24), r * 0.46, Color(1, 1, 1, 0.16))
	draw_arc(sp, r, 0.0, TAU, 24, trim_col, 3.0)

	# 三系战盔双角 / 骑士羽饰与目镜光
	draw_circle(sp, r * 0.58, body_col.darkened(0.18))
	draw_line(sp + dir * r * 0.38 - perp * r * 0.28, sp + dir * r * 0.38 + perp * r * 0.28, Color(1.0, 0.90, 0.45) if warrior.is_avatar_active() else Color(0.55, 0.94, 1.0), 3.0 * cam_zoom)
	if warrior.spec_id == "arms" or warrior.spec_id == "fury":
		var horn_col := Color(1.0, 0.62, 0.20) if warrior.spec_id == "fury" else Color(0.95, 0.88, 0.68)
		draw_line(sp + perp * r * 0.35, sp + perp * r * 0.78 - dir * r * 0.35, horn_col, 3.5 * cam_zoom)
		draw_line(sp - perp * r * 0.35, sp - perp * r * 0.78 - dir * r * 0.35, horn_col, 3.5 * cam_zoom)

	# 三系专属武器 + 传奇武器精细轮廓（风剑双叉 / 橙斧巨斧 / 裂地熔岩锤）
	var blade_col := Color(0.55, 0.94, 1.0) if warrior.weapon_id == "thunderfury" else (Color(0.84, 0.48, 1.0) if warrior.weapon_id == "shadowmourne" else (Color(1.0, 0.62, 0.26) if warrior.weapon_id == "earthshaker" else Color(0.92, 0.94, 0.98)))
	var sword_angle := warrior.spin_angle if warrior.state == WarriorEntity.State.BLADESTORM else (warrior.facing_angle + (0.65 if warrior.swing_anim_timer > 0.0 else -0.45))
	var sdir := Vector2(cos(sword_angle), sin(sword_angle))
	if warrior.spec_id == "fury":
		var sdir2 := Vector2(cos(sword_angle + 1.15), sin(sword_angle + 1.15))
		_draw_sculpted_weapon(sp, sdir, r * 1.98, blade_col, 5.5 * cam_zoom)
		_draw_sculpted_weapon(sp, sdir2, r * 1.98, blade_col, 5.5 * cam_zoom)
	elif warrior.spec_id == "prot":
		_draw_sculpted_weapon(sp, sdir, r * 1.88, blade_col, 5.5 * cam_zoom)
		var shield_c := sp + dir * r * 0.88 - perp * r * 0.68
		draw_circle(shield_c, r * 0.60, Color(0.18, 0.44, 0.78))
		draw_circle(shield_c, r * 0.30, Color(0.95, 0.80, 0.32))
		draw_arc(shield_c, r * 0.60, 0.0, TAU, 16, Color(0.95, 0.82, 0.36), 3.2)
	else:
		_draw_sculpted_weapon(sp, sdir, r * 2.30, blade_col, 7.2 * cam_zoom)

	if warrior.shield_hp > 0.0:
		draw_arc(sp, r * 1.28, 0.0, TAU, 24, Color(0.45, 0.85, 1.0, 0.85), 3.0)

	if warrior.is_reflecting():
		var perfect := warrior.is_perfect_reflect()
		var s_col := Color(0.45, 0.98, 1.0, 0.95) if perfect else Color(0.35, 0.72, 1.0, 0.65)
		draw_circle(sp, r * 1.48, Color(s_col.r, s_col.g, s_col.b, 0.16))
		draw_arc(sp, r * 1.48, 0.0, TAU, 28, s_col, (5.5 if perfect else 3.0) * cam_zoom)

func _draw_sculpted_weapon(sp: Vector2, sdir: Vector2, length: float, blade_col: Color, width: float) -> void:
	var sperp := Vector2(-sdir.y, sdir.x)
	var base := sp + sdir * (length * 0.18)
	var tip := sp + sdir * length
	draw_line(base, tip, blade_col, width)
	# 护手
	var guard := sp + sdir * (length * 0.28)
	draw_line(guard - sperp * 9.5, guard + sperp * 9.5, Color(0.95, 0.78, 0.30), 4.0)
	if warrior.weapon_id == "thunderfury":
		# 风剑标志性分叉电光双刃
		var mid := sp + sdir * (length * 0.65)
		draw_line(mid, tip + sperp * 6.5, Color(0.68, 0.98, 1.0), 3.0)
		draw_line(mid, tip - sperp * 6.5, Color(0.68, 0.98, 1.0), 3.0)
	elif warrior.weapon_id == "shadowmourne":
		# 影之哀伤宽阔紫黑双刃斧头
		var head := sp + sdir * (length * 0.82)
		draw_circle(head + sperp * 8.0, 7.5 * cam_zoom, Color(0.72, 0.32, 0.98))
		draw_circle(head - sperp * 8.0, 7.5 * cam_zoom, Color(0.72, 0.32, 0.98))
	elif warrior.weapon_id == "earthshaker":
		# 裂地战锤炽热锤头
		var head := sp + sdir * (length * 0.86)
		draw_line(head - sperp * 12.0, head + sperp * 12.0, Color(1.0, 0.56, 0.18), 9.0 * cam_zoom)

func _draw_leap_aim_guide() -> void:
	if not is_aiming_leap:
		return
	var p0 := _world_to_screen(warrior.pos)
	var p1 := _world_to_screen(leap_aim_world_pos)
	var r := GameData.LEAP_RADIUS * cam_zoom

	var col := Color(0.68, 0.70, 0.76, 0.85) if leap_aim_canceled else Color(0.38, 1.0, 0.58, 0.95)
	var fill_col := Color(0.45, 0.45, 0.52, 0.18) if leap_aim_canceled else Color(0.28, 0.95, 0.52, 0.18)

	var prev := p0
	for i in range(1, 13):
		var t := float(i) / 12.0
		var pt := p0.lerp(p1, t) + Vector2(0.0, -sin(t * PI) * 85.0 * cam_zoom)
		draw_line(prev, pt, col, 3.0)
		prev = pt

	draw_circle(p1, r, fill_col)
	draw_arc(p1, r, 0.0, TAU, 36, col, 3.5)
	draw_circle(p1, 6.0, col)
	if leap_aim_canceled and _default_font != null:
		draw_string(_default_font, p1 + Vector2(-70, 6), "松手取消大跳", HORIZONTAL_ALIGNMENT_CENTER, 140.0, 16, Color(0.95, 0.95, 0.98))

func _draw_projectiles() -> void:
	for p in projectiles:
		var sp := _world_to_screen(p.pos)
		var r := p.radius * cam_zoom
		if p.is_axe:
			var a := p.spin_angle
			var d := Vector2(cos(a), sin(a)) * r * 1.35
			draw_line(sp - d, sp + d, Color(0.95, 0.80, 0.30), 5.0 * cam_zoom)
			draw_arc(sp, r, a, a + 2.2, 10, Color(1.0, 0.94, 0.72), 4.0 * cam_zoom)
		else:
			draw_circle(sp, r * 1.45, Color(p.color.r, p.color.g, p.color.b, 0.28))
			draw_circle(sp, r, p.color)
			draw_circle(sp, r * 0.45, Color(1.0, 0.96, 0.86))

func _draw_foreground_vfx() -> void:
	for v in vfx_items:
		var prog := v.progress()
		var a := 1.0 - prog
		match v.kind:
			VfxItem.Kind.SLASH_ARC:
				var c := _world_to_screen(v.pos)
				var col := v.color
				col.a = a * 0.95
				draw_arc(c, v.radius * cam_zoom, v.angle - v.arc_span * 0.5, v.angle + v.arc_span * 0.5, 18, col, v.line_width * a * cam_zoom)
			VfxItem.Kind.SHOCKWAVE:
				var c := _world_to_screen(v.pos)
				var rr := lerpf(v.radius, v.max_radius, prog) * cam_zoom
				var col := v.color
				col.a = a * 0.92
				draw_arc(c, rr, 0.0, TAU, 32, col, maxf(1.5, v.line_width * a * cam_zoom))
			VfxItem.Kind.EXECUTE_SLASH:
				var p1 := _world_to_screen(v.pos)
				var p2 := _world_to_screen(v.end_pos)
				draw_line(p1, p2, Color(1.0, 0.16, 0.24, a), v.line_width * a)
				draw_line(p1, p2, Color(1.0, 0.90, 0.90, a * 0.85), v.line_width * 0.35 * a)
			VfxItem.Kind.LIGHTNING_ARC:
				var p1 := _world_to_screen(v.pos)
				var p2 := _world_to_screen(v.end_pos)
				var mid := p1.lerp(p2, 0.5) + Vector2(randf_range(-16, 16), randf_range(-16, 16))
				draw_line(p1, mid, Color(0.40, 0.92, 1.0, a), 5.0 * a)
				draw_line(mid, p2, Color(0.40, 0.92, 1.0, a), 5.0 * a)
				draw_line(p1, mid, Color(0.92, 0.98, 1.0, a), 2.0 * a)
				draw_line(mid, p2, Color(0.92, 0.98, 1.0, a), 2.0 * a)
			VfxItem.Kind.SPARK:
				var c := _world_to_screen(v.pos)
				var col := v.color
				col.a = a
				draw_circle(c, v.radius * a * cam_zoom, col)

func _draw_enemy_overhead_bars() -> void:
	for e in _get_alive_enemies():
		var sp := _world_to_screen(e.pos)
		var r := e.radius * cam_zoom
		var bw := (66.0 if e.archetype == EnemyEntity.Archetype.BOSS else (46.0 if e.archetype == EnemyEntity.Archetype.ELITE else 34.0))
		var bh := 6.0 if e.archetype == EnemyEntity.Archetype.BOSS else 5.0
		var bar_pos := Vector2(sp.x - bw * 0.5, sp.y - r - 14.0)

		draw_rect(Rect2(bar_pos - Vector2(1, 1), Vector2(bw + 2, bh + 2)), Color(0.05, 0.04, 0.06, 0.85))
		var ratio := e.hp_ratio()
		var hp_col := Color(1.0, 0.16, 0.26) if e.is_executable(warrior.get_execute_threshold()) else Color(0.88, 0.26, 0.24)
		draw_rect(Rect2(bar_pos, Vector2(bw * ratio, bh)), hp_col)

		if e.is_casting:
			var cw := bw + 18.0
			var cpos := Vector2(sp.x - cw * 0.5, bar_pos.y - 12.0)
			var cprog := clampf(e.cast_elapsed / e.cast_duration, 0.0, 1.0)
			draw_rect(Rect2(cpos - Vector2(1, 1), Vector2(cw + 2, 9.0)), Color(0.08, 0.06, 0.04, 0.92))
			draw_rect(Rect2(cpos, Vector2(cw * cprog, 7.0)), Color(1.0, 0.84, 0.14))
			if _default_font != null:
				draw_string(_default_font, Vector2(sp.x - 42.0, cpos.y - 3.0), e.cast_name, HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color(1.0, 0.94, 0.42))

func _draw_floating_texts() -> void:
	if _default_font == null:
		return
	for t in floating_texts:
		var sp := _world_to_screen(t.pos)
		var col := t.color
		col.a = t.get_alpha()
		var sz := int(round(float(t.font_size) * t.get_scale()))
		var shadow := Color(0.05, 0.03, 0.04, col.a * 0.85)
		draw_string(_default_font, sp + Vector2(-98.0, 2.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 196.0, sz, shadow)
		draw_string(_default_font, sp + Vector2(-100.0, 0.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 200.0, sz, col)

func _draw_power_auras() -> void:
	# v0.2 魔兽式屏幕两侧弧形触发光效（不低头看按钮也能凭余光反应）
	if phase != RunPhase.FIGHTING or warrior.state == WarriorEntity.State.DEAD:
		return
	var cy := 410.0
	var breath := 0.55 + 0.35 * sin(_torch_phase * 1.8)

	# 1. 天神下凡 / 80 怒过载外侧金橙弧
	if warrior.is_avatar_active():
		_draw_side_arc(cy, 155.0, Color(1.0, 0.78, 0.18, 0.65 * breath + 0.25), 7.0)
	elif warrior.rage >= GameData.RAGE_OVERLOAD_THRESHOLD:
		_draw_side_arc(cy, 155.0, Color(1.0, 0.62, 0.14, 0.45 * breath), 5.0)

	# 2. 斩杀可用内侧猩红弧
	if find_execute_target() != null:
		_draw_side_arc(cy, 126.0, Color(1.0, 0.16, 0.26, 0.60 * breath + 0.20), 6.0)

	# 3. 盾反 / 精准弹反蓝金弧
	if warrior.is_reflecting() or warrior.recent_perfect_reflect_flash > 0.0:
		_draw_side_arc(cy, 140.0, Color(0.40, 0.92, 1.0, 0.70), 5.5)

func _draw_side_arc(cy: float, r: float, col: Color, width: float) -> void:
	# 左侧向右弯弧 & 右侧向左弯弧
	draw_arc(Vector2(170.0, cy), r, PI * 0.78, PI * 1.22, 18, col, width)
	draw_arc(Vector2(GameData.VIEWPORT_WIDTH - 170.0, cy), r, -PI * 0.22, PI * 0.22, 18, col, width)

func _draw_screen_overlays() -> void:
	var vp := Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	if screen_flash_alpha > 0.01:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(screen_flash_color.r, screen_flash_color.g, screen_flash_color.b, screen_flash_alpha))
	if execute_vignette > 0.01:
		var border := 26.0
		var col := Color(0.95, 0.10, 0.18, execute_vignette * 0.45)
		draw_rect(Rect2(0, 0, vp.x, border), col)
		draw_rect(Rect2(0, vp.y - border, vp.x, border), col)
		draw_rect(Rect2(0, 0, border, vp.y), col)
		draw_rect(Rect2(vp.x - border, 0, border, vp.y), col)
	if is_aiming_leap:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.06, 0.14, 0.18, 0.12))
