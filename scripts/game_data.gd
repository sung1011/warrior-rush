extends Node

## Warrior Rush 全局数值配置：三系专精、6 件传奇、12 节点战士天赋树、15 心能、5 大秘境词缀与局外持久化存档

const SAVE_PATH := "user://warrior_rush_save_v1.json"

const VIEWPORT_WIDTH := 540.0
const VIEWPORT_HEIGHT := 960.0

const ARENA_HALF_WIDTH := 215.0
const ROOM_LENGTH := 760.0

# 战士基础属性
const BASE_MAX_HP := 1200.0
const BASE_ATK := 58.0
const BASE_MOVE_SPEED := 178.0
const BASE_CRIT_CHANCE := 0.14
const BASE_CRIT_MULT := 1.85
const BASE_ATTACK_INTERVAL := 0.62
const MELEE_RANGE := 64.0

# 统一单能量条：怒气（0~100；≥80 过载大风车；满 100 自动变身天神下凡）
const MAX_RAGE := 100.0
const RAGE_START_BASE := 25.0
const RAGE_OVERLOAD_THRESHOLD := 80.0
const RAGE_DECAY_DELAY := 4.0
const RAGE_DECAY_PER_SEC := 3.5
const RAGE_CRIT_PER_10 := 0.015

const AVATAR_DURATION := 8.0
const AVATAR_SCALE := 1.3
const AVATAR_HASTE_MULT := 1.4
const AVATAR_CDR_MULT := 1.5

# 技能基线参数
const CHARGE_CD := 7.0
const CHARGE_RAGE_GAIN := 12.0
const CHARGE_INTERRUPT_BONUS_RAGE := 18.0
const CHARGE_DMG_MULT := 1.4
const CHARGE_RANGE := 380.0
const CHARGE_SPEED := 980.0
const CHARGE_ROOT_TIME := 1.0
const CHARGE_INTERRUPT_STUN := 2.0
const CHARGE_SUNDER_TIME := 4.0
const CHARGE_SUNDER_BONUS := 0.25

const BLADESTORM_CD := 10.0
const BLADESTORM_DURATION := 2.5
const BLADESTORM_TICK := 0.25
const BLADESTORM_DMG_MULT := 0.65
const BLADESTORM_RADIUS := 108.0
const BLADESTORM_OVERLOAD_RADIUS_MULT := 1.25
const BLADESTORM_CRIT_LEAP_CDR := 0.3

const LEAP_CD := 12.0
const LEAP_RAGE_GAIN := 10.0
const LEAP_DMG_MULT := 2.2
const LEAP_RADIUS := 112.0
const LEAP_MAX_RANGE := 320.0
const LEAP_AIR_TIME := 0.42
const LEAP_SLOWMO_DURATION := 0.85
const LEAP_SLOWMO_SCALE := 0.24

const REFLECT_CD := 9.0
const REFLECT_DURATION := 1.5
const REFLECT_PERFECT_WINDOW := 0.5
const REFLECT_DMG_REDUCTION := 0.5
const REFLECT_PERFECT_RAGE := 20.0
const REFLECT_PERFECT_MULT := 3.0

const EXECUTE_RAGE_GAIN := 10.0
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

# ======================== v0.3 6 件同阶传奇橙装（统一传奇橙金品质色 + 流派定位标签） ========================

const LEGENDARY_QUALITY_COLOR := Color(1.0, 0.58, 0.14)
const BASE_LEGENDARY_ILVL := 200
const MAX_LEGENDARY_STARS := 5
const STAR_SHARD_COSTS := [0, 1, 2, 3, 4]
const STAR_VALOR_COSTS := [0, 40, 70, 110, 160]

const LEGENDARIES := [
	{
		"id": "thunderfury",
		"slot": "weapon",
		"name": "逐风者的祝福之剑",
		"short_name": "风剑",
		"build_tag": "群攻减速",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": true,
		"desc": "普攻与大风车有 28% 概率触发【连锁闪电】，弹射 3 名敌人造成 75% 电击伤害并减速。",
		"star3_desc": "3★ 闪电弹射增至 5 目标且必定暴击",
		"star5_desc": "5★ 伤害提至 110% 并附加 3s 破甲感电",
	},
	{
		"id": "shadowmourne",
		"slot": "weapon",
		"name": "影之哀伤",
		"short_name": "橙斧",
		"build_tag": "爆发回血",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "每次暴击或击杀叠 1 层灵魂碎片，满 10 层自动引爆【暗影风暴】(280% 范围伤害 + 回 12% 血)。",
		"star3_desc": "3★ 仅需 8 层灵魂即可引爆暗影风暴",
		"star5_desc": "5★ 风暴伤提至 360% · 回血 18% · 眩晕 1.2s",
	},
	{
		"id": "earthshaker",
		"slot": "weapon",
		"name": "裂地者战锤",
		"short_name": "裂地锤",
		"build_tag": "眩晕灼烧",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "【大跳】落地与【致死重劈】额外劈出前方熔岩裂隙，持续灼烧并眩晕路径敌人 0.8 秒。",
		"star3_desc": "3★ 熔岩裂隙直接破除铁盾正面格挡并破甲",
		"star5_desc": "5★ 裂隙眩晕延至 1.4s · 大跳可二次引爆",
	},
	{
		"id": "bulwark_azzinoth",
		"slot": "trinket",
		"name": "埃辛诺斯壁垒徽记",
		"short_name": "蛋盾徽记",
		"build_tag": "盾反回血",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": true,
		"desc": "【盾反】成功立刻回复 14% 最大生命，并将附近敌人拉近嘲讽且附加破甲。",
		"star3_desc": "3★ 盾反成功立刻缩减【盾反】CD 2.0 秒",
		"star5_desc": "5★ 回血提至 20% 并获 15% 最大生命护盾",
	},
	{
		"id": "deathbringers_will",
		"slot": "trinket",
		"name": "死神的意志",
		"short_name": "意志饰品",
		"build_tag": "天神爆发",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "怒气获取 +30%；【天神下凡】持续时间 +3 秒，且期间每秒向周围发射一道剑气斩。",
		"star3_desc": "3★ 天神期间每 0.75s 发射双发剑气斩",
		"star5_desc": "5★ 剑气斩必暴且天神期间暴击再 +10%",
	},
	{
		"id": "grim_toll",
		"slot": "trinket",
		"name": "死亡之钟",
		"short_name": "死亡之钟",
		"build_tag": "暴击斩杀",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "暴击率 +12%；每次【斩杀】击杀敌人时，所有技能剩余冷却立刻缩短 2.0 秒。",
		"star3_desc": "3★ 暴击 +16% · 斩杀击杀全 CD 缩减 3.0 秒",
		"star5_desc": "5★ 斩杀血线 +5% · 暴击伤害倍率 +15%",
	},
]

