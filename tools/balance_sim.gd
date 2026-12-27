extends Node

## Warrior Rush 自动化通关与 DPS 统计压测工具 (Godot 4.8 Headless)
## 支持量化 3 专精 (arms / fury / prot) × 4 主流流派 (旋风割草 / 斩杀连环 / 盾反反伤 / 裂地轰炸)
## 在 M+1 / M+5 / M+10 / M+15 与 3 大 Boss 战术博弈下的通关率、耗时、有效 DPS、Boss DPS、伤害构成、联动触发与生存底线。
##
## 用法示例：
##   godot --headless --path . res://tools/balance_sim.tscn -- --mode=full --json=/tmp/sim_report.json
##   godot --headless --path . res://tools/balance_sim.tscn -- --mode=bd --runs=6
##   godot --headless --path . res://tools/balance_sim.tscn -- --mode=boss --runs=6

const SIM_DT := 0.05 # 20Hz 固定步长
const MAX_RUN_TIME := 220.0

const SPECS: Array[String] = ["arms", "fury", "prot"]
const BUILD_ARCHETYPES: Array[String] = ["whirlwind", "execute", "reflect", "slam"]

const BUILD_PROFILES := {
	"whirlwind": {
		"label": "旋风割草",
		"set_pref": "whirlwind_set",
		"leg_wep": "thunderfury",
		"leg_trk": "deathbringers_will",
		"anima_prefs": ["whirlwind"],
		"glyphs": [
			["bladestorm", "bs_bloodspin"],
			["charge", "charge_thunder"],
			["leap", "leap_quake"],
			["reflect", "reflect_bastion"],
		],
		"talents": [
			"cruelty", "flurry", "enraged_regen", "whirlwind_power", "whirlwind_overload",
			"whirlwind_fury", "whirlwind_duration", "whirlwind_leap_cdr", "anger_management",
			"bloodbath", "avatar_extend", "avatar_waves", "titan_fury",
			"mortal_mastery", "charge_haste", "charge_interrupt", "charge_sunder", "charge_shield_break",
			"toughness", "reflect_perfect", "reflect_stagger", "iron_wall",
		],
		"sig_keys": ["bladestorm", "set_proc", "leg_proc"],
		"sig_min_pct": 28.0,
	},
	"execute": {
		"label": "斩杀连环",
		"set_pref": "executioner_set",
		"leg_wep": "shadowmourne",
		"leg_trk": "grim_toll",
		"anima_prefs": ["execute"],
		"glyphs": [
			["leap", "leap_wind"],
			["bladestorm", "bs_sunder"],
			["charge", "charge_momentum"],
			["reflect", "reflect_bastion"],
		],
		"talents": [
			"mortal_mastery", "war_ready", "charge_haste", "deep_wounds", "charge_interrupt",
			"charge_sunder", "charge_interrupt_mastery", "charge_shield_break", "execute_power",
			"sudden_death", "execute_threshold", "execute_chain_cdr", "double_time",
			"cruelty", "enraged_regen", "whirlwind_overload", "bloodbath",
			"toughness", "reflect_perfect", "reflect_stagger",
		],
		"sig_keys": ["execute", "bleed", "set_proc", "leg_proc"],
		"sig_min_pct": 30.0,
	},
	"reflect": {
		"label": "盾反反伤",
		"set_pref": "bulwark_set",
		"leg_wep": "thunderfury",
		"leg_trk": "bulwark_azzinoth",
		"anima_prefs": ["reflect", "execute"],
		"glyphs": [
			["reflect", "reflect_shock"],
			["charge", "charge_momentum"],
			["bladestorm", "bs_bloodspin"],
			["leap", "leap_quake"],
		],
		"talents": [
			"toughness", "iron_wall", "reflect_perfect", "reflect_stagger", "shield_barrier",
			"spell_mastery", "reflect_cd", "reflect_thorns", "last_stand",
			"leap_cooldown", "leap_impact", "bounding_stride",
			"mortal_mastery", "charge_haste", "charge_interrupt", "charge_sunder", "charge_shield_break",
			"enraged_regen", "cruelty",
		],
		"sig_keys": ["reflect", "set_proc"],
		"sig_min_pct": 20.0,
	},
	"slam": {
		"label": "裂地轰炸",
		"set_pref": "quake_set",
		"fallback_set": "executioner_set",
		"leg_wep": "earthshaker",
		"leg_trk": "deathbringers_will",
		"anima_prefs": ["slam"],
		"glyphs": [
			["leap", "leap_quake"],
			["charge", "charge_thunder"],
			["bladestorm", "bs_sunder"],
			["reflect", "reflect_bastion"],
		],
		"talents": [
			"toughness", "iron_wall", "leap_cooldown", "leap_impact", "bounding_stride", "leap_stun",
			"reflect_perfect", "reflect_stagger",
			"mortal_mastery", "war_ready", "charge_haste", "charge_interrupt", "charge_sunder",
			"charge_shield_break", "double_time",
			"cruelty", "enraged_regen", "whirlwind_overload", "whirlwind_leap_cdr", "bloodbath",
		],
		"sig_keys": ["leap", "charge", "set_proc", "leg_proc"],
		"sig_min_pct": 26.0,
	},
}

