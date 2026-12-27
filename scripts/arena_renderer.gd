class_name ArenaRenderer
extends RefCounted

## v0.7 暗黑奇幻精品分层渲染器：
## 无缝手绘石砖/皇家地毯/AO 阴影 + 持久贴花 + 4x超采样角色/Boss/传奇武器/道具精灵 + 实时剑尖拖尾 + 旋风烈焰 Additive 辉光层 + 粗描边抗重叠飘字

static func draw_floor_layer(arena: CombatArena, c: CanvasItem) -> void:
	var vp := c.get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.032, 0.028, 0.048))

	var stone_tex := ArtAssets.tex_stone_floor
	var carpet_tex := ArtAssets.tex_boss_carpet
	var z := arena.get_effective_zoom()

	# 词缀环境色温微调，兼容 M+7 双词缀 / M+15 三词缀
	var affix_tint := Color(1.0, 1.0, 1.0)
	if arena.has_affix("tyrannical"):
		affix_tint = Color(0.96, 0.92, 1.05)
	elif arena.has_affix("volcanic"):
		affix_tint = Color(1.05, 0.94, 0.90)
	elif arena.has_affix("sanguine"):
		affix_tint = Color(1.04, 0.92, 0.94)
	elif arena.has_affix("bolstering"):
		affix_tint = Color(1.03, 0.99, 0.92)

	# 0. 先绘制房间之间的斜向/分岔石板连廊，让玩家直观感受到左拐/右拐深入迷宫的空间结构
	for rm in arena.run_rooms:
		var r_idx: int = int(rm.get("index", 1))
		if r_idx <= 1:
			continue
		var g_world: Vector2 = rm.get("entry_gate_world", Vector2.ZERO)
		var s_world: Vector2 = rm.get("entry_south_world", Vector2.ZERO)
		var p_from := arena._world_to_screen(g_world + Vector2(0.0, 18.0))
		var p_to := arena._world_to_screen(s_world + Vector2(0.0, -24.0))
		if maxf(p_from.y, p_to.y) < -180.0 or minf(p_from.y, p_to.y) > vp.y + 180.0:
			continue
		var arch := GameData.get_room_archetype(str(rm.get("type", "vanguard")))
		var accent: Color = arch.get("color", Color(0.75, 0.80, 0.92))
		var half_bridge := 54.0 * z
		var poly := PackedVector2Array([
			p_from + Vector2(-half_bridge, 0.0),
			p_from + Vector2(half_bridge, 0.0),
			p_to + Vector2(half_bridge, 0.0),
			p_to + Vector2(-half_bridge, 0.0),
		])
		c.draw_colored_polygon(poly, Color(0.14, 0.13, 0.18, 0.96))
		c.draw_line(p_from + Vector2(-half_bridge, 0.0), p_to + Vector2(-half_bridge, 0.0), Color(0.46, 0.42, 0.54), 3.0 * z)
		c.draw_line(p_from + Vector2(half_bridge, 0.0), p_to + Vector2(half_bridge, 0.0), Color(0.46, 0.42, 0.54), 3.0 * z)
		c.draw_line(p_from, p_to, Color(accent.r, accent.g, accent.b, 0.22), 12.0 * z)

	for rm in arena.run_rooms:
		var r_idx: int = int(rm.get("index", 1))
		var r_type: String = str(rm.get("type", "vanguard"))
		var arch := GameData.get_room_archetype(r_type)
		var r_accent: Color = arch.get("color", Color(0.76, 0.84, 0.96))
		var r_center: Vector2 = rm.get("center", Vector2.ZERO)
		var r_hw: float = float(rm.get("half_w", GameData.ARENA_HALF_WIDTH))
		var cx := r_center.x
		var cy := r_center.y
		var y_top := cy - GameData.ROOM_LENGTH * 0.5
		var y_bot := cy + GameData.ROOM_LENGTH * 0.5
		var tl := arena._world_to_screen(Vector2(cx - r_hw, y_top))
		var br := arena._world_to_screen(Vector2(cx + r_hw, y_bot))
		var rect := Rect2(tl, br - tl)
		if rect.end.y < -48.0 or rect.position.y > vp.y + 48.0 or rect.end.x < -48.0 or rect.position.x > vp.x + 48.0:
			continue

		# 1. 无缝手绘暗黑地牢石板平铺（结合机制房生态色调与词缀色温）
		var base_tint: Color = arch.get("floor_tint", Color(0.94, 0.95, 1.04))
		var tint := Color(base_tint.r * affix_tint.r, base_tint.g * affix_tint.g, base_tint.b * affix_tint.b, 1.0)
		if stone_tex != null:
			var tile_w := 220.0
			var tile_h := 220.0
			var tx := cx - r_hw
			while tx < cx + r_hw - 1.0:
				var nx := minf(tx + tile_w, cx + r_hw)
				var ty := y_top
				while ty < y_bot - 1.0:
					var ny := minf(ty + tile_h, y_bot)
					var p0 := arena._world_to_screen(Vector2(tx, ty))
					var p1 := arena._world_to_screen(Vector2(nx, ny))
					var uw := (nx - tx) / tile_w
					var uh := (ny - ty) / tile_h
					var src := Rect2(0.0, 0.0, stone_tex.get_width() * uw, stone_tex.get_height() * uh)
					c.draw_texture_rect_region(stone_tex, Rect2(p0, p1 - p0), src, tint)
					ty = ny
				tx = nx
		else:
			c.draw_rect(rect, Color(0.11, 0.10, 0.14))

		# 2. 四面墙根环境光遮蔽（AO 软阴影带 + 角落深邃石影，强化暗黑地牢立体包围感）
		var ao_w := 44.0 * z
		for step in range(4):
			var frac := float(step) / 4.0
			var strip := ao_w * (1.0 - frac * 0.72)
			var a := 0.30 * (1.0 - frac * 0.68)
			c.draw_rect(Rect2(rect.position.x, rect.position.y, strip, rect.size.y), Color(0.015, 0.012, 0.028, a))
			c.draw_rect(Rect2(rect.end.x - strip, rect.position.y, strip, rect.size.y), Color(0.015, 0.012, 0.028, a))
		var ao_h := 34.0 * z
		for step in range(3):
			var frac := float(step) / 3.0
			var hstrip := ao_h * (1.0 - frac * 0.68)
			var ha := 0.24 * (1.0 - frac * 0.65)
			c.draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, hstrip), Color(0.015, 0.012, 0.028, ha))
			c.draw_rect(Rect2(rect.position.x, rect.end.y - hstrip, rect.size.x, hstrip), Color(0.015, 0.012, 0.028, ha))

		# 3. 机制房、古墓前厅与 3 位 Boss 专属生物群落地面故事层（裂纹 / 铁栅 / 血迹 / 符文阵 / 锁链 / 殿堂层级）
		var center_s := arena._world_to_screen(Vector2(cx, cy))
		var pulse_slow := 0.85 + 0.15 * sin(arena._torch_phase * 1.9)
		match r_type:
			"goblin":
				# 哥布林宝库：八角鎏金地砖框 + 破损金砖裂纹 + 散落金币宝石闪点 + 四角堆金
				c.draw_rect(rect.grow(-8.0 * z), Color(1.0, 0.82, 0.28, 0.28), false, 2.8 * z)
				c.draw_rect(rect.grow(-16.0 * z), Color(0.82, 0.60, 0.18, 0.18), false, 1.4 * z)
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx - r_hw + 22.0, cy - 110.0)), 0.42, 74.0, z, r_idx * 17 + 1, Color(1.0, 0.80, 0.26, 0.18), 2.0)
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx + r_hw - 22.0, cy + 96.0)), PI - 0.36, 78.0, z, r_idx * 17 + 2, Color(1.0, 0.80, 0.26, 0.18), 2.0)
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, center_s, 232.0 * z, arena._torch_phase * 0.08, Color(1.0, 0.84, 0.24, 0.38))
				c.draw_circle(center_s, 118.0 * z, Color(1.0, 0.78, 0.18, 0.09))
				c.draw_arc(center_s, 122.0 * z, 0.0, TAU, 8, Color(1.0, 0.84, 0.28, 0.42), 3.4 * z)
				c.draw_arc(center_s, 86.0 * z, 0.0, TAU, 28, Color(1.0, 0.92, 0.46, 0.26), 2.0 * z)
				# 地面零散金币与红蓝宝石碎点
				for ci in range(14):
					var ca := float(ci) * 1.93 + float(r_idx)
					var cr := 48.0 + fmod(float(ci) * 37.0, 128.0)
					var cp := arena._world_to_screen(Vector2(cx + cos(ca) * minf(cr, r_hw - 36.0), cy + sin(ca) * cr * 1.25))
					var c_col := Color(1.0, 0.86, 0.28, 0.82) if (ci % 4 != 0) else (Color(0.98, 0.26, 0.34, 0.82) if (ci % 8 == 0) else Color(0.28, 0.86, 1.0, 0.80))
					c.draw_circle(cp, (2.6 if ci % 4 != 0 else 3.2) * z, c_col)
				for gx: float in [-r_hw + 46.0, r_hw - 46.0]:
					for gy: float in [-170.0, 170.0]:
						var gp := arena._world_to_screen(Vector2(cx + gx, cy + gy))
						_draw_ground_shadow(c, gp + Vector2(0.0, 5.0 * z), 26.0 * z, 14.0 * z)
						c.draw_circle(gp, 18.0 * z, Color(0.54, 0.36, 0.09, 0.88))
						c.draw_circle(gp + Vector2(-6.0 * z, -2.0 * z), 9.0 * z, Color(0.95, 0.74, 0.18, 0.92))
						c.draw_circle(gp + Vector2(6.5 * z, 1.5 * z), 8.0 * z, Color(1.0, 0.84, 0.26, 0.94))
						c.draw_circle(gp + Vector2(0.0, -5.5 * z), 6.2 * z, Color(1.0, 0.95, 0.58, 0.96))
			"crystal":
				# 邪能水晶房：蜘蛛网状发光邪能地脉裂隙 + 焦黑基座环 + 双水晶汇聚能量通道
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, center_s, 236.0 * z, -arena._torch_phase * 0.11, Color(0.26, 0.96, 0.54, 0.36))
				c.draw_circle(center_s, 118.0 * z, Color(0.14, 0.72, 0.38, 0.10))
				for fi in range(5):
					var fang := float(fi) * (TAU / 5.0) + 0.35
					_draw_stone_crack(c, center_s + Vector2(cos(fang), sin(fang)) * (26.0 * z), fang, 112.0, z, r_idx * 23 + fi, Color(0.26, 0.98, 0.52, 0.42 * pulse_slow), 2.8)
				for c_side: float in [-128.0, 128.0]:
					var csp := arena._world_to_screen(Vector2(cx + c_side, cy - 158.0))
					c.draw_line(center_s, csp, Color(0.08, 0.24, 0.14, 0.78), 13.0 * z)
					c.draw_line(center_s, csp, Color(0.18, 0.92, 0.50, 0.32 * pulse_slow), 8.0 * z)
					c.draw_line(center_s, csp, Color(0.58, 1.0, 0.76, 0.56 * pulse_slow), 2.6 * z)
					c.draw_circle(csp, 48.0 * z, Color(0.12, 0.68, 0.36, 0.16))
					c.draw_arc(csp, 48.0 * z, 0.0, TAU, 24, Color(0.28, 0.98, 0.54, 0.52), 3.0 * z)
					_draw_stone_crack(c, csp, PI * 0.5 + (0.45 if c_side < 0 else -0.45), 64.0, z, int(absf(c_side)) + 7, Color(0.32, 1.0, 0.58, 0.46 * pulse_slow), 2.4)
			"horde":
				# 嗜血骷髅潮：古尸坑干涸战血 + 四角白骨堆 + 重裂纹 + 猩红双环五芒星血祭阵
				if ArtAssets.tex_blood_splat != null:
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, arena._world_to_screen(Vector2(cx - 72.0, cy - 118.0)), 112.0 * z, 0.6, Color(0.46, 0.05, 0.08, 0.42))
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, arena._world_to_screen(Vector2(cx + 84.0, cy + 124.0)), 126.0 * z, 2.3, Color(0.42, 0.05, 0.08, 0.40))
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, center_s, 178.0 * z, 1.1, Color(0.48, 0.06, 0.08, 0.28))
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx - r_hw + 18.0, cy + 28.0)), -0.22, 92.0, z, r_idx * 31 + 1)
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx + r_hw - 18.0, cy - 64.0)), PI + 0.30, 86.0, z, r_idx * 31 + 2)
				for bx: float in [-r_hw + 42.0, r_hw - 42.0]:
					for by: float in [-168.0, 168.0]:
						_draw_bone_cluster(c, arena._world_to_screen(Vector2(cx + bx, cy + by)), z, int(absf(bx + by)))
				c.draw_circle(center_s, 142.0 * z, Color(0.68, 0.08, 0.10, 0.13))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, center_s, 248.0 * z, arena._torch_phase * 0.15, Color(1.0, 0.24, 0.20, 0.40))
				c.draw_arc(center_s, 138.0 * z, 0.0, TAU, 36, Color(0.95, 0.22, 0.20, 0.40), 3.6 * z)
				c.draw_arc(center_s, 126.0 * z, 0.0, TAU, 36, Color(0.64, 0.12, 0.14, 0.32), 1.8 * z)
				for si in range(5):
					var a1 := -PI * 0.5 + float(si) * (TAU / 5.0)
					var a2 := -PI * 0.5 + float((si + 2) % 5) * (TAU / 5.0)
					c.draw_line(center_s + Vector2(cos(a1), sin(a1)) * (126.0 * z), center_s + Vector2(cos(a2), sin(a2)) * (126.0 * z), Color(0.92, 0.16, 0.18, 0.28), 2.6 * z)
			"altar":
				# 暗影血契坛：双层逆转紫秘法召唤星阵 + 4 道锯齿紫光地脉裂隙 + 仪祭血滴 + 四角符文火盆
				var altar_sp := arena._world_to_screen(Vector2(cx, cy - 24.0))
				var used := bool(rm.get("altar_used", false))
				var a_inten := 0.24 if used else 0.58
				c.draw_circle(altar_sp, 148.0 * z, Color(0.32, 0.12, 0.58, 0.16 if not used else 0.07))
				if ArtAssets.tex_blood_splat != null:
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, altar_sp, 136.0 * z, 0.4, Color(0.36, 0.06, 0.22, 0.34))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, altar_sp, 246.0 * z, arena._torch_phase * (0.04 if used else 0.18), Color(0.76, 0.42, 1.0, a_inten))
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, altar_sp, 152.0 * z, -arena._torch_phase * (0.06 if used else 0.26), Color(0.92, 0.62, 1.0, a_inten * 0.78))
				# 12 角秘法星纹
				for si in range(6):
					var sa := float(si) * (TAU / 6.0) + arena._torch_phase * (0.02 if used else 0.08)
					var p_a := altar_sp + Vector2(cos(sa), sin(sa)) * (116.0 * z)
					var p_b := altar_sp + Vector2(cos(sa + PI), sin(sa + PI)) * (116.0 * z)
					c.draw_line(p_a, p_b, Color(0.66, 0.34, 0.98, 0.18 if not used else 0.07), 1.6 * z)
				# 四角暗影符文火座与发光锯齿地脉裂隙
				for ax_off: float in [-116.0, 116.0]:
					for ay_off: float in [-116.0, 116.0]:
						var rp := arena._world_to_screen(Vector2(cx + ax_off, cy - 24.0 + ay_off))
						var crack_ang := (rp - altar_sp).angle()
						_draw_stone_crack(c, altar_sp + Vector2(cos(crack_ang), sin(crack_ang)) * (36.0 * z), crack_ang, 122.0, z, int(absf(ax_off * 3.0 + ay_off)), Color(0.76, 0.38, 1.0, (0.50 * pulse_slow) if not used else 0.14), 3.0)
						c.draw_circle(rp, 17.0 * z, Color(0.10, 0.07, 0.18, 0.94))
						c.draw_arc(rp, 17.0 * z, 0.0, TAU, 16, Color(0.76, 0.44, 1.0, 0.32 if used else 0.86), 2.4 * z)
						if not used:
							c.draw_circle(rp, 6.8 * z * pulse_slow, Color(0.86, 0.50, 1.0, 0.92))
				# 暗影血契祭坛立体八角石台 + 悬浮秘法核心
				_draw_ground_shadow(c, altar_sp + Vector2(0.0, 14.0 * z), 50.0 * z, 30.0 * z)
				c.draw_circle(altar_sp, 40.0 * z, Color(0.14, 0.11, 0.21))
				c.draw_arc(altar_sp, 40.0 * z, 0.0, TAU, 8, Color(0.68, 0.44, 0.96, 0.48 if used else 0.96), 3.6 * z)
				c.draw_circle(altar_sp, 26.0 * z, Color(0.20, 0.14, 0.30))
				if not used:
					var apulse := 0.85 + 0.18 * sin(arena._torch_phase * 2.6)
					var gem_pts := PackedVector2Array([
						altar_sp + Vector2(0.0, -21.0 * z * apulse),
						altar_sp + Vector2(14.0 * z * apulse, 0.0),
						altar_sp + Vector2(0.0, 19.0 * z * apulse),
						altar_sp + Vector2(-14.0 * z * apulse, 0.0),
					])
					c.draw_colored_polygon(gem_pts, Color(0.76, 0.38, 1.0, 0.96))
					c.draw_circle(altar_sp + Vector2(0.0, -3.0 * z), 5.8 * z, Color(1.0, 0.90, 1.0, 0.98))
			"elite":
				# 精英试炼场：铆钉角斗钢板 + 中央炽焰铁栅 + 战刃劈痕 + 四角铁链战炉
				c.draw_circle(center_s, 150.0 * z, Color(0.86, 0.36, 0.10, 0.12))
				_draw_iron_grate(c, center_s, 96.0 * z, 96.0 * z, z, Color(1.0, 0.42, 0.10, 0.36 * pulse_slow))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, center_s, 242.0 * z, arena._torch_phase * 0.10, Color(1.0, 0.56, 0.18, 0.38))
				c.draw_arc(center_s, 146.0 * z, 0.0, TAU, 36, Color(1.0, 0.56, 0.18, 0.40), 3.8 * z)
				c.draw_arc(center_s, 106.0 * z, 0.0, TAU, 8, Color(0.74, 0.54, 0.34, 0.42), 2.4 * z)
				c.draw_line(center_s + Vector2(-56.0, -56.0) * z, center_s + Vector2(56.0, 56.0) * z, Color(1.0, 0.62, 0.22, 0.30), 5.2 * z)
				c.draw_line(center_s + Vector2(56.0, -56.0) * z, center_s + Vector2(-56.0, 56.0) * z, Color(1.0, 0.62, 0.22, 0.30), 5.2 * z)
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx - 108.0, cy - 84.0)), 0.72, 76.0, z, r_idx * 41 + 1, Color(1.0, 0.42, 0.10, 0.24), 2.0)
				_draw_stone_crack(c, arena._world_to_screen(Vector2(cx + 104.0, cy + 88.0)), -2.35, 76.0, z, r_idx * 41 + 2, Color(1.0, 0.42, 0.10, 0.24), 2.0)
				for ex: float in [-r_hw + 44.0, r_hw - 44.0]:
					for ey: float in [-165.0, 165.0]:
						var ep := arena._world_to_screen(Vector2(cx + ex, cy + ey))
						var wall_p := arena._world_to_screen(Vector2(cx + (r_hw if ex > 0 else -r_hw), cy + ey))
						_draw_iron_chain(c, wall_p, ep, z, 11.0, Color(0.56, 0.44, 0.34))
						c.draw_circle(ep, 15.0 * z, Color(0.18, 0.12, 0.10, 0.94))
						c.draw_arc(ep, 15.0 * z, 0.0, TAU, 16, Color(1.0, 0.52, 0.16, 0.78), 2.4 * z)
						c.draw_circle(ep, 6.2 * z * pulse_slow, Color(1.0, 0.66, 0.20, 0.90))
			"boss":
				# M2 守关 Boss 专属多层殿堂建筑（铁棘黑石熔炉 / 烈焰奥术太阳殿 / 帕奇维克瘟疫屠宰场）
				_draw_boss_sanctuary_layers(arena, c, cx, cy, r_hw, y_top, y_bot, z, carpet_tex, pulse_slow)
			_:
				# Room 1 古墓先锋前厅 (vanguard)：战损暗红军团地毯 + 双锻铁排水铁栅 + 分叉石板裂纹 + 干涸战血 + 古战徽圆刻 + 残骨碎石
				_draw_vanguard_floor_details(arena, c, cx, cy, r_hw, y_top, y_bot, center_s, z, r_idx)

		# 5. 立体厚重哥特石墙垛、交错砌石缝、拱壁壁龛与 55° 雕花壁柱
		var wall_w := 28.0 * z
		c.draw_rect(Rect2(Vector2(rect.position.x - wall_w, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.11, 0.095, 0.145))
		c.draw_rect(Rect2(Vector2(rect.end.x, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.11, 0.095, 0.145))
		# 墙体交错石块砖缝与斜角高光
		var seg_y := y_top
		var blk_i := 0
		while seg_y < y_bot:
			var sy := arena._world_to_screen(Vector2(cx, seg_y)).y
			var sy_next := arena._world_to_screen(Vector2(cx, minf(y_bot, seg_y + 68.0))).y
			var b_shade := Color(0.15, 0.13, 0.19, 0.65) if (blk_i % 2 == 0) else Color(0.09, 0.08, 0.12, 0.65)
			c.draw_rect(Rect2(Vector2(rect.position.x - wall_w + 3.0 * z, sy + 2.0), Vector2(wall_w - 6.0 * z, maxf(2.0, sy_next - sy - 4.0))), b_shade)
			c.draw_rect(Rect2(Vector2(rect.end.x + 3.0 * z, sy + 2.0), Vector2(wall_w - 6.0 * z, maxf(2.0, sy_next - sy - 4.0))), b_shade)
			c.draw_line(Vector2(rect.position.x - wall_w, sy), Vector2(rect.position.x, sy), Color(0.035, 0.03, 0.055), 2.4)
			c.draw_line(Vector2(rect.end.x, sy), Vector2(rect.end.x + wall_w, sy), Color(0.035, 0.03, 0.055), 2.4)
			seg_y += 68.0
			blk_i += 1
		var trim_col := Color(0.46, 0.40, 0.50).lerp(r_accent, 0.26)
		c.draw_line(rect.position, Vector2(rect.position.x, rect.end.y), trim_col, 3.2)
		c.draw_line(Vector2(rect.position.x + 2.5, rect.position.y), Vector2(rect.position.x + 2.5, rect.end.y), Color(0.03, 0.025, 0.05), 2.2)
		c.draw_line(Vector2(rect.end.x, rect.position.y), rect.end, trim_col, 3.2)
		c.draw_line(Vector2(rect.end.x - 2.5, rect.position.y), Vector2(rect.end.x - 2.5, rect.end.y), Color(0.03, 0.025, 0.05), 2.2)

		# 5b. 凹嵌壁柱拱座 + Blender 55° 立体雕花哥特壁柱与火把铁座
		for side: float in [-1.0, 1.0]:
			for ty_off: float in [-180.0, 0.0, 180.0]:
				var tp := arena._world_to_screen(Vector2(cx + side * (r_hw + 6.0), cy + ty_off))
				# 壁柱脚底拱形石墩基座阴影与浅暖反光圈
				var base_in := tp + Vector2(-side * 12.0 * z, 10.0 * z)
				c.draw_circle(base_in, 24.0 * z, Color(0.02, 0.015, 0.035, 0.45))
				if ArtAssets.spr_prop_pillar != null:
					_draw_ground_shadow(c, tp + Vector2(0, 16.0 * z), 23.0 * z, 13.0 * z)
					_draw_tex_centered(c, ArtAssets.spr_prop_pillar, tp + Vector2(0, -4.0 * z), 56.0 * z, 0.0, Color.WHITE)
				else:
					c.draw_circle(tp + Vector2(0, 4.0 * z), 13.5 * z, Color(0.03, 0.02, 0.04, 0.68))
					c.draw_circle(tp, 12.5 * z, Color(0.24, 0.20, 0.26))

		# 6. 房间北侧锻铁符文门柱（第 1/2 房呈现分岔双门，第 3 房呈现猩红首领大门）
		if r_idx < 3:
			_draw_twin_branch_gates(arena, c, rm, z)
		elif r_idx == 3:
			var g1 := arena._world_to_screen(Vector2(cx - 86.0, y_top))
			var g2 := arena._world_to_screen(Vector2(cx + 86.0, y_top))
			var gate_open := r_idx < arena.current_room
			if gate_open:
				c.draw_line(g1, g2, Color(1.0, 0.32, 0.26, 0.34), 11.0 * z)
			else:
				c.draw_line(g1, g2, Color(0.14, 0.11, 0.17), 13.0 * z)
				c.draw_line(g1, g2, Color(0.92, 0.22, 0.24, 0.94), 5.5 * z)
				for bar_i in range(5):
					var bp := g1.lerp(g2, float(bar_i + 1) / 6.0)
					c.draw_circle(bp, 4.5 * z, Color(0.96, 0.72, 0.30))
			for gp: Vector2 in [g1, g2]:
				if ArtAssets.spr_prop_arch_gate != null:
					_draw_ground_shadow(c, gp + Vector2(0, 14.0 * z), 26.0 * z, 14.0 * z)
					_draw_tex_centered(c, ArtAssets.spr_prop_arch_gate, gp + Vector2(0, -10.0 * z), 68.0 * z, 0.0, Color.WHITE)
				else:
					c.draw_circle(gp, 13.0 * z, Color(0.22, 0.19, 0.26))

	_draw_hazards(arena, c, z)
	_draw_enemy_telegraphs(arena, c, z)

static func _draw_twin_branch_gates(arena: CombatArena, c: CanvasItem, rm: Dictionary, z: float) -> void:
	var r_idx: int = int(rm.get("index", 1))
	var opts: Array = rm.get("gate_options", [])
	var chosen_side: int = int(rm.get("chosen_side", -1))
	var is_active_fork: bool = (arena.phase == CombatArena.RunPhase.GATE_SELECT and r_idx == arena.current_room)
	var pulse := 0.84 + 0.18 * sin(arena._torch_phase * 2.4)

	# 北墙中央隔离石墩，强化双门分岔的物理建筑感
	var mid_p := arena._world_to_screen(Vector2(float(rm["center"].x), float(rm["center"].y) - GameData.ROOM_LENGTH * 0.5))
	c.draw_rect(Rect2(mid_p + Vector2(-14.0 * z, -12.0 * z), Vector2(28.0 * z, 24.0 * z)), Color(0.14, 0.12, 0.18))
	c.draw_rect(Rect2(mid_p + Vector2(-14.0 * z, -12.0 * z), Vector2(28.0 * z, 24.0 * z)), Color(0.46, 0.42, 0.54), false, 2.0 * z)

	for side_i in range(2):
		var gw := arena.get_gate_world_pos(rm, side_i)
		var g_center := arena._world_to_screen(gw)
		var g_left := arena._world_to_screen(gw + Vector2(-58.0, 0.0))
		var g_right := arena._world_to_screen(gw + Vector2(58.0, 0.0))
		var opt: Dictionary = opts[side_i] if side_i < opts.size() else {}
		var g_col: Color = opt.get("color", Color(1.0, 0.84, 0.30))

		if chosen_side == side_i:
			# 已破开的分岔传送门
			c.draw_line(g_left, g_right, Color(g_col.r, g_col.g, g_col.b, 0.38), 11.0 * z)
		elif is_active_fork:
			# 双门已点燃待选：旋转魔法门涡 + 炫彩能量拱门
			c.draw_line(g_left, g_right, Color(g_col.r, g_col.g, g_col.b, 0.28 * pulse), 16.0 * z)
			c.draw_line(g_left, g_right, Color(g_col.r, g_col.g, g_col.b, 0.92), 5.0 * z)
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, g_center + Vector2(0.0, -4.0 * z), 78.0 * z * pulse, arena._torch_phase * (0.65 if side_i == 0 else -0.65), Color(g_col.r, g_col.g, g_col.b, 0.78))
		else:
			# 战斗期间或未选中的一侧：暗铁门闸 + 微弱预告符文点
			c.draw_line(g_left, g_right, Color(0.14, 0.11, 0.17), 12.0 * z)
			var bar_col := Color(g_col.r, g_col.g, g_col.b, 0.55) if chosen_side < 0 else Color(0.28, 0.25, 0.32, 0.75)
			c.draw_line(g_left, g_right, bar_col, 4.5 * z)
			for bar_i in range(3):
				var bp := g_left.lerp(g_right, float(bar_i + 1) / 4.0)
				c.draw_circle(bp, 3.6 * z, bar_col.lightened(0.25))

		for gp: Vector2 in [g_left, g_right]:
			if ArtAssets.spr_prop_arch_gate != null:
				_draw_ground_shadow(c, gp + Vector2(0, 12.0 * z), 22.0 * z, 12.0 * z)
				_draw_tex_centered(c, ArtAssets.spr_prop_arch_gate, gp + Vector2(0, -8.0 * z), 58.0 * z, 0.0, Color.WHITE)
			else:
				c.draw_circle(gp, 11.0 * z, Color(0.22, 0.19, 0.26))

		# 拱门顶浮空符文徽章（高对比圆盾，战斗中弱预告、选门时高亮点燃）
		if not opt.is_empty() and (chosen_side < 0 or chosen_side == side_i):
			var badge_p := g_center + Vector2(0.0, -34.0 * z)
			var b_alpha := 0.98 if is_active_fork else (0.72 if chosen_side == side_i else 0.52)
			var br := (18.0 if is_active_fork else 14.0) * z * (pulse if is_active_fork else 1.0)
			c.draw_circle(badge_p, br + 3.0 * z, Color(0.06, 0.05, 0.09, b_alpha))
			c.draw_circle(badge_p, br, Color(g_col.r * 0.28, g_col.g * 0.28, g_col.b * 0.28, b_alpha))
			c.draw_arc(badge_p, br, 0.0, TAU, 22, Color(g_col.r, g_col.g, g_col.b, b_alpha), 2.8 * z)

static func _draw_hazards(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var pulse := 0.86 + 0.14 * sin(arena._torch_phase * 2.2)
	for h in arena.hazards:
		match h.kind:
			HazardEntity.Kind.LAVA_LINE:
				var p1 := arena._world_to_screen(h.pos)
				var p2 := arena._world_to_screen(h.end_pos)
				c.draw_line(p1, p2, Color(0.18, 0.04, 0.02, 0.78), 38.0 * z)
				c.draw_line(p1, p2, Color(1.0, 0.34, 0.08, 0.68 * pulse), 25.0 * z)
				c.draw_line(p1, p2, Color(1.0, 0.80, 0.24, 0.92), 8.5 * z)
			HazardEntity.Kind.FIRE_RING:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				if ArtAssets.tex_vortex_flame != null:
					_draw_tex_centered(c, ArtAssets.tex_vortex_flame, cp, r * 2.15, arena._torch_phase * 0.32, Color(1.0, 0.44, 0.12, 0.42 * pulse))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.02, -arena._torch_phase * 0.22, Color(1.0, 0.62, 0.18, 0.58))
			HazardEntity.Kind.BLOOD_POOL:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				if h.pool_style == "acid":
					c.draw_circle(cp, r, Color(0.16, 0.56, 0.14, 0.44))
					if ArtAssets.tex_blood_splat != null:
						_draw_tex_centered(c, ArtAssets.tex_blood_splat, cp, r * 2.35, float(int(h.pos.x)) * 0.1, Color(0.28, 0.94, 0.24, 0.72))
					c.draw_arc(cp, r, 0.0, TAU, 28, Color(0.46, 1.0, 0.36, 0.86), 2.8 * z)
					var abub := (5.0 + 7.0 * fmod(arena._torch_phase * 0.65 + h.pos.x * 0.02, 1.0)) * z
					c.draw_arc(cp + Vector2(sin(arena._torch_phase * 2.0 + h.pos.y) * r * 0.35, cos(arena._torch_phase * 1.6) * r * 0.22), abub, 0.0, TAU, 10, Color(0.78, 1.0, 0.58, 0.82), 1.8 * z)
				elif h.pool_style == "fire":
					c.draw_circle(cp, r, Color(0.86, 0.26, 0.06, 0.36))
					if ArtAssets.tex_vortex_flame != null:
						_draw_tex_centered(c, ArtAssets.tex_vortex_flame, cp, r * 2.15, arena._torch_phase * 0.42, Color(1.0, 0.46, 0.12, 0.58 * pulse))
					c.draw_arc(cp, r, 0.0, TAU, 28, Color(1.0, 0.62, 0.18, 0.88), 2.8 * z)
				else:
					if ArtAssets.tex_blood_splat != null:
						_draw_tex_centered(c, ArtAssets.tex_blood_splat, cp, r * 2.40, float(int(h.pos.x)) * 0.1, Color(0.92, 0.14, 0.22, 0.78))
					c.draw_arc(cp, r, 0.0, TAU, 28, Color(0.98, 0.20, 0.30, 0.75), 2.5 * z)
			HazardEntity.Kind.DELAYED_QUAKE:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.0, -arena._torch_phase * 0.45, Color(1.0, 0.68, 0.20, 0.60))
			HazardEntity.Kind.VOLCANO_PLUME:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				var prog := clampf(1.0 - (h.life / maxf(0.01, h.max_life)), 0.0, 1.0)
				c.draw_circle(cp, r, Color(0.98, 0.24, 0.08, 0.18))
				c.draw_circle(cp, r * prog, Color(1.0, 0.42, 0.12, 0.46))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.02, arena._torch_phase * 0.5, Color(1.0, 0.58, 0.16, 0.82))
				c.draw_arc(cp, r, 0.0, TAU, 32, Color(1.0, 0.64, 0.20, 0.94), 3.2 * z)
				# 坠落陨石焰尾预告（随 prog 俯冲逼近地面）
				var drop_h := lerpf(210.0, 14.0, prog * prog) * z
				var meteor_p := cp + Vector2(drop_h * 0.24, -drop_h)
				var tail_p := meteor_p + Vector2(18.0, -56.0) * z
				c.draw_line(meteor_p, tail_p, Color(1.0, 0.40, 0.10, 0.42 + prog * 0.45), 11.0 * z)
				c.draw_line(meteor_p, tail_p, Color(1.0, 0.88, 0.46, 0.65 + prog * 0.30), 4.0 * z)
				c.draw_circle(meteor_p, (7.0 + prog * 4.5) * z, Color(1.0, 0.62, 0.18, 0.92))
				c.draw_circle(meteor_p, (3.4 + prog * 2.0) * z, Color(1.0, 0.96, 0.80, 0.96))

