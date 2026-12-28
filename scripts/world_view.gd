extends Node2D
## 动态实体绘制：角色 / 敌人 / Boss / 子弹 / 粒子 / 场景物件（全部程序化卡通绘制）

var g
var font: FontFile
const INK := Color(0.13, 0.11, 0.19)
const SHADOW := Color(0.05, 0.08, 0.1, 0.28)


func _ready() -> void:
	font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")


func _process(_delta: float) -> void:
	queue_redraw()


func _ellipse(center: Vector2, rx: float, ry: float, color: Color, points: int = 22) -> void:
	var pts := PackedVector2Array()
	for i in range(points):
		var a: float = TAU * float(i) / float(points)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _outlined_circle(p: Vector2, r: float, fill: Color, ow: float = 3.5) -> void:
	draw_circle(p, r + ow, INK, true, -1.0, true)
	draw_circle(p, r, fill, true, -1.0, true)


func _draw() -> void:
	if g == null:
		return
	_draw_water_fx()
	_draw_telegraphs()
	_draw_props()
	_draw_pickups()
	_draw_rings()
	_draw_bullets()
	_draw_bolts()
	if g.boss != null:
		_draw_boss(g.boss)
	for e in g.enemies:
		_draw_enemy(e)
	if g.state != g.State.TITLE:
		_draw_pet()
		_draw_player()
	_draw_particles()
	_draw_texts()


func _draw_water_fx() -> void:
	var w: Rect2 = g.WATER.grow(-10)
	for i in range(3):
		var pts := PackedVector2Array()
		var y: float = w.position.y + 18.0 + i * 26.0
		for k in range(9):
			var xx: float = w.position.x + 8.0 + float(k) * (w.size.x - 16.0) / 8.0
			pts.append(Vector2(xx, y + sin(g.elapsed * 1.8 + float(k) * 0.9 + float(i)) * 3.5))
		draw_polyline(pts, Color(0.82, 0.96, 1.0, 0.38), 2.5, true)
	# sparkles
	for i in range(4):
		var sx: float = w.position.x + 20.0 + fmod(g.elapsed * 16.0 + float(i) * 57.0, w.size.x - 30.0)
		var sy: float = w.position.y + 14.0 + fmod(float(i) * 21.0 + 8.0, w.size.y - 24.0)
		var a: float = 0.4 + 0.4 * sin(g.elapsed * 4.0 + float(i))
		draw_circle(Vector2(sx, sy), 2.5, Color(1, 1, 1, a))


func _draw_telegraphs() -> void:
	for t in g.telegraphs:
		var prog: float = clampf(t.t / t.max_t, 0.0, 1.0)
		var pos: Vector2 = t.pos
		if t.kind == "spawn":
			draw_circle(pos, t.r, Color(0.55, 0.32, 0.75, 0.25 + prog * 0.3), true, -1.0, true)
			draw_arc(pos, t.r * (0.4 + 0.6 * prog), 0.0, TAU, 32, Color(0.85, 0.66, 1.0, 0.85), 4.0, true)
			draw_arc(pos, t.r, 0.0, TAU, 32, Color(0.7, 0.5, 0.95, 0.45), 2.5, true)
		else:
			draw_circle(pos, t.r, Color(1.0, 0.32, 0.12, 0.16 + prog * 0.22), true, -1.0, true)
			draw_arc(pos, t.r, 0.0, TAU, 40, Color(1.0, 0.45, 0.2, 0.9), 4.0, true)
			draw_circle(pos, t.r * (1.0 - prog), Color(1.0, 0.55, 0.2, 0.35), true, -1.0, true)


func _draw_props() -> void:
	for cr in g.crates:
		if not cr.alive:
			continue
		var p: Vector2 = cr.pos
		_ellipse(p + Vector2(0, 16), 22, 8, SHADOW)
		var col := Color(0.83, 0.62, 0.36)
		if cr.flash > 0.0:
			col = col.lightened(0.5)
		# box
		draw_rect(Rect2(p.x - 20, p.y - 20, 40, 40), INK)
		draw_rect(Rect2(p.x - 16, p.y - 16, 32, 32), col)
		draw_rect(Rect2(p.x - 16, p.y - 16, 32, 10), col.lightened(0.18))
		draw_line(p + Vector2(-16, -16), p + Vector2(16, 16), Color(0.55, 0.36, 0.18), 4.0)
		draw_line(p + Vector2(16, -16), p + Vector2(-16, 16), Color(0.55, 0.36, 0.18), 4.0)
		draw_rect(Rect2(p.x - 16, p.y - 16, 32, 32), INK, false, 3.0)
	for br in g.barrels:
		if not br.alive:
			continue
		var p2: Vector2 = br.pos
		_ellipse(p2 + Vector2(0, 17), 20, 8, SHADOW)
		var body := Color(0.82, 0.36, 0.18)
		if br.flash > 0.0:
			body = body.lightened(0.5)
		draw_circle(p2, 20.5, INK, true, -1.0, true)
		draw_circle(p2, 17.0, body, true, -1.0, true)
		draw_rect(Rect2(p2.x - 17, p2.y - 5, 34, 9), Color(0.94, 0.76, 0.36))
		draw_line(Vector2(p2.x - 17, p2.y - 5), Vector2(p2.x + 17, p2.y - 5), INK, 2.0)
		draw_line(Vector2(p2.x - 17, p2.y + 4), Vector2(p2.x + 17, p2.y + 4), INK, 2.0)
		draw_circle(p2 + Vector2(-6, -8), 5.0, Color(1, 1, 1, 0.25))
		# fuse
		draw_line(p2 + Vector2(6, -16), p2 + Vector2(12, -24), INK, 3.0)
		draw_circle(p2 + Vector2(12, -25), 3.5, Color(1.0, 0.85, 0.4))


