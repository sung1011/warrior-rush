class_name LootOrb
extends RefCounted

## 物理抛物线弹出 + 磁吸飞向战士的血球/怒气球/金币/装备光柱（大幅提升破坏与击杀的正反馈）

enum Kind {
	HEAL,
	RAGE,
	GOLD,
	GEAR,
}

var kind: Kind
var pos: Vector2
var vel: Vector2
var value: float
var age: float = 0.0
var z_height: float = 10.0
var z_vel: float = 140.0
var hover_duration: float = 0.28
var collected: bool = false
var gear_item: Dictionary = {}
var custom_color: Color = Color.WHITE

func _init(p_kind: Kind, p_pos: Vector2, p_value: float) -> void:
	kind = p_kind
	pos = p_pos
	value = p_value
	var ang := randf() * TAU
	if kind == Kind.GEAR:
		vel = Vector2(cos(ang), sin(ang)) * randf_range(52.0, 96.0)
		z_vel = randf_range(165.0, 220.0)
		hover_duration = 0.95
	else:
		vel = Vector2(cos(ang), sin(ang)) * randf_range(75.0, 145.0)
		z_vel = randf_range(120.0, 190.0)
		hover_duration = 0.34 if kind == Kind.GOLD else 0.28

static func make_gear(p_pos: Vector2, p_item: Dictionary) -> LootOrb:
	var orb := LootOrb.new(Kind.GEAR, p_pos, 1.0)
	orb.gear_item = p_item
	var r_info := GameData.get_rarity_info(str(p_item.get("rarity", "common")))
	orb.custom_color = r_info.get("color", Color.WHITE)
	var rank := int(r_info.get("rank", 0))
	orb.hover_duration = 1.15 if rank >= 3 else 0.95
	return orb

func is_magneting() -> bool:
	return age >= hover_duration

func update(dt: float, target_pos: Vector2) -> bool:
	age += dt
	if age < hover_duration:
		# 初始弹出、地面弹跳与光柱展示悬停
		pos += vel * dt
		vel *= pow(0.14 if kind == Kind.GEAR else 0.20, dt)
		z_vel -= 680.0 * dt
		z_height = maxf(0.0, z_height + z_vel * dt)
		if z_height <= 0.0:
			z_vel = absf(z_vel) * (0.28 if kind == Kind.GEAR else 0.35)
			if absf(z_vel) < 24.0:
				z_vel = 0.0
	else:
		# 强力磁吸加速飞向战士
		z_height = lerpf(z_height, 8.0, clampf(dt * 10.0, 0.0, 1.0))
		var to_w := target_pos - pos
		var d := to_w.length()
		if d <= 26.0 or age > hover_duration + 2.1:
			collected = true
			return false
		var spd := lerpf(240.0, 640.0, clampf((age - hover_duration) * 2.2, 0.0, 1.0))
		pos += to_w.normalized() * spd * dt
	return true

func get_color() -> Color:
	match kind:
		Kind.HEAL:
			return Color(0.28, 0.98, 0.54)
		Kind.RAGE:
			return Color(1.0, 0.62, 0.16)
		Kind.GOLD:
			return Color(1.0, 0.86, 0.26)
		Kind.GEAR:
			return custom_color
	return Color.WHITE
