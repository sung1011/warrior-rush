extends Node

## Warrior Rush 全局数值配置：三系专精、6 件传奇装备、15 个肉鸽心能词条与大秘境词缀

const VIEWPORT_WIDTH := 540.0
const VIEWPORT_HEIGHT := 960.0

# 战斗场地边界（以当前房间中心为参考）
const ARENA_HALF_WIDTH := 215.0
const ROOM_LENGTH := 760.0

# 战士基础属性
const BASE_MAX_HP := 1200.0
const BASE_ATK := 58.0
const BASE_MOVE_SPEED := 195.0
const BASE_CRIT_CHANCE := 0.14
const BASE_CRIT_MULT := 1.85
const BASE_ATTACK_INTERVAL := 0.56
const MELEE_RANGE := 64.0

# 怒气与战意
const MAX_RAGE := 100.0
const RAGE_OVERLOAD_THRESHOLD := 80.0
const RAGE_DECAY_DELAY := 3.0
const RAGE_DECAY_PER_SEC := 5.0
const RAGE_CRIT_PER_10 := 0.015

const MAX_FURY := 100.0
const AVATAR_DURATION := 8.0
const AVATAR_SCALE := 1.3
const AVATAR_HASTE_MULT := 1.4
const AVATAR_CDR_MULT := 1.5

# 技能基线参数（严格对应 docs/combat-design.md）
const CHARGE_CD := 7.0
const CHARGE_RAGE_GAIN := 25.0
const CHARGE_INTERRUPT_BONUS_RAGE := 25.0
const CHARGE_DMG_MULT := 1.4
const CHARGE_RANGE := 380.0
const CHARGE_SPEED := 980.0
const CHARGE_ROOT_TIME := 1.0
const CHARGE_INTERRUPT_STUN := 2.0
const CHARGE_SUNDER_TIME := 4.0
const CHARGE_SUNDER_BONUS := 0.25

const BLADESTORM_CD := 10.0
const BLADESTORM_RAGE_COST := 30.0
const BLADESTORM_DURATION := 2.5
const BLADESTORM_TICK := 0.25
const BLADESTORM_DMG_MULT := 0.65
const BLADESTORM_RADIUS := 108.0
const BLADESTORM_OVERLOAD_RADIUS_MULT := 1.25
const BLADESTORM_CRIT_LEAP_CDR := 0.3

const LEAP_CD := 12.0
const LEAP_RAGE_GAIN := 15.0
const LEAP_DMG_MULT := 2.2
const LEAP_RADIUS := 112.0
const LEAP_MAX_RANGE := 320.0
const LEAP_AIR_TIME := 0.42
const LEAP_SLOWMO_DURATION := 0.35
const LEAP_SLOWMO_SCALE := 0.24

const REFLECT_CD := 9.0
const REFLECT_DURATION := 1.5
const REFLECT_PERFECT_WINDOW := 0.5
const REFLECT_DMG_REDUCTION := 0.5
const REFLECT_PERFECT_RAGE := 30.0
const REFLECT_PERFECT_MULT := 3.0

const EXECUTE_RAGE_COST := 20.0
const EXECUTE_DMG_MULT := 4.0
const EXECUTE_BASE_THRESHOLD := 0.20
const EXECUTE_CHAIN_WINDOW := 1.5
const EXECUTE_RANGE := 340.0

const VICTORY_RUSH_HEAL_PCT := 0.10
const VICTORY_RUSH_ICD := 3.0
const INPUT_BUFFER_WINDOW := 0.18

# ======================== v0.3 三系战士专精 ========================

const SPECS := [
	{
		"id": "arms",
		"name": "武器战",
		"weapon_tag": "双手巨剑",
		"color": Color(0.98, 0.72, 0.22),
		"summary": "攻击 +15% · 重劈与斩杀 +25% · 巨型大风车 (+15% 范围)",
	},
	{
		"id": "fury",
		"name": "狂暴战",
		"weapon_tag": "泰坦双持",
		"color": Color(0.96, 0.34, 0.22),
		"summary": "攻速 +45% · 普攻 9% 吸血 · 怒气获取 +20% · 残血狂暴加速",
	},
	{
		"id": "prot",
		"name": "防战",
		"weapon_tag": "泰坦剑盾",
		"color": Color(0.36, 0.78, 1.0),
		"summary": "生命 +25% · 常驻 18% 格挡减伤 · 盾反 CD 5.5s · 冲锋震荡聚怪",
	},
]