func _draw_pickups() -> void:
	for p in g.pickups:
		var pos: Vector2 = p.pos + Vector2(0, sin(p.anim * 4.0) * 4.0)
		var pulse: float = 0.22 + 0.1 * sin(p.anim * 6.0)
		draw_circle(pos, 22.0, Color(0.45, 1.0, 0.6, pulse), true, -1.0, true)
		_ellipse(p.pos + Vector2(0, 14), 12, 5, SHADOW)
		draw_circle(pos + Vector2(-6.5, -3.5), 11.5, INK, true, -1.0, true)
		draw_circle(pos + Vector2(6.5, -3.5), 11.5, INK, true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-17.0, 0.5), pos + Vector2(17.0, 0.5), pos + Vector2(0, 19.5)]), INK)
		draw_circle(pos + Vector2(-6.5, -3.5), 8.0, Color(1.0, 0.35, 0.42), true, -1.0, true)
		draw_circle(pos + Vector2(6.5, -3.5), 8.0, Color(1.0, 0.35, 0.42), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([pos + Vector2(-14.2, 0.5), pos + Vector2(14.2, 0.5), pos + Vector2(0, 16.6)]), Color(1.0, 0.35, 0.42))
		draw_circle(pos + Vector2(-8.0, -5.5), 2.6, Color(1, 1, 1, 0.75))


func _draw_rings() -> void:
	for r in g.rings:
		var prog: float = 1.0 - clampf(r.life / r.max_life, 0.0, 1.0)
		var rad: float = lerpf(r.r0, r.r1, 1.0 - pow(1.0 - prog, 2.0))
		var c: Color = r.color
		c.a *= clampf(r.life / r.max_life * 1.4, 0.0, 1.0)
		if r.width >= 8.0:
			draw_arc(r.pos, rad, 0.0, TAU, 48, INK, r.width + 5.0, true)
		draw_arc(r.pos, rad, 0.0, TAU, 48, c, r.width, true)


func _draw_bullets() -> void:
	for b in g.bullets:
		var col: Color = g.ELEM_COLORS[b.elem] if b.elem >= 0 else Color.WHITE
		if b.weapon == 3:
			col = Color(1.0, 0.55, 0.22)
		var r: float = b.r
		var pos: Vector2 = b.pos
		var prev: Vector2 = b.trail
		if prev.distance_to(pos) > 0.5 and prev.distance_to(pos) < 80.0:
			draw_line(prev, pos, Color(col.r, col.g, col.b, 0.55), r * 1.5, true)
		draw_circle(pos, r * 2.3, Color(col.r, col.g, col.b, 0.16), true, -1.0, true)
		draw_circle(pos, r * 1.4, Color(col.r, col.g, col.b, 0.55), true, -1.0, true)
		if b.weapon == 2:
			draw_arc(pos, r + 1.5, 0.0, TAU, 20, Color(1, 1, 1, 0.9), 2.5, true)
			draw_circle(pos, r * 0.55, Color(1, 1, 1, 0.95), true, -1.0, true)
		elif b.weapon == 1:
			draw_circle(pos, r * 0.85, Color(col.r, col.g, col.b, 1.0), true, -1.0, true)
			draw_circle(pos, r * 0.4, Color(1, 1, 1, 0.9), true, -1.0, true)
		else:
			draw_circle(pos, r * 0.95, Color(col.r, col.g, col.b, 1.0), true, -1.0, true)
			draw_circle(pos, r * 0.45, Color(1, 1, 1, 0.95), true, -1.0, true)
	for b in g.enemy_bullets:
		var pos2: Vector2 = b.pos
		var c2: Color = b.color
		var r2: float = b.r
		draw_circle(pos2, r2 * 2.2, Color(c2.r, c2.g, c2.b, 0.18), true, -1.0, true)
		draw_circle(pos2, r2 + 2.5, INK, true, -1.0, true)
		draw_circle(pos2, r2, c2, true, -1.0, true)
		draw_circle(pos2 + Vector2(-r2 * 0.3, -r2 * 0.3), r2 * 0.38, Color(1, 1, 1, 0.7), true, -1.0, true)


