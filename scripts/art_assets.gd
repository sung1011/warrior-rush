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

# 2.5D Blender 预渲染角色序列帧图集（含法线贴图 CanvasTexture）、武器、怪物、Boss 与地牢道具精灵
static var spr_warrior_arms: Texture2D
static var spr_warrior_fury: Texture2D
static var spr_warrior_prot: Texture2D
static var spr_warrior_arms_sheet: Texture2D
static var spr_warrior_fury_sheet: Texture2D
static var spr_warrior_prot_sheet: Texture2D
static var spr_weapon_thunderfury: Texture2D
static var spr_weapon_shadowmourne: Texture2D
static var spr_weapon_earthshaker: Texture2D
static var spr_shield_prot: Texture2D
static var spr_enemy_grunt: Texture2D
static var spr_enemy_caster: Texture2D
static var spr_enemy_elite: Texture2D
static var spr_enemy_grunt_sheet: Texture2D
static var spr_enemy_caster_sheet: Texture2D
static var spr_enemy_elite_sheet: Texture2D
static var spr_boss_iron_lord: Texture2D
static var spr_boss_flame_weaver: Texture2D
static var spr_boss_patchwerk: Texture2D
static var spr_boss_iron_lord_sheet: Texture2D
static var spr_boss_flame_weaver_sheet: Texture2D
static var spr_boss_patchwerk_sheet: Texture2D
static var spr_prop_barrel: Texture2D
static var spr_prop_barrel_broken: Texture2D
static var spr_prop_brazier: Texture2D
static var spr_prop_brazier_broken: Texture2D
static var spr_prop_pillar: Texture2D
static var spr_prop_arch_gate: Texture2D

# 专属技能图标
static var icon_charge: Texture2D
static var icon_bladestorm: Texture2D
static var icon_leap: Texture2D
static var icon_reflect: Texture2D
static var icon_execute: Texture2D
static var talent_icons: Dictionary = {}
static var gear_icons: Dictionary = {}

# WebGL2 兼容着色器与混合材质
static var shader_vignette: Shader
static var shader_power_aura: Shader
static var shader_metallic_sheen: Shader
static var mat_additive: CanvasItemMaterial
static var mat_unshaded: CanvasItemMaterial

static func _make_lit_tex(diff_path: String, norm_path: String = "", shininess: float = 0.68) -> Texture2D:
	var diff := load(diff_path) as Texture2D
	if diff == null:
		return null
	if norm_path != "" and ResourceLoader.exists(norm_path):
		var norm := load(norm_path) as Texture2D
		if norm != null:
			var ct := CanvasTexture.new()
			ct.diffuse_texture = diff
			ct.normal_texture = norm
			ct.specular_color = Color(1.0, 0.94, 0.84, 1.0)
			ct.specular_shininess = shininess
			return ct
	return diff

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true

	tex_stone_floor = _make_lit_tex("res://assets/textures/dungeon_stone_tile.png", "res://assets/textures/dungeon_stone_normal.png", 0.38)
	tex_boss_carpet = _make_lit_tex("res://assets/textures/boss_carpet_tile.png", "res://assets/textures/boss_carpet_normal.png", 0.30)
	tex_glow_soft = load("res://assets/textures/vfx_glow_soft.png")
	tex_slash_crescent = load("res://assets/textures/vfx_slash_crescent.png")
	tex_vortex_flame = load("res://assets/textures/vfx_vortex_flame.png")
	tex_hit_star = load("res://assets/textures/vfx_hit_star.png")
	tex_rune_ring = load("res://assets/textures/vfx_rune_ring.png")
	tex_crater_decal = load("res://assets/textures/vfx_crater_decal.png")
	tex_smoke_puff = load("res://assets/textures/vfx_smoke_puff.png")
	tex_blood_splat = load("res://assets/textures/vfx_blood_splat.png")

	# 首帧仅预载标题页/第1房立即可见的道具、盾牌与基础图标；3位Boss/精英/未出场专精序列帧按需懒加载
	spr_shield_prot = _make_lit_tex("res://assets/textures/sprites/shield_prot.png", "res://assets/textures/sprites/shield_prot_n.png", 0.85)
	spr_prop_barrel = _make_lit_tex("res://assets/textures/sprites/prop_barrel.png", "res://assets/textures/sprites/prop_barrel_n.png", 0.45)
	spr_prop_barrel_broken = _make_lit_tex("res://assets/textures/sprites/prop_barrel_broken.png", "res://assets/textures/sprites/prop_barrel_broken_n.png", 0.40)
	spr_prop_brazier = _make_lit_tex("res://assets/textures/sprites/prop_brazier.png", "res://assets/textures/sprites/prop_brazier_n.png", 0.72)
	spr_prop_brazier_broken = _make_lit_tex("res://assets/textures/sprites/prop_brazier_broken.png", "res://assets/textures/sprites/prop_brazier_broken_n.png", 0.65)
	spr_prop_pillar = _make_lit_tex("res://assets/textures/sprites/prop_pillar.png", "res://assets/textures/sprites/prop_pillar_n.png", 0.55)
	spr_prop_arch_gate = _make_lit_tex("res://assets/textures/sprites/prop_arch_gate.png", "res://assets/textures/sprites/prop_arch_gate_n.png", 0.62)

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
	mat_additive.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

	mat_unshaded = CanvasItemMaterial.new()
	mat_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED

static func get_warrior_sprite(spec_id: String) -> Texture2D:
	ensure_loaded()
	match spec_id:
		"fury":
			if spr_warrior_fury == null:
				spr_warrior_fury = _make_lit_tex("res://assets/textures/sprites/warrior_fury.png", "res://assets/textures/sprites/warrior_fury_n.png", 0.76)
			return spr_warrior_fury
		"prot":
			if spr_warrior_prot == null:
				spr_warrior_prot = _make_lit_tex("res://assets/textures/sprites/warrior_prot.png", "res://assets/textures/sprites/warrior_prot_n.png", 0.82)
			return spr_warrior_prot
		_:
			if spr_warrior_arms == null:
				spr_warrior_arms = _make_lit_tex("res://assets/textures/sprites/warrior_arms.png", "res://assets/textures/sprites/warrior_arms_n.png", 0.78)
			return spr_warrior_arms

static func get_warrior_sheet(spec_id: String) -> Texture2D:
	ensure_loaded()
	match spec_id:
		"fury":
			if spr_warrior_fury_sheet == null:
				spr_warrior_fury_sheet = _make_lit_tex("res://assets/textures/sprites/warrior_fury_sheet.png", "res://assets/textures/sprites/warrior_fury_sheet_n.png", 0.76)
			return spr_warrior_fury_sheet
		"prot":
			if spr_warrior_prot_sheet == null:
				spr_warrior_prot_sheet = _make_lit_tex("res://assets/textures/sprites/warrior_prot_sheet.png", "res://assets/textures/sprites/warrior_prot_sheet_n.png", 0.82)
			return spr_warrior_prot_sheet
		_:
			if spr_warrior_arms_sheet == null:
				spr_warrior_arms_sheet = _make_lit_tex("res://assets/textures/sprites/warrior_arms_sheet.png", "res://assets/textures/sprites/warrior_arms_sheet_n.png", 0.78)
			return spr_warrior_arms_sheet

static func get_weapon_sprite(weapon_id: String) -> Texture2D:
	ensure_loaded()
	match weapon_id:
		"shadowmourne":
			if spr_weapon_shadowmourne == null:
				spr_weapon_shadowmourne = _make_lit_tex("res://assets/textures/sprites/weapon_shadowmourne.png", "res://assets/textures/sprites/weapon_shadowmourne_n.png", 0.84)
			return spr_weapon_shadowmourne
		"earthshaker":
			if spr_weapon_earthshaker == null:
				spr_weapon_earthshaker = _make_lit_tex("res://assets/textures/sprites/weapon_earthshaker.png", "res://assets/textures/sprites/weapon_earthshaker_n.png", 0.75)
			return spr_weapon_earthshaker
		_:
			if spr_weapon_thunderfury == null:
				spr_weapon_thunderfury = _make_lit_tex("res://assets/textures/sprites/weapon_thunderfury.png", "res://assets/textures/sprites/weapon_thunderfury_n.png", 0.88)
			return spr_weapon_thunderfury