# ======================== v0.3 6 件传奇特效装备（极简 2 格：武器 + 饰品） ========================

const LEGENDARIES := [
	# 武器槽（3 件）
	{
		"id": "thunderfury",
		"slot": "weapon",
		"name": "逐风者的祝福之剑",
		"short_name": "风剑",
		"color": Color(0.38, 0.88, 1.0),
		"starter": true,
		"desc": "普攻与大风车有 35% 概率触发【连锁闪电】，弹射 3 名敌人造成 95% 电击伤害并减速。",
	},
	{
		"id": "shadowmourne",
		"slot": "weapon",
		"name": "影之哀伤",
		"short_name": "橙斧",
		"color": Color(0.78, 0.36, 1.0),
		"starter": false,
		"desc": "每次暴击或击杀叠 1 层灵魂碎片，满 10 层自动引爆【暗影风暴】(280% 范围伤害 + 回 12% 血)。",
	},
	{
		"id": "earthshaker",
		"slot": "weapon",
		"name": "裂地者战锤",
		"short_name": "裂地锤",
		"color": Color(1.0, 0.52, 0.18),
		"starter": false,
		"desc": "【大跳】落地与【致死重劈】额外劈出前方熔岩裂隙，持续灼烧并眩晕路径敌人 0.8 秒。",
	},
	# 饰品槽（3 件）
	{
		"id": "bulwark_azzinoth",
		"slot": "trinket",
		"name": "埃辛诺斯壁垒徽记",
		"short_name": "蛋盾徽记",
		"color": Color(0.35, 0.94, 0.62),
		"starter": true,
		"desc": "【盾反】成功立刻回复 14% 最大生命，并将附近敌人拉近嘲讽且附加破甲。",
	},
	{
		"id": "deathbringers_will",
		"slot": "trinket",
		"name": "死神的意志",
		"short_name": "意志饰品",
		"color": Color(1.0, 0.78, 0.24),
		"starter": false,
		"desc": "战意获取 +30%；【天神下凡】持续时间 +3 秒，且期间每秒向周围发射一道剑气斩。",
	},
	{
		"id": "grim_toll",
		"slot": "trinket",
		"name": "死亡之钟",
		"short_name": "死亡之钟",
		"color": Color(1.0, 0.28, 0.38),
		"starter": false,
		"desc": "暴击率 +12%；每次【斩杀】击杀敌人时，所有技能剩余冷却立刻缩短 2.0 秒。",
	},
]

# 三大流派配色
const ARCHETYPE_META := {
	"whirlwind": {
		"label": "旋风割草流",
		"color": Color(0.98, 0.72, 0.22),
	},
	"slam": {
		"label": "裂地轰炸流",
		"color": Color(0.95, 0.38, 0.22),
	},
	"execute": {
		"label": "处决弹反流",
		"color": Color(0.88, 0.22, 0.36),
	},
}

