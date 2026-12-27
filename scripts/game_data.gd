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
const EXECUTE_DMG_MULT := 3.4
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
const BASE_LEGENDARY_ILVL := 40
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
		"set_affinity": "whirlwind_set",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "普攻与大风车有 28% 概率触发【连锁闪电】（配焚天套风车期间提至 46%），弹射 3 敌并减速。",
		"star3_desc": "3★ 闪电弹射增至 5 目标且必定暴击",
		"star5_desc": "5★ 伤害提至 110% 并附加 3s 破甲感电",
	},
	{
		"id": "shadowmourne",
		"slot": "weapon",
		"name": "影之哀伤",
		"short_name": "橙斧",
		"build_tag": "爆发回血",
		"set_affinity": "executioner_set",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "暴击、击杀或【斩杀】引爆流血叠灵魂碎片，满 10 层引爆【暗影风暴】(280% 范围伤 + 回 12% 血)。",
		"star3_desc": "3★ 仅需 8 层灵魂即可引爆暗影风暴",
		"star5_desc": "5★ 风暴伤提至 360% · 回血 18% · 眩晕 1.2s",
	},
	{
		"id": "earthshaker",
		"slot": "weapon",
		"name": "裂地者战锤",
		"short_name": "裂地锤",
		"build_tag": "眩晕灼烧",
		"set_affinity": "quake_set",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "【大跳】落地与【致死重劈】额外劈出前方熔岩裂隙（配裂地7件升级三叉裂隙），灼烧并眩晕 0.8s。",
		"star3_desc": "3★ 熔岩裂隙直接破除铁盾正面格挡并破甲",
		"star5_desc": "5★ 裂隙眩晕延至 1.4s · 大跳可二次引爆",
	},
	{
		"id": "bulwark_azzinoth",
		"slot": "trinket",
		"name": "埃辛诺斯壁垒徽记",
		"short_name": "蛋盾徽记",
		"build_tag": "盾反回血",
		"set_affinity": "bulwark_set",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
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
		"set_affinity": "whirlwind_set",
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
		"set_affinity": "executioner_set",
		"color": LEGENDARY_QUALITY_COLOR,
		"starter": false,
		"desc": "暴击率 +12%；每次【斩杀】击杀敌人时，所有技能剩余冷却立刻缩短 2.0 秒。",
		"star3_desc": "3★ 暴击 +16% · 斩杀击杀全 CD 缩减 3.0 秒",
		"star5_desc": "5★ 斩杀血线 +5% · 暴击伤害倍率 +15%",
	},
]

# ======================== v0.6 8 槽位平滑装备、品质词条、3/5/7 套装与金币槽位强化 ========================

const GEAR_BAG_MAX := 24
const GEAR_SLOTS := ["weapon", "helm", "shoulder", "chest", "gloves", "legs", "boots", "trinket"]

const GEAR_SLOT_META := {
	"weapon": {"name": "武器", "base_atk": 10.0, "base_hp": 0.0, "starter_name": "生锈铁剑"},
	"helm": {"name": "头盔", "base_atk": 1.5, "base_hp": 22.0, "starter_name": "破旧铁盔"},
	"shoulder": {"name": "肩甲", "base_atk": 2.5, "base_hp": 18.0, "starter_name": "粗糙肩甲"},
	"chest": {"name": "胸甲", "base_atk": 0.0, "base_hp": 38.0, "starter_name": "轻铁胸甲"},
	"gloves": {"name": "护手", "base_atk": 3.0, "base_hp": 14.0, "starter_name": "磨损护手"},
	"legs": {"name": "腿甲", "base_atk": 1.0, "base_hp": 28.0, "starter_name": "旧战腿甲"},
	"boots": {"name": "战靴", "base_atk": 1.0, "base_hp": 20.0, "starter_name": "行军铁靴"},
	"trinket": {"name": "饰品", "base_atk": 3.0, "base_hp": 20.0, "starter_name": "新兵徽章"},
}

const GEAR_RARITY_ORDER := ["common", "uncommon", "rare", "epic", "set", "legendary"]

const GEAR_RARITIES := {
	"common": {"rank": 0, "name": "普通", "short": "白", "mult": 1.00, "gold_mult": 1.0, "color": Color(0.84, 0.86, 0.90)},
	"uncommon": {"rank": 1, "name": "精良", "short": "绿", "mult": 1.18, "gold_mult": 1.6, "color": Color(0.32, 0.92, 0.44)},
	"rare": {"rank": 2, "name": "稀有", "short": "蓝", "mult": 1.38, "gold_mult": 2.5, "color": Color(0.34, 0.68, 1.00)},
	"epic": {"rank": 3, "name": "史诗", "short": "紫", "mult": 1.62, "gold_mult": 4.0, "color": Color(0.76, 0.42, 1.00)},
	"set": {"rank": 4, "name": "套装", "short": "套", "mult": 1.78, "gold_mult": 5.5, "color": Color(0.18, 0.96, 0.72)},
	"legendary": {"rank": 5, "name": "传奇", "short": "橙", "mult": 1.92, "gold_mult": 7.0, "color": LEGENDARY_QUALITY_COLOR},
}

const GEAR_PREFIXES := {
	"common": ["破损", "铁铸", "老旧", "粗铁"],
	"uncommon": ["精钢", "百战", "锋锐", "坚韧"],
	"rare": ["秘银", "战嚎", "督军", "血誓"],
	"epic": ["黑曜", "泰坦", "深渊", "灭世"],
}

const GEAR_NOUNS := {
	"weapon": "战刃",
	"helm": "战盔",
	"shoulder": "肩铠",
	"chest": "胸甲",
	"gloves": "战手",
	"legs": "腿甲",
	"boots": "战靴",
	"trinket": "战徽",
}

const GEAR_AFFIX_POOL := [
	{"id": "crit", "name": "暴击率", "base": 1.5, "per_10": 0.45, "max_val": 7.0},
	{"id": "crit_dmg", "name": "暴击伤害", "base": 4.0, "per_10": 1.2, "max_val": 20.0},
	{"id": "haste", "name": "技能急速", "base": 2.0, "per_10": 0.55, "max_val": 9.0},
	{"id": "lifesteal", "name": "普攻吸血", "base": 1.0, "per_10": 0.3, "max_val": 5.0},
	{"id": "rage_gain", "name": "怒气获取", "base": 4.0, "per_10": 1.1, "max_val": 18.0},
	{"id": "exec_dmg", "name": "斩杀伤害", "base": 6.0, "per_10": 1.8, "max_val": 28.0},
	{"id": "dr", "name": "全伤减免", "base": 1.5, "per_10": 0.4, "max_val": 6.5},
	{"id": "move_spd", "name": "移动速度", "base": 2.0, "per_10": 0.5, "max_val": 8.0},
	{"id": "spin_dmg", "name": "大风车伤害", "base": 5.0, "per_10": 1.5, "max_val": 24.0},
	{"id": "reflect_dmg", "name": "盾反伤害", "base": 8.0, "per_10": 2.2, "max_val": 32.0},
	{"id": "leap_dmg", "name": "大跳伤害", "base": 6.0, "per_10": 1.8, "max_val": 28.0},
]

const GEAR_SETS := {
	"bulwark_set": {
		"id": "bulwark_set",
		"name": "不朽壁垒",
		"archetype": "reflect",
		"boss_id": "iron_lord",
		"color": Color(0.24, 0.94, 0.78),
		"fav_affixes": ["dr", "reflect_dmg", "haste", "rage_gain"],
		"desc_3": "3件：盾反CD -1.5s、减伤 +15% · 反击伤 +45% · 盾反受击自动震出 110% 荆棘反击",
		"desc_5": "5件：精准盾反震荡 175 范围破防 2.5s · 攻击破防/破甲目标额外附加 45% 盾猛碎甲",
		"desc_7": "7件：精准盾反 +50 怒且冷却减半 · 展开 4.5s 壁垒光环持续脉冲 155% 必暴反伤波",
	},
	"whirlwind_set": {
		"id": "whirlwind_set",
		"name": "焚天旋风",
		"archetype": "whirlwind",
		"boss_id": "flame_weaver",
		"color": Color(1.0, 0.62, 0.24),
		"fav_affixes": ["spin_dmg", "crit", "crit_dmg", "rage_gain"],
		"desc_3": "3件：【大风车】伤害 +42%、范围 +15% · 风车期间风剑闪电触发率大幅提升",
		"desc_5": "5件：【大风车】聚拢 210 范围敌军并留火环 · 风车结束引爆火环造成 220% 烈焰震爆",
		"desc_7": "7件：【大风车】与【天神】每 0.55s 发射 2 道必暴焚天剑气 · 风车暴击缩减风车CD",
	},
	"executioner_set": {
		"id": "executioner_set",
		"name": "血戮处决",
		"archetype": "execute",
		"boss_id": "patchwerk",
		"color": Color(1.0, 0.34, 0.44),
		"fav_affixes": ["exec_dmg", "crit", "lifesteal", "haste"],
		"desc_3": "3件：【斩杀】血线 +6% · 【冲锋】破甲 6s 且增伤 +25% · 斩杀刷新重伤流血",
		"desc_5": "5件：【大跳】或【冲锋】命中流血/破甲目标重置 1 层冲锋并解锁 3s 免费斩杀(8s冷却)",
		"desc_7": "7件：【斩杀】击杀爆 165 范围 240% 血爆(全CD-2s)；斩杀首领未击杀也触发 150% 血色重斩",
	},
	"quake_set": {
		"id": "quake_set",
		"name": "裂地震岳",
		"archetype": "slam",
		"boss_id": "iron_lord",
		"color": Color(1.0, 0.44, 0.16),
		"fav_affixes": ["leap_dmg", "crit_dmg", "haste", "rage_gain"],
		"desc_3": "3件：【大跳】与余震伤害 +18%、范围 +18% · 落地留 3s 灼热熔岩池持续灼烧",
		"desc_5": "5件：【冲锋】命中自动劈出熔岩裂隙 · 大跳命中 ≥2 敌或首领立刻缩减大跳 CD 2.0s",
		"desc_7": "7件：【大跳】触发 2 次递进必暴熔岩余震并重置 1 层冲锋 · 配裂地锤升级三叉熔岩爆裂",
	},
}

# ======================== v0.13 经典魔兽三系 39 节点战士天赋树（最高 5 点/阶段 · 全副技能特效接入） ========================

const TALENT_SCHEMA_VERSION := 2
const PARAGON_UNLOCK_POINTS := 40
const TALENT_TREE_ORDER := ["arms", "fury", "prot"]
const TALENT_TIER_REQ_POINTS := [0, 3, 7, 12, 17, 22] # Tier 1..6 需在本系累计投入点数

