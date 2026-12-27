extends Node

## Warrior Rush P2 自动化数值压测与平衡工具 (Godot 4.8 Headless)
## 实测武器/狂暴/防护三系在 M+1 / M+5 / M+10 / M+15 的通关率、耗时、Boss 耗时、血线底线、死亡原因与伤害构成，
## 并额外模拟新号前 5 分钟连续闯关成长曲线（装等/强化/天赋/通关率）。

const SIM_DT := 0.05 # 20Hz 固定物理步长，兼顾精度与压测吞吐
const MAX_RUN_TIME := 220.0
const RUNS_PER_BUCKET := 8

var _arena: CombatArena = null
var _pending_anima_options: Array = []
var _pending_pacts: Array = []

func _ready() -> void:
	call_deferred("_run_suite")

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

func _build_gear_for_tier(tier: String, spec_id: String) -> void:
	GameData.reset_all_player_data()
	GameData.selected_spec_id = spec_id
	var set_pref := "executioner_set" if spec_id == "arms" else ("whirlwind_set" if spec_id == "fury" else "bulwark_set")
	var leg_wep := "shadowmourne" if spec_id == "arms" else ("earthshaker" if spec_id == "fury" else "thunderfury")
	var leg_trk := "grim_toll" if spec_id == "arms" else ("deathbringers_will" if spec_id == "fury" else "bulwark_azzinoth")

	match tier:
		"m1":
			# 全新开局：全身白装 Lv.1、+0 强化、0 天赋、0 传奇（精准复刻首局体验）
			pass
		"m5":
			# 前中期成长：M+5 对应蓝/紫混穿 Lv.44、槽位 +3 强化、16 点关键天赋、无传奇
			var rarities: Array[String] = ["epic", "rare", "rare", "epic", "rare", "rare", "rare", "epic"]
			for i in range(GameData.GEAR_SLOTS.size()):
				var sl: String = GameData.GEAR_SLOTS[i]
				var it: Dictionary = _make_sim_gear(sl, rarities[i], 44, "")
				GameData.equipped_gear[sl] = it
				GameData.slot_enhancements[sl] = 3
			_allocate_talents_for_spec(spec_id, 16)
		"m10":
			# 中后期成长：M+10 对应紫装 + 3 件本系套装 + 2★ 传奇武器/饰品 Lv.92、+6 强化、28 点天赋、2 枚铭文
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
			_allocate_talents_for_spec(spec_id, 28)
			_equip_sim_glyphs(2)
		"m15":
			# 终局冲层（三词缀）：5 件本系套装 + 双 4★ 传奇 Lv.144、+10 强化、38 点满核心天赋、巅峰 12 级、全 4 铭文
			var set_slots: Array[String] = ["helm", "shoulder", "chest", "gloves", "legs"]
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
				elif set_slots.has(sl):
					GameData.equipped_gear[sl] = _make_sim_gear(sl, "set", 144, set_pref)
				else:
					GameData.equipped_gear[sl] = _make_sim_gear(sl, "set", 142, set_pref)
				GameData.slot_enhancements[sl] = 10
			_allocate_talents_for_spec(spec_id, 42)
			GameData.paragon_ranks["atk"] = 4
			GameData.paragon_ranks["hp"] = 3
			GameData.paragon_ranks["crit"] = 3
			GameData.paragon_ranks["cdr"] = 2
			_equip_sim_glyphs(4)

func _make_sim_gear(slot: String, rarity: String, ilvl: int, set_id: String) -> Dictionary:
	return {
		"uid": "sim_%s_%d" % [slot, ilvl],
		"slot": slot,
		"rarity": rarity,
		"ilvl": ilvl,
		"name": "模拟%s" % slot,
		"affixes": GameData._roll_affixes_for_item(rarity, ilvl, set_id, true),
		"set_id": set_id,
		"legendary_id": "",
	}

