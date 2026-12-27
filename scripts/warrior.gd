class_name WarriorEntity
extends RefCounted

## 战士核心状态机：三系专精 + 8槽装备 + 39节点经典魔兽三系天赋树 + 怒气与天神下凡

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

# 专精与 8 槽位装备（含传奇武器/饰品、词条与 3/5/7 套装）
var spec_id: String = "arms"
var weapon_id: String = ""
var trinket_id: String = ""
var shadowmourne_stacks: int = 0
var avatar_wave_acc: float = 0.0
var talent_wave_acc: float = 0.0
var gear_bonuses: Dictionary = {}
var exec_set5_icd: float = 0.0
var ww_set7_acc: float = 0.0

# 基础属性
var max_hp: float = GameData.BASE_MAX_HP
var hp: float = GameData.BASE_MAX_HP
var shield_hp: float = 0.0
var shield_timer: float = 0.0
var atk: float = GameData.BASE_ATK

# 统一能量：怒气 (0~100；≥80 过载大风车；满 100 自动开启天神下凡)
var rage: float = GameData.RAGE_START_BASE
var combat_idle_timer: float = 0.0
var avatar_timer: float = 0.0
var avatar_max_duration: float = GameData.AVATAR_DURATION
var avatar_just_triggered: bool = false

# 自动三连斩 / 致死重劈 & v0.6 三段式挥砍运动学
var combo_step: int = 0
var attack_timer: float = 0.0
var swing_anim_timer: float = 0.0
var swing_phase: float = 1.0
var swing_duration: float = 0.28
var swing_dir: float = 1.0
var swing_is_heavy: bool = false
var lunge_offset: Vector2 = Vector2.ZERO
var visual_scale: Vector2 = Vector2.ONE
var visual_facing: float = -PI * 0.5
var stride_phase: float = 0.0
var cape_trail: PackedVector2Array = PackedVector2Array()
var weapon_trail: Array[Vector2] = []
var forced_mortal_strike: bool = false
var hit_flash: float = 0.0

# 技能冷却 & 2 层冲锋充能
var charge_charges: int = 1
var charge_cd: float = 0.0
var bladestorm_cd: float = 0.0
var leap_cd: float = 0.0
var reflect_cd: float = 0.0
var victory_rush_icd: float = 0.0

# 天赋派生状态（腾跃步伐加速 / 破釜沉舟免死 / 战神狂怒风车叠层）
var leap_haste_timer: float = 0.0
var last_stand_used: bool = false
var last_stand_just_triggered: bool = false
var titan_fury_spin_stacks: int = 0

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

# 盾反状态
var reflect_timer: float = 0.0
var reflect_elapsed: float = 0.0
var reflect_used_spell: bool = false
var reflect_perfect_icd: float = 0.0
var reflect_thorns_icd: float = 0.0
var reflect_just_ended: bool = false
var bastion_aura_timer: float = 0.0
var bastion_aura_acc: float = 0.0
var free_execute_timer: float = 0.0
var recent_perfect_reflect_flash: float = 0.0
var post_leap_grace: float = 0.0
var leap_wind_icd: float = 0.0
var quake_surge_timer: float = 0.0
var leap_evade_armed: bool = false

# 连环斩杀状态
var execute_chain_window: float = 0.0
var execute_chain_stacks: int = 0
var execute_anim_timer: float = 0.0
var execute_cd: float = 0.0

# 局内心能词条 ID、战场即时赐福与暗影血契增益
var anima_ids: Array[String] = []
var battle_blessing_stacks: int = 0
var pact_atk_mult: float = 1.0
var pact_crit_bonus: float = 0.0
var pact_ww_radius_mult: float = 1.0
var pact_cd_mult: float = 1.0
var pact_names: Array[String] = []

