class_name ArenaRenderer
extends RefCounted

## v0.6 分层暗黑奇幻渲染器：无缝石砖/皇家地毯/环境光遮蔽 + 持久贴花 + 关节化角色 + Additive 辉光特效 + 描边抛物线飘字

static func draw_floor_layer(arena: CombatArena, c: CanvasItem) -> void:
	var vp := Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	c.draw_rect(Rect2(Vector2.ZERO, vp), Color(0.035, 0.030, 0.052))

	var stone_tex := ArtAssets.tex_stone_floor
	var carpet_tex := ArtAssets.tex_boss_carpet
	var z := arena.get_effective_zoom()

	for r_idx in range(1, 5):
		var cy := -float(r_idx - 1) * GameData.ROOM_LENGTH
		var y_top := cy - GameData.ROOM_LENGTH * 0.5
		var y_bot := cy + GameData.ROOM_LENGTH * 0.5
		var tl := arena._world_to_screen(Vector2(-GameData.ARENA_HALF_WIDTH, y_top))
		var br := arena._world_to_screen(Vector2(GameData.ARENA_HALF_WIDTH, y_bot))
		var rect := Rect2(tl, br - tl)
		if rect.end.y < -120.0 or rect.position.y > vp.y + 120.0:
			continue

		# 1. 无缝手绘暗黑地牢石板纹理平铺（220px 世界步长，2x 像素锐度）
		if stone_tex != null:
			var tile_w := 220.0
			var tile_h := 220.0
			var tint := Color(1.02, 0.88, 0.90) if r_idx == 4 else Color(0.95, 0.96, 1.04)
			var tx := -GameData.ARENA_HALF_WIDTH
			while tx < GameData.ARENA_HALF_WIDTH - 1.0:
				var nx := minf(tx + tile_w, GameData.ARENA_HALF_WIDTH)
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

		# 2. 墙根环境光遮蔽（AO 软阴影带，立体景深）
		var ao_w := 34.0 * z
		for step in range(4):
			var frac := float(step) / 4.0
			var strip := ao_w * (1.0 - frac * 0.72)
			var a := 0.24 * (1.0 - frac * 0.7)
			c.draw_rect(Rect2(rect.position.x, rect.position.y, strip, rect.size.y), Color(0.02, 0.015, 0.035, a))
			c.draw_rect(Rect2(rect.end.x - strip, rect.position.y, strip, rect.size.y), Color(0.02, 0.015, 0.035, a))

		# 3. Boss 房中央皇家猩红金纹地毯 + 暗金法阵
		if r_idx == 4:
			var c_tl := arena._world_to_screen(Vector2(-62.0, y_top + 54.0))
			var c_br := arena._world_to_screen(Vector2(62.0, y_bot - 36.0))
			var c_rect := Rect2(c_tl, c_br - c_tl)
			c.draw_rect(Rect2(c_rect.position + Vector2(-5.0, 4.0), c_rect.size + Vector2(10.0, 4.0)), Color(0.02, 0.01, 0.02, 0.55))
			if carpet_tex != null:
				c.draw_texture_rect(carpet_tex, c_rect, false, Color(0.95, 0.90, 0.92, 0.94))
			else:
				c.draw_rect(c_rect, Color(0.36, 0.08, 0.12, 0.85))
			var boss_ring := arena._world_to_screen(Vector2(0.0, cy - 80.0))
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, boss_ring, 210.0 * z, arena._torch_phase * 0.06, Color(0.95, 0.22, 0.24, 0.30))

		# 4. 立体厚重石墙垛与壁柱
		var wall_w := 24.0 * z
		c.draw_rect(Rect2(Vector2(rect.position.x - wall_w, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.14, 0.12, 0.17))
		c.draw_rect(Rect2(Vector2(rect.end.x, rect.position.y), Vector2(wall_w, rect.size.y)), Color(0.14, 0.12, 0.17))
		# 墙体石块分割横缝与高光倒角
		var seg_y := y_top
		while seg_y < y_bot:
			var sy := arena._world_to_screen(Vector2(0.0, seg_y)).y
			c.draw_line(Vector2(rect.position.x - wall_w, sy), Vector2(rect.position.x, sy), Color(0.06, 0.05, 0.08), 2.0)
			c.draw_line(Vector2(rect.end.x, sy), Vector2(rect.end.x + wall_w, sy), Color(0.06, 0.05, 0.08), 2.0)
			seg_y += 72.0
		c.draw_line(rect.position, Vector2(rect.position.x, rect.end.y), Color(0.46, 0.40, 0.50), 3.0)
		c.draw_line(Vector2(rect.position.x + 2.5, rect.position.y), Vector2(rect.position.x + 2.5, rect.end.y), Color(0.04, 0.03, 0.06), 2.0)
		c.draw_line(Vector2(rect.end.x, rect.position.y), rect.end, Color(0.46, 0.40, 0.50), 3.0)
		c.draw_line(Vector2(rect.end.x - 2.5, rect.position.y), Vector2(rect.end.x - 2.5, rect.end.y), Color(0.04, 0.03, 0.06), 2.0)

		# 壁柱火把铁座（底色，发光交由 Additive 层渲染）
		for side in [-1.0, 1.0]:
			for ty_off in [-180.0, 0.0, 180.0]:
				var tp := arena._world_to_screen(Vector2(side * (GameData.ARENA_HALF_WIDTH + 3.0), cy + ty_off))
				c.draw_circle(tp + Vector2(0, 4.0 * z), 13.0 * z, Color(0.03, 0.02, 0.04, 0.65))
				c.draw_circle(tp, 12.0 * z, Color(0.24, 0.20, 0.26))
				c.draw_arc(tp, 12.0 * z, 0.0, TAU, 16, Color(0.56, 0.44, 0.28), 2.2)
				c.draw_circle(tp, 6.5 * z, Color(0.95, 0.44, 0.12))

		# 5. 房间北侧锻铁符文门闸
		if r_idx < 4:
			var g1 := arena._world_to_screen(Vector2(-78.0, y_top))
			var g2 := arena._world_to_screen(Vector2(78.0, y_top))
			var gate_open := r_idx < arena.current_room
			# 左右门柱
			for gp in [g1, g2]:
				c.draw_circle(gp + Vector2(0, 4.0 * z), 13.0 * z, Color(0, 0, 0, 0.55))
				c.draw_circle(gp, 12.0 * z, Color(0.24, 0.21, 0.28))
				c.draw_arc(gp, 12.0 * z, 0.0, TAU, 16, Color(0.76, 0.58, 0.28), 2.5)
			if gate_open:
				c.draw_line(g1, g2, Color(0.22, 0.88, 0.54, 0.32), 8.0 * z)
			else:
				c.draw_line(g1, g2, Color(0.18, 0.14, 0.20), 12.0 * z)
				c.draw_line(g1, g2, Color(0.78, 0.20, 0.24, 0.92), 6.0 * z)
				for bar_i in range(5):
					var bp := g1.lerp(g2, float(bar_i + 1) / 6.0)
					c.draw_circle(bp, 4.5 * z, Color(0.92, 0.72, 0.30))
					c.draw_circle(bp, 2.0 * z, Color(1.0, 0.94, 0.68))

	_draw_transition_arrows(arena, c, z)
	_draw_hazards(arena, c, z)
	_draw_enemy_telegraphs(arena, c, z)

static func _draw_transition_arrows(arena: CombatArena, c: CanvasItem, z: float) -> void:
	if arena.phase != CombatArena.RunPhase.TRANSITIONING:
		return
	for i in range(4):
		var wy := arena.warrior.pos.y - 70.0 - float(i) * 58.0
		var sp := arena._world_to_screen(Vector2(0.0, wy))
		var pulse := 0.30 + 0.60 * absf(sin(arena._torch_phase * 1.4 - float(i) * 0.8))
		var col := Color(0.36, 0.96, 0.62, pulse)
		c.draw_line(sp + Vector2(-22.0 * z, 11.0 * z), sp + Vector2(0, -11.0 * z), col, 4.5 * z)
		c.draw_line(sp + Vector2(22.0 * z, 11.0 * z), sp + Vector2(0, -11.0 * z), col, 4.5 * z)

static func _draw_hazards(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var pulse := 0.85 + 0.15 * sin(arena._torch_phase * 2.2)
	for h in arena.hazards:
		match h.kind:
			HazardEntity.Kind.LAVA_LINE:
				var p1 := arena._world_to_screen(h.pos)
				var p2 := arena._world_to_screen(h.end_pos)
				c.draw_line(p1, p2, Color(0.20, 0.05, 0.03, 0.75), 38.0 * z)
				c.draw_line(p1, p2, Color(1.0, 0.34, 0.08, 0.68 * pulse), 26.0 * z)
				c.draw_line(p1, p2, Color(1.0, 0.78, 0.22, 0.92), 9.0 * z)
			HazardEntity.Kind.FIRE_RING:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				c.draw_circle(cp, r, Color(0.95, 0.28, 0.08, 0.20 * pulse))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.05, arena._torch_phase * 0.25, Color(1.0, 0.56, 0.14, 0.65))
				c.draw_arc(cp, r, 0.0, TAU, 36, Color(1.0, 0.66, 0.18, 0.90), 4.5 * z)
			HazardEntity.Kind.BLOOD_POOL:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				if ArtAssets.tex_blood_splat != null:
					_draw_tex_centered(c, ArtAssets.tex_blood_splat, cp, r * 2.35, float(int(h.pos.x)) * 0.1, Color(0.92, 0.14, 0.22, 0.75))
				c.draw_circle(cp, r, Color(0.68, 0.06, 0.14, 0.38))
				c.draw_arc(cp, r, 0.0, TAU, 28, Color(0.98, 0.20, 0.30, 0.85), 3.0 * z)
			HazardEntity.Kind.DELAYED_QUAKE:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.0, -arena._torch_phase * 0.4, Color(1.0, 0.68, 0.20, 0.55))
				c.draw_arc(cp, r, 0.0, TAU, 32, Color(1.0, 0.72, 0.24, 0.72), 3.0 * z)
			HazardEntity.Kind.VOLCANO_PLUME:
				var cp := arena._world_to_screen(h.pos)
				var r := h.radius * z
				var prog := clampf(1.0 - (h.life / maxf(0.01, h.max_life)), 0.0, 1.0)
				c.draw_circle(cp, r, Color(0.98, 0.24, 0.08, 0.20))
				c.draw_circle(cp, r * prog, Color(1.0, 0.42, 0.12, 0.48))
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, r * 2.02, arena._torch_phase * 0.5, Color(1.0, 0.56, 0.16, 0.78))
				c.draw_arc(cp, r, 0.0, TAU, 32, Color(1.0, 0.62, 0.20, 0.95), 3.5 * z)