func _draw_bolts() -> void:
	for b in g.bolts:
		var a: Vector2 = b.a
		var c: Vector2 = b.b
		var rng := RandomNumberGenerator.new()
		rng.seed = int(b.seed)
		var pts := PackedVector2Array()
		var n := 6
		var perp: Vector2 = (c - a).orthogonal().normalized()
		for i in range(n + 1):
			var t: float = float(i) / float(n)
			var p: Vector2 = a.lerp(c, t)
			if i > 0 and i < n:
				p += perp * rng.randf_range(-14.0, 14.0)
			pts.append(p)
		var alpha: float = clampf(b.life / b.max_life * 2.0, 0.0, 1.0)
		draw_polyline(pts, Color(INK.r, INK.g, INK.b, alpha), 8.0, true)
		draw_polyline(pts, Color(b.color.r, b.color.g, b.color.b, alpha), 4.0, true)
		draw_polyline(pts, Color(1, 1, 1, alpha), 1.6, true)


func _draw_particles() -> void:
	for p in g.particles:
		var t: float = clampf(p.life / p.max_life, 0.0, 1.0)
		var c: Color = p.color
		c.a *= minf(1.0, t * 1.6)
		var r: float = p.size * (0.45 + 0.55 * t)
		if r > 4.5:
			draw_circle(p.pos, r + 2.0, Color(INK.r, INK.g, INK.b, c.a))
		draw_circle(p.pos, r, c, true, -1.0, true)


func _draw_texts() -> void:
	for t in g.texts:
		var a: float = clampf(t.life / t.max_life * 1.8, 0.0, 1.0)
		var pos: Vector2 = t.pos
		var size: int = int(t.size)
		var w := 260.0
		var c: Color = t.color
		c.a = a
		draw_string_outline(font, Vector2(pos.x - w * 0.5, pos.y), t.text, HORIZONTAL_ALIGNMENT_CENTER, w, size, 5, Color(INK.r, INK.g, INK.b, a))
		draw_string(font, Vector2(pos.x - w * 0.5, pos.y), t.text, HORIZONTAL_ALIGNMENT_CENTER, w, size, c)


# ------------------------------------------------------------------ ENEMIES

func _draw_enemy(e) -> void:
	var pos: Vector2 = e.pos
	var r: float = e.r
	var flash: float = e.flash
	var frozen: bool = e.freeze > 0.0
	var slowed: bool = e.slow > 0.0 and not frozen
	var scale_k: float = 1.0
	if e.spawn > 0.0:
		scale_k = clampf(1.0 - e.spawn / 0.35, 0.15, 1.0)
	_ellipse(pos + Vector2(0, r * 0.92), r * 0.95 * scale_k, r * 0.4 * scale_k, SHADOW)
	if e.elite:
		draw_arc(pos, r + 9.0, 0.0, TAU, 32, Color(1.0, 0.82, 0.3, 0.55 + 0.2 * sin(e.anim * 4.0)), 3.0, true)
	match e.type:
		"slime":
			_draw_slime(e, pos, r, scale_k, flash, frozen, slowed)
		"bat":
			_draw_bat(e, pos, r, scale_k, flash, frozen, slowed)
		"caster":
			_draw_caster(e, pos, r, scale_k, flash, frozen, slowed)
		"brute":
			_draw_brute(e, pos, r, scale_k, flash, frozen, slowed)
	# status icons
	if e.burn > 0.0:
		_draw_flame(pos + Vector2(r * 0.55, -r * 0.9 + sin(e.anim * 12.0) * 2.0), 7.0)
	if e.shock > 0.0 and int(e.anim * 14.0) % 3 == 0:
		draw_arc(pos, r + 5.0, 0.0, TAU, 16, Color(0.85, 0.82, 1.0, 0.8), 2.0, true)
	# hp bar
	if e.hp < e.max_hp and e.spawn <= 0.0:
		var bw: float = maxf(34.0, r * 2.1)
		var bx: float = pos.x - bw * 0.5
		var by: float = pos.y - r - 17.0
		draw_style_box(_bar_sb(Color(0.1, 0.09, 0.14), Color(0.1, 0.09, 0.14)), Rect2(bx - 2.5, by - 2.5, bw + 5.0, 11.0))
		var frac: float = clampf(e.hp / e.max_hp, 0.0, 1.0)
		var col := Color(0.42, 0.9, 0.48) if not e.elite else Color(1.0, 0.78, 0.32)
		draw_rect(Rect2(bx, by, bw * frac, 6.0), col)


