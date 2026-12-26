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

func _ready() -> void:
	load_progress()

func get_talent_rank(talent_id: String) -> int:
	return int(talent_ranks.get(talent_id, 0))

func get_spent_talent_points() -> int:
	var total := 0
	for v in talent_ranks.values():
		total += int(v)
	return total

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

func record_run_result(victory: bool, key_lv: int, upgrade: int, room_reached: int, elapsed: float) -> int:
	var earned := 0
	if victory:
		earned = 25 + key_lv * 18 + upgrade * 12
		highest_key_cleared = maxi(highest_key_cleared, key_lv)
		max_key_unlocked = maxi(max_key_unlocked, key_lv + upgrade)
		current_key_level = maxi(current_key_level, key_lv + upgrade)
		var k := str(key_lv)
		if not best_times.has(k) or elapsed < float(best_times[k]):
			best_times[k] = elapsed
	else:
		earned = maxi(8, room_reached * 10 + key_lv * 4)
	valor_points += earned
	save_progress()
	return earned

func unlock_random_locked_legendary() -> Dictionary:
	var locked: Array[Dictionary] = []
	for item in LEGENDARIES:
		if not unlocked_legendaries.has(item["id"]):
			locked.append(item)
	if locked.is_empty():
		return {}
	locked.shuffle()
	var drop: Dictionary = locked[0]
	var drop_id: String = str(drop["id"])
	unlocked_legendaries.append(drop_id)
	if not unseen_legendaries.has(drop_id):
		unseen_legendaries.append(drop_id)
	save_progress()
	return drop

func save_progress() -> void:
	var payload := {
		"unlocked_legendaries": unlocked_legendaries,
		"unseen_legendaries": unseen_legendaries,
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

static func get_affix_for_key(key_level: int) -> Dictionary:
	if key_level <= 1:
		return {
			"id": "none",
			"name": "常规",
			"desc": "标准大秘境强度，熟悉战士循环。",
			"color": Color(0.75, 0.80, 0.88),
		}
	var cycle := (key_level - 2) % 5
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
		2:
			return {
				"id": "volcanic",
				"name": "火山",
				"desc": "战斗中周期性在战士脚下生成火山红圈，逼迫走位或大跳。",
				"color": Color(1.0, 0.45, 0.14),
			}
		3:
			return {
				"id": "bolstering",
				"name": "激励",
				"desc": "非 Boss 敌人阵亡会强化周围友军伤害与体型，推荐均匀群攻收割。",
				"color": Color(0.96, 0.62, 0.20),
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
