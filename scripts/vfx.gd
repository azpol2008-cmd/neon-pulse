class_name VfxLayer
extends Node2D

# High-performance batched VFX renderer: particles, shockwave rings, lightning chains, prism beams, dash ghosts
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

func spawn_burst(pos: Vector2, color: Color, count: int = 10, speed_min: float = 65.0, speed_max: float = 220.0, size: float = 3.5) -> void:
	if particles.size() > 320:
		return
	for i in range(count):
		var a := randf() * TAU
		var spd := randf_range(speed_min, speed_max)
		var life := randf_range(0.24, 0.52)
		particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(a) * spd,
			"color": color,
			"size": randf_range(size * 0.6, size * 1.35),
			"life": life,
			"max_life": life
		})

func spawn_ring(pos: Vector2, max_radius: float, color: Color, width: float = 5.0, duration: float = 0.34) -> void:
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
	chains.append({
		"points": points,
		"color": color,
		"life": 0.22,
		"max_life": 0.22
	})

func spawn_beam(start: Vector2, end: Vector2, width: float, color: Color, duration: float = 0.24) -> void:
	beams.append({
		"start": start,
		"end": end,
		"width": width,
		"color": color,
		"life": duration,
		"max_life": duration
	})

func spawn_ghost(pos: Vector2, angle: float, color: Color) -> void:
	ghosts.append({
		"pos": pos,
		"angle": angle,
		"color": color,
		"life": 0.22,
		"max_life": 0.22
	})

func tick(delta: float) -> void:
	var i := particles.size() - 1
	while i >= 0:
		var p: Dictionary = particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)
		else:
			p["pos"] = Vector2(p["pos"]) + Vector2(p["vel"]) * delta
			p["vel"] = Vector2(p["vel"]) * pow(0.08, delta)
		i -= 1

	i = rings.size() - 1
	while i >= 0:
		var r: Dictionary = rings[i]
		r["life"] = float(r["life"]) - delta
		if float(r["life"]) <= 0.0:
			rings.remove_at(i)
		else:
			var t := 1.0 - float(r["life"]) / float(r["max_life"])
			var eased := 1.0 - pow(1.0 - t, 3.0)
			r["radius"] = lerpf(8.0, float(r["max_radius"]), eased)
		i -= 1

	i = chains.size() - 1
	while i >= 0:
		chains[i]["life"] = float(chains[i]["life"]) - delta
		if float(chains[i]["life"]) <= 0.0:
			chains.remove_at(i)
		i -= 1

	i = beams.size() - 1
	while i >= 0:
		beams[i]["life"] = float(beams[i]["life"]) - delta
		if float(beams[i]["life"]) <= 0.0:
			beams.remove_at(i)
		i -= 1

	i = ghosts.size() - 1
	while i >= 0:
		ghosts[i]["life"] = float(ghosts[i]["life"]) - delta
		if float(ghosts[i]["life"]) <= 0.0:
			ghosts.remove_at(i)
		i -= 1

	queue_redraw()

func _draw() -> void:
	for g in ghosts:
		var a := float(g["life"]) / float(g["max_life"])
		var c: Color = g["color"]
		draw_set_transform(g["pos"], float(g["angle"]), Vector2.ONE)
		var hull := PackedVector2Array([Vector2(19, 0), Vector2(-11, -13), Vector2(-6, 0), Vector2(-11, 13)])
		draw_colored_polygon(hull, Color(c.r, c.g, c.b, a * 0.42))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	for r in rings:
		var a := float(r["life"]) / float(r["max_life"])
		var c: Color = r["color"]
		draw_arc(r["pos"], float(r["radius"]), 0.0, TAU, 56, Color(c.r, c.g, c.b, a * 0.85), maxf(1.5, float(r["width"]) * a), true)
		draw_arc(r["pos"], float(r["radius"]) * 0.94, 0.0, TAU, 56, Color(1.0, 1.0, 1.0, a * 0.35), maxf(1.0, float(r["width"]) * 0.35 * a), true)

	for b in beams:
		var a := float(b["life"]) / float(b["max_life"])
		var c: Color = b["color"]
		var w := float(b["width"]) * a
		draw_line(b["start"], b["end"], Color(c.r, c.g, c.b, a * 0.32), w * 2.2, true)
		draw_line(b["start"], b["end"], Color(c.r, c.g, c.b, a * 0.9), w, true)
		draw_line(b["start"], b["end"], Color(1.0, 1.0, 1.0, a * 0.95), w * 0.4, true)

	for ch in chains:
		var a := float(ch["life"]) / float(ch["max_life"])
		var c: Color = ch["color"]
		var pts: PackedVector2Array = ch["points"]
		if pts.size() >= 2:
			draw_polyline(pts, Color(c.r, c.g, c.b, a * 0.45), 9.0 * a, true)
			draw_polyline(pts, Color(1.0, 1.0, 1.0, a * 0.95), 2.5 * a, true)

	for p in particles:
		var a := float(p["life"]) / float(p["max_life"])
		var c: Color = p["color"]
		var s := float(p["size"]) * (0.4 + 0.6 * a)
		draw_circle(p["pos"], s * 1.45, Color(c.r, c.g, c.b, a * 0.25))
		draw_circle(p["pos"], s, Color(c.r, c.g, c.b, a))
