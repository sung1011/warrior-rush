class_name LootOrb
extends RefCounted

## 物理抛物线弹出 + 磁吸飞向战士的血球/怒气球（大幅提升破坏木桶/火盆与击杀的正反馈）

enum Kind {
	HEAL,
	RAGE,
}

var kind: Kind
var pos: Vector2
var vel: Vector2
var value: float
var age: float = 0.0
var z_height: float = 10.0
var z_vel: float = 140.0
var collected: bool = false

func _init(p_kind: Kind, p_pos: Vector2, p_value: float) -> void:
	kind = p_kind
	pos = p_pos
	value = p_value
	var ang := randf() * TAU
	vel = Vector2(cos(ang), sin(ang)) * randf_range(75.0, 145.0)
	z_vel = randf_range(120.0, 190.0)

func update(dt: float, target_pos: Vector2) -> bool:
	age += dt
	if age < 0.28:
		# 初始弹出与地面弹跳
		pos += vel * dt
		vel *= pow(0.20, dt)
		z_vel -= 680.0 * dt
		z_height = maxf(0.0, z_height + z_vel * dt)
		if z_height <= 0.0:
			z_vel = absf(z_vel) * 0.35
	else:
		# 强力磁吸加速飞向战士
		z_height = lerpf(z_height, 8.0, clampf(dt * 10.0, 0.0, 1.0))
		var to_w := target_pos - pos
		var d := to_w.length()
		if d <= 26.0 or age > 2.4:
			collected = true
			return false
		var spd := lerpf(240.0, 620.0, clampf((age - 0.28) * 2.2, 0.0, 1.0))
		pos += to_w.normalized() * spd * dt
	return true

func get_color() -> Color:
	return Color(0.28, 0.98, 0.54) if kind == Kind.HEAL else Color(1.0, 0.62, 0.16)
