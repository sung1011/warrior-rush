class_name EnemyEntity
extends RefCounted

## 6 种差异化战术小怪原型（爪牙 / 秘术师 / 铁盾塔卫 / 暗影祭司 / 瘟疫自爆尸 / 碎颅重甲卫）+ 3 大轮换守关 Boss

enum Archetype {
	MELEE,
	CASTER,
	SHIELD_BEARER,
	PRIEST,
	BOMBER,
	ELITE,
	BOSS,
	GOBLIN,
	CRYSTAL,
}

static var _next_id: int = 1

var id: int
var archetype: Archetype
var boss_variant: String = "iron_lord"
var display_name: String
var pos: Vector2
var vel: Vector2 = Vector2.ZERO
var facing_angle: float = PI * 0.5
var radius: float = 18.0

var max_hp: float = 200.0
var hp: float = 200.0
var atk: float = 40.0
var move_speed: float = 115.0
var attack_range: float = 52.0
var attack_cd: float = 1.25
var attack_timer: float = 0.6

# 异常与增益状态
var stun_timer: float = 0.0
var stagger_timer: float = 0.0 # 精准盾反/破盾触发破防易伤 (+40% 受击伤害)
var root_timer: float = 0.0
var fear_timer: float = 0.0
var slow_timer: float = 0.0
var sunder_timer: float = 0.0
var bleed_timer: float = 0.0
var bleed_dps: float = 0.0
var bleed_acc: float = 0.0
var hit_flash: float = 0.0
var bolster_stacks: int = 0
var boss_haste_timer: float = 0.0

# 兵种与 Boss 专属战术状态
var shield_broken_timer: float = 0.0 # 铁盾塔卫被破盾期间正面不再减伤
var warded_timer: float = 0.0 # 暗影祭司绿光连线守护 (-35% 受伤)
var heal_link_target_id: int = -1 # 暗影祭司当前守护目标 ID
var thorns_timer: float = 0.0 # 铁棘领主二阶段荆棘反甲
var is_bomb_fusing: bool = false # 瘟疫自爆尸自爆倒计时
var is_skeleton_swarm: bool = false # 嗜血骷髅潮专属脆皮狂骨
var goblin_gold_timer: float = 0.95 # 财宝地精边跑边撒金币倒计时
var goblin_flee_dir: Vector2 = Vector2(1.0, -0.35)
var goblin_last_hp_step: int = 4 # 每损失 20% 生命爆一波金币
var crystal_pulse_timer: float = 2.2 # 邪能水晶周期脉冲回血
var caster_alt_index: int = 0
var elite_alt_index: int = 0
var boss_followup_cleaves: int = 0

# v0.6 打击感运动学（阻尼击退、受击挤压、顿帧微震、平滑朝向）
var knockback_vel: Vector2 = Vector2.ZERO
var visual_scale: Vector2 = Vector2.ONE
var visual_facing: float = PI * 0.5
var hit_jitter: float = 0.0
var attack_windup: float = 0.0
var attack_windup_max: float = 0.36
var attack_windup_pending: bool = false
var attack_windup_dmg: float = 0.0
var is_heavy_windup: bool = false # 高危不可打断重劈（蓝白弹反闪星，精准盾反直接破防！）
var windup_cue_played: bool = false

# 施法条（金色=可打断 / 青紫=不可打断盾反高光）
var is_casting: bool = false
var cast_interruptible: bool = true
var cast_name: String = ""
var cast_kind: String = ""
var cast_duration: float = 1.8
var cast_elapsed: float = 0.0
var special_cd: float = 2.6

# 地面红圈预警（含自爆倒计时）
var is_telegraphing: bool = false
var telegraph_pos: Vector2 = Vector2.ZERO
var telegraph_radius: float = 95.0
var telegraph_duration: float = 1.35
var telegraph_elapsed: float = 0.0
var telegraph_dmg_mult: float = 2.4
var telegraph_cue_played: bool = false