var _bars := {}
func _bar_sb(bg: Color, border: Color) -> StyleBoxFlat:
	var key := "%s_%s" % [bg.to_html(), border.to_html()]
	if not _bars.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.set_corner_radius_all(4)
		_bars[key] = s
	return _bars[key]


func _apply_tint(base: Color, flash: float, frozen: bool, slowed: bool) -> Color:
	var c := base
	if slowed:
		c = c.lerp(Color(0.55, 0.8, 1.0), 0.35)
	if frozen:
		c = c.lerp(Color(0.62, 0.88, 1.0), 0.72)
	if flash > 0.0:
		c = c.lerp(Color.WHITE, clampf(flash / 0.1, 0.0, 1.0) * 0.85)
	return c


func _draw_slime(e, pos: Vector2, r: float, k: float, flash: float, frozen: bool, slowed: bool) -> void:
	var hop = e.get("hop")
	if hop == null:
		hop = 1.0
	var sx: float = 1.0 + (1.0 - hop) * 0.22
	var sy: float = 1.0 - (1.0 - hop) * 0.2
	var body_c := _apply_tint(Color(0.45, 0.84, 0.35), flash, frozen, slowed)
	var yoff: float = -(hop - 1.0) * 10.0
	draw_set_transform(pos + Vector2(0, yoff), 0.0, Vector2(sx * k, sy * k))
	draw_circle(Vector2(0, 0), r + 3.5, INK, true, -1.0, true)
	draw_circle(Vector2(0, 0), r, body_c, true, -1.0, true)
	draw_circle(Vector2(0, r * 0.32), r * 0.72, body_c.lightened(0.22), true, -1.0, true)
	draw_circle(Vector2(-r * 0.42, -r * 0.42), r * 0.3, Color(1, 1, 1, 0.35), true, -1.0, true)
	# eyes
	var ex := r * 0.34
	draw_circle(Vector2(-ex, -r * 0.14), r * 0.28, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2(ex, -r * 0.14), r * 0.28, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2(-ex + 2.0, -r * 0.12), r * 0.14, INK, true, -1.0, true)
	draw_circle(Vector2(ex + 2.0, -r * 0.12), r * 0.14, INK, true, -1.0, true)
	draw_arc(Vector2(2.0, r * 0.24), r * 0.22, 0.2, PI - 0.2, 8, INK, 2.4, true)
	if e.elite:
		_draw_crown(Vector2(0, -r - 4.0), r * 0.9)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if frozen:
		_draw_ice(pos, r)


func _draw_bat(e, pos: Vector2, r: float, k: float, flash: float, frozen: bool, slowed: bool) -> void:
	var flap: float = sin(e.anim * 20.0)
	var body_c := _apply_tint(Color(0.55, 0.4, 0.85), flash, frozen, slowed)
	# wings (behind body)
	for side in [-1.0, 1.0]:
		var s_top := Vector2(side * r * 0.5, -3.0)
		var s_bot := Vector2(side * r * 0.5, 4.0)
		var m_top := Vector2(side * (r + 4.0), -11.0 - flap * 4.0)
		var tip := Vector2(side * (r + 17.0), -6.0 + flap * 9.0)
		var m_bot := Vector2(side * (r + 5.0), 7.0 + flap * 5.0)
		var pts := PackedVector2Array([s_top, m_top, tip, m_bot, s_bot])
		draw_colored_polygon(_grow_poly(pts, Vector2(side * r * 0.4, 0), 1.0, 3.0), INK)
		draw_colored_polygon(pts, body_c.darkened(0.25))
	draw_set_transform(pos, 0.0, Vector2(k, k))
	_ellipse(Vector2(0, 0), r * 0.95, r * 1.05, INK)
	_ellipse(Vector2(0, 0), r * 0.82, r * 0.92, body_c)
	# ears
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(side * r * 0.2, -r * 0.8), Vector2(side * r * 0.85, -r * 1.55), Vector2(side * r * 0.8, -r * 0.5)]), body_c)
		draw_colored_polygon(PackedVector2Array([Vector2(side * r * 0.34, -r * 0.78), Vector2(side * r * 0.7, -r * 1.25), Vector2(side * r * 0.66, -r * 0.62)]), Color(1.0, 0.55, 0.65))
	# eyes
	draw_circle(Vector2(-r * 0.34, -r * 0.12), r * 0.2, Color(1.0, 0.85, 0.4), true, -1.0, true)
	draw_circle(Vector2(r * 0.34, -r * 0.12), r * 0.2, Color(1.0, 0.85, 0.4), true, -1.0, true)
	# fangs
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.26, r * 0.36), Vector2(-r * 0.1, r * 0.36), Vector2(-r * 0.18, r * 0.62)]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([Vector2(r * 0.26, r * 0.36), Vector2(r * 0.1, r * 0.36), Vector2(r * 0.18, r * 0.62)]), Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if frozen:
		_draw_ice(pos, r)