static func _draw_enemy_telegraphs(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for e in arena._get_alive_enemies():
		if not e.is_telegraphing:
			continue
		var cp := arena._world_to_screen(e.telegraph_pos)
		var max_r := e.telegraph_radius * z
		var prog := clampf(e.telegraph_elapsed / maxf(0.01, e.telegraph_duration), 0.0, 1.0)
		c.draw_circle(cp, max_r, Color(0.90, 0.12, 0.16, 0.18))
		c.draw_circle(cp, max_r * prog, Color(1.0, 0.20, 0.22, 0.36))
		if ArtAssets.tex_rune_ring != null:
			_draw_tex_centered(c, ArtAssets.tex_rune_ring, cp, max_r * 2.02, arena._torch_phase * 0.35, Color(1.0, 0.26, 0.28, 0.65))
		c.draw_arc(cp, max_r, 0.0, TAU, 36, Color(1.0, 0.32, 0.30, 0.96), 3.8 * z)

static func draw_decal_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	for d in arena.decals:
		var prog := d.progress()
		# 前 65% 保持清晰，后 35% 平滑淡出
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
	_draw_enemy_overhead_bars(arena, c, z)

static func _draw_destructibles(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for d in arena.destructibles:
		if d.broken:
			continue
		var sp := arena._world_to_screen(d.pos)
		var r := d.radius * z
		_draw_ground_shadow(c, sp + Vector2(0, 6.0 * z), r * 1.05, r * 0.68)
		if d.kind == DestructibleEntity.Kind.BARREL:
			c.draw_circle(sp, r, Color(0.46, 0.28, 0.15))
			c.draw_circle(sp + Vector2(-r * 0.2, -r * 0.2), r * 0.45, Color(0.62, 0.40, 0.22, 0.65))
			c.draw_arc(sp, r, 0.0, TAU, 16, Color(0.18, 0.14, 0.16), 3.0)
			c.draw_arc(sp, r * 0.62, 0.0, TAU, 14, Color(0.28, 0.16, 0.08), 1.8)
		else:
			c.draw_circle(sp, r, Color(0.22, 0.20, 0.26))
			c.draw_arc(sp, r, 0.0, TAU, 16, Color(0.56, 0.46, 0.34), 2.8)
			var flick := 0.88 + 0.12 * sin(arena._torch_phase * 2.0 + d.pos.x)
			c.draw_circle(sp, r * 0.60 * flick, Color(1.0, 0.46, 0.12))
			c.draw_circle(sp, r * 0.30, Color(1.0, 0.92, 0.56))

static func _draw_smoke_and_afterimages(arena: CombatArena, c: CanvasItem, z: float) -> void:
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
			var r := v.radius * z
			var dir := Vector2(cos(v.angle), sin(v.angle))
			var perp := Vector2(-dir.y, dir.x)
			var col := v.color
			col.a = a * 0.52
			# 真实战士剪影残影（肩甲 + 身体 + 披风锥尾）
			var cape := PackedVector2Array([
				sp + perp * r * 0.65,
				sp - perp * r * 0.65,
				sp - dir * r * 1.8,
			])
			c.draw_colored_polygon(cape, Color(col.r, col.g, col.b, col.a * 0.7))
			c.draw_circle(sp + perp * r * 0.78, r * 0.42, col)
			c.draw_circle(sp - perp * r * 0.78, r * 0.42, col)
			c.draw_circle(sp, r * 0.95, col)

static func _draw_debris(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for v in arena.vfx_items:
		if v.kind != VfxItem.Kind.DEBRIS:
			continue
		var a := 1.0 - v.progress()
		var ground_sp := arena._world_to_screen(v.pos)
		var sp := ground_sp + Vector2(0.0, -v.z_height * z)
		var sz := v.radius * z * clampf(a * 1.4, 0.35, 1.0)
		c.draw_circle(ground_sp + Vector2(0, 2.0), sz * 0.8, Color(0, 0, 0, 0.35 * a))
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
		c.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.08, 0.06, 0.10, a), 1.4)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_enemies(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var threshold := arena.warrior.get_execute_threshold()
	var free_exec := arena.warrior.free_execute_timer > 0.0
	for e in arena._get_alive_enemies():
		var bob := sin(arena._torch_phase * 2.1 + float(e.id)) * 2.4 * z
		var jitter := Vector2(randf_range(-3.5, 3.5), randf_range(-3.5, 3.5)) * z if (e.hit_jitter > 0.0 and (arena.hitstop_timer > 0.0 or e.hit_flash > 0.04)) else Vector2.ZERO
		var ground_sp := arena._world_to_screen(e.pos)
		var sp := ground_sp + Vector2(0.0, bob) + jitter
		var r := e.radius * z

		# 柔和地面椭圆影
		_draw_ground_shadow(c, ground_sp + Vector2(0, 7.5 * z), r * 1.12, r * 0.74)

		# 施法脚下旋转暗黑符文法阵
		if e.is_casting and e.cast_interruptible:
			if ArtAssets.tex_rune_ring != null:
				_draw_tex_centered(c, ArtAssets.tex_rune_ring, ground_sp, r * 3.4, arena._torch_phase * 0.65, Color(1.0, 0.84, 0.18, 0.85))
			else:
				c.draw_arc(ground_sp, r * 1.55, 0.0, TAU, 24, Color(1.0, 0.84, 0.16, 0.8), 2.8)

		# 斩杀血红脉动环
		if free_exec or e.is_executable(threshold):
			var pulse := 1.0 + sin(arena._torch_phase * 2.4) * 0.12
			c.draw_arc(ground_sp, (r + 9.0 * z) * pulse, 0.0, TAU, 24, Color(1.0, 0.14, 0.24, 0.96), 3.4 * z)

		if e.bolster_stacks > 0:
			c.draw_arc(ground_sp, r + 6.5 * z, 0.0, TAU, 20, Color(1.0, 0.62, 0.16, 0.88), 2.6 * z)
		if e.sunder_timer > 0.0:
			c.draw_arc(ground_sp, r + 4.0 * z, 0.0, TAU, 20, Color(1.0, 0.76, 0.22, 0.86), 2.2 * z)
		if e.slow_timer > 0.0:
			c.draw_arc(ground_sp, r + 2.0 * z, 0.0, TAU, 18, Color(0.38, 0.88, 1.0, 0.88), 2.0 * z)

		var body_col := Color(1.0, 0.96, 0.90) if e.hit_flash > 0.0 else e.get_body_color()
		var rim_col := Color(0.08, 0.05, 0.09)
		var dir := Vector2(cos(e.visual_facing), sin(e.visual_facing))
		var perp := Vector2(-dir.y, dir.x)

		# 应用受击挤压变形（以 sp 为中心）
		c.draw_set_transform(sp, 0.0, e.visual_scale)

		# 脚部双靴动画
		var step := sin(arena._torch_phase * 1.9 + float(e.id) * 1.7) * r * 0.26
		c.draw_circle(perp * r * 0.36 + dir * step + Vector2(0, r * 0.45), r * 0.24, Color(0.14, 0.11, 0.15))
		c.draw_circle(-perp * r * 0.36 - dir * step + Vector2(0, r * 0.45), r * 0.24, Color(0.14, 0.11, 0.15))

		# 分原型精绘装甲与武器
		match e.archetype:
			EnemyEntity.Archetype.BOSS:
				if ArtAssets.tex_rune_ring != null:
					_draw_tex_centered(c, ArtAssets.tex_rune_ring, Vector2.ZERO, r * 2.85, -arena._torch_phase * 0.15, Color(body_col.r, body_col.g, body_col.b, 0.45))
				# Boss 暗色战袍下摆
				var robe := PackedVector2Array([perp * r * 0.75, -perp * r * 0.75, -dir * r * 1.45 - perp * r * 0.48, -dir * r * 1.45 + perp * r * 0.48])
				c.draw_colored_polygon(robe, body_col.darkened(0.55))
				c.draw_circle(Vector2.ZERO, r, body_col)
				c.draw_circle(Vector2(-r * 0.22, -r * 0.24), r * 0.48, Color(1, 1, 1, 0.16))
				c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, rim_col, 3.2)
				match e.boss_variant:
					"flame_weaver":
						c.draw_circle(Vector2.ZERO, r * 0.60, Color(0.24, 0.08, 0.14))
						c.draw_arc(Vector2.ZERO, r * 0.68, 0.0, TAU, 20, Color(1.0, 0.86, 0.28), 3.4)
						for orb_i in range(3):
							var oa := arena._torch_phase * 0.9 + float(orb_i) * (TAU / 3.0)
							var op := Vector2(cos(oa), sin(oa)) * (r * 1.48)
							c.draw_circle(op, 8.5 * z, Color(1.0, 0.52, 0.12))
							c.draw_circle(op, 4.0 * z, Color(1.0, 0.96, 0.76))
					"patchwerk":
						c.draw_circle(perp * r * 0.82, r * 0.44, Color(0.38, 0.74, 0.30))
						c.draw_arc(perp * r * 0.82, r * 0.44, 0.0, TAU, 16, rim_col, 2.6)
						c.draw_circle(-perp * r * 0.82, r * 0.44, Color(0.38, 0.74, 0.30))
						c.draw_arc(-perp * r * 0.82, r * 0.44, 0.0, TAU, 16, rim_col, 2.6)
						c.draw_line(-perp * r * 0.45, perp * r * 0.45, Color(0.14, 0.22, 0.12), 3.5)
						# 双屠夫斩骨巨刃
						for sgn: float in [-1.0, 1.0]:
							var b_base := perp * r * 0.58 * sgn
							var b_tip := b_base + dir * r * 1.55
							c.draw_line(b_base, b_tip, Color(0.14, 0.12, 0.16), 11.0 * z)
							c.draw_line(b_base, b_tip, Color(0.84, 0.88, 0.82), 6.5 * z)
					_:
						# 铁棘领主重甲双肩 + 黑曜角冠 + 巨型赤钢战斧
						for sgn: float in [-1.0, 1.0]:
							var sh := perp * r * 0.82 * sgn
							c.draw_circle(sh, r * 0.44, Color(0.34, 0.16, 0.20))
							c.draw_arc(sh, r * 0.44, 0.0, TAU, 16, Color(0.95, 0.76, 0.30), 2.8)
							c.draw_line(perp * r * 0.32 * sgn, perp * r * 0.82 * sgn - dir * r * 0.62, Color(0.96, 0.88, 0.68), 4.5 * z)
						var axe_tip := dir * r * 1.68
						c.draw_line(Vector2.ZERO, axe_tip, Color(0.24, 0.18, 0.20), 6.0 * z)
						var ax_h := dir * r * 1.38
						var ax_poly := PackedVector2Array([ax_h, ax_h + dir * r * 0.36 + perp * r * 0.48, ax_h - dir * r * 0.12 + perp * r * 0.42])
						c.draw_colored_polygon(ax_poly, Color(0.88, 0.24, 0.30))
						c.draw_polyline(ax_poly, Color(1.0, 0.86, 0.56), 2.0)
			EnemyEntity.Archetype.ELITE:
				c.draw_circle(Vector2.ZERO, r, body_col)
				c.draw_circle(Vector2(-r * 0.22, -r * 0.22), r * 0.42, Color(1, 1, 1, 0.15))
				c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 22, rim_col, 3.0)
				for sgn: float in [-1.0, 1.0]:
					var sh := perp * r * 0.78 * sgn
					c.draw_circle(sh, r * 0.40, Color(0.34, 0.18, 0.16))
					c.draw_arc(sh, r * 0.40, 0.0, TAU, 14, Color(0.76, 0.60, 0.32), 2.2)
				var maul_tip := dir * r * 1.50
				c.draw_line(Vector2.ZERO, maul_tip, Color(0.45, 0.36, 0.32), 5.5 * z)
				c.draw_circle(maul_tip, 9.5 * z, Color(1.0, 0.38, 0.18) if e.is_telegraphing else Color(0.52, 0.50, 0.58))
				c.draw_arc(maul_tip, 9.5 * z, 0.0, TAU, 14, rim_col, 2.2)
			EnemyEntity.Archetype.CASTER:
				# 暗影兜帽披风 + 发光符文法杖
				var cloak := PackedVector2Array([perp * r * 0.65, -perp * r * 0.65, -dir * r * 1.35])
				c.draw_colored_polygon(cloak, Color(0.22, 0.12, 0.38))
				c.draw_circle(Vector2.ZERO, r, body_col)
				c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 20, rim_col, 2.6)
				c.draw_circle(Vector2.ZERO, r * 0.60, Color(0.20, 0.10, 0.34))
				var staff_tip := dir * r * 1.25 + perp * r * 0.25
				c.draw_line(perp * r * 0.42, staff_tip, Color(0.52, 0.34, 0.20), 3.6 * z)
				c.draw_circle(staff_tip, 6.2 * z, Color(1.0, 0.86, 0.24) if e.is_casting else Color(0.76, 0.50, 1.0))
			_:
				# 兽人小兵：重甲双肩 + 锻铁锯齿战斧
				c.draw_circle(Vector2.ZERO, r, body_col)
				c.draw_circle(Vector2(-r * 0.22, -r * 0.22), r * 0.40, Color(1, 1, 1, 0.15))
				c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 18, rim_col, 2.6)
				for sgn: float in [-1.0, 1.0]:
					c.draw_circle(perp * r * 0.68 * sgn, r * 0.32, Color(0.30, 0.38, 0.20))
					c.draw_arc(perp * r * 0.68 * sgn, r * 0.32, 0.0, TAU, 12, rim_col, 1.8)
				var wp := dir * r * 1.35 + perp * r * 0.2
				c.draw_line(perp * r * 0.3, wp, Color(0.78, 0.80, 0.84), 4.5 * z)

		# 发光双眼
		var eye_col := Color(1.0, 0.90, 0.26) if e.archetype == EnemyEntity.Archetype.BOSS else Color(1.0, 0.36, 0.24)
		c.draw_circle(dir * r * 0.42 + perp * r * 0.22, 2.5 * z, eye_col)
		c.draw_circle(dir * r * 0.42 - perp * r * 0.22, 2.5 * z, eye_col)

		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if e.stun_timer > 0.0:
			var sa := arena._torch_phase * 2.0
			c.draw_arc(sp + Vector2(0, -r - 9.0), 8.5, sa, sa + 4.4, 14, Color(1.0, 0.92, 0.25), 2.8)
		elif e.fear_timer > 0.0:
			c.draw_arc(sp + Vector2(0, -r - 9.0), 8.5, 0.0, TAU, 14, Color(0.86, 0.28, 0.98), 2.8)