# ======================== v0.4 经典缩略版 12 节点战士天赋树 ========================

const TALENT_TREES := {
	"arms": {"label": "武器系", "color": Color(0.98, 0.72, 0.22)},
	"fury": {"label": "狂暴系", "color": Color(0.96, 0.36, 0.22)},
	"prot": {"label": "防护系", "color": Color(0.36, 0.80, 1.0)},
}

const TALENTS := [
	# 武器系（左列：Tier 1 -> Tier 4 终极基石）
	{
		"id": "war_ready",
		"tree": "arms",
		"tier": 1,
		"name": "怒意初燃",
		"max_rank": 2,
		"costs": [20, 35],
		"desc": "开局自带 +25 / +50 初始怒气，更快进入过载与天神下凡。",
	},
	{
		"id": "mortal_mastery",
		"tree": "arms",
		"tier": 2,
		"name": "致死专精",
		"max_rank": 2,
		"costs": [30, 50],
		"desc": "基础攻击力 +10% / +20%，流血伤害额外强化。",
	},
	{
		"id": "sudden_death",
		"tree": "arms",
		"tier": 3,
		"name": "猝死",
		"max_rank": 2,
		"costs": [35, 55],
		"desc": "普攻命中时 8% / 16% 概率立刻解锁一次无视血线的【斩杀】。",
	},
	{
		"id": "double_time",
		"tree": "arms",
		"tier": 4,
		"is_capstone": true,
		"name": "再度冲锋",
		"max_rank": 1,
		"costs": [45],
		"desc": "【冲锋】获得 2 层充能，连续打断与跨图赶路神器！",
	},
	# 狂暴系（中列：Tier 1 -> Tier 4 终极基石）
	{
		"id": "enraged_regen",
		"tree": "fury",
		"tier": 1,
		"name": "狂怒回复",
		"max_rank": 2,
		"costs": [25, 40],
		"desc": "乘胜追击回血提至 15% / 20%，触发冷却缩短 0.8s / 1.5s。",
	},
	{
		"id": "whirlwind_fury",
		"tree": "fury",
		"tier": 2,
		"name": "旋风狂怒",
		"max_rank": 2,
		"costs": [30, 50],
		"desc": "【大风车】冷却缩短 1.2s / 2.4s，旋转期间移速 +15% / +30%。",
	},
	{
		"id": "avatar_extend",
		"tree": "fury",
		"tier": 3,
		"name": "天神延绵",
		"max_rank": 2,
		"costs": [35, 55],
		"desc": "【天神下凡】持续 +1.5s / +3.0s，怒气获取 +15% / +30%。",
	},
	{
		"id": "bloodbath",
		"tree": "fury",
		"tier": 4,
		"is_capstone": true,
		"name": "浴血奋战",
		"max_rank": 1,
		"costs": [50],
		"desc": "全技能与普攻暴击伤害倍率从 185% 提高至 215%。",
	},
	# 防护系（右列：Tier 1 -> Tier 4 终极基石）
	{
		"id": "toughness",
		"tree": "prot",
		"tier": 1,
		"name": "钢铁之躯",
		"max_rank": 2,
		"costs": [20, 35],
		"desc": "最大生命值永久 +15% / +30%。",
	},
	{
		"id": "bounding_stride",
		"tree": "prot",
		"tier": 2,
		"name": "腾跃步伐",
		"max_rank": 2,
		"costs": [30, 50],
		"desc": "【大跳】冷却缩短 1.5s / 3.0s，落地获得 2 秒 +35% 移速爆发。",
	},
	{
		"id": "spell_mastery",
		"tree": "prot",
		"tier": 3,
		"name": "反射大师",
		"max_rank": 2,
		"costs": [30, 50],
		"desc": "精准盾反窗口 +0.15s / +0.30s，精准弹反额外回血 8% / 16%。",
	},
	{
		"id": "last_stand",
		"tree": "prot",
		"tier": 4,
		"is_capstone": true,
		"name": "破釜沉舟",
		"max_rank": 1,
		"costs": [60],
		"desc": "每局 1 次免死：受致命伤锁血并立刻回复 35% 生命 + 3 秒护盾 + 满怒天神下凡！",
	},
]

# ======================== v0.5 无限巅峰等级（21/21 天赋满级后解锁） ========================

const PARAGON_STATS := [
	{
		"id": "atk",
		"name": "战神之力",
		"short": "攻击",
		"color": Color(0.98, 0.56, 0.20),
		"desc": "每级基础攻击力 +4%（无上限）",
	},
	{
		"id": "hp",
		"name": "泰坦体魄",
		"short": "生命",
		"color": Color(0.32, 0.86, 0.52),
		"desc": "每级最大生命值 +5%（无上限）",
	},
	{
		"id": "crit",
		"name": "致命本能",
		"short": "暴击",
		"color": Color(0.98, 0.78, 0.24),
		"desc": "前 15 级每级暴击 +1%，此后每级暴伤 +2%",
	},
	{
		"id": "cdr",
		"name": "迅捷战意",
		"short": "急速",
		"color": Color(0.36, 0.80, 1.0),
		"desc": "前 20 级每级技能急速 +1.5%（最高 +30%），此后每级怒气 +4%",
	},
]