func _draw_caster(e, pos: Vector2, r: float, k: float, flash: float, frozen: bool, slowed: bool) -> void:
	var robe := _apply_tint(Color(0.56, 0.36, 0.85), flash, frozen, slowed)
	var bob: float = sin(e.anim * 3.0) * 3.0
	draw_set_transform(pos + Vector2(0, bob), 0.0, Vector2(k, k))
	# robe
	var pts := PackedVector2Array([Vector2(-r * 0.32, -r), Vector2(r * 0.32, -r), Vector2(r * 1.05, r * 1.1), Vector2(-r * 1.05, r * 1.1)])
	draw_colored_polygon(_grow_poly(pts, Vector2(0, 0), 1.0, 4.0), INK)
	draw_colored_polygon(pts, robe)
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.25, r * 0.4), Vector2(r * 0.25, r * 0.4), Vector2(r * 0.42, r * 1.05), Vector2(-r * 0.42, r * 1.05)]), robe.lightened(0.25))
	# head
	draw_circle(Vector2(0, -r * 1.05), r * 0.75 + 3.0, INK, true, -1.0, true)
	draw_circle(Vector2(0, -r * 1.05), r * 0.75, robe.darkened(0.2), true, -1.0, true)
	draw_circle(Vector2(-r * 0.26, -r * 1.05), r * 0.14, Color(0.6, 1.0, 1.0), true, -1.0, true)
	draw_circle(Vector2(r * 0.26, -r * 1.05), r * 0.14, Color(0.6, 1.0, 1.0), true, -1.0, true)
	# hat
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.6, -r * 1.7), Vector2(r * 0.6, -r * 1.7), Vector2(r * 0.05, -r * 2.45)]), robe.darkened(0.35))
	# orb
	var orb := Vector2(r * 1.25, r * 0.15 + sin(e.anim * 5.0) * 3.0)
	draw_circle(orb, r * 0.55 + 5.0, Color(0.8, 0.55, 1.0, 0.25), true, -1.0, true)
	draw_circle(orb, r * 0.42 + 2.0, INK, true, -1.0, true)
	draw_circle(orb, r * 0.42, Color(0.85, 0.66, 1.0), true, -1.0, true)
	draw_circle(orb + Vector2(-1.5, -1.5), r * 0.16, Color(1, 1, 1, 0.85), true, -1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if frozen:
		_draw_ice(pos, r)


func _draw_brute(e, pos: Vector2, r: float, k: float, flash: float, frozen: bool, slowed: bool) -> void:
	var rock := _apply_tint(Color(0.58, 0.54, 0.5), flash, frozen, slowed)
	var stomp: float = absf(sin(e.anim * 4.0)) * 4.0
	_ellipse(pos + Vector2(0, r * 0.92), r, r * 0.36, SHADOW)
	draw_set_transform(pos + Vector2(0, -stomp), 0.0, Vector2(k, k))
	# fists
	for side in [-1.0, 1.0]:
		var fp := Vector2(side * (r + 6.0), r * 0.25 + sin(e.anim * 4.0 + side) * 4.0)
		draw_circle(fp, r * 0.46 + 3.5, INK, true, -1.0, true)
		draw_circle(fp, r * 0.46, rock.darkened(0.12), true, -1.0, true)
	# body
	draw_circle(Vector2.ZERO, r + 4.0, INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, r, rock, true, -1.0, true)
	draw_circle(Vector2(0, r * 0.3), r * 0.8, rock.darkened(0.12), true, -1.0, true)
	# cracks
	draw_polyline(PackedVector2Array([Vector2(-r * 0.3, -r * 0.1), Vector2(-r * 0.1, r * 0.15), Vector2(-r * 0.25, r * 0.5)]), rock.darkened(0.4), 2.6, true)
	draw_polyline(PackedVector2Array([Vector2(r * 0.3, -r * 0.4), Vector2(r * 0.2, -r * 0.05), Vector2(r * 0.45, r * 0.2)]), rock.darkened(0.4), 2.6, true)
	# glow eyes
	draw_circle(Vector2(-r * 0.32, -r * 0.25), r * 0.15, Color(1.0, 0.65, 0.2), true, -1.0, true)
	draw_circle(Vector2(r * 0.32, -r * 0.25), r * 0.15, Color(1.0, 0.65, 0.2), true, -1.0, true)
	# horns
	draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.55, -r * 0.82), Vector2(-r * 0.78, -r * 1.28), Vector2(-r * 0.3, -r * 0.95)]), Color(0.9, 0.86, 0.76))
	draw_colored_polygon(PackedVector2Array([Vector2(r * 0.55, -r * 0.82), Vector2(r * 0.78, -r * 1.28), Vector2(r * 0.3, -r * 0.95)]), Color(0.9, 0.86, 0.76))
	if e.elite:
		_draw_crown(Vector2(0, -r - 8.0), r * 0.9)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if frozen:
		_draw_ice(pos, r)


