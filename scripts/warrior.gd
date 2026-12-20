class_name WarriorEntity
extends RefCounted

## 战士核心状态机：自动推进/三连斩 + 冲锋/大风车/大跳/盾反 + 动态连环斩杀 + 双资源系统

enum State {
	AUTO_ADVANCE,
	AUTO_ATTACK,
	CHARGING,
	BLADESTORM,
	LEAPING,
	EXECUTING,
	DEAD,
}

var state: State = State.AUTO_ADVANCE
var pos: Vector2 = Vector2.ZERO
var facing_angle: float = -PI * 0.5
var radius: float = 20.0

# 基础属性
var max_hp: float = GameData.BASE_MAX_HP
var hp: float = GameData.BASE_MAX_HP
var shield_hp: float = 0.0
var shield_timer: float = 0.0
var atk: float = GameData.BASE_ATK

# 双资源：怒气 (0~100) & 战意 (0~100 -> 天神下凡)
var rage: float = 35.0
var fury: float = 0.0
var combat_idle_timer: float = 0.0
var avatar_timer: float = 0.0

# 自动三连斩 / 致死重劈
var combo_step: int = 0
var attack_timer: float = 0.0
var swing_anim_timer: float = 0.0
var forced_mortal_strike: bool = false
var hit_flash: float = 0.0

# 技能冷却
var charge_cd: float = 0.0
var bladestorm_cd: float = 0.0
var leap_cd: float = 0.0
var reflect_cd: float = 0.0
var victory_rush_icd: float = 0.0

# 冲锋状态
var charge_target: EnemyEntity = null
var charge_start: Vector2 = Vector2.ZERO
var charge_dest: Vector2 = Vector2.ZERO
var charge_afterimage_acc: float = 0.0

# 大风车状态
var bladestorm_timer: float = 0.0
var bladestorm_tick_acc: float = 0.0
var bladestorm_axe_acc: float = 0.0
var bladestorm_overloaded: bool = false
var bladestorm_bonus_time: float = 0.0
var spin_angle: float = 0.0

# 大跳状态
var leap_start: Vector2 = Vector2.ZERO
var leap_dest: Vector2 = Vector2.ZERO
var leap_elapsed: float = 0.0
var leap_duration: float = GameData.LEAP_AIR_TIME
var leap_height: float = 0.0

# 盾反状态（可与平砍/移动并存，不打断手感）
var reflect_timer: float = 0.0
var reflect_elapsed: float = 0.0
var reflect_used_spell: bool = false
var free_execute_timer: float = 0.0

# 连环斩杀状态
var execute_chain_window: float = 0.0
var execute_chain_stacks: int = 0
var execute_anim_timer: float = 0.0

# 已获得的肉鸽心能词条 ID
var anima_ids: Array[String] = []

func reset_for_run(start_pos: Vector2, keep_anima: bool = false) -> void:
	state = State.AUTO_ADVANCE
	pos = start_pos
	facing_angle = -PI * 0.5
	max_hp = GameData.BASE_MAX_HP
	hp = max_hp
	shield_hp = 0.0
	shield_timer = 0.0
	atk = GameData.BASE_ATK
	rage = 40.0
	fury = 0.0
	combat_idle_timer = 0.0
	avatar_timer = 0.0
	combo_step = 0
	attack_timer = 0.0
	swing_anim_timer = 0.0
	forced_mortal_strike = false
	hit_flash = 0.0
	charge_cd = 0.0
	bladestorm_cd = 0.0
	leap_cd = 0.0
	reflect_cd = 0.0
	victory_rush_icd = 0.0
	bladestorm_timer = 0.0
	reflect_timer = 0.0
	reflect_elapsed = 0.0
	free_execute_timer = 0.0
	execute_chain_window = 0.0
	execute_chain_stacks = 0
	execute_anim_timer = 0.0
	leap_height = 0.0
	if not keep_anima:
		anima_ids.clear()

func has_anima(anima_id: String) -> bool:
	return anima_ids.has(anima_id)

func add_anima(anima_id: String) -> void:
	if not anima_ids.has(anima_id):
		anima_ids.append(anima_id)

func is_avatar_active() -> bool:
	return avatar_timer > 0.0

func is_reflecting() -> bool:
	return reflect_timer > 0.0

func is_perfect_reflect() -> bool:
	return reflect_timer > 0.0 and reflect_elapsed <= GameData.REFLECT_PERFECT_WINDOW

func is_airborne_invulnerable() -> bool:
	return state == State.LEAPING