func reset_for_run(start_pos: Vector2, keep_anima: bool = false) -> void:
	state = State.AUTO_ADVANCE
	pos = start_pos
	facing_angle = -PI * 0.5
	visual_facing = -PI * 0.5
	if not keep_anima:
		battle_blessing_stacks = 0
		pact_atk_mult = 1.0
		pact_crit_bonus = 0.0
		pact_ww_radius_mult = 1.0
		pact_cd_mult = 1.0
		pact_names.clear()
	apply_loadout(GameData.selected_spec_id, GameData.equipped_weapon_id, GameData.equipped_trinket_id, true)
	shield_hp = 0.0
	shield_timer = 0.0
	var war_ready_rank := GameData.get_talent_rank("war_ready")
	rage = clampf(GameData.RAGE_START_BASE + float(war_ready_rank) * 12.0, 0.0, GameData.MAX_RAGE - 1.0)
	combat_idle_timer = 0.0
	avatar_timer = 0.0
	avatar_just_triggered = false
	avatar_wave_acc = 0.0
	talent_wave_acc = 0.0
	shadowmourne_stacks = 0
	exec_set5_icd = 0.0
	ww_set7_acc = 0.0
	combo_step = 0
	attack_timer = 0.0
	swing_anim_timer = 0.0
	swing_phase = 1.0
	swing_duration = 0.28
	swing_dir = 1.0
	swing_is_heavy = false
	lunge_offset = Vector2.ZERO
	visual_scale = Vector2.ONE
	stride_phase = 0.0
	cape_trail = PackedVector2Array([start_pos, start_pos + Vector2(0, 10), start_pos + Vector2(0, 20), start_pos + Vector2(0, 30)])
	forced_mortal_strike = false
	hit_flash = 0.0
	charge_charges = get_max_charge_charges()
	charge_cd = 0.0
	bladestorm_cd = 0.0
	leap_cd = 0.0
	reflect_cd = 0.0
	victory_rush_icd = 0.0
	leap_haste_timer = 0.0
	last_stand_used = false
	last_stand_just_triggered = false
	titan_fury_spin_stacks = 0
	bladestorm_timer = 0.0
	reflect_timer = 0.0
	reflect_elapsed = 0.0
	reflect_used_spell = false
	reflect_perfect_icd = 0.0
	reflect_thorns_icd = 0.0
	reflect_just_ended = false
	bastion_aura_timer = 0.0
	bastion_aura_acc = 0.0
	free_execute_timer = 0.0
	recent_perfect_reflect_flash = 0.0
	post_leap_grace = 0.0
	leap_wind_icd = 0.0
	quake_surge_timer = 0.0
	leap_evade_armed = false
	execute_chain_window = 0.0
	execute_chain_stacks = 0
	execute_anim_timer = 0.0
	execute_cd = 0.0
	leap_height = 0.0
	if not keep_anima:
		anima_ids.clear()

func sync_starting_talents() -> void:
	apply_loadout(GameData.selected_spec_id, GameData.equipped_weapon_id, GameData.equipped_trinket_id, true)
	var war_ready_rank := GameData.get_talent_rank("war_ready")
	rage = clampf(GameData.RAGE_START_BASE + float(war_ready_rank) * 12.0, 0.0, GameData.MAX_RAGE - 1.0)
	charge_charges = get_max_charge_charges()
	charge_cd = 0.0

func start_swing(is_heavy: bool) -> void:
	swing_dir = -swing_dir
	swing_is_heavy = is_heavy
	swing_duration = 0.34 if is_heavy else 0.24
	swing_phase = 0.0
	swing_anim_timer = swing_duration
	var fdir := Vector2(cos(facing_angle), sin(facing_angle))
	lunge_offset = fdir * (11.0 if is_heavy else 6.5)
	if is_heavy:
		apply_squash(1.16, 0.86)
	else:
		apply_squash(1.08, 0.94)

func apply_squash(sx: float, sy: float) -> void:
	visual_scale = Vector2(sx, sy)

func get_weapon_swing_offset() -> float:
	# 三段式动作曲线：0..0.18 快速后拉蓄力 -> 0.18..0.46 爆发式扫劈 -> 0.46..1.0 收刀滞留回位
	if swing_phase >= 1.0:
		return -0.62 * swing_dir
	var wind_start := -0.78 * swing_dir
	var wind_peak := (-1.38 if swing_is_heavy else -1.10) * swing_dir
	var cleave_end := (1.58 if swing_is_heavy else 1.24) * swing_dir
	if swing_phase < 0.18:
		var u := swing_phase / 0.18
		return lerpf(wind_start, wind_peak, u * u)
	elif swing_phase < 0.46:
		var u := (swing_phase - 0.18) / 0.28
		var ease_out := 1.0 - pow(1.0 - u, 3.0)
		return lerpf(wind_peak, cleave_end, ease_out)
	else:
		var u := (swing_phase - 0.46) / 0.54
		return lerpf(cleave_end, 0.62 * swing_dir, u * u)