static func _draw_warrior(arena: CombatArena, c: CanvasItem, z: float) -> void:
	var w := arena.warrior
	if w.state == WarriorEntity.State.DEAD:
		return
	var ground_sp := arena._world_to_screen(w.pos)
	var walk_bob := (absf(sin(w.stride_phase)) * -3.5 * z) if (w.state == WarriorEntity.State.AUTO_ADVANCE or arena.phase == CombatArena.RunPhase.TRANSITIONING) else 0.0
	var sp := arena._world_to_screen(w.pos + w.lunge_offset) + Vector2(0.0, -w.leap_height * z + walk_bob)
	var r := w.get_current_radius() * z

	# 1. 柔和地面阴影（随跳跃高度动态缩放）
	var shadow_scale := clampf(1.0 - w.leap_height / 220.0, 0.42, 1.0)
	_draw_ground_shadow(c, ground_sp + Vector2(0, 7.5 * z), r * 1.18 * shadow_scale, r * 0.78 * shadow_scale)

	# 2. 4 节点物理飘扬披风（带暗金镶边）
	var cape_col := Color(0.18, 0.46, 0.84) if w.spec_id == "prot" else (Color(0.84, 0.20, 0.14) if w.spec_id == "fury" else Color(0.72, 0.12, 0.18))
	var trim_col := Color(0.48, 0.88, 1.0) if w.spec_id == "prot" else Color(0.95, 0.76, 0.32)
	if w.cape_trail.size() >= 4:
		var left_pts: PackedVector2Array = PackedVector2Array()
		var right_pts: PackedVector2Array = PackedVector2Array()
		for i in range(4):
			var pt_s := arena._world_to_screen(w.cape_trail[i])
			var tangent := (w.cape_trail[mini(3, i + 1)] - w.cape_trail[maxi(0, i - 1)]).normalized()
			if tangent.length_squared() < 0.01:
				tangent = -Vector2(cos(w.visual_facing), sin(w.visual_facing))
			var nrm := Vector2(-tangent.y, tangent.x)
			var half_w := lerpf(r * 0.66, r * 0.92, float(i) / 3.0)
			var flutter := sin(arena._torch_phase * 2.4 + float(i) * 0.9) * (2.5 * float(i)) * z
			left_pts.append(pt_s + nrm * (half_w + flutter))
			right_pts.append(pt_s - nrm * (half_w - flutter))
		var poly := PackedVector2Array()
		for pt in left_pts:
			poly.append(pt)
		for i in range(right_pts.size() - 1, -1, -1):
			poly.append(right_pts[i])
		c.draw_colored_polygon(poly, cape_col.darkened(0.28))
		# 披风内层高亮与底边金线
		c.draw_polyline(PackedVector2Array([left_pts[0], left_pts[3], right_pts[3], right_pts[0]]), trim_col.darkened(0.15), 2.2 * z)

	var dir := Vector2(cos(w.visual_facing), sin(w.visual_facing))
	var perp := Vector2(-dir.y, dir.x)

	# 3. 实体缩放变换（挤压与拉伸）
	c.draw_set_transform(sp, 0.0, w.visual_scale)

	# 迈步战靴
	var stride := sin(w.stride_phase) * r * 0.34
	c.draw_circle(perp * r * 0.38 + dir * stride + Vector2(0, r * 0.42), r * 0.26, Color(0.16, 0.14, 0.20))
	c.draw_circle(-perp * r * 0.38 - dir * stride + Vector2(0, r * 0.42), r * 0.26, Color(0.16, 0.14, 0.20))

	# 三系战甲主色与高光
	var base_armor := Color(0.24, 0.38, 0.56) if w.spec_id == "prot" else (Color(0.38, 0.22, 0.24) if w.spec_id == "fury" else Color(0.28, 0.34, 0.46))
	var body_col := Color(1.0, 0.96, 0.90) if w.hit_flash > 0.0 else (Color(0.96, 0.72, 0.24) if w.is_avatar_active() else base_armor)
	var ink := Color(0.08, 0.06, 0.10)

	# 立体铆钉重甲双肩
	for sgn: float in [-1.0, 1.0]:
		var sh := perp * r * 0.84 * sgn
		c.draw_circle(sh, r * 0.48, cape_col.lightened(0.06))
		c.draw_circle(sh + Vector2(-r * 0.10, -r * 0.12), r * 0.22, Color(1, 1, 1, 0.20))
		c.draw_arc(sh, r * 0.48, 0.0, TAU, 16, trim_col, 2.8)
		c.draw_arc(sh, r * 0.52, 0.0, TAU, 16, ink, 1.6)

	# 胸甲主体 + 金属渐变高光 + 黑曜描边
	c.draw_circle(Vector2.ZERO, r, body_col)
	c.draw_circle(Vector2(-r * 0.22, -r * 0.24), r * 0.48, Color(1.0, 0.98, 0.94, 0.20))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 26, trim_col, 3.2)
	c.draw_arc(Vector2.ZERO, r + 1.8, 0.0, TAU, 26, ink, 2.0)

	# 三系专属战盔（金属头盔 + 炽光护目镜 + 双角/骑士羽饰）
	c.draw_circle(Vector2.ZERO, r * 0.60, body_col.darkened(0.20))
	c.draw_arc(Vector2.ZERO, r * 0.60, 0.0, TAU, 18, trim_col, 2.0)
	var visor_col := Color(1.0, 0.92, 0.42) if w.is_avatar_active() else (Color(0.55, 0.96, 1.0) if w.spec_id == "prot" else Color(1.0, 0.74, 0.26))
	c.draw_line(dir * r * 0.38 - perp * r * 0.28, dir * r * 0.38 + perp * r * 0.28, visor_col, 3.4 * z)
	if w.spec_id == "arms" or w.spec_id == "fury":
		var horn_col := Color(1.0, 0.56, 0.18) if w.spec_id == "fury" else Color(0.95, 0.88, 0.68)
		for sgn: float in [-1.0, 1.0]:
			var h0 := perp * r * 0.34 * sgn
			var h1 := perp * r * 0.86 * sgn - dir * r * 0.42
			c.draw_line(h0, h1, ink, 6.2 * z)
			c.draw_line(h0, h1, horn_col, 3.8 * z)
	else:
		# 防战顶盔蓝色骑士冠羽
		c.draw_line(-dir * r * 0.15, -dir * r * 0.88, Color(0.32, 0.78, 1.0), 5.5 * z)

	# 4. 三段式平滑挥砍传奇武器
	var blade_col := Color(0.55, 0.95, 1.0) if w.weapon_id == "thunderfury" else (Color(0.84, 0.46, 1.0) if w.weapon_id == "shadowmourne" else (Color(1.0, 0.58, 0.22) if w.weapon_id == "earthshaker" else Color(0.90, 0.94, 0.98)))
	var sword_angle := w.spin_angle if w.state == WarriorEntity.State.BLADESTORM else (w.visual_facing + w.get_weapon_swing_offset())
	var sdir := Vector2(cos(sword_angle), sin(sword_angle))
	if w.spec_id == "fury":
		var sdir2 := Vector2(cos(sword_angle + 1.25), sin(sword_angle + 1.25))
		_draw_sculpted_weapon(c, w.weapon_id, Vector2.ZERO, sdir, r * 2.10, blade_col, 6.2 * z, z)
		_draw_sculpted_weapon(c, w.weapon_id, Vector2.ZERO, sdir2, r * 2.02, blade_col, 5.8 * z, z)
	elif w.spec_id == "prot":
		_draw_sculpted_weapon(c, w.weapon_id, Vector2.ZERO, sdir, r * 1.96, blade_col, 6.0 * z, z)
		var shield_c := dir * r * 0.90 - perp * r * 0.70
		c.draw_circle(shield_c, r * 0.64, Color(0.16, 0.42, 0.78))
		c.draw_circle(shield_c, r * 0.30, Color(0.96, 0.80, 0.32))
		c.draw_arc(shield_c, r * 0.64, 0.0, TAU, 18, Color(0.96, 0.84, 0.38), 3.6)
		c.draw_arc(shield_c, r * 0.68, 0.0, TAU, 18, ink, 1.8)
	else:
		_draw_sculpted_weapon(c, w.weapon_id, Vector2.ZERO, sdir, r * 2.42, blade_col, 7.6 * z, z)

	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if w.shield_hp > 0.0:
		c.draw_arc(sp, r * 1.32, 0.0, TAU, 26, Color(0.45, 0.88, 1.0, 0.88), 3.2 * z)

