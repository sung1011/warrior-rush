class_name ProjectileEntity
extends RefCounted

## 弹道实体：敌方火球/暗影球（可被【盾反】反射）与战士【飞斧风暴】穿透飞斧

enum OwnerTeam {
	ENEMY,
	PLAYER,
}

var team: OwnerTeam
var pos: Vector2
var vel: Vector2
var radius: float = 11.0
var damage: float = 90.0
var color: Color = Color(1.0, 0.45, 0.15)
var life: float = 3.2
var piercing: bool = false
var is_reflected: bool = false
var is_axe: bool = false
var force_crit: bool = false
var staggers_on_reflect: bool = false
var parry_cue_played: bool = false
var spin_angle: float = 0.0
var source_enemy: EnemyEntity = null
var dmg_source: String = ""
var hit_enemy_ids: Array[int] = []

func _init(
	p_team: OwnerTeam,
	p_pos: Vector2,
	p_vel: Vector2,
	p_damage: float,
	p_radius: float = 11.0,
	p_color: Color = Color(1.0, 0.48, 0.15)
) -> void:
	team = p_team
	pos = p_pos
	vel = p_vel
	damage = p_damage
	radius = p_radius
	color = p_color

func update(dt: float) -> bool:
	life -= dt
	pos += vel * dt
	if is_axe:
		spin_angle += dt * 18.0
	return life > 0.0