# 首批 15 个局内肉鸽“心能”词条
const ANIMA_POWERS := [
	# 流派 A：旋风割草流
	{
		"id": "flying_axes",
		"name": "飞斧风暴",
		"archetype": "whirlwind",
		"desc": "大风车每 0.5 秒向随机敌人甩出 2 把穿透飞斧。",
	},
	{
		"id": "vortex_pull",
		"name": "引力漩涡",
		"archetype": "whirlwind",
		"desc": "大风车期间持续将外围小怪向自身拉扯聚拢。",
	},
	{
		"id": "endless_spin",
		"name": "无尽狂转",
		"archetype": "whirlwind",
		"desc": "大风车每击杀 1 名敌人，持续时间 +0.4 秒（上限 +2.4 秒）。",
	},
	{
		"id": "flame_blades",
		"name": "烈焰刀锋",
		"archetype": "whirlwind",
		"desc": "大风车过载释放时在脚下留下灼烧火环，持续 3 秒。",
	},
	{
		"id": "finale_blast",
		"name": "终结震爆",
		"archetype": "whirlwind",
		"desc": "大风车结束瞬间自动释放一次大范围顺劈冲击波。",
	},
	# 流派 B：裂地轰炸流
	{
		"id": "unstoppable",
		"name": "势不可挡",
		"archetype": "slam",
		"desc": "大跳落地命中 3 名以上敌人时，立刻重置【冲锋】冷却。",
	},
	{
		"id": "searing_path",
		"name": "灼热路径",
		"archetype": "slam",
		"desc": "冲锋经过的地面点燃熔岩线；大跳砸中会引爆全路径。",
	},
	{
		"id": "triple_quake",
		"name": "三连余震",
		"archetype": "slam",
		"desc": "大跳落地后每 0.6 秒额外触发 2 次范围递增的地震波。",
	},
	{
		"id": "titan_landing",
		"name": "泰坦落地",
		"archetype": "slam",
		"desc": "大跳落地获得相当于最大生命值 20% 的护盾，持续 4 秒。",
	},
	{
		"id": "meteor_drop",
		"name": "陨石天降",
		"archetype": "slam",
		"desc": "大跳起跳与落点距离越远伤害越高，最高 +120% 且必定暴击。",
	},
	# 流派 C：处决弹反流
	{
		"id": "reaper_threshold",
		"name": "死神降临",
		"archetype": "execute",
		"desc": "【斩杀】触发血线从 20% 提高至 35%。",
	},
	{
		"id": "bloodlust_chain",
		"name": "嗜血连斩",
		"archetype": "execute",
		"desc": "连环斩杀每连续击杀 1 次，下次斩杀伤害 +30%（最多 5 层）。",
	},
	{
		"id": "turn_the_tables",
		"name": "反客为主",
		"archetype": "execute",
		"desc": "精准【盾反】成功后的 3 秒内，下次【斩杀】无视血线直接释放。",
	},
	{
		"id": "intimidating_shout",
		"name": "破胆怒吼",
		"archetype": "execute",
		"desc": "【冲锋】成功打断读条时，向周围发射冲击波恐惧小怪 2 秒。",
	},
	{
		"id": "revenge_bash",
		"name": "复仇反击",
		"archetype": "execute",
		"desc": "【盾反】持续期间每次受近战攻击，自动回敬一次扇形盾猛。",
	},
]

# 玩家局外已解锁传奇库存（开局默认解锁风剑 + 蛋盾徽记，方便即刻体验；其余 4 件打 Boss 掉落解锁）
var unlocked_legendaries: Array[String] = ["thunderfury", "bulwark_azzinoth"]
var selected_spec_id: String = "arms"
var equipped_weapon_id: String = "thunderfury"
var equipped_trinket_id: String = "bulwark_azzinoth"

func unlock_random_locked_legendary() -> Dictionary:
	var locked: Array[Dictionary] = []
	for item in LEGENDARIES:
		if not unlocked_legendaries.has(item["id"]):
			locked.append(item)
	if locked.is_empty():
		return {}
	locked.shuffle()
	var drop: Dictionary = locked[0]
	unlocked_legendaries.append(drop["id"])
	return drop

static func get_spec_by_id(spec_id: String) -> Dictionary:
	for s in SPECS:
		if s["id"] == spec_id:
			return s
	return SPECS[0]

static func get_legendary_by_id(leg_id: String) -> Dictionary:
	for item in LEGENDARIES:
		if item["id"] == leg_id:
			return item
	return {}

static func get_legendaries_by_slot(slot_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in LEGENDARIES:
		if item["slot"] == slot_name:
			out.append(item)
	return out

static func get_affix_for_key(key_level: int) -> Dictionary:
	if key_level <= 1:
		return {
			"id": "none",
			"name": "常规",
			"desc": "标准大秘境强度，熟悉战士循环。",
			"color": Color(0.75, 0.80, 0.88),
		}
	var cycle := (key_level - 2) % 3
	match cycle:
		0:
			return {
				"id": "teeming",
				"name": "繁盛",
				"desc": "杂兵数量 +50%，大风车与连环斩杀狂欢！",
				"color": Color(0.98, 0.76, 0.26),
			}
		1:
			return {
				"id": "sanguine",
				"name": "血池",
				"desc": "非 Boss 敌人死亡留下腐蚀血池，考验大跳带位。",
				"color": Color(0.88, 0.22, 0.30),
			}
		_:
			return {
				"id": "tyrannical",
				"name": "残暴",
				"desc": "Boss 生命 +30%、伤害 +20%，考验精准打断与盾反。",
				"color": Color(0.78, 0.38, 0.96),
			}

static func pick_random_anima(owned_ids: Array[String], count: int = 3) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for item in ANIMA_POWERS:
		if not owned_ids.has(item["id"]):
			pool.append(item)
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		result.append(pool[i])
	return result

static func get_anima_by_id(anima_id: String) -> Dictionary:
	for item in ANIMA_POWERS:
		if item["id"] == anima_id:
			return item
	return {}
