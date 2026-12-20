class_name FloatingTextItem
extends RefCounted

## v0.6 魔兽 × Hades 风格飘字：抛物线弹射暴击、弹性缩放、清晰粗描边与分层视觉权重

var pos: Vector2
var vel: Vector2
var gravity: float = 0.0
var text: String
var color: Color
var outline_color: Color = Color(0.05, 0.02, 0.04, 0.95)
var outline_size: int = 4
var font_size: int
var life: float
var max_life: float
var scale_pop: float = 1.0

func _init(
	p_pos: Vector2,
	p_text: String,
	p_color: Color,
	p_font_size: int = 18,
	p_life: float = 0.85,
	p_pop: float = 1.35,
	p_arc_burst: bool = false
) -> void:
	pos = p_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-12.0, 4.0))
	if p_arc_burst:
		vel = Vector2(randf_range(-86.0, 86.0), randf_range(-155.0, -115.0))
		gravity = 320.0
		outline_size = 5
	else:
		vel = Vector2(randf_range(-26.0, 26.0), -86.0)
		gravity = 0.0
		outline_size = 4 if p_font_size >= 18 else 3
	text = p_text
	color = p_color
	font_size = p_font_size
	life = p_life
	max_life = p_life
	scale_pop = p_pop

func update(dt: float) -> bool:
	life -= dt
	pos += vel * dt
	if gravity > 0.0:
		vel.y += gravity * dt
		vel.x *= pow(0.35, dt)
	else:
		vel.y *= pow(0.18, dt)
		vel.x *= pow(0.35, dt)
	return life > 0.0

func get_alpha() -> float:
	var ratio := clampf(life / maxf(0.001, max_life), 0.0, 1.0)
	return clampf(ratio * 2.4, 0.0, 1.0)

func get_scale() -> float:
	var age := max_life - life
	if age < 0.06:
		return lerpf(0.65, scale_pop, age / 0.06)
	elif age < 0.16:
		return lerpf(scale_pop, 1.0, (age - 0.06) / 0.10)
	return 1.0