static func _draw_sculpted_weapon(c: CanvasItem, weapon_id: String, origin: Vector2, sdir: Vector2, length: float, blade_col: Color, width: float, z: float) -> void:
	var sperp := Vector2(-sdir.y, sdir.x)
	var ink := Color(0.08, 0.06, 0.10)
	var base := origin + sdir * (length * 0.16)
	var tip := origin + sdir * length
	var guard := origin + sdir * (length * 0.28)

	# 武器外轮廓暗边 + 主刃 + 炽白剑脊高光
	c.draw_line(base, tip, ink, width + 3.4)
	c.draw_line(base, tip, blade_col, width)
	c.draw_line(base + sdir * 4.0, tip - sdir * 2.0, Color(1.0, 0.98, 0.94, 0.80), width * 0.32)

	# 鎏金护手
	c.draw_line(guard - sperp * 11.0 * z, guard + sperp * 11.0 * z, ink, 6.8 * z)
	c.draw_line(guard - sperp * 10.0 * z, guard + sperp * 10.0 * z, Color(0.96, 0.78, 0.30), 4.0 * z)

	if weapon_id == "thunderfury":
		var mid := origin + sdir * (length * 0.60)
		var f1 := tip + sperp * 8.0 * z
		var f2 := tip - sperp * 8.0 * z
		c.draw_line(mid, f1, ink, 5.5 * z)
		c.draw_line(mid, f2, ink, 5.5 * z)
		c.draw_line(mid, f1, Color(0.72, 0.98, 1.0), 3.2 * z)
		c.draw_line(mid, f2, Color(0.72, 0.98, 1.0), 3.2 * z)
	elif weapon_id == "shadowmourne":
		var head := origin + sdir * (length * 0.82)
		for sgn: float in [-1.0, 1.0]:
			var hp := head + sperp * 8.8 * z * sgn
			c.draw_circle(hp, 8.6 * z, ink)
			c.draw_circle(hp, 6.8 * z, Color(0.72, 0.32, 0.98))
			c.draw_circle(hp + sdir * 2.0, 3.0 * z, Color(0.95, 0.76, 1.0))
	elif weapon_id == "earthshaker":
		var head := origin + sdir * (length * 0.86)
		c.draw_line(head - sperp * 14.0 * z, head + sperp * 14.0 * z, ink, 13.0 * z)
		c.draw_line(head - sperp * 12.5 * z, head + sperp * 12.5 * z, Color(0.96, 0.48, 0.14), 9.0 * z)
		c.draw_line(head - sperp * 9.0 * z, head + sperp * 9.0 * z, Color(1.0, 0.88, 0.36), 3.2 * z)

