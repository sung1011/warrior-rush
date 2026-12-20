class_name VfxItem
extends RefCounted

## 程序化 2.5D 战斗特效（刀光扇形、冲击波、残影、斩杀血痕、连锁闪电、火星粒子、落地裂纹）

enum Kind {
	SLASH_ARC,
	SHOCKWAVE,
	AFTERIMAGE,
	EXECUTE_SLASH,
	LIGHTNING_ARC,
	SPARK,
	CRATER,
}

var kind: Kind
var pos: Vector2
var end_pos: Vector2
var vel: Vector2 = Vector2.ZERO
var angle: float = 0.0
var arc_span: float = 1.6
var radius: float = 60.0
var max_radius: float = 120.0
var color: Color = Color.WHITE
var life: float = 0.25
var max_life: float = 0.25
var line_width: float = 6.0

static func make_slash(p_pos: Vector2, p_angle: float, p_radius: float, p_span: float, p_color: Color, p_life: float = 0.18, p_width: float = 9.0) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.SLASH_ARC
	v.pos = p_pos
	v.angle = p_angle
	v.radius = p_radius
	v.arc_span = p_span
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.line_width = p_width
	return v

static func make_shockwave(p_pos: Vector2, p_start_r: float, p_end_r: float, p_color: Color, p_life: float = 0.32, p_width: float = 6.0) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.SHOCKWAVE
	v.pos = p_pos
	v.radius = p_start_r
	v.max_radius = p_end_r
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.line_width = p_width
	return v

static func make_afterimage(p_pos: Vector2, p_radius: float, p_color: Color, p_life: float = 0.22) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.AFTERIMAGE
	v.pos = p_pos
	v.radius = p_radius
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	return v

static func make_execute_slash(p_from: Vector2, p_to: Vector2, p_color: Color = Color(1.0, 0.16, 0.24)) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.EXECUTE_SLASH
	v.pos = p_from
	v.end_pos = p_to
	v.color = p_color
	v.life = 0.28
	v.max_life = 0.28
	v.line_width = 10.0
	return v

static func make_lightning(p_from: Vector2, p_to: Vector2, p_color: Color = Color(0.42, 0.92, 1.0)) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.LIGHTNING_ARC
	v.pos = p_from
	v.end_pos = p_to
	v.color = p_color
	v.life = 0.22
	v.max_life = 0.22
	v.line_width = 4.5
	return v

static func make_spark(p_pos: Vector2, p_vel: Vector2, p_color: Color, p_radius: float = 4.0, p_life: float = 0.32) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.SPARK
	v.pos = p_pos
	v.vel = p_vel
	v.color = p_color
	v.radius = p_radius
	v.life = p_life
	v.max_life = p_life
	return v

static func make_crater(p_pos: Vector2, p_radius: float, p_life: float = 1.4) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.CRATER
	v.pos = p_pos
	v.radius = p_radius
	v.color = Color(0.95, 0.45, 0.18)
	v.life = p_life
	v.max_life = p_life
	return v

func update(dt: float) -> bool:
	life -= dt
	if kind == Kind.SPARK:
		pos += vel * dt
		vel *= pow(0.08, dt)
	return life > 0.0

func progress() -> float:
	return clampf(1.0 - (life / max_life), 0.0, 1.0)