func _allocate_talents_for_spec(spec_id: String, points: int) -> void:
	GameData.valor_points = 99999
	# 优先点出核心机制节点（打断/破盾/过载/精准弹反/破防/乘胜追击），随后主点本系树
	var core_order: Array[String] = [
		"mortal_mastery", "charge_haste", "charge_interrupt", "charge_sunder", "charge_shield_break",
		"cruelty", "flurry", "enraged_regen", "whirlwind_power", "whirlwind_overload",
		"toughness", "reflect_cd", "reflect_perfect", "reflect_stagger", "iron_wall",
	]
	var spent := 0
	for tid in core_order:
		if spent >= points:
			break
		if GameData.can_upgrade_talent(tid) and GameData.try_upgrade_talent(tid):
			spent += 1
	# 按本系优先、其余次之把剩余点数点满
	var tree_order: Array[String] = [spec_id, "arms", "fury", "prot"]
	var guard := 0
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

func _equip_sim_glyphs(count: int) -> void:
	var picks: Array[Array] = [
		["charge", "charge_thunder"],
		["bladestorm", "bs_bloodspin"],
		["leap", "leap_wind"],
		["reflect", "reflect_bastion"],
	]
	for i in range(mini(count, picks.size())):
		var slot: String = str(picks[i][0])
		var gid: String = str(picks[i][1])
		if not GameData.unlocked_glyphs.has(gid):
			GameData.unlocked_glyphs.append(gid)
		GameData.equipped_glyphs[slot] = gid

func _pick_best_anima(spec_id: String, opts: Array) -> String:
	if opts.is_empty():
		return ""
	var pref_arch := "execute" if spec_id == "arms" else ("whirlwind" if spec_id == "fury" else "reflect")
	for o in opts:
		if o is Dictionary and str(o.get("archetype", "")) == pref_arch:
			return str(o.get("id", ""))
	return str(opts[0].get("id", ""))

func _bot_decide(spec_id: String, parry_skill: float) -> void:
	var a := _arena
	var w := a.warrior
	if a.phase == CombatArena.RunPhase.ANIMA_SELECT:
		if not _pending_anima_options.is_empty():
			var aid := _pick_best_anima(spec_id, _pending_anima_options)
			_pending_anima_options.clear()
			a.apply_selected_anima(aid)
		return
	if a.phase == CombatArena.RunPhase.GATE_SELECT:
		a.choose_branch_gate(randi() % 2, false)
		return
	if a.altar_waiting and not _pending_pacts.is_empty():
		var hp_r := w.hp / maxf(1.0, w.max_hp)
		var chosen := "light_rest" if hp_r < 0.68 else ("blood_fury" if spec_id != "prot" else "storm_pact")
		_pending_pacts.clear()
		a.apply_dark_pact(chosen)
		return
	if a.phase != CombatArena.RunPhase.FIGHTING or w.state == WarriorEntity.State.DEAD:
		return

	# 1. 斩杀亮起立刻秒放
	if a.can_use_execute():
		a.try_execute(false)
		return

	# 2. 高危窗口盾反（模拟熟练玩家 75% 反应率，不作弊）
	if w.reflect_cd <= 0.0 and not w.is_reflecting() and a.is_reflect_window_optimal():
		if randf() < parry_skill:
			a.try_reflect(false)
			return

	# 3. 站在红圈/火山喷发内且盾反不可用时，用大跳规避
	if a.can_use_leap() and a._is_point_in_danger(w.pos, 6.0):
		a.commit_leap(false, false)
		return

	# 4. 冲锋：优先打断读条 / 破盾 / 远距离接敌
	var alive := a._get_alive_enemies()
	var need_charge := false
	for e in alive:
		if e.is_casting and e.cast_interruptible and GameData.has_talent("charge_interrupt"):
			need_charge = true
			break
		if e.has_frontal_shield() and GameData.has_talent("charge_shield_break"):
			need_charge = true
			break
	if not need_charge and not alive.is_empty():
		var nearest := a._find_nearest_enemy(w.pos, alive)
		if nearest != null and w.pos.distance_to(nearest.pos) > 130.0:
			need_charge = true
		elif w.rage < 55.0:
			need_charge = true
	if need_charge and w.can_charge():
		a.try_charge(false)
		return

	# 5. 大风车：过载(≥80怒) 或 身边 ≥2怪 或 Boss 战爆发
	if w.bladestorm_cd <= 0.0 and w.state != WarriorEntity.State.BLADESTORM:
		var near_cnt := 0
		var has_boss := false
		for e in alive:
			if w.pos.distance_to(e.pos) <= w.get_bladestorm_radius() + 35.0:
				near_cnt += 1
			if e.archetype == EnemyEntity.Archetype.BOSS:
				has_boss = true
		var want_bs := (w.rage >= GameData.RAGE_OVERLOAD_THRESHOLD) or near_cnt >= 2 or (has_boss and near_cnt >= 1)
		if want_bs:
			a.try_bladestorm(false)
			return

	# 6. 大跳进场输出（大跳就绪且无即将爆开的危险圈时用于砸怪攒怒）
	if a.can_use_leap() and not alive.is_empty():
		a.commit_leap(false, false)

