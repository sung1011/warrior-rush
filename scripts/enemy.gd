class_name EnemyEntity
extends RefCounted

## 4 种核心怪物原型 + 3 大轮换守关 Boss(铁棘领主 / 烈焰织法者 / 血肉缝合怪) + 激励层数

enum Archetype {
	MELEE,
	CASTER,
	ELITE,
	BOSS,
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

# v0.6 打击感运动学（阻尼击退、受击挤压、顿帧微震、平滑朝向）
var knockback_vel: Vector2 = Vector2.ZERO
var visual_scale: Vector2 = Vector2.ONE
var visual_facing: float = PI * 0.5
var hit_jitter: float = 0.0
var attack_windup: float = 0.0
var attack_windup_max: float = 0.36
var attack_windup_pending: bool = false
var attack_windup_dmg: float = 0.0

# 黄色可打断施法条
var is_casting: bool = false
var cast_interruptible: bool = true
var cast_name: String = ""
var cast_kind: String = ""
var cast_duration: float = 1.8
var cast_elapsed: float = 0.0
var special_cd: float = 2.6

# 地面红圈预警
var is_telegraphing: bool = false
var telegraph_pos: Vector2 = Vector2.ZERO
var telegraph_radius: float = 95.0
var telegraph_duration: float = 1.35
var telegraph_elapsed: float = 0.0
var telegraph_dmg_mult: float = 2.4

var boss_pattern_index: int = 0
var boss_phase2: bool = false
var boss_enrage_just_triggered: bool = false

static func create(p_type: Archetype, p_pos: Vector2, key_level: int, tyrannical: bool = false) -> EnemyEntity:
	var e := EnemyEntity.new()
	e.id = _next_id
	_next_id += 1
	e.archetype = p_type
	e.pos = p_pos

	var hp_scale := 1.0 + float(maxi(0, key_level - 1)) * 0.22
	var dmg_scale := 1.0 + float(maxi(0, key_level - 1)) * 0.14

	match p_type:
		Archetype.MELEE:
			e.display_name = "地牢爪牙"
			e.radius = 16.0
			e.max_hp = 260.0 * hp_scale
			e.atk = 30.0 * dmg_scale
			e.move_speed = 114.0
			e.attack_range = 48.0
			e.attack_cd = 1.25
			e.attack_timer = randf_range(0.35, 0.95)
		Archetype.CASTER:
			e.display_name = "烈焰秘术师"
			e.radius = 17.0
			e.max_hp = 330.0 * hp_scale
			e.atk = 58.0 * dmg_scale
			e.move_speed = 86.0
			e.attack_range = 250.0
			e.attack_cd = 2.4
			e.special_cd = randf_range(0.9, 1.55)
		Archetype.ELITE:
			e.display_name = "碎颅重甲卫"
			e.radius = 25.0
			e.max_hp = 1120.0 * hp_scale
			e.atk = 64.0 * dmg_scale
			e.move_speed = 86.0
			e.attack_range = 60.0
			e.attack_cd = 1.65
			e.special_cd = 2.0
		Archetype.BOSS:
			var variant := GameData.get_boss_variant_for_key(key_level)
			e.boss_variant = str(variant["id"])
			e.display_name = str(variant["name"])
			var boss_hp_mult := 1.30 if tyrannical else 1.0
			var boss_dmg_mult := 1.20 if tyrannical else 1.0
			match e.boss_variant:
				"flame_weaver":
					e.radius = 30.0
					e.max_hp = 3900.0 * hp_scale * boss_hp_mult
					e.atk = 82.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 104.0
					e.attack_range = 175.0
					e.attack_cd = 1.65
					e.special_cd = 1.8
				"patchwerk":
					e.radius = 38.0
					e.max_hp = 4900.0 * hp_scale * boss_hp_mult
					e.atk = 88.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 88.0
					e.attack_range = 76.0
					e.attack_cd = 1.45
					e.special_cd = 2.1
				_:
					e.radius = 34.0
					e.max_hp = 4300.0 * hp_scale * boss_hp_mult
					e.atk = 78.0 * dmg_scale * boss_dmg_mult
					e.move_speed = 96.0
					e.attack_range = 72.0
					e.attack_cd = 1.5
					e.special_cd = 2.2

	e.hp = e.max_hp
	return e

func get_effective_speed() -> float:
	var spd := move_speed
	if slow_timer > 0.0:
		spd *= 0.70
	if boss_haste_timer > 0.0:
		spd *= 1.35
	if boss_phase2:
		spd *= 1.22
	return spd

func apply_bolster() -> void:
	if bolster_stacks >= 5 or archetype == Archetype.BOSS:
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
	var mult := 0.22 if archetype == Archetype.BOSS else (0.55 if archetype == Archetype.ELITE else 1.0)
	knockback_vel += impulse * mult

func tick_visuals(dt: float, room_center_y: float) -> void:
	visual_scale = visual_scale.lerp(Vector2.ONE, clampf(dt * 12.0, 0.0, 1.0))
	visual_facing = lerp_angle(visual_facing, facing_angle, clampf(dt * 14.0, 0.0, 1.0))
	hit_jitter = maxf(0.0, hit_jitter - dt)
	if knockback_vel.length_squared() > 9.0:
		pos += knockback_vel * dt
		knockback_vel *= exp(-11.0 * dt)
		pos.x = clampf(pos.x, -GameData.ARENA_HALF_WIDTH + radius, GameData.ARENA_HALF_WIDTH - radius)
		pos.y = clampf(pos.y, room_center_y - GameData.ROOM_LENGTH * 0.45, room_center_y + GameData.ROOM_LENGTH * 0.45)
	else:
		knockback_vel = Vector2.ZERO

func start_melee_windup(p_dmg: float, p_duration: float = 0.34) -> void:
	attack_windup_pending = true
	attack_windup_dmg = p_dmg
	attack_windup_max = p_duration
	attack_windup = p_duration
	visual_scale = Vector2(0.90, 1.14)

func cancel_melee_windup() -> void:
	attack_windup_pending = false
	attack_windup = 0.0
	attack_windup_dmg = 0.0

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
			return Color(0.56, 0.68, 0.34)
		Archetype.CASTER:
			return Color(0.55, 0.30, 0.85)
		Archetype.ELITE:
			return Color(0.84, 0.36, 0.22)
		Archetype.BOSS:
			match boss_variant:
				"flame_weaver":
					return Color(0.92, 0.38, 0.12)
				"patchwerk":
					return Color(0.26, 0.62, 0.26)
				_:
					return Color(0.72, 0.14, 0.22)
	return Color.WHITE