static func get_enemy_sprite(archetype: int, boss_variant: String = "") -> Texture2D:
	ensure_loaded()
	match archetype:
		EnemyEntity.Archetype.BOSS:
			match boss_variant:
				"flame_weaver":
					if spr_boss_flame_weaver == null:
						spr_boss_flame_weaver = _make_lit_tex("res://assets/textures/sprites/boss_flame_weaver.png", "res://assets/textures/sprites/boss_flame_weaver_n.png", 0.70)
					return spr_boss_flame_weaver
				"patchwerk":
					if spr_boss_patchwerk == null:
						spr_boss_patchwerk = _make_lit_tex("res://assets/textures/sprites/boss_patchwerk.png", "res://assets/textures/sprites/boss_patchwerk_n.png", 0.58)
					return spr_boss_patchwerk
				_:
					if spr_boss_iron_lord == null:
						spr_boss_iron_lord = _make_lit_tex("res://assets/textures/sprites/boss_iron_lord.png", "res://assets/textures/sprites/boss_iron_lord_n.png", 0.82)
					return spr_boss_iron_lord
		EnemyEntity.Archetype.ELITE, EnemyEntity.Archetype.SHIELD_BEARER:
			if spr_enemy_elite == null:
				spr_enemy_elite = _make_lit_tex("res://assets/textures/sprites/enemy_elite.png", "res://assets/textures/sprites/enemy_elite_n.png", 0.76)
			return spr_enemy_elite
		EnemyEntity.Archetype.CASTER, EnemyEntity.Archetype.PRIEST:
			if spr_enemy_caster == null:
				spr_enemy_caster = _make_lit_tex("res://assets/textures/sprites/enemy_caster.png", "res://assets/textures/sprites/enemy_caster_n.png", 0.52)
			return spr_enemy_caster
		_:
			if spr_enemy_grunt == null:
				spr_enemy_grunt = _make_lit_tex("res://assets/textures/sprites/enemy_grunt.png", "res://assets/textures/sprites/enemy_grunt_n.png", 0.62)
			return spr_enemy_grunt

static func get_enemy_sheet(archetype: int, boss_variant: String = "") -> Texture2D:
	ensure_loaded()
	match archetype:
		EnemyEntity.Archetype.BOSS:
			match boss_variant:
				"flame_weaver":
					if spr_boss_flame_weaver_sheet == null:
						spr_boss_flame_weaver_sheet = _make_lit_tex("res://assets/textures/sprites/boss_flame_weaver_sheet.png", "res://assets/textures/sprites/boss_flame_weaver_sheet_n.png", 0.70)
					return spr_boss_flame_weaver_sheet
				"patchwerk":
					if spr_boss_patchwerk_sheet == null:
						spr_boss_patchwerk_sheet = _make_lit_tex("res://assets/textures/sprites/boss_patchwerk_sheet.png", "res://assets/textures/sprites/boss_patchwerk_sheet_n.png", 0.58)
					return spr_boss_patchwerk_sheet
				_:
					if spr_boss_iron_lord_sheet == null:
						spr_boss_iron_lord_sheet = _make_lit_tex("res://assets/textures/sprites/boss_iron_lord_sheet.png", "res://assets/textures/sprites/boss_iron_lord_sheet_n.png", 0.82)
					return spr_boss_iron_lord_sheet
		EnemyEntity.Archetype.ELITE, EnemyEntity.Archetype.SHIELD_BEARER:
			if spr_enemy_elite_sheet == null:
				spr_enemy_elite_sheet = _make_lit_tex("res://assets/textures/sprites/enemy_elite_sheet.png", "res://assets/textures/sprites/enemy_elite_sheet_n.png", 0.76)
			return spr_enemy_elite_sheet
		EnemyEntity.Archetype.CASTER, EnemyEntity.Archetype.PRIEST:
			if spr_enemy_caster_sheet == null:
				spr_enemy_caster_sheet = _make_lit_tex("res://assets/textures/sprites/enemy_caster_sheet.png", "res://assets/textures/sprites/enemy_caster_sheet_n.png", 0.52)
			return spr_enemy_caster_sheet
		_:
			if spr_enemy_grunt_sheet == null:
				spr_enemy_grunt_sheet = _make_lit_tex("res://assets/textures/sprites/enemy_grunt_sheet.png", "res://assets/textures/sprites/enemy_grunt_sheet_n.png", 0.62)
			return spr_enemy_grunt_sheet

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

static func get_talent_icon(talent_id: String) -> Texture2D:
	ensure_loaded()
	if not talent_icons.has(talent_id):
		var p := "res://assets/icons/talent_%s.png" % talent_id
		if ResourceLoader.exists(p):
			talent_icons[talent_id] = load(p) as Texture2D
	return talent_icons.get(talent_id, null) as Texture2D

static var legendary_icons: Dictionary = {}

static func get_gear_icon(slot_id: String) -> Texture2D:
	ensure_loaded()
	if not gear_icons.has(slot_id):
		var p := "res://assets/icons/gear_%s.png" % slot_id
		if ResourceLoader.exists(p):
			gear_icons[slot_id] = load(p) as Texture2D
	return gear_icons.get(slot_id, null) as Texture2D

static func get_legendary_icon(leg_id: String) -> Texture2D:
	ensure_loaded()
	if leg_id == "":
		return null
	if not legendary_icons.has(leg_id):
		var p := "res://assets/icons/leg_%s.png" % leg_id
		if ResourceLoader.exists(p):
			legendary_icons[leg_id] = load(p) as Texture2D
	return legendary_icons.get(leg_id, null) as Texture2D