var _arena: CombatArena = null
var _pending_anima_options: Array = []
var _pending_pacts: Array = []
var _mode: String = "full"
var _runs_override: int = 0
var _json_out_path: String = ""
var _report: Dictionary = {
	"tiers": [],
	"bd_matrix": [],
	"boss_tactics": [],
	"first_5min": [],
	"diagnostics": [],
}

func _ready() -> void:
	_parse_args()
	call_deferred("_run_suite")

func _parse_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):
			_mode = arg.substr(7).strip_edges().to_lower()
		elif arg.begins_with("--runs="):
			_runs_override = maxi(1, int(arg.substr(7)))
		elif arg.begins_with("--json="):
			_json_out_path = arg.substr(7).strip_edges()

func _setup_arena() -> void:
	_arena = CombatArena.new()
	_arena.name = "SimArena"
	add_child(_arena)
	_arena.set_process(false)
	_arena.anima_choice_requested.connect(func(opts: Array, _h: String, _s: String):
		_pending_anima_options = opts.duplicate()
	)
	_arena.altar_pact_requested.connect(func(pacts: Array):
		_pending_pacts = pacts.duplicate()
	)

func _default_arch_for_spec(spec_id: String) -> String:
	match spec_id:
		"arms":
			return "execute"
		"fury":
			return "whirlwind"
		"prot":
			return "reflect"
		_:
			return "execute"

func _resolve_set_for_arch(arch_id: String) -> String:
	var prof: Dictionary = BUILD_PROFILES.get(arch_id, BUILD_PROFILES["execute"])
	var pref := str(prof.get("set_pref", "executioner_set"))
	if GameData.GEAR_SETS.has(pref):
		return pref
	return str(prof.get("fallback_set", "executioner_set"))

func _make_sim_gear(slot: String, rarity: String, ilvl: int, set_id: String) -> Dictionary:
	return {
		"uid": "sim_%s_%d_%d" % [slot, ilvl, randi() % 99999],
		"slot": slot,
		"rarity": rarity,
		"ilvl": ilvl,
		"name": "模拟%s" % slot,
		"affixes": GameData._roll_affixes_for_item(rarity, ilvl, set_id, true),
		"set_id": set_id,
		"legendary_id": "",
	}

func _allocate_talents_for_build(spec_id: String, arch_id: String, points: int) -> void:
	GameData.valor_points = 99999
	var prof: Dictionary = BUILD_PROFILES.get(arch_id, BUILD_PROFILES["execute"])
	var pref_talents: Array = prof.get("talents", [])
	var spent := 0
	var guard := 0
	# 先按流派核心节点顺序逐层解锁并升满，保证关键机制天赋优先就位
	while spent < points and guard < 240:
		guard += 1
		var progressed := false
		for tid_v in pref_talents:
			if spent >= points:
				break
			var tid := str(tid_v)
			if GameData.can_upgrade_talent(tid) and GameData.try_upgrade_talent(tid):
				spent += 1
				progressed = true
		if not progressed:
			break
	# 剩余点数按本系优先补齐
	var tree_order: Array[String] = [spec_id, "arms", "fury", "prot"]
	guard = 0
	while spent < points and guard < 200:
		guard += 1
		var progressed := false
		for tree_id in tree_order:
			for t in GameData.TALENTS:
				if spent >= points:
					break
				if str(t["tree"]) != tree_id:
					continue
				var tid := str(t["id"])
				if GameData.can_upgrade_talent(tid) and GameData.try_upgrade_talent(tid):
					spent += 1
					progressed = true
		if not progressed:
			break
	GameData.valor_points = 0

func _equip_build_glyphs(arch_id: String, count: int) -> void:
	var prof: Dictionary = BUILD_PROFILES.get(arch_id, BUILD_PROFILES["execute"])
	var picks: Array = prof.get("glyphs", [])
	for i in range(mini(count, picks.size())):
		var pair: Array = picks[i]
		var slot := str(pair[0])
		var gid := str(pair[1])
		if not GameData.unlocked_glyphs.has(gid):
			GameData.unlocked_glyphs.append(gid)
		GameData.equipped_glyphs[slot] = gid