func _simulate_single_run(key_lv: int, spec_id: String, parry_skill: float = 0.72) -> Dictionary:
	_pending_anima_options = []
	_pending_pacts = []
	_arena.start_new_run(key_lv, false)
	var start_atk := _arena.warrior.atk
	var start_hp := _arena.warrior.max_hp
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
			_bot_decide(spec_id, parry_skill)
			bot_cd = 0.15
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
		boss_dur = maxf(0.0, _arena.run_elapsed - boss_start_time)
	return {
		"won": won,
		"elapsed": _arena.run_elapsed,
		"boss_dur": boss_dur,
		"boss_id": boss_id,
		"min_hp_ratio": min_hp_ratio,
		"death_room": death_room,
		"death_room_type": death_room_type,
		"kills": _arena.stat_kills,
		"dmg": _arena.run_dmg_breakdown.duplicate(),
		"gold": _arena.run_gold_earned,
		"start_atk": start_atk,
		"start_hp": start_hp,
	}

func _run_first_5min_curve(spec_id: String) -> void:
	GameData.reset_all_player_data()
	GameData.selected_spec_id = spec_id
	var total_time := 0.0
	var key_lv := 1
	var cleared := 0
	var runs_log: Array[String] = []
	for run_i in range(1, 6):
		var played_key := key_lv
		var res := _simulate_single_run(played_key, spec_id, 0.55) # 新手前5分钟按 55% 盾反率评估
		total_time += float(res["elapsed"])
		var status := "WIN" if bool(res["won"]) else ("DIE@R%d(%s)" % [int(res["death_room"]), str(res["death_room_type"])])
		if bool(res["won"]):
			cleared += 1
			# 复刻胜利结算界面主按钮：直接推进到结算解锁的 current_key_level (+1/+2/+3)
			key_lv = GameData.current_key_level
		# 模拟玩家局间一键换装 + 拆低装 + 强化武器/胸甲/头盔/手套 + 点天赋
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
		runs_log.append("R%d(M+%d:%s,%.0fs,HPmin=%.0f%%,ilvl=%d,tal=%d)" % [
			run_i, played_key, status, float(res["elapsed"]), float(res["min_hp_ratio"]) * 100.0,
			GameData.get_average_ilvl(), GameData.get_spent_talent_points()
		])
	print("[FIRST_5MIN][%s] cleared=%d/5 total_combat=%.0fs final_ilvl=%d next_key=M+%d | %s" % [
		spec_id, cleared, total_time, GameData.get_average_ilvl(), key_lv, " -> ".join(runs_log)
	])