func get_gear_bonus(key: String) -> float:
	return float(gear_bonuses.get(key, 0.0))

func apply_loadout(p_spec_id: String, p_weapon_id: String, p_trinket_id: String, refill_hp: bool = false) -> void:
	var old_ratio := clampf(hp / maxf(1.0, max_hp), 0.1, 1.0)
	spec_id = p_spec_id
	weapon_id = p_weapon_id
	trinket_id = p_trinket_id
	gear_bonuses = GameData.get_total_gear_bonuses()
	# 初始全身 8 件装等 1 白装提供 +160 生命 / +22 攻击，与固有底数(1040/36)相加恰好等于 BASE_MAX_HP(1200) 与 BASE_ATK(58)
	var base_hp := 1040.0 + float(gear_bonuses.get("hp", 0.0))
	var base_atk := 36.0 + float(gear_bonuses.get("atk", 0.0))
	var hp_mult := (1.0 + float(GameData.get_talent_rank("toughness")) * 0.07) * GameData.get_paragon_hp_mult()
	var atk_mult := (1.0 + float(GameData.get_talent_rank("mortal_mastery")) * 0.04) * (1.0 + float(battle_blessing_stacks) * 0.12) * pact_atk_mult * GameData.get_paragon_atk_mult()
	match spec_id:
		"arms":
			max_hp = base_hp * hp_mult
			atk = base_atk * 1.15 * atk_mult
		"fury":
			max_hp = base_hp * 0.96 * hp_mult
			atk = base_atk * 0.96 * atk_mult
		"prot":
			max_hp = base_hp * 1.25 * hp_mult
			atk = base_atk * 0.96 * atk_mult
		_:
			max_hp = base_hp * hp_mult
			atk = base_atk * atk_mult
	hp = max_hp if refill_hp else clampf(max_hp * old_ratio, 1.0, max_hp)
	charge_charges = mini(charge_charges, get_max_charge_charges())
	if charge_charges == 0 and charge_cd <= 0.0:
		charge_charges = get_max_charge_charges()
	if weapon_id != "shadowmourne":
		shadowmourne_stacks = 0

func grant_battle_blessing() -> float:
	battle_blessing_stacks += 1
	apply_loadout(spec_id, weapon_id, trinket_id, false)
	var healed := heal(max_hp * 0.25)
	add_rage(25.0, false)
	return healed

func apply_dark_pact(pact_id: String) -> Dictionary:
	var info := GameData.get_dark_pact_by_id(pact_id)
	var result := {"id": pact_id, "name": str(info.get("name", "圣光休整")), "hp_cost": 0.0, "healed": 0.0, "gold": 0}
	match pact_id:
		"blood_fury":
			var cost := maxf(1.0, hp * 0.20)
			hp = maxf(1.0, hp - cost)
			result["hp_cost"] = cost
			pact_atk_mult *= 1.24
			pact_crit_bonus += 0.10
			if not pact_names.has("血祭狂怒"):
				pact_names.append("血祭狂怒")
			apply_loadout(spec_id, weapon_id, trinket_id, false)
		"storm_pact":
			var cost := maxf(1.0, hp * 0.15)
			hp = maxf(1.0, hp - cost)
			result["hp_cost"] = cost
			pact_ww_radius_mult *= 1.35
			pact_cd_mult *= 0.82
			if not pact_names.has("风暴契约"):
				pact_names.append("风暴契约")
			reduce_all_cooldowns(3.0)
		_:
			result["healed"] = heal(max_hp * 0.45)
			add_rage(50.0, false)
			result["gold"] = 35
			GameData.add_gold(35)
	return result

func get_max_charge_charges() -> int:
	return 2 if GameData.get_talent_rank("double_time") > 0 else 1

func get_charge_cd_base() -> float:
	return maxf(3.2, (GameData.CHARGE_CD - float(GameData.get_talent_rank("charge_haste")) * 0.6) * pact_cd_mult)

func can_charge() -> bool:
	return charge_charges > 0

func consume_charge() -> void:
	charge_charges = maxi(0, charge_charges - 1)
	if charge_cd <= 0.0:
		charge_cd = get_charge_cd_base()