static func _draw_leap_aim_guide(arena: CombatArena, c: CanvasItem, z: float) -> void:
	if not arena.is_aiming_leap:
		return
	var p0 := arena._world_to_screen(arena.warrior.pos)
	var p1 := arena._world_to_screen(arena.leap_aim_world_pos)
	var r := GameData.LEAP_RADIUS * z
	var col := Color(0.72, 0.74, 0.80, 0.85) if arena.leap_aim_canceled else Color(0.38, 1.0, 0.58, 0.95)
	var fill_col := Color(0.45, 0.45, 0.52, 0.18) if arena.leap_aim_canceled else Color(0.28, 0.95, 0.52, 0.18)

	var prev := p0
	for i in range(1, 15):
		var t := float(i) / 14.0
		var pt := p0.lerp(p1, t) + Vector2(0.0, -sin(t * PI) * 90.0 * z)
		c.draw_line(prev, pt, col, 3.2)
		prev = pt

	c.draw_circle(p1, r, fill_col)
	if ArtAssets.tex_rune_ring != null:
		_draw_tex_centered(c, ArtAssets.tex_rune_ring, p1, r * 2.02, arena._torch_phase * 0.45, Color(col.r, col.g, col.b, 0.75))
	c.draw_arc(p1, r, 0.0, TAU, 36, col, 3.6)
	c.draw_circle(p1, 6.0, col)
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
			var tail := -p.vel.normalized() * (r * 2.6) if p.vel.length_squared() > 1.0 else Vector2.ZERO
			c.draw_line(sp, sp + tail, Color(p.color.r, p.color.g, p.color.b, 0.55), r * 1.1)
			c.draw_circle(sp, r, p.color)
			c.draw_circle(sp, r * 0.48, Color(1.0, 0.98, 0.88))