func _build_gear_for_tier(tier: String, spec_id: String, arch_id: String = "") -> void:
	var eff_arch := arch_id if arch_id != "" else _default_arch_for_spec(spec_id)
	var prof: Dictionary = BUILD_PROFILES.get(eff_arch, BUILD_PROFILES["execute"])
	var set_pref := _resolve_set_for_arch(eff_arch)
	var leg_wep := str(prof.get("leg_wep", "shadowmourne"))
	var leg_trk := str(prof.get("leg_trk", "grim_toll"))

	GameData.reset_all_player_data()
	GameData.selected_spec_id = spec_id

	match tier:
		"m1":
			# 全新开局：全身白装 Lv.1、+0 强化、0 天赋、0 传奇（精准复刻首局体验）
			pass
		"m5":
			# 前中期：M+5 蓝/紫混穿 Lv.44、+3 强化、16 点关键天赋
			var rarities: Array[String] = ["epic", "rare", "rare", "epic", "rare", "rare", "rare", "epic"]
			for i in range(GameData.GEAR_SLOTS.size()):
				var sl: String = GameData.GEAR_SLOTS[i]
				GameData.equipped_gear[sl] = _make_sim_gear(sl, rarities[i], 44, "")
				GameData.slot_enhancements[sl] = 3
			_allocate_talents_for_build(spec_id, eff_arch, 16)
		"m10":
			# 中后期：M+10 3 件套装 + 2★ 双传奇 Lv.92、+6 强化、28 点天赋、2 枚铭文
			var set_slots: Array[String] = ["helm", "shoulder", "chest"]
			for sl in GameData.GEAR_SLOTS:
				if sl == "weapon":
					GameData.unlocked_legendaries.append(leg_wep)
					GameData.legendary_stars[leg_wep] = 2
					GameData.equipped_gear[sl] = GameData.make_legendary_gear_item(leg_wep, 94)
					GameData.equipped_weapon_id = leg_wep
				elif sl == "trinket":
					GameData.unlocked_legendaries.append(leg_trk)
					GameData.legendary_stars[leg_trk] = 2
					GameData.equipped_gear[sl] = GameData.make_legendary_gear_item(leg_trk, 92)
					GameData.equipped_trinket_id = leg_trk
				elif set_slots.has(sl):
					GameData.equipped_gear[sl] = _make_sim_gear(sl, "set", 92, set_pref)
				else:
					GameData.equipped_gear[sl] = _make_sim_gear(sl, "epic", 90, "")
				GameData.slot_enhancements[sl] = 6
			_allocate_talents_for_build(spec_id, eff_arch, 28)
			_equip_build_glyphs(eff_arch, 2)
		"m15":
			# 终局冲层（三词缀）：6 件套位全穿本流派套装 + 双 4★ 传奇 Lv.144、+10 强化、42 点天赋、巅峰 12 级、全 4 铭文
			for sl in GameData.GEAR_SLOTS:
				if sl == "weapon":
					GameData.unlocked_legendaries.append(leg_wep)
					GameData.legendary_stars[leg_wep] = 4
					GameData.equipped_gear[sl] = GameData.make_legendary_gear_item(leg_wep, 146)
					GameData.equipped_weapon_id = leg_wep
				elif sl == "trinket":
					GameData.unlocked_legendaries.append(leg_trk)
					GameData.legendary_stars[leg_trk] = 4
					GameData.equipped_gear[sl] = GameData.make_legendary_gear_item(leg_trk, 144)
					GameData.equipped_trinket_id = leg_trk
				else:
					GameData.equipped_gear[sl] = _make_sim_gear(sl, "set", 144, set_pref)
				GameData.slot_enhancements[sl] = 10
			_allocate_talents_for_build(spec_id, eff_arch, 42)
			GameData.paragon_ranks["atk"] = 4
			GameData.paragon_ranks["hp"] = 3
			GameData.paragon_ranks["crit"] = 3
			GameData.paragon_ranks["cdr"] = 2
			_equip_build_glyphs(eff_arch, 4)

func _pick_best_anima(arch_id: String, opts: Array) -> String:
	if opts.is_empty():
		return ""
	var prof: Dictionary = BUILD_PROFILES.get(arch_id, BUILD_PROFILES["execute"])
	var prefs: Array = prof.get("anima_prefs", ["execute"])
	for pref_arch in prefs:
		for o in opts:
			if o is Dictionary and str(o.get("archetype", "")) == str(pref_arch):
				return str(o.get("id", ""))
	return str(opts[0].get("id", ""))

func _compute_safe_leap_dodge_dest() -> Vector2:
	var a := _arena
	var w := a.warrior
	var hw := a.get_current_room_half_width()
	var best_pt := w.pos
	var best_score := -INF
	var alive := a._get_alive_enemies()
	var nearest := a._find_nearest_enemy(w.pos, alive)
	for i in range(12):
		var ang := float(i) * (TAU / 12.0)
		for dist_r: float in [95.0, 145.0, 200.0]:
			var cand := w.pos + Vector2(cos(ang), sin(ang)) * dist_r
			cand.x = clampf(cand.x, a.room_center_x - hw + 28.0, a.room_center_x + hw - 28.0)
			cand.y = clampf(cand.y, a.room_center_y - 235.0, a.room_center_y + 235.0)
			if a._is_point_in_danger(cand, 12.0):
				continue
			var score := 100.0
			if nearest != null:
				var d_n := cand.distance_to(nearest.pos)
				# 既能脱离危险圈又尽量落到敌侧近战位继续输出续航
				score -= absf(d_n - 72.0) * 0.55
			if score > best_score:
				best_score = score
				best_pt = cand
	return best_pt

