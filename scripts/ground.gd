extends Node2D
## 静态场景：卡通森林空地、水池、石板、边缘树丛与装饰

var g

const INK := Color(0.13, 0.11, 0.19)
const GRASS := Color(0.45, 0.76, 0.42)
const GRASS_LIGHT := Color(0.55, 0.83, 0.48)
const GRASS_DARK := Color(0.37, 0.67, 0.39)
const WATER_OUT := Color(0.16, 0.3, 0.42)
const WATER_MID := Color(0.2, 0.62, 0.85)
const WATER_IN := Color(0.3, 0.74, 0.94)
const STONE := Color(0.78, 0.75, 0.66)
const STONE_DARK := Color(0.62, 0.59, 0.52)


func _ready() -> void:
	queue_redraw()


func _sb(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	return s


func _ellipse(center: Vector2, rx: float, ry: float, color: Color, points: int = 26) -> void:
	var pts := PackedVector2Array()
	for i in range(points):
		var a: float = TAU * float(i) / float(points)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _draw() -> void:
	var arena: Rect2 = g.ARENA
	# ---------- deep forest backdrop ----------
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.09, 0.19, 0.17))
	# ---------- grass field ----------
	draw_style_box(_sb(GRASS, 46, INK, 7), arena)
	# soft patches
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261228
	for i in range(26):
		var p := Vector2(rng.randf_range(arena.position.x + 40, arena.end.x - 40), rng.randf_range(arena.position.y + 40, arena.end.y - 40))
		var r := rng.randf_range(40, 110)
		if arena.grow(-20).has_point(p):
			_ellipse(p, r * 1.4, r * 0.72, GRASS_LIGHT if i % 2 == 0 else GRASS_DARK)
	# lighter arena center disc (battle ground feel)
	_ellipse(Vector2(640, 384), 400, 230, Color(0.62, 0.87, 0.5, 0.4))
	_ellipse(Vector2(640, 384), 250, 140, Color(0.7, 0.9, 0.52, 0.3))
	# ---------- stone altar tiles ----------
	for i in range(7):
		var a: float = TAU * float(i) / 7.0 + 0.3
		var sp := Vector2(640 + cos(a) * 185, 384 + sin(a) * 92)
		_draw_stone(sp, 20.0 + (i % 2) * 4.0, i)
	_draw_stone(Vector2(640, 384), 26.0, 9)
	# ---------- grass tufts & flowers ----------
	for i in range(130):
		var p := Vector2(rng.randf_range(arena.position.x + 34, arena.end.x - 34), rng.randf_range(arena.position.y + 34, arena.end.y - 34))
		if not arena.grow(-26).has_point(p) or g.WATER.grow(16).has_point(p):
			continue
		if p.distance_to(Vector2(640, 384)) < 95:
			continue
		_draw_tuft(p, rng)
		if i % 9 == 0:
			_draw_flower(p + Vector2(8, -4), rng)
	# ---------- pond ----------
	_draw_pond()
	# ---------- decorative rocks & bushes inside corners ----------
	_draw_rock(Vector2(96, 128), 22.0)
	_draw_rock(Vector2(1196, 140), 18.0)
	_draw_rock(Vector2(118, 640), 18.0)
	_draw_bush(Vector2(1156, 610), 1.0)
	_draw_bush(Vector2(268, 108), 0.85)
	_draw_bush(Vector2(985, 118), 0.8)
	# ---------- forest border canopy ----------
	_draw_border_canopy(arena, rng)
	# inner frame line
	draw_style_box(_sb(Color(0, 0, 0, 0), 46, Color(0.88, 1.0, 0.75, 0.25), 3), arena.grow(-2))