static func _draw_enemy_overhead_bars(arena: CombatArena, c: CanvasItem, z: float) -> void:
	for e in arena._get_alive_enemies():
		var sp := arena._world_to_screen(e.pos)
		var r := e.radius * z
		var bw := (68.0 if e.archetype == EnemyEntity.Archetype.BOSS else (48.0 if e.archetype == EnemyEntity.Archetype.ELITE else 36.0))
		var bh := 6.0 if e.archetype == EnemyEntity.Archetype.BOSS else 5.0
		var bar_pos := Vector2(sp.x - bw * 0.5, sp.y - r - 15.0)

		c.draw_rect(Rect2(bar_pos - Vector2(1.5, 1.5), Vector2(bw + 3.0, bh + 3.0)), Color(0.05, 0.03, 0.06, 0.90))
		var ratio := e.hp_ratio()
		var hp_col := Color(1.0, 0.16, 0.28) if e.is_executable(arena.warrior.get_execute_threshold()) else Color(0.88, 0.24, 0.24)
		c.draw_rect(Rect2(bar_pos, Vector2(bw * ratio, bh)), hp_col)
		c.draw_rect(Rect2(bar_pos, Vector2(bw * ratio, bh * 0.40)), Color(1.0, 0.88, 0.84, 0.26))

		if e.is_casting:
			var cw := bw + 20.0
			var cpos := Vector2(sp.x - cw * 0.5, bar_pos.y - 13.0)
			var cprog := clampf(e.cast_elapsed / maxf(0.01, e.cast_duration), 0.0, 1.0)
			c.draw_rect(Rect2(cpos - Vector2(1.5, 1.5), Vector2(cw + 3.0, 10.0)), Color(0.08, 0.05, 0.03, 0.95))
			c.draw_rect(Rect2(cpos, Vector2(cw * cprog, 7.0)), Color(1.0, 0.82, 0.14))
			if arena._default_font != null:
				c.draw_string_outline(arena._default_font, Vector2(sp.x - 46.0, cpos.y - 3.0), e.cast_name, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, 3, Color(0.06, 0.03, 0.02))
				c.draw_string(arena._default_font, Vector2(sp.x - 46.0, cpos.y - 3.0), e.cast_name, HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, Color(1.0, 0.95, 0.45))