const LEGACY_TALENT_COSTS := {
	"war_ready": [20, 35],
	"mortal_mastery": [30, 50],
	"sudden_death": [35, 55],
	"double_time": [45],
	"enraged_regen": [25, 40],
	"whirlwind_fury": [30, 50],
	"avatar_extend": [35, 55],
	"bloodbath": [50],
	"toughness": [20, 35],
	"bounding_stride": [30, 50],
	"spell_mastery": [30, 50],
	"last_stand": [60],
}

const TALENT_TREES := {
	"arms": {
		"label": "武器系",
		"short": "武器",
		"subtitle": "冲锋战术 · 致死重伤 · 连环斩杀",
		"color": Color(0.98, 0.72, 0.22),
	},
	"fury": {
		"label": "狂暴系",
		"short": "狂暴",
		"subtitle": "暴击攻速 · 过载风车 · 天神下凡",
		"color": Color(0.96, 0.36, 0.22),
	},
	"prot": {
		"label": "防护系",
		"short": "防护",
		"subtitle": "铁壁减伤 · 震荡大跳 · 精准盾反",
		"color": Color(0.36, 0.80, 1.0),
	},
}

const TALENTS := [
	# -------------------- 武器系 ARMS（13 节点 · 40 点） --------------------
	{
		"id": "mortal_mastery",
		"tree": "arms",
		"tier": 1,
		"col": 0,
		"name": "武器专精",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "锤炼双手武器技艺，永久提升基础攻击力。",
		"rank_lines": ["攻击力 +4%", "攻击力 +8%", "攻击力 +12%", "攻击力 +16%", "攻击力 +20%"],
	},
	{
		"id": "war_ready",
		"tree": "arms",
		"tier": 1,
		"col": 1,
		"name": "怒意初燃",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "开局立刻获得额外初始怒气，更快启动高暴击与天神下凡。",
		"rank_lines": ["初始怒气 +12", "初始怒气 +24", "初始怒气 +36", "初始怒气 +48", "初始怒气 +60"],
	},
	{
		"id": "charge_haste",
		"tree": "arms",
		"tier": 1,
		"col": 2,
		"name": "疾行冲锋",
		"skill_tag": "冲锋",
		"max_rank": 3,
		"costs": [10, 14, 18],
		"desc": "缩短【冲锋】冷却时间，并提高冲锋命中时的怒气获取。",
		"rank_lines": ["冲锋CD -0.6s · 额外 +3 怒", "冲锋CD -1.2s · 额外 +6 怒", "冲锋CD -1.8s · 额外 +9 怒"],
	},
	{
		"id": "deep_wounds",
		"tree": "arms",
		"tier": 2,
		"col": 0,
		"req_id": "mortal_mastery",
		"name": "重伤流血",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [12, 15, 19, 23, 28],
		"desc": "开启【致死重劈】撕裂流血效果！命中施加 3 秒持续流血伤害。",
		"rank_lines": ["解锁流血（22% 攻击/3s）", "流血提至 32% 攻击/3s", "流血提至 42% 攻击/3s", "流血提至 52% 攻击/3s", "流血提至 62% 攻击/3s"],
	},
	{
		"id": "charge_interrupt",
		"tree": "arms",
		"tier": 2,
		"col": 1,
		"is_unlock": true,
		"name": "拳击冲撞",
		"skill_tag": "冲锋",
		"max_rank": 1,
		"costs": [18],
		"desc": "★ 开启【冲锋】打断读条能力！撞击可打断施法并眩晕 1.5s，且冲锋自动优先索敌读条怪。",
		"rank_lines": ["开启冲锋打断（眩晕 1.5s + 优先索敌读条）"],
	},
	{
		"id": "charge_sunder",
		"tree": "arms",
		"tier": 2,
		"col": 2,
		"req_id": "charge_haste",
		"name": "破甲突袭",
		"skill_tag": "冲锋",
		"max_rank": 3,
		"costs": [14, 19, 25],
		"desc": "开启【冲锋】定身与破甲效果！命中定身目标并使其受到伤害 +25%。",
		"rank_lines": ["定身 0.8s · 破甲 2.5s", "定身 1.1s · 破甲 4.0s", "定身 1.4s · 破甲 5.5s"],
	},
	{
		"id": "charge_interrupt_mastery",
		"tree": "arms",
		"tier": 3,
		"col": 1,
		"req_id": "charge_interrupt",
		"name": "战术反制",
		"skill_tag": "冲锋",
		"max_rank": 3,
		"costs": [18, 24, 30],
		"desc": "强化【冲锋】成功打断读条的收益：额外产怒、延长眩晕并返还剩余冷却。",
		"rank_lines": ["打断 +8 怒 · 眩晕 +0.3s · 返25%CD", "打断 +16 怒 · 眩晕 +0.6s · 返40%CD", "打断 +24 怒 · 眩晕 +0.9s · 返55%CD"],
	},
	{
		"id": "charge_shield_break",
		"tree": "arms",
		"tier": 3,
		"col": 2,
		"req_id": "charge_sunder",
		"is_unlock": true,
		"name": "碎盾冲锋",
		"skill_tag": "冲锋",
		"max_rank": 1,
		"costs": [24],
		"desc": "★ 开启【冲锋】破盾能力！撞击铁盾兵立刻击碎正面格挡并使其破防眩晕 2.2s（易伤 +40%）。",
		"rank_lines": ["开启冲锋破盾（破防眩晕 2.2s · 易伤 +40%）"],
	},
	{
		"id": "execute_power",
		"tree": "arms",
		"tier": 3,
		"col": 3,
		"name": "处决精通",
		"skill_tag": "斩杀",
		"max_rank": 5,
		"costs": [16, 21, 26, 32, 38],
		"desc": "强化【斩杀】伤害倍率与瞬移突袭距离。",
		"rank_lines": ["斩杀伤 +10% · 距离 +20", "斩杀伤 +20% · 距离 +40", "斩杀伤 +30% · 距离 +60", "斩杀伤 +40% · 距离 +80", "斩杀伤 +50% · 距离 +100"],
	},
	{
		"id": "sudden_death",
		"tree": "arms",
		"tier": 4,
		"col": 0,
		"req_id": "deep_wounds",
		"name": "猝死",
		"skill_tag": "斩杀",
		"max_rank": 3,
		"costs": [24, 32, 42],
		"desc": "普攻命中时有概率立刻解锁 1 次无视血线的免费【斩杀】（持续 3.5s）。",
		"rank_lines": ["普攻 6% 触发免费斩杀", "普攻 12% 触发免费斩杀", "普攻 18% 触发免费斩杀"],
	},
	{
		"id": "execute_threshold",
		"tree": "arms",
		"tier": 4,
		"col": 3,
		"req_id": "execute_power",
		"name": "死神镰刀",
		"skill_tag": "斩杀",
		"max_rank": 3,
		"costs": [24, 32, 42],
		"desc": "提高【斩杀】触发血线，且 1 级即开启【斩杀】直接拆解引爆中的自爆尸！",
		"rank_lines": ["开启斩杀拆弹 · 血线 +4%", "血线 +8%（基础 28%）", "血线 +12%（基础 32%）"],
	},
	{
		"id": "execute_chain_cdr",
		"tree": "arms",
		"tier": 5,
		"col": 3,
		"req_id": "execute_threshold",
		"name": "杀戮节奏",
		"skill_tag": "斩杀",
		"max_rank": 2,
		"costs": [32, 46],
		"desc": "【斩杀】成功击杀目标时，立刻缩短全技能冷却并额外获取怒气。",
		"rank_lines": ["斩杀击杀全CD -0.8s · +8 怒", "斩杀击杀全CD -1.6s · +16 怒"],
	},
	{
		"id": "double_time",
		"tree": "arms",
		"tier": 6,
		"col": 2,
		"req_id": "charge_shield_break",
		"is_capstone": true,
		"name": "再度冲锋",
		"skill_tag": "冲锋",
		"max_rank": 1,
		"costs": [55],
		"desc": "★ 武器系基石：【冲锋】获得 2 层充能，且冲锋伤害 +45%、必然暴击！",
		"rank_lines": ["冲锋 2 层充能 · 冲锋必暴 +45% 伤害"],
	},

	# -------------------- 狂暴系 FURY（13 节点 · 42 点） --------------------
	{
		"id": "cruelty",
		"tree": "fury",
		"tier": 1,
		"col": 0,
		"name": "残忍本能",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "经典狂暴战起手天赋，永久提高全技能与普攻暴击率。",
		"rank_lines": ["暴击率 +2%", "暴击率 +4%", "暴击率 +6%", "暴击率 +8%", "暴击率 +10%"],
	},
	{
		"id": "flurry",
		"tree": "fury",
		"tier": 1,
		"col": 1,
		"name": "乱舞疾攻",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "永久提高普攻挥砍速度，更频繁触发三连致死重劈与产怒。",
		"rank_lines": ["普攻攻速 +5%", "普攻攻速 +10%", "普攻攻速 +15%", "普攻攻速 +20%", "普攻攻速 +25%"],
	},
	{
		"id": "enraged_regen",
		"tree": "fury",
		"tier": 1,
		"col": 3,
		"name": "乘胜追击",
		"skill_tag": "核心",
		"max_rank": 3,
		"costs": [10, 14, 18],
		"desc": "开启击杀回复【乘胜追击】！击杀敌人立刻恢复生命并随等级缩短触发冷却。",
		"rank_lines": ["解锁击杀回血 8%（3.5s 冷却）", "击杀回血 14%（2.5s 冷却）", "击杀回血 20%（1.5s 冷却）"],
	},
	{
		"id": "whirlwind_power",
		"tree": "fury",
		"tier": 2,
		"col": 0,
		"req_id": "cruelty",
		"name": "旋风利刃",
		"skill_tag": "大风车",
		"max_rank": 5,
		"costs": [12, 15, 19, 23, 28],
		"desc": "强化【大风车】每段旋转伤害，并同步扩大旋风覆盖半径。",
		"rank_lines": ["风车伤 +8% · 范围 +4%", "风车伤 +16% · 范围 +8%", "风车伤 +24% · 范围 +12%", "风车伤 +32% · 范围 +16%", "风车伤 +40% · 范围 +20%"],
	},
	{
		"id": "whirlwind_overload",
		"tree": "fury",
		"tier": 2,
		"col": 2,
		"is_unlock": true,
		"name": "过载风暴",
		"skill_tag": "大风车",
		"max_rank": 1,
		"costs": [18],
		"desc": "★ 开启【大风车】过载机制！怒气 ≥80 或天神下凡期间释放，范围 +25%、伤害 +18% 且命中附加灼裂流血！",
		"rank_lines": ["开启 80 怒过载大风车（范围+25% · 伤+18% · 流血）"],
	},
	{
		"id": "whirlwind_fury",
		"tree": "fury",
		"tier": 2,
		"col": 3,
		"name": "旋风疾步",
		"skill_tag": "大风车",
		"max_rank": 3,
		"costs": [14, 19, 25],
		"desc": "缩短【大风车】冷却时间，并大幅提升旋转割草期间的追击移速。",
		"rank_lines": ["风车CD -0.9s · 移速 +12%", "风车CD -1.8s · 移速 +24%", "风车CD -2.7s · 移速 +36%"],
	},
	{
		"id": "anger_management",
		"tree": "fury",
		"tier": 3,
		"col": 1,
		"name": "怒气掌控",
		"skill_tag": "天神",
		"max_rank": 5,
		"costs": [16, 21, 26, 32, 38],
		"desc": "提升全来源怒气获取效率，且脱战期间怒气衰减速度减半。",
		"rank_lines": ["怒气获取 +8% · 衰减减半", "怒气获取 +16% · 衰减减半", "怒气获取 +24% · 衰减减半", "怒气获取 +32% · 衰减减半", "怒气获取 +40% · 衰减减半"],
	},
	{
		"id": "whirlwind_leap_cdr",
		"tree": "fury",
		"tier": 3,
		"col": 2,
		"req_id": "whirlwind_overload",
		"name": "狂风蓄势",
		"skill_tag": "大风车",
		"max_rank": 3,
		"costs": [18, 24, 30],
		"desc": "开启【大风车】暴击联动！大风车每次暴击缩短【大跳】冷却并额外回复怒气。",
		"rank_lines": ["风车暴击大跳 -0.15s · +1 怒", "风车暴击大跳 -0.30s · +2 怒", "风车暴击大跳 -0.45s · +3 怒"],
	},
	{
		"id": "whirlwind_duration",
		"tree": "fury",
		"tier": 3,
		"col": 3,
		"req_id": "whirlwind_fury",
		"name": "不息旋风",
		"skill_tag": "大风车",
		"max_rank": 3,
		"costs": [18, 24, 30],
		"desc": "延长【大风车】旋转持续时间，且每次旋转命中按最大生命吸血。",
		"rank_lines": ["风车时长 +0.35s · 命中吸0.4%血", "风车时长 +0.70s · 命中吸0.8%血", "风车时长 +1.05s · 命中吸1.2%血"],
	},
	{
		"id": "bloodbath",
		"tree": "fury",
		"tier": 4,
		"col": 0,
		"req_id": "whirlwind_power",
		"name": "浴血奋战",
		"skill_tag": "核心",
		"max_rank": 3,
		"costs": [24, 32, 42],
		"desc": "全面强化暴击爆发，大幅提升全技能与普攻暴击伤害倍率。",
		"rank_lines": ["暴击伤害 +12%（197%）", "暴击伤害 +24%（209%）", "暴击伤害 +36%（221%）"],
	},
	{
		"id": "avatar_extend",
		"tree": "fury",
		"tier": 4,
		"col": 1,
		"req_id": "anger_management",
		"name": "天神延绵",
		"skill_tag": "天神",
		"max_rank": 3,
		"costs": [24, 32, 42],
		"desc": "延长【天神下凡】变身持续时间，并额外强化变身期间的技能冷却加速。",
		"rank_lines": ["天神 +1.2s · 冷却加速 +15%", "天神 +2.4s · 冷却加速 +30%", "天神 +3.6s · 冷却加速 +45%"],
	},
	{
		"id": "avatar_waves",
		"tree": "fury",
		"tier": 5,
		"col": 1,
		"req_id": "avatar_extend",
		"name": "泰坦剑气",
		"skill_tag": "天神",
		"max_rank": 2,
		"costs": [32, 46],
		"desc": "开启【天神下凡】远程剑气波！变身期间周期性向前劈出穿透金光剑气。",
		"rank_lines": ["每 1.6s 劈出 120% 穿透剑气", "每 1.1s 劈出 165% 穿透剑气"],
	},
	{
		"id": "titan_fury",
		"tree": "fury",
		"tier": 6,
		"col": 0,
		"req_id": "bloodbath",
		"is_capstone": true,
		"name": "战神狂怒",
		"skill_tag": "大风车",
		"max_rank": 1,
		"costs": [55],
		"desc": "★ 狂暴系基石：大风车暴击叠 +4% 伤害至本轮结束（最高 +40%），且触发【天神下凡】瞬间立刻重置大风车冷却！",
		"rank_lines": ["风车暴击叠伤至 +40% · 天神秒刷新大风车"],
	},

	# -------------------- 防护系 PROT（13 节点 · 40 点） --------------------
	{
		"id": "toughness",
		"tree": "prot",
		"tier": 1,
		"col": 0,
		"name": "钢铁之躯",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "百炼体魄，永久提高战士最大生命值。",
		"rank_lines": ["最大生命 +7%", "最大生命 +14%", "最大生命 +21%", "最大生命 +28%", "最大生命 +35%"],
	},
	{
		"id": "iron_wall",
		"tree": "prot",
		"tier": 1,
		"col": 1,
		"name": "铁壁护甲",
		"skill_tag": "核心",
		"max_rank": 5,
		"costs": [8, 10, 12, 15, 18],
		"desc": "厚重板甲常驻生效，降低受到的所有伤害。",
		"rank_lines": ["常驻减伤 3%", "常驻减伤 6%", "常驻减伤 9%", "常驻减伤 12%", "常驻减伤 15%"],
	},
	{
		"id": "leap_cooldown",
		"tree": "prot",
		"tier": 1,
		"col": 3,
		"name": "轻盈跃步",
		"skill_tag": "大跳",
		"max_rank": 3,
		"costs": [10, 14, 18],
		"desc": "缩短【大跳】冷却时间，并提高大跳落地时的怒气获取。",
		"rank_lines": ["大跳CD -1.0s · 额外 +4 怒", "大跳CD -2.0s · 额外 +8 怒", "大跳CD -3.0s · 额外 +12 怒"],
	},
	{
		"id": "reflect_perfect",
		"tree": "prot",
		"tier": 2,
		"col": 0,
		"is_unlock": true,
		"name": "精准弹反",
		"skill_tag": "盾反",
		"max_rank": 1,
		"costs": [18],
		"desc": "★ 开启【盾反】0.45s 精准弹反窗口！可反弹整轮法术齐射、弹反近战与红圈，触发 +20 怒并强化下次【致死重劈】。",
		"rank_lines": ["开启 0.45s 精准弹反（反弹齐射/近战/红圈 +20怒）"],
	},
	{
		"id": "leap_impact",
		"tree": "prot",
		"tier": 2,
		"col": 2,
		"name": "震荡践踏",
		"skill_tag": "大跳",
		"max_rank": 5,
		"costs": [12, 15, 19, 23, 28],
		"desc": "开启【大跳】落地击退，并大幅强化大跳落地伤害与冲击波范围。",
		"rank_lines": ["解锁击退 · 伤 +10% · 范围 +5%", "伤 +20% · 范围 +10%", "伤 +30% · 范围 +15%", "伤 +40% · 范围 +20%", "伤 +50% · 范围 +25%"],
	},
	{
		"id": "bounding_stride",
		"tree": "prot",
		"tier": 2,
		"col": 3,
		"req_id": "leap_cooldown",
		"name": "腾跃步伐",
		"skill_tag": "大跳",
		"max_rank": 3,
		"costs": [14, 19, 25],
		"desc": "开启【大跳】落地爆发移速（2s）与吸收护盾（3s）。",
		"rank_lines": ["落地加速 +25% · 6% 生命护盾", "落地加速 +35% · 12% 生命护盾", "落地加速 +45% · 18% 生命护盾"],
	},
	{
		"id": "reflect_stagger",
		"tree": "prot",
		"tier": 3,
		"col": 0,
		"req_id": "reflect_perfect",
		"is_unlock": true,
		"name": "盾反破防",
		"skill_tag": "盾反",
		"max_rank": 1,
		"costs": [24],
		"desc": "★ 开启【盾反】破防与拆爆！精准弹反重劈或高危法术使敌人破防眩晕 2.5s（易伤 +40%），弹反自爆尸可反炸清场。",
		"rank_lines": ["开启盾反破防（2.5s 眩晕+40%易伤）与弹反自爆清场"],
	},
	{
		"id": "shield_barrier",
		"tree": "prot",
		"tier": 3,
		"col": 1,
		"req_id": "iron_wall",
		"name": "不屈盾墙",
		"skill_tag": "盾反",
		"max_rank": 3,
		"costs": [18, 24, 30],
		"desc": "提高【盾反】开启期间的减伤比例，并延长盾反持续时间。",
		"rank_lines": ["盾反减伤 58% · 持续 +0.25s", "盾反减伤 66% · 持续 +0.50s", "盾反减伤 74% · 持续 +0.75s"],
	},
	{
		"id": "leap_stun",
		"tree": "prot",
		"tier": 3,
		"col": 2,
		"req_id": "leap_impact",
		"name": "裂地震晕",
		"skill_tag": "大跳",
		"max_rank": 3,
		"costs": [18, 24, 30],
		"desc": "开启【大跳】落地震晕！眩晕范围内非 Boss 敌人并施加 3s 破甲易伤。",
		"rank_lines": ["落地眩晕 0.8s · 破甲 3s", "落地眩晕 1.3s · 破甲 3s", "落地眩晕 1.8s · 破甲 3s"],
	},
	{
		"id": "spell_mastery",
		"tree": "prot",
		"tier": 4,
		"col": 0,
		"req_id": "reflect_stagger",
		"name": "反射大师",
		"skill_tag": "盾反",
		"max_rank": 3,
		"costs": [24, 32, 42],
		"desc": "延长精准【盾反】判定窗口，且每次精准弹反立刻回复最大生命值。",
		"rank_lines": ["精准窗口 +0.10s · 弹反回血 6%", "精准窗口 +0.20s · 弹反回血 12%", "精准窗口 +0.30s · 弹反回血 18%"],
	},
	{
		"id": "reflect_cd",
		"tree": "prot",
		"tier": 4,
		"col": 1,
		"req_id": "shield_barrier",
		"name": "壁垒戒备",
		"skill_tag": "盾反",
		"max_rank": 5,
		"costs": [20, 26, 33, 40, 48],
		"desc": "缩短【盾反】冷却时间，并大幅强化反弹法术与反击伤害。",
		"rank_lines": ["盾反CD -0.5s · 反弹伤 +15%", "盾反CD -1.0s · 反弹伤 +30%", "盾反CD -1.5s · 反弹伤 +45%", "盾反CD -2.0s · 反弹伤 +60%", "盾反CD -2.5s · 反弹伤 +75%"],
	},
	{
		"id": "reflect_thorns",
		"tree": "prot",
		"tier": 5,
		"col": 0,
		"req_id": "spell_mastery",
		"name": "复仇盾猛",
		"skill_tag": "盾反",
		"max_rank": 2,
		"costs": [32, 46],
		"desc": "精准【盾反】自动爆发 140 范围震荡冲击波，并立刻返还盾反冷却。",
		"rank_lines": ["精准弹反爆 120% 冲击波 · 盾反CD -1.2s", "精准弹反爆 180% 冲击波 · 盾反CD -2.4s"],
	},
	{
		"id": "last_stand",
		"tree": "prot",
		"tier": 6,
		"col": 1,
		"req_id": "reflect_cd",
		"is_capstone": true,
		"name": "破釜沉舟",
		"skill_tag": "核心",
		"max_rank": 1,
		"costs": [55],
		"desc": "★ 防护系基石：每局 1 次免死：受致命伤锁血并立刻回复 35% 生命 + 3 秒护盾 + 满怒天神下凡！",
		"rank_lines": ["每局 1 次免死锁血 · 35% 回血 · 护盾 + 天神下凡"],
	},
]