func _bot_decide(spec_id: String, arch_id: String, bot_cfg: Dictionary) -> void:
	var a := _arena
	var w := a.warrior
	var parry_skill := float(bot_cfg.get("parry_skill", 0.72))
	var use_interrupt := bool(bot_cfg.get("use_interrupt", true))
	var use_dodge := bool(bot_cfg.get("use_dodge", true))

	if a.phase == CombatArena.RunPhase.ANIMA_SELECT:
		if not _pending_anima_options.is_empty():
			var aid := _pick_best_anima(arch_id, _pending_anima_options)
			_pending_anima_options.clear()
			a.apply_selected_anima(aid)
		return
	if a.phase == CombatArena.RunPhase.GATE_SELECT:
		a.choose_branch_gate(randi() % 2, false)
		return
	if a.altar_waiting and not _pending_pacts.is_empty():
		var hp_r := w.hp / maxf(1.0, w.max_hp)
		var chosen := "light_rest" if hp_r < 0.66 else ("storm_pact" if (arch_id == "whirlwind" or arch_id == "reflect" or arch_id == "slam") else "blood_fury")
		_pending_pacts.clear()
		a.apply_dark_pact(chosen)
		return
	if a.phase != CombatArena.RunPhase.FIGHTING or w.state == WarriorEntity.State.DEAD:
		return

	var alive := a._get_alive_enemies()
	var active_boss := a.get_active_boss()

	# 1. 斩杀亮起立刻释放（斩杀流绝对最高优先级）
	if a.can_use_execute():
		a.try_execute(false)
		return

	# 2. 高危窗口精准盾反（盾反流额外更积极抓取近战/法术/重劈窗口）
	if w.reflect_cd <= 0.0 and not w.is_reflecting():
		var opt_win := a.is_reflect_window_optimal()
		if opt_win:
			var eff_parry := clampf(parry_skill + (0.14 if arch_id == "reflect" else 0.0), 0.0, 0.96) if parry_skill > 0.0 else 0.0
			if eff_parry > 0.0 and randf() < eff_parry:
				a.try_reflect(false)
				return
		elif arch_id == "reflect" and parry_skill >= 0.5 and not alive.is_empty():
			# 盾反流在近身遭遇 ≥1 敌近战起手时主动开盾反触发复仇盾猛/荆棘反伤
			var close_attackers := 0
			for e in alive:
				if e.attack_windup_pending and e.attack_windup <= 0.35 and w.pos.distance_to(e.pos) <= e.attack_range + w.get_current_radius() + 36.0:
					close_attackers += 1
			if close_attackers >= 1 and randf() < parry_skill * 0.85:
				a.try_reflect(false)
				return

	# 3. 站在红圈/火山/毒池危险区内时，精准拖拽大跳落到安全区触发「身法闪避!」
	if use_dodge and a.can_use_leap() and a._is_point_in_danger(w.pos, 6.0):
		var safe_pt := _compute_safe_leap_dodge_dest()
		a.is_aiming_leap = true
		a.leap_aim_canceled = false
		a.leap_aim_world_pos = safe_pt
		a.commit_leap(true, false)
		return

	# 4. 冲锋：优先打断读条 / 破盾 / 裂地流先铺灼热路径 / 远距接敌（打 Boss 时战术玩家保留 1 层冲锋用于读条打断）
	var need_charge := false
	var boss_casting_int := false
	for e in alive:
		if use_interrupt and e.is_casting and e.cast_interruptible and GameData.has_talent("charge_interrupt"):
			need_charge = true
			if e.archetype == EnemyEntity.Archetype.BOSS:
				boss_casting_int = true
			break
		if e.has_frontal_shield() and GameData.has_talent("charge_shield_break"):
			need_charge = true
			break
	var hold_charge_for_boss := (use_interrupt and active_boss != null and GameData.has_talent("charge_interrupt") and w.charge_charges <= 1 and not boss_casting_int and active_boss.special_cd < 2.2 and active_boss.hp_ratio() > 0.22)
	if not need_charge and not alive.is_empty() and not hold_charge_for_boss:
		var nearest := a._find_nearest_enemy(w.pos, alive)
		if nearest != null and w.pos.distance_to(nearest.pos) > 125.0:
			need_charge = true
		elif arch_id == "slam" and a.can_use_leap():
			# 裂地流在起跳前先冲锋铺熔岩路径再落地引爆
			need_charge = true
		elif w.rage < 55.0:
			need_charge = true
	if need_charge and w.can_charge():
		a.try_charge(false)
		return

	# 5. 裂地流优先把大跳当核心爆发砸进怪堆（支持陨石天降拉距/引爆熔岩路径）
	if arch_id == "slam" and a.can_use_leap() and not alive.is_empty():
		a.commit_leap(false, false)
		return

	# 6. 大风车：过载(≥80怒) 或 身边 ≥2怪 或 Boss 战爆发（旋风流最积极）
	if w.bladestorm_cd <= 0.0 and w.state != WarriorEntity.State.BLADESTORM:
		var near_cnt := 0
		var has_boss := false
		for e in alive:
			if w.pos.distance_to(e.pos) <= w.get_bladestorm_radius() + 35.0:
				near_cnt += 1
			if e.archetype == EnemyEntity.Archetype.BOSS:
				has_boss = true
		var want_bs := (w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD) or near_cnt >= 2 or (has_boss and near_cnt >= 1) or (arch_id == "whirlwind" and near_cnt >= 1)
		if want_bs:
			a.try_bladestorm(false)
			return

	# 7. 大跳常规进攻（就绪且场上无危险圈时砸怪攒怒/触发套装；对斩杀流优先打免费斩杀连段）
	var exec_leap_ready := (GameData.has_set_bonus("executioner_set", 5) and w.exec_set5_icd <= 0.0) or (GameData.has_glyph("leap_wind") and w.leap_wind_icd <= 0.0)
	var hold_leap_for_boss := (use_dodge and active_boss != null and arch_id != "slam" and not exec_leap_ready and active_boss.stagger_timer <= 0.0 and active_boss.special_cd < 1.2)
	if a.can_use_leap() and not alive.is_empty() and not hold_leap_for_boss:
		a.commit_leap(false, false)