func reset_charge() -> void:
	charge_charges = get_max_charge_charges()
	charge_cd = 0.0

func refund_charge_cd_ratio(ratio: float) -> void:
	if ratio <= 0.0:
		return
	if charge_charges < get_max_charge_charges():
		charge_cd *= maxf(0.0, 1.0 - ratio)
		if charge_cd <= 0.15:
			charge_charges += 1
			charge_cd = get_charge_cd_base() if charge_charges < get_max_charge_charges() else 0.0

func refund_charge_cd_half() -> void:
	refund_charge_cd_ratio(0.5)

func can_overload_bladestorm() -> bool:
	return GameData.has_talent("whirlwind_overload")

func get_bladestorm_duration() -> float:
	return GameData.BLADESTORM_DURATION + float(GameData.get_talent_rank("whirlwind_duration")) * 0.35

func get_bladestorm_cd_base() -> float:
	return maxf(4.0, (GameData.BLADESTORM_CD - float(GameData.get_talent_rank("whirlwind_fury")) * 0.9) * pact_cd_mult)

func get_leap_cd_base() -> float:
	return maxf(4.5, (GameData.LEAP_CD - float(GameData.get_talent_rank("leap_cooldown")) * 1.0) * pact_cd_mult)

func can_victory_rush() -> bool:
	return GameData.has_talent("enraged_regen")

func get_victory_rush_heal_pct() -> float:
	var r := GameData.get_talent_rank("enraged_regen")
	if r <= 0:
		return 0.0
	return 0.02 + float(r) * 0.06 # 8% / 14% / 20%

func get_victory_rush_icd() -> float:
	var r := GameData.get_talent_rank("enraged_regen")
	return maxf(1.2, 4.5 - float(r) * 1.0) # 3.5s / 2.5s / 1.5s

func get_crit_mult() -> float:
	var mult := GameData.BASE_CRIT_MULT + float(GameData.get_talent_rank("bloodbath")) * 0.12
	if trinket_id == "grim_toll" and GameData.get_legendary_stars("grim_toll") >= 5:
		mult += 0.15
	mult += GameData.get_paragon_crit_mult_bonus()
	mult += get_gear_bonus("crit_dmg")
	return mult

func has_anima(anima_id: String) -> bool:
	return anima_ids.has(anima_id)

func add_anima(anima_id: String) -> void:
	if not anima_ids.has(anima_id):
		anima_ids.append(anima_id)

func is_avatar_active() -> bool:
	return avatar_timer > 0.0

func is_reflecting() -> bool:
	return reflect_timer > 0.0

func get_reflect_cd() -> float:
	var base := 5.5 if spec_id == "prot" else GameData.REFLECT_CD
	var set_cdr := 1.5 if GameData.has_set_bonus("bulwark_set", 3) else 0.0
	return maxf(3.0, (base - set_cdr - float(GameData.get_talent_rank("reflect_cd")) * 0.5) * pact_cd_mult)

func get_reflect_duration() -> float:
	return GameData.REFLECT_DURATION + float(GameData.get_talent_rank("shield_barrier")) * 0.25

func has_perfect_reflect_unlocked() -> bool:
	return GameData.has_talent("reflect_perfect")

func get_reflect_perfect_window() -> float:
	if not has_perfect_reflect_unlocked():
		return 0.0
	var base := 0.58 if spec_id == "prot" else 0.52
	return base + float(GameData.get_talent_rank("spell_mastery")) * 0.10

func is_perfect_reflect() -> bool:
	return reflect_timer > 0.0 and has_perfect_reflect_unlocked() and reflect_elapsed <= get_reflect_perfect_window()

func is_boss_guard_parry() -> bool:
	return reflect_timer > 0.0 and reflect_elapsed <= 0.58

func is_airborne_invulnerable() -> bool:
	return state == State.LEAPING

func is_cc_immune() -> bool:
	return state == State.BLADESTORM or state == State.CHARGING or state == State.LEAPING or state == State.EXECUTING or is_avatar_active()

func get_current_radius() -> float:
	return radius * (GameData.AVATAR_SCALE if is_avatar_active() else 1.0)