# ======================== v0.5 无限巅峰等级（累计投入 40 点天赋解锁） ========================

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
		"subtitle": "熔岩统帅 · 核弹/重劈(盾反) · 黑暗愈合(打断) · 熔岩震地(大跳)",
		"color": Color(0.74, 0.14, 0.22),
	},
	{
		"id": "flame_weaver",
		"name": "烈焰织法者 · 凯尔",
		"subtitle": "烈焰大法师 · 炎爆/重劈(盾反) · 奥术护盾(打断) · 流星火池(大跳)",
		"color": Color(0.95, 0.42, 0.12),
	},
	{
		"id": "patchwerk",
		"name": "血肉缝合怪 · 帕奇维克",
		"subtitle": "重压巨兽 · 憎恨重劈(盾反) · 钩锁/骨潮(打断) · 剧毒池(大跳)",
		"color": Color(0.28, 0.68, 0.28),
	},
]

const ARCHETYPE_META := {
	"whirlwind": {"label": "旋风割草流", "short_label": "旋风流", "color": Color(0.98, 0.72, 0.22)},
	"slam": {"label": "裂地轰炸流", "short_label": "裂地流", "color": Color(0.95, 0.42, 0.18)},
	"execute": {"label": "斩杀连环流", "short_label": "斩杀流", "color": Color(0.96, 0.24, 0.36)},
	"reflect": {"label": "盾反反伤流", "short_label": "盾反流", "color": Color(0.32, 0.86, 1.0)},
}