func _simulate_single_run(key_lv: int, spec_id: String, arch_id: String, bot_cfg: Dictionary) -> Dictionary:
	_pending_anima_options = []
	_pending_pacts = []
	_arena.start_new_run(key_lv, false)
	var start_atk := _arena.warrior.atk
	var start_hp := _arena.warrior.max_hp
	var set_counts := GameData.get_active_set_counts()
	var sim_time := 0.0
	var min_hp_ratio := 1.0
	var boss_start_time := -1.0
	var boss_dur := 0.0
	var boss_id := str(GameData.get_boss_variant_for_key(key_lv).get("id", "iron_lord"))
	var death_room := 0
	var death_room_type := ""
	var bot_cd := 0.0

	while sim_time < MAX_RUN_TIME:
		if _arena.phase == CombatArena.RunPhase.VICTORY or _arena.phase == CombatArena.RunPhase.DEFEAT:
			break
		bot_cd -= SIM_DT
		if bot_cd <= 0.0 or _arena.phase != CombatArena.RunPhase.FIGHTING or _arena.altar_waiting:
			_bot_decide(spec_id, arch_id, bot_cfg)
			bot_cd = 0.14
		if _arena.phase != CombatArena.RunPhase.GATE_SELECT and _arena.phase != CombatArena.RunPhase.ANIMA_SELECT and not _arena.altar_waiting:
			_arena.run_elapsed += SIM_DT
		_arena._update_simulation(SIM_DT)
		sim_time += SIM_DT
		if _arena.phase == CombatArena.RunPhase.FIGHTING:
			var hr := _arena.warrior.hp / maxf(1.0, _arena.warrior.max_hp)
			min_hp_ratio = minf(min_hp_ratio, hr)
			if _arena.current_room == 4 and boss_start_time < 0.0:
				boss_start_time = _arena.run_elapsed
		if _arena.phase == CombatArena.RunPhase.DEFEAT:
			death_room = _arena.current_room
			death_room_type = _arena.current_room_type
			break

	var won := (_arena.phase == CombatArena.RunPhase.VICTORY)
	if boss_start_time >= 0.0:
		boss_dur = maxf(0.1, _arena.run_elapsed - boss_start_time)
	var total_dmg := 0.0
	for v in _arena.run_dmg_breakdown.values():
		total_dmg += float(v)
	var eff_dps := total_dmg / maxf(1.0, _arena.run_elapsed)
	var boss_dmg := float(_arena.run_telemetry.get("boss_dmg", 0.0))
	var boss_dps := (boss_dmg / boss_dur) if boss_dur > 0.1 else 0.0
	return {
		"won": won,
		"elapsed": _arena.run_elapsed,
		"boss_dur": boss_dur,
		"boss_id": boss_id,
		"min_hp_ratio": min_hp_ratio,
		"death_room": death_room,
		"death_room_type": death_room_type,
		"kills": _arena.stat_kills,
		"interrupts": _arena.stat_interrupts,
		"perfect_reflects": _arena.stat_perfect_reflects,
		"executes": _arena.stat_executes,
		"dmg": _arena.run_dmg_breakdown.duplicate(),
		"total_dmg": total_dmg,
		"eff_dps": eff_dps,
		"boss_dps": boss_dps,
		"telemetry": _arena.run_telemetry.duplicate(),
		"set_counts": set_counts,
		"start_atk": start_atk,
		"start_hp": start_hp,
	}