static func _draw_enemy_telegraphs(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for e in arena._get_alive_enemies():
		# A. 高危不可打断重劈（缝合怪帕奇维克 / 铁棘领主 / 织焰者 / 碎颅重甲卫）：地面扇形顺劈充能预警 + 盾反窗口青白闪亮
		if e.is_heavy_windup and e.attack_windup_pending and e.attack_windup_max > 0.01:
			var esp := arena._world_to_screen(e.pos)
			var wprog := clampf(1.0 - (e.attack_windup / e.attack_windup_max), 0.0, 1.0)
			var parry_now := e.attack_windup <= 0.48
			var cone_r := (e.attack_range + 42.0) * z
			var half_ang := 0.95
			var segs := 14
			var outer_pts := PackedVector2Array([esp])
			var fill_pts := PackedVector2Array([esp])
			for si in range(segs + 1):
				var ang := e.visual_facing - half_ang + (half_ang * 2.0) * (float(si) / float(segs))
				var dir := Vector2(cos(ang), sin(ang))
				outer_pts.append(esp + dir * cone_r)
				fill_pts.append(esp + dir * (cone_r * wprog))
			var base_c := Color(0.28, 0.88, 1.0, 0.18) if parry_now else (Color(0.32, 0.84, 0.28, 0.16) if e.boss_variant == "patchwerk" else Color(0.96, 0.26, 0.16, 0.16))
			var fill_c := Color(0.45, 0.96, 1.0, 0.36) if parry_now else (Color(0.42, 0.96, 0.32, 0.34) if e.boss_variant == "patchwerk" else Color(1.0, 0.34, 0.18, 0.34))
			var rim_c := Color(0.62, 1.0, 1.0, 0.96) if parry_now else (Color(0.48, 1.0, 0.36, 0.88) if e.boss_variant == "patchwerk" else Color(1.0, 0.44, 0.24, 0.90))
			c.draw_colored_polygon(outer_pts, base_c)
			if wprog > 0.04:
				c.draw_colored_polygon(fill_pts, fill_c)
			c.draw_arc(esp, cone_r, e.visual_facing - half_ang, e.visual_facing + half_ang, segs, rim_c, (4.2 if parry_now else 2.8) * z)
			c.draw_line(esp, outer_pts[1], rim_c, 2.2 * z)
			c.draw_line(esp, outer_pts[outer_pts.size() - 1], rim_c, 2.2 * z)

		# B. 3 位 Boss 专属施法地面预告（炎爆扇弹道预览 / 血肉钩锁毒链准线 / 暗影核弹重力聚能环）
		if e.is_casting and e.archetype == EnemyEntity.Archetype.BOSS:
			var esp := arena._world_to_screen(e.pos)
			var cprog := clampf(e.cast_elapsed / maxf(0.01, e.cast_duration), 0.0, 1.0)
			match e.cast_kind:
				"flame_volley":
					var base_ang := (arena.warrior.pos - e.pos).angle()
					var offsets: Array = [-0.42, -0.21, 0.0, 0.21, 0.42] if e.boss_phase2 else [-0.26, 0.0, 0.26]
					var ray_len := lerpf(110.0, 265.0, cprog)
					for off in offsets:
						var dir := Vector2(cos(base_ang + float(off)), sin(base_ang + float(off)))
						var p_end := arena._world_to_screen(e.pos + dir * ray_len)
						c.draw_line(esp, p_end, Color(1.0, 0.44, 0.12, 0.18 + cprog * 0.36), 8.5 * z)
						c.draw_line(esp, p_end, Color(1.0, 0.86, 0.36, 0.36 + cprog * 0.52), 2.4 * z)
				"meat_hook":
					var wsp := arena._world_to_screen(arena.warrior.pos)
					var pulse_h := 0.55 + 0.45 * sin(arena._torch_phase * 5.0)
					c.draw_line(esp, wsp, Color(0.32, 0.92, 0.30, (0.25 + cprog * 0.45) * pulse_h), 7.0 * z)
					c.draw_line(esp, wsp, Color(0.76, 1.0, 0.62, 0.50 + cprog * 0.45), 2.2 * z)
					c.draw_arc(wsp, (26.0 - cprog * 10.0) * z, 0.0, TAU, 18, Color(0.46, 1.0, 0.38, 0.85), 2.6 * z)
				"boss_fireball":
					var shrink_r := lerpf(118.0, 26.0, cprog) * z
					c.draw_arc(esp, shrink_r, 0.0, TAU, 28, Color(0.78, 0.32, 1.0, 0.35 + cprog * 0.58), 4.0 * z)
					c.draw_arc(esp, shrink_r * 0.68, 0.0, TAU, 22, Color(0.94, 0.66, 1.0, 0.28 + cprog * 0.52), 2.2 * z)

		if not e.is_telegraphing:
			continue
		var cp := arena._world_to_screen(e.telegraph_pos)
		var max_r := e.telegraph_radius * z
		var prog := clampf(e.telegraph_elapsed / maxf(0.01, e.telegraph_duration), 0.0, 1.0)
		var rem := maxf(0.0, e.telegraph_duration - e.telegraph_elapsed)
		var w_inside := arena.warrior.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + arena.warrior.get_current_radius()
		var parry_hot := (rem <= 0.48 and w_inside)
		var base_fill := Color(1.0, 0.36, 0.12, 0.22) if e.is_bomb_fusing else Color(0.92, 0.12, 0.16, 0.16)
		var prog_fill := Color(1.0, 0.44, 0.14, 0.42) if e.is_bomb_fusing else Color(1.0, 0.20, 0.22, 0.36)
		c.draw_circle(cp, max_r, base_fill)
		c.draw_circle(cp, max_r * prog, prog_fill)
		if ArtAssets.tex_rune_ring != null:
			var ring_col := Color(0.45, 0.98, 1.0, 0.90) if parry_hot else (Color(1.0, 0.56, 0.18, 0.80) if e.is_bomb_fusing else Color(1.0, 0.28, 0.28, 0.72))
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, max_r * 2.04, arena._torch_phase * (0.95 if parry_hot else 0.38), ring_col)
		var rim_col := Color(0.55, 0.98, 1.0, 1.0) if parry_hot else (Color(1.0, 0.52, 0.16, 0.98) if e.is_bomb_fusing else Color(1.0, 0.34, 0.30, 0.96))
		c.draw_arc(cp, max_r, 0.0, TAU, 36, rim_col, (5.2 if parry_hot else 3.6) * z)
		if e.archetype == EnemyEntity.Archetype.BOSS and arena._default_font != null and w_inside:
			var dodge_txt := "◆ 盾反 / ▲ 大跳!" if parry_hot else "▲ 大跳躲避!"
			var dodge_col := Color(0.62, 1.0, 1.0) if parry_hot else Color(1.0, 0.86, 0.38)
			c.draw_string_outline(arena._default_font, cp + Vector2(-78.0, -max_r - 8.0), dodge_txt, HORIZONTAL_ALIGNMENT_CENTER, 156.0, 12, 3, Color(0.05, 0.03, 0.06))
			c.draw_string(arena._default_font, cp + Vector2(-78.0, -max_r - 8.0), dodge_txt, HORIZONTAL_ALIGNMENT_CENTER, 156.0, 12, dodge_col)

static func draw_decal_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	for d in arena.decals:
		var prog := d.progress()
		var alpha := clampf((1.0 - prog) / 0.35, 0.0, 1.0)
		var sp := arena._world_to_screen(d.pos)
		match d.kind:
			VfxItem.Kind.CRATER:
				if ArtAssets.tex_crater_decal != null:
					_draw_tex_centered(c, ArtAssets.tex_crater_decal, sp, d.radius * 2.2 * z, d.angle, Color(1.0, 1.0, 1.0, alpha * 0.90))
			VfxItem.Kind.BLOOD_DECAL:
				if ArtAssets.tex_blood_splat != null:
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, sp, d.radius * 2.2 * z, d.angle, Color(0.88, 0.14, 0.20, alpha * 0.72))
			VfxItem.Kind.SCORCH_DECAL:
				if ArtAssets.tex_glow_soft != null:
					_draw_tex_centered(c, ArtAssets.tex_glow_soft, sp, d.radius * 2.4 * z, d.angle, Color(0.05, 0.03, 0.08, alpha * 0.75))

static func draw_entity_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	_draw_destructibles(arena, c, z)
	_draw_smoke_and_afterimages(arena, c, z)
	_draw_enemies(arena, c, z)
	_draw_warrior(arena, c, z)
	_draw_debris(arena, c, z)
	_draw_leap_aim_guide(arena, c, z)
	_draw_projectiles(arena, c, z)