const ANIMA_POWERS := [
	{"id": "flying_axes", "name": "飞斧风暴", "archetype": "whirlwind", "short": "风车连甩穿透飞斧", "desc": "大风车每 0.5 秒向随机敌人甩出 2 把穿透飞斧。"},
	{"id": "vortex_pull", "name": "引力漩涡", "archetype": "whirlwind", "short": "风车持续聚怪拉扯", "desc": "大风车期间持续将外围小怪向自身拉扯聚拢。"},
	{"id": "endless_spin", "name": "无尽狂转", "archetype": "whirlwind", "short": "风车击杀延长转时", "desc": "大风车每击杀 1 名敌人，持续时间 +0.4 秒（上限 +2.4 秒）。"},
	{"id": "flame_blades", "name": "烈焰刀锋", "archetype": "whirlwind", "short": "过载风车留灼烧环", "desc": "大风车过载释放时在脚下留下灼烧火环，持续 3 秒。"},
	{"id": "finale_blast", "name": "终结震爆", "archetype": "whirlwind", "short": "风车结束爆顺劈波", "desc": "大风车结束瞬间自动释放一次大范围顺劈冲击波并引爆场上火环。"},
	{"id": "unstoppable", "name": "势不可挡", "archetype": "slam", "short": "大跳砸3怪或首领刷冲锋", "desc": "大跳落地命中 3 名以上敌人或命中首领时，立刻重置【冲锋】冷却。"},
	{"id": "searing_path", "name": "灼热路径", "archetype": "slam", "short": "冲锋留熔岩大跳引爆", "desc": "冲锋经过的地面点燃熔岩线；大跳砸中会引爆全路径。"},
	{"id": "triple_quake", "name": "三连余震", "archetype": "slam", "short": "大跳落地追加2次地震", "desc": "大跳落地后每 0.55 秒额外触发 2 次范围递增的熔岩地震波。"},
	{"id": "titan_landing", "name": "泰坦落地", "archetype": "slam", "short": "大跳落地获20%护盾", "desc": "大跳落地获得相当于最大生命值 20% 的护盾，持续 4 秒。"},
	{"id": "meteor_drop", "name": "陨石天降", "archetype": "slam", "short": "远距大跳必暴+120%", "desc": "大跳起跳与落点距离越远伤害越高，最高 +120% 且必定暴击。"},
	{"id": "reaper_threshold", "name": "死神降临", "archetype": "execute", "short": "斩杀血线提至35%", "desc": "【斩杀】触发血线从 20% 提高至 35%。"},
	{"id": "bloodlust_chain", "name": "嗜血连斩", "archetype": "execute", "short": "连环斩杀叠+30%伤", "desc": "连环斩杀每连续击杀 1 次，下次斩杀伤害 +30%（最多 5 层）。"},
	{"id": "crimson_rend", "name": "血爆裂伤", "archetype": "execute", "short": "斩杀引爆流血+回血", "desc": "【斩杀】命中流血目标立刻引爆 3 倍剩余流血伤害并回复 8% 最大生命。"},
	{"id": "intimidating_shout", "name": "破胆怒吼", "archetype": "execute", "short": "冲锋打断恐惧周围怪", "desc": "【冲锋】成功打断读条时，向周围发射冲击波恐惧小怪 2 秒并附加破甲。"},
	{"id": "revenge_bash", "name": "复仇反击", "archetype": "reflect", "short": "盾反受击自动扇形盾猛", "desc": "【盾反】持续期间每次受攻击，自动回敬一次 150% 扇形盾猛。"},
	{"id": "turn_the_tables", "name": "反客为主", "archetype": "reflect", "short": "精准盾反无视血线斩", "desc": "精准【盾反】成功后的 3 秒内，下次【斩杀】无视血线直接释放。"},
	{"id": "thorns_aegis", "name": "荆棘壁垒", "archetype": "reflect", "short": "开盾反聚怪爆荆棘波", "desc": "开启【盾反】瞬间拉扯 185 范围敌人并爆发 140% 荆棘冲击波。"},
	{"id": "bastion_echo", "name": "壁垒震荡", "archetype": "reflect", "short": "盾反结束必暴蓝光波", "desc": "【盾反】结束瞬间向周围 165 范围引爆 190% 必暴圣蓝反击波。"},
]

# ======================== 局外持久化状态 ========================

var unlocked_legendaries: Array[String] = []
var unseen_legendaries: Array[String] = []
var legendary_ilvl: Dictionary = {}
var legendary_stars: Dictionary = {}
var legendary_shards: Dictionary = {}
var selected_spec_id: String = "arms"
var equipped_weapon_id: String = ""
var equipped_trinket_id: String = ""
var gold: int = 0
var equipped_gear: Dictionary = {}
var gear_bag: Array[Dictionary] = []
var slot_enhancements: Dictionary = {}
var auto_salvage_rank: int = 0 # 0=关, 1=自动拆白装, 2=自动拆白/绿, 3=自动拆白/绿/蓝（绝不自动拆高装等升级/套装/传奇）
var total_boss_kills: int = 0
var next_gear_uid: int = 1
var unseen_gear_uids: Array[String] = []
var valor_points: int = 45 # 开局赠送 45 天赋点，立刻可点满 T1 前置并解锁首个核心技能特效（如冲锋打断）！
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
	_ensure_equipped_gear_ready()
	load_progress()
	_ensure_equipped_gear_ready()
	_sync_equipped_legendary_ids()

# ======================== 天赋 & 巅峰 ========================

func get_talent_rank(talent_id: String) -> int:
	return int(talent_ranks.get(talent_id, 0))

func has_talent(talent_id: String) -> bool:
	return get_talent_rank(talent_id) > 0

func get_spent_talent_points() -> int:
	var total := 0
	for t in TALENTS:
		total += get_talent_rank(str(t["id"]))
	return total

func get_max_talent_points() -> int:
	var total := 0
	for t in TALENTS:
		total += int(t["max_rank"])
	return total

func get_tree_spent_points(tree_id: String) -> int:
	var total := 0
	for t in TALENTS:
		if str(t["tree"]) == tree_id:
			total += get_talent_rank(str(t["id"]))
	return total

func get_tree_max_points(tree_id: String) -> int:
	var total := 0
	for t in TALENTS:
		if str(t["tree"]) == tree_id:
			total += int(t["max_rank"])
	return total