var boss_pattern_index: int = 0
var boss_phase2: bool = false
var boss_enrage_just_triggered: bool = false

static func create(p_type: Archetype, p_pos: Vector2, key_level: int, tyrannical: bool = false) -> EnemyEntity:
	var e := EnemyEntity.new()
	e.id = _next_id
	_next_id += 1
	e.archetype = p_type
	e.pos = p_pos

	var k := float(maxi(0, key_level - 1))
	# 大秘境复合递增曲线：M+1 保持原初爽感，M+5/10/15 平滑匹配装备装等/强化/套装/传奇乘法成长，杜绝后期 Boss 蒸发与零压力割草
	var hp_scale := pow(1.275, k)
	var dmg_scale := pow(1.185, k)

	match p_type:
		Archetype.MELEE:
			e.display_name = "地牢爪牙"
			e.radius = 16.0
			e.max_hp = 250.0 * hp_scale
			e.atk = 28.0 * dmg_scale
			e.move_speed = 114.0
			e.attack_range = 48.0
			e.attack_cd = 1.25
			e.attack_timer = randf_range(0.35, 0.95)
		Archetype.CASTER:
			e.display_name = "烈焰秘术师"
			e.radius = 17.0
			e.max_hp = 320.0 * hp_scale
			e.atk = 58.0 * dmg_scale
			e.move_speed = 86.0
			e.attack_range = 250.0
			e.attack_cd = 2.4
			e.special_cd = randf_range(0.95, 1.55)
		Archetype.SHIELD_BEARER:
			e.display_name = "铁盾塔卫"
			e.radius = 21.0
			e.max_hp = 540.0 * hp_scale
			e.atk = 44.0 * dmg_scale
			e.move_speed = 92.0
			e.attack_range = 54.0
			e.attack_cd = 1.55
			e.attack_timer = randf_range(0.45, 1.0)
		Archetype.PRIEST:
			e.display_name = "暗影祭司"
			e.radius = 17.0
			e.max_hp = 295.0 * hp_scale
			e.atk = 36.0 * dmg_scale
			e.move_speed = 84.0
			e.attack_range = 240.0
			e.attack_cd = 2.6
			e.special_cd = randf_range(2.2, 3.0)
		Archetype.BOMBER:
			e.display_name = "瘟疫自爆尸"
			e.radius = 16.5
			e.max_hp = 210.0 * hp_scale
			e.atk = 62.0 * dmg_scale
			e.move_speed = 132.0
			e.attack_range = 62.0
			e.attack_cd = 1.3
			e.attack_timer = 0.5
		Archetype.ELITE:
			e.display_name = "碎颅重甲卫"
			e.radius = 25.0
			e.max_hp = 1080.0 * hp_scale
			e.atk = 64.0 * dmg_scale
			e.move_speed = 86.0
			e.attack_range = 62.0
			e.attack_cd = 1.65
			e.special_cd = 1.85
		Archetype.BOSS:
			var variant := GameData.get_boss_variant_for_key(key_level)
			e.boss_variant = str(variant["id"])
			e.display_name = str(variant["name"])
			var boss_key_hp := 1.0 + k * 0.105
			var boss_hp_mult := (1.30 if tyrannical else 1.0) * boss_key_hp
			var boss_dmg_mult := 1.20 if tyrannical else 1.0
			match e.boss_variant:
				"flame_weaver":
					e.radius = 30.0
					e.max_hp = 3900.0 * hp_scale * boss_hp_mult
					e.atk = 82.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 104.0
					e.attack_range = 175.0
					e.attack_cd = 1.60
					e.special_cd = 1.45
				"patchwerk":
					e.radius = 38.0
					e.max_hp = 4550.0 * hp_scale * boss_hp_mult
					e.atk = 88.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 90.0
					e.attack_range = 78.0
					e.attack_cd = 1.42
					e.special_cd = 1.55
				_:
					e.radius = 34.0
					e.max_hp = 4300.0 * hp_scale * boss_hp_mult
					e.atk = 78.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 96.0
					e.attack_range = 72.0
					e.attack_cd = 1.45
					e.special_cd = 1.55
		Archetype.GOBLIN:
			e.display_name = "财宝地精"
			e.radius = 19.0
			e.max_hp = 820.0 * hp_scale
			e.atk = 0.0
			e.move_speed = 148.0
			e.attack_range = 40.0
			e.attack_cd = 9.0
			e.goblin_gold_timer = 0.75
			e.goblin_flee_dir = Vector2(1.0 if randf() < 0.5 else -1.0, -0.45).normalized()
			e.goblin_last_hp_step = 4
		Archetype.CRYSTAL:
			e.display_name = "邪能水晶"
			e.radius = 23.0
			e.max_hp = 540.0 * hp_scale
			e.atk = 0.0
			e.move_speed = 0.0
			e.attack_range = 0.0
			e.attack_cd = 9.0
			e.crystal_pulse_timer = 2.4

	e.hp = e.max_hp
	return e

