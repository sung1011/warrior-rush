class_name EnemyEntity
extends RefCounted

## 4 种核心怪物原型：杂兵、黄色读条法师、红圈砸地精英、组合机制守关 Boss

enum Archetype {
	MELEE,
	CASTER,
	ELITE,
	BOSS,
}

static var _next_id: int = 1

var id: int
var archetype: Archetype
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

# 异常状态
var stun_timer: float = 0.0
var root_timer: float = 0.0
var fear_timer: float = 0.0
var slow_timer: float = 0.0
var sunder_timer: float = 0.0
var bleed_timer: float = 0.0
var bleed_dps: float = 0.0
var bleed_acc: float = 0.0
var hit_flash: float = 0.0

func get_effective_speed() -> float:
	return move_speed * (0.70 if slow_timer > 0.0 else 1.0)

# 黄色可打断施法条
var is_casting: bool = false
var cast_interruptible: bool = true
var cast_name: String = ""
var cast_kind: String = ""
var cast_duration: float = 1.8
var cast_elapsed: float = 0.0
var special_cd: float = 2.6

# 地面红圈预警（精英 / Boss）
var is_telegraphing: bool = false
var telegraph_pos: Vector2 = Vector2.ZERO
var telegraph_radius: float = 95.0
var telegraph_duration: float = 1.35
var telegraph_elapsed: float = 0.0
var telegraph_dmg_mult: float = 2.4

# Boss 技能轮转索引
var boss_pattern_index: int = 0
var boss_summoned_once: bool = false

static func create(p_type: Archetype, p_pos: Vector2, key_level: int, tyrannical: bool = false) -> EnemyEntity:
	var e := EnemyEntity.new()
	e.id = _next_id
	_next_id += 1
	e.archetype = p_type
	e.pos = p_pos

	# 大秘境层数缩放（M+1 = 1.0x，每层温和增长）
	var hp_scale := 1.0 + float(maxi(0, key_level - 1)) * 0.22
	var dmg_scale := 1.0 + float(maxi(0, key_level - 1)) * 0.14

	match p_type:
		Archetype.MELEE:
			e.display_name = "地牢爪牙"
			e.radius = 16.0
			e.max_hp = 210.0 * hp_scale
			e.atk = 32.0 * dmg_scale
			e.move_speed = 128.0
			e.attack_range = 48.0
			e.attack_cd = 1.15
			e.attack_timer = randf_range(0.3, 0.9)
		Archetype.CASTER:
			e.display_name = "烈焰秘术师"
			e.radius = 17.0
			e.max_hp = 185.0 * hp_scale
			e.atk = 62.0 * dmg_scale
			e.move_speed = 92.0
			e.attack_range = 250.0
			e.attack_cd = 2.4
			e.special_cd = randf_range(1.1, 2.0)
		Archetype.ELITE:
			e.display_name = "碎颅重甲卫"
			e.radius = 25.0
			e.max_hp = 680.0 * hp_scale
			e.atk = 68.0 * dmg_scale
			e.move_speed = 94.0
			e.attack_range = 60.0
			e.attack_cd = 1.55
			e.special_cd = 2.6
		Archetype.BOSS:
			e.display_name = "铁棘领主 · 莫格"
			e.radius = 34.0
			var boss_hp_mult := 1.30 if tyrannical else 1.0
			var boss_dmg_mult := 1.20 if tyrannical else 1.0
			e.max_hp = 2350.0 * hp_scale * boss_hp_mult
			e.atk = 82.0 * dmg_scale * boss_dmg_mult
			e.move_speed = 102.0
			e.attack_range = 72.0
			e.attack_cd = 1.45
			e.special_cd = 2.2

	e.hp = e.max_hp
	return e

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
	hit_flash = 0.13
	return final_dmg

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
			return Color(0.72, 0.14, 0.22)
	return Color.WHITE
