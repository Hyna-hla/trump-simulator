class_name CityMinimap
extends Control

var world: WorldDirector = null


func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


func _world_to_map(wx: float, wz: float) -> Vector2:
	var half: Vector2 = size * 0.5
	var scale_f: float = (minf(size.x, size.y) * 0.46) / 112.0
	return half + Vector2(wx * scale_f, wz * scale_f)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.07, 0.14, 0.88), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.65, 0.95, 0.85), false, 2.0)

	if world == null:
		return

	var scale_f: float = (minf(size.x, size.y) * 0.46) / 112.0

	# Draw City Blocks (including shortcut alleys & parks!)
	for blk: Dictionary in world.minimap_blocks:
		var bpos: Vector2 = blk["pos"] as Vector2
		var bsz: Vector2 = (blk["size"] as Vector2) * scale_f
		var center_m: Vector2 = _world_to_map(bpos.x, bpos.y)
		var kind: String = str(blk["kind"])
		if kind == "park" or kind == "plaza":
			draw_rect(Rect2(center_m - bsz * 0.5, bsz), Color(0.14, 0.44, 0.22, 0.85), true)
		elif kind == "alley":
			var ew: bool = bool(blk.get("ew", false))
			if not ew:
				var w_sub: Vector2 = Vector2(bsz.x * 0.34, bsz.y * 0.9)
				draw_rect(Rect2(center_m + Vector2(-bsz.x * 0.48, -bsz.y * 0.45), w_sub), Color(0.45, 0.32, 0.28, 0.92), true)
				draw_rect(Rect2(center_m + Vector2(bsz.x * 0.14, -bsz.y * 0.45), w_sub), Color(0.52, 0.44, 0.34, 0.92), true)
			else:
				var h_sub: Vector2 = Vector2(bsz.x * 0.9, bsz.y * 0.34)
				draw_rect(Rect2(center_m + Vector2(-bsz.x * 0.45, -bsz.y * 0.48), h_sub), Color(0.45, 0.32, 0.28, 0.92), true)
				draw_rect(Rect2(center_m + Vector2(-bsz.x * 0.45, bsz.y * 0.14), h_sub), Color(0.52, 0.44, 0.34, 0.92), true)
		elif kind == "tower":
			draw_rect(Rect2(center_m - bsz * 0.5, bsz), Color(0.22, 0.42, 0.68, 0.94), true)
		else:
			draw_rect(Rect2(center_m - bsz * 0.5, bsz), Color(0.48, 0.47, 0.44, 0.92), true)

	# Draw Rooftop Snipers, Mechs & UFOs (Red/Purple dots)
	for e: Dictionary in world.enemies:
		var en: Node3D = e["node"] as Node3D
		if is_instance_valid(en):
			var em: Vector2 = _world_to_map(en.global_position.x, en.global_position.z)
			var ekind: String = str(e["kind"])
			var ecol: Color = Color(1.0, 0.22, 0.20) if ekind == "sniper" else (Color(0.85, 0.35, 1.0) if ekind == "ufo" else Color(1.0, 0.55, 0.15))
			draw_circle(em, 2.8 if ekind == "sniper" else 3.8, ecol)

	# Draw Stretch Lincoln Limo if alive
	if world.limo_alive:
		var lm: Vector2 = _world_to_map(world.limo_pos.x, world.limo_pos.z)
		draw_rect(Rect2(lm - Vector2(4.5, 3.0), Vector2(9.0, 6.0)), Color(1.0, 0.18, 0.18) if world.limo_bomb_armed else Color(0.85, 0.92, 1.0), true)

	# Draw Target Golden Podium Microphone (pulsing Gold Circle!)
	var pm: Vector2 = _world_to_map(world.podium_pos.x, world.podium_pos.z)
	var pulse_r: float = 5.5 + sin(float(Time.get_ticks_msec()) * 0.008) * 1.6
	draw_circle(pm, pulse_r + 2.5, Color(1.0, 0.85, 0.15, 0.35))
	draw_circle(pm, 5.2, Color(1.0, 0.88, 0.18))

	# Guide line from Player to Microphone
	var fp: Vector3 = world.get_focus_world_pos()
	var pl_m: Vector2 = _world_to_map(fp.x, fp.z)
	draw_line(pl_m, pm, Color(1.0, 0.88, 0.24, 0.40), 1.5)

	# Draw Player (Bright Cyan-White Dot!)
	draw_circle(pl_m, 5.5, Color(0.10, 0.95, 1.0))
	draw_circle(pl_m, 3.2, Color(1.0, 1.0, 1.0))