func _run_bucket(tier: String, key_lv: int, spec_id: String, arch_id: String, runs: int, bot_cfg: Dictionary) -> Dictionary:
	var wins := 0
	var sum_t := 0.0
	var sum_boss_t := 0.0
	var boss_cnt := 0
	var sum_min_hp := 0.0
	var sum_dps := 0.0
	var sum_boss_dps := 0.0
	var sum_dmg := {
		"auto": 0.0, "mortal": 0.0, "charge": 0.0, "bladestorm": 0.0,
		"leap": 0.0, "reflect": 0.0, "execute": 0.0, "bleed": 0.0,
		"leg_proc": 0.0, "set_proc": 0.0, "proc": 0.0,
	}
	var sum_tel := {
		"set_procs": 0.0, "leg_procs": 0.0, "anima_procs": 0.0,
		"hazard_dodges": 0.0, "boss_staggers": 0.0, "exec_chains": 0.0,
		"interrupts": 0.0, "perfect_reflects": 0.0, "avatar_count": 0.0,
	}
	var deaths: Dictionary = {}
	var atk_stat := 0.0
	var hp_stat := 0.0
	var avg_ilvl := 1
	var active_sets: Dictionary = {}

	for _r in range(runs):
		_build_gear_for_tier(tier, spec_id, arch_id)
		avg_ilvl = GameData.get_average_ilvl()
		active_sets = GameData.get_active_set_counts()
		var res := _simulate_single_run(key_lv, spec_id, arch_id, bot_cfg)
		atk_stat = float(res["start_atk"])
		hp_stat = float(res["start_hp"])
		if bool(res["won"]):
			wins += 1
			sum_t += float(res["elapsed"])
		else:
			var dk := "R%d(%s)" % [int(res["death_room"]), str(res["death_room_type"])]
			deaths[dk] = int(deaths.get(dk, 0)) + 1
		if float(res["boss_dur"]) > 0.1:
			sum_boss_t += float(res["boss_dur"])
			sum_boss_dps += float(res["boss_dps"])
			boss_cnt += 1
		sum_min_hp += float(res["min_hp_ratio"])
		sum_dps += float(res["eff_dps"])
		var dmap: Dictionary = res["dmg"]
		for k in sum_dmg.keys():
			sum_dmg[k] = float(sum_dmg[k]) + float(dmap.get(k, 0.0))
		var tmap: Dictionary = res["telemetry"]
		for tk in ["set_procs", "leg_procs", "anima_procs", "hazard_dodges", "boss_staggers", "exec_chains", "avatar_count"]:
			sum_tel[tk] = float(sum_tel[tk]) + float(tmap.get(tk, 0))
		sum_tel["interrupts"] = float(sum_tel["interrupts"]) + float(res["interrupts"])
		sum_tel["perfect_reflects"] = float(sum_tel["perfect_reflects"]) + float(res["perfect_reflects"])

	var total_d := 1.0
	for k in sum_dmg.keys():
		total_d += float(sum_dmg[k])
	var dmg_pct := {}
	for k in sum_dmg.keys():
		dmg_pct[k] = 100.0 * float(sum_dmg[k]) / total_d
	var avg_tel := {}
	for k in sum_tel.keys():
		avg_tel[k] = float(sum_tel[k]) / float(runs)

	return {
		"tier": tier,
		"key_lv": key_lv,
		"spec": spec_id,
		"arch": arch_id,
		"ilvl": avg_ilvl,
		"atk": atk_stat,
		"hp": hp_stat,
		"active_sets": active_sets,
		"win_pct": 100.0 * float(wins) / float(runs),
		"clear_s": (sum_t / float(wins)) if wins > 0 else -1.0,
		"boss_s": (sum_boss_t / float(boss_cnt)) if boss_cnt > 0 else -1.0,
		"eff_dps": sum_dps / float(runs),
		"boss_dps": (sum_boss_dps / float(boss_cnt)) if boss_cnt > 0 else 0.0,
		"min_hp_pct": 100.0 * sum_min_hp / float(runs),
		"dmg_pct": dmg_pct,
		"tel": avg_tel,
		"deaths": deaths,
	}

func _format_bucket_line(label: String, b: Dictionary) -> String:
	var dp: Dictionary = b["dmg_pct"]
	var tl: Dictionary = b["tel"]
	var pct_auto := float(dp["auto"]) + float(dp["mortal"])
	return "  %-14s | ilvl=%3d | Win=%5.1f%% | Clr=%5.1fs (B=%4.1fs) | DPS=%5.0f (B=%5.0f) | HPmin=%4.1f%% | Auto=%4.1f%% BS=%4.1f%% Exc=%4.1f%% Chg=%4.1f%% Leap=%4.1f%% Ref=%4.1f%% Set=%4.1f%% Leg=%4.1f%% | Procs(S=%.1f L=%.1f A=%.1f) Tac(I=%.1f R=%.1f D=%.1f Stg=%.1f)" % [
		label, int(b["ilvl"]), float(b["win_pct"]), float(b["clear_s"]), float(b["boss_s"]),
		float(b["eff_dps"]), float(b["boss_dps"]), float(b["min_hp_pct"]),
		pct_auto, float(dp["bladestorm"]), float(dp["execute"]), float(dp["charge"]),
		float(dp["leap"]), float(dp["reflect"]), float(dp["set_proc"]), float(dp["leg_proc"]),
		float(tl["set_procs"]), float(tl["leg_procs"]), float(tl["anima_procs"]),
		float(tl["interrupts"]), float(tl["perfect_reflects"]), float(tl["hazard_dodges"]), float(tl["boss_staggers"]),
	]

func _add_diag(msg: String) -> void:
	_report["diagnostics"].append(msg)
	print("  [DIAG] %s" % msg)

