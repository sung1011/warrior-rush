class_name ArtAssets
extends RefCounted

## 统一美术纹理、2.5D 角色/武器/Boss/道具精灵、技能图标、着色器与 Additive 混合材质缓存

static var _loaded: bool = false

# 环境与 VFX 贴图
static var tex_stone_floor: Texture2D
static var tex_boss_carpet: Texture2D
static var tex_glow_soft: Texture2D
static var tex_slash_crescent: Texture2D
static var tex_vortex_flame: Texture2D
static var tex_hit_star: Texture2D
static var tex_rune_ring: Texture2D
static var tex_crater_decal: Texture2D
static var tex_smoke_puff: Texture2D
static var tex_blood_splat: Texture2D

# 2.5D 4x超采样角色、武器、怪物、Boss 与地牢道具精灵
static var spr_warrior_arms: Texture2D
static var spr_warrior_fury: Texture2D
static var spr_warrior_prot: Texture2D
static var spr_weapon_thunderfury: Texture2D
static var spr_weapon_shadowmourne: Texture2D
static var spr_weapon_earthshaker: Texture2D
static var spr_shield_prot: Texture2D
static var spr_enemy_grunt: Texture2D
static var spr_enemy_caster: Texture2D
static var spr_enemy_elite: Texture2D
static var spr_boss_iron_lord: Texture2D
static var spr_boss_flame_weaver: Texture2D
static var spr_boss_patchwerk: Texture2D
static var spr_prop_barrel: Texture2D
static var spr_prop_brazier: Texture2D

# 专属技能图标
static var icon_charge: Texture2D
static var icon_bladestorm: Texture2D
static var icon_leap: Texture2D
static var icon_reflect: Texture2D
static var icon_execute: Texture2D

# WebGL2 兼容着色器与混合材质
static var shader_vignette: Shader
static var shader_power_aura: Shader
static var shader_metallic_sheen: Shader
static var mat_additive: CanvasItemMaterial

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true

	tex_stone_floor = load("res://assets/textures/dungeon_stone_tile.png")
	tex_boss_carpet = load("res://assets/textures/boss_carpet_tile.png")
	tex_glow_soft = load("res://assets/textures/vfx_glow_soft.png")
	tex_slash_crescent = load("res://assets/textures/vfx_slash_crescent.png")
	tex_vortex_flame = load("res://assets/textures/vfx_vortex_flame.png")
	tex_hit_star = load("res://assets/textures/vfx_hit_star.png")
	tex_rune_ring = load("res://assets/textures/vfx_rune_ring.png")
	tex_crater_decal = load("res://assets/textures/vfx_crater_decal.png")
	tex_smoke_puff = load("res://assets/textures/vfx_smoke_puff.png")
	tex_blood_splat = load("res://assets/textures/vfx_blood_splat.png")

	spr_warrior_arms = load("res://assets/textures/sprites/warrior_arms.png")
	spr_warrior_fury = load("res://assets/textures/sprites/warrior_fury.png")
	spr_warrior_prot = load("res://assets/textures/sprites/warrior_prot.png")
	spr_weapon_thunderfury = load("res://assets/textures/sprites/weapon_thunderfury.png")
	spr_weapon_shadowmourne = load("res://assets/textures/sprites/weapon_shadowmourne.png")
	spr_weapon_earthshaker = load("res://assets/textures/sprites/weapon_earthshaker.png")
	spr_shield_prot = load("res://assets/textures/sprites/shield_prot.png")
	spr_enemy_grunt = load("res://assets/textures/sprites/enemy_grunt.png")
	spr_enemy_caster = load("res://assets/textures/sprites/enemy_caster.png")
	spr_enemy_elite = load("res://assets/textures/sprites/enemy_elite.png")
	spr_boss_iron_lord = load("res://assets/textures/sprites/boss_iron_lord.png")
	spr_boss_flame_weaver = load("res://assets/textures/sprites/boss_flame_weaver.png")
	spr_boss_patchwerk = load("res://assets/textures/sprites/boss_patchwerk.png")
	spr_prop_barrel = load("res://assets/textures/sprites/prop_barrel.png")
	spr_prop_brazier = load("res://assets/textures/sprites/prop_brazier.png")

	icon_charge = load("res://assets/icons/skill_charge.png")
	icon_bladestorm = load("res://assets/icons/skill_bladestorm.png")
	icon_leap = load("res://assets/icons/skill_leap.png")
	icon_reflect = load("res://assets/icons/skill_reflect.png")
	icon_execute = load("res://assets/icons/skill_execute.png")

	shader_vignette = load("res://assets/shaders/vignette_grade.gdshader")
	shader_power_aura = load("res://assets/shaders/power_aura.gdshader")
	shader_metallic_sheen = load("res://assets/shaders/metallic_sheen.gdshader")

	mat_additive = CanvasItemMaterial.new()
	mat_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

static func get_warrior_sprite(spec_id: String) -> Texture2D:
	ensure_loaded()
	match spec_id:
		"fury":
			return spr_warrior_fury
		"prot":
			return spr_warrior_prot
		_:
			return spr_warrior_arms

static func get_weapon_sprite(weapon_id: String) -> Texture2D:
	ensure_loaded()
	match weapon_id:
		"shadowmourne":
			return spr_weapon_shadowmourne
		"earthshaker":
			return spr_weapon_earthshaker
		_:
			return spr_weapon_thunderfury

static func get_enemy_sprite(archetype: int, boss_variant: String = "") -> Texture2D:
	ensure_loaded()
	match archetype:
		EnemyEntity.Archetype.BOSS:
			match boss_variant:
				"flame_weaver":
					return spr_boss_flame_weaver
				"patchwerk":
					return spr_boss_patchwerk
				_:
					return spr_boss_iron_lord
		EnemyEntity.Archetype.ELITE:
			return spr_enemy_elite
		EnemyEntity.Archetype.CASTER:
			return spr_enemy_caster
		_:
			return spr_enemy_grunt

static func get_additive_material() -> CanvasItemMaterial:
	ensure_loaded()
	return mat_additive

static func make_vignette_material() -> ShaderMaterial:
	ensure_loaded()
	var m := ShaderMaterial.new()
	m.shader = shader_vignette
	return m

static func make_power_aura_material() -> ShaderMaterial:
	ensure_loaded()
	var m := ShaderMaterial.new()
	m.shader = shader_power_aura
	return m

static func make_metallic_sheen_material() -> ShaderMaterial:
	ensure_loaded()
	var m := ShaderMaterial.new()
	m.shader = shader_metallic_sheen
	return m