static func _draw_destructibles(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for d in arena.destructibles:
		var sp := arena._world_to_screen(d.pos)
		var r := d.radius * z
		if d.broken:
			# 击碎后保留 Blender 3D 碎裂木桶板 / 倾倒火盆残骸，增强战场真实破坏感
			var br_tex := ArtAssets.spr_prop_barrel_broken if d.kind == DestructibleEntity.Kind.BARREL else ArtAssets.spr_prop_brazier_broken
			if br_tex != null:
				_draw_tex_centered(c, br_tex, sp + Vector2(0, 2.0 * z), r * 2.65, 0.0, Color(0.85, 0.84, 0.88, 0.86))
			continue
		_draw_ground_shadow(c, sp + Vector2(0, 8.0 * z), r * 1.25, r * 0.78)
		if d.kind == DestructibleEntity.Kind.BARREL and ArtAssets.spr_prop_barrel != null:
			_draw_tex_centered(c, ArtAssets.spr_prop_barrel, sp + Vector2(0, -3.0 * z), r * 2.75, 0.0, Color.WHITE)
		elif d.kind == DestructibleEntity.Kind.BRAZIER and ArtAssets.spr_prop_brazier != null:
			_draw_tex_centered(c, ArtAssets.spr_prop_brazier, sp + Vector2(0, -3.0 * z), r * 2.85, 0.0, Color.WHITE)
		else:
			c.draw_circle(sp, r, Color(0.46, 0.28, 0.15))

static func _draw_smoke_and_afterimages(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var w_spr := ArtAssets.get_warrior_sprite(arena.warrior.spec_id)
	for v in arena.vfx_items:
		var prog := v.progress()
		var a := 1.0 - prog
		if v.kind == VfxItem.Kind.SMOKE_PUFF:
			var sp := arena._world_to_screen(v.pos)
			var sz := lerpf(v.radius, v.max_radius, prog) * 2.0 * z
			var col := v.color
			col.a *= a
			if ArtAssets.tex_smoke_puff != null:
				_draw_tex_centered(c, ArtAssets.tex_smoke_puff, sp, sz, v.angle + prog * 0.8, col)
		elif v.kind == VfxItem.Kind.AFTERIMAGE:
			var sp := arena._world_to_screen(v.pos)
			var col := v.color
			col.a = a * 0.56
			if w_spr != null:
				_draw_tex_centered(c, w_spr, sp, v.radius * 3.25 * z, v.angle, col)

static func _draw_debris(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for v in arena.vfx_items:
		if v.kind != VfxItem.Kind.DEBRIS:
			continue
		var a := 1.0 - v.progress()
		var ground_sp := arena._world_to_screen(v.pos)
		var sp := ground_sp + Vector2(0.0, -v.z_height * z)
		var sz := v.radius * z * clampf(a * 1.4, 0.35, 1.0)
		c.draw_circle(ground_sp + Vector2(0, 2.0), sz * 0.8, Color(0, 0, 0, 0.38 * a))
		c.draw_set_transform(sp, v.angle, Vector2.ONE)
		var poly := PackedVector2Array([
			Vector2(-sz, -sz * 0.5),
			Vector2(sz * 0.7, -sz * 0.8),
			Vector2(sz, sz * 0.6),
			Vector2(-sz * 0.6, sz * 0.8),
		])
		var col := v.color
		col.a = a
		c.draw_colored_polygon(poly, col)
		c.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.06, 0.04, 0.08, a), 1.5)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_enemies(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var threshold := arena.warrior.get_execute_threshold()
	var free_exec := arena.warrior.free_execute_timer > 0.0
	var alive := arena._get_alive_enemies()
	var primary_target := arena._find_nearest_enemy(arena.warrior.pos, alive)

	# 暗影祭司 & 邪能水晶绿光守护连线（绘制在怪物实体下方但清晰穿透）
	for e in alive:
		if e.archetype == EnemyEntity.Archetype.PRIEST and e.heal_link_target_id > 0 and e.stun_timer <= 0.0 and e.fear_timer <= 0.0:
			for ally in alive:
				if ally.id == e.heal_link_target_id:
					var p0 := arena._world_to_screen(e.pos)
					var p1 := arena._world_to_screen(ally.pos)
					var pulse := 0.65 + 0.35 * sin(arena._torch_phase * 3.0 + float(e.id))
					c.draw_line(p0, p1, Color(0.18, 0.88, 0.48, 0.42 * pulse), 8.5 * z)
					c.draw_line(p0, p1, Color(0.55, 1.0, 0.72, 0.92 * pulse), 3.0 * z)
					var orb_t := fmod(arena._torch_phase * 0.36 + float(e.id) * 0.25, 1.0)
					var orb_p := p0.lerp(p1, orb_t)
					c.draw_circle(orb_p, 5.2 * z, Color(0.65, 1.0, 0.78, 0.96))
					break
		elif e.archetype == EnemyEntity.Archetype.CRYSTAL:
			var cp0 := arena._world_to_screen(e.pos) + Vector2(0.0, -14.0 * z)
			var cpulse := 0.68 + 0.32 * sin(arena._torch_phase * 3.4 + float(e.id))
			for ally in alive:
				if ally.archetype == EnemyEntity.Archetype.CRYSTAL:
					continue
				var cp1 := arena._world_to_screen(ally.pos)
				c.draw_line(cp0, cp1, Color(0.18, 0.92, 0.52, 0.32 * cpulse), 7.5 * z)
				c.draw_line(cp0, cp1, Color(0.58, 1.0, 0.76, 0.85 * cpulse), 2.4 * z)
				var bt := fmod(arena._torch_phase * 0.42 + float(ally.id) * 0.29, 1.0)
				c.draw_circle(cp0.lerp(cp1, bt), 4.4 * z, Color(0.66, 1.0, 0.80, 0.94))

	for e in alive:
		var walk_t := arena._torch_phase * 2.1 + float(e.id) * 1.3
		var bob := 0.0 if e.archetype == EnemyEntity.Archetype.CRYSTAL else sin(walk_t) * 2.2 * z
		var sway := 0.0 if e.archetype == EnemyEntity.Archetype.CRYSTAL else sin(walk_t * 0.85) * 0.09
		var jitter := Vector2(randf_range(-3.6, 3.6), randf_range(-3.6, 3.6)) * z if (e.hit_jitter > 0.0 and (arena.hitstop_timer > 0.0 or e.hit_flash > 0.04)) else Vector2.ZERO
		var ground_sp := arena._world_to_screen(e.pos)
		var sp := ground_sp + Vector2(0.0, bob) + jitter
		var r := e.radius * z

		# 1. 柔和地面椭圆影
		_draw_ground_shadow(c, ground_sp + Vector2(0, 8.0 * z), r * 1.24, r * 0.82)

		# 2. 当前主目标脚下战术锁敌准星（清晰指示普攻/打断/盾反/斩杀焦点）
		if e == primary_target and arena.phase == CombatArena.RunPhase.FIGHTING:
			var ret_col := Color(1.0, 0.18, 0.28, 0.88) if (free_exec or e.is_executable(threshold)) else (Color(1.0, 0.86, 0.18, 0.88) if (e.is_casting and e.cast_interruptible) else (Color(0.58, 0.84, 1.0, 0.90) if e.is_casting else Color(0.88, 0.70, 0.36, 0.45)))
			var rr := r + 10.0 * z
			for k in range(4):
				var a0 := float(k) * (PI * 0.5) + arena._torch_phase * 0.12
				c.draw_arc(ground_sp, rr, a0 - 0.24, a0 + 0.24, 6, ret_col, 2.6 * z)

		# 3. 施法光环（金色=冲锋可打断 / 青紫=不可打断盾反高光）& Boss/兵种专属地面环
		if e.is_casting and ArtAssets.tex_rune_ring != null:
			var cast_ring_col := Color(1.0, 0.86, 0.18, 0.90) if e.cast_interruptible else Color(0.64, 0.46, 1.0, 0.92)
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * 3.6, arena._torch_phase * (0.65 if e.cast_interruptible else -0.90), cast_ring_col)
		if e.archetype == EnemyEntity.Archetype.PRIEST and ArtAssets.tex_rune_ring != null:
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * 2.85, arena._torch_phase * 0.35, Color(0.28, 0.96, 0.56, 0.70))
		if e.archetype == EnemyEntity.Archetype.CRYSTAL and ArtAssets.tex_rune_ring != null:
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * 3.25, -arena._torch_phase * 0.42, Color(0.24, 0.98, 0.54, 0.82))
		if e.archetype == EnemyEntity.Archetype.GOBLIN and ArtAssets.tex_rune_ring != null:
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * 2.80, arena._torch_phase * 0.55, Color(1.0, 0.86, 0.24, 0.80))
		if e.archetype == EnemyEntity.Archetype.BOSS and ArtAssets.tex_rune_ring != null:
			var b_col := Color(1.0, 0.22, 0.14, 0.78) if e.boss_phase2 else Color(e.get_body_color().r, e.get_body_color().g, e.get_body_color().b, 0.48)
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * (3.4 if e.boss_phase2 else 2.95), -arena._torch_phase * (0.45 if e.boss_phase2 else 0.18), b_col)

		if e.warded_timer > 0.0:
			c.draw_arc(ground_sp, r + 7.5 * z, 0.0, TAU, 22, Color(0.32, 0.96, 0.58, 0.88), 2.8 * z)
		if e.stagger_timer > 0.0:
			var st_pulse := 1.0 + sin(arena._torch_phase * 3.0) * 0.08
			c.draw_arc(ground_sp, (r + 11.0 * z) * st_pulse, 0.0, TAU, 24, Color(0.42, 0.95, 1.0, 0.96), 3.6 * z)
		if e.thorns_timer > 0.0:
			var th_pulse := 1.0 + sin(arena._torch_phase * 3.5) * 0.06
			c.draw_arc(ground_sp, (r + 13.0 * z) * th_pulse, 0.0, TAU, 20, Color(1.0, 0.32, 0.18, 0.95), 4.0 * z)
			for spike_i in range(8):
				var sa := arena._torch_phase * 0.6 + float(spike_i) * (TAU / 8.0)
				var s_in := ground_sp + Vector2(cos(sa), sin(sa)) * (r + 9.0 * z)
				var s_out := ground_sp + Vector2(cos(sa), sin(sa)) * (r + 20.0 * z)
				c.draw_line(s_in, s_out, Color(1.0, 0.78, 0.28, 0.95), 2.8 * z)

		if free_exec or e.is_executable(threshold):
			var pulse := 1.0 + sin(arena._torch_phase * 2.5) * 0.11
			c.draw_arc(ground_sp, (r + 10.0 * z) * pulse, 0.0, TAU, 26, Color(1.0, 0.14, 0.26, 0.96), 3.4 * z)
		if e.bolster_stacks > 0:
			c.draw_arc(ground_sp, r + 6.5 * z, 0.0, TAU, 20, Color(1.0, 0.62, 0.16, 0.88), 2.5 * z)
		if e.sunder_timer > 0.0:
			c.draw_arc(ground_sp, r + 4.0 * z, 0.0, TAU, 20, Color(1.0, 0.76, 0.22, 0.86), 2.2 * z)
		if e.slow_timer > 0.0:
			c.draw_arc(ground_sp, r + 2.0 * z, 0.0, TAU, 18, Color(0.38, 0.88, 1.0, 0.88), 2.0 * z)

		# 4. 邪能水晶柱专属多面体棱柱渲染（非人形怪）
		if e.archetype == EnemyEntity.Archetype.CRYSTAL:
			var cpulse := 0.92 + 0.12 * sin(arena._torch_phase * 3.0 + float(e.id))
			var hover_y := sin(arena._torch_phase * 1.9 + float(e.id)) * 4.0 * z
			var base_p := ground_sp + Vector2(0.0, 4.0 * z)
			c.draw_circle(base_p, r * 1.15, Color(0.10, 0.12, 0.15, 0.96))
			c.draw_arc(base_p, r * 1.15, 0.0, TAU, 18, Color(0.28, 0.96, 0.56, 0.78), 2.6 * z)
			var ob_p := sp + Vector2(0.0, -14.0 * z + hover_y)
			var ob_col := Color(2.2, 2.4, 2.2) if e.hit_flash > 0.0 else Color(0.22, 0.92, 0.52)
			var ob_poly := PackedVector2Array([
				ob_p + Vector2(0.0, -r * 1.65 * cpulse),
				ob_p + Vector2(r * 0.78, -r * 0.35),
				ob_p + Vector2(r * 0.58, r * 0.88),
				ob_p + Vector2(0.0, r * 1.12),
				ob_p + Vector2(-r * 0.58, r * 0.88),
				ob_p + Vector2(-r * 0.78, -r * 0.35),
			])
			c.draw_colored_polygon(ob_poly, ob_col.darkened(0.24))
			var facet_poly := PackedVector2Array([
				ob_p + Vector2(0.0, -r * 1.65 * cpulse),
				ob_p + Vector2(r * 0.78, -r * 0.35),
				ob_p + Vector2(0.0, r * 0.35),
				ob_p + Vector2(-r * 0.32, -r * 0.55),
			])
			c.draw_colored_polygon(facet_poly, ob_col.lightened(0.22))
			c.draw_circle(ob_p + Vector2(0.0, -r * 0.42), r * 0.28, Color(0.86, 1.0, 0.90, 0.95))
			# 环绕水晶碎晶
			for sh_i in range(3):
				var sa := arena._torch_phase * 1.6 + float(sh_i) * (TAU / 3.0)
				var shp := ob_p + Vector2(cos(sa) * r * 1.25, sin(sa) * r * 0.65)
				c.draw_circle(shp, 4.5 * z, Color(0.42, 1.0, 0.66, 0.95))
			continue

		# 4b. Blender 3D 预渲染怪物（4 帧）与 Boss（6 帧）序列帧动画 + 兵种差异化色调
		var is_boss := (e.archetype == EnemyEntity.Archetype.BOSS)
		var sheet := ArtAssets.get_enemy_sheet(e.archetype, e.boss_variant)
		var spr_scale_mult := 4.78 if is_boss else (4.45 if e.archetype == EnemyEntity.Archetype.ELITE else (4.15 if e.archetype == EnemyEntity.Archetype.SHIELD_BEARER else (3.70 if e.is_skeleton_swarm else 4.35)))
		var draw_sz := r * spr_scale_mult
		var base_mod := Color.WHITE
		match e.archetype:
			EnemyEntity.Archetype.MELEE:
				if e.is_skeleton_swarm:
					base_mod = Color(1.30, 1.26, 1.18, 1.0)
			EnemyEntity.Archetype.SHIELD_BEARER:
				base_mod = Color(0.76, 0.90, 1.18, 1.0)
			EnemyEntity.Archetype.PRIEST:
				base_mod = Color(0.64, 1.18, 0.84, 1.0)
			EnemyEntity.Archetype.BOMBER:
				var f_flash := 0.28 * sin(arena._torch_phase * (7.0 if e.is_bomb_fusing else 2.2))
				base_mod = Color(1.32 + f_flash, 0.72 + f_flash * 0.5, 0.36, 1.0)
			EnemyEntity.Archetype.GOBLIN:
				base_mod = Color(1.26, 1.08, 0.52, 1.0)
			EnemyEntity.Archetype.BOSS:
				if e.boss_phase2:
					base_mod = Color(1.22, 0.88, 0.85, 1.0)
		var mod := Color(2.5, 2.4, 2.2, 1.0) if e.hit_flash > 0.0 else (Color(0.78, 0.94, 1.25, 1.0) if e.stagger_timer > 0.0 else base_mod)
		if sheet != null:
			var f_count: int = 6 if is_boss else 4
			var f_idx: int = 0
			if is_boss:
				if e.is_casting or e.is_telegraphing or e.is_heavy_windup:
					var prog: float = clampf(e.cast_elapsed / maxf(0.01, e.cast_duration), 0.0, 1.0) if e.is_casting else 0.7
					f_idx = 4 if prog < 0.65 else 5
				elif e.boss_phase2:
					f_idx = int(floorf(walk_t * 1.45)) % 6
				else:
					f_idx = int(floorf(walk_t * 0.95)) % 4
			else:
				if e.is_casting or e.is_telegraphing or e.is_heavy_windup:
					f_idx = 3
				else:
					f_idx = int(floorf(walk_t * (1.85 if e.archetype == EnemyEntity.Archetype.GOBLIN else 1.15))) % 4
			_draw_sheet_frame(c, sheet, f_idx, f_count, sp, draw_sz, e.visual_facing + sway, e.visual_scale, mod)
		else:
			var spr := ArtAssets.get_enemy_sprite(e.archetype, e.boss_variant)
			if spr != null:
				c.draw_set_transform(sp, e.visual_facing + sway, e.visual_scale)
				c.draw_texture_rect(spr, Rect2(-draw_sz * 0.5, -draw_sz * 0.5, draw_sz, draw_sz), false, mod)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 财宝地精背负的巨型鼓囊金币钱袋 + 闪耀金币高光（一眼认出高价值追杀目标！）
		if e.archetype == EnemyEntity.Archetype.GOBLIN:
			var back_dir := -Vector2(cos(e.visual_facing), sin(e.visual_facing))
			var sack_p := sp + back_dir * (r * 0.78) + Vector2(0.0, -4.0 * z)
			c.draw_circle(sack_p, r * 0.82, Color(0.54, 0.34, 0.12))
			c.draw_arc(sack_p, r * 0.82, 0.0, TAU, 18, Color(1.0, 0.82, 0.24), 2.6 * z)
			c.draw_circle(sack_p + Vector2(-3.0 * z, -4.0 * z), r * 0.34, Color(1.0, 0.86, 0.26))
			c.draw_circle(sack_p + Vector2(4.0 * z, -2.0 * z), r * 0.26, Color(1.0, 0.96, 0.62))
			c.draw_circle(sack_p + Vector2(0.0, 3.0 * z), r * 0.22, Color(0.96, 0.74, 0.16))

		# 铁盾塔卫正面重型塔盾 + 135° 正面格挡能量弧（清晰提示：冲锋破盾 / 大跳绕背）
		if e.has_frontal_shield():
			var fdir := Vector2(cos(e.visual_facing), sin(e.visual_facing))
			if ArtAssets.spr_shield_prot != null:
				_draw_tex_centered(c, ArtAssets.spr_shield_prot, sp + fdir * (r * 0.92), r * 2.25, e.visual_facing + PI * 0.5, Color(0.86, 0.96, 1.15, 1.0))
			c.draw_arc(sp, r + 9.5 * z, e.visual_facing - 1.15, e.visual_facing + 1.15, 14, Color(0.42, 0.86, 1.0, 0.92), 4.2 * z)
			c.draw_arc(sp, r + 6.0 * z, e.visual_facing - 1.08, e.visual_facing + 1.08, 12, Color(0.86, 0.97, 1.0, 0.72), 2.0 * z)

		# 瘟疫自爆尸核心荧光脓囊（自爆倒计时急促脉动）
		if e.archetype == EnemyEntity.Archetype.BOMBER:
			var b_pulse := 0.78 + 0.34 * sin(arena._torch_phase * (8.5 if e.is_bomb_fusing else 2.5))
			c.draw_circle(sp, r * 0.42 * b_pulse, Color(1.0, 0.52, 0.14, 0.92))
			c.draw_circle(sp, r * 0.22 * b_pulse, Color(1.0, 0.96, 0.72, 0.98))

		# 烈焰织法者环绕烈焰法球
		if e.archetype == EnemyEntity.Archetype.BOSS and e.boss_variant == "flame_weaver":
			for orb_i in range(3):
				var oa := arena._torch_phase * (1.35 if e.boss_phase2 else 0.9) + float(orb_i) * (TAU / 3.0)
				var op := sp + Vector2(cos(oa), sin(oa)) * (r * 1.72)
				c.draw_circle(op, 9.0 * z, Color(1.0, 0.50, 0.12))
				c.draw_circle(op, 4.2 * z, Color(1.0, 0.96, 0.78))

		# 近战抬手前摇预警（高危不可打断重劈使用高对比青白弹反闪弧！）
		if e.attack_windup_pending and e.attack_windup_max > 0.01:
			var wp_prog := clampf(1.0 - (e.attack_windup / e.attack_windup_max), 0.0, 1.0)
			if e.is_heavy_windup:
				var parry_col := Color(0.58, 0.98, 1.0, 0.85 + wp_prog * 0.15) if e.attack_windup <= 0.48 else Color(1.0, 0.42, 0.24, 0.72 + wp_prog * 0.25)
				var w_rad := r + (14.0 + wp_prog * 10.0) * z
				c.draw_arc(sp, w_rad, e.visual_facing - 0.95, e.visual_facing + 0.95, 16, parry_col, (4.2 + wp_prog * 3.0) * z)
			else:
				var w_col := Color(1.0, 0.36, 0.18, 0.55 + wp_prog * 0.40) if (e.archetype == EnemyEntity.Archetype.BOSS or e.archetype == EnemyEntity.Archetype.ELITE) else Color(1.0, 0.62, 0.24, 0.45 + wp_prog * 0.38)
				var w_rad := r + (10.0 + wp_prog * 7.0) * z
				c.draw_arc(sp, w_rad, e.visual_facing - 0.72, e.visual_facing + 0.72, 12, w_col, (2.6 + wp_prog * 2.2) * z)

		# 眩晕 / 破防 / 恐惧状态环
		if e.stagger_timer > 0.0:
			var sa := arena._torch_phase * 2.8
			c.draw_arc(sp + Vector2(0, -r * 1.38 - 12.0), 10.0, sa, sa + 4.8, 16, Color(0.45, 0.96, 1.0), 3.4)
		elif e.stun_timer > 0.0:
			var sa := arena._torch_phase * 2.2
			c.draw_arc(sp + Vector2(0, -r * 1.38 - 12.0), 8.5, sa, sa + 4.4, 14, Color(1.0, 0.92, 0.25), 2.8)
		elif e.fear_timer > 0.0:
			c.draw_arc(sp + Vector2(0, -r * 1.38 - 12.0), 8.5, 0.0, TAU, 14, Color(0.86, 0.28, 0.98), 2.8)