func get_bladestorm_radius() -> float:
	var r := GameData.BLADESTORM_RADIUS
	if spec_id == "arms":
		r *= 1.15
	if bladestorm_overloaded:
		r *= GameData.BLADESTORM_OVERLOAD_RADIUS_MULT
	if GameData.has_set_bonus("whirlwind_set", 3):
		r *= 1.15
	r *= (1.0 + float(GameData.get_talent_rank("whirlwind_power")) * 0.04)
	r *= pact_ww_radius_mult
	return r

func get_move_speed() -> float:
	var spd := GameData.BASE_MOVE_SPEED
	if spec_id == "fury":
		spd *= 1.08
	if state == State.BLADESTORM:
		spd *= 0.92 * (1.0 + float(GameData.get_talent_rank("whirlwind_fury")) * 0.12)
		if GameData.has_glyph("bs_bloodspin"):
			spd *= 1.15
	if leap_haste_timer > 0.0:
		var bs_rank := maxi(1, GameData.get_talent_rank("bounding_stride"))
		spd *= (1.15 + float(bs_rank) * 0.10) # +25% / +35% / +45%
	if is_avatar_active():
		spd *= GameData.AVATAR_HASTE_MULT
	spd *= (1.0 + get_gear_bonus("move_spd"))
	return spd

func get_attack_interval() -> float:
	var interval := GameData.BASE_ATTACK_INTERVAL
	var flurry_rank := GameData.get_talent_rank("flurry")
	if flurry_rank > 0:
		interval /= (1.0 + float(flurry_rank) * 0.05)
	if spec_id == "fury":
		var missing_steps := floorf((1.0 - clampf(hp / max_hp, 0.0, 1.0)) * 10.0)
		var fury_haste := 1.45 + missing_steps * 0.04
		interval /= fury_haste
	if is_avatar_active():
		interval /= GameData.AVATAR_HASTE_MULT
	return maxf(0.16, interval)

func get_crit_chance() -> float:
	var eff_rage := GameData.MAX_RAGE if is_avatar_active() else rage
	var steps := floorf(eff_rage / 10.0)
	var crit := GameData.BASE_CRIT_CHANCE + steps * GameData.RAGE_CRIT_PER_10
	crit += float(GameData.get_talent_rank("cruelty")) * 0.02
	if spec_id == "fury":
		var missing_steps := floorf((1.0 - clampf(hp / max_hp, 0.0, 1.0)) * 10.0)
		crit += missing_steps * 0.03
	if trinket_id == "grim_toll":
		crit += 0.16 if GameData.get_legendary_stars("grim_toll") >= 3 else 0.12
	if is_avatar_active():
		crit += 0.25
		if trinket_id == "deathbringers_will" and GameData.get_legendary_stars("deathbringers_will") >= 5:
			crit += 0.10
	crit += GameData.get_paragon_crit_bonus()
	crit += get_gear_bonus("crit")
	crit += pact_crit_bonus
	return clampf(crit, 0.0, 0.95)

func get_execute_threshold() -> float:
	var base := 0.35 if has_anima("reaper_threshold") else GameData.EXECUTE_BASE_THRESHOLD
	base += float(GameData.get_talent_rank("execute_threshold")) * 0.04
	if trinket_id == "grim_toll" and GameData.get_legendary_stars("grim_toll") >= 5:
		base += 0.05
	if GameData.has_set_bonus("executioner_set", 3):
		base += 0.06
	return clampf(base, 0.20, 0.55)

func get_execute_range() -> float:
	return GameData.EXECUTE_RANGE + float(GameData.get_talent_rank("execute_power")) * 20.0

func trigger_avatar() -> void:
	rage = 0.0
	combat_idle_timer = 0.0
	avatar_max_duration = GameData.AVATAR_DURATION + float(GameData.get_talent_rank("avatar_extend")) * 1.2 + (3.0 if trinket_id == "deathbringers_will" else 0.0)
	avatar_timer = avatar_max_duration
	avatar_wave_acc = 0.0
	talent_wave_acc = 0.0
	avatar_just_triggered = true
	if GameData.has_talent("titan_fury"):
		bladestorm_cd = 0.0