func _draw_stone(p: Vector2, r: float, idx: int) -> void:
	_ellipse(p + Vector2(0, 4), r * 1.1, r * 0.76, Color(0, 0, 0, 0.16))
	for k in range(3):
		pass
	_ellipse(p, r, r * 0.68, INK)
	_ellipse(p, r - 3.0, r * 0.68 - 3.0, STONE if idx % 2 == 0 else STONE_DARK)
	_ellipse(p + Vector2(-r * 0.25, -r * 0.18), r * 0.42, r * 0.22, Color(1, 1, 1, 0.22))


func _draw_tuft(p: Vector2, rng: RandomNumberGenerator) -> void:
	var c := Color(0.3, 0.6, 0.35)
	if rng.randf() < 0.35:
		c = Color(0.36, 0.68, 0.4)
	var s := rng.randf_range(5.0, 9.0)
	draw_line(p, p + Vector2(-s * 0.6, -s), c, 2.4)
	draw_line(p, p + Vector2(0, -s * 1.25), c, 2.4)
	draw_line(p, p + Vector2(s * 0.65, -s * 0.9), c, 2.4)


func _draw_flower(p: Vector2, rng: RandomNumberGenerator) -> void:
	var cols := [Color(1.0, 0.96, 0.82), Color(1.0, 0.78, 0.42), Color(1.0, 0.68, 0.76), Color(0.82, 0.88, 1.0)]
	var c: Color = cols[rng.randi() % cols.size()]
	for i in range(5):
		var a: float = TAU * float(i) / 5.0
		draw_circle(p + Vector2(cos(a), sin(a)) * 3.2, 2.4, c)
	draw_circle(p, 1.8, Color(1.0, 0.82, 0.3))


func _draw_pond() -> void:
	var w: Rect2 = g.WATER
	var outer := w.grow(12)
	draw_style_box(_sb(Color(0, 0, 0, 0.18), 52), Rect2(outer.position + Vector2(0, 5), outer.size))
	draw_style_box(_sb(WATER_OUT, 52), outer)
	draw_style_box(_sb(WATER_MID, 46), w)
	draw_style_box(_sb(WATER_IN, 40), w.grow(-14))
	# shoreline highlight
	draw_arc(w.position + Vector2(36, 30), 14, 0.2, 2.2, 12, Color(1, 1, 1, 0.35), 3.0)
	# lily pads
	_draw_lily(w.position + Vector2(52, 34), 17.0, 0.4)
	_draw_lily(w.position + Vector2(190, 74), 14.0, 2.0)
	_draw_lily(w.position + Vector2(212, 26), 10.0, 4.0)
	# shore stones
	_draw_pebble(w.position + Vector2(-4, 58), 11.0)
	_draw_pebble(w.position + Vector2(w.size.x + 2, 40), 12.0)
	_draw_pebble(w.position + Vector2(120, -4), 9.0)
	_draw_pebble(w.position + Vector2(80, w.size.y + 4), 10.0)
	# reeds
	for i in range(3):
		var rx := w.end.x - 20.0 + i * 7.0
		draw_line(Vector2(rx, w.position.y + 8), Vector2(rx + 2, w.position.y - 26), Color(0.28, 0.5, 0.3), 3.0)
		draw_circle(Vector2(rx + 2, w.position.y - 28), 5.0, Color(0.55, 0.36, 0.24))


func _draw_lily(p: Vector2, r: float, rot: float) -> void:
	var pts := PackedVector2Array()
	for i in range(22):
		var a: float = TAU * float(i) / 22.0
		if absf(a - rot) < 0.3:
			r *= 0.98
			continue
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * 0.82))
	draw_colored_polygon(pts, Color(0.3, 0.68, 0.44))
	draw_circle(p + Vector2(-r * 0.2, -r * 0.15), r * 0.22, Color(0.48, 0.82, 0.55))


func _draw_pebble(p: Vector2, r: float) -> void:
	_ellipse(p, r, r * 0.7, INK)
	_ellipse(p, r - 2.5, r * 0.7 - 2.5, STONE)
	_ellipse(p + Vector2(-r * 0.2, -r * 0.15), r * 0.4, r * 0.2, Color(1, 1, 1, 0.25))


