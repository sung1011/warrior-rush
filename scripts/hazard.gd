class_name HazardEntity
extends RefCounted

## 地面持续/延迟效果：灼热路径、烈焰火环、血池、三连余震、火山喷发、Boss 陨石预警

enum Kind {
	LAVA_LINE,       # 灼热路径/裂地锤裂隙：可被大跳引爆
	FIRE_RING,       # 烈焰刀锋：大风车过载火环
	BLOOD_POOL,      # 大秘境词缀/缝合怪：腐蚀毒池（伤玩家）
	DELAYED_QUAKE,   # 三连余震：延迟地震波（伤敌人）
	VOLCANO_PLUME,   # 火山词缀 / 烈焰织法者陨石红圈（延时爆炸伤玩家）
}

var kind: Kind
var pos: Vector2
var end_pos: Vector2
var radius: float = 75.0
var life: float = 3.0
var max_life: float = 3.0
var tick_timer: float = 0.0
var tick_interval: float = 0.45
var damage: float = 35.0
var triggered: bool = false
var force_crit: bool = false
var dmg_source: String = ""
var pool_style: String = "blood" # "blood" / "acid" / "fire"
var leave_pool_dmg: float = 0.0
var leave_pool_style: String = "fire"

static func make_lava_line(p_from: Vector2, p_to: Vector2, p_dmg: float) -> HazardEntity:
	var h := HazardEntity.new()
	h.kind = Kind.LAVA_LINE
	h.pos = p_from
	h.end_pos = p_to
	h.radius = 28.0
	h.life = 5.0
	h.max_life = 5.0
	h.tick_interval = 0.45
	h.damage = p_dmg
	return h

static func make_fire_ring(p_pos: Vector2, p_radius: float, p_dmg: float) -> HazardEntity:
	var h := HazardEntity.new()
	h.kind = Kind.FIRE_RING
	h.pos = p_pos
	h.radius = p_radius
	h.life = 3.0
	h.max_life = 3.0
	h.tick_interval = 0.4
	h.damage = p_dmg
	return h

static func make_blood_pool(p_pos: Vector2, p_dmg: float, p_radius: float = 54.0, p_life: float = 5.5, p_style: String = "blood") -> HazardEntity:
	var h := HazardEntity.new()
	h.kind = Kind.BLOOD_POOL
	h.pos = p_pos
	h.radius = p_radius
	h.life = p_life
	h.max_life = p_life
	h.tick_interval = 0.55
	h.damage = p_dmg
	h.pool_style = p_style
	return h

static func make_delayed_quake(p_pos: Vector2, p_radius: float, p_delay: float, p_dmg: float) -> HazardEntity:
	var h := HazardEntity.new()
	h.kind = Kind.DELAYED_QUAKE
	h.pos = p_pos
	h.radius = p_radius
	h.life = p_delay
	h.max_life = p_delay
	h.damage = p_dmg
	return h

static func make_volcano_plume(p_pos: Vector2, p_radius: float, p_delay: float, p_dmg: float, p_leave_pool_dmg: float = 0.0, p_leave_style: String = "fire") -> HazardEntity:
	var h := HazardEntity.new()
	h.kind = Kind.VOLCANO_PLUME
	h.pos = p_pos
	h.radius = p_radius
	h.life = p_delay
	h.max_life = p_delay
	h.damage = p_dmg
	h.leave_pool_dmg = p_leave_pool_dmg
	h.leave_pool_style = p_leave_style
	return h