func add_rage(amount: float, allow_avatar: bool = true) -> bool:
	if is_avatar_active():
		return false
	var mult := 1.0 + float(GameData.get_talent_rank("anger_management")) * 0.08 + GameData.get_paragon_rage_bonus() + get_gear_bonus("rage_gain")
	if spec_id == "fury":
		mult += 0.20
	if trinket_id == "deathbringers_will":
		mult += 0.30
	var cap := GameData.MAX_RAGE if allow_avatar else (GameData.MAX_RAGE - 1.0)
	rage = clampf(rage + amount * mult, 0.0, cap)
	combat_idle_timer = 0.0
	if allow_avatar and rage >= GameData.MAX_RAGE:
		trigger_avatar()
		return true
	return false

func reduce_all_cooldowns(sec: float) -> void:
	if charge_charges < get_max_charge_charges():
		charge_cd = maxf(0.0, charge_cd - sec)
		if charge_cd <= 0.0:
			charge_charges += 1
			charge_cd = get_charge_cd_base() if charge_charges < get_max_charge_charges() else 0.0
	bladestorm_cd = maxf(0.0, bladestorm_cd - sec)
	leap_cd = maxf(0.0, leap_cd - sec)
	reflect_cd = maxf(0.0, reflect_cd - sec)
	execute_cd = maxf(0.0, execute_cd - sec)

func tick_timers(dt: float, in_combat: bool) -> void:
	var av_cdr := (GameData.AVATAR_CDR_MULT + float(GameData.get_talent_rank("avatar_extend")) * 0.15) if is_avatar_active() else 1.0
	var cdr_mult := av_cdr * GameData.get_paragon_cdr_mult() * (1.0 + get_gear_bonus("haste"))
	var max_chg := get_max_charge_charges()
	if charge_charges < max_chg:
		charge_cd = maxf(0.0, charge_cd - dt * cdr_mult)
		if charge_cd <= 0.0:
			charge_charges += 1
			charge_cd = get_charge_cd_base() if charge_charges < max_chg else 0.0
	else:
		charge_cd = 0.0

	bladestorm_cd = maxf(0.0, bladestorm_cd - dt * cdr_mult)
	leap_cd = maxf(0.0, leap_cd - dt * cdr_mult)
	reflect_cd = maxf(0.0, reflect_cd - dt * cdr_mult)
	execute_cd = maxf(0.0, execute_cd - dt * cdr_mult)
	victory_rush_icd = maxf(0.0, victory_rush_icd - dt)
	leap_haste_timer = maxf(0.0, leap_haste_timer - dt)
	exec_set5_icd = maxf(0.0, exec_set5_icd - dt)
	swing_anim_timer = maxf(0.0, swing_anim_timer - dt)
	if swing_phase < 1.0:
		swing_phase = minf(1.0, swing_phase + dt / maxf(0.08, swing_duration))
	lunge_offset = lunge_offset.lerp(Vector2.ZERO, clampf(dt * 14.0, 0.0, 1.0))
	visual_scale = visual_scale.lerp(Vector2.ONE, clampf(dt * 13.0, 0.0, 1.0))
	visual_facing = lerp_angle(visual_facing, facing_angle, clampf(dt * 18.0, 0.0, 1.0))
	if state == State.AUTO_ADVANCE or state == State.CHARGING:
		stride_phase += dt * (18.0 if state == State.CHARGING else 11.0)
	_update_cape_trail(dt)
	_update_weapon_trail()
	hit_flash = maxf(0.0, hit_flash - dt)
	execute_anim_timer = maxf(0.0, execute_anim_timer - dt)
	free_execute_timer = maxf(0.0, free_execute_timer - dt)
	recent_perfect_reflect_flash = maxf(0.0, recent_perfect_reflect_flash - dt)
	reflect_perfect_icd = maxf(0.0, reflect_perfect_icd - dt)
	reflect_thorns_icd = maxf(0.0, reflect_thorns_icd - dt)
	post_leap_grace = maxf(0.0, post_leap_grace - dt)
	leap_wind_icd = maxf(0.0, leap_wind_icd - dt)
	quake_surge_timer = maxf(0.0, quake_surge_timer - dt)

	if avatar_timer > 0.0:
		avatar_timer = maxf(0.0, avatar_timer - dt)

	if bastion_aura_timer > 0.0:
		bastion_aura_timer = maxf(0.0, bastion_aura_timer - dt)

	if shield_timer > 0.0:
		shield_timer = maxf(0.0, shield_timer - dt)
		if shield_timer <= 0.0:
			shield_hp = 0.0

	if reflect_timer > 0.0:
		reflect_timer = maxf(0.0, reflect_timer - dt)
		reflect_elapsed += dt
		if reflect_timer <= 0.0:
			reflect_just_ended = true

	if execute_chain_window > 0.0:
		execute_chain_window = maxf(0.0, execute_chain_window - dt)
		if execute_chain_window <= 0.0:
			execute_chain_stacks = 0

	if in_combat or is_avatar_active():
		combat_idle_timer = 0.0
	else:
		combat_idle_timer += dt
		if combat_idle_timer >= GameData.RAGE_DECAY_DELAY:
			var decay_mult := 0.5 if GameData.has_talent("anger_management") else 1.0
			rage = maxf(0.0, rage - GameData.RAGE_DECAY_PER_SEC * decay_mult * dt)

