class_name VfxItem
extends RefCounted

## v0.6 高质感多层战斗特效数据结构（支持 Additive 辉光月牙刀光、打击星芒、碎石抛物线、持久贴花与剪影残影）

enum Kind {
	SLASH_ARC,
	SHOCKWAVE,
	AFTERIMAGE,
	EXECUTE_SLASH,
	LIGHTNING_ARC,
	SPARK,
	CRATER,
	HIT_STAR,
	DEBRIS,
	SMOKE_PUFF,
	LIGHT_BURST,
	BLOOD_DECAL,
	SCORCH_DECAL,
	LAVA_CRACK,
	REFLECT_BURST,
}

var kind: Kind
var pos: Vector2
var end_pos: Vector2
var vel: Vector2 = Vector2.ZERO
var angle: float = 0.0
var spin_speed: float = 0.0
var arc_span: float = 1.6
var radius: float = 60.0
var max_radius: float = 120.0
var color: Color = Color.WHITE
var life: float = 0.25
var max_life: float = 0.25
var line_width: float = 6.0
var flip_y: bool = false
var z_height: float = 0.0
var z_vel: float = 0.0
var seed_val: int = 0

static func make_slash(
	p_pos: Vector2,
	p_angle: float,
	p_radius: float,
	p_span: float,
	p_color: Color,
	p_life: float = 0.20,
	p_width: float = 9.0,
	p_flip: bool = false
) -> VfxItem:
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
	v.flip_y = p_flip
	return v

static func make_shockwave(p_pos: Vector2, p_start_r: float, p_end_r: float, p_color: Color, p_life: float = 0.34, p_width: float = 6.5) -> VfxItem:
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

static func make_afterimage(p_pos: Vector2, p_radius: float, p_color: Color, p_life: float = 0.24, p_angle: float = -PI * 0.5) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.AFTERIMAGE
	v.pos = p_pos
	v.radius = p_radius
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.angle = p_angle
	return v

static func make_execute_slash(p_from: Vector2, p_to: Vector2, p_color: Color = Color(1.0, 0.16, 0.26)) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.EXECUTE_SLASH
	v.pos = p_from
	v.end_pos = p_to
	v.color = p_color
	v.life = 0.38
	v.max_life = 0.38
	v.line_width = 14.0
	return v

static func make_lightning(p_from: Vector2, p_to: Vector2, p_color: Color = Color(0.42, 0.92, 1.0)) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.LIGHTNING_ARC
	v.pos = p_from
	v.end_pos = p_to
	v.color = p_color
	v.life = 0.24
	v.max_life = 0.24
	v.line_width = 5.0
	v.seed_val = randi()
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

static func make_hit_star(p_pos: Vector2, p_radius: float, p_color: Color, p_life: float = 0.16) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.HIT_STAR
	v.pos = p_pos
	v.radius = p_radius
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

static func make_debris(p_pos: Vector2, p_vel: Vector2, p_color: Color, p_size: float = 5.0, p_life: float = 0.55) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.DEBRIS
	v.pos = p_pos
	v.vel = p_vel
	v.color = p_color
	v.radius = p_size
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	v.spin_speed = randf_range(-14.0, 14.0)
	v.z_height = 6.0
	v.z_vel = randf_range(120.0, 230.0)
	return v

static func make_smoke(p_pos: Vector2, p_vel: Vector2, p_start_r: float, p_end_r: float, p_color: Color, p_life: float = 0.45) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.SMOKE_PUFF
	v.pos = p_pos
	v.vel = p_vel
	v.radius = p_start_r
	v.max_radius = p_end_r
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

static func make_light_burst(p_pos: Vector2, p_radius: float, p_color: Color, p_life: float = 0.22) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.LIGHT_BURST
	v.pos = p_pos
	v.radius = p_radius
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	return v

static func make_lava_crack(p_pos: Vector2, p_radius: float, p_life: float = 2.8) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.LAVA_CRACK
	v.pos = p_pos
	v.radius = p_radius
	v.color = Color(1.0, 0.46, 0.12)
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	v.seed_val = randi() & 0x7fff
	return v

static func make_reflect_burst(p_pos: Vector2, p_radius: float = 178.0, p_life: float = 0.46) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.REFLECT_BURST
	v.pos = p_pos
	v.radius = 22.0
	v.max_radius = p_radius
	v.color = Color(0.45, 0.96, 1.0)
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

static func make_crater(p_pos: Vector2, p_radius: float, p_life: float = 5.5) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.CRATER
	v.pos = p_pos
	v.radius = p_radius
	v.color = Color(0.98, 0.48, 0.18)
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

static func make_blood_decal(p_pos: Vector2, p_radius: float = 28.0, p_life: float = 7.5) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.BLOOD_DECAL
	v.pos = p_pos
	v.radius = p_radius
	v.color = Color(0.68, 0.08, 0.14, 0.72)
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

static func make_scorch_decal(p_pos: Vector2, p_radius: float = 34.0, p_color: Color = Color(0.18, 0.14, 0.22, 0.65), p_life: float = 6.0) -> VfxItem:
	var v := VfxItem.new()
	v.kind = Kind.SCORCH_DECAL
	v.pos = p_pos
	v.radius = p_radius
	v.color = p_color
	v.life = p_life
	v.max_life = p_life
	v.angle = randf() * TAU
	return v

func is_decal() -> bool:
	return kind == Kind.CRATER or kind == Kind.BLOOD_DECAL or kind == Kind.SCORCH_DECAL

func update(dt: float) -> bool:
	life -= dt
	match kind:
		Kind.SPARK:
			pos += vel * dt
			vel *= pow(0.05, dt)
		Kind.DEBRIS:
			pos += vel * dt
			vel *= pow(0.30, dt)
			angle += spin_speed * dt
			z_vel -= 680.0 * dt
			z_height += z_vel * dt
			if z_height <= 0.0:
				z_height = 0.0
				z_vel = absf(z_vel) * 0.32
				vel *= 0.65
		Kind.SMOKE_PUFF:
			pos += vel * dt
			vel *= pow(0.18, dt)
	return life > 0.0

func progress() -> float:
	return clampf(1.0 - (life / maxf(0.001, max_life)), 0.0, 1.0)