static func get_talents_in_tree(tree_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for t in TALENTS:
		if str(t["tree"]) == tree_id:
			out.append(t)
	return out

static func get_tier_required_points(tier: int) -> int:
	var idx := clampi(tier - 1, 0, TALENT_TIER_REQ_POINTS.size() - 1)
	return int(TALENT_TIER_REQ_POINTS[idx])

func is_talent_unlocked(talent_id: String) -> bool:
	var t := get_talent_by_id(talent_id)
	if t.is_empty():
		return false
	var tree_id := str(t["tree"])
	var req_pts := get_tier_required_points(int(t.get("tier", 1)))
	if get_tree_spent_points(tree_id) < req_pts:
		return false
	var req_id := str(t.get("req_id", ""))
	if req_id != "":
		var req_r := maxi(1, int(t.get("req_rank", 1)))
		if get_talent_rank(req_id) < req_r:
			return false
	return true

func get_talent_lock_reason(talent_id: String) -> String:
	var t := get_talent_by_id(talent_id)
	if t.is_empty():
		return ""
	var tree_id := str(t["tree"])
	var tree_lbl := str(TALENT_TREES[tree_id]["label"])
	var req_pts := get_tier_required_points(int(t.get("tier", 1)))
	var spent := get_tree_spent_points(tree_id)
	if spent < req_pts:
		return "需在%s累计投入 %d 点（当前 %d/%d）" % [tree_lbl, req_pts, spent, req_pts]
	var req_id := str(t.get("req_id", ""))
	if req_id != "":
		var req_r := maxi(1, int(t.get("req_rank", 1)))
		if get_talent_rank(req_id) < req_r:
			var pt := get_talent_by_id(req_id)
			var pname := str(pt.get("name", req_id))
			return "需先点亮前置天赋【%s】" % pname
	return ""

func are_all_talents_maxed() -> bool:
	return get_spent_talent_points() >= get_max_talent_points()

func is_paragon_unlocked() -> bool:
	return get_spent_talent_points() >= PARAGON_UNLOCK_POINTS

func get_talent_next_cost(talent_id: String) -> int:
	var t := get_talent_by_id(talent_id)
	if t.is_empty():
		return -1
	var rank := get_talent_rank(talent_id)
	var max_r: int = int(t["max_rank"])
	if rank >= max_r:
		return -1
	var costs: Array = t["costs"]
	return int(costs[rank])

func can_upgrade_talent(talent_id: String) -> bool:
	if not is_talent_unlocked(talent_id):
		return false
	var cost := get_talent_next_cost(talent_id)
	return cost > 0 and valor_points >= cost

func can_upgrade_any_talent() -> bool:
	for t in TALENTS:
		if can_upgrade_talent(str(t["id"])):
			return true
	return false

func can_upgrade_any_talent_in_tree(tree_id: String) -> bool:
	for t in TALENTS:
		if str(t["tree"]) == tree_id and can_upgrade_talent(str(t["id"])):
			return true
	return false

func try_upgrade_talent(talent_id: String) -> bool:
	if not can_upgrade_talent(talent_id):
		return false
	var cost := get_talent_next_cost(talent_id)
	valor_points -= cost
	talent_ranks[talent_id] = get_talent_rank(talent_id) + 1
	save_progress()
	return true

func refund_tree_talents(tree_id: String) -> int:
	var refunded := 0
	for t in TALENTS:
		if str(t["tree"]) != tree_id:
			continue
		var tid: String = str(t["id"])
		var rank := get_talent_rank(tid)
		var costs: Array = t["costs"]
		for r in range(rank):
			if r < costs.size():
				refunded += int(costs[r])
		talent_ranks.erase(tid)
	if refunded > 0:
		valor_points += refunded
		save_progress()
	return refunded

func refund_all_talents() -> int:
	var refunded := 0
	for t in TALENTS:
		var tid: String = str(t["id"])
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
	return is_paragon_unlocked() and valor_points >= get_paragon_next_cost()

func try_upgrade_paragon(stat_id: String) -> bool:
	if not is_paragon_unlocked():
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

# ======================== v0.6 8 槽位装备、套装、金币与槽位强化 ========================

func _alloc_gear_uid() -> String:
	var uid := "g_%d" % next_gear_uid
	next_gear_uid += 1
	return uid

func _make_starter_item(slot: String) -> Dictionary:
	var meta: Dictionary = GEAR_SLOT_META[slot]
	return {
		"uid": _alloc_gear_uid(),
		"slot": slot,
		"rarity": "common",
		"ilvl": 1,
		"name": str(meta["starter_name"]),
		"affixes": [],
		"set_id": "",
		"legendary_id": "",
	}

func _ensure_equipped_gear_ready() -> void:
	for slot in GEAR_SLOTS:
		if not equipped_gear.has(slot) or not (equipped_gear[slot] is Dictionary) or (equipped_gear[slot] as Dictionary).is_empty():
			equipped_gear[slot] = _make_starter_item(slot)
		if not slot_enhancements.has(slot):
			slot_enhancements[slot] = 0

func _sync_equipped_legendary_ids() -> void:
	var w_item: Dictionary = equipped_gear.get("weapon", {})
	var t_item: Dictionary = equipped_gear.get("trinket", {})
	equipped_weapon_id = str(w_item.get("legendary_id", ""))
	equipped_trinket_id = str(t_item.get("legendary_id", ""))

static func get_rarity_info(rarity_id: String) -> Dictionary:
	return GEAR_RARITIES.get(rarity_id, GEAR_RARITIES["common"])

static func get_rarity_rank(rarity_id: String) -> int:
	return int(get_rarity_info(rarity_id).get("rank", 0))

static func get_affix_meta(affix_id: String) -> Dictionary:
	for a in GEAR_AFFIX_POOL:
		if str(a["id"]) == affix_id:
			return a
	return {}

func get_equipped_item(slot: String) -> Dictionary:
	_ensure_equipped_gear_ready()
	return equipped_gear[slot]

func get_slot_enhance_level(slot: String) -> int:
	return maxi(0, int(slot_enhancements.get(slot, 0)))

func get_slot_enhance_cost(slot: String) -> int:
	var lv := get_slot_enhance_level(slot)
	return 35 + lv * 28 + int(lv * lv * 2)

func can_enhance_slot(slot: String) -> bool:
	return GEAR_SLOT_META.has(slot) and gold >= get_slot_enhance_cost(slot)

func can_enhance_any_slot() -> bool:
	for slot in GEAR_SLOTS:
		if can_enhance_slot(slot):
			return true
	return false

func try_enhance_slot(slot: String) -> bool:
	if not can_enhance_slot(slot):
		return false
	gold -= get_slot_enhance_cost(slot)
	slot_enhancements[slot] = get_slot_enhance_level(slot) + 1
	save_progress()
	return true

func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount

func add_valor(amount: int) -> void:
	if amount <= 0:
		return
	valor_points += amount

func compute_item_stats(item: Dictionary, include_enhance: bool = true) -> Dictionary:
	var slot := str(item.get("slot", "weapon"))
	var meta: Dictionary = GEAR_SLOT_META.get(slot, GEAR_SLOT_META["weapon"])
	var rarity := str(item.get("rarity", "common"))
	var r_info := get_rarity_info(rarity)
	var ilvl := maxi(1, int(item.get("ilvl", 1)))
	var ilvl_mult := 1.0 + float(ilvl - 1) * 0.032
	var rarity_mult := float(r_info.get("mult", 1.0))
	var enh_lv := get_slot_enhance_level(slot) if include_enhance else 0
	var enh_mult := 1.0 + float(enh_lv) * 0.08
	var star_mult := 1.0
	var lid := str(item.get("legendary_id", ""))
	if lid != "":
		var st := maxi(1, get_legendary_stars(lid))
		star_mult = 1.0 + float(st - 1) * 0.07
	var total_mult := ilvl_mult * rarity_mult * enh_mult * star_mult
	return {
		"atk": float(meta["base_atk"]) * total_mult,
		"hp": float(meta["base_hp"]) * total_mult,
		"ilvl": ilvl,
		"enh_lv": enh_lv,
	}

func compute_item_power_score(item: Dictionary) -> float:
	var st := compute_item_stats(item, false)
	var affix_bonus := 0.0
	var affixes: Array = item.get("affixes", [])
	for af in affixes:
		if af is Dictionary:
			affix_bonus += float(af.get("val", 0.0)) * 2.2
	var set_bonus := 28.0 if str(item.get("set_id", "")) != "" else 0.0
	var leg_bonus := 45.0 if str(item.get("legendary_id", "")) != "" else 0.0
	return float(st["atk"]) * 8.0 + float(st["hp"]) * 0.9 + affix_bonus + set_bonus + leg_bonus

func get_item_salvage_gold(item: Dictionary) -> int:
	var ilvl := maxi(1, int(item.get("ilvl", 1)))
	var r_info := get_rarity_info(str(item.get("rarity", "common")))
	return int(round((12.0 + float(ilvl) * 2.8) * float(r_info.get("gold_mult", 1.0))))

func get_average_ilvl() -> int:
	_ensure_equipped_gear_ready()
	var sum_lv := 0
	for slot in GEAR_SLOTS:
		var it: Dictionary = equipped_gear[slot]
		sum_lv += maxi(1, int(it.get("ilvl", 1)))
	return int(round(float(sum_lv) / float(GEAR_SLOTS.size())))

func get_raw_set_counts() -> Dictionary:
	_ensure_equipped_gear_ready()
	var counts: Dictionary = {}
	for slot in GEAR_SLOTS:
		var it: Dictionary = equipped_gear[slot]
		var sid := str(it.get("set_id", ""))
		if sid != "" and GEAR_SETS.has(sid):
			counts[sid] = int(counts.get(sid, 0)) + 1
	return counts

func get_set_resonance_map() -> Dictionary:
	# 传奇套装共鸣：每件已穿戴传奇武装（武器/饰品）为主套装（物理穿戴 ≥2 件）提供 +1 套装件数共鸣（上限 7 件）
	# 彻底打通“双传奇 + 3/5/7 终局套装”的构筑闭环，优先共振对应亲和套装，否则共振件数最高的主套装
	var raw := get_raw_set_counts()
	var res_map: Dictionary = {}
	if raw.is_empty():
		return res_map
	for slot: String in ["weapon", "trinket"]:
		var eq: Dictionary = equipped_gear.get(slot, {})
		var lid := str(eq.get("legendary_id", ""))
		if lid == "":
			continue
		var l_info := get_legendary_by_id(lid)
		var aff_set := str(l_info.get("set_affinity", ""))
		var target_sid := ""
		if aff_set != "" and int(raw.get(aff_set, 0)) >= 2:
			target_sid = aff_set
		else:
			var best_cnt := 1
			for sid in raw.keys():
				var c := int(raw[sid])
				if c > best_cnt:
					best_cnt = c
					target_sid = str(sid)
		if target_sid != "":
			res_map[target_sid] = int(res_map.get(target_sid, 0)) + 1
	return res_map

func get_set_resonance_bonus(set_id: String) -> int:
	return int(get_set_resonance_map().get(set_id, 0))

func get_active_set_counts() -> Dictionary:
	var counts := get_raw_set_counts()
	var res_map := get_set_resonance_map()
	for sid in res_map.keys():
		if counts.has(sid):
			counts[sid] = mini(7, int(counts[sid]) + int(res_map[sid]))
	return counts

func get_set_count(set_id: String) -> int:
	var counts := get_active_set_counts()
	return int(counts.get(set_id, 0))

func has_set_bonus(set_id: String, piece_req: int) -> bool:
	return get_set_count(set_id) >= piece_req

func get_total_gear_bonuses() -> Dictionary:
	_ensure_equipped_gear_ready()
	var out := {
		"atk": 0.0,
		"hp": 0.0,
		"crit": 0.0,
		"crit_dmg": 0.0,
		"haste": 0.0,
		"lifesteal": 0.0,
		"rage_gain": 0.0,
		"exec_dmg": 0.0,
		"dr": 0.0,
		"move_spd": 0.0,
		"spin_dmg": 0.0,
		"reflect_dmg": 0.0,
		"leap_dmg": 0.0,
		"avg_ilvl": 1,
		"set_counts": {},
	}
	var sum_lv := 0
	for slot in GEAR_SLOTS:
		var it: Dictionary = equipped_gear[slot]
		var st := compute_item_stats(it, true)
		out["atk"] = float(out["atk"]) + float(st["atk"])
		out["hp"] = float(out["hp"]) + float(st["hp"])
		sum_lv += int(st["ilvl"])
		var affixes: Array = it.get("affixes", [])
		for af in affixes:
			if af is Dictionary:
				var aid := str(af.get("id", ""))
				if out.has(aid):
					out[aid] = float(out[aid]) + float(af.get("val", 0.0)) * 0.01
	out["dr"] = minf(0.42, float(out["dr"]))
	out["haste"] = minf(0.55, float(out["haste"]))
	out["move_spd"] = minf(0.35, float(out["move_spd"]))
	out["avg_ilvl"] = int(round(float(sum_lv) / float(GEAR_SLOTS.size())))
	out["set_counts"] = get_active_set_counts()
	return out

func _roll_affixes_for_item(rarity: String, ilvl: int, set_id: String = "", force_min_one: bool = false) -> Array[Dictionary]:
	var count := 0
	match rarity:
		"common":
			count = 0
		"uncommon":
			count = 1 if (force_min_one or randf() < 0.58) else 0
		"rare":
			count = 2 if randf() < 0.45 else 1
		"epic":
			count = 3 if randf() < 0.40 else 2
		"set":
			count = 3 if (ilvl >= 55 or randf() < 0.50) else 2
		"legendary":
			count = 2
	var out: Array[Dictionary] = []
	if count <= 0:
		return out
	var used: Array[String] = []
	var favs: Array = []
	if set_id != "" and GEAR_SETS.has(set_id):
		favs = GEAR_SETS[set_id]["fav_affixes"]
	var r_rank := get_rarity_rank(rarity)
	for i in range(count):
		var chosen_meta: Dictionary = {}
		if i < favs.size() and randf() < 0.78:
			var f_id := str(favs[i])
			if not used.has(f_id):
				chosen_meta = get_affix_meta(f_id)
		if chosen_meta.is_empty():
			var cands: Array[Dictionary] = []
			for a in GEAR_AFFIX_POOL:
				if not used.has(str(a["id"])):
					cands.append(a)
			if cands.is_empty():
				break
			chosen_meta = cands[randi() % cands.size()]
		var aid := str(chosen_meta["id"])
		used.append(aid)
		var raw_val := (float(chosen_meta["base"]) + float(ilvl) / 10.0 * float(chosen_meta["per_10"])) * (1.0 + float(r_rank) * 0.08) * randf_range(0.86, 1.15)
		var final_val := snappedf(clampf(raw_val, float(chosen_meta["base"]) * 0.8, float(chosen_meta["max_val"])), 0.1)
		out.append({"id": aid, "val": final_val})
	return out

func _pick_set_id_for_boss(boss_id: String) -> String:
	var matching: Array[String] = []
	for sid in GEAR_SETS.keys():
		if str(GEAR_SETS[sid]["boss_id"]) == boss_id:
			matching.append(str(sid))
	if not matching.is_empty() and randf() < 0.72:
		return matching[randi() % matching.size()]
	var all_ids := GEAR_SETS.keys()
	return str(all_ids[randi() % all_ids.size()])

func _pick_smart_set_slot(set_id: String) -> String:
	var owned_slots: Dictionary = {}
	for slot in GEAR_SLOTS:
		var eq: Dictionary = equipped_gear.get(slot, {})
		if str(eq.get("set_id", "")) == set_id:
			owned_slots[slot] = true
	for it in gear_bag:
		if str(it.get("set_id", "")) == set_id:
			owned_slots[str(it.get("slot", ""))] = true
	var missing: Array[String] = []
	for slot in GEAR_SLOTS:
		if not owned_slots.has(slot):
			missing.append(slot)
	if not missing.is_empty() and randf() < 0.72:
		return missing[randi() % missing.size()]
	return str(GEAR_SLOTS[randi() % GEAR_SLOTS.size()])

func _roll_rarity_for_drop(key_lv: int, source: String) -> String:
	var r := randf()
	if source == "boss":
		if key_lv <= 1:
			return "uncommon" if r < 0.72 else "rare"
		elif key_lv == 2:
			if r < 0.25: return "uncommon"
			if r < 0.80: return "rare"
			return "epic"
		elif key_lv == 3:
			if r < 0.25: return "rare"
			if r < 0.70: return "epic"
			return "set"
		elif key_lv <= 6:
			if r < 0.28: return "epic"
			if r < 0.72: return "set"
			return "legendary"
		else:
			if r < 0.18: return "epic"
			if r < 0.68: return "set"
			return "legendary"
	elif source == "elite":
		if key_lv <= 1:
			if r < 0.42: return "common"
			if r < 0.92: return "uncommon"
			return "rare"
		elif key_lv == 2:
			if r < 0.15: return "common"
			if r < 0.65: return "uncommon"
			if r < 0.95: return "rare"
			return "epic"
		elif key_lv == 3:
			if r < 0.28: return "uncommon"
			if r < 0.72: return "rare"
			if r < 0.94: return "epic"
			return "set"
		elif key_lv <= 6:
			if r < 0.12: return "uncommon"
			if r < 0.52: return "rare"
			if r < 0.86: return "epic"
			return "set"
		else:
			if r < 0.22: return "rare"
			if r < 0.70: return "epic"
			return "set"
	else:
		# 普通小怪低概率掉落，按层数平滑递进品质
		if key_lv <= 1:
			return "common" if r < 0.76 else "uncommon"
		elif key_lv == 2:
			if r < 0.42: return "common"
			if r < 0.88: return "uncommon"
			return "rare"
		elif key_lv == 3:
			if r < 0.18: return "common"
			if r < 0.62: return "uncommon"
			if r < 0.92: return "rare"
			if r < 0.98: return "epic"
			return "set"
		elif key_lv <= 6:
			if r < 0.06: return "common"
			if r < 0.34: return "uncommon"
			if r < 0.74: return "rare"
			if r < 0.93: return "epic"
			return "set"
		else:
			if r < 0.12: return "uncommon"
			if r < 0.50: return "rare"
			if r < 0.86: return "epic"
			return "set"

func _roll_drop_ilvl(key_lv: int, source: String, upgrade: int = 1) -> int:
	var center := maxi(1, key_lv) * 10
	if source == "boss":
		return maxi(8, center + randi_range(0, 4) + maxi(0, upgrade - 1) * 2)
	elif source == "elite":
		return maxi(4, center - 2 + randi_range(-1, 2))
	return maxi(2, center - 5 + randi_range(-2, 1))

func make_legendary_gear_item(leg_id: String, ilvl: int) -> Dictionary:
	var info := get_legendary_by_id(leg_id)
	var slot := str(info.get("slot", "weapon"))
	return {
		"uid": _alloc_gear_uid(),
		"slot": slot,
		"rarity": "legendary",
		"ilvl": maxi(1, ilvl),
		"name": str(info.get("name", "传奇武装")),
		"affixes": _roll_affixes_for_item("legendary", ilvl, "", true),
		"set_id": "",
		"legendary_id": leg_id,
	}

func roll_gear_item(key_lv: int, source: String, boss_id: String = "", upgrade: int = 1, force_first_boss_green: bool = false) -> Dictionary:
	var ilvl := _roll_drop_ilvl(key_lv, source, upgrade)
	var rarity := "uncommon" if force_first_boss_green else _roll_rarity_for_drop(key_lv, source)
	if force_first_boss_green:
		ilvl = clampi(8 + maxi(0, upgrade - 1) * 2, 8, 14)

	if rarity == "legendary":
		var l_drop := roll_boss_legendary_drop(key_lv, upgrade)
		var l_item: Dictionary = l_drop.get("item", LEGENDARIES[0])
		var lid := str(l_item["id"])
		legendary_ilvl[lid] = maxi(int(legendary_ilvl.get(lid, 0)), ilvl)
		var gear := make_legendary_gear_item(lid, ilvl)
		gear["is_new_legendary"] = bool(l_drop.get("is_new", false))
		gear["shards_gained"] = int(l_drop.get("shards_gained", 0))
		gear["converted_valor"] = int(l_drop.get("converted_valor", 0))
		return gear

	if rarity == "set":
		var sid := _pick_set_id_for_boss(boss_id)
		var s_meta: Dictionary = GEAR_SETS[sid]
		var slot := _pick_smart_set_slot(sid)
		return {
			"uid": _alloc_gear_uid(),
			"slot": slot,
			"rarity": "set",
			"ilvl": ilvl,
			"name": "%s · %s" % [str(s_meta["name"]), str(GEAR_SLOT_META[slot]["name"])],
			"affixes": _roll_affixes_for_item("set", ilvl, sid, true),
			"set_id": sid,
			"legendary_id": "",
		}

	var slot: String = str(GEAR_SLOTS[randi() % GEAR_SLOTS.size()])
	if force_first_boss_green:
		var first_slots: Array[String] = ["weapon", "weapon", "chest", "helm", "gloves"]
		slot = first_slots[randi() % first_slots.size()]
	var prefs: Array = GEAR_PREFIXES.get(rarity, GEAR_PREFIXES["common"])
	var pref := str(prefs[randi() % prefs.size()])
	var noun := str(GEAR_NOUNS.get(slot, "装备"))
	return {
		"uid": _alloc_gear_uid(),
		"slot": slot,
		"rarity": rarity,
		"ilvl": ilvl,
		"name": "%s%s" % [pref, noun],
		"affixes": _roll_affixes_for_item(rarity, ilvl, "", force_first_boss_green),
		"set_id": "",
		"legendary_id": "",
	}

func roll_boss_gear_drops(key_lv: int, upgrade: int, boss_id: String) -> Array[Dictionary]:
	var drops: Array[Dictionary] = []
	var is_first := (total_boss_kills == 0)
	total_boss_kills += 1
	if is_first:
		# 首个 Boss 100% 保底掉落绿色精良升级装（带词条）
		drops.append(roll_gear_item(key_lv, "boss", boss_id, upgrade, true))
		if upgrade >= 3:
			var extra := roll_gear_item(key_lv, "elite", boss_id, upgrade, false)
			if str(extra["rarity"]) == "rare":
				extra["rarity"] = "uncommon"
			drops.append(extra)
	else:
		drops.append(roll_gear_item(key_lv, "boss", boss_id, upgrade, false))
		if upgrade >= 2 or key_lv >= 3:
			drops.append(roll_gear_item(key_lv, "elite" if key_lv < 4 else "boss", boss_id, upgrade, false))
	save_progress()
	return drops

func is_item_upgrade_for_slot(item: Dictionary) -> bool:
	var slot := str(item.get("slot", "weapon"))
	var eq := get_equipped_item(slot)
	return compute_item_power_score(item) > compute_item_power_score(eq) + 0.5

func has_upgrade_in_bag_for_slot(slot: String) -> bool:
	var eq_score := compute_item_power_score(get_equipped_item(slot))
	for it in gear_bag:
		if str(it.get("slot", "")) == slot and compute_item_power_score(it) > eq_score + 0.5:
			return true
	return false

func has_any_gear_upgrade_in_bag() -> bool:
	for slot in GEAR_SLOTS:
		if has_upgrade_in_bag_for_slot(slot):
			return true
	return false

func add_dropped_gear(item: Dictionary) -> Dictionary:
	_ensure_equipped_gear_ready()
	var slot := str(item.get("slot", "weapon"))
	var eq := get_equipped_item(slot)
	var eq_ilvl := int(eq.get("ilvl", 1))
	var ilvl_diff := int(item.get("ilvl", 1)) - eq_ilvl
	var is_upg := is_item_upgrade_for_slot(item)
	var r_rank := get_rarity_rank(str(item.get("rarity", "common")))
	var is_special := (r_rank >= 4) # 套装与传奇永不自动拆解

	# 智能自动拆解：低于设定品质且非升级、非套装/传奇直接折算金币
	if auto_salvage_rank > 0 and not is_upg and not is_special and r_rank < auto_salvage_rank:
		var g_val := get_item_salvage_gold(item)
		gold += g_val
		save_progress()
		return {"status": "salvaged", "gold": g_val, "is_upgrade": false, "ilvl_diff": ilvl_diff, "item": item}

	# 背包满时自动拆解背包中最弱的非套装/非传奇散件腾出空间
	var overflow_gold := 0
	if gear_bag.size() >= GEAR_BAG_MAX:
		var weakest_idx := -1
		var weakest_score := INF
		for i in range(gear_bag.size()):
			var b_it: Dictionary = gear_bag[i]
			if get_rarity_rank(str(b_it.get("rarity", "common"))) >= 4:
				continue
			var sc := compute_item_power_score(b_it)
			if sc < weakest_score:
				weakest_score = sc
				weakest_idx = i
		if weakest_idx >= 0:
			overflow_gold = get_item_salvage_gold(gear_bag[weakest_idx])
			gold += overflow_gold
			unseen_gear_uids.erase(str(gear_bag[weakest_idx].get("uid", "")))
			gear_bag.remove_at(weakest_idx)
		else:
			var g_val := get_item_salvage_gold(item)
			gold += g_val
			save_progress()
			return {"status": "salvaged", "gold": g_val, "is_upgrade": is_upg, "ilvl_diff": ilvl_diff, "item": item}

	gear_bag.append(item)
	if is_upg or is_special:
		var uid := str(item.get("uid", ""))
		if uid != "" and not unseen_gear_uids.has(uid):
			unseen_gear_uids.append(uid)
	save_progress()
	return {"status": "bag", "gold": overflow_gold, "is_upgrade": is_upg, "ilvl_diff": ilvl_diff, "item": item}

func equip_bag_item(uid: String) -> bool:
	_ensure_equipped_gear_ready()
	var idx := -1
	for i in range(gear_bag.size()):
		if str(gear_bag[i].get("uid", "")) == uid:
			idx = i
			break
	if idx < 0:
		return false
	var new_item: Dictionary = gear_bag[idx]
	var slot := str(new_item.get("slot", "weapon"))
	var old_item: Dictionary = equipped_gear[slot]
	gear_bag.remove_at(idx)
	# 旧白装装等1直接丢弃不占背包，其余放回背包
	if not (str(old_item.get("rarity", "common")) == "common" and int(old_item.get("ilvl", 1)) <= 1):
		gear_bag.append(old_item)
	equipped_gear[slot] = new_item
	unseen_gear_uids.erase(uid)
	var lid := str(new_item.get("legendary_id", ""))
	if lid != "":
		unseen_legendaries.erase(lid)
	_sync_equipped_legendary_ids()
	save_progress()
	return true

func salvage_bag_item(uid: String) -> int:
	for i in range(gear_bag.size()):
		if str(gear_bag[i].get("uid", "")) == uid:
			var g_val := get_item_salvage_gold(gear_bag[i])
			gear_bag.remove_at(i)
			unseen_gear_uids.erase(uid)
			gold += g_val
			save_progress()
			return g_val
	return 0

func salvage_non_upgrades_in_bag() -> Dictionary:
	var kept: Array[Dictionary] = []
	var count := 0
	var earned := 0
	for it in gear_bag:
		var r_rank := get_rarity_rank(str(it.get("rarity", "common")))
		if r_rank >= 4 or is_item_upgrade_for_slot(it):
			kept.append(it)
		else:
			count += 1
			earned += get_item_salvage_gold(it)
			unseen_gear_uids.erase(str(it.get("uid", "")))
	gear_bag = kept
	gold += earned
	if count > 0:
		save_progress()
	return {"count": count, "gold": earned}

func auto_equip_best_gear() -> int:
	_ensure_equipped_gear_ready()
	var swapped := 0
	for slot in GEAR_SLOTS:
		var best_uid := ""
		var best_score := compute_item_power_score(equipped_gear[slot])
		for it in gear_bag:
			if str(it.get("slot", "")) != slot:
				continue
			var sc := compute_item_power_score(it)
			if sc > best_score + 0.5:
				best_score = sc
				best_uid = str(it.get("uid", ""))
		if best_uid != "":
			if equip_bag_item(best_uid):
				swapped += 1
	return swapped

func cycle_auto_salvage_rank() -> int:
	auto_salvage_rank = (auto_salvage_rank + 1) % 4
	save_progress()
	return auto_salvage_rank

func get_auto_salvage_label() -> String:
	match auto_salvage_rank:
		1: return "自动拆: 白装"
		2: return "自动拆: 白+绿"
		3: return "自动拆: 白绿蓝"
		_: return "自动拆: 关"

func has_unseen_gear() -> bool:
	return not unseen_gear_uids.is_empty() or has_any_gear_upgrade_in_bag()

func mark_gear_seen() -> void:
	if unseen_gear_uids.is_empty():
		return
	unseen_gear_uids.clear()
	save_progress()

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
		"gold": gold,
		"equipped_gear": equipped_gear,
		"gear_bag": gear_bag,
		"slot_enhancements": slot_enhancements,
		"auto_salvage_rank": auto_salvage_rank,
		"total_boss_kills": total_boss_kills,
		"next_gear_uid": next_gear_uid,
		"unseen_gear_uids": unseen_gear_uids,
		"valor_points": valor_points,
		"highest_key_cleared": highest_key_cleared,
		"current_key_level": current_key_level,
		"max_key_unlocked": max_key_unlocked,
		"audio_mode": audio_mode,
		"left_handed": left_handed,
		"best_times": best_times,
		"talent_schema_version": TALENT_SCHEMA_VERSION,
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

func reset_all_player_data() -> void:
	unlocked_legendaries.clear()
	unseen_legendaries.clear()
	legendary_ilvl.clear()
	legendary_stars.clear()
	legendary_shards.clear()
	selected_spec_id = "arms"
	equipped_weapon_id = ""
	equipped_trinket_id = ""
	gold = 0
	equipped_gear.clear()
	gear_bag.clear()
	slot_enhancements.clear()
	auto_salvage_rank = 0
	total_boss_kills = 0
	next_gear_uid = 1
	unseen_gear_uids.clear()
	valor_points = 45
	highest_key_cleared = 0
	current_key_level = 1
	max_key_unlocked = 1
	best_times.clear()
	talent_ranks.clear()
	paragon_ranks.clear()
	spec_boss_scores.clear()
	spec_best_keys.clear()
	career_stats.clear()
	unlocked_glyphs.clear()
	unseen_glyphs.clear()
	equipped_glyphs.clear()
	last_score_delta = 0
	last_unlocked_glyphs.clear()
	_ensure_equipped_gear_ready()
	_sync_equipped_legendary_ids()
	save_progress()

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
	selected_spec_id = str(data.get("selected_spec_id", selected_spec_id))
	valor_points = int(data.get("valor_points", valor_points))
	highest_key_cleared = int(data.get("highest_key_cleared", highest_key_cleared))
	current_key_level = maxi(1, int(data.get("current_key_level", maxi(1, highest_key_cleared))))
	var fallback_max := maxi(current_key_level, highest_key_cleared + 1 if highest_key_cleared > 0 else 1)
	max_key_unlocked = maxi(current_key_level, int(data.get("max_key_unlocked", fallback_max)))
	audio_mode = clampi(int(data.get("audio_mode", audio_mode)), 0, 3)
	left_handed = bool(data.get("left_handed", left_handed))
	if data.has("best_times") and data["best_times"] is Dictionary:
		best_times = data["best_times"]
	var saved_t_ver := int(data.get("talent_schema_version", 1))
	if data.has("talent_ranks") and data["talent_ranks"] is Dictionary:
		if saved_t_ver < TALENT_SCHEMA_VERSION:
			# 旧版 12 节点天赋树无损迁移：100% 返还已投入天赋点，供玩家自由体验全新 39 节点魔兽天赋树
			var legacy_refund := 0
			var old_ranks: Dictionary = data["talent_ranks"]
			for old_id in old_ranks.keys():
				var r := int(old_ranks.get(old_id, 0))
				if LEGACY_TALENT_COSTS.has(old_id):
					var c_arr: Array = LEGACY_TALENT_COSTS[old_id]
					for i in range(r):
						if i < c_arr.size():
							legacy_refund += int(c_arr[i])
			valor_points += legacy_refund
			if highest_key_cleared == 0 and valor_points < 45:
				valor_points = 45
			talent_ranks.clear()
		else:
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

	var has_new_gear_save := data.has("equipped_gear") and data["equipped_gear"] is Dictionary
	if has_new_gear_save:
		gold = maxi(0, int(data.get("gold", 0)))
		total_boss_kills = maxi(0, int(data.get("total_boss_kills", highest_key_cleared)))
		auto_salvage_rank = clampi(int(data.get("auto_salvage_rank", 0)), 0, 3)
		next_gear_uid = maxi(1, int(data.get("next_gear_uid", 1)))
		if data.has("slot_enhancements") and data["slot_enhancements"] is Dictionary:
			slot_enhancements = data["slot_enhancements"]
		equipped_gear = data["equipped_gear"]
		gear_bag.clear()
		if data.has("gear_bag") and data["gear_bag"] is Array:
			for it_val in data["gear_bag"]:
				if it_val is Dictionary:
					gear_bag.append(it_val)
		unseen_gear_uids.clear()
		if data.has("unseen_gear_uids") and data["unseen_gear_uids"] is Array:
			for u_val in data["unseen_gear_uids"]:
				unseen_gear_uids.append(str(u_val))
		if data.has("unlocked_legendaries") and data["unlocked_legendaries"] is Array:
			unlocked_legendaries.clear()
			for id_val in data["unlocked_legendaries"]:
				unlocked_legendaries.append(str(id_val))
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
	else:
		# 旧版存档平滑迁移：未通关玩家回到全身装等1白装起点；已通关老玩家保留已解锁传奇与历史进度
		equipped_gear.clear()
		gear_bag.clear()
		slot_enhancements.clear()
		_ensure_equipped_gear_ready()
		if highest_key_cleared > 0:
			total_boss_kills = highest_key_cleared
			gold = highest_key_cleared * 120
			if data.has("unlocked_legendaries") and data["unlocked_legendaries"] is Array:
				unlocked_legendaries.clear()
				for id_val in data["unlocked_legendaries"]:
					unlocked_legendaries.append(str(id_val))
			if data.has("legendary_ilvl") and data["legendary_ilvl"] is Dictionary:
				legendary_ilvl = data["legendary_ilvl"]
			if data.has("legendary_stars") and data["legendary_stars"] is Dictionary:
				legendary_stars = data["legendary_stars"]
			if data.has("legendary_shards") and data["legendary_shards"] is Dictionary:
				legendary_shards = data["legendary_shards"]
			var mig_ilvl := maxi(10, highest_key_cleared * 10)
			var old_w := str(data.get("equipped_weapon_id", ""))
			var old_t := str(data.get("equipped_trinket_id", ""))
			if old_w != "" and unlocked_legendaries.has(old_w) and not get_legendary_by_id(old_w).is_empty():
				equipped_gear["weapon"] = make_legendary_gear_item(old_w, mig_ilvl)
			if old_t != "" and unlocked_legendaries.has(old_t) and not get_legendary_by_id(old_t).is_empty():
				equipped_gear["trinket"] = make_legendary_gear_item(old_t, mig_ilvl)
		else:
			unlocked_legendaries.clear()
			unseen_legendaries.clear()
			legendary_ilvl.clear()
			legendary_stars.clear()
			legendary_shards.clear()
			total_boss_kills = 0
			gold = 0

	_ensure_equipped_gear_ready()
	_sync_equipped_legendary_ids()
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

func detect_preferred_archetype() -> String:
	# 优先按已穿戴套装推断核心构筑流派，其次传奇武器/饰品，再次当前专精
	var sets := get_active_set_counts()
	var best_sid := ""
	var best_cnt := 1
	for sid in sets.keys():
		var c := int(sets[sid])
		if c > best_cnt:
			best_cnt = c
			best_sid = str(sid)
	if best_sid != "" and GEAR_SETS.has(best_sid):
		return str(GEAR_SETS[best_sid].get("archetype", "execute"))
	if equipped_weapon_id == "earthshaker":
		return "slam"
	if equipped_trinket_id == "bulwark_azzinoth":
		return "reflect"
	if equipped_weapon_id == "shadowmourne" or equipped_trinket_id == "grim_toll":
		return "execute"
	if equipped_weapon_id == "thunderfury" or equipped_trinket_id == "deathbringers_will":
		return "whirlwind"
	match selected_spec_id:
		"fury":
			return "whirlwind"
		"prot":
			return "reflect"
		_:
			return "execute"

static func pick_random_anima(owned_ids: Array[String], count: int = 3, preferred_arch: String = "") -> Array[Dictionary]:
	var pref_pool: Array[Dictionary] = []
	var other_pool: Array[Dictionary] = []
	for item in ANIMA_POWERS:
		if owned_ids.has(item["id"]):
			continue
		if preferred_arch != "" and str(item.get("archetype", "")) == preferred_arch:
			pref_pool.append(item)
		else:
			other_pool.append(item)
	pref_pool.shuffle()
	other_pool.shuffle()
	var result: Array[Dictionary] = []
	# 保底给出 1 枚当前流派核心联动心能，其余从全池自由组合，兼顾 BD 成形与肉鸽变化
	if not pref_pool.is_empty() and count > 0:
		result.append(pref_pool.pop_front())
	var rest: Array[Dictionary] = []
	rest.append_array(pref_pool)
	rest.append_array(other_pool)
	rest.shuffle()
	for item in rest:
		if result.size() >= count:
			break
		result.append(item)
	result.shuffle()
	return result

static func get_anima_by_id(anima_id: String) -> Dictionary:
	for item in ANIMA_POWERS:
		if item["id"] == anima_id:
			return item
	return {}

# ======================== v0.12 分岔地牢门廊 & 特殊机制房 ========================

const ROOM_ARCHETYPES := {
	"vanguard": {
		"id": "vanguard",
		"name": "前厅迎敌",
		"short_name": "前厅",
		"icon_glyph": "战",
		"tag": "热身连战",
		"reward_hint": "2波常规敌军 · 开启分岔双门",
		"color": Color(0.76, 0.84, 0.96),
		"floor_tint": Color(0.94, 0.95, 1.04),
		"torch_color": Color(1.0, 0.62, 0.26),
		"half_width_delta": 0.0,
		"shape": "rect",
	},
	"goblin": {
		"id": "goblin",
		"name": "财宝地精库",
		"short_name": "地精",
		"icon_glyph": "宝",
		"tag": "12秒追杀",
		"reward_hint": "狂爆金币雨 · 截杀必掉高品装备+15天赋点",
		"color": Color(1.0, 0.84, 0.24),
		"floor_tint": Color(1.06, 0.98, 0.84),
		"torch_color": Color(1.0, 0.82, 0.26),
		"half_width_delta": -6.0,
		"shape": "vault",
	},
	"crystal": {
		"id": "crystal",
		"name": "邪能水晶阵",
		"short_name": "水晶",
		"icon_glyph": "晶",
		"tag": "切柱破盾",
		"reward_hint": "大跳/冲锋拆双柱破防 · 必掉装备+18天赋点",
		"color": Color(0.32, 0.96, 0.56),
		"floor_tint": Color(0.84, 1.04, 0.90),
		"torch_color": Color(0.34, 0.96, 0.52),
		"half_width_delta": 8.0,
		"shape": "sanctum",
	},
	"horde": {
		"id": "horde",
		"name": "嗜血骷髅潮",
		"short_name": "骨潮",
		"icon_glyph": "潮",
		"tag": "12秒割草",
		"reward_hint": "脆皮狂骨狂刷连击 · 按击杀爆金币与装备",
		"color": Color(1.0, 0.34, 0.26),
		"floor_tint": Color(1.06, 0.86, 0.88),
		"torch_color": Color(1.0, 0.32, 0.22),
		"half_width_delta": 14.0,
		"shape": "arena",
	},
	"altar": {
		"id": "altar",
		"name": "暗影血契坛",
		"short_name": "祭坛",
		"icon_glyph": "坛",
		"tag": "风险休整",
		"reward_hint": "零战斗休整 · 血祭换巨额增伤或圣光回血",
		"color": Color(0.76, 0.44, 1.0),
		"floor_tint": Color(0.92, 0.86, 1.08),
		"torch_color": Color(0.76, 0.40, 1.0),
		"half_width_delta": -10.0,
		"shape": "altar",
	},
	"elite": {
		"id": "elite",
		"name": "角斗精英厅",
		"short_name": "精英",
		"icon_glyph": "英",
		"tag": "双精英战",
		"reward_hint": "硬核双精英对决 · 必掉高品装备+24天赋点",
		"color": Color(1.0, 0.58, 0.18),
		"floor_tint": Color(1.05, 0.92, 0.84),
		"torch_color": Color(1.0, 0.54, 0.18),
		"half_width_delta": 16.0,
		"shape": "arena",
	},
	"boss": {
		"id": "boss",
		"name": "首领王座",
		"short_name": "首领",
		"icon_glyph": "王",
		"tag": "大秘境决战",
		"reward_hint": "击杀守关首领 · 升层并爆海量战利品",
		"color": Color(1.0, 0.26, 0.26),
		"floor_tint": Color(1.04, 0.86, 0.88),
		"torch_color": Color(1.0, 0.36, 0.22),
		"half_width_delta": 10.0,
		"shape": "boss",
	},
}

const DARK_PACTS := [
	{
		"id": "blood_fury",
		"name": "血祭狂怒",
		"cost_label": "-20% 当前生命",
		"short": "本局攻击 +24% · 暴击 +10%",
		"color": Color(1.0, 0.30, 0.34),
		"is_safe": false,
	},
	{
		"id": "storm_pact",
		"name": "风暴契约",
		"cost_label": "-15% 当前生命",
		"short": "大风车范围 +35% · 冷却 -18%",
		"color": Color(0.76, 0.44, 1.0),
		"is_safe": false,
	},
	{
		"id": "light_rest",
		"name": "圣光休整",
		"cost_label": "零代价 · 安全",
		"short": "回 45% 血 · 满怒 +35 金币",
		"color": Color(0.36, 0.96, 0.62),
		"is_safe": true,
	},
]

static func get_room_archetype(type_id: String) -> Dictionary:
	return ROOM_ARCHETYPES.get(type_id, ROOM_ARCHETYPES["vanguard"])

static func get_dark_pact_by_id(pact_id: String) -> Dictionary:
	for p in DARK_PACTS:
		if str(p["id"]) == pact_id:
			return p
	return DARK_PACTS[2]

static func roll_branch_pair(_next_room_idx: int, used_types: Array[String], prev_type: String = "") -> Array[Dictionary]:
	# 始终给出 2 扇截然不同的分岔门，不重复本局已进入过的特殊房型
	var special_pool: Array[String] = ["goblin", "crystal", "horde"]
	var avail_special: Array[String] = []
	for t in special_pool:
		if not used_types.has(t):
			avail_special.append(t)
	var avail_all: Array[String] = []
	for t in ["goblin", "crystal", "horde", "elite", "altar"]:
		if used_types.has(t):
			continue
		# 避免连续两房都刷出无战斗祭坛
		if t == "altar" and prev_type == "altar":
			continue
		avail_all.append(t)

	avail_special.shuffle()
	avail_all.shuffle()

	var picked: Array[String] = []
	# 优先保底至少 1 扇高辨识度机制房（地精 / 邪能水晶 / 骷髅潮）
	if not avail_special.is_empty():
		picked.append(avail_special[0])
	for t in avail_all:
		if picked.size() >= 2:
			break
		if not picked.has(t):
			picked.append(t)
	# 兜底防止池空
	for fallback in ["goblin", "crystal", "horde", "elite"]:
		if picked.size() >= 2:
			break
		if not picked.has(fallback):
			picked.append(fallback)
	if randf() < 0.5 and picked.size() >= 2:
		var tmp := picked[0]
		picked[0] = picked[1]
		picked[1] = tmp
	var out: Array[Dictionary] = []
	for tid in picked:
		out.append(get_room_archetype(tid))
	return out