static func _draw_warrior(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var w := arena.warrior
	if w.state == WarriorEntity.State.DEAD:
		return
	var ground_sp := arena._world_to_screen(w.pos)
	var walking := (w.state == WarriorEntity.State.AUTO_ADVANCE or arena.phase == CombatArena.RunPhase.TRANSITIONING)
	var walk_bob := (absf(sin(w.stride_phase)) * -3.8 * z) if walking else sin(arena._torch_phase * 0.55) * 1.2 * z
	var walk_sway := (sin(w.stride_phase) * 0.09) if walking else 0.0
	var sp := arena._world_to_screen(w.pos + w.lunge_offset) + Vector2(0.0, -w.leap_height * z + walk_bob)
	var r := w.get_current_radius() * z

	# 1. 柔和地面阴影（随跳跃高度动态缩放）
	var shadow_scale := clampf(1.0 - w.leap_height / 220.0, 0.42, 1.0)
	_draw_ground_shadow(c, ground_sp + Vector2(0, 9.5 * z), r * 1.48 * shadow_scale, r * 0.96 * shadow_scale)

	# 2. 燕尾雕纹物理飘风战袍（中心折痕阴影 + 渐窄燕尾下摆 + 细金镶边）
	var cape_col := Color(0.14, 0.40, 0.78) if w.spec_id == "prot" else (Color(0.76, 0.14, 0.14) if w.spec_id == "fury" else Color(0.66, 0.10, 0.16))
	var trim_col := Color(0.46, 0.86, 1.0, 0.82) if w.spec_id == "prot" else Color(0.92, 0.74, 0.32, 0.80)
	if w.cape_trail.size() >= 4:
		var left_pts := PackedVector2Array()
		var right_pts := PackedVector2Array()
		var mid_pts := PackedVector2Array()
		for i in range(4):
			var pt_s := arena._world_to_screen(w.cape_trail[i])
			var tangent := (w.cape_trail[mini(3, i + 1)] - w.cape_trail[maxi(0, i - 1)]).normalized()
			if tangent.length_squared() < 0.01:
				tangent = -Vector2(cos(w.visual_facing), sin(w.visual_facing))
			var nrm := Vector2(-tangent.y, tangent.x)
			var t_frac := float(i) / 3.0
			var half_w := lerpf(r * 0.56, r * 0.90, pow(t_frac, 0.85))
			var flutter := sin(arena._torch_phase * 2.4 + float(i) * 1.05) * (2.4 * float(i)) * z
			mid_pts.append(pt_s + nrm * (flutter * 0.45))
			left_pts.append(pt_s + nrm * (half_w + flutter))
			right_pts.append(pt_s - nrm * (half_w - flutter))
		var notch_pt := mid_pts[3].lerp(mid_pts[2], 0.36)
		var poly := PackedVector2Array([
			left_pts[0], left_pts[1], left_pts[2], left_pts[3],
			notch_pt,
			right_pts[3], right_pts[2], right_pts[1], right_pts[0],
		])
		if not Geometry2D.triangulate_polygon(poly).is_empty():
			c.draw_colored_polygon(poly, cape_col.darkened(0.24))
		# 中心布料折痕暗带，增强立体布料褶皱感
		var fold_poly := PackedVector2Array([
			mid_pts[0].lerp(left_pts[0], 0.25),
			mid_pts[2].lerp(left_pts[2], 0.32),
			notch_pt,
			mid_pts[2].lerp(right_pts[2], 0.32),
			mid_pts[0].lerp(right_pts[0], 0.25),
		])
		if not Geometry2D.triangulate_polygon(fold_poly).is_empty():
			c.draw_colored_polygon(fold_poly, cape_col.darkened(0.46))
		# 精致燕尾金线勾边
		var hem_line := PackedVector2Array([left_pts[0], left_pts[1], left_pts[2], left_pts[3], notch_pt, right_pts[3], right_pts[2], right_pts[1], right_pts[0]])
		c.draw_polyline(hem_line, trim_col, 1.7 * z)

	# 3. 关节化手绘武器精灵（非传奇按品质着色，传奇呈现专属原画；按三段式挥砍曲线平滑挥舞）
	var wp_tex := ArtAssets.get_weapon_sprite(w.weapon_id)
	var sword_angle := w.spin_angle if w.state == WarriorEntity.State.BLADESTORM else (w.visual_facing + w.get_weapon_swing_offset())
	var wp_len := r * (4.15 if w.spec_id == "arms" else 3.72)
	var wp_mod := Color.WHITE
	if w.weapon_id == "":
		var eq_wp := GameData.get_equipped_item("weapon")
		match str(eq_wp.get("rarity", "common")):
			"common":
				wp_mod = Color(0.76, 0.78, 0.82, 1.0)
			"uncommon":
				wp_mod = Color(0.80, 1.04, 0.86, 1.0)
			"rare":
				wp_mod = Color(0.78, 0.94, 1.16, 1.0)
			"epic":
				wp_mod = Color(1.02, 0.80, 1.16, 1.0)
			"set":
				wp_mod = Color(0.76, 1.14, 1.02, 1.0)
	if wp_tex != null:
		_draw_weapon_sprite(c, wp_tex, sp, sword_angle, wp_len, w.visual_scale, wp_mod)
		if w.spec_id == "fury":
			_draw_weapon_sprite(c, wp_tex, sp, sword_angle + 1.35, wp_len * 0.92, w.visual_scale, wp_mod)

	# 4. Blender 3D 预渲染 8 帧战士序列帧动画（含法线贴图 CanvasTexture，随待机/冲锋奔跑/蓄力重劈实时切帧）
	var body_sheet := ArtAssets.get_warrior_sheet(w.spec_id)
	var body_sz := r * 4.18
	var body_mod := Color(2.5, 2.4, 2.2, 1.0) if w.hit_flash > 0.0 else (Color(1.28, 1.08, 0.62, 1.0) if w.is_avatar_active() else Color.WHITE)
	var w_frame: int = 0
	if w.state == WarriorEntity.State.BLADESTORM:
		w_frame = 6 + (int(floorf(w.spin_angle * 1.6)) & 1)
	elif w.state == WarriorEntity.State.EXECUTING or w.swing_anim_timer > 0.0:
		w_frame = 6 if w.swing_phase < 0.24 else 7
	elif walking or w.state == WarriorEntity.State.CHARGING:
		w_frame = 2 + (int(floorf(w.stride_phase * 0.85)) % 4)
	else:
		w_frame = int(floorf(arena._torch_phase * 0.55)) % 2

	if body_sheet != null:
		_draw_sheet_frame(c, body_sheet, w_frame, 8, sp, body_sz, w.visual_facing + walk_sway, w.visual_scale, body_mod)
	else:
		var body_spr := ArtAssets.get_warrior_sprite(w.spec_id)
		if body_spr != null:
			c.draw_set_transform(sp, w.visual_facing + walk_sway, w.visual_scale)
			c.draw_texture_rect(body_spr, Rect2(-body_sz * 0.5, -body_sz * 0.5, body_sz, body_sz), false, body_mod)
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 防战左手重型塔盾精灵（Blender 3D PBR + 法线）
	if w.spec_id == "prot" and ArtAssets.spr_shield_prot != null:
		var dir := Vector2(cos(w.visual_facing), sin(w.visual_facing))
		var perp := Vector2(-dir.y, dir.x)
		var sh_pos := sp + dir * r * 1.08 - perp * r * 0.88
		_draw_tex_centered(c, ArtAssets.spr_shield_prot, sh_pos, r * 2.02, w.visual_facing + PI * 0.5, Color.WHITE)

	if w.shield_hp > 0.0:
		c.draw_arc(sp, r * 1.56, 0.0, TAU, 26, Color(0.45, 0.88, 1.0, 0.88), 3.2 * z)

static func _draw_sheet_frame(c: CanvasItem, sheet: Texture2D, frame_idx: int, frame_count: int, pos: Vector2, size: float, rot: float, vscale: Vector2, mod: Color) -> void:
	var fw: float = float(sheet.get_width()) / float(maxi(1, frame_count))
	var fh: float = float(sheet.get_height())
	var idx: int = clampi(frame_idx, 0, frame_count - 1)
	var src := Rect2(float(idx) * fw, 0.0, fw, fh)
	c.draw_set_transform(pos, rot, vscale)
	c.draw_texture_rect_region(sheet, Rect2(-size * 0.5, -size * 0.5, size, size), src, mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_weapon_sprite(c: CanvasItem, tex: Texture2D, origin: Vector2, angle: float, size: float, vscale: Vector2, mod: Color = Color.WHITE) -> void:
	# 握柄位于贴图左侧 x = 0.18 处，让武器自然绕战士手部旋转挥劈
	c.draw_set_transform(origin, angle, vscale)
	c.draw_texture_rect(tex, Rect2(-size * 0.18, -size * 0.50, size, size), false, mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_leap_aim_guide(arena: CombatArena, c: CanvasItem, z: float) -> void:
	if not arena.is_aiming_leap:
		return
	var p0 := arena._world_to_screen(arena.warrior.pos)
	var p1 := arena._world_to_screen(arena.leap_aim_world_pos)
	var r := GameData.LEAP_RADIUS * z
	var max_r := GameData.LEAP_MAX_RANGE * z
	var col := Color(0.72, 0.74, 0.80, 0.85) if arena.leap_aim_canceled else Color(0.38, 1.0, 0.58, 0.95)
	var fill_col := Color(0.45, 0.45, 0.52, 0.16) if arena.leap_aim_canceled else Color(0.28, 0.95, 0.52, 0.20)

	# 1. 柔和最大跳跃射程边界虚线环（单手拖拽一眼感知最远落点）
	var seg_cnt := 28
	var range_col := Color(col.r, col.g, col.b, 0.26)
	for s_i in range(seg_cnt):
		var a0 := float(s_i) / float(seg_cnt) * TAU
		var a1 := (float(s_i) + 0.52) / float(seg_cnt) * TAU
		c.draw_arc(p0, max_r, a0, a1, 4, range_col, 1.8)

	# 2. 落点冲击波范围内的敌军脚底高亮锁敌环
	if not arena.leap_aim_canceled:
		var pulse := 0.5 + 0.5 * sin(arena._torch_phase * 2.4)
		for e in arena.enemies:
			if e.hp <= 0.0:
				continue
			if e.pos.distance_to(arena.leap_aim_world_pos) <= GameData.LEAP_RADIUS + e.radius:
				var esp := arena._world_to_screen(e.pos)
				var er := (e.radius + 7.0 + pulse * 3.0) * z
				c.draw_arc(esp, er, 0.0, TAU, 20, Color(1.0, 0.88, 0.34, 0.85), 2.6)

	# 3. 抛物线起跳轨迹（柔和底光 + 亮心虚弧）
	var prev := p0
	for i in range(1, 15):
		var t := float(i) / 14.0
		var pt := p0.lerp(p1, t) + Vector2(0.0, -sin(t * PI) * 90.0 * z)
		c.draw_line(prev, pt, Color(col.r, col.g, col.b, 0.34), 6.2)
		c.draw_line(prev, pt, col, 3.0)
		prev = pt

	# 4. 落点冲击环 + 旋转符文 + 十字准星刻度
	c.draw_circle(p1, r, fill_col)
	if ArtAssets.tex_rune_ring != null:
		_draw_tex_centered(c, ArtAssets.tex_rune_ring, p1, r * 2.02, arena._torch_phase * 0.45, Color(col.r, col.g, col.b, 0.78))
	c.draw_arc(p1, r, 0.0, TAU, 36, col, 3.4)
	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dir := Vector2(cos(ang), sin(ang))
		c.draw_line(p1 + dir * (r - 9.0), p1 + dir * (r + 5.0), col, 2.4)
	c.draw_circle(p1, 5.8, col)
	if arena.leap_aim_canceled and arena._default_font != null:
		c.draw_string_outline(arena._default_font, p1 + Vector2(-74, 6), "松手取消大跳", HORIZONTAL_ALIGNMENT_CENTER, 148.0, 16, 4, Color(0.05, 0.04, 0.06))
		c.draw_string(arena._default_font, p1 + Vector2(-74, 6), "松手取消大跳", HORIZONTAL_ALIGNMENT_CENTER, 148.0, 16, Color(0.98, 0.96, 0.96))

static func _draw_projectiles(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for p in arena.projectiles:
		var sp := arena._world_to_screen(p.pos)
		var r := p.radius * z
		if p.is_axe:
			var a := p.spin_angle
			var d := Vector2(cos(a), sin(a)) * r * 1.45
			c.draw_line(sp - d, sp + d, Color(0.12, 0.08, 0.06), 8.0 * z)
			c.draw_line(sp - d, sp + d, Color(0.95, 0.80, 0.30), 5.0 * z)
			c.draw_arc(sp, r, a, a + 2.4, 12, Color(1.0, 0.94, 0.72), 4.5 * z)
		else:
			var tail := -p.vel.normalized() * (r * 2.8) if p.vel.length_squared() > 1.0 else Vector2.ZERO
			c.draw_line(sp, sp + tail, Color(p.color.r, p.color.g, p.color.b, 0.55), r * 1.15)
			c.draw_circle(sp, r, p.color)
			c.draw_circle(sp, r * 0.48, Color(1.0, 0.98, 0.88))

static func _draw_enemy_overhead_bars(arena: CombatArena, c: CanvasItem, z: float) -> void:
	if arena.phase == CombatArena.RunPhase.TITLE:
		return
	for e in arena._get_alive_enemies():
		var sp := arena._world_to_screen(e.pos)
		var r := e.radius * z
		var is_boss := (e.archetype == EnemyEntity.Archetype.BOSS)
		var bw := (78.0 if is_boss else (54.0 if e.archetype == EnemyEntity.Archetype.ELITE else 40.0))
		var bh := 6.0 if is_boss else 5.0
		var bar_pos := Vector2(sp.x - bw * 0.5, sp.y - r * 1.38 - 16.0)

		# Boss 已有顶部大血条，省略头顶重复小血条让 Boss 立绘与施法条更清爽
		if not is_boss:
			c.draw_rect(Rect2(bar_pos - Vector2(1.5, 1.5), Vector2(bw + 3.0, bh + 3.0)), Color(0.04, 0.03, 0.06, 0.92))
			var ratio := e.hp_ratio()
			var hp_col := Color(1.0, 0.16, 0.28) if e.is_executable(arena.warrior.get_execute_threshold()) else Color(0.88, 0.24, 0.24)
			c.draw_rect(Rect2(bar_pos, Vector2(bw * ratio, bh)), hp_col)
			c.draw_rect(Rect2(bar_pos, Vector2(bw * ratio, bh * 0.42)), Color(1.0, 0.90, 0.86, 0.28))

		if e.is_casting:
			var cw := bw + 28.0
			var cpos := Vector2(sp.x - cw * 0.5, (bar_pos.y - 6.0) if is_boss else (bar_pos.y - 14.0))
			var cprog := clampf(e.cast_elapsed / maxf(0.01, e.cast_duration), 0.0, 1.0)
			var fill_col := Color(1.0, 0.84, 0.14) if e.cast_interruptible else Color(0.62, 0.44, 1.0)
			var txt_col := Color(1.0, 0.95, 0.45) if e.cast_interruptible else Color(0.72, 0.94, 1.0)
			c.draw_rect(Rect2(cpos - Vector2(1.5, 1.5), Vector2(cw + 3.0, 10.0)), Color(0.08, 0.05, 0.08, 0.96))
			c.draw_rect(Rect2(cpos, Vector2(cw * cprog, 7.0)), fill_col)
			if arena._default_font != null:
				var warn := ""
				if is_boss:
					warn = ("! 打断 · " + e.cast_name) if e.cast_interruptible else ("◆ 盾反 · " + e.cast_name)
				else:
					warn = ("! " + e.cast_name) if e.cast_interruptible else ("◆ " + e.cast_name)
				c.draw_string_outline(arena._default_font, Vector2(sp.x - 94.0, cpos.y - 3.0), warn, HORIZONTAL_ALIGNMENT_CENTER, 188.0, 12, 3, Color(0.06, 0.03, 0.06))
				c.draw_string(arena._default_font, Vector2(sp.x - 94.0, cpos.y - 3.0), warn, HORIZONTAL_ALIGNMENT_CENTER, 188.0, 12, txt_col)
		elif arena._default_font != null:
			var tag_txt := ""
			var tag_col := Color.WHITE
			if e.stagger_timer > 0.0:
				tag_txt = "破防 +40%"
				tag_col = Color(0.45, 0.98, 1.0)
			elif e.thorns_timer > 0.0:
				tag_txt = "荆棘反伤!"
				tag_col = Color(1.0, 0.42, 0.24)
			elif e.is_bomb_fusing:
				tag_txt = "自爆! 斩/弹"
				tag_col = Color(1.0, 0.62, 0.20)
			elif e.is_heavy_windup and e.attack_windup_pending:
				tag_txt = "◆ 重劈·盾反!"
				tag_col = Color(0.55, 0.98, 1.0)
			elif e.archetype == EnemyEntity.Archetype.GOBLIN:
				tag_txt = "★ 财宝地精 · 拦截!"
				tag_col = Color(1.0, 0.88, 0.24)
			elif e.archetype == EnemyEntity.Archetype.CRYSTAL:
				tag_txt = "◆ 邪能水晶 · 拆柱!"
				tag_col = Color(0.36, 1.0, 0.62)
			elif e.archetype == EnemyEntity.Archetype.PRIEST:
				tag_txt = "奶妈"
				tag_col = Color(0.42, 1.0, 0.64)
			elif e.has_frontal_shield():
				tag_txt = "正面举盾"
				tag_col = Color(0.58, 0.88, 1.0)
			if tag_txt != "":
				var ty := (bar_pos.y - 4.0) if is_boss else (bar_pos.y - 5.0)
				c.draw_string_outline(arena._default_font, Vector2(sp.x - 74.0, ty), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, 148.0, 11, 3, Color(0.05, 0.03, 0.06))
				c.draw_string(arena._default_font, Vector2(sp.x - 74.0, ty), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, 148.0, 11, tag_col)

# ======================== ADDITIVE 辉光特效层 (BLEND_MODE_ADD) ========================

static func draw_vfx_additive_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	var glow_tex := ArtAssets.tex_glow_soft
	var slash_tex := ArtAssets.tex_slash_crescent
	var vortex_tex := ArtAssets.tex_vortex_flame
	var star_tex := ArtAssets.tex_hit_star
	var rune_tex := ArtAssets.tex_rune_ring
	var vp := c.get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)

	# 1. 分岔地牢主题火把辉光池 + 飘升发光火星 + 双门传送涡流 + 祭坛/水晶辉光
	for rm in arena.run_rooms:
		var r_idx: int = int(rm.get("index", 1))
		var r_type: String = str(rm.get("type", "vanguard"))
		var arch := GameData.get_room_archetype(r_type)
		var t_col: Color = arch.get("torch_color", Color(1.0, 0.62, 0.24))
		if r_type == "boss":
			var b_id := str(GameData.get_boss_variant_for_key(arena.key_level).get("id", "iron_lord"))
			if b_id == "patchwerk":
				t_col = Color(0.46, 0.96, 0.36)
			elif b_id == "flame_weaver":
				t_col = Color(1.0, 0.56, 0.16)
			else:
				t_col = Color(1.0, 0.42, 0.18)
		var r_center: Vector2 = rm.get("center", Vector2.ZERO)
		var r_hw: float = float(rm.get("half_w", GameData.ARENA_HALF_WIDTH))
		for side: float in [-1.0, 1.0]:
			for ty_off: float in [-180.0, 0.0, 180.0]:
				var tp := arena._world_to_screen(Vector2(r_center.x + side * (r_hw + 2.0), r_center.y + ty_off)) + Vector2(0.0, -7.0 * z)
				if tp.y < -180.0 or tp.y > vp.y + 180.0 or tp.x < -180.0 or tp.x > vp.x + 180.0:
					continue
				var t_seed := float(r_idx) * 1.3 + ty_off * 0.017 + side * 0.85
				var flicker := 0.90 + 0.13 * sin(arena._torch_phase * 2.1 + t_seed) + 0.06 * sin(arena._torch_phase * 4.7 + t_seed * 2.3)
				var spill_p := tp + Vector2(-side * 34.0 * z, 10.0 * z)
				if glow_tex != null:
					# 宽域石板暖火光漫反射 + 饱和中层火晕 + 炽白焰心
					_draw_tex_centered(c, glow_tex, spill_p, 218.0 * z * flicker, 0.0, Color(t_col.r, t_col.g * 0.68, t_col.b * 0.40, 0.19))
					_draw_tex_centered(c, glow_tex, tp, 104.0 * z * flicker, 0.0, Color(t_col.r, t_col.g, t_col.b, 0.28))
					_draw_tex_centered(c, glow_tex, tp, 36.0 * z * flicker, 0.0, Color(1.0, 0.93, 0.68, 0.52))
				# 跃动火舌尖瓣
				var sway := sin(arena._torch_phase * 6.2 + t_seed) * 2.6 * z
				var fl_h := (11.0 + 3.2 * flicker) * z
				var flame_pts := PackedVector2Array([
					tp + Vector2(-3.8 * z, 1.0 * z),
					tp + Vector2(sway, -fl_h),
					tp + Vector2(3.8 * z, 1.0 * z),
					tp + Vector2(0.0, 4.0 * z),
				])
				c.draw_colored_polygon(flame_pts, Color(t_col.r, t_col.g, t_col.b, 0.78))
				c.draw_circle(tp + Vector2(sway * 0.35, -3.5 * z), 2.5 * z, Color(1.0, 0.96, 0.78, 0.92))
				# 3 颗错相飘升余烬火星
				for ei in range(3):
					var ember_t := fmod(arena._torch_phase * (0.22 + float(ei) * 0.06) + absf(ty_off) * 0.01 + float(ei) * 0.33 + (0.4 if side > 0 else 0.0), 1.0)
					var ember_pos := tp + Vector2(sin(arena._torch_phase * 1.4 + ty_off + float(ei) * 2.1) * 12.0 * z - side * ember_t * 14.0 * z, -ember_t * 58.0 * z)
					c.draw_circle(ember_pos, (2.5 - ember_t * 1.2) * z, Color(t_col.r, t_col.g, t_col.b, (1.0 - ember_t) * 0.90))

		# 分岔双门激活辉光涡流
		if arena.phase == CombatArena.RunPhase.GATE_SELECT and r_idx == arena.current_room:
			var opts: Array = rm.get("gate_options", [])
			for side_i in range(mini(2, opts.size())):
				var gp := arena._world_to_screen(arena.get_gate_world_pos(rm, side_i))
				var g_col: Color = opts[side_i].get("color", Color(1.0, 0.84, 0.30))
				var gp_pulse := 0.88 + 0.16 * sin(arena._torch_phase * 2.5 + float(side_i) * 1.4)
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, gp + Vector2(0.0, -14.0 * z), 156.0 * z * gp_pulse, 0.0, Color(g_col.r, g_col.g, g_col.b, 0.38))
				if vortex_tex != null:
					_draw_tex_centered(c, vortex_tex, gp + Vector2(0.0, -4.0 * z), 96.0 * z * gp_pulse, arena._torch_phase * (1.2 if side_i == 0 else -1.2), Color(g_col.r, g_col.g, g_col.b, 0.56))

		# 生物群落与 Boss 殿堂专属地面氛围自发光（暗影祭坛 / 哥布林宝库 / 精英战炉 / 3 位 Boss 圣坛）
		if r_type == "altar" and not bool(rm.get("altar_used", false)) and glow_tex != null:
			var ap := arena._world_to_screen(r_center + Vector2(0.0, -24.0))
			if ap.y > -160.0 and ap.y < vp.y + 160.0:
				var apulse := 0.86 + 0.16 * sin(arena._torch_phase * 2.4)
				_draw_tex_centered(c, glow_tex, ap, 184.0 * z * apulse, 0.0, Color(0.76, 0.38, 1.0, 0.50))
				if vortex_tex != null:
					_draw_tex_centered(c, vortex_tex, ap, 104.0 * z * apulse, arena._torch_phase * 0.9, Color(0.84, 0.50, 1.0, 0.56))
				for ax_off: float in [-116.0, 116.0]:
					for ay_off: float in [-116.0, 116.0]:
						var rp := arena._world_to_screen(r_center + Vector2(ax_off, -24.0 + ay_off))
						_draw_tex_centered(c, glow_tex, rp, 58.0 * z * apulse, 0.0, Color(0.76, 0.40, 1.0, 0.40))
		elif r_type == "goblin" and glow_tex != null:
			var g_cen := arena._world_to_screen(r_center)
			if g_cen.y > -200.0 and g_cen.y < vp.y + 200.0:
				_draw_tex_centered(c, glow_tex, g_cen, 240.0 * z, 0.0, Color(1.0, 0.82, 0.22, 0.18))
				for gx: float in [-r_hw + 46.0, r_hw - 46.0]:
					for gy: float in [-170.0, 170.0]:
						var gp := arena._world_to_screen(r_center + Vector2(gx, gy))
						var gl := 0.45 + 0.55 * absf(sin(arena._torch_phase * 2.2 + gx * 0.03 + gy * 0.02))
						_draw_tex_centered(c, glow_tex, gp, 54.0 * z, 0.0, Color(1.0, 0.86, 0.28, 0.26 * gl))
						if star_tex != null and gl > 0.70:
							_draw_tex_centered(c, star_tex, gp + Vector2(0.0, -4.0 * z), 24.0 * z * gl, arena._torch_phase * 0.6, Color(1.0, 0.96, 0.62, 0.82 * gl))
		elif r_type == "elite" and glow_tex != null:
			var ec := arena._world_to_screen(r_center)
			if ec.y > -180.0 and ec.y < vp.y + 180.0:
				var e_mid_fl := 0.86 + 0.14 * sin(arena._torch_phase * 2.3)
				_draw_tex_centered(c, glow_tex, ec, 152.0 * z * e_mid_fl, 0.0, Color(1.0, 0.44, 0.10, 0.22))
			for ex: float in [-r_hw + 44.0, r_hw - 44.0]:
				for ey: float in [-165.0, 165.0]:
					var ep := arena._world_to_screen(r_center + Vector2(ex, ey))
					if ep.y > -120.0 and ep.y < vp.y + 120.0:
						var efl := 0.88 + 0.16 * sin(arena._torch_phase * 2.6 + ex + ey)
						_draw_tex_centered(c, glow_tex, ep, 72.0 * z * efl, 0.0, Color(1.0, 0.48, 0.14, 0.34))
		elif r_type == "boss" and glow_tex != null:
			var boss_id := str(GameData.get_boss_variant_for_key(arena.key_level).get("id", "iron_lord"))
			var ab := arena.get_active_boss()
			var p2 := (ab != null and ab.boss_phase2)
			var dais_p := arena._world_to_screen(r_center + Vector2(0.0, -80.0))
			if dais_p.y > -240.0 and dais_p.y < vp.y + 240.0:
				var bp := 0.88 + 0.14 * sin(arena._torch_phase * (3.2 if p2 else 1.9))
				match boss_id:
					"flame_weaver":
						_draw_tex_centered(c, glow_tex, dais_p, (275.0 if p2 else 210.0) * z * bp, 0.0, Color(1.0, 0.50, 0.12, 0.28 if p2 else 0.18))
						for sx: float in [-r_hw + 46.0, r_hw - 46.0]:
							for sy: float in [-180.0, 130.0]:
								var op := arena._world_to_screen(r_center + Vector2(sx, sy))
								_draw_tex_centered(c, glow_tex, op, 74.0 * z * bp, 0.0, Color(1.0, 0.56, 0.16, 0.34 if p2 else 0.24))
					"patchwerk":
						_draw_tex_centered(c, glow_tex, dais_p, (250.0 if p2 else 196.0) * z * bp, 0.0, Color(0.32, 0.94, 0.28, 0.28 if p2 else 0.18))
						for vx: float in [-r_hw + 44.0, r_hw - 44.0]:
							for vy: float in [-135.0, 95.0]:
								var vp_p := arena._world_to_screen(r_center + Vector2(vx, vy))
								_draw_tex_centered(c, glow_tex, vp_p, 68.0 * z * bp, 0.0, Color(0.38, 0.98, 0.34, 0.34 if p2 else 0.22))
					_:
						_draw_tex_centered(c, glow_tex, dais_p, (265.0 if p2 else 200.0) * z * bp, 0.0, Color(1.0, 0.32, 0.10, 0.28 if p2 else 0.17))
						for ch_s: float in [-1.0, 1.0]:
							for my: float in [-140.0, 0.0, 140.0]:
								var mp := arena._world_to_screen(r_center + Vector2(ch_s * 108.0, my))
								_draw_tex_centered(c, glow_tex, mp, 82.0 * z * bp, 0.0, Color(1.0, 0.38, 0.10, 0.26 if p2 else 0.16))

	# 存活邪能水晶、财宝地精与 Boss 专属领域光环
	if glow_tex != null:
		for e in arena._get_alive_enemies():
			if e.archetype == EnemyEntity.Archetype.CRYSTAL:
				var csp := arena._world_to_screen(e.pos) + Vector2(0.0, -14.0 * z)
				var cpulse := 0.88 + 0.16 * sin(arena._torch_phase * 2.8 + float(e.id))
				_draw_tex_centered(c, glow_tex, csp, 128.0 * z * cpulse, 0.0, Color(0.24, 0.98, 0.54, 0.52))
			elif e.archetype == EnemyEntity.Archetype.GOBLIN:
				var gsp := arena._world_to_screen(e.pos)
				_draw_tex_centered(c, glow_tex, gsp, 92.0 * z, 0.0, Color(1.0, 0.84, 0.22, 0.38))
			elif e.archetype == EnemyEntity.Archetype.BOSS:
				var bsp := arena._world_to_screen(e.pos)
				var bpulse := 0.90 + 0.14 * sin(arena._torch_phase * (3.2 if e.boss_phase2 else 1.8))
				var b_aura := Color(0.42, 0.98, 0.34) if e.boss_variant == "patchwerk" else (Color(1.0, 0.50, 0.14) if e.boss_variant == "flame_weaver" else Color(1.0, 0.30, 0.18))
				_draw_tex_centered(c, glow_tex, bsp, e.radius * (6.4 if e.boss_phase2 else 4.4) * z * bpulse, 0.0, Color(b_aura.r, b_aura.g, b_aura.b, 0.36 if e.boss_phase2 else 0.20))
				if e.boss_phase2 and vortex_tex != null:
					_draw_tex_centered(c, vortex_tex, bsp, e.radius * 3.9 * z * bpulse, arena._torch_phase * 1.1, Color(b_aura.r, b_aura.g, b_aura.b, 0.34))

	if glow_tex != null:
		for d in arena.destructibles:
			if not d.broken and d.kind == DestructibleEntity.Kind.BRAZIER:
				var bp := arena._world_to_screen(d.pos) + Vector2(0.0, -6.0 * z)
				var fl := 0.90 + 0.14 * sin(arena._torch_phase * 2.3 + d.pos.x)
				_draw_tex_centered(c, glow_tex, bp, 94.0 * z * fl, 0.0, Color(1.0, 0.44, 0.10, 0.24))
				_draw_tex_centered(c, glow_tex, bp, 38.0 * z * fl, 0.0, Color(1.0, 0.86, 0.46, 0.40))

	# 2. P1 房间/Boss 主题差异化全屏漂浮氛围粒子（祭坛紫雾 / 宝库金星 / 精英余烬 / 瘟疫毒泡 / 烈焰火星）
	var amb_primary := Color(1.0, 0.68, 0.28)
	var amb_secondary := Color(0.68, 0.74, 0.95)
	var amb_diamond := false
	var amb_bubble := false
	var amb_speed := 1.0
	match arena.current_room_type:
		"altar":
			amb_primary = Color(0.84, 0.46, 1.0)
			amb_secondary = Color(0.56, 0.32, 0.98)
			amb_speed = 0.85
		"goblin":
			amb_primary = Color(1.0, 0.88, 0.32)
			amb_secondary = Color(1.0, 0.96, 0.68)
			amb_diamond = true
			amb_speed = 0.75
		"crystal":
			amb_primary = Color(0.32, 0.98, 0.58)
			amb_secondary = Color(0.64, 1.0, 0.78)
		"horde":
			amb_primary = Color(1.0, 0.26, 0.22)
			amb_secondary = Color(1.0, 0.58, 0.26)
			amb_speed = 1.35
		"elite":
			amb_primary = Color(1.0, 0.56, 0.16)
			amb_secondary = Color(1.0, 0.32, 0.14)
			amb_speed = 1.28
		"boss":
			var b_id := str(GameData.get_boss_variant_for_key(arena.key_level).get("id", "iron_lord"))
			if b_id == "patchwerk":
				amb_primary = Color(0.42, 0.96, 0.34)
				amb_secondary = Color(0.74, 1.0, 0.52)
				amb_bubble = true
				amb_speed = 0.95
			elif b_id == "flame_weaver":
				amb_primary = Color(1.0, 0.54, 0.14)
				amb_secondary = Color(1.0, 0.86, 0.34)
				amb_speed = 1.55
			else:
				amb_primary = Color(1.0, 0.36, 0.14)
				amb_secondary = Color(1.0, 0.74, 0.28)
				amb_speed = 1.40
	for i in range(20):
		var fi := float(i)
		var px := fmod(fi * 97.3 + sin(arena._torch_phase * 0.22 * amb_speed + fi) * 38.0 + vp.x, vp.x)
		var py := fmod(vp.y - fmod(arena._torch_phase * (10.0 + fmod(fi * 3.7, 11.0)) * amb_speed + fi * 67.0, vp.y), vp.y)
		var alpha := 0.20 + 0.20 * sin(arena._torch_phase * 1.1 + fi * 1.9)
		var base_c := amb_primary if (i % 2 == 0) else amb_secondary
		var col := Color(base_c.r, base_c.g, base_c.b, alpha)
		var pr := 1.9 + fmod(fi, 2.2)
		if amb_diamond:
			var p := Vector2(px, py)
			c.draw_colored_polygon(PackedVector2Array([
				p + Vector2(0.0, -pr * 1.6), p + Vector2(pr * 1.1, 0.0),
				p + Vector2(0.0, pr * 1.6), p + Vector2(-pr * 1.1, 0.0)
			]), col)
		elif amb_bubble:
			c.draw_arc(Vector2(px, py), pr * 1.35, 0.0, TAU, 10, col, 1.4)
		else:
			c.draw_circle(Vector2(px, py), pr, col)

	# 3. 柔和发光转场地面符文箭头（沿战士实际分岔奔跑方向延伸）
	if arena.phase == CombatArena.RunPhase.TRANSITIONING:
		var fwd := Vector2(cos(arena.warrior.facing_angle), sin(arena.warrior.facing_angle))
		if fwd.length_squared() < 0.01:
			fwd = Vector2.UP
		var perp := Vector2(-fwd.y, fwd.x)
		var arch_t := GameData.get_room_archetype(arena.current_room_type)
		var arrow_col: Color = arch_t.get("color", Color(0.45, 1.0, 0.68))
		for i in range(4):
			var wp := arena.warrior.pos + fwd * (64.0 + float(i) * 54.0)
			var sp := arena._world_to_screen(wp)
			var pulse := 0.22 + 0.56 * absf(sin(arena._torch_phase * 1.5 - float(i) * 0.85))
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, sp, 78.0 * z, 0.0, Color(arrow_col.r, arrow_col.g, arrow_col.b, pulse * 0.36))
			var pts := PackedVector2Array([
				sp - fwd * (10.0 * z) - perp * (20.0 * z),
				sp + fwd * (10.0 * z),
				sp - fwd * (10.0 * z) + perp * (20.0 * z),
			])
			c.draw_polyline(pts, Color(arrow_col.r, arrow_col.g, arrow_col.b, pulse * 0.45), 9.0 * z)
			c.draw_polyline(pts, Color(arrow_col.r, arrow_col.g, arrow_col.b, pulse).lightened(0.25), 3.4 * z)

	# 4. 磁吸拾取光球（翠绿血球 / 炽金怒气球 / 闪耀金币 / 暗黑品质光柱装备）
	for orb in arena.loot_orbs:
		var gsp := arena._world_to_screen(orb.pos)
		var osp := gsp + Vector2(0.0, -orb.z_height * z)
		var ocol := orb.get_color()
		if orb.kind == LootOrb.Kind.GEAR:
			var rarity := str(orb.gear_item.get("rarity", "common"))
			var r_rank := GameData.get_rarity_rank(rarity)
			var beam_fade := 1.0 if not orb.is_magneting() else clampf(1.0 - (orb.age - orb.hover_duration) * 3.8, 0.0, 1.0)
			if beam_fade > 0.02:
				var pulse := 0.88 + 0.16 * sin(arena._torch_phase * 2.4 + orb.pos.x * 0.04)
				var beam_h := (96.0 + float(r_rank) * 24.0) * z * pulse
				var outer_w := (14.0 + float(r_rank) * 3.0) * z
				var mid_w := (6.5 + float(r_rank) * 1.4) * z
				var core_w := 2.4 * z
				c.draw_rect(Rect2(gsp.x - outer_w * 0.5, gsp.y - beam_h, outer_w, beam_h), Color(ocol.r, ocol.g, ocol.b, 0.24 * beam_fade))
				c.draw_rect(Rect2(gsp.x - mid_w * 0.5, gsp.y - beam_h * 0.92, mid_w, beam_h * 0.92), Color(ocol.r, ocol.g, ocol.b, 0.54 * beam_fade))
				c.draw_rect(Rect2(gsp.x - core_w * 0.5, gsp.y - beam_h * 0.78, core_w, beam_h * 0.78), Color(1.0, 0.98, 0.92, 0.85 * beam_fade))
				c.draw_arc(gsp, (14.0 + float(r_rank) * 2.5) * z * pulse, 0.0, TAU, 22, Color(ocol.r, ocol.g, ocol.b, 0.78 * beam_fade), 2.5 * z)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, osp, (52.0 + float(r_rank) * 10.0) * z, 0.0, Color(ocol.r, ocol.g, ocol.b, 0.78))
			var gem_r := (8.0 + float(r_rank) * 0.9) * z
			var gem_pts := PackedVector2Array([
				osp + Vector2(0.0, -gem_r * 1.25),
				osp + Vector2(gem_r * 0.88, 0.0),
				osp + Vector2(0.0, gem_r * 1.25),
				osp + Vector2(-gem_r * 0.88, 0.0),
			])
			c.draw_colored_polygon(gem_pts, ocol)
			c.draw_circle(osp, gem_r * 0.38, Color(1.0, 1.0, 0.96))
		elif orb.kind == LootOrb.Kind.GOLD:
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, osp, 34.0 * z, 0.0, Color(1.0, 0.82, 0.20, 0.56))
			c.draw_circle(osp, 5.6 * z, Color(0.96, 0.72, 0.12))
			c.draw_circle(osp, 4.1 * z, Color(1.0, 0.90, 0.34))
			c.draw_circle(osp + Vector2(-1.3 * z, -1.3 * z), 1.6 * z, Color(1.0, 1.0, 0.92))
		else:
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, osp, 42.0 * z, 0.0, Color(ocol.r, ocol.g, ocol.b, 0.65))
			c.draw_circle(osp, 6.2 * z, ocol)
			c.draw_circle(osp, 2.8 * z, Color(1.0, 1.0, 0.95))

	# 5. 战士实时武器剑尖光带拖尾 + 传奇/品质武器常驻元素发光特效
	var w := arena.warrior
	if w.state != WarriorEntity.State.DEAD:
		_draw_weapon_ribbon_trail(arena, c, z)
		var wsp := arena._world_to_screen(w.pos + w.lunge_offset) + Vector2(0.0, -w.leap_height * z)
		var wr := w.get_current_radius() * z
		_draw_legendary_weapon_aura(arena, c, wsp, wr, z, glow_tex, star_tex)

		if w.weapon_id == "shadowmourne" and w.shadowmourne_stacks > 0:
			var sm_cap := 8.0 if GameData.get_legendary_stars("shadowmourne") >= 3 else 10.0
			for i in range(w.shadowmourne_stacks):
				var ang := arena._torch_phase * 0.88 + float(i) * (TAU / sm_cap)
				var orb := wsp + Vector2(cos(ang), sin(ang)) * (wr * 1.78)
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, orb, 34.0 * z, 0.0, Color(0.84, 0.30, 1.0, 0.68))
				c.draw_circle(orb, 4.2 * z, Color(0.98, 0.84, 1.0, 0.98))
			if w.shadowmourne_stacks >= int(sm_cap) - 1:
				var surge_p := 0.82 + 0.18 * sin(arena._torch_phase * 5.0)
				c.draw_arc(wsp, wr * 1.82, 0.0, TAU, 28, Color(0.92, 0.34, 1.0, 0.56 * surge_p), 2.8 * z)

		if w.is_avatar_active():
			var pulse := 1.0 + sin(arena._torch_phase * 2.5) * 0.08
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, wr * 5.0 * pulse, 0.0, Color(1.0, 0.62, 0.14, 0.36))
			if rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, wr * 3.6 * pulse, arena._torch_phase * 0.35, Color(1.0, 0.88, 0.32, 0.62))

		if w.state == WarriorEntity.State.LEAPING and w.leap_height > 10.0:
			# M3 大跳高空俯冲气流拖尾 + 落点熔岩冲击预警环
			var g_sp := arena._world_to_screen(w.pos)
			var dest_sp := arena._world_to_screen(w.leap_dest)
			var h_ratio := clampf(w.leap_height / 118.0, 0.0, 1.0)
			for si in range(5):
				var sx := (float(si) - 2.0) * 10.5 * z
				var s_top := wsp + Vector2(sx, -18.0 * z - absf(sx) * 0.4)
				var s_bot := s_top + Vector2(0.0, (36.0 + h_ratio * 34.0) * z)
				c.draw_line(s_top, s_bot, Color(1.0, 0.78, 0.34, 0.36 * h_ratio), 3.6 * z)
				c.draw_line(s_top, s_bot, Color(1.0, 0.96, 0.82, 0.62 * h_ratio), 1.4 * z)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, dest_sp, (72.0 + (1.0 - h_ratio) * 68.0) * z, 0.0, Color(1.0, 0.44, 0.12, 0.24))
			c.draw_arc(dest_sp, lerpf(GameData.LEAP_RADIUS * 0.95, 22.0, 1.0 - h_ratio) * z, 0.0, TAU, 28, Color(1.0, 0.56, 0.16, 0.62), 2.8 * z)
			var _g_unused := g_sp

		if w.state == WarriorEntity.State.BLADESTORM:
			# M3 剑刃风暴多层金属旋风拖尾（外亮内透，3 层逆旋钢刃弧带 + 离心火花 + 地面风涡环）
			var bs_r := w.get_bladestorm_radius() * z
			var is_blood := GameData.has_glyph("bs_bloodspin")
			var bs_col := Color(1.0, 0.48, 0.12) if w.bladestorm_overloaded else (Color(1.0, 0.24, 0.32) if is_blood else Color(0.76, 0.88, 1.0))
			var edge_hi := Color(1.0, 0.92, 0.52) if w.bladestorm_overloaded else (Color(1.0, 0.76, 0.78) if is_blood else Color(0.96, 0.99, 1.0))
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, bs_r * 2.28, 0.0, Color(bs_col.r, bs_col.g, bs_col.b, 0.14))
			if vortex_tex != null:
				_draw_tex_centered(c, vortex_tex, wsp, bs_r * 2.22, w.spin_angle * 0.92, Color(bs_col.r, bs_col.g, bs_col.b, 0.26))
				_draw_tex_centered(c, vortex_tex, wsp, bs_r * 1.62, -w.spin_angle * 0.58, Color(edge_hi.r, edge_hi.g, edge_hi.b, 0.16))
			if slash_tex != null:
				for i in range(3):
					var a0 := w.spin_angle + float(i) * (TAU / 3.0)
					_draw_tex_centered(c, slash_tex, wsp, bs_r * 2.08, a0, Color(edge_hi.r, edge_hi.g, edge_hi.b, 0.40))
			# 3 层渐窄金属旋风刃带（外层寒钢主切刃 + 中层逆旋旋流 + 离心钢屑流光）
			for tier in range(3):
				var t_rad := bs_r * (1.02 - float(tier) * 0.15)
				var t_dir := 1.0 if (tier != 1) else -0.78
				var t_w := (6.4 - float(tier) * 1.4) * z * (1.18 if w.bladestorm_overloaded else 1.0)
				for i in range(3):
					var base_a := w.spin_angle * (1.18 * t_dir) + float(i) * (TAU / 3.0) + float(tier) * 0.72
					var span := 1.45 - float(tier) * 0.18
					# 3 段渐细拖尾弧，营造真实高速旋转剑气感
					c.draw_arc(wsp, t_rad, base_a, base_a + span * 0.42, 8, Color(bs_col.r, bs_col.g, bs_col.b, 0.26), t_w * 0.50)
					c.draw_arc(wsp, t_rad, base_a + span * 0.38, base_a + span * 0.80, 10, Color(bs_col.r, bs_col.g, bs_col.b, 0.68), t_w * 0.82)
					c.draw_arc(wsp, t_rad, base_a + span * 0.76, base_a + span, 8, Color(edge_hi.r, edge_hi.g, edge_hi.b, 0.94), t_w)
					# 刃尖金属炽白高光闪点
					var tip_a := base_a + span
					var tip_p := wsp + Vector2(cos(tip_a), sin(tip_a)) * t_rad
					c.draw_circle(tip_p, (3.6 - float(tier) * 0.7) * z, Color(1.0, 0.99, 0.94, 0.92))
					if tier == 0:
						var tang := Vector2(-sin(tip_a), cos(tip_a)) * t_dir
						c.draw_line(tip_p, tip_p - tang * (24.0 * z), Color(1.0, 0.98, 0.90, 0.82), 2.0 * z)
			# 贴地气旋压缩波环（外围细环，绝不遮挡中心红圈）
			var gust_p := fmod(arena._torch_phase * 0.65, 1.0)
			c.draw_arc(wsp, bs_r * (0.78 + gust_p * 0.34), 0.0, TAU, 32, Color(bs_col.r, bs_col.g, bs_col.b, (1.0 - gust_p) * 0.44), 2.2 * z)
			if w.bladestorm_overloaded and rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, bs_r * 2.12, -w.spin_angle * 0.25, Color(1.0, 0.48, 0.12, 0.30))
			# M2 旋风割草联动视觉：焚天套 + 风剑触发电弧旋风外环
			if w.weapon_id == "thunderfury" and GameData.has_set_bonus("whirlwind_set", 3):
				for bi in range(2):
					var ba0 := w.spin_angle * 1.45 + float(bi) * PI
					var bp1 := wsp + Vector2(cos(ba0), sin(ba0)) * (bs_r * 0.94)
					var bp2 := wsp + Vector2(cos(ba0 + 1.05), sin(ba0 + 1.05)) * (bs_r * 0.96)
					var bolt := _build_jagged_bolt(bp1, bp2, 5, 8.5 * z, int(arena._torch_phase * 24.0) + bi * 19)
					c.draw_polyline(bolt, Color(0.40, 0.94, 1.0, 0.72), 3.6 * z)
					c.draw_polyline(bolt, Color(0.92, 0.99, 1.0, 0.94), 1.4 * z)

		if w.is_reflecting():
			var perfect := w.is_perfect_reflect()
			var dome_r := wr * (2.20 if perfect else 1.80)
			var s_col := Color(0.48, 0.98, 1.0, 0.98) if perfect else Color(0.28, 0.64, 0.96, 0.52)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, dome_r * 2.45, 0.0, Color(s_col.r, s_col.g, s_col.b, 0.44 if perfect else 0.18))
			if rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, dome_r * 1.92, arena._torch_phase * (1.45 if perfect else 0.55), s_col)
			# 精准期绘制高辨识六边形棱镜护盾 + 实时收缩倒计时环，压过一切旋风特效
			if perfect:
				var hex_pts := PackedVector2Array()
				var rot0 := arena._torch_phase * 0.45
				for hi in range(7):
					var ha := rot0 + float(hi) * (TAU / 6.0)
					hex_pts.append(wsp + Vector2(cos(ha), sin(ha)) * dome_r)
				c.draw_polyline(hex_pts, Color(0.75, 1.0, 1.0, 0.96), 4.6 * z)
				var win_ratio := clampf(1.0 - (w.reflect_elapsed / maxf(0.05, w.get_reflect_perfect_window())), 0.0, 1.0)
				c.draw_arc(wsp, dome_r * 1.14, -PI * 0.5, -PI * 0.5 + TAU * win_ratio, 32, Color(1.0, 0.98, 0.85, 0.95), 3.6 * z)
			else:
				c.draw_arc(wsp, dome_r, 0.0, TAU, 28, s_col, 3.0 * z)

		# M2 盾反反伤流 7 件套【壁垒圣盾光环】：旋转蓝绿六角荆棘圣盾屏障
		if w.bastion_aura_timer > 0.0:
			var ba_fade := clampf(w.bastion_aura_timer / 0.8, 0.0, 1.0)
			var ba_pulse := 0.92 + 0.10 * sin(arena._torch_phase * 4.5)
			var ba_r := wr * 2.45 * ba_pulse
			var ba_rot := -arena._torch_phase * 0.65
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, ba_r * 2.3, 0.0, Color(0.24, 0.96, 0.84, 0.24 * ba_fade))
			var bhex := PackedVector2Array()
			for bi in range(7):
				var ha := ba_rot + float(bi) * (TAU / 6.0)
				var vpt := wsp + Vector2(cos(ha), sin(ha)) * ba_r
				bhex.append(vpt)
				if bi < 6:
					var out_d := Vector2(cos(ha), sin(ha))
					var perp_b := Vector2(-out_d.y, out_d.x)
					c.draw_colored_polygon(PackedVector2Array([
						vpt + perp_b * (3.2 * z),
						vpt + out_d * (11.5 * z),
						vpt - perp_b * (3.2 * z),
					]), Color(0.42, 0.98, 0.92, 0.85 * ba_fade))
			c.draw_polyline(bhex, Color(0.28, 0.96, 0.86, 0.78 * ba_fade), 2.8 * z)

		# M2 斩杀连环流视觉反馈：免费斩杀 / 连斩叠层环绕猩红血印菱晶
		if w.free_execute_timer > 0.0 or w.execute_chain_stacks > 0:
			var sig_cnt := maxi(2 if w.free_execute_timer > 0.0 else 0, w.execute_chain_stacks)
			var epulse := 0.86 + 0.14 * sin(arena._torch_phase * 5.2)
			c.draw_arc(wsp, wr * 1.56 * epulse, 0.0, TAU, 24, Color(1.0, 0.20, 0.34, 0.56), 2.2 * z)
			for si in range(sig_cnt):
				var sa := -arena._torch_phase * 1.35 + float(si) * (TAU / float(sig_cnt))
				var sp_d := wsp + Vector2(cos(sa), sin(sa)) * (wr * 1.62)
				var dr := 5.2 * z
				c.draw_colored_polygon(PackedVector2Array([
					sp_d + Vector2(0.0, -dr * 1.35), sp_d + Vector2(dr * 0.82, 0.0),
					sp_d + Vector2(0.0, dr * 1.35), sp_d + Vector2(-dr * 0.82, 0.0),
				]), Color(1.0, 0.22, 0.34, 0.92))
				c.draw_circle(sp_d, dr * 0.36, Color(1.0, 0.90, 0.52, 0.95))

		# M2 裂地轰炸流视觉反馈：裂地余威熔岩脚环与上升炽红火星
		if w.quake_surge_timer > 0.0 and w.state != WarriorEntity.State.LEAPING:
			var q_fade := clampf(w.quake_surge_timer / 0.8, 0.0, 1.0)
			var q_p := 0.90 + 0.12 * sin(arena._torch_phase * 4.2)
			var q_r := wr * 1.72 * q_p
			c.draw_arc(wsp + Vector2(0.0, 4.0 * z), q_r, 0.0, TAU, 22, Color(1.0, 0.44, 0.12, 0.58 * q_fade), 2.8 * z)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp + Vector2(0.0, 4.0 * z), q_r * 2.1, 0.0, Color(1.0, 0.42, 0.10, 0.22 * q_fade))

	# 6. 投射物发光光晕 + 敌方法术穿透轨迹预警线
	for p in arena.projectiles:
		var psp := arena._world_to_screen(p.pos)
		if glow_tex != null:
			_draw_tex_centered(c, glow_tex, psp, p.radius * 4.8 * z, 0.0, Color(p.color.r, p.color.g, p.color.b, 0.56))
		if p.team == ProjectileEntity.OwnerTeam.ENEMY and p.vel.length_squared() > 1.0:
			var pdir := p.vel.normalized()
			var p_end := arena._world_to_screen(p.pos + pdir * 165.0)
			c.draw_line(psp, p_end, Color(0.55, 0.96, 1.0, 0.36), 2.4 * z)
			c.draw_arc(psp, p.radius * 1.48 * z, 0.0, TAU, 16, Color(0.75, 0.98, 1.0, 0.72), 2.0 * z)

	# 7. 全部前景战斗特效（三层锋利刀光月牙、熔岩地裂、完美盾反棱镜穹顶冲击波、菱形绝命处决斩、分叉闪电、打击星芒）
	for v in arena.vfx_items:
		var prog := v.progress()
		var a := 1.0 - prog
		match v.kind:
			VfxItem.Kind.LAVA_CRACK:
				# M3 大跳裂地熔岩：6 道放射状炽热岩浆裂隙 + 中心岩浆核心 + 冷却脉动余烬
				var sp := arena._world_to_screen(v.pos)
				var cool := clampf(a / 0.72, 0.0, 1.0)
				var pulse_l := 0.84 + 0.16 * sin(arena._torch_phase * 3.4 + float(v.seed_val))
				var burst_open := clampf(prog * 8.5, 0.0, 1.0)
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, sp, v.radius * 2.15 * z * (0.85 + 0.15 * burst_open), 0.0, Color(1.0, 0.36, 0.06, 0.38 * cool * pulse_l))
					_draw_tex_centered(c, glow_tex, sp, v.radius * 0.95 * z, 0.0, Color(1.0, 0.84, 0.28, 0.44 * cool * pulse_l))
				for ri in range(6):
					var ra := v.angle + float(ri) * (TAU / 6.0) + sin(float(v.seed_val + ri * 17)) * 0.24
					var rlen := v.radius * (0.76 + 0.28 * fmod(float(ri * 3 + v.seed_val), 3.0) * 0.5) * burst_open
					var pts := PackedVector2Array([sp])
					var cur := sp
					var cur_a := ra
					var seg_l := (rlen / 4.0) * z
					for si in range(1, 5):
						cur_a += sin(float(v.seed_val * 7 + ri * 31 + si * 53)) * 0.36
						cur += Vector2(cos(cur_a), sin(cur_a)) * seg_l
						pts.append(cur)
					c.draw_polyline(pts, Color(1.0, 0.26, 0.04, 0.62 * cool), 9.5 * z * (0.65 + 0.35 * cool))
					c.draw_polyline(pts, Color(1.0, 0.56, 0.12, 0.90 * cool * pulse_l), 4.6 * z * (0.70 + 0.30 * cool))
					c.draw_polyline(pts, Color(1.0, 0.94, 0.58, 0.92 * cool * pulse_l), 1.8 * z)
					if pts.size() >= 3:
						var f_dir := cur_a + (0.68 if (ri % 2 == 0) else -0.68)
						var fp := pts[2] + Vector2(cos(f_dir), sin(f_dir)) * (seg_l * 1.45)
						c.draw_line(pts[2], fp, Color(1.0, 0.42, 0.08, 0.72 * cool), 3.2 * z)
						c.draw_line(pts[2], fp, Color(1.0, 0.90, 0.44, 0.82 * cool), 1.2 * z)
				# 裂隙上飘升的炽热岩浆火星
				for ei in range(4):
					var ft := fmod(prog * 2.6 + float(ei) * 0.25, 1.0)
					var ea := v.angle + float(ei) * 1.57 + 0.4
					var ep := sp + Vector2(cos(ea), sin(ea)) * (v.radius * 0.45 * z) + Vector2(sin(arena._torch_phase * 2.0 + float(ei)) * 6.0 * z, -ft * 38.0 * z)
					c.draw_circle(ep, (2.8 - ft * 1.4) * z, Color(1.0, 0.78, 0.24, (1.0 - ft) * cool))
			VfxItem.Kind.REFLECT_BURST:
				# M3 完美盾反冲击波：湛蓝鎏金棱镜穹顶爆发 + 8 道折射光枪 + 碎裂六角晶环 + 双谐波金钟涟漪
				var sp := arena._world_to_screen(v.pos)
				var ease_p := 1.0 - pow(1.0 - prog, 2.4)
				var rr := lerpf(v.radius, v.max_radius, ease_p) * z
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, sp, rr * 2.35, 0.0, Color(0.28, 0.90, 1.0, a * 0.42))
					_draw_tex_centered(c, glow_tex, sp, rr * 1.25, 0.0, Color(1.0, 0.94, 0.62, a * 0.36))
				# 8 道放射状湛蓝-炽金折射星芒光枪
				for ray_i in range(8):
					var ra := v.angle + float(ray_i) * (TAU / 8.0) + ease_p * 0.22
					var dir := Vector2(cos(ra), sin(ra))
					var perp := Vector2(-dir.y, dir.x)
					var r0 := sp + dir * (rr * 0.24)
					var r1 := sp + dir * (rr * (1.28 if ray_i % 2 == 0 else 0.94))
					var w_mid := (7.5 if ray_i % 2 == 0 else 4.5) * a * z
					var lance := PackedVector2Array([r0, r0.lerp(r1, 0.35) + perp * w_mid, r1, r0.lerp(r1, 0.35) - perp * w_mid])
					c.draw_colored_polygon(lance, Color(0.45, 0.96, 1.0, a * 0.72) if ray_i % 2 == 0 else Color(1.0, 0.90, 0.46, a * 0.68))
				# 扩张碎裂六角棱镜护盾外框 + 内金钟涟漪
				var hex_pts := PackedVector2Array()
				var rot := v.angle + ease_p * 0.55
				for hi in range(7):
					var ha := rot + float(hi) * (TAU / 6.0)
					hex_pts.append(sp + Vector2(cos(ha), sin(ha)) * (rr * 0.92))
				c.draw_polyline(hex_pts, Color(0.42, 0.96, 1.0, a * 0.96), maxf(2.0, 7.5 * a * z))
				c.draw_polyline(hex_pts, Color(1.0, 0.98, 0.90, a * 0.92), maxf(1.2, 2.8 * a * z))
				c.draw_arc(sp, rr * 1.08, 0.0, TAU, 36, Color(0.40, 0.92, 1.0, a * 0.85), maxf(1.8, 9.0 * a * z))
				c.draw_arc(sp, rr * 0.66, 0.0, TAU, 28, Color(1.0, 0.90, 0.42, a * 0.82), maxf(1.4, 5.0 * a * z))
			VfxItem.Kind.SLASH_ARC:
				var sp := arena._world_to_screen(v.pos)
				var ease_p := 1.0 - pow(1.0 - prog, 2.0)
				var sz := v.radius * (2.28 + ease_p * 0.28) * z
				var sy := -1.0 if v.flip_y else 1.0
				var sweep := v.angle + (0.34 if not v.flip_y else -0.34) * ease_p
				if slash_tex != null:
					c.draw_set_transform(sp, sweep, Vector2(1.0, sy))
					var aura_sz := sz * 1.14
					c.draw_texture_rect(slash_tex, Rect2(-aura_sz * 0.5, -aura_sz * 0.5, aura_sz, aura_sz), false, Color(v.color.r, v.color.g, v.color.b, a * 0.48))
					c.draw_texture_rect(slash_tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(v.color.r, v.color.g, v.color.b, a * 0.96))
					var core_sz := sz * 0.90
					c.draw_texture_rect(slash_tex, Rect2(-core_sz * 0.5, -core_sz * 0.5, core_sz, core_sz), false, Color(1.0, 0.98, 0.92, a * 0.74))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# 外刃锋锐切光弧线，让每刀轮廓在暗黑场景中极具质感
				var edge_r := v.radius * (1.02 + ease_p * 0.14) * z
				var half_s := v.arc_span * 0.52
				c.draw_arc(sp, edge_r, sweep - half_s, sweep + half_s, 18, Color(v.color.r, v.color.g, v.color.b, a * 0.75), maxf(2.0, v.line_width * 0.52 * a * z))
				c.draw_arc(sp, edge_r * 0.96, sweep - half_s * 0.85, sweep + half_s * 0.85, 16, Color(1.0, 0.98, 0.90, a * 0.88), maxf(1.4, v.line_width * 0.24 * a * z))
			VfxItem.Kind.SHOCKWAVE:
				var sp := arena._world_to_screen(v.pos)
				var ease_p := 1.0 - pow(1.0 - prog, 2.2)
				var rr := lerpf(v.radius, v.max_radius, ease_p) * z
				c.draw_arc(sp, rr, 0.0, TAU, 36, Color(v.color.r, v.color.g, v.color.b, a * 0.92), maxf(1.8, v.line_width * a * z))
				c.draw_arc(sp, rr * 0.86, 0.0, TAU, 28, Color(1.0, 0.96, 0.88, a * 0.45), maxf(1.2, v.line_width * 0.45 * a * z))
			VfxItem.Kind.EXECUTE_SLASH:
				# M3 锋锐菱形绝命处决斩光（中宽端尖、猩红光晕+炽白刃心）
				var p1 := arena._world_to_screen(v.pos)
				var p2 := arena._world_to_screen(v.end_pos)
				var mid := p1.lerp(p2, 0.5)
				var dv := p2 - p1
				var dlen := dv.length()
				if dlen > 2.0:
					var dir := dv / dlen
					var perp := Vector2(-dir.y, dir.x)
					var stretch := 1.0 + prog * 0.24
					var q1 := mid - dir * (dlen * 0.5 * stretch)
					var q2 := mid + dir * (dlen * 0.5 * stretch)
					var w_out := v.line_width * 1.45 * a * z
					var w_in := v.line_width * 0.62 * a * z
					c.draw_colored_polygon(PackedVector2Array([q1, mid + perp * w_out, q2, mid - perp * w_out]), Color(v.color.r, v.color.g, v.color.b, a * 0.52))
					c.draw_colored_polygon(PackedVector2Array([q1, mid + perp * w_in, q2, mid - perp * w_in]), Color(v.color.r, v.color.g, v.color.b, a * 0.96))
					c.draw_line(q1, q2, Color(1.0, 0.97, 0.92, a * 0.98), maxf(1.6, v.line_width * 0.26 * a * z))
			VfxItem.Kind.LIGHTNING_ARC:
				var p1 := arena._world_to_screen(v.pos)
				var p2 := arena._world_to_screen(v.end_pos)
				var pts := _build_jagged_bolt(p1, p2, 5, 16.0 * z, v.seed_val)
				c.draw_polyline(pts, Color(0.28, 0.84, 1.0, a * 0.55), 9.0 * a * z)
				c.draw_polyline(pts, Color(0.55, 0.96, 1.0, a * 0.95), 4.0 * a * z)
				c.draw_polyline(pts, Color(0.96, 1.0, 1.0, a), 1.8 * a * z)
				if pts.size() >= 4:
					var branch_end := pts[2] + (p2 - p1).rotated(0.55) * 0.28
					c.draw_line(pts[2], branch_end, Color(0.45, 0.92, 1.0, a * 0.72), 2.5 * a * z)
			VfxItem.Kind.HIT_STAR:
				var sp := arena._world_to_screen(v.pos)
				var sz := v.radius * (0.75 + prog * 0.55) * z
				if star_tex != null:
					_draw_tex_centered(c, star_tex, sp, sz, v.angle, Color(v.color.r, v.color.g, v.color.b, a * 0.96))
					_draw_tex_centered(c, star_tex, sp, sz * 0.62, v.angle + PI * 0.25, Color(1.0, 1.0, 1.0, a * 0.88))
			VfxItem.Kind.LIGHT_BURST:
				var sp := arena._world_to_screen(v.pos)
				var sz := v.radius * (1.2 + prog * 1.1) * z
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, sp, sz, 0.0, Color(v.color.r, v.color.g, v.color.b, a * 0.74))
			VfxItem.Kind.SPARK:
				var sp := arena._world_to_screen(v.pos)
				var vel_len := v.vel.length()
				var tail := -v.vel.normalized() * clampf(vel_len * 0.055, 4.0, 22.0) * z if vel_len > 10.0 else Vector2.ZERO
				c.draw_line(sp, sp + tail, Color(v.color.r, v.color.g, v.color.b, a * 0.94), maxf(1.5, v.radius * a * z))
				c.draw_circle(sp, maxf(1.2, v.radius * 0.65 * a * z), Color(1.0, 0.98, 0.90, a))

	# 8. 最高图层弹反时机闪星（穿透大风车/怪堆，距离命中 ≤ 0.50s 时在威胁源与战士头顶同步闪烁青白闪星）
	_draw_parry_alerts(arena, c, z, star_tex, glow_tex)