# ======================== v0.5 4 技能专精铭文槽（操作成就解锁） ========================

const GLYPH_SLOTS := ["charge", "bladestorm", "leap", "reflect"]

const GLYPH_SLOT_META := {
	"charge": {"label": "冲锋铭文", "skill": "冲锋", "color": Color(0.98, 0.70, 0.24)},
	"bladestorm": {"label": "风车铭文", "skill": "大风车", "color": Color(1.0, 0.46, 0.22)},
	"leap": {"label": "大跳铭文", "skill": "大跳", "color": Color(0.94, 0.58, 0.26)},
	"reflect": {"label": "盾反铭文", "skill": "盾反", "color": Color(0.38, 0.82, 1.0)},
}

const SKILL_GLYPHS := [
	{
		"id": "charge_thunder",
		"slot": "charge",
		"name": "雷霆冲撞",
		"desc": "【冲锋】落点震出 130 范围雷霆一击（100% 伤害 + 3s 减速）。",
		"stat_key": "interrupts_and_breaks",
		"target": 6,
		"cond": "累计冲锋打断或破盾 6 次",
	},
	{
		"id": "charge_momentum",
		"slot": "charge",
		"name": "势能回流",
		"desc": "【冲锋】打断读条或破除铁盾时，大风车与大跳冷却立刻 -2.0s。",
		"stat_key": "tactical_counters",
		"target": 15,
		"cond": "累计战术反制（打断/破盾/拆弹）15 次",
	},
	{
		"id": "bs_bloodspin",
		"slot": "bladestorm",
		"name": "嗜血旋风",
		"desc": "【大风车】移速 +15%，每次旋转命中回复 1.2% 最大生命。",
		"stat_key": "overloaded_spins",
		"target": 8,
		"cond": "累计释放过载大风车（≥80怒）8 次",
	},
	{
		"id": "bs_sunder",
		"slot": "bladestorm",
		"name": "碎甲风暴",
		"desc": "【大风车】无视铁盾正面格挡，暴击附加 3s 破甲易伤。",
		"stat_key": "total_kills",
		"target": 120,
		"cond": "累计击杀敌人 120 名",
	},
	{
		"id": "leap_quake",
		"slot": "leap",
		"name": "震岳猛击",
		"desc": "【大跳】落点范围 +18%，落地眩晕非 Boss 敌人 1.5s。",
		"stat_key": "leap_hits",
		"target": 35,
		"cond": "累计大跳命中敌人 35 次",
	},
	{
		"id": "leap_wind",
		"slot": "leap",
		"name": "乘风破阵",
		"desc": "【大跳】落地强化下次致死重劈并解锁 3s 免费斩杀（12s 冷却）。",
		"stat_key": "total_executes",
		"target": 20,
		"cond": "累计斩杀击杀敌人 20 次",
	},
	{
		"id": "reflect_shock",
		"slot": "reflect",
		"name": "震荡反击",
		"desc": "精准【盾反】释放 155 范围冲击波（180% 伤害 + 3s 破甲）。",
		"stat_key": "perfect_reflects",
		"target": 5,
		"cond": "累计触发精准盾反 5 次",
	},
	{
		"id": "reflect_bastion",
		"slot": "reflect",
		"name": "不屈壁垒",
		"desc": "精准【盾反】冷却立刻 -2.5s，并获 12% 最大生命护盾（3s）。",
		"stat_key": "highest_key",
		"target": 4,
		"cond": "通关大秘境 M+4 层",
	},
]

# ======================== v0.5 大秘境评分段位 & 分层多词缀 ========================

const MYTHIC_RANKS := [
	{"min_score": 0, "title": "新晋勇士", "color": Color(0.72, 0.78, 0.86)},
	{"min_score": 250, "title": "钥石探索者", "color": Color(0.36, 0.86, 0.56)},
	{"min_score": 700, "title": "钥石征服者", "color": Color(0.36, 0.78, 1.0)},
	{"min_score": 1400, "title": "钥石大师", "color": Color(0.84, 0.46, 1.0)},
	{"min_score": 2400, "title": "★ 钥石英雄", "color": Color(1.0, 0.68, 0.18)},
]

const AFFIX_ORDER := ["teeming", "sanguine", "volcanic", "bolstering", "tyrannical"]

const AFFIX_DEFS := {
	"teeming": {
		"id": "teeming",
		"name": "繁盛",
		"desc": "杂兵数量 +50%，大风车与连环斩杀狂欢！",
		"color": Color(0.98, 0.76, 0.26),
	},
	"sanguine": {
		"id": "sanguine",
		"name": "血池",
		"desc": "非 Boss 敌人死亡留下腐蚀血池，考验大跳带位。",
		"color": Color(0.88, 0.22, 0.30),
	},
	"volcanic": {
		"id": "volcanic",
		"name": "火山",
		"desc": "战斗中周期性在战士脚下生成火山红圈，逼迫走位或大跳。",
		"color": Color(1.0, 0.45, 0.14),
	},
	"bolstering": {
		"id": "bolstering",
		"name": "激励",
		"desc": "非 Boss 敌人阵亡会强化周围友军伤害与体型，推荐均匀群攻收割。",
		"color": Color(0.96, 0.62, 0.20),
	},
	"tyrannical": {
		"id": "tyrannical",
		"name": "残暴",
		"desc": "Boss 生命 +30%、伤害 +20%，考验精准打断与盾反。",
		"color": Color(0.78, 0.38, 0.96),
	},
}

# ======================== v0.4 三大守关 Boss 轮换 ========================