func is_cc_immune() -> bool:
	return state == State.BLADESTORM or state == State.CHARGING or state == State.LEAPING or state == State.EXECUTING or is_avatar_active()

func get_current_radius() -> float:
	return radius * (GameData.AVATAR_SCALE if is_avatar_active() else 1.0)

func get_move_speed() -> float:
	var spd := GameData.BASE_MOVE_SPEED
	if state == State.BLADESTORM:
		spd *= 0.92
	if is_avatar_active():
		spd *= GameData.AVATAR_HASTE_MULT
	return spd

func get_attack_interval() -> float:
	var interval := GameData.BASE_ATTACK_INTERVAL
	if is_avatar_active():
		interval /= GameData.AVATAR_HASTE_MULT
	return interval

func get_crit_chance() -> float:
	var steps := floorf(rage / 10.0)
	var crit := GameData.BASE_CRIT_CHANCE + steps * GameData.RAGE_CRIT_PER_10
	if is_avatar_active():
		crit += 0.25
	return clampf(crit, 0.0, 0.95)

func get_execute_threshold() -> float:
	return 0.35 if has_anima("reaper_threshold") else GameData.EXECUTE_BASE_THRESHOLD

func add_rage(amount: float) -> void:
	rage = clampf(rage + amount, 0.0, GameData.MAX_RAGE)
	combat_idle_timer = 0.0

func spend_rage(amount: float) -> bool:
	if rage < amount:
		return false
	rage = maxf(0.0, rage - amount)
	combat_idle_timer = 0.0
	return true

func add_fury(amount: float) -> bool:
	if is_avatar_active():
		return false
	fury = clampf(fury + amount, 0.0, GameData.MAX_FURY)
	if fury >= GameData.MAX_FURY:
		fury = 0.0
		avatar_timer = GameData.AVATAR_DURATION
		return true
	return false

func tick_timers(dt: float, in_combat: bool) -> void:
	var cdr_mult := GameData.AVATAR_CDR_MULT if is_avatar_active() else 1.0
	charge_cd = maxf(0.0, charge_cd - dt * cdr_mult)
	bladestorm_cd = maxf(0.0, bladestorm_cd - dt * cdr_mult)
	leap_cd = maxf(0.0, leap_cd - dt * cdr_mult)
	reflect_cd = maxf(0.0, reflect_cd - dt * cdr_mult)
	victory_rush_icd = maxf(0.0, victory_rush_icd - dt)
	swing_anim_timer = maxf(0.0, swing_anim_timer - dt)
	hit_flash = maxf(0.0, hit_flash - dt)
	execute_anim_timer = maxf(0.0, execute_anim_timer - dt)
	free_execute_timer = maxf(0.0, free_execute_timer - dt)

	if avatar_timer > 0.0:
		avatar_timer = maxf(0.0, avatar_timer - dt)

	if shield_timer > 0.0:
		shield_timer = maxf(0.0, shield_timer - dt)
		if shield_timer <= 0.0:
			shield_hp = 0.0

	if reflect_timer > 0.0:
		reflect_timer = maxf(0.0, reflect_timer - dt)
		reflect_elapsed += dt

	if execute_chain_window > 0.0:
		execute_chain_window = maxf(0.0, execute_chain_window - dt)
		if execute_chain_window <= 0.0:
			execute_chain_stacks = 0

	if in_combat:
		combat_idle_timer = 0.0
	else:
		combat_idle_timer += dt
		if combat_idle_timer >= GameData.RAGE_DECAY_DELAY:
			rage = maxf(0.0, rage - GameData.RAGE_DECAY_PER_SEC * dt)

func apply_damage(raw_amount: float) -> float:
	if state == State.DEAD or is_airborne_invulnerable():
		return 0.0
	var dmg := raw_amount
	if is_reflecting():
		dmg *= (1.0 - GameData.REFLECT_DMG_REDUCTION)
	var absorbed := minf(shield_hp, dmg)
	shield_hp -= absorbed
	dmg -= absorbed
	hp = maxf(0.0, hp - dmg)
	hit_flash = 0.14
	if dmg > 0.0:
		var rage_gain := clampf(4.0 + (dmg / max_hp) * 45.0, 4.0, 10.0)
		add_rage(rage_gain)
	if hp <= 0.0:
		state = State.DEAD
	return dmg

func heal(amount: float) -> float:
	if state == State.DEAD:
		return 0.0
	var before := hp
	hp = minf(max_hp, hp + amount)
	return hp - before