static func _draw_parry_alerts(arena: CombatArena, c: CanvasItem, z: float, star_tex: Texture2D, glow_tex: Texture2D) -> void:
	if arena.phase != CombatArena.RunPhase.FIGHTING or arena.warrior.state == WarriorEntity.State.DEAD:
		return
	var w := arena.warrior
	var wsp := arena._world_to_screen(w.pos) + Vector2(0.0, -w.leap_height * z)
	var wr := w.get_current_radius()
	var any_hot := false
	var min_rem := 0.50

	for p in arena.projectiles:
		if p.team != ProjectileEntity.OwnerTeam.ENEMY:
			continue
		var spd := p.vel.length()
		if spd < 10.0:
			continue
		var to_w := w.pos - p.pos
		var dir := p.vel / spd
		var forward := to_w.dot(dir)
		if forward < -wr:
			continue
		var perp := absf(to_w.x * (-dir.y) + to_w.y * dir.x)
		if perp > wr + p.radius + 46.0:
			continue
		var tti := maxf(0.0, (forward - (wr + p.radius)) / spd)
		if tti <= 0.50:
			any_hot = true
			min_rem = minf(min_rem, tti)
			var psp := arena._world_to_screen(p.pos)
			var u := clampf(tti / 0.50, 0.0, 1.0)
			if star_tex != null:
				_draw_tex_centered(c, star_tex, psp, (54.0 + (1.0 - u) * 24.0) * z, arena._torch_phase * 1.4, Color(0.55, 0.98, 1.0, 0.96))
			c.draw_arc(psp, (p.radius + 10.0 + u * 26.0) * z, 0.0, TAU, 20, Color(0.68, 0.99, 1.0, 0.95), 3.0 * z)

	for e in arena._get_alive_enemies():
		if e.is_heavy_windup and e.attack_windup_pending and e.attack_windup <= 0.50:
			any_hot = true
			min_rem = minf(min_rem, e.attack_windup)
			var esp := arena._world_to_screen(e.pos)
			var u := clampf(e.attack_windup / 0.50, 0.0, 1.0)
			var fdir := Vector2(cos(e.visual_facing), sin(e.visual_facing))
			var star_p := esp + fdir * (e.radius * 1.15 * z)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, star_p, 84.0 * z, 0.0, Color(0.45, 0.96, 1.0, 0.65))
			if star_tex != null:
				_draw_tex_centered(c, star_tex, star_p, (74.0 + (1.0 - u) * 32.0) * z, arena._torch_phase * 1.8, Color(0.70, 0.99, 1.0, 1.0))
			c.draw_arc(star_p, (14.0 + u * 34.0) * z, 0.0, TAU, 22, Color(0.82, 1.0, 1.0, 0.96), 3.4 * z)
		if e.is_telegraphing:
			var rem := maxf(0.0, e.telegraph_duration - e.telegraph_elapsed)
			if rem <= 0.50 and w.pos.distance_to(e.telegraph_pos) <= e.telegraph_radius + wr:
				any_hot = true
				min_rem = minf(min_rem, rem)

	for h in arena.hazards:
		if h.kind == HazardEntity.Kind.VOLCANO_PLUME and h.life <= 0.50 and w.pos.distance_to(h.pos) <= h.radius + wr:
			any_hot = true
			min_rem = minf(min_rem, h.life)

	if any_hot and not w.is_reflecting():
		var u := clampf(min_rem / 0.50, 0.0, 1.0)
		var alert_p := wsp + Vector2(0.0, -(wr * 2.15 + 16.0) * z)
		if glow_tex != null:
			_draw_tex_centered(c, glow_tex, alert_p, 72.0 * z, 0.0, Color(0.38, 0.96, 1.0, 0.58))
		if star_tex != null:
			_draw_tex_centered(c, star_tex, alert_p, (56.0 + (1.0 - u) * 26.0) * z, arena._torch_phase * 2.0, Color(0.75, 1.0, 1.0, 0.98))
		c.draw_arc(wsp, (wr * 1.55 + u * 32.0) * z, 0.0, TAU, 28, Color(0.55, 0.98, 1.0, 0.88), 3.2 * z)