const BOSS_VARIANTS := [
	{
		"id": "iron_lord",
		"name": "铁棘领主 · 莫格",
		"subtitle": "全能统帅 · 暗影核弹(盾反) / 黑暗愈合(打断) / 二阶荆棘反甲",
		"color": Color(0.74, 0.14, 0.22),
	},
	{
		"id": "flame_weaver",
		"name": "烈焰织法者 · 凯尔",
		"subtitle": "弹幕大法师 · 炎爆齐射(盾反) / 流星雨(大跳) / 二阶闪现五连射",
		"color": Color(0.95, 0.42, 0.12),
	},
	{
		"id": "patchwerk",
		"name": "血肉缝合怪 · 帕奇维克",
		"subtitle": "重压巨兽 · 憎恨重劈(盾反破防) / 血肉钩锁(打断) / 二阶自爆潮",
		"color": Color(0.28, 0.68, 0.28),
	},
]

const ARCHETYPE_META := {
	"whirlwind": {"label": "旋风割草流", "short_label": "旋风流", "color": Color(0.98, 0.72, 0.22)},
	"slam": {"label": "裂地轰炸流", "short_label": "裂地流", "color": Color(0.95, 0.38, 0.22)},
	"execute": {"label": "处决弹反流", "short_label": "斩杀流", "color": Color(0.88, 0.22, 0.36)},
}

const ANIMA_POWERS := [
	{"id": "flying_axes", "name": "飞斧风暴", "archetype": "whirlwind", "short": "风车连甩穿透飞斧", "desc": "大风车每 0.5 秒向随机敌人甩出 2 把穿透飞斧。"},
	{"id": "vortex_pull", "name": "引力漩涡", "archetype": "whirlwind", "short": "风车持续聚怪拉扯", "desc": "大风车期间持续将外围小怪向自身拉扯聚拢。"},
	{"id": "endless_spin", "name": "无尽狂转", "archetype": "whirlwind", "short": "风车击杀延长转时", "desc": "大风车每击杀 1 名敌人，持续时间 +0.4 秒（上限 +2.4 秒）。"},
	{"id": "flame_blades", "name": "烈焰刀锋", "archetype": "whirlwind", "short": "过载风车留灼烧环", "desc": "大风车过载释放时在脚下留下灼烧火环，持续 3 秒。"},
	{"id": "finale_blast", "name": "终结震爆", "archetype": "whirlwind", "short": "风车结束爆顺劈波", "desc": "大风车结束瞬间自动释放一次大范围顺劈冲击波。"},
	{"id": "unstoppable", "name": "势不可挡", "archetype": "slam", "short": "大跳砸3怪刷新冲锋", "desc": "大跳落地命中 3 名以上敌人时，立刻重置【冲锋】冷却。"},
	{"id": "searing_path", "name": "灼热路径", "archetype": "slam", "short": "冲锋留熔岩大跳引爆", "desc": "冲锋经过的地面点燃熔岩线；大跳砸中会引爆全路径。"},
	{"id": "triple_quake", "name": "三连余震", "archetype": "slam", "short": "大跳落地追加2次地震", "desc": "大跳落地后每 0.6 秒额外触发 2 次范围递增的地震波。"},
	{"id": "titan_landing", "name": "泰坦落地", "archetype": "slam", "short": "大跳落地获20%护盾", "desc": "大跳落地获得相当于最大生命值 20% 的护盾，持续 4 秒。"},
	{"id": "meteor_drop", "name": "陨石天降", "archetype": "slam", "short": "远距大跳必暴+120%", "desc": "大跳起跳与落点距离越远伤害越高，最高 +120% 且必定暴击。"},
	{"id": "reaper_threshold", "name": "死神降临", "archetype": "execute", "short": "斩杀血线提至35%", "desc": "【斩杀】触发血线从 20% 提高至 35%。"},
	{"id": "bloodlust_chain", "name": "嗜血连斩", "archetype": "execute", "short": "连环斩杀叠+30%伤", "desc": "连环斩杀每连续击杀 1 次，下次斩杀伤害 +30%（最多 5 层）。"},
	{"id": "turn_the_tables", "name": "反客为主", "archetype": "execute", "short": "精准盾反无视血线斩", "desc": "精准【盾反】成功后的 3 秒内，下次【斩杀】无视血线直接释放。"},
	{"id": "intimidating_shout", "name": "破胆怒吼", "archetype": "execute", "short": "冲锋打断恐惧周围怪", "desc": "【冲锋】成功打断读条时，向周围发射冲击波恐惧小怪 2 秒。"},
	{"id": "revenge_bash", "name": "复仇反击", "archetype": "execute", "short": "盾反受击自动扇形盾猛", "desc": "【盾反】持续期间每次受近战攻击，自动回敬一次扇形盾猛。"},
]

# ======================== 局外持久化状态 ========================

var unlocked_legendaries: Array[String] = ["thunderfury", "bulwark_azzinoth"]
var unseen_legendaries: Array[String] = []
var legendary_ilvl: Dictionary = {"thunderfury": BASE_LEGENDARY_ILVL, "bulwark_azzinoth": BASE_LEGENDARY_ILVL}
var legendary_stars: Dictionary = {"thunderfury": 1, "bulwark_azzinoth": 1}
var legendary_shards: Dictionary = {}
var selected_spec_id: String = "arms"
var equipped_weapon_id: String = "thunderfury"
var equipped_trinket_id: String = "bulwark_azzinoth"
var valor_points: int = 30 # 开局赠送 30 勇气点，方便立即可点第 1 个天赋体验！
var highest_key_cleared: int = 0
var current_key_level: int = 1
var max_key_unlocked: int = 1
var audio_mode: int = 0
var left_handed: bool = false
var best_times: Dictionary = {}
var talent_ranks: Dictionary = {}
var paragon_ranks: Dictionary = {}
var spec_boss_scores: Dictionary = {}
var spec_best_keys: Dictionary = {}
var career_stats: Dictionary = {}
var unlocked_glyphs: Array[String] = []
var unseen_glyphs: Array[String] = []
var equipped_glyphs: Dictionary = {}
var last_score_delta: int = 0
var last_unlocked_glyphs: Array[Dictionary] = []

func _ready() -> void:
	load_progress()

# ======================== 天赋 & 巅峰 ========================