# ======================== ADDITIVE 辉光特效层 (BLEND_MODE_ADD) ========================

static func draw_vfx_additive_layer(arena: CombatArena, c: CanvasItem) -> void:
	var z := arena.get_effective_zoom()
	var glow_tex := ArtAssets.tex_glow_soft
	var slash_tex := ArtAssets.tex_slash_crescent
	var star_tex := ArtAssets.tex_hit_star
	var rune_tex := ArtAssets.tex_rune_ring

	# 1. 地牢火把暖光池 + 飘升发光火星 + 空气浮尘（营造极致暗黑冷暖氛围）
	var vp := Vector2(GameData.VIEWPORT_WIDTH, GameData.VIEWPORT_HEIGHT)
	for r_idx in range(1, 5):
		var cy := -float(r_idx - 1) * GameData.ROOM_LENGTH
		var flicker := 0.92 + 0.14 * sin(arena._torch_phase * 1.4 + float(r_idx) * 1.3)
		for side in [-1.0, 1.0]:
			for ty_off in [-180.0, 0.0, 180.0]:
				var tp := arena._world_to_screen(Vector2(side * (GameData.ARENA_HALF_WIDTH + 2.0), cy + ty_off))
				if tp.y < -150.0 or tp.y > vp.y + 150.0:
					continue
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, tp, 230.0 * z * flicker, 0.0, Color(1.0, 0.42, 0.10, 0.24))
					_draw_tex_centered(c, glow_tex, tp, 105.0 * z * flicker, 0.0, Color(1.0, 0.72, 0.24, 0.38))
					_draw_tex_centered(c, glow_tex, tp, 34.0 * z * flicker, 0.0, Color(1.0, 0.95, 0.72, 0.65))
				var ember_t := fmod(arena._torch_phase * 0.24 + absf(ty_off) * 0.01 + (0.4 if side > 0 else 0.0), 1.0)
				var ember_pos := tp + Vector2(sin(arena._torch_phase + ty_off) * 8.0, -ember_t * 44.0 * z)
				c.draw_circle(ember_pos, 2.4 * z, Color(1.0, 0.78, 0.28, (1.0 - ember_t) * 0.90))

	# 2. 战士常驻发光特效（影之哀伤灵魂、天神下凡光轮、大风车多层旋风、盾反符文穹顶）
	var w := arena.warrior
	if w.state != WarriorEntity.State.DEAD:
		var wsp := arena._world_to_screen(w.pos + w.lunge_offset) + Vector2(0.0, -w.leap_height * z)
		var wr := w.get_current_radius() * z

		if w.weapon_id == "shadowmourne" and w.shadowmourne_stacks > 0:
			for i in range(w.shadowmourne_stacks):
				var ang := arena._torch_phase * 0.85 + float(i) * (TAU / 10.0)
				var orb := wsp + Vector2(cos(ang), sin(ang)) * (wr * 1.72)
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, orb, 26.0 * z, 0.0, Color(0.76, 0.26, 1.0, 0.55))
				c.draw_circle(orb, 3.6 * z, Color(0.96, 0.78, 1.0, 0.95))

		if w.is_avatar_active():
			var pulse := 1.0 + sin(arena._torch_phase * 2.5) * 0.08
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, wr * 4.8 * pulse, 0.0, Color(1.0, 0.62, 0.14, 0.36))
			if rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, wr * 3.4 * pulse, arena._torch_phase * 0.35, Color(1.0, 0.88, 0.32, 0.62))

		if w.state == WarriorEntity.State.BLADESTORM:
			var bs_r := w.get_bladestorm_radius() * z
			var bs_col := Color(1.0, 0.54, 0.12) if w.bladestorm_overloaded else Color(1.0, 0.84, 0.44)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, bs_r * 2.4, 0.0, Color(bs_col.r, bs_col.g, bs_col.b, 0.30))
			if slash_tex != null:
				for i in range(4):
					var a0 := w.spin_angle + float(i) * (TAU / 4.0)
					_draw_tex_centered(c, slash_tex, wsp, bs_r * 2.15, a0, Color(bs_col.r, bs_col.g, bs_col.b, 0.72))
					_draw_tex_centered(c, slash_tex, wsp, bs_r * 1.55, a0 + 0.45, Color(1.0, 0.96, 0.80, 0.55))
			if w.bladestorm_overloaded and rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, bs_r * 2.08, -w.spin_angle * 0.3, Color(1.0, 0.48, 0.12, 0.52))

		if w.is_reflecting():
			var perfect := w.is_perfect_reflect()
			var s_col := Color(0.42, 0.96, 1.0, 0.88) if perfect else Color(0.32, 0.72, 1.0, 0.52)
			if glow_tex != null:
				_draw_tex_centered(c, glow_tex, wsp, wr * 4.2, 0.0, Color(s_col.r, s_col.g, s_col.b, 0.35 if perfect else 0.18))
			if rune_tex != null:
				_draw_tex_centered(c, rune_tex, wsp, wr * 3.35, arena._torch_phase * (1.2 if perfect else 0.5), s_col)
			c.draw_arc(wsp, wr * 1.52, 0.0, TAU, 28, s_col, (5.0 if perfect else 2.8) * z)

	# 3. 投射物发光光晕
	if glow_tex != null:
		for p in arena.projectiles:
			var psp := arena._world_to_screen(p.pos)
			_draw_tex_centered(c, glow_tex, psp, p.radius * 4.6 * z, 0.0, Color(p.color.r, p.color.g, p.color.b, 0.52))

	# 4. 全部前景战斗特效（刀光月牙、冲击波、处决十字、分叉闪电、打击星芒、瞬闪光爆、拉伸火花）
	for v in arena.vfx_items:
		var prog := v.progress()
		var a := 1.0 - prog
		match v.kind:
			VfxItem.Kind.SLASH_ARC:
				var sp := arena._world_to_screen(v.pos)
				var sz := v.radius * (2.15 + prog * 0.22) * z
				var sy := -1.0 if v.flip_y else 1.0
				var sweep := v.angle + (0.25 if not v.flip_y else -0.25) * prog
				if slash_tex != null:
					c.draw_set_transform(sp, sweep, Vector2(1.0, sy))
					c.draw_texture_rect(slash_tex, Rect2(-sz * 0.5, -sz * 0.5, sz, sz), false, Color(v.color.r, v.color.g, v.color.b, a * 0.92))
					var core_sz := sz * 0.92
					c.draw_texture_rect(slash_tex, Rect2(-core_sz * 0.5, -core_sz * 0.5, core_sz, core_sz), false, Color(1.0, 0.96, 0.88, a * 0.55))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			VfxItem.Kind.SHOCKWAVE:
				var sp := arena._world_to_screen(v.pos)
				var ease_p := 1.0 - pow(1.0 - prog, 2.2)
				var rr := lerpf(v.radius, v.max_radius, ease_p) * z
				c.draw_arc(sp, rr, 0.0, TAU, 36, Color(v.color.r, v.color.g, v.color.b, a * 0.92), maxf(1.8, v.line_width * a * z))
				c.draw_arc(sp, rr * 0.86, 0.0, TAU, 28, Color(1.0, 0.96, 0.88, a * 0.45), maxf(1.2, v.line_width * 0.45 * a * z))
			VfxItem.Kind.EXECUTE_SLASH:
				var p1 := arena._world_to_screen(v.pos)
				var p2 := arena._world_to_screen(v.end_pos)
				c.draw_line(p1, p2, Color(v.color.r, v.color.g, v.color.b, a * 0.65), v.line_width * 2.2 * a * z)
				c.draw_line(p1, p2, Color(v.color.r, v.color.g, v.color.b, a), v.line_width * a * z)
				c.draw_line(p1, p2, Color(1.0, 0.95, 0.92, a * 0.95), v.line_width * 0.36 * a * z)
			VfxItem.Kind.LIGHTNING_ARC:
				var p1 := arena._world_to_screen(v.pos)
				var p2 := arena._world_to_screen(v.end_pos)
				var pts := _build_jagged_bolt(p1, p2, 5, 16.0 * z, v.seed_val)
				c.draw_polyline(pts, Color(0.28, 0.84, 1.0, a * 0.55), 9.0 * a * z)
				c.draw_polyline(pts, Color(0.55, 0.96, 1.0, a * 0.95), 4.0 * a * z)
				c.draw_polyline(pts, Color(0.96, 1.0, 1.0, a), 1.8 * a * z)
				# 闪电中段分支电弧
				if pts.size() >= 4:
					var branch_end := pts[2] + (p2 - p1).rotated(0.55) * 0.28
					c.draw_line(pts[2], branch_end, Color(0.45, 0.92, 1.0, a * 0.72), 2.5 * a * z)
			VfxItem.Kind.HIT_STAR:
				var sp := arena._world_to_screen(v.pos)
				var sz := v.radius * (0.75 + prog * 0.55) * z
				if star_tex != null:
					_draw_tex_centered(c, star_tex, sp, sz, v.angle, Color(v.color.r, v.color.g, v.color.b, a * 0.95))
					_draw_tex_centered(c, star_tex, sp, sz * 0.62, v.angle + PI * 0.25, Color(1.0, 1.0, 1.0, a * 0.85))
			VfxItem.Kind.LIGHT_BURST:
				var sp := arena._world_to_screen(v.pos)
				var sz := v.radius * (1.2 + prog * 1.1) * z
				if glow_tex != null:
					_draw_tex_centered(c, glow_tex, sp, sz, 0.0, Color(v.color.r, v.color.g, v.color.b, a * 0.72))
			VfxItem.Kind.SPARK:
				var sp := arena._world_to_screen(v.pos)
				var vel_len := v.vel.length()
				var tail := -v.vel.normalized() * clampf(vel_len * 0.055, 4.0, 22.0) * z if vel_len > 10.0 else Vector2.ZERO
				c.draw_line(sp, sp + tail, Color(v.color.r, v.color.g, v.color.b, a * 0.92), maxf(1.5, v.radius * a * z))
				c.draw_circle(sp, maxf(1.2, v.radius * 0.65 * a * z), Color(1.0, 0.98, 0.90, a))