func _run_suite() -> void:
	seed(20261227)
	_setup_arena()
	print("================ WARRIOR RUSH P2 BALANCE TELEMETRY ================")
	var tiers := [
		{"id": "m1", "key": 1},
		{"id": "m5", "key": 5},
		{"id": "m10", "key": 10},
		{"id": "m15", "key": 15},
	]
	var specs: Array[String] = ["arms", "fury", "prot"]

	for tier in tiers:
		var tid: String = str(tier["id"])
		var klv: int = int(tier["key"])
		var boss_name := str(GameData.get_boss_variant_for_key(klv).get("name", ""))
		print("\n--- TIER M+%d (%s, Boss: %s) ---" % [klv, tid.to_upper(), boss_name])
		for spec_id in specs:
			var wins := 0
			var sum_t := 0.0
			var sum_boss_t := 0.0
			var boss_cnt := 0
			var sum_min_hp := 0.0
			var sum_dmg := {
				"auto": 0.0, "mortal": 0.0, "charge": 0.0, "bladestorm": 0.0,
				"leap": 0.0, "reflect": 0.0, "execute": 0.0, "bleed": 0.0, "proc": 0.0,
			}
			var deaths: Dictionary = {}
			var atk_stat := 0.0
			var hp_stat := 0.0
			var avg_ilvl := 1
			for _r in range(RUNS_PER_BUCKET):
				_build_gear_for_tier(tid, spec_id)
				avg_ilvl = GameData.get_average_ilvl()
				var res := _simulate_single_run(klv, spec_id, 0.72)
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
					boss_cnt += 1
				sum_min_hp += float(res["min_hp_ratio"])
				var dmap: Dictionary = res["dmg"]
				for k in sum_dmg.keys():
					sum_dmg[k] = float(sum_dmg[k]) + float(dmap.get(k, 0.0))

			var total_d := 1.0
			for k in sum_dmg.keys():
				total_d += float(sum_dmg[k])
			var win_pct := 100.0 * float(wins) / float(RUNS_PER_BUCKET)
			var avg_clear := (sum_t / float(wins)) if wins > 0 else -1.0
			var avg_boss := (sum_boss_t / float(boss_cnt)) if boss_cnt > 0 else -1.0
			var avg_hp_floor := 100.0 * sum_min_hp / float(RUNS_PER_BUCKET)
			var pct_auto := 100.0 * (float(sum_dmg["auto"]) + float(sum_dmg["mortal"])) / total_d
			var pct_bs := 100.0 * float(sum_dmg["bladestorm"]) / total_d
			var pct_exec := 100.0 * float(sum_dmg["execute"]) / total_d
			var pct_chg := 100.0 * float(sum_dmg["charge"]) / total_d
			var pct_leap := 100.0 * float(sum_dmg["leap"]) / total_d
			var pct_ref := 100.0 * float(sum_dmg["reflect"]) / total_d
			var pct_other := 100.0 * (float(sum_dmg["bleed"]) + float(sum_dmg["proc"])) / total_d
			print("  %-4s | ilvl=%3d ATK=%4.0f HP=%5.0f | Win=%5.1f%% | Clear=%5.1fs (Boss=%4.1fs) | MinHP=%4.1f%% | DMG: Auto/MS=%4.1f%% BS=%4.1f%% Exec=%4.1f%% Chg=%4.1f%% Leap=%4.1f%% Ref=%4.1f%% Proc=%4.1f%% | Deaths=%s" % [
				spec_id.to_upper(), avg_ilvl, atk_stat, hp_stat, win_pct, avg_clear, avg_boss, avg_hp_floor,
				pct_auto, pct_bs, pct_exec, pct_chg, pct_leap, pct_ref, pct_other, str(deaths)
			])

	print("\n--- FIRST 5 MINUTES PROGRESSION CURVE (Brand-New Save -> 5 Consecutive Runs) ---")
	for spec_id in specs:
		_run_first_5min_curve(spec_id)
	print("================ END P2 BALANCE TELEMETRY ================")
	get_tree().quit(0)