func get_talent_rank(talent_id: String) -> int:
	return int(talent_ranks.get(talent_id, 0))

func get_spent_talent_points() -> int:
	var total := 0
	for v in talent_ranks.values():
		total += int(v)
	return total

func get_max_talent_points() -> int:
	var total := 0
	for t in TALENTS:
		total += int(t["max_rank"])
	return total

func are_all_talents_maxed() -> bool:
	return get_spent_talent_points() >= get_max_talent_points()

func get_talent_next_cost(talent_id: String) -> int:
	var t := get_talent_by_id(talent_id)
	if t.is_empty():
		return -1
	var rank := get_talent_rank(talent_id)
	var max_r: int = t["max_rank"]
	if rank >= max_r:
		return -1
	var costs: Array = t["costs"]
	return int(costs[rank])

func can_upgrade_any_talent() -> bool:
	for t in TALENTS:
		var cost := get_talent_next_cost(t["id"])
		if cost > 0 and valor_points >= cost:
			return true
	return false

func try_upgrade_talent(talent_id: String) -> bool:
	var cost := get_talent_next_cost(talent_id)
	if cost <= 0 or valor_points < cost:
		return false
	valor_points -= cost
	talent_ranks[talent_id] = get_talent_rank(talent_id) + 1
	save_progress()
	return true

func refund_all_talents() -> int:
	var refunded := 0
	for t in TALENTS:
		var tid: String = t["id"]
		var rank := get_talent_rank(tid)
		var costs: Array = t["costs"]
		for r in range(rank):
			if r < costs.size():
				refunded += int(costs[r])
	talent_ranks.clear()
	valor_points += refunded
	save_progress()
	return refunded

func get_paragon_rank(stat_id: String) -> int:
	return int(paragon_ranks.get(stat_id, 0))

func get_paragon_total_level() -> int:
	var total := 0
	for s in PARAGON_STATS:
		total += get_paragon_rank(str(s["id"]))
	return total

func get_paragon_next_cost() -> int:
	return 40 + get_paragon_total_level() * 12

func can_upgrade_paragon() -> bool:
	return are_all_talents_maxed() and valor_points >= get_paragon_next_cost()

func try_upgrade_paragon(stat_id: String) -> bool:
	if not are_all_talents_maxed():
		return false
	var valid := false
	for s in PARAGON_STATS:
		if str(s["id"]) == stat_id:
			valid = true
			break
	if not valid:
		return false
	var cost := get_paragon_next_cost()
	if valor_points < cost:
		return false
	valor_points -= cost
	paragon_ranks[stat_id] = get_paragon_rank(stat_id) + 1
	save_progress()
	return true

func refund_all_paragon() -> int:
	var total := get_paragon_total_level()
	if total <= 0:
		return 0
	var refunded := 0
	for i in range(total):
		refunded += 40 + i * 12
	paragon_ranks.clear()
	valor_points += refunded
	save_progress()
	return refunded

func get_paragon_atk_mult() -> float:
	return 1.0 + float(get_paragon_rank("atk")) * 0.04

func get_paragon_hp_mult() -> float:
	return 1.0 + float(get_paragon_rank("hp")) * 0.05

func get_paragon_crit_bonus() -> float:
	return float(mini(get_paragon_rank("crit"), 15)) * 0.01

func get_paragon_crit_mult_bonus() -> float:
	return float(maxi(0, get_paragon_rank("crit") - 15)) * 0.02

func get_paragon_cdr_mult() -> float:
	return 1.0 + float(mini(get_paragon_rank("cdr"), 20)) * 0.015

func get_paragon_rage_bonus() -> float:
	return float(maxi(0, get_paragon_rank("cdr") - 20)) * 0.04

# ======================== 传奇升星 / 装等 / 碎片 ========================

func get_legendary_stars(leg_id: String) -> int:
	if not unlocked_legendaries.has(leg_id):
		return 0
	return clampi(int(legendary_stars.get(leg_id, 1)), 1, MAX_LEGENDARY_STARS)

func get_legendary_ilvl(leg_id: String) -> int:
	if not unlocked_legendaries.has(leg_id):
		return BASE_LEGENDARY_ILVL
	return maxi(BASE_LEGENDARY_ILVL, int(legendary_ilvl.get(leg_id, BASE_LEGENDARY_ILVL)))

func get_legendary_shards(leg_id: String) -> int:
	return maxi(0, int(legendary_shards.get(leg_id, 0)))

func get_legendary_star_req(leg_id: String) -> Dictionary:
	var stars := get_legendary_stars(leg_id)
	if stars <= 0 or stars >= MAX_LEGENDARY_STARS:
		return {"shards": 0, "valor": 0, "maxed": stars >= MAX_LEGENDARY_STARS}
	return {
		"shards": int(STAR_SHARD_COSTS[stars]),
		"valor": int(STAR_VALOR_COSTS[stars]),
		"maxed": false,
	}

func can_star_up_legendary(leg_id: String) -> bool:
	var stars := get_legendary_stars(leg_id)
	if stars <= 0 or stars >= MAX_LEGENDARY_STARS:
		return false
	var req := get_legendary_star_req(leg_id)
	return get_legendary_shards(leg_id) >= int(req["shards"]) and valor_points >= int(req["valor"])

func can_star_up_any_legendary() -> bool:
	for leg_id in unlocked_legendaries:
		if can_star_up_legendary(leg_id):
			return true
	return false

func try_star_up_legendary(leg_id: String) -> bool:
	if not can_star_up_legendary(leg_id):
		return false
	var req := get_legendary_star_req(leg_id)
	var cur_stars := get_legendary_stars(leg_id)
	legendary_shards[leg_id] = get_legendary_shards(leg_id) - int(req["shards"])
	valor_points -= int(req["valor"])
	legendary_stars[leg_id] = cur_stars + 1
	save_progress()
	return true