func _draw_crown(p: Vector2, w: float) -> void:
	var pts := PackedVector2Array([p + Vector2(-w, 0), p + Vector2(-w, -8), p + Vector2(-w * 0.45, -3), p + Vector2(0, -11), p + Vector2(w * 0.45, -3), p + Vector2(w, -8), p + Vector2(w, 0)])
	draw_colored_polygon(_grow_poly(pts, p, 1.0, 3.0), INK)
	draw_colored_polygon(pts, Color(1.0, 0.82, 0.32))


func _draw_ice(pos: Vector2, r: float) -> void:
	draw_circle(pos, r + 3.0, Color(0.7, 0.92, 1.0, 0.32), true, -1.0, true)
	for i in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.4
		var p: Vector2 = pos + Vector2(cos(a), sin(a) * 0.8) * (r * 0.8)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(4.5, 0), p + Vector2(0, 6), p + Vector2(-4.5, 0)]), Color(0.86, 0.97, 1.0, 0.92))


func _draw_flame(p: Vector2, s: float) -> void:
	var pts := PackedVector2Array([
		p + Vector2(0, -s * 1.6), p + Vector2(s * 0.7, -s * 0.2), p + Vector2(s * 0.35, s * 0.8),
		p + Vector2(0, s * 0.45), p + Vector2(-s * 0.35, s * 0.8), p + Vector2(-s * 0.7, -s * 0.2)
	])
	draw_colored_polygon(pts, Color(1.0, 0.48, 0.18))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s * 0.7), p + Vector2(s * 0.32, s * 0.2), p + Vector2(-s * 0.32, s * 0.2)]), Color(1.0, 0.86, 0.4))


func _grow_poly(pts: PackedVector2Array, center: Vector2, sx: float, grow: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		var d := p - center
		var l := d.length()
		if l > 0.01:
			out.append(p + d / l * grow)
		else:
			out.append(p)
	return out


# ------------------------------------------------------------------ BOSS

func _draw_boss(b) -> void:
	var pos: Vector2 = b.pos
	var r: float = b.r
	var scale_k: float = 1.0
	if b.spawn > 0.0:
		scale_k = clampf(1.0 - b.spawn, 0.2, 1.0)
	_ellipse(pos + Vector2(0, r * 0.92), r * 1.0 * scale_k, r * 0.42 * scale_k, SHADOW)
	var hot: float = 0.0 if b.phase == 1 else 1.0
	if b.stun > 0.0:
		hot = -1.0
	var base := Color(0.42, 0.27, 0.26)
	if hot > 0.0:
		base = Color(0.52, 0.26, 0.2)
	elif hot < 0.0:
		base = Color(0.3, 0.38, 0.5)
	if b.flash > 0.0:
		base = base.lerp(Color.WHITE, clampf(b.flash / 0.1, 0.0, 1.0) * 0.7)
	draw_set_transform(pos, 0.0, Vector2(scale_k, scale_k))
	# arms
	for side in [-1.0, 1.0]:
		var ap := Vector2(side * (r + 14.0), 10.0 + sin(b.anim * 2.2 + side) * 8.0)
		draw_circle(ap, r * 0.38 + 5.0, INK, true, -1.0, true)
		draw_circle(ap, r * 0.38, base.darkened(0.15), true, -1.0, true)
		draw_circle(ap + Vector2(side * 4.0, -4.0), r * 0.16, Color(1.0, 0.85, 0.9, 0.18), true, -1.0, true)
	# body
	draw_circle(Vector2.ZERO, r + 6.0, INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, r, base, true, -1.0, true)
	draw_circle(Vector2(0, r * 0.22), r * 0.82, base.darkened(0.15), true, -1.0, true)
	# lava cracks
	var glow_col := Color(1.0, 0.58, 0.22) if hot >= 0.0 else Color(0.55, 0.82, 1.0)
	var pulse: float = 0.75 + 0.25 * sin(b.anim * 5.0)
	for i in range(6):
		var a: float = TAU * float(i) / 6.0 + 0.3
		var p1: Vector2 = Vector2(cos(a), sin(a)) * r * 0.3
		var p2: Vector2 = Vector2(cos(a + 0.15), sin(a + 0.15) * 0.9) * r * 0.68
		var p3: Vector2 = Vector2(cos(a + 0.28), sin(a + 0.28) * 0.9) * r * 0.92
		draw_polyline(PackedVector2Array([p1, p2, p3]), INK, 6.0, true)
		draw_polyline(PackedVector2Array([p1, p2, p3]), Color(glow_col.r, glow_col.g, glow_col.b, pulse), 3.0, true)
	# core
	draw_circle(Vector2(0, r * 0.05), r * 0.36, INK, true, -1.0, true)
	draw_circle(Vector2(0, r * 0.05), r * 0.28, Color(glow_col.r, glow_col.g, glow_col.b, pulse), true, -1.0, true)
	draw_circle(Vector2(-r * 0.05, r * 0.0), r * 0.12, Color(1, 1, 1, 0.8), true, -1.0, true)
	# eyes
	for side in [-1.0, 1.0]:
		var ep := Vector2(side * r * 0.34, -r * 0.34)
		draw_colored_polygon(PackedVector2Array([ep + Vector2(side * -10, -3), ep + Vector2(side * 10, -6), ep + Vector2(side * 9, 4), ep + Vector2(side * -9, 3)]), Color(1.0, 0.88, 0.4))
		draw_circle(ep + Vector2(side * 1.0, 0), 3.2, INK, true, -1.0, true)
	if b.stun > 0.0:
		draw_circle(Vector2.ZERO, r + 4.0, Color(0.62, 0.88, 1.0, 0.34), true, -1.0, true)
		for i in range(7):
			var a2: float = TAU * float(i) / 7.0 + b.anim
			var p: Vector2 = Vector2(cos(a2), sin(a2)) * (r + 2.0)
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -10), p + Vector2(7, 0), p + Vector2(0, 10), p + Vector2(-7, 0)]), Color(0.88, 0.97, 1.0, 0.95))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ------------------------------------------------------------------ PET / PLAYER