func _run_tiers_suite(runs: int) -> void:
	var tiers := [
		{"id": "m1", "key": 1},
		{"id": "m5", "key": 5},
		{"id": "m10", "key": 10},
		{"id": "m15", "key": 15},
	]
	var bot_cfg := {"parry_skill": 0.75, "use_interrupt": true, "use_dodge": true}
	print("\n================ [SUITE 1] 3 SPECS PROGRESSION (M+1 / M+5 / M+10 / M+15) ================")
	for tier in tiers:
		var tid: String = str(tier["id"])
		var klv: int = int(tier["key"])
		var boss_name := str(GameData.get_boss_variant_for_key(klv).get("name", ""))
		print("\n--- TIER M+%d (%s · Boss: %s) ---" % [klv, tid.to_upper(), boss_name])
		for spec_id in SPECS:
			var arch := _default_arch_for_spec(spec_id)
			var b := _run_bucket(tid, klv, spec_id, arch, runs, bot_cfg)
			_report["tiers"].append(b)
			print(_format_bucket_line("%s/%s" % [spec_id.to_upper(), arch.left(4)], b))
			if float(b["win_pct"]) < 85.0:
				_add_diag("TIER M+%d %s Win=%.1f%% (<85%%) deaths=%s" % [klv, spec_id, float(b["win_pct"]), str(b["deaths"])])

func _run_bd_matrix_suite(runs: int) -> void:
	var bot_cfg := {"parry_skill": 0.78, "use_interrupt": true, "use_dodge": true}
	print("\n================ [SUITE 2] 3 SPECS x 4 BUILD ARCHETYPES (M+10 & M+15) ================")
	for tier_def in [{"id": "m10", "key": 10}, {"id": "m15", "key": 15}]:
		var tid: String = str(tier_def["id"])
		var klv: int = int(tier_def["key"])
		var boss_name := str(GameData.get_boss_variant_for_key(klv).get("name", ""))
		print("\n--- BD MATRIX M+%d (%s · Boss: %s) ---" % [klv, tid.to_upper(), boss_name])
		var min_dps := INF
		var max_dps := 0.0
		var arch_dps_sum := {}
		for arch_id in BUILD_ARCHETYPES:
			arch_dps_sum[arch_id] = 0.0
			var prof: Dictionary = BUILD_PROFILES[arch_id]
			for spec_id in SPECS:
				var b := _run_bucket(tid, klv, spec_id, arch_id, runs, bot_cfg)
				_report["bd_matrix"].append(b)
				print(_format_bucket_line("%s·%s" % [spec_id.to_upper(), str(prof["label"])], b))
				var dps := float(b["eff_dps"])
				arch_dps_sum[arch_id] = float(arch_dps_sum[arch_id]) + dps / float(SPECS.size())
				min_dps = minf(min_dps, dps)
				max_dps = maxf(max_dps, dps)
				# 检查流派辨识度（核心机制伤害占比）
				var dp: Dictionary = b["dmg_pct"]
				var sig_sum := 0.0
				for sk in prof.get("sig_keys", []):
					sig_sum += float(dp.get(str(sk), 0.0))
				if tid == "m15" and sig_sum < float(prof.get("sig_min_pct", 25.0)):
					_add_diag("BD_IDENTITY M+15 %s/%s signature DMG=%.1f%% (<%.0f%%)" % [spec_id, arch_id, sig_sum, float(prof["sig_min_pct"])])
				if tid == "m15":
					var max_set_cnt := 0
					for sc in (b["active_sets"] as Dictionary).values():
						max_set_cnt = maxi(max_set_cnt, int(sc))
					if max_set_cnt < 7:
						_add_diag("SET_7PC_UNREACHABLE M+15 %s/%s active_sets=%s (cannot reach 7pc with 2 legendaries!)" % [spec_id, arch_id, str(b["active_sets"])])
					elif float((b["tel"] as Dictionary).get("set_procs", 0.0)) < 0.5:
						_add_diag("SET_PROC_LOW M+15 %s/%s set_procs=%.1f" % [spec_id, arch_id, float((b["tel"] as Dictionary).get("set_procs", 0.0))])
		if min_dps > 0.0 and (max_dps / min_dps) > 1.75:
			_add_diag("DPS_SPREAD M+%d max/min=%.2fx (max=%.0f min=%.0f) avg_by_bd=%s" % [klv, max_dps / min_dps, max_dps, min_dps, str(arch_dps_sum)])