static func _draw_weapon_ribbon_trail(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var w := arena.warrior
	if arena.phase != CombatArena.RunPhase.FIGHTING:
		return
	var active_swing: bool = (w.swing_anim_timer > 0.0 or w.state == WarriorEntity.State.BLADESTORM or w.state == WarriorEntity.State.CHARGING or w.state == WarriorEntity.State.EXECUTING)
	if not active_swing:
		return
	var n := w.weapon_trail.size()
	if n < 2:
		return
	var col := Color(0.86, 0.88, 0.94)
	if w.weapon_id == "thunderfury":
		col = Color(0.42, 0.94, 1.0)
	elif w.weapon_id == "shadowmourne":
		col = Color(0.84, 0.40, 1.0)
	elif w.weapon_id == "earthshaker":
		col = Color(1.0, 0.56, 0.16)
	else:
		var eq_wp := GameData.get_equipped_item("weapon")
		var r_id := str(eq_wp.get("rarity", "common"))
		if r_id != "common":
			col = GameData.get_rarity_info(r_id).get("color", col)
	if w.is_avatar_active():
		col = Color(1.0, 0.82, 0.24)
	var max_seg := 76.0 * z
	for i in range(n - 1):
		var p1 := arena._world_to_screen(w.weapon_trail[i])
		var p2 := arena._world_to_screen(w.weapon_trail[i + 1])
		if p1.distance_to(p2) > max_seg:
			continue
		var t := float(i + 1) / float(n)
		c.draw_line(p1, p2, Color(col.r, col.g, col.b, t * 0.68), (2.2 + t * 9.5) * z)
		c.draw_line(p1, p2, Color(1.0, 0.98, 0.92, t * 0.48), (1.0 + t * 3.2) * z)

static func draw_world_text_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	# 先在 Additive 辉光层之上绘制敌人血条与三色施法条，确保绝不被刀光/大风车掩埋
	_draw_enemy_overhead_bars(arena, c, z)
	if arena._default_font == null:
		return
	# 分岔双门世界内浮标（符文徽章字样 + 选门期高亮名称与点击破门提示）
	for rm in arena.run_rooms:
		var r_idx: int = int(rm.get("index", 1))
		if r_idx >= 3:
			continue
		var opts: Array = rm.get("gate_options", [])
		var chosen_side: int = int(rm.get("chosen_side", -1))
		var is_active_fork: bool = (arena.phase == CombatArena.RunPhase.GATE_SELECT and r_idx == arena.current_room)
		for side_i in range(mini(2, opts.size())):
			if chosen_side >= 0 and chosen_side != side_i:
				continue
			var opt: Dictionary = opts[side_i]
			var g_col: Color = opt.get("color", Color(1.0, 0.84, 0.30))
			var g_center := arena._world_to_screen(arena.get_gate_world_pos(rm, side_i))
			if g_center.y < -80.0 or g_center.y > 1100.0:
				continue
			var badge_p := g_center + Vector2(0.0, -34.0 * z)
			var glyph := str(opt.get("icon_glyph", "战"))
			var g_alpha := 1.0 if is_active_fork else 0.72
			var g_sz := int(round((17.0 if is_active_fork else 13.0) * z))
			c.draw_string_outline(arena._default_font, badge_p + Vector2(-24.0, 6.0 * z), glyph, HORIZONTAL_ALIGNMENT_CENTER, 48.0, g_sz, 3, Color(0.04, 0.03, 0.06, g_alpha))
			c.draw_string(arena._default_font, badge_p + Vector2(-24.0, 6.0 * z), glyph, HORIZONTAL_ALIGNMENT_CENTER, 48.0, g_sz, Color(g_col.r, g_col.g, g_col.b, g_alpha).lightened(0.18))
			if is_active_fork:
				var title_s := str(opt.get("name", ""))
				var tag_s := "%s · 点此破门" % str(opt.get("tag", ""))
				c.draw_string_outline(arena._default_font, badge_p + Vector2(-90.0, -24.0 * z), title_s, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 14, 4, Color(0.04, 0.03, 0.06, 0.96))
				c.draw_string(arena._default_font, badge_p + Vector2(-90.0, -24.0 * z), title_s, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 14, g_col.lightened(0.22))
				var sub_y := badge_p.y + 44.0 * z
				var pill_r := Rect2(badge_p.x - 58.0 * z, sub_y - 11.5 * z, 116.0 * z, 16.0 * z)
				c.draw_rect(pill_r, Color(0.05, 0.04, 0.08, 0.84))
				c.draw_rect(pill_r, Color(g_col.r, g_col.g, g_col.b, 0.45), false, 1.2)
				c.draw_string_outline(arena._default_font, Vector2(badge_p.x - 90.0, sub_y), tag_s, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 11, 3, Color(0.04, 0.03, 0.06, 0.92))
				c.draw_string(arena._default_font, Vector2(badge_p.x - 90.0, sub_y), tag_s, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 11, Color(0.95, 0.94, 0.98, 0.96))
	# 地面装备掉落光柱悬浮名称与装等标签
	for orb in arena.loot_orbs:
		if orb.kind == LootOrb.Kind.GEAR and not orb.is_magneting():
			var osp := arena._world_to_screen(orb.pos) + Vector2(0.0, -(orb.z_height + 24.0) * z)
			var r_info := GameData.get_rarity_info(str(orb.gear_item.get("rarity", "common")))
			var r_col: Color = r_info.get("color", Color.WHITE)
			var lbl := "%s 装%d" % [str(orb.gear_item.get("name", "装备")), int(orb.gear_item.get("ilvl", 1))]
			c.draw_string_outline(arena._default_font, osp + Vector2(-110.0, 0.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 12, 3, Color(0.04, 0.03, 0.06))
			c.draw_string(arena._default_font, osp + Vector2(-110.0, 0.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 220.0, 12, r_col)
	# 最佳盾反窗口头顶穿透角标（仅盾反就绪且高危攻击将在 ≤0.5s 命中时闪现）
	if arena.phase == CombatArena.RunPhase.FIGHTING and arena.warrior.state != WarriorEntity.State.DEAD and not arena.warrior.is_reflecting() and arena.warrior.reflect_cd <= 0.0 and arena.is_reflect_window_optimal():
		var wsp := arena._world_to_screen(arena.warrior.pos) + Vector2(0.0, -(arena.warrior.get_current_radius() * 2.35 + 32.0) * z)
		c.draw_string_outline(arena._default_font, wsp + Vector2(-72.0, 0.0), "◆ 盾反!", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 15, 4, Color(0.02, 0.08, 0.14))
		c.draw_string(arena._default_font, wsp + Vector2(-72.0, 0.0), "◆ 盾反!", HORIZONTAL_ALIGNMENT_CENTER, 144.0, 15, Color(0.62, 1.0, 1.0))
	var vp := c.get_viewport_rect().size
	if vp.y <= 1.0:
		vp = Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	var fade_y := vp.y - 236.0
	for t in arena.floating_texts:
		var sp := arena._world_to_screen(t.pos)
		# 靠近底部技能区自动淡出，绝不与下方血条/技能圆环重影
		var hud_fade := clampf((fade_y - sp.y) / 68.0, 0.0, 1.0)
		if hud_fade <= 0.02:
			continue
		var col := t.color
		col.a = t.get_alpha() * hud_fade
		var sz := int(round(float(t.font_size) * t.get_scale()))
		var out_col := t.outline_color
		out_col.a = col.a * 0.95
		c.draw_string_outline(arena._default_font, sp + Vector2(-240.0, 0.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 480.0, sz, t.outline_size, out_col)
		c.draw_string(arena._default_font, sp + Vector2(-240.0, 0.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 480.0, sz, col)

static func _draw_tex_centered(c: CanvasItem, tex: Texture2D, pos: Vector2, size: float, rot: float, mod: Color) -> void:
	c.draw_set_transform(pos, rot, Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_ground_shadow(c: CanvasItem, pos: Vector2, rx: float, ry: float) -> void:
	c.draw_set_transform(pos, 0.0, Vector2(1.0, ry / maxf(0.1, rx)))
	c.draw_circle(Vector2.ZERO, rx, Color(0.02, 0.01, 0.04, 0.56))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _build_jagged_bolt(p1: Vector2, p2: Vector2, segs: int, amp: float, seed_val: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(p1)
	var dir := (p2 - p1)
	var perp := Vector2(-dir.y, dir.x).normalized() if dir.length_squared() > 1.0 else Vector2.RIGHT
	for i in range(1, segs):
		var t := float(i) / float(segs)
		var h := sin(float(seed_val * 13 + i * 71) + Time.get_ticks_msec() * 0.04) * amp
		pts.append(p1.lerp(p2, t) + perp * h)
	pts.append(p2)
	return pts

static func _draw_legendary_weapon_aura(arena: CombatArena, c: CanvasItem, wsp: Vector2, wr: float, z: float, glow_tex: Texture2D, star_tex: Texture2D) -> void:
	var w := arena.warrior
	var sword_angle := w.spin_angle if w.state == WarriorEntity.State.BLADESTORM else (w.visual_facing + w.get_weapon_swing_offset())
	var wp_len := wr * (3.10 if w.spec_id == "arms" else 2.75)
	var b_dir := Vector2(cos(sword_angle), sin(sword_angle))
	var b_hilt := wsp + b_dir * (wr * 0.65)
	var b_mid := wsp + b_dir * (wp_len * 0.56)
	var b_tip := wsp + b_dir * (wp_len * 0.98)
	var pulse := 0.84 + 0.16 * sin(arena._torch_phase * 2.8)

	match w.weapon_id:
		"thunderfury":
			# 雷霆之怒·风剑：青白等离子刃鞘 + 双叉高频电弧 + 飓风风暴核心
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, b_mid, wr * 3.1 * pulse, 0.0, Color(0.26, 0.88, 1.0, 0.42))
				_draw_tex_centered(c, glow_tex, b_tip, wr * 1.9 * pulse, 0.0, Color(0.72, 0.98, 1.0, 0.50))
			c.draw_line(b_hilt, b_tip, Color(0.30, 0.86, 1.0, 0.46), 11.0 * z)
			c.draw_line(b_hilt, b_tip, Color(0.86, 0.99, 1.0, 0.80), 3.6 * z)
			var bolt1 := _build_jagged_bolt(b_hilt, b_tip, 5, 7.5 * z, 11)
			var bolt2 := _build_jagged_bolt(b_hilt, b_tip, 4, 5.5 * z, 29)
			c.draw_polyline(bolt1, Color(0.40, 0.94, 1.0, 0.88), 2.4 * z)
			c.draw_polyline(bolt2, Color(0.92, 0.99, 1.0, 0.85), 1.4 * z)
			if star_tex != null:
				_draw_tex_centered(c, star_tex, b_hilt, 22.0 * z * pulse, arena._torch_phase * 1.2, Color(0.56, 0.96, 1.0, 0.72))
		"shadowmourne":
			# 影之哀伤：暗紫灵魂烈焰斧刃光晕 + 符文寒芒 + 飘升魂火微粒
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, b_mid, wr * 3.2 * pulse, 0.0, Color(0.80, 0.24, 1.0, 0.46))
				_draw_tex_centered(c, glow_tex, b_tip, wr * 2.2 * pulse, 0.0, Color(1.0, 0.34, 0.86, 0.42))
			c.draw_line(b_mid, b_tip, Color(0.82, 0.24, 1.0, 0.56), 13.0 * z)
			c.draw_line(b_mid, b_tip, Color(0.98, 0.84, 1.0, 0.82), 3.8 * z)
			for si in range(3):
				var ft := fmod(arena._torch_phase * 0.45 + float(si) * 0.33, 1.0)
				var sp_pos := b_mid.lerp(b_tip, ft) + Vector2(sin(arena._torch_phase * 3.0 + float(si) * 2.1) * 8.0 * z, -ft * 16.0 * z)
				c.draw_circle(sp_pos, (3.6 - ft * 1.6) * z, Color(0.92, 0.44, 1.0, (1.0 - ft) * 0.92))
		"earthshaker":
			# 裂地者战锤：炽热熔岩锤头核心 + 岩浆裂纹热浪 + 飞溅炉火余烬
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, b_tip, wr * 3.4 * pulse, 0.0, Color(1.0, 0.44, 0.10, 0.50))
				_draw_tex_centered(c, glow_tex, b_tip, wr * 1.8 * pulse, 0.0, Color(1.0, 0.86, 0.34, 0.56))
			c.draw_line(b_mid, b_tip, Color(1.0, 0.46, 0.12, 0.52), 12.0 * z)
			for ei in range(4):
				var ft := fmod(arena._torch_phase * 0.55 + float(ei) * 0.25, 1.0)
				var ea := sword_angle + sin(float(ei) * 2.3 + arena._torch_phase) * 1.1
				var ep := b_tip + Vector2(cos(ea), sin(ea)) * (ft * 22.0 * z) + Vector2(0.0, -ft * 12.0 * z)
				c.draw_circle(ep, (3.2 - ft * 1.5) * z, Color(1.0, 0.72, 0.20, (1.0 - ft) * 0.95))
		_:
			# 非传奇精良/稀有/史诗/套装武器：按品质在剑尖呈现柔和附魔流光
			var eq_wp := GameData.get_equipped_item("weapon")
			var r_rank := GameData.get_rarity_rank(str(eq_wp.get("rarity", "common")))
			if r_rank >= 2 and glow_tex != null:
				var r_col: Color = GameData.get_rarity_info(str(eq_wp.get("rarity", "rare"))).get("color", Color(0.40, 0.78, 1.0))
				var intensity := 0.18 + float(r_rank - 2) * 0.08
				_draw_tex_centered(c, glow_tex, b_tip, wr * (1.5 + float(r_rank) * 0.18) * pulse, 0.0, Color(r_col.r, r_col.g, r_col.b, intensity))
				c.draw_line(b_mid, b_tip, Color(r_col.r, r_col.g, r_col.b, intensity * 1.35), 4.0 * z)

# ======================== M2 生物群落地面细节与 Boss 圣坛多层建筑辅助 ========================

static func _draw_vanguard_floor_details(arena: CombatArena, c: CanvasItem, cx: float, cy: float, r_hw: float, y_top: float, y_bot: float, center_s: Vector2, z: float, r_idx: int) -> void:
	# 1. 战损暗红军团长地毯（居中铺设 + 织金流苏边缘，低饱和压暗以确保技能红圈与单位高对比弹出）
	var rug_tl := arena._world_to_screen(Vector2(cx - 46.0, y_top + 68.0))
	var rug_br := arena._world_to_screen(Vector2(cx + 46.0, y_bot - 64.0))
	var rug_r := Rect2(rug_tl, rug_br - rug_tl)
	c.draw_rect(Rect2(rug_r.position + Vector2(-3.0, 3.0), rug_r.size + Vector2(6.0, 3.0)), Color(0.015, 0.01, 0.025, 0.48))
	c.draw_rect(rug_r, Color(0.24, 0.075, 0.095, 0.72))
	c.draw_rect(rug_r.grow(-5.0 * z), Color(0.72, 0.54, 0.26, 0.36), false, 1.8 * z)
	c.draw_rect(rug_r.grow(-9.0 * z), Color(0.16, 0.045, 0.060, 0.50), false, 1.2 * z)
	# 上下织金流苏边
	for fi in range(9):
		var fx := lerpf(rug_r.position.x + 5.0 * z, rug_r.end.x - 5.0 * z, float(fi) / 8.0)
		c.draw_line(Vector2(fx, rug_r.position.y), Vector2(fx, rug_r.position.y - 6.0 * z), Color(0.76, 0.58, 0.28, 0.52), 1.6 * z)
		c.draw_line(Vector2(fx, rug_r.end.y), Vector2(fx, rug_r.end.y + 6.0 * z), Color(0.76, 0.58, 0.28, 0.52), 1.6 * z)
	# 地毯战损裂口与缝线细节
	var tear_p := arena._world_to_screen(Vector2(cx + 18.0, cy + 56.0))
	c.draw_colored_polygon(PackedVector2Array([
		tear_p + Vector2(-12.0, -4.0) * z, tear_p + Vector2(18.0, -10.0) * z,
		tear_p + Vector2(22.0, 6.0) * z, tear_p + Vector2(-6.0, 9.0) * z
	]), Color(0.08, 0.075, 0.11, 0.78))

	# 2. 南北双锻铁地牢排水铁栅
	_draw_iron_grate(c, arena._world_to_screen(Vector2(cx - 104.0, cy - 132.0)), 62.0 * z, 42.0 * z, z, Color(0.08, 0.12, 0.18, 0.26))
	_draw_iron_grate(c, arena._world_to_screen(Vector2(cx + 104.0, cy + 132.0)), 62.0 * z, 42.0 * z, z, Color(0.08, 0.12, 0.18, 0.26))

	# 3. 4 处石板风化分叉裂纹（暗缝 + 微高光刃口，增强真实石板厚重感）
	_draw_stone_crack(c, arena._world_to_screen(Vector2(cx - r_hw + 14.0, cy - 68.0)), 0.36, 98.0, z, r_idx * 13 + 1)
	_draw_stone_crack(c, arena._world_to_screen(Vector2(cx + r_hw - 14.0, cy - 120.0)), PI - 0.44, 92.0, z, r_idx * 13 + 2)
	_draw_stone_crack(c, arena._world_to_screen(Vector2(cx - r_hw + 22.0, cy + 108.0)), -0.32, 86.0, z, r_idx * 13 + 3)
	_draw_stone_crack(c, arena._world_to_screen(Vector2(cx + r_hw - 16.0, cy + 36.0)), PI + 0.28, 102.0, z, r_idx * 13 + 4)

	# 4. 干涸古战血迹 + 角落散落白骨残片
	if ArtAssets.tex_blood_splat != null:
		_draw_tex_centered(c, ArtAssets.tex_blood_splat, arena._world_to_screen(Vector2(cx - 64.0, cy - 36.0)), 96.0 * z, 0.85, Color(0.42, 0.05, 0.07, 0.32))
		_draw_tex_centered(c, ArtAssets.tex_blood_splat, arena._world_to_screen(Vector2(cx + 72.0, cy + 84.0)), 108.0 * z, 2.45, Color(0.38, 0.05, 0.07, 0.28))
	_draw_bone_cluster(c, arena._world_to_screen(Vector2(cx - r_hw + 38.0, cy - 204.0)), z, 11)
	_draw_bone_cluster(c, arena._world_to_screen(Vector2(cx + r_hw - 38.0, cy + 196.0)), z, 23)

	# 5. 中央石刻古战士圆徽地纹
	c.draw_arc(center_s, 82.0 * z, 0.0, TAU, 32, Color(0.56, 0.50, 0.42, 0.28), 2.4 * z)
	c.draw_arc(center_s, 64.0 * z, 0.0, TAU, 24, Color(0.42, 0.38, 0.48, 0.22), 1.4 * z)
	for ni in range(8):
		var na := float(ni) * (TAU / 8.0)
		var p_in := center_s + Vector2(cos(na), sin(na)) * (64.0 * z)
		var p_out := center_s + Vector2(cos(na), sin(na)) * (82.0 * z)
		c.draw_line(p_in, p_out, Color(0.58, 0.50, 0.38, 0.28), 2.0 * z)
	if ArtAssets.tex_rune_ring != null:
		_draw_tex_centered(c, ArtAssets.tex_rune_ring, center_s, 168.0 * z, float(r_idx) * 0.7, Color(0.68, 0.62, 0.52, 0.18))

static func _draw_boss_sanctuary_layers(arena: CombatArena, c: CanvasItem, cx: float, cy: float, r_hw: float, y_top: float, y_bot: float, z: float, carpet_tex: Texture2D, pulse_slow: float) -> void:
	var boss_id := str(GameData.get_boss_variant_for_key(arena.key_level).get("id", "iron_lord"))
	var active_boss := arena.get_active_boss()
	var is_p2 := (active_boss != null and active_boss.boss_phase2)

	# 1. 皇家迎宾战毯（按 3 位 Boss 着色）+ 北墙双侧破损战旗
	var c_tl := arena._world_to_screen(Vector2(cx - 66.0, y_top + 48.0))
	var c_br := arena._world_to_screen(Vector2(cx + 66.0, y_bot - 34.0))
	var c_rect := Rect2(c_tl, c_br - c_tl)
	c.draw_rect(Rect2(c_rect.position + Vector2(-5.0, 4.0), c_rect.size + Vector2(10.0, 4.0)), Color(0.02, 0.01, 0.02, 0.64))
	var carpet_mod := Color(0.84, 0.80, 0.88, 0.95)
	var banner_cloth := Color(0.46, 0.10, 0.12, 0.92)
	var banner_trim := Color(0.88, 0.68, 0.30, 0.88)
	if boss_id == "patchwerk":
		carpet_mod = Color(0.52, 0.76, 0.50, 0.92)
		banner_cloth = Color(0.18, 0.34, 0.16, 0.92)
		banner_trim = Color(0.56, 0.88, 0.38, 0.85)
	elif boss_id == "flame_weaver":
		carpet_mod = Color(1.08, 0.82, 0.64, 0.96)
		banner_cloth = Color(0.54, 0.18, 0.08, 0.92)
		banner_trim = Color(1.0, 0.78, 0.28, 0.92)
	if carpet_tex != null:
		c.draw_texture_rect(carpet_tex, c_rect, false, carpet_mod)
	else:
		c.draw_rect(c_rect, Color(0.36, 0.08, 0.12, 0.85))
	for b_side: float in [-1.0, 1.0]:
		var bp := arena._world_to_screen(Vector2(cx + b_side * 124.0, y_top + 28.0))
		_draw_tattered_banner(c, bp, 34.0 * z, 64.0 * z, z, banner_cloth, banner_trim)

	# 2. 阶梯式黑曜石八角 Boss 圣坛高台（投影 + 外层石阶 + 内层锻铁祭坛面）
	var boss_ring := arena._world_to_screen(Vector2(cx, cy - 80.0))
	var dais_rim := Color(0.44, 0.96, 0.36, 0.62) if boss_id == "patchwerk" else (Color(1.0, 0.66, 0.22, 0.68) if boss_id == "flame_weaver" else Color(0.86, 0.42, 0.24, 0.64))
	var oct_outer := PackedVector2Array()
	var oct_shadow := PackedVector2Array()
	var oct_inner := PackedVector2Array()
	for oi in range(8):
		var oa := float(oi) * (TAU / 8.0) + PI / 8.0
		var dir := Vector2(cos(oa), sin(oa))
		oct_outer.append(boss_ring + dir * (142.0 * z))
		oct_shadow.append(boss_ring + dir * (146.0 * z) + Vector2(0.0, 9.0 * z))
		oct_inner.append(boss_ring + dir * (114.0 * z))
	c.draw_colored_polygon(oct_shadow, Color(0.01, 0.01, 0.02, 0.56))
	c.draw_colored_polygon(oct_outer, Color(0.09, 0.085, 0.125, 0.78))
	c.draw_colored_polygon(oct_inner, Color(0.065, 0.062, 0.095, 0.82))
	var loop_out := PackedVector2Array(oct_outer)
	loop_out.append(oct_outer[0])
	var loop_in := PackedVector2Array(oct_inner)
	loop_in.append(oct_inner[0])
	c.draw_polyline(loop_out, Color(0.02, 0.02, 0.03, 0.92), 4.0 * z)
	c.draw_polyline(loop_out, dais_rim, 2.2 * z)
	c.draw_polyline(loop_in, dais_rim.darkened(0.20), 1.6 * z)

	# 3. 四角重型锁链锚柱（用真实锻铁链条牵引中央 Boss 圣坛）
	var chain_tint := Color(0.44, 0.52, 0.38) if boss_id == "patchwerk" else (Color(0.68, 0.48, 0.28) if boss_id == "flame_weaver" else Color(0.52, 0.44, 0.46))
	for px_s: float in [-1.0, 1.0]:
		for py_off: float in [-192.0, 138.0]:
			var anchor_w := Vector2(cx + px_s * (r_hw - 36.0), cy + py_off)
			var anchor_p := arena._world_to_screen(anchor_w)
			var to_dais := (boss_ring - anchor_p).normalized()
			var chain_end := boss_ring - to_dais * (138.0 * z)
			_draw_iron_chain(c, anchor_p, chain_end, z, 18.0, chain_tint)
			c.draw_circle(anchor_p + Vector2(0.0, 4.0 * z), 15.0 * z, Color(0.02, 0.015, 0.03, 0.65))
			c.draw_circle(anchor_p, 14.0 * z, Color(0.16, 0.14, 0.20, 0.96))
			c.draw_arc(anchor_p, 14.0 * z, 0.0, TAU, 14, dais_rim, 2.2 * z)
			c.draw_circle(anchor_p, 4.5 * z, Color(0.72, 0.66, 0.58, 0.90))

	# 4. 3 位 Boss 专属主题圣坛核心细节
	match boss_id:
		"flame_weaver":
			# 烈焰织法者：三层逆转黄金太阳奥术法阵 + 12 道天球符文辐条 + 6 道锯齿熔岩火山裂隙 + 四角烈焰方尖碑火座
			var f_inten := (0.72 if is_p2 else 0.44) * pulse_slow
			c.draw_circle(boss_ring, 158.0 * z, Color(1.0, 0.42, 0.08, 0.16 if is_p2 else 0.09))
			for ray_i in range(6):
				var ra := float(ray_i) * (TAU / 6.0) + 0.25
				var p_in := boss_ring + Vector2(cos(ra), sin(ra)) * (38.0 * z)
				_draw_stone_crack(c, p_in, ra, 132.0, z, 70 + ray_i, Color(1.0, 0.54 if not is_p2 else 0.72, 0.14, f_inten), 4.2 if is_p2 else 3.2)
			for spoke_i in range(12):
				var sa := float(spoke_i) * (TAU / 12.0) + arena._torch_phase * (0.14 if is_p2 else 0.05)
				var sp0 := boss_ring + Vector2(cos(sa), sin(sa)) * (74.0 * z)
				var sp1 := boss_ring + Vector2(cos(sa), sin(sa)) * (112.0 * z)
				c.draw_line(sp0, sp1, Color(1.0, 0.80, 0.30, 0.34 if is_p2 else 0.22), 1.8 * z)
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 256.0 * z, arena._torch_phase * (0.28 if is_p2 else 0.12), Color(1.0, 0.56, 0.14, 0.56 if is_p2 else 0.40))
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 168.0 * z, -arena._torch_phase * (0.42 if is_p2 else 0.18), Color(1.0, 0.84, 0.30, 0.52 if is_p2 else 0.34))
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 92.0 * z, arena._torch_phase * (0.55 if is_p2 else 0.24), Color(1.0, 0.94, 0.54, 0.44 if is_p2 else 0.26))
		"patchwerk":
			# 缝合怪帕奇维克：中央锈蚀屠宰铁栅毒坑 + 干涸血污 + 4 口冒泡绿毒排污槽 + 向心渗透毒液裂纹
			var p_inten := (0.68 if is_p2 else 0.42) * pulse_slow
			c.draw_circle(boss_ring, 154.0 * z, Color(0.20, 0.68, 0.18, 0.18 if is_p2 else 0.10))
			_draw_iron_grate(c, boss_ring, 118.0 * z, 118.0 * z, z, Color(0.32, 0.96, 0.26, 0.48 if is_p2 else 0.30))
			if ArtAssets.tex_blood_splat != null:
				_draw_tex_centered(c, ArtAssets.tex_blood_splat, boss_ring + Vector2(-62.0, 52.0) * z, 96.0 * z, 0.5, Color(0.42, 0.05, 0.08, 0.42))
				_draw_tex_centered(c, ArtAssets.tex_blood_splat, boss_ring + Vector2(68.0, -34.0) * z, 88.0 * z, 2.2, Color(0.38, 0.05, 0.08, 0.38))
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 246.0 * z, -arena._torch_phase * (0.22 if is_p2 else 0.09), Color(0.38, 0.96, 0.34, 0.58 if is_p2 else 0.38))
			c.draw_arc(boss_ring, 134.0 * z, 0.0, TAU, 32, Color(0.38, 0.94, 0.32, p_inten), 3.6 * z)
			for vx: float in [-r_hw + 44.0, r_hw - 44.0]:
				for vy: float in [-135.0, 95.0]:
					var vp_p := arena._world_to_screen(Vector2(cx + vx, cy + vy))
					var seep_ang := (boss_ring - vp_p).angle()
					_draw_stone_crack(c, vp_p + Vector2(cos(seep_ang), sin(seep_ang)) * (22.0 * z), seep_ang, 74.0, z, int(absf(vx + vy)), Color(0.36, 0.96, 0.28, 0.42 * pulse_slow), 2.6)
					c.draw_circle(vp_p, 25.0 * z, Color(0.08, 0.14, 0.09, 0.94))
					c.draw_circle(vp_p, 18.0 * z, Color(0.24, 0.76, 0.22, 0.58 if is_p2 else 0.38))
					c.draw_arc(vp_p, 25.0 * z, 0.0, TAU, 18, Color(0.46, 0.96, 0.38, 0.72), 2.4 * z)
					var bub_r := (4.2 + 5.0 * fmod(arena._torch_phase * 0.45 + absf(vy) * 0.01, 1.0)) * z
					c.draw_arc(vp_p + Vector2(sin(arena._torch_phase + vx) * 4.5 * z, 0.0), bub_r, 0.0, TAU, 10, Color(0.76, 1.0, 0.62, 0.80), 1.7 * z)
		_:
			# 铁棘领主：黑石熔炉双侧熔渣沟槽 + 跨沟铆钉铁栅桥 + 八角锻铁砧徽 + P2 白热岩浆裂缝
			var i_inten := (0.78 if is_p2 else 0.48) * pulse_slow
			for ch_side: float in [-1.0, 1.0]:
				var ch_top := arena._world_to_screen(Vector2(cx + ch_side * 108.0, y_top + 64.0))
				var ch_bot := arena._world_to_screen(Vector2(cx + ch_side * 108.0, y_bot - 64.0))
				c.draw_line(ch_top, ch_bot, Color(0.09, 0.04, 0.03, 0.94), 19.0 * z)
				c.draw_line(ch_top, ch_bot, Color(1.0, 0.32, 0.08, i_inten), 11.0 * z)
				c.draw_line(ch_top, ch_bot, Color(1.0, 0.80, 0.28, i_inten * 0.90), 3.6 * z)
				for gy_off: float in [-120.0, 20.0, 160.0]:
					var g_pos := arena._world_to_screen(Vector2(cx + ch_side * 108.0, cy + gy_off))
					_draw_iron_grate(c, g_pos, 26.0 * z, 38.0 * z, z, Color(1.0, 0.42, 0.10, 0.26 * i_inten))
			for fi in range(4):
				var fa := float(fi) * (TAU / 4.0) + PI * 0.25
				_draw_stone_crack(c, boss_ring + Vector2(cos(fa), sin(fa)) * (32.0 * z), fa, 106.0, z, 91 + fi, Color(1.0, 0.46 if not is_p2 else 0.70, 0.12, 0.56 if is_p2 else 0.26), 3.4 if is_p2 else 2.2)
			for spoke_i in range(8):
				var sa := float(spoke_i) * (TAU / 8.0)
				var s0 := boss_ring + Vector2(cos(sa), sin(sa)) * (48.0 * z)
				var s1 := boss_ring + Vector2(cos(sa), sin(sa)) * (112.0 * z)
				c.draw_line(s0, s1, Color(0.56, 0.46, 0.38, 0.44), 3.2 * z)
				c.draw_circle(s1, 3.4 * z, Color(0.84, 0.68, 0.42, 0.72))
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 240.0 * z, arena._torch_phase * (0.20 if is_p2 else 0.07), Color(0.98, 0.28, 0.18, 0.58 if is_p2 else 0.38))