func _draw_rock(p: Vector2, r: float) -> void:
	_ellipse(p + Vector2(0, r * 0.52), r * 1.05, r * 0.4, Color(0, 0, 0, 0.2))
	var pts := PackedVector2Array()
	for i in range(9):
		var a: float = TAU * float(i) / 9.0 + 0.3
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * 0.86))
	var outline := PackedVector2Array()
	for pt in pts:
		outline.append(p + (pt - p) * 1.12)
	draw_colored_polygon(outline, INK)
	draw_colored_polygon(pts, Color(0.58, 0.6, 0.64))
	draw_colored_polygon(PackedVector2Array([pts[1], pts[2], pts[3], p + Vector2(-r * 0.1, -r * 0.2)]), Color(0.72, 0.75, 0.78))


func _draw_bush(p: Vector2, s: float) -> void:
	_ellipse(p + Vector2(0, 14 * s), 34 * s, 12 * s, Color(0, 0, 0, 0.2))
	draw_circle(p + Vector2(-18 * s, 2 * s), 20 * s, INK)
	draw_circle(p + Vector2(18 * s, 4 * s), 20 * s, INK)
	draw_circle(p + Vector2(0, -10 * s), 24 * s, INK)
	draw_circle(p + Vector2(-18 * s, 2 * s), 17 * s, Color(0.3, 0.6, 0.38))
	draw_circle(p + Vector2(18 * s, 4 * s), 17 * s, Color(0.3, 0.6, 0.38))
	draw_circle(p + Vector2(0, -10 * s), 21 * s, Color(0.37, 0.7, 0.42))
	draw_circle(p + Vector2(-8 * s, -18 * s), 8 * s, Color(0.55, 0.85, 0.5, 0.75))
	draw_circle(p + Vector2(22 * s, 12 * s), 3.5 * s, Color(1.0, 0.65, 0.72))
	draw_circle(p + Vector2(-24 * s, 10 * s), 3.5 * s, Color(1.0, 0.85, 0.45))


func _draw_border_canopy(arena: Rect2, rng: RandomNumberGenerator) -> void:
	# four rows of cartoon tree canopy circles just outside the arena
	var step := 58.0
	var cols := [Color(0.2, 0.45, 0.34), Color(0.24, 0.52, 0.37), Color(0.28, 0.58, 0.4)]
	# top
	var x := -20.0
	while x < 1300.0:
		var r := rng.randf_range(30.0, 40.0)
		_canopy(Vector2(x, arena.position.y - 12.0 + rng.randf_range(-6, 6)), r, cols[rng.randi() % 3])
		x += step * rng.randf_range(0.78, 1.0)
	# bottom
	x = -20.0
	while x < 1300.0:
		var r2 := rng.randf_range(30.0, 40.0)
		_canopy(Vector2(x, arena.end.y + 12.0 + rng.randf_range(-6, 6)), r2, cols[rng.randi() % 3])
		x += step * rng.randf_range(0.78, 1.0)
	# left
	var y := 60.0
	while y < 700.0:
		var r3 := rng.randf_range(30.0, 38.0)
		_canopy(Vector2(arena.position.x - 14.0, y), r3, cols[rng.randi() % 3])
		y += step * rng.randf_range(0.8, 1.0)
	# right
	y = 60.0
	while y < 700.0:
		var r4 := rng.randf_range(30.0, 38.0)
		_canopy(Vector2(arena.end.x + 14.0, y), r4, cols[rng.randi() % 3])
		y += step * rng.randf_range(0.8, 1.0)


func _canopy(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p + Vector2(0, 4), r + 4.0, INK)
	draw_circle(p, r, c)
	draw_circle(p + Vector2(-r * 0.28, -r * 0.3), r * 0.42, Color(c.r + 0.12, c.g + 0.14, c.b + 0.1, 0.95))
	draw_circle(p + Vector2(r * 0.3, r * 0.12), r * 0.22, Color(0, 0, 0, 0.1))