func _run_boss_tactics_suite(runs: int) -> void:
	print("\n================ [SUITE 3] 3-BOSS TACTICAL COUNTERPLAY (TACTICAL vs PASSIVE) ================")
	# M+10 = iron_lord, M+11 = flame_weaver, M+12 = patchwerk (3 位 Boss 完整覆盖)
	var boss_keys := [10, 11, 12]
	var tac_cfg := {"parry_skill": 0.85, "use_interrupt": true, "use_dodge": true}
	var pas_cfg := {"parry_skill": 0.0, "use_interrupt": false, "use_dodge": false}
	for klv in boss_keys:
		var binfo := GameData.get_boss_variant_for_key(klv)
		var bname := str(binfo.get("name", ""))
		var bid := str(binfo.get("id", ""))
		print("\n--- BOSS M+%d: %s (%s) ---" % [klv, bname, bid])
		for spec_id in SPECS:
			var arch := _default_arch_for_spec(spec_id)
			var bt := _run_bucket("m10", klv, spec_id, arch, runs, tac_cfg)
			var bp := _run_bucket("m10", klv, spec_id, arch, runs, pas_cfg)
			_report["boss_tactics"].append({"boss_id": bid, "key_lv": klv, "spec": spec_id, "tactical": bt, "passive": bp})
			print(_format_bucket_line("%s[TACTIC]" % spec_id.to_upper(), bt))
			print(_format_bucket_line("%s[PASSIV]" % spec_id.to_upper(), bp))
			var hp_delta := float(bt["min_hp_pct"]) - float(bp["min_hp_pct"])
			var win_delta := float(bt["win_pct"]) - float(bp["win_pct"])
			var dps_ratio := float(bt["boss_dps"]) / maxf(1.0, float(bp["boss_dps"]))
			print("    -> Skill Delta (%s vs %s): Win %+.1f%% | MinHP %+.1f%% | BossDPS %.2fx | Staggers=%.1f Int=%.1f Ref=%.1f Dodge=%.1f" % [
				spec_id.to_upper(), bid, win_delta, hp_delta, dps_ratio,
				float((bt["tel"] as Dictionary)["boss_staggers"]),
				float((bt["tel"] as Dictionary)["interrupts"]),
				float((bt["tel"] as Dictionary)["perfect_reflects"]),
				float((bt["tel"] as Dictionary)["hazard_dodges"]),
			])
			if win_delta < 10.0 and hp_delta < 10.0 and dps_ratio < 1.15:
				_add_diag("BOSS_COUNTERPLAY_WEAK %s(%s) WinDelta=%+.1f%% HPDelta=%+.1f%% DPSRatio=%.2fx" % [bid, spec_id, win_delta, hp_delta, dps_ratio])

func _run_first_5min_curve(spec_id: String) -> void:
	GameData.reset_all_player_data()
	GameData.selected_spec_id = spec_id
	var arch := _default_arch_for_spec(spec_id)
	var total_time := 0.0
	var key_lv := 1
	var cleared := 0
	var runs_log: Array[String] = []
	var new_cfg := {"parry_skill": 0.55, "use_interrupt": true, "use_dodge": true}
	for run_i in range(1, 6):
		var played_key := key_lv
		var res := _simulate_single_run(played_key, spec_id, arch, new_cfg)
		total_time += float(res["elapsed"])
		var status := "WIN" if bool(res["won"]) else ("DIE@R%d(%s)" % [int(res["death_room"]), str(res["death_room_type"])])
		if bool(res["won"]):
			cleared += 1
			key_lv = GameData.current_key_level
		GameData.auto_equip_best_gear()
		GameData.salvage_non_upgrades_in_bag()
		for sl: String in ["weapon", "chest", "helm", "gloves"]:
			while GameData.can_enhance_slot(sl):
				GameData.try_enhance_slot(sl)
		var tree_order: Array[String] = [spec_id, "arms", "fury", "prot"]
		var guard := 0
		while guard < 40:
			guard += 1
			var bought := false
			for tree_id in tree_order:
				for t in GameData.TALENTS:
					if str(t["tree"]) != tree_id:
						continue
					var tid := str(t["id"])
					if GameData.can_upgrade_talent(tid) and GameData.try_upgrade_talent(tid):
						bought = true
			if not bought:
				break
		runs_log.append("R%d(M+%d:%s,%.0fs,DPS=%.0f,HPmin=%.0f%%,ilvl=%d,tal=%d)" % [
			run_i, played_key, status, float(res["elapsed"]), float(res["eff_dps"]),
			float(res["min_hp_ratio"]) * 100.0, GameData.get_average_ilvl(), GameData.get_spent_talent_points()
		])
	var line := "[FIRST_5MIN][%s] cleared=%d/5 total=%.0fs ilvl=%d next=M+%d | %s" % [
		spec_id, cleared, total_time, GameData.get_average_ilvl(), key_lv, " -> ".join(runs_log)
	]
	_report["first_5min"].append(line)
	print(line)

func _run_suite() -> void:
	seed(20261227)
	_setup_arena()
	print("================ WARRIOR RUSH MULTI-BD & BOSS DPS TELEMETRY ================")
	var tier_runs := _runs_override if _runs_override > 0 else 6
	var bd_runs := _runs_override if _runs_override > 0 else 4
	var boss_runs := _runs_override if _runs_override > 0 else 4

	match _mode:
		"bd":
			_run_bd_matrix_suite(bd_runs)
		"boss":
			_run_boss_tactics_suite(boss_runs)
		"tiers":
			_run_tiers_suite(tier_runs)
		_:
			_run_tiers_suite(tier_runs)
			_run_bd_matrix_suite(bd_runs)
			_run_boss_tactics_suite(boss_runs)
			print("\n================ [SUITE 4] FIRST 5 MINUTES PROGRESSION CURVE ================")
			for spec_id in SPECS:
				_run_first_5min_curve(spec_id)

	print("\n================ DIAGNOSTICS SUMMARY (%d flags) ================" % (_report["diagnostics"] as Array).size())
	for d in _report["diagnostics"]:
		print("  * %s" % str(d))

	if _json_out_path != "":
		var f := FileAccess.open(_json_out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(_report, "\t"))
			f.close()
			print("Saved JSON telemetry report -> %s" % _json_out_path)
	print("================ END TELEMETRY ================")
	get_tree().quit(0)