func get_effective_speed() -> float:
	if archetype == Archetype.CRYSTAL:
		return 0.0
	var spd := move_speed
	if slow_timer > 0.0:
		spd *= 0.70
	if boss_haste_timer > 0.0:
		spd *= 1.35
	if boss_phase2:
		spd *= 1.22
	return spd

func has_frontal_shield() -> bool:
	return archetype == Archetype.SHIELD_BEARER and shield_broken_timer <= 0.0 and stun_timer <= 0.0 and stagger_timer <= 0.0 and fear_timer <= 0.0

func is_frontal_blocked(attacker_pos: Vector2) -> bool:
	if not has_frontal_shield():
		return false
	var to_att := (attacker_pos - pos).angle()
	return absf(wrapf(to_att - facing_angle, -PI, PI)) <= 1.18

func break_guard(p_stagger: float = 2.5) -> void:
	stagger_timer = maxf(stagger_timer, p_stagger)
	stun_timer = maxf(stun_timer, p_stagger)
	shield_broken_timer = maxf(shield_broken_timer, 4.5)
	thorns_timer = 0.0
	boss_followup_cleaves = 0
	is_casting = false
	is_telegraphing = false
	is_bomb_fusing = false
	cast_elapsed = 0.0
	cast_name = ""
	cancel_melee_windup()
	special_cd = maxf(special_cd, 2.2)

func apply_bolster() -> void:
	if bolster_stacks >= 5 or archetype == Archetype.BOSS or archetype == Archetype.GOBLIN or archetype == Archetype.CRYSTAL:
		return
	bolster_stacks += 1
	var extra_hp := max_hp * 0.12
	max_hp += extra_hp
	hp = minf(max_hp, hp + extra_hp)
	atk *= 1.14
	radius = minf(radius + 2.0, 32.0)

func is_alive() -> bool:
	return hp > 0.0

func hp_ratio() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(hp / max_hp, 0.0, 1.0)

func is_executable(threshold: float) -> bool:
	return is_alive() and hp_ratio() <= threshold

func apply_damage(raw_amount: float) -> float:
	var final_dmg := raw_amount
	if sunder_timer > 0.0:
		final_dmg *= (1.0 + GameData.CHARGE_SUNDER_BONUS)
	if stagger_timer > 0.0:
		final_dmg *= 1.40
	if warded_timer > 0.0 and archetype != Archetype.CRYSTAL:
		final_dmg *= 0.65
	hp = maxf(0.0, hp - final_dmg)
	hit_flash = 0.14
	hit_jitter = 0.16
	visual_scale = Vector2(1.24, 0.76)
	if archetype == Archetype.BOSS and not boss_phase2 and is_alive() and hp_ratio() <= 0.50:
		boss_phase2 = true
		boss_enrage_just_triggered = true
		attack_cd *= 0.82
	return final_dmg

func apply_knockback(impulse: Vector2) -> void:
	if archetype == Archetype.CRYSTAL:
		return
	var mult := 0.22 if archetype == Archetype.BOSS else (0.50 if (archetype == Archetype.ELITE or archetype == Archetype.SHIELD_BEARER) else 1.0)
	knockback_vel += impulse * mult

