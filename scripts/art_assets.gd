class_name ArtAssets
extends RefCounted

## 统一美术纹理、技能图标、着色器与 Additive 混合材质缓存（零运行时重复加载）

static var _loaded: bool = false

static var tex_stone_floor: Texture2D
static var tex_boss_carpet: Texture2D
static var tex_glow_soft: Texture2D
static var tex_slash_crescent: Texture2D
static var tex_hit_star: Texture2D
static var tex_rune_ring: Texture2D
static var tex_crater_decal: Texture2D
static var tex_smoke_puff: Texture2D
static var tex_blood_splat: Texture2D

static var icon_charge: Texture2D
static var icon_bladestorm: Texture2D
static var icon_leap: Texture2D
static var icon_reflect: Texture2D
static var icon_execute: Texture2D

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
	tex_hit_star = load("res://assets/textures/vfx_hit_star.png")
	tex_rune_ring = load("res://assets/textures/vfx_rune_ring.png")
	tex_crater_decal = load("res://assets/textures/vfx_crater_decal.png")
	tex_smoke_puff = load("res://assets/textures/vfx_smoke_puff.png")
	tex_blood_splat = load("res://assets/textures/vfx_blood_splat.png")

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
