class_name FloatingTextItem
extends RefCounted

## 魔兽风格飘字（白字普攻、大号黄字暴击、血红斩杀、金蓝弹反/打断、绿字回血）

var pos: Vector2
var vel: Vector2
var text: String
var color: Color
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
	p_pop: float = 1.35
) -> void:
	pos = p_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-10.0, 4.0))
	vel = Vector2(randf_range(-24.0, 24.0), -82.0)
	text = p_text
	color = p_color
	font_size = p_font_size
	life = p_life
	max_life = p_life
	scale_pop = p_pop

func update(dt: float) -> bool:
	life -= dt
	pos += vel * dt
	vel.y *= pow(0.18, dt)
	vel.x *= pow(0.35, dt)
	return life > 0.0

func get_alpha() -> float:
	var ratio := clampf(life / max_life, 0.0, 1.0)
	return clampf(ratio * 2.2, 0.0, 1.0)

func get_scale() -> float:
	var age := max_life - life
	if age < 0.10:
		return lerpf(scale_pop, 1.0, age / 0.10)
	return 1.0