func get_legendary_stat_mult(leg_id: String) -> float:
	if not unlocked_legendaries.has(leg_id):
		return 1.0
	var ilvl := get_legendary_ilvl(leg_id)
	var stars := get_legendary_stars(leg_id)
	var ilvl_mult := 1.0 + maxf(0.0, float(ilvl - BASE_LEGENDARY_ILVL)) * 0.0045
	var star_mult := 1.0 + float(maxi(0, stars - 1)) * 0.07
	return ilvl_mult * star_mult

static func compute_drop_ilvl(key_lv: int, upgrade: int) -> int:
	return BASE_LEGENDARY_ILVL + maxi(1, key_lv) * 8 + maxi(0, upgrade - 1) * 2

func roll_boss_legendary_drop(key_lv: int, upgrade: int) -> Dictionary:
	var drop_ilvl := compute_drop_ilvl(key_lv, upgrade)
	var locked: Array[Dictionary] = []
	for item in LEGENDARIES:
		if not unlocked_legendaries.has(str(item["id"])):
			locked.append(item)
	if not locked.is_empty():
		locked.shuffle()
		var drop: Dictionary = locked[0]
		var drop_id: String = str(drop["id"])
		unlocked_legendaries.append(drop_id)
		legendary_ilvl[drop_id] = drop_ilvl
		legendary_stars[drop_id] = 1
		if not unseen_legendaries.has(drop_id):
			unseen_legendaries.append(drop_id)
		save_progress()
		return {
			"item": drop,
			"is_new": true,
			"ilvl": drop_ilvl,
			"old_ilvl": 0,
			"ilvl_up": true,
			"shards_gained": 0,
			"total_shards": 0,
			"stars": 1,
			"converted_valor": 0,
		}
	# 全传奇已解锁：掉落同件或未满星传奇的更高装等 + 升星碎片
	var equipped_candidates: Array[Dictionary] = []
	var unmaxed: Array[Dictionary] = []
	for item in LEGENDARIES:
		var lid := str(item["id"])
		if get_legendary_stars(lid) < MAX_LEGENDARY_STARS:
			unmaxed.append(item)
			if lid == equipped_weapon_id or lid == equipped_trinket_id:
				equipped_candidates.append(item)
	var chosen: Dictionary
	if not equipped_candidates.is_empty() and randf() < 0.60:
		chosen = equipped_candidates[randi() % equipped_candidates.size()]
	elif not unmaxed.is_empty():
		chosen = unmaxed[randi() % unmaxed.size()]
	else:
		chosen = LEGENDARIES[randi() % LEGENDARIES.size()]
	var cid := str(chosen["id"])
	var old_ilvl := get_legendary_ilvl(cid)
	var ilvl_up := drop_ilvl > old_ilvl
	if ilvl_up:
		legendary_ilvl[cid] = drop_ilvl
	var cur_stars := get_legendary_stars(cid)
	var shards_gained := (2 if upgrade >= 2 else 1) + (1 if key_lv >= 10 else 0)
	var converted_valor := 0
	if cur_stars >= MAX_LEGENDARY_STARS:
		converted_valor = shards_gained * 25
		valor_points += converted_valor
		shards_gained = 0
	else:
		legendary_shards[cid] = get_legendary_shards(cid) + shards_gained
	save_progress()
	return {
		"item": chosen,
		"is_new": false,
		"ilvl": maxi(old_ilvl, drop_ilvl),
		"old_ilvl": old_ilvl,
		"ilvl_up": ilvl_up,
		"shards_gained": shards_gained,
		"total_shards": get_legendary_shards(cid),
		"stars": cur_stars,
		"converted_valor": converted_valor,
	}

# ======================== 技能铭文 & 操作成就 ========================

static func get_glyph_by_id(glyph_id: String) -> Dictionary:
	for g in SKILL_GLYPHS:
		if str(g["id"]) == glyph_id:
			return g
	return {}