static func draw_world_text_layer(arena: CombatArena, c: CanvasItem) -> void:
	if arena._default_font == null:
		return
	for t in arena.floating_texts:
		var sp := arena._world_to_screen(t.pos)
		var col := t.color
		col.a = t.get_alpha()
		var sz := int(round(float(t.font_size) * t.get_scale()))
		var out_col := t.outline_color
		out_col.a = col.a * 0.95
		c.draw_string_outline(arena._default_font, sp + Vector2(-110.0, 0.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 220.0, sz, t.outline_size, out_col)
		c.draw_string(arena._default_font, sp + Vector2(-110.0, 0.0), t.text, HORIZONTAL_ALIGNMENT_CENTER, 220.0, sz, col)

static func _draw_tex_centered(c: CanvasItem, tex: Texture2D, pos: Vector2, size: float, rot: float, mod: Color) -> void:
	c.draw_set_transform(pos, rot, Vector2.ONE)
	c.draw_texture_rect(tex, Rect2(-size * 0.5, -size * 0.5, size, size), false, mod)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func _draw_ground_shadow(c: CanvasItem, pos: Vector2, rx: float, ry: float) -> void:
	c.draw_set_transform(pos, 0.0, Vector2(1.0, ry / maxf(0.1, rx)))
	c.draw_circle(Vector2.ZERO, rx, Color(0.02, 0.01, 0.04, 0.54))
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