func tick_visuals(dt: float, room_center_y: float, room_center_x: float = 0.0, room_half_w: float = GameData.ARENA_HALF_WIDTH) -> void:
	visual_scale = visual_scale.lerp(Vector2.ONE, clampf(dt * 12.0, 0.0, 1.0))
	visual_facing = lerp_angle(visual_facing, facing_angle, clampf(dt * 14.0, 0.0, 1.0))
	hit_jitter = maxf(0.0, hit_jitter - dt)
	if knockback_vel.length_squared() > 9.0:
		pos += knockback_vel * dt
		knockback_vel *= exp(-11.0 * dt)
		pos.x = clampf(pos.x, room_center_x - room_half_w + radius, room_center_x + room_half_w - radius)
		pos.y = clampf(pos.y, room_center_y - GameData.ROOM_LENGTH * 0.45, room_center_y + GameData.ROOM_LENGTH * 0.45)
	else:
		knockback_vel = Vector2.ZERO

func start_melee_windup(p_dmg: float, p_duration: float = 0.34, p_heavy: bool = false) -> void:
	attack_windup_pending = true
	attack_windup_dmg = p_dmg
	attack_windup_max = p_duration
	attack_windup = p_duration
	is_heavy_windup = p_heavy
	windup_cue_played = false
	visual_scale = Vector2(0.84, 1.22) if p_heavy else Vector2(0.90, 1.14)

func cancel_melee_windup() -> void:
	attack_windup_pending = false
	attack_windup = 0.0
	attack_windup_dmg = 0.0
	is_heavy_windup = false
	windup_cue_played = false

func apply_bleed(dps: float, duration: float) -> void:
	bleed_dps = maxf(bleed_dps, dps)
	bleed_timer = maxf(bleed_timer, duration)

func start_cast(p_kind: String, p_name: String, p_duration: float, p_interruptible: bool = true) -> void:
	is_casting = true
	cast_kind = p_kind
	cast_name = p_name
	cast_duration = p_duration
	cast_elapsed = 0.0
	cast_interruptible = p_interruptible

func start_telegraph(p_pos: Vector2, p_radius: float, p_duration: float, p_dmg_mult: float) -> void:
	is_telegraphing = true
	telegraph_pos = p_pos
	telegraph_radius = p_radius
	telegraph_duration = p_duration
	telegraph_elapsed = 0.0
	telegraph_dmg_mult = p_dmg_mult
	telegraph_cue_played = false

func interrupt_cast(p_stun_time: float) -> bool:
	if not is_casting or not cast_interruptible:
		return false
	is_casting = false
	cast_elapsed = 0.0
	cast_name = ""
	stun_timer = maxf(stun_timer, p_stun_time)
	special_cd = maxf(special_cd, 3.0)
	return true

func get_body_color() -> Color:
	match archetype:
		Archetype.MELEE:
			return Color(0.92, 0.88, 0.80) if is_skeleton_swarm else Color(0.56, 0.68, 0.34)
		Archetype.CASTER:
			return Color(0.55, 0.30, 0.85)
		Archetype.SHIELD_BEARER:
			return Color(0.42, 0.66, 0.92)
		Archetype.PRIEST:
			return Color(0.28, 0.88, 0.56)
		Archetype.BOMBER:
			return Color(1.0, 0.44, 0.16)
		Archetype.ELITE:
			return Color(0.84, 0.36, 0.22)
		Archetype.GOBLIN:
			return Color(1.0, 0.84, 0.24)
		Archetype.CRYSTAL:
			return Color(0.28, 0.98, 0.56)
		Archetype.BOSS:
			match boss_variant:
				"flame_weaver":
					return Color(0.92, 0.38, 0.12)
				"patchwerk":
					return Color(0.26, 0.62, 0.26)
				_:
					return Color(0.72, 0.14, 0.22)
	return Color.WHITE