func _draw_pet() -> void:
	var p: Dictionary = g.pet
	var pos: Vector2 = p.pos
	var tone: float = 0.0
	_ellipse(pos + Vector2(0, 15), 13, 5, SHADOW)
	var k: float = 1.0 + 0.05 * sin(p.anim * 6.0)
	draw_set_transform(pos, 0.0, Vector2(k, k))
	for side in [-1.0, 1.0]:
		var flap: float = sin(p.anim * 14.0 + side) * 5.0
		draw_colored_polygon(PackedVector2Array([Vector2(side * 6, -2), Vector2(side * 20, -12 - flap), Vector2(side * 15, 2), Vector2(side * 6, 5)]), Color(1.0, 0.62, 0.25))
		draw_circle(Vector2(side * 12.5, -4 - flap * 0.5), 3.4, Color(0.82, 0.3, 0.12), true, -1.0, true)
	draw_circle(Vector2.ZERO, 17.0, INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, 13.5, Color(1.0, 0.55, 0.24), true, -1.0, true)
	draw_circle(Vector2(1.5, 3.0), 8.6, Color(1.0, 0.78, 0.45), true, -1.0, true)
	# eyes
	draw_circle(Vector2(-4.5, -3.0), 2.6, INK, true, -1.0, true)
	draw_circle(Vector2(5.5, -3.0), 2.6, INK, true, -1.0, true)
	draw_circle(Vector2(-5.2, -3.8), 1.0, Color.WHITE)
	draw_circle(Vector2(4.8, -3.8), 1.0, Color.WHITE)
	# horn
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -13), Vector2(0, -21), Vector2(4, -13)]), Color(1.0, 0.88, 0.5))
	# tail flame
	_draw_flame(Vector2(0, 15), 5.0 + sin(p.anim * 12.0) * 1.2)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_player() -> void:
	# dash afterimages
	for tr in g.trail:
		var a: float = tr.life / tr.max_life
		draw_circle(tr.pos, 18.0, Color(0.5, 0.85, 1.0, a * 0.4), true, -1.0, true)
	var pos: Vector2 = g.p_pos
	var aim: Vector2 = g.p_aim
	var r: float = 17.0
	_ellipse(pos + Vector2(0, 16), r, r * 0.42, SHADOW)
	var blink: bool = g.p_invuln > 0.0 and int(g.elapsed * 22.0) % 2 == 0
	if blink and g.p_dash_t <= 0.0:
		# still show a faint silhouette
		draw_circle(pos, r + 3.0, Color(0.4, 0.7, 0.9, 0.35), true, -1.0, true)
		return
	var anim: float = g.p_walk
	var bob: float = sin(anim) * 2.2 if g.p_moving else 0.0
	var perp: Vector2 = Vector2(-aim.y, aim.x)
	# weapon (behind body when pointing up)
	var weapon_i: int = g.weapon_index
	var elem: int = g.element_index
	var ecol: Color = g.ELEM_COLORS[elem]
	var draw_weapon := func() -> void:
		var base: Vector2 = pos + aim * 8.0 + Vector2(0, bob)
		var tip: Vector2 = pos + aim * 32.0 + Vector2(0, bob)
		if weapon_i == 0:
			draw_line(base, tip, INK, 11.0, true)
			draw_line(base + aim * 2.0, tip - aim * 3.0, Color(1.0, 0.84, 0.46), 5.0, true)
			draw_circle(tip, 5.5, INK, true, -1.0, true)
			draw_circle(tip, 3.2, ecol, true, -1.0, true)
		elif weapon_i == 1:
			draw_line(base, tip - aim * 2.0, INK, 15.0, true)
			draw_line(base + aim * 2.0, tip - aim * 5.0, Color(0.95, 0.62, 0.32), 8.0, true)
			draw_line(base + aim * 2.0, tip - aim * 5.0, Color(1.0, 0.85, 0.55), 3.0, true)
			draw_circle(tip - aim * 2.0, 7.5, INK, true, -1.0, true)
			draw_circle(tip - aim * 2.0, 4.6, ecol, true, -1.0, true)
		else:
			draw_line(base, tip, INK, 7.5, true)
			draw_line(base, tip, Color(0.72, 0.52, 0.34), 3.0, true)
			draw_circle(tip + aim * 4.0, 12.0, Color(ecol.r, ecol.g, ecol.b, 0.28), true, -1.0, true)
			draw_circle(tip + aim * 4.0, 8.5, INK, true, -1.0, true)
			draw_circle(tip + aim * 4.0, 6.0, ecol, true, -1.0, true)
			draw_circle(tip + aim * 3.0, 2.4, Color(1, 1, 1, 0.85), true, -1.0, true)
	if aim.y < -0.35:
		draw_weapon.call()
	# feet
	var step: float = sin(anim * 1.0) * 5.0 if g.p_moving else 0.0
	draw_circle(pos + Vector2(-8, 15 + step * 0.4), 7.0, INK, true, -1.0, true)
	draw_circle(pos + Vector2(8, 15 - step * 0.4), 7.0, INK, true, -1.0, true)
	draw_circle(pos + Vector2(-8, 15 + step * 0.4), 4.6, Color(0.95, 0.76, 0.34), true, -1.0, true)
	draw_circle(pos + Vector2(8, 15 - step * 0.4), 4.6, Color(0.95, 0.76, 0.34), true, -1.0, true)
	# cape
	var cape_sway: float = sin(anim * 0.9) * 3.0 if g.p_moving else 0.0
	var back: Vector2 = pos - aim * 10.0 + Vector2(0, 6 + bob)
	var cape_tip: Vector2 = back - aim * 17.0 + perp * cape_sway
	var cape := PackedVector2Array([back + perp * 12.0, back - perp * 12.0, cape_tip - perp * 8.0, cape_tip + perp * 8.0])
	draw_colored_polygon(cape, Color(0.86, 0.28, 0.32))
	draw_polyline(PackedVector2Array([back + perp * 12.0, cape_tip + perp * 8.0, cape_tip - perp * 8.0, back - perp * 12.0]), INK, 3.0, true)
	# body cloak
	draw_circle(pos + Vector2(0, bob), r + 3.5, INK, true, -1.0, true)
	draw_circle(pos + Vector2(0, bob), r, Color(0.22, 0.62, 0.88), true, -1.0, true)
	draw_circle(pos + Vector2(-5, -6 + bob), 9.0, Color(0.42, 0.78, 0.98), true, -1.0, true)
	# scarf
	draw_arc(pos + Vector2(0, bob + 7.0), 12.0, 0.2, PI - 0.2, 12, Color(0.98, 0.82, 0.38), 5.0, true)
	# face
	var fp: Vector2 = pos + aim * 3.5 + Vector2(0, bob - 2.0)
	draw_circle(fp, 12.5, INK, true, -1.0, true)
	draw_circle(fp, 10.0, Color(1.0, 0.87, 0.72), true, -1.0, true)
	var eo: Vector2 = perp * 4.2 + aim * 1.6
	draw_circle(fp + eo + Vector2(0, -1), 2.6, INK, true, -1.0, true)
	draw_circle(fp - eo + Vector2(0, -1), 2.6, INK, true, -1.0, true)
	draw_circle(fp + eo * 0.6 + Vector2(0, 4), 2.4, Color(1.0, 0.62, 0.62, 0.55), true, -1.0, true)
	draw_circle(fp - eo * 0.6 + Vector2(0, 4), 2.4, Color(1.0, 0.62, 0.62, 0.55), true, -1.0, true)
	if aim.y >= -0.35:
		draw_weapon.call()
	# dash ring
	if g.p_dash_t > 0.0:
		draw_arc(pos, 27.0, 0.0, TAU, 32, Color(0.55, 0.9, 1.0, 0.85), 3.0, true)
