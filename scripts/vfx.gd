class_name VfxLayer
extends Node2D

var particles: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var chains: Array[Dictionary] = []
var beams: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []

func clear() -> void:
	particles.clear()
	rings.clear()
	chains.clear()
	beams.clear()
	ghosts.clear()
	queue_redraw()

func spawn_burst(pos: Vector2, color: Color, count: int = 10, speed_min: float = 65.0, speed_max: float = 220.0, p_size: float = 3.5) -> void:
	if particles.size() > 220:
		return
	for i in range(count):
		var a := randf() * TAU
		var spd := randf_range(speed_min, speed_max)
		var life := randf_range(0.22, 0.48)
		particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(a) * spd,
			"color": color,
			"size": randf_range(p_size * 0.6, p_size * 1.3),
			"life": life,
			"max_life": life
		})

func spawn_ring(pos: Vector2, max_radius: float, color: Color, width: float = 5.0, duration: float = 0.34) -> void:
	if rings.size() > 32:
		return
	rings.append({
		"pos": pos,
		"radius": 8.0,
		"max_radius": max_radius,
		"color": color,
		"width": width,
		"life": duration,
		"max_life": duration
	})

func spawn_lightning(points: PackedVector2Array, color: Color) -> void:
	# Filter out duplicate consecutive points so draw_polyline never sees zero-length segments
	var clean := PackedVector2Array()
	for pt in points:
		if clean.is_empty() or clean[clean.size() - 1].distance_squared_to(pt) > 2.0:
			clean.append(pt)
	if clean.size() < 2:
		return
	chains.append({
		"points": clean,
		"color": color,
		"life": 0.22,
		"max_life": 0.22
	})

func spawn_beam(start: Vector2, end: Vector2, width: float, color: Color, duration: float = 0.24) -> void:
	if start.distance_squared_to(end) < 2.0:
		return
	beams.append({
		"start": start,
		"end": end,
		"width": width,
		"color": color,
		"life": duration,
		"max_life": duration
	})

func spawn_ghost(pos: Vector2, angle: float, color: Color) -> void:
	if ghosts.size() > 20:
		return
	ghosts.append({
		"pos": pos,
		"angle": angle,
		"color": color,
		"life": 0.20,
		"max_life": 0.20
	})

func tick(delta: float) -> void:
	var i := particles.size() - 1
	while i >= 0:
		var p: Dictionary = particles[i]
		var lf := float(p["life"]) - delta
		p["life"] = lf
		if lf <= 0.0:
			particles.remove_at(i)
		else:
			var cur_pos: Vector2 = p["pos"]
			var cur_vel: Vector2 = p["vel"]
			p["pos"] = cur_pos + cur_vel * delta
			p["vel"] = cur_vel * pow(0.08, delta)
		i -= 1

	i = rings.size() - 1
	while i >= 0:
		var r: Dictionary = rings[i]
		var lf := float(r["life"]) - delta
		r["life"] = lf
		if lf <= 0.0:
			rings.remove_at(i)
		else:
			var t := 1.0 - lf / float(r["max_life"])
			var eased := 1.0 - pow(1.0 - t, 3.0)
			r["radius"] = lerpf(8.0, float(r["max_radius"]), eased)
		i -= 1

	i = chains.size() - 1
	while i >= 0:
		var lf := float(chains[i]["life"]) - delta
		chains[i]["life"] = lf
		if lf <= 0.0:
			chains.remove_at(i)
		i -= 1

	i = beams.size() - 1
	while i >= 0:
		var lf := float(beams[i]["life"]) - delta
		beams[i]["life"] = lf
		if lf <= 0.0:
			beams.remove_at(i)
		i -= 1

	i = ghosts.size() - 1
	while i >= 0:
		var lf := float(ghosts[i]["life"]) - delta
		ghosts[i]["life"] = lf
		if lf <= 0.0:
			ghosts.remove_at(i)
		i -= 1

	queue_redraw()

func _draw() -> void:
	for g in ghosts:
		var a := clampf(float(g["life"]) / float(g["max_life"]), 0.0, 1.0)
		var c: Color = g["color"]
		draw_set_transform(g["pos"], float(g["angle"]), Vector2.ONE)
		var hull := PackedVector2Array([Vector2(19, 0), Vector2(-11, -13), Vector2(-6, 0), Vector2(-11, 13)])
		draw_colored_polygon(hull, Color(c.r, c.g, c.b, a * 0.42))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for r in rings:
		var a := clampf(float(r["life"]) / float(r["max_life"]), 0.0, 1.0)
		var rad := maxf(2.0, float(r["radius"]))
		var c: Color = r["color"]
		var w := maxf(1.5, float(r["width"]) * a)
		draw_arc(r["pos"], rad, 0.0, TAU, 48, Color(c.r, c.g, c.b, a * 0.85), w)
		draw_arc(r["pos"], maxf(1.5, rad * 0.94), 0.0, TAU, 48, Color(1.0, 1.0, 1.0, a * 0.35), maxf(1.2, w * 0.35))

	for b in beams:
		var a := clampf(float(b["life"]) / float(b["max_life"]), 0.0, 1.0)
		var c: Color = b["color"]
		var w := maxf(2.0, float(b["width"]) * a)
		draw_line(b["start"], b["end"], Color(c.r, c.g, c.b, a * 0.32), w * 2.1)
		draw_line(b["start"], b["end"], Color(c.r, c.g, c.b, a * 0.9), w)
		draw_line(b["start"], b["end"], Color(1.0, 1.0, 1.0, a * 0.95), maxf(1.5, w * 0.4))

	for ch in chains:
		var a := clampf(float(ch["life"]) / float(ch["max_life"]), 0.0, 1.0)
		var c: Color = ch["color"]
		var pts: PackedVector2Array = ch["points"]
		if pts.size() >= 2:
			draw_polyline(pts, Color(c.r, c.g, c.b, a * 0.48), maxf(2.0, 8.5 * a))
			draw_polyline(pts, Color(1.0, 1.0, 1.0, a * 0.95), maxf(1.5, 2.4 * a))

	for p in particles:
		var a := clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var c: Color = p["color"]
		var s := maxf(0.8, float(p["size"]) * (0.4 + 0.6 * a))
		draw_circle(p["pos"], s * 1.45, Color(c.r, c.g, c.b, a * 0.25))
		draw_circle(p["pos"], s, Color(c.r, c.g, c.b, a))