static func get_glyphs_by_slot(slot_name: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g in SKILL_GLYPHS:
		if str(g["slot"]) == slot_name:
			out.append(g)
	return out

func get_career_stat(stat_key: String) -> int:
	if stat_key == "highest_key":
		return highest_key_cleared
	return int(career_stats.get(stat_key, 0))

func get_glyph_progress(glyph_id: String) -> Dictionary:
	var g := get_glyph_by_id(glyph_id)
	if g.is_empty():
		return {"current": 0, "target": 1, "unlocked": false}
	var target := int(g["target"])
	var cur := mini(target, get_career_stat(str(g["stat_key"])))
	var unlocked := is_glyph_unlocked(glyph_id)
	if unlocked:
		cur = target
	return {"current": cur, "target": target, "unlocked": unlocked}

func is_glyph_unlocked(glyph_id: String) -> bool:
	return unlocked_glyphs.has(glyph_id)

func has_unseen_glyph() -> bool:
	return not unseen_glyphs.is_empty()

func mark_glyph_seen(glyph_id: String = "") -> void:
	if unseen_glyphs.is_empty():
		return
	if glyph_id == "":
		unseen_glyphs.clear()
	else:
		unseen_glyphs.erase(glyph_id)
	save_progress()

func get_equipped_glyph(slot_name: String) -> String:
	var gid := str(equipped_glyphs.get(slot_name, ""))
	if gid != "" and unlocked_glyphs.has(gid):
		return gid
	return ""

func equip_glyph(slot_name: String, glyph_id: String) -> bool:
	if glyph_id == "":
		equipped_glyphs.erase(slot_name)
		save_progress()
		return true
	if not unlocked_glyphs.has(glyph_id):
		return false
	var g := get_glyph_by_id(glyph_id)
	if g.is_empty() or str(g["slot"]) != slot_name:
		return false
	equipped_glyphs[slot_name] = glyph_id
	unseen_glyphs.erase(glyph_id)
	save_progress()
	return true

func has_glyph(glyph_id: String) -> bool:
	var g := get_glyph_by_id(glyph_id)
	if g.is_empty():
		return false
	return get_equipped_glyph(str(g["slot"])) == glyph_id

func _check_glyph_unlocks() -> Array[Dictionary]:
	var newly_unlocked: Array[Dictionary] = []
	for g in SKILL_GLYPHS:
		var gid := str(g["id"])
		if unlocked_glyphs.has(gid):
			continue
		if get_career_stat(str(g["stat_key"])) >= int(g["target"]):
			unlocked_glyphs.append(gid)
			if not unseen_glyphs.has(gid):
				unseen_glyphs.append(gid)
			var slot := str(g["slot"])
			if get_equipped_glyph(slot) == "":
				equipped_glyphs[slot] = gid
			newly_unlocked.append(g)
	return newly_unlocked

func add_career_stat(stat_key: String, delta: int = 1) -> Array[Dictionary]:
	if delta <= 0:
		return []
	if stat_key != "highest_key":
		career_stats[stat_key] = int(career_stats.get(stat_key, 0)) + delta
	var unlocked := _check_glyph_unlocks()
	if not unlocked.is_empty():
		save_progress()
	return unlocked

# ======================== 大秘境评分 & 钥石 ========================

static func compute_run_score(key_lv: int, upgrade: int) -> int:
	return maxi(1, key_lv) * 25 + maxi(0, upgrade) * 15

func get_spec_best_key(spec_id: String) -> int:
	return int(spec_best_keys.get(spec_id, 0))

func get_spec_boss_score(spec_id: String, boss_id: String) -> int:
	return int(spec_boss_scores.get("%s:%s" % [spec_id, boss_id], 0))

func get_mythic_rating() -> int:
	var total := 0
	for v in spec_boss_scores.values():
		total += int(v)
	return total

func get_mythic_rank_info() -> Dictionary:
	var score := get_mythic_rating()
	var current_idx := 0
	for i in range(MYTHIC_RANKS.size()):
		if score >= int(MYTHIC_RANKS[i]["min_score"]):
			current_idx = i
	var cur: Dictionary = MYTHIC_RANKS[current_idx]
	var next_score := -1
	var next_title := ""
	if current_idx + 1 < MYTHIC_RANKS.size():
		next_score = int(MYTHIC_RANKS[current_idx + 1]["min_score"])
		next_title = str(MYTHIC_RANKS[current_idx + 1]["title"])
	return {
		"score": score,
		"title": str(cur["title"]),
		"color": cur["color"],
		"next_score": next_score,
		"next_title": next_title,
	}

func set_selected_key_level(lv: int) -> int:
	max_key_unlocked = maxi(1, maxi(max_key_unlocked, current_key_level))
	current_key_level = clampi(lv, 1, max_key_unlocked)
	save_progress()
	return current_key_level

func has_unseen_legendary() -> bool:
	return not unseen_legendaries.is_empty()

func mark_legendary_seen(lid: String = "") -> void:
	if unseen_legendaries.is_empty():
		return
	if lid == "":
		unseen_legendaries.clear()
	else:
		unseen_legendaries.erase(lid)
	save_progress()

func record_run_result(victory: bool, key_lv: int, upgrade: int, room_reached: int, elapsed: float, boss_id: String = "") -> int:
	var earned := 0
	last_score_delta = 0
	if victory:
		earned = 25 + key_lv * 18 + upgrade * 12
		highest_key_cleared = maxi(highest_key_cleared, key_lv)
		max_key_unlocked = maxi(max_key_unlocked, key_lv + upgrade)
		current_key_level = maxi(current_key_level, key_lv + upgrade)
		var k := str(key_lv)
		if not best_times.has(k) or elapsed < float(best_times[k]):
			best_times[k] = elapsed
		spec_best_keys[selected_spec_id] = maxi(get_spec_best_key(selected_spec_id), key_lv)
		var bid := boss_id if boss_id != "" else str(get_boss_variant_for_key(key_lv)["id"])
		var score_key := "%s:%s" % [selected_spec_id, bid]
		var old_score := int(spec_boss_scores.get(score_key, 0))
		var new_score := compute_run_score(key_lv, upgrade)
		if new_score > old_score:
			spec_boss_scores[score_key] = new_score
			last_score_delta = new_score - old_score
	else:
		earned = maxi(8, room_reached * 10 + key_lv * 4)
	valor_points += earned
	last_unlocked_glyphs = _check_glyph_unlocks()
	save_progress()
	return earned

func unlock_random_locked_legendary() -> Dictionary:
	var drop := roll_boss_legendary_drop(current_key_level, 1)
	if bool(drop.get("is_new", false)):
		return drop["item"]
	return {}

func save_progress() -> void:
	var payload := {
		"unlocked_legendaries": unlocked_legendaries,
		"unseen_legendaries": unseen_legendaries,
		"legendary_ilvl": legendary_ilvl,
		"legendary_stars": legendary_stars,
		"legendary_shards": legendary_shards,
		"selected_spec_id": selected_spec_id,
		"equipped_weapon_id": equipped_weapon_id,
		"equipped_trinket_id": equipped_trinket_id,
		"valor_points": valor_points,
		"highest_key_cleared": highest_key_cleared,
		"current_key_level": current_key_level,
		"max_key_unlocked": max_key_unlocked,
		"audio_mode": audio_mode,
		"left_handed": left_handed,
		"best_times": best_times,
		"talent_ranks": talent_ranks,
		"paragon_ranks": paragon_ranks,
		"spec_boss_scores": spec_boss_scores,
		"spec_best_keys": spec_best_keys,
		"career_stats": career_stats,
		"unlocked_glyphs": unlocked_glyphs,
		"unseen_glyphs": unseen_glyphs,
		"equipped_glyphs": equipped_glyphs,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	if data.has("unlocked_legendaries") and data["unlocked_legendaries"] is Array:
		unlocked_legendaries.clear()
		for id_val in data["unlocked_legendaries"]:
			unlocked_legendaries.append(str(id_val))
		for starter in ["thunderfury", "bulwark_azzinoth"]:
			if not unlocked_legendaries.has(starter):
				unlocked_legendaries.append(starter)
	if data.has("unseen_legendaries") and data["unseen_legendaries"] is Array:
		unseen_legendaries.clear()
		for id_val in data["unseen_legendaries"]:
			var s_id := str(id_val)
			if unlocked_legendaries.has(s_id) and not unseen_legendaries.has(s_id):
				unseen_legendaries.append(s_id)
	if data.has("legendary_ilvl") and data["legendary_ilvl"] is Dictionary:
		legendary_ilvl = data["legendary_ilvl"]
	if data.has("legendary_stars") and data["legendary_stars"] is Dictionary:
		legendary_stars = data["legendary_stars"]
	if data.has("legendary_shards") and data["legendary_shards"] is Dictionary:
		legendary_shards = data["legendary_shards"]
	for lid in unlocked_legendaries:
		if not legendary_ilvl.has(lid):
			legendary_ilvl[lid] = BASE_LEGENDARY_ILVL
		if not legendary_stars.has(lid):
			legendary_stars[lid] = 1
	selected_spec_id = str(data.get("selected_spec_id", selected_spec_id))
	equipped_weapon_id = str(data.get("equipped_weapon_id", equipped_weapon_id))
	equipped_trinket_id = str(data.get("equipped_trinket_id", equipped_trinket_id))
	valor_points = int(data.get("valor_points", valor_points))
	highest_key_cleared = int(data.get("highest_key_cleared", highest_key_cleared))
	current_key_level = maxi(1, int(data.get("current_key_level", maxi(1, highest_key_cleared))))
	var fallback_max := maxi(current_key_level, highest_key_cleared + 1 if highest_key_cleared > 0 else 1)
	max_key_unlocked = maxi(current_key_level, int(data.get("max_key_unlocked", fallback_max)))
	audio_mode = clampi(int(data.get("audio_mode", audio_mode)), 0, 3)
	left_handed = bool(data.get("left_handed", left_handed))
	if data.has("best_times") and data["best_times"] is Dictionary:
		best_times = data["best_times"]
	if data.has("talent_ranks") and data["talent_ranks"] is Dictionary:
		talent_ranks = data["talent_ranks"]
	if data.has("paragon_ranks") and data["paragon_ranks"] is Dictionary:
		paragon_ranks = data["paragon_ranks"]
	if data.has("spec_boss_scores") and data["spec_boss_scores"] is Dictionary:
		spec_boss_scores = data["spec_boss_scores"]
	if data.has("spec_best_keys") and data["spec_best_keys"] is Dictionary:
		spec_best_keys = data["spec_best_keys"]
	elif highest_key_cleared > 0:
		spec_best_keys[selected_spec_id] = highest_key_cleared
	if data.has("career_stats") and data["career_stats"] is Dictionary:
		career_stats = data["career_stats"]
	if data.has("unlocked_glyphs") and data["unlocked_glyphs"] is Array:
		unlocked_glyphs.clear()
		for g_val in data["unlocked_glyphs"]:
			var gs := str(g_val)
			if not unlocked_glyphs.has(gs):
				unlocked_glyphs.append(gs)
	if data.has("unseen_glyphs") and data["unseen_glyphs"] is Array:
		unseen_glyphs.clear()
		for g_val in data["unseen_glyphs"]:
			var gs := str(g_val)
			if unlocked_glyphs.has(gs) and not unseen_glyphs.has(gs):
				unseen_glyphs.append(gs)
	if data.has("equipped_glyphs") and data["equipped_glyphs"] is Dictionary:
		equipped_glyphs = data["equipped_glyphs"]
	_check_glyph_unlocks()

static func get_boss_variant_for_key(key_level: int) -> Dictionary:
	# 错位轮换：确保 +3 跳层（M+1->M+4->M+7）与 +1 逐层都能轮流遇到全部 3 位守关 Boss
	var k := maxi(1, key_level) - 1
	var idx := (k + int(k / 3)) % BOSS_VARIANTS.size()
	return BOSS_VARIANTS[idx]

static func get_talent_by_id(talent_id: String) -> Dictionary:
	for t in TALENTS:
		if t["id"] == talent_id:
			return t
	return {}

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

static func get_affixes_for_key(key_level: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if key_level <= 1:
		return out
	var n := AFFIX_ORDER.size()
	var idx1 := (key_level - 2) % n
	var used_indices: Array[int] = [idx1]
	if key_level >= 7:
		var idx2 := (idx1 + 2 + int((key_level - 7) / n)) % n
		if idx2 == idx1:
			idx2 = (idx1 + 1) % n
		used_indices.append(idx2)
	if key_level >= 15:
		var tyr_idx := AFFIX_ORDER.find("tyrannical")
		var idx3 := tyr_idx
		if idx3 < 0 or used_indices.has(idx3):
			idx3 = (used_indices[1] + 2) % n
			while used_indices.has(idx3):
				idx3 = (idx3 + 1) % n
		used_indices.append(idx3)
	for idx in used_indices:
		var aid: String = AFFIX_ORDER[idx]
		out.append(AFFIX_DEFS[aid])
	return out

static func get_affix_for_key(key_level: int) -> Dictionary:
	var list := get_affixes_for_key(key_level)
	if list.is_empty():
		return {
			"id": "none",
			"ids": [],
			"name": "常规",
			"desc": "标准大秘境强度，熟悉战士循环。",
			"color": Color(0.75, 0.80, 0.88),
			"tier_count": 0,
			"list": [],
		}
	var ids: Array[String] = []
	var names: Array[String] = []
	var descs: Array[String] = []
	for a in list:
		ids.append(str(a["id"]))
		names.append(str(a["name"]))
		descs.append("%s：%s" % [str(a["name"]), str(a["desc"])])
	return {
		"id": ids[0],
		"ids": ids,
		"name": "+".join(names),
		"desc": " ".join(descs) if list.size() > 1 else str(list[0]["desc"]),
		"color": list[0]["color"],
		"tier_count": list.size(),
		"list": list,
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