static func _draw_stone_crack(c: CanvasItem, origin: Vector2, dir_ang: float, length: float, z: float, seed_val: int, glow_col: Color = Color(0.0, 0.0, 0.0, 0.0), glow_w: float = 0.0) -> void:
	var segs := 5
	var pts := PackedVector2Array([origin])
	var cur := origin
	var cur_ang := dir_ang
	var seg_len := (length / float(segs)) * z
	var fork_idx := 2 + (seed_val % 2)
	var fork_start := origin
	var fork_ang := dir_ang + (0.62 if (seed_val % 2 == 0) else -0.62)
	for i in range(1, segs + 1):
		var jitter := sin(float(seed_val * 19 + i * 47)) * 0.42
		cur_ang += jitter
		cur += Vector2(cos(cur_ang), sin(cur_ang)) * seg_len
		pts.append(cur)
		if i == fork_idx:
			fork_start = cur
	var fork_pts := PackedVector2Array([
		fork_start,
		fork_start + Vector2(cos(fork_ang), sin(fork_ang)) * (seg_len * 0.95),
		fork_start + Vector2(cos(fork_ang + 0.24), sin(fork_ang + 0.24)) * (seg_len * 1.65),
	])
	# 石缝亮口高光（左上微偏移营造凹陷石阶厚感）
	var hi_pts := PackedVector2Array()
	for p in pts:
		hi_pts.append(p + Vector2(-1.2 * z, -1.2 * z))
	c.draw_polyline(hi_pts, Color(0.56, 0.54, 0.66, 0.16), 1.6 * z)
	# 深黑主裂隙与分岔
	c.draw_polyline(pts, Color(0.015, 0.012, 0.028, 0.86), 3.4 * z)
	c.draw_polyline(fork_pts, Color(0.015, 0.012, 0.028, 0.78), 2.3 * z)
	# 可选发光岩浆 / 秘法 / 邪能地脉核心
	if glow_col.a > 0.01 and glow_w > 0.1:
		c.draw_polyline(pts, glow_col, glow_w * z)
		c.draw_polyline(fork_pts, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.78), maxf(1.2, glow_w * 0.62) * z)
		c.draw_polyline(pts, Color(1.0, 0.96, 0.82, glow_col.a * 0.55), maxf(1.0, glow_w * 0.30) * z)