func _update_cape_trail(dt: float) -> void:
	if cape_trail.size() < 4:
		cape_trail = PackedVector2Array([pos, pos, pos, pos])
	var anchor := pos + lunge_offset + Vector2(0.0, -leap_height)
	var back_dir := -Vector2(cos(visual_facing), sin(visual_facing))
	var r := get_current_radius()
	cape_trail[0] = anchor + back_dir * (r * 0.28)
	var seg_len := r * 0.44
	for i in range(1, cape_trail.size()):
		var prev := cape_trail[i - 1]
		var target := prev + back_dir * seg_len
		var cur := cape_trail[i].lerp(target, clampf(dt * (16.0 - float(i) * 2.2), 0.0, 1.0))
		var diff := cur - prev
		if diff.length() > seg_len * 1.25:
			cur = prev + diff.normalized() * (seg_len * 1.25)
		cape_trail[i] = cur

func _update_weapon_trail() -> void:
	var active := (swing_phase < 0.65) or (state == State.BLADESTORM) or (state == State.CHARGING) or (state == State.EXECUTING)
	if not active:
		if not weapon_trail.is_empty():
			weapon_trail.pop_front()
		return
	var r := get_current_radius()
	var w_ang := spin_angle if state == State.BLADESTORM else (visual_facing + get_weapon_swing_offset())
	var reach := r * (2.65 if spec_id == "arms" else 2.25)
	var tip := pos + lunge_offset + Vector2(0.0, -leap_height) + Vector2(cos(w_ang), sin(w_ang)) * reach
	weapon_trail.append(tip)
	while weapon_trail.size() > 8:
		weapon_trail.pop_front()

func apply_damage(raw_amount: float) -> float:
	if state == State.DEAD or is_airborne_invulnerable():
		return 0.0
	var dmg := raw_amount
	if spec_id == "prot":
		dmg *= 0.82
	var iron_wall_rank := GameData.get_talent_rank("iron_wall")
	if iron_wall_rank > 0:
		dmg *= (1.0 - float(iron_wall_rank) * 0.03)
	var gear_dr := get_gear_bonus("dr")
	if gear_dr > 0.0:
		dmg *= (1.0 - minf(0.42, gear_dr))
	if is_reflecting():
		var sb_rank := GameData.get_talent_rank("shield_barrier")
		var ref_dr := GameData.REFLECT_DMG_REDUCTION + float(sb_rank) * 0.08 + (0.15 if GameData.has_set_bonus("bulwark_set", 3) else 0.0)
		dmg *= (1.0 - minf(0.88, ref_dr))
	var absorbed := minf(shield_hp, dmg)
	shield_hp -= absorbed
	dmg -= absorbed
	hp = maxf(0.0, hp - dmg)
	hit_flash = 0.14
	apply_squash(1.16, 0.86)
	if dmg > 0.0:
		var rage_gain := clampf(2.0 + (dmg / max_hp) * 20.0, 2.0, 5.0)
		add_rage(rage_gain)
	if hp <= 0.0:
		if GameData.get_talent_rank("last_stand") > 0 and not last_stand_used:
			last_stand_used = true
			last_stand_just_triggered = true
			hp = max_hp * 0.35
			shield_hp = max_hp * 0.25
			shield_timer = 3.0
			trigger_avatar()
		else:
			state = State.DEAD
	return dmg

func heal(amount: float) -> float:
	if state == State.DEAD:
		return 0.0
	var before := hp
	hp = minf(max_hp, hp + amount)
	return hp - before