static func _draw_iron_grate(c: CanvasItem, center: Vector2, w: float, h: float, z: float, under_glow: Color = Color(0.0, 0.0, 0.0, 0.0)) -> void:
	var r := Rect2(center - Vector2(w * 0.5, h * 0.5), Vector2(w, h))
	# 深井阴影底坑 + 可选下方微光（熔渣/毒液/冷雾）
	c.draw_rect(r.grow(3.0 * z), Color(0.08, 0.075, 0.11, 0.85))
	c.draw_rect(r, Color(0.015, 0.014, 0.024, 0.94))
	if under_glow.a > 0.01:
		c.draw_rect(r.grow(-3.0 * z), under_glow)
	# 纵横锻铁栅条
	var bar_col := Color(0.28, 0.27, 0.34, 0.95)
	var bar_hi := Color(0.54, 0.52, 0.62, 0.45)
	var cols := maxi(3, int(round(w / maxf(10.0, 15.0 * z))))
	for ci in range(1, cols):
		var bx := r.position.x + w * (float(ci) / float(cols))
		c.draw_line(Vector2(bx, r.position.y), Vector2(bx, r.end.y), bar_col, 3.0 * z)
		c.draw_line(Vector2(bx - 0.8 * z, r.position.y), Vector2(bx - 0.8 * z, r.end.y), bar_hi, 1.0 * z)
	c.draw_line(Vector2(r.position.x, center.y), Vector2(r.end.x, center.y), bar_col, 3.2 * z)
	# 外锻铁边框 + 四角铆钉
	c.draw_rect(r, Color(0.02, 0.02, 0.03, 0.96), false, 3.6 * z)
	c.draw_rect(r, Color(0.42, 0.40, 0.48, 0.90), false, 2.0 * z)
	for rx: float in [r.position.x + 4.0 * z, r.end.x - 4.0 * z]:
		for ry: float in [r.position.y + 4.0 * z, r.end.y - 4.0 * z]:
			c.draw_circle(Vector2(rx, ry), 2.1 * z, Color(0.68, 0.64, 0.56, 0.85))

static func _draw_iron_chain(c: CanvasItem, p1: Vector2, p2: Vector2, z: float, link_step: float = 18.0, rust_tint: Color = Color(0.46, 0.42, 0.48)) -> void:
	var dist := p1.distance_to(p2)
	if dist < 6.0:
		return
	var dir := (p2 - p1) / dist
	var step := maxf(8.0, link_step * z)
	var count := int(floorf(dist / step))
	# 链条贴地暗影与底链
	c.draw_line(p1 + Vector2(0.0, 3.0 * z), p2 + Vector2(0.0, 3.0 * z), Color(0.015, 0.012, 0.025, 0.55), 5.2 * z)
	c.draw_line(p1, p2, rust_tint.darkened(0.38), 4.2 * z)
	for i in range(count + 1):
		var t := float(i) / float(maxi(1, count))
		var lp := p1.lerp(p2, t)
		if i % 2 == 0:
			c.draw_line(lp - dir * (4.4 * z), lp + dir * (4.4 * z), rust_tint.lightened(0.18), 2.2 * z)
		else:
			c.draw_circle(lp, 3.2 * z, rust_tint)
			c.draw_circle(lp, 1.4 * z, Color(0.05, 0.04, 0.07, 0.92))

static func _draw_bone_cluster(c: CanvasItem, pos: Vector2, z: float, seed_val: int) -> void:
	var bone_col := Color(0.66, 0.62, 0.54, 0.54)
	var bone_sh := Color(0.03, 0.025, 0.04, 0.45)
	var a1 := float(seed_val % 7) * 0.48
	var d1 := Vector2(cos(a1), sin(a1)) * (9.0 * z)
	var d2 := Vector2(cos(a1 + 1.15), sin(a1 + 1.15)) * (7.5 * z)
	c.draw_line(pos - d1 + Vector2(0.0, 2.0 * z), pos + d1 + Vector2(0.0, 2.0 * z), bone_sh, 3.4 * z)
	c.draw_line(pos - d1, pos + d1, bone_col, 2.4 * z)
	c.draw_circle(pos - d1, 2.0 * z, bone_col)
	c.draw_circle(pos + d1, 2.0 * z, bone_col)
	var p2 := pos + Vector2(7.0 * z, 5.0 * z)
	c.draw_line(p2 - d2, p2 + d2, bone_col.darkened(0.12), 2.0 * z)
	# 小颅骨剪影
	var sk := pos + Vector2(-5.5 * z, 5.5 * z)
	c.draw_circle(sk + Vector2(0.0, 1.8 * z), 4.8 * z, bone_sh)
	c.draw_circle(sk, 4.4 * z, bone_col)
	c.draw_circle(sk + Vector2(-1.5 * z, 0.6 * z), 1.1 * z, Color(0.08, 0.07, 0.10, 0.85))
	c.draw_circle(sk + Vector2(1.5 * z, 0.6 * z), 1.1 * z, Color(0.08, 0.07, 0.10, 0.85))

static func _draw_tattered_banner(c: CanvasItem, top_pos: Vector2, w: float, h: float, z: float, cloth_col: Color, trim_col: Color) -> void:
	var hw := w * 0.5
	var poly := PackedVector2Array([
		top_pos + Vector2(-hw, 0.0),
		top_pos + Vector2(hw, 0.0),
		top_pos + Vector2(hw * 0.92, h),
		top_pos + Vector2(hw * 0.15, h * 0.78),
		top_pos + Vector2(-hw * 0.20, h * 0.94),
		top_pos + Vector2(-hw * 0.92, h * 0.84),
	])
	var sh := PackedVector2Array()
	for pt in poly:
		sh.append(pt + Vector2(2.0 * z, 4.0 * z))
	c.draw_colored_polygon(sh, Color(0.015, 0.012, 0.025, 0.55))
	c.draw_colored_polygon(poly, cloth_col)
	c.draw_polyline(poly, trim_col, 1.6 * z)
	# 顶部锻铁横杆
	c.draw_line(top_pos + Vector2(-hw - 5.0 * z, 0.0), top_pos + Vector2(hw + 5.0 * z, 0.0), Color(0.32, 0.30, 0.38), 3.6 * z)
	c.draw_circle(top_pos + Vector2(-hw - 5.0 * z, 0.0), 2.8 * z, trim_col)
	c.draw_circle(top_pos + Vector2(hw + 5.0 * z, 0.0), 2.8 * z, trim_col)
	# 战旗中心菱钻纹章
	var em := top_pos + Vector2(0.0, h * 0.38)
	c.draw_colored_polygon(PackedVector2Array([
		em + Vector2(0.0, -7.0 * z), em + Vector2(5.5 * z, 0.0),
		em + Vector2(0.0, 7.0 * z), em + Vector2(-5.5 * z, 0.0)
	]), trim_col)


