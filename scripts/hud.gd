extends Node2D
## 全部界面：标题 / 战斗 HUD / 触屏操作 / 强化选卡 / 暂停 / 结算

var g
var font: FontFile

const INK := Color(0.13, 0.11, 0.19)
const NAVY := Color(0.11, 0.14, 0.26)
const NAVY_L := Color(0.18, 0.23, 0.4)
const CREAM := Color(1.0, 0.93, 0.76)
const GOLD := Color(1.0, 0.84, 0.42)
const ORANGE := Color(1.0, 0.62, 0.26)
const CYAN := Color(0.55, 0.88, 1.0)
const RED := Color(1.0, 0.36, 0.42)
var _sb_cache := {}


func _ready() -> void:
	font = load("res://assets/fonts/ZCOOLKuaiLe-Regular.ttf")


func _process(_delta: float) -> void:
	queue_redraw()


# =====================================================================
#  PRIMITIVE HELPERS
# =====================================================================

func _sb(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d" % [bg.to_html(), radius, border.to_html(), bw]
	if not _sb_cache.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.set_corner_radius_all(radius)
		if bw > 0:
			s.border_color = border
			s.set_border_width_all(bw)
		s.anti_aliasing = true
		_sb_cache[key] = s
	return _sb_cache[key]


func _sb_top(bg: Color, radius: int, border: Color, bw: int) -> StyleBoxFlat:
	var key := "top|%s|%d|%s|%d" % [bg.to_html(), radius, border.to_html(), bw]
	if not _sb_cache.has(key):
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.corner_radius_top_left = radius
		s.corner_radius_top_right = radius
		s.corner_radius_bottom_left = 0
		s.corner_radius_bottom_right = 0
		if bw > 0:
			s.border_color = border
			s.set_border_width_all(bw)
		_sb_cache[key] = s
	return _sb_cache[key]


func _rr(rect: Rect2, bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	draw_style_box(_sb(bg, radius, border, bw), rect)


func _t(text: String, x: float, y: float, size: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(font, Vector2(x, y), text, align, width, size, col)


func _tc(text: String, cx: float, y: float, size: int, col: Color, outline: int = 0, out_col: Color = INK, half_w: float = 420.0) -> void:
	if outline > 0:
		draw_string_outline(font, Vector2(cx - half_w, y), text, HORIZONTAL_ALIGNMENT_CENTER, half_w * 2.0, size, outline, out_col)
	draw_string(font, Vector2(cx - half_w, y), text, HORIZONTAL_ALIGNMENT_CENTER, half_w * 2.0, size, col)


func _wrap(text: String, size: int, max_w: float) -> Array:
	var lines: Array = []
	var cur := ""
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == "\n":
			lines.append(cur)
			cur = ""
			continue
		var test := cur + ch
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and cur != "":
			lines.append(cur)
			cur = ch
		else:
			cur = test
	if cur != "":
		lines.append(cur)
	return lines


func _btn(rect: Rect2, label: String, base: Color, size: int = 34, text_col: Color = INK) -> void:
	var r := int(rect.size.y * 0.5)
	_rr(Rect2(rect.position + Vector2(0, 7), rect.size), Color(0.04, 0.04, 0.09, 0.5), r)
	_rr(rect, base.darkened(0.2), r, INK, 5)
	_rr(Rect2(rect.position + Vector2(5, 3), Vector2(rect.size.x - 10, rect.size.y * 0.46)), base.lightened(0.2), r - 4)
	_tc(label, rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5 + size * 0.35, size, text_col, 4 if text_col.get_luminance() > 0.55 else 0)


func _circle_btn(center: Vector2, r: float, base: Color, label: String, size: int = 18, cd_frac: float = 0.0, glow: bool = false) -> void:
	draw_circle(center + Vector2(0, 5), r, Color(0.04, 0.04, 0.09, 0.45), true, -1.0, true)
	draw_circle(center, r + 4.5, INK, true, -1.0, true)
	draw_circle(center, r, base, true, -1.0, true)
	draw_circle(center + Vector2(0, -r * 0.18), r * 0.8, base.lightened(0.15), true, -1.0, true)
	draw_circle(center, r, base, true, -1.0, true)
	draw_circle(center + Vector2(-r * 0.3, -r * 0.38), r * 0.26, Color(1, 1, 1, 0.2), true, -1.0, true)
	if glow:
		draw_arc(center, r + 8.0 + sin(g.elapsed * 5.0) * 1.5, 0.0, TAU, 36, Color(1.0, 0.95, 0.7, 0.55), 3.0, true)
	if cd_frac > 0.0:
		draw_arc(center, r - 4.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(cd_frac, 0.0, 1.0), 36, Color(0.05, 0.06, 0.12, 0.62), 7.0, true)
	_tc(label, center.x, center.y + size * 0.36, size, INK, 0, INK, r)


func _heart(c: Vector2, s: float, col: Color) -> void:
	draw_circle(c + Vector2(-s * 0.42, -s * 0.2), s * 0.62, col, true, -1.0, true)
	draw_circle(c + Vector2(s * 0.42, -s * 0.2), s * 0.62, col, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 1.0, 0.0), c + Vector2(s * 1.0, 0.0), c + Vector2(0, s * 1.05)]), col)


func _star(c: Vector2, r_out: float, r_in: float, col: Color, points: int = 5, rot: float = -PI * 0.5) -> void:
	var pts := PackedVector2Array()
	for i in range(points * 2):
		var a: float = rot + TAU * float(i) / float(points * 2)
		var rad: float = r_out if i % 2 == 0 else r_in
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, col)


func _speaker(c: Vector2, on: bool) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(-13, -6), c + Vector2(-4, -6), c + Vector2(6, -14), c + Vector2(6, 14), c + Vector2(-4, 6), c + Vector2(-13, 6)]), CREAM)
	if on:
		draw_arc(c + Vector2(8, 0), 10.0, -0.7, 0.7, 10, CREAM, 3.2, true)
		draw_arc(c + Vector2(8, 0), 17.0, -0.7, 0.7, 12, CREAM, 3.2, true)
	else:
		draw_line(c + Vector2(10, -10), c + Vector2(22, 10), RED, 4.0, true)


# =====================================================================
#  MAIN DRAW
# =====================================================================

func _draw() -> void:
	if g == null:
		return
	var st: int = g.state
	# hurt vignette
	if g.hurt_flash > 0.0:
		draw_rect(Rect2(0, 0, 1280, 720), Color(1.0, 0.12, 0.16, g.hurt_flash * 0.22))
	match st:
		g.State.TITLE:
			_draw_title()
		g.State.PLAY:
			_draw_hud()
			if g.touch_mode:
				_draw_touch_controls()
			_draw_banner()
		g.State.PAUSE:
			_draw_hud()
			_draw_pause()
		g.State.UPGRADE:
			_draw_hud()
			_draw_upgrade()
		g.State.VICTORY, g.State.DEFEAT:
			_draw_hud()
			_draw_result()


# =====================================================================
#  TITLE
# =====================================================================

func _draw_title() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.07, 0.15, 0.62))
	# floating sparkles
	for i in range(18):
		var px: float = 80.0 + fmod(float(i) * 173.0 + g.title_t * (8.0 + float(i % 4) * 4.0), 1120.0)
		var py: float = 120.0 + fmod(float(i) * 97.0 + sin(g.title_t * 0.8 + float(i)) * 26.0, 520.0)
		var a: float = 0.15 + 0.18 * (0.5 + 0.5 * sin(g.title_t * 2.0 + float(i) * 1.7))
		_star(Vector2(px, py), 6.0, 2.2, Color(1.0, 0.9, 0.6, a))
	# decorative emblem behind the logo
	var emc := Vector2(640, 168)
	draw_circle(emc, 78.0, Color(0.08, 0.12, 0.24, 0.55), true, -1.0, true)
	draw_arc(emc, 78.0, 0.0, TAU, 64, Color(1.0, 0.85, 0.5, 0.35), 4.0, true)
	draw_arc(emc, 90.0, 0.0, TAU, 64, Color(1.0, 0.85, 0.5, 0.18), 2.0, true)
	# logo orb (player)
	var vb: float = sin(g.title_t * 1.8) * 4.0
	draw_circle(emc + Vector2(0, vb), 50.0, Color(0.55, 0.86, 1.0, 0.18), true, -1.0, true)
	draw_circle(emc + Vector2(0, vb), 38.0, INK, true, -1.0, true)
	draw_circle(emc + Vector2(0, vb), 34.0, Color(0.22, 0.62, 0.88), true, -1.0, true)
	draw_circle(emc + Vector2(-10, -10 + vb), 13.0, Color(0.42, 0.78, 0.98), true, -1.0, true)
	draw_circle(emc + Vector2(1, -5 + vb), 4.6, INK, true, -1.0, true)
	draw_circle(emc + Vector2(12, -5 + vb), 4.6, INK, true, -1.0, true)
	draw_arc(emc + Vector2(0, 6 + vb), 15.0, 0.25, PI - 0.25, 12, INK, 3.0, true)
	# title
	var ty: float = 360.0 + sin(g.title_t * 1.6) * 4.0
	_tc("异界：混沌回响", 640, ty + 7, 92, Color(0.05, 0.05, 0.12, 0.7), 0, INK)
	_tc("异界：混沌回响", 640, ty, 92, Color(1.0, 0.92, 0.66), 14, INK)
	_tc("C H A O S   E C H O", 640, ty + 44, 28, CYAN, 8, INK)
	_tc("每一次选择，都在创造新的战斗方式", 640, ty + 82, 20, Color(1.0, 0.95, 0.84, 0.88), 5, INK)
	# start button
	var pulse: float = 1.0 + 0.03 * sin(g.title_t * 4.0)
	var br: Rect2 = g.btn_start
	var pr := Rect2(br.position + Vector2(-br.size.x * (pulse - 1.0) * 0.5, -br.size.y * (pulse - 1.0) * 0.5), Vector2(br.size.x * pulse, br.size.y * pulse))
	_btn(pr, "开始冒险", ORANGE, 40, Color(0.23, 0.1, 0.04))
	_tc("点击开始 / 按 Enter", 640, 646, 18, Color(1.0, 0.95, 0.86, 0.78), 4, INK)
	# hints
	var hint := "WASD 移动 · 鼠标瞄准 · 左键攻击 · E 闪避 · R 脉冲 · Q 元素"
	if g.touch_mode:
		hint = "左侧摇杆移动 · 右侧按住拖动瞄准开火 · 按钮释放闪避与脉冲"
	_tc(hint, 640, 690, 17, Color(0.82, 0.9, 0.96, 0.82), 4, INK)
	# sound toggle
	draw_circle(g.btn_sound + Vector2(0, 4), 26.0, Color(0.04, 0.04, 0.09, 0.45), true, -1.0, true)
	draw_circle(g.btn_sound, 29.0, INK, true, -1.0, true)
	draw_circle(g.btn_sound, 25.0, NAVY_L, true, -1.0, true)
	_speaker(g.btn_sound, Sfx.enabled)
	draw_string_outline(font, Vector2(1040, 706), "v0.2 · 森林遗迹", HORIZONTAL_ALIGNMENT_RIGHT, 222.0, 14, 3, INK)
	draw_string(font, Vector2(1040, 706), "v0.2 · 森林遗迹", HORIZONTAL_ALIGNMENT_RIGHT, 222.0, 14, Color(0.8, 0.88, 0.94, 0.65))


# =====================================================================
#  IN-GAME HUD
# =====================================================================

func _draw_hud() -> void:
	# ---- HP ----
	draw_circle(Vector2(56, 40), 28.0, Color(0.04, 0.04, 0.09, 0.4), true, -1.0, true)
	draw_circle(Vector2(56, 36), 26.0, INK, true, -1.0, true)
	draw_circle(Vector2(56, 36), 22.0, Color(0.95, 0.3, 0.38), true, -1.0, true)
	_heart(Vector2(56, 33), 10.0, Color(1.0, 0.94, 0.92))
	var hp_r := Rect2(86, 21, 248, 32)
	_rr(Rect2(hp_r.position + Vector2(0, 3), hp_r.size), Color(0.04, 0.04, 0.09, 0.4), 16)
	_rr(hp_r.grow(4), INK, 19)
	_rr(hp_r, Color(0.17, 0.2, 0.32), 16)
	var frac: float = clampf(g.p_hp / g.p_max_hp, 0.0, 1.0)
	if frac > 0.0:
		var fw: float = maxf(18.0, (hp_r.size.x - 8.0) * frac)
		var fcol := Color(1.0, 0.36, 0.42)
		if frac < 0.3:
			fcol = fcol.lerp(Color(1.0, 0.7, 0.4), 0.5 + 0.5 * sin(g.elapsed * 10.0))
		_rr(Rect2(hp_r.position + Vector2(4, 4), Vector2(fw, hp_r.size.y - 8)), fcol, 12)
		_rr(Rect2(hp_r.position + Vector2(8, 6), Vector2(maxf(6.0, fw - 12), 7)), Color(1, 1, 1, 0.28), 4)
	_tc("%d / %d" % [int(ceil(g.p_hp)), int(g.p_max_hp)], hp_r.position.x + hp_r.size.x * 0.5, hp_r.position.y + 25, 19, Color.WHITE, 4, INK, 90)

	# ---- wave pill / boss bar ----
	if g.boss == null:
		var remaining: int = g.enemies.size() + g.spawn_queue.size()
		_rr(Rect2(530, 12, 220, 46), NAVY, 23, CREAM, 3)
		_tc("第 %d 波" % g.wave_num, 640, 45, 26, CREAM, 0, INK, 100)
		if remaining > 0:
			_rr(Rect2(762, 18, 128, 34), Color(0.11, 0.14, 0.26, 0.9), 17, Color(1.0, 0.76, 0.4), 2)
			_tc("剩余 %d" % remaining, 826, 42, 17, Color(1.0, 0.88, 0.66), 0, INK, 60)
	else:
		var b = g.boss
		_tc("熔核巨人", 640, 34, 26, Color(1.0, 0.82, 0.5), 7, INK)
		var bar := Rect2(400, 44, 480, 24)
		_rr(bar.grow(4), INK, 16)
		_rr(bar, Color(0.16, 0.19, 0.3), 13)
		var bf: float = clampf(b.hp / b.max_hp, 0.0, 1.0)
		if bf > 0.0:
			_rr(Rect2(bar.position + Vector2(3, 3), Vector2(maxf(10.0, (bar.size.x - 6) * bf), bar.size.y - 6)), Color(1.0, 0.42, 0.22), 10)
			_rr(Rect2(bar.position + Vector2(8, 5), Vector2(maxf(6.0, (bar.size.x - 16) * bf), 6)), Color(1, 1, 1, 0.25), 3)
		# phase divider
		draw_line(Vector2(bar.position.x + 480.0 * 0.55, bar.position.y + 2), Vector2(bar.position.x + 480.0 * 0.55, bar.end.y - 2), Color(1, 1, 1, 0.35), 2.0)
		# cooling meter
		var cbar := Rect2(500, 76, 280, 14)
		_t("冷却", 456, 89, 15, CYAN)
		_rr(cbar.grow(3), INK, 9)
		_rr(cbar, Color(0.16, 0.19, 0.3), 7)
		var cf: float = clampf(b.cool, 0.0, 1.0)
		if b.stun > 0.0:
			_tc("虚弱！伤害 +50%", cbar.position.x + 140, 89, 15, Color(0.7, 0.94, 1.0), 3, INK, 140)
		elif cf > 0.0:
			_rr(Rect2(cbar.position + Vector2(2, 2), Vector2(maxf(6.0, (cbar.size.x - 4) * cf), cbar.size.y - 4)), CYAN, 5)

	# ---- score + pause ----
	_rr(Rect2(1002, 16, 190, 44), Color(0.11, 0.14, 0.26, 0.9), 22, CREAM, 3)
	_tc("分数 %d" % g.score, 1097, 45, 20, CREAM, 0, INK, 95)
	draw_circle(g.btn_pause.get_center() + Vector2(0, 3), 23.0, Color(0.04, 0.04, 0.09, 0.4), true, -1.0, true)
	draw_circle(g.btn_pause.get_center(), 26.0, INK, true, -1.0, true)
	draw_circle(g.btn_pause.get_center(), 22.0, NAVY_L, true, -1.0, true)
	var pc: Vector2 = g.btn_pause.get_center()
	_rr(Rect2(pc.x - 9, pc.y - 9, 6, 18), CREAM, 2)
	_rr(Rect2(pc.x + 3, pc.y - 9, 6, 18), CREAM, 2)

	# ---- weapon card ----
	_draw_weapon_card()

	# ---- first-run hint ----
	if g.run_time < 5.0 and g.state == g.State.PLAY and g.wave_num == 1:
		var hint := "WASD 移动 · 鼠标瞄准 · 左键攻击 · E 闪避 · R 脉冲 · Q 切换元素"
		if g.touch_mode:
			hint = "左侧摇杆移动 · 右侧按住拖动瞄准开火 · 按钮释放闪避 / 脉冲"
		var a: float = clampf((5.0 - g.run_time) / 1.0, 0.0, 1.0) * clampf(g.run_time / 0.5, 0.0, 1.0)
		_rr(Rect2(330, 88, 620, 36), Color(0.07, 0.09, 0.18, 0.72 * a), 18)
		_tc(hint, 640, 112, 17, Color(1.0, 0.94, 0.8, a), 0, INK, 300)

	# ---- wave cleared ----
	if g.wave_cleared_show > 0.0 and g.state == g.State.PLAY:
		var a2: float = clampf(g.wave_cleared_show / 0.5, 0.0, 1.0)
		_tc("波次清除！", 640, 205, 46, Color(1.0, 0.9, 0.55, a2), 10, Color(0.13, 0.11, 0.19, a2))


func _draw_weapon_card() -> void:
	var card := Rect2(18, 620, 306, 88)
	_rr(Rect2(card.position + Vector2(0, 4), card.size), Color(0.03, 0.04, 0.09, 0.4), 20)
	_rr(card, Color(0.09, 0.12, 0.23, 0.86), 20, CREAM, 3)
	var ic: Vector2 = card.position + Vector2(48, 44)
	var ecol: Color = g.ELEM_COLORS[g.element_index]
	draw_circle(ic, 31.0, INK, true, -1.0, true)
	draw_circle(ic, 27.0, Color(0.18, 0.23, 0.4), true, -1.0, true)
	draw_arc(ic, 27.0, 0.0, TAU, 28, ecol, 3.5, true)
	_draw_weapon_glyph(g.weapon_index, ic, 26.0, ecol, Color(1.0, 0.93, 0.76))
	var w: Dictionary = g.WEAPONS[g.weapon_index]
	_t(str(w.name), card.position.x + 90, card.position.y + 36, 23, CREAM)
	# element chip
	var chip := Rect2(card.position.x + 90, card.position.y + 46, 28, 24)
	_rr(chip, ecol, 7, INK, 3)
	_tc(g.ELEM_SHORT[g.element_index], chip.position.x + 14, chip.position.y + 19, 17, Color(0.12, 0.1, 0.18), 0, INK, 14)
	_t(g.ELEMENTS[g.element_index], chip.position.x + 34, chip.position.y + 19, 15, ecol)
	var total := 0
	for k in g.up_stacks.keys():
		total += int(g.up_stacks[k])
	draw_string(font, Vector2(card.position.x + 196, card.position.y + 65), "强化×%d" % total, HORIZONTAL_ALIGNMENT_LEFT, 100.0, 15, Color(0.8, 0.86, 0.96, 0.8))
	# weapon 1/2/3 dots
	for i in range(3):
		var p := Vector2(card.position.x + 238 + float(i) * 16.0, card.position.y + 20.0)
		draw_circle(p, 4.5, (ecol if i == g.weapon_index else Color(0.3, 0.36, 0.5)), true, -1.0, true)


func _draw_weapon_glyph(kind: int, c: Vector2, s: float, accent: Color, base: Color) -> void:
	if kind == 0:
		draw_line(c + Vector2(-s * 0.62, s * 0.2), c + Vector2(s * 0.5, -s * 0.15), INK, s * 0.4, true)
		draw_line(c + Vector2(-s * 0.62, s * 0.2), c + Vector2(s * 0.5, -s * 0.15), base, s * 0.22, true)
		draw_line(c + Vector2(-s * 0.1, s * 0.06), c + Vector2(-s * 0.2, s * 0.55), INK, s * 0.3, true)
		draw_line(c + Vector2(-s * 0.1, s * 0.06), c + Vector2(-s * 0.2, s * 0.55), base, s * 0.14, true)
		draw_circle(c + Vector2(s * 0.55, -s * 0.19), s * 0.16, accent, true, -1.0, true)
	elif kind == 1:
		draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.7, -s * 0.05), c + Vector2(s * 0.55, -s * 0.5), c + Vector2(s * 0.55, s * 0.35), c + Vector2(-s * 0.7, s * 0.25)]), INK)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, 0.0), c + Vector2(s * 0.45, -s * 0.38), c + Vector2(s * 0.45, s * 0.25), c + Vector2(-s * 0.6, s * 0.17)]), base)
		draw_circle(c + Vector2(s * 0.42, -s * 0.05), s * 0.2, accent, true, -1.0, true)
		draw_line(c + Vector2(-s * 0.45, s * 0.2), c + Vector2(-s * 0.62, s * 0.58), INK, s * 0.3, true)
	else:
		draw_line(c + Vector2(-s * 0.6, s * 0.55), c + Vector2(s * 0.42, -s * 0.4), INK, s * 0.26, true)
		draw_line(c + Vector2(-s * 0.6, s * 0.55), c + Vector2(s * 0.42, -s * 0.4), Color(0.72, 0.52, 0.34), s * 0.12, true)
		draw_circle(c + Vector2(s * 0.48, -s * 0.45), s * 0.36, INK, true, -1.0, true)
		draw_circle(c + Vector2(s * 0.48, -s * 0.45), s * 0.25, accent, true, -1.0, true)
		draw_circle(c + Vector2(s * 0.42, -s * 0.52), s * 0.09, Color(1, 1, 1, 0.9), true, -1.0, true)


# =====================================================================
#  TOUCH CONTROLS
# =====================================================================

func _draw_touch_controls() -> void:
	# --- left joystick ---
	var jc: Vector2 = g.joy_origin if g.joy_active else Vector2(152.0, 540.0)
	var ja: float = 1.0 if g.joy_active else 0.5
	draw_circle(jc, 76.0, Color(0.06, 0.09, 0.16, 0.34 * ja), true, -1.0, true)
	draw_arc(jc, 76.0, 0.0, TAU, 48, Color(1.0, 0.93, 0.76, 0.55 * ja), 4.0, true)
	draw_arc(jc, 50.0, 0.0, TAU, 36, Color(1.0, 0.93, 0.76, 0.22 * ja), 2.5, true)
	for i in range(4):
		var d: Vector2 = Vector2.from_angle(float(i) * PI * 0.5)
		draw_colored_polygon(PackedVector2Array([jc + d * 66.0, jc + d * 56.0 + d.orthogonal() * 7.0, jc + d * 56.0 - d.orthogonal() * 7.0]), Color(1.0, 0.93, 0.76, 0.6 * ja))
	var kc: Vector2 = jc + g.joy_vec * 56.0
	draw_circle(kc + Vector2(0, 3), 29.0, Color(0.03, 0.04, 0.08, 0.4), true, -1.0, true)
	draw_circle(kc, 32.0, INK, true, -1.0, true)
	draw_circle(kc, 27.0, Color(0.3, 0.66, 0.86), true, -1.0, true)
	draw_circle(kc + Vector2(-8, -9), 9.0, Color(0.66, 0.88, 1.0, 0.7), true, -1.0, true)
	if not g.joy_active:
		_tc("移动", jc.x, jc.y + 118.0, 18, Color(1.0, 0.93, 0.76, 0.55), 3, INK, 60)

	# --- right aim stick ---
	if g.aim_active:
		var ac: Vector2 = g.aim_origin
		draw_circle(ac, 56.0, Color(0.06, 0.09, 0.16, 0.3), true, -1.0, true)
		draw_arc(ac, 56.0, 0.0, TAU, 40, Color(1.0, 0.93, 0.76, 0.5), 3.5, true)
		var ecol: Color = g.ELEM_COLORS[g.element_index]
		if g.aim_vec.length() > 0.2:
			var d2: Vector2 = g.aim_vec
			draw_line(ac + d2 * 18.0, ac + d2 * 62.0, Color(ecol.r, ecol.g, ecol.b, 0.85), 7.0, true)
			var tip: Vector2 = ac + d2 * 70.0
			draw_colored_polygon(PackedVector2Array([tip, ac + d2 * 54.0 + d2.orthogonal() * 12.0, ac + d2 * 54.0 - d2.orthogonal() * 12.0]), ecol)
		draw_circle(ac, 20.0, Color(ecol.r, ecol.g, ecol.b, 0.9), true, -1.0, true)
		draw_arc(ac, 20.0, 0.0, TAU, 24, INK, 3.0, true)
	else:
		draw_arc(Vector2(792.0, 548.0), 36.0, 0.0, TAU, 32, Color(1.0, 0.93, 0.76, 0.3), 3.0, true)
		_tc("按住拖动\n瞄准开火", 792.0, 598.0, 16, Color(1.0, 0.93, 0.76, 0.55), 3, INK, 70)

	# --- action buttons ---
	for b in g.touch_buttons:
		var c: Vector2 = b.center
		var action: String = b.action
		var base := Color(0.16, 0.24, 0.4)
		var label: String = b.label
		var cd := 0.0
		var glow := false
		var size := 18
		match action:
			"dash":
				base = Color(0.16, 0.42, 0.56)
				cd = g.p_dash_cd / g.p_dash_cd_max if g.p_dash_cd > 0.0 else 0.0
				glow = g.p_dash_cd <= 0.0
			"skill":
				base = Color(0.34, 0.27, 0.62)
				cd = g.p_skill_cd / g.p_skill_cd_max if g.p_skill_cd > 0.0 else 0.0
				glow = g.p_skill_cd <= 0.0
			"weapon":
				base = Color(0.2, 0.28, 0.46)
				label = "换武器"
				size = 15
				glow = g.p_switch_cd <= 0.0
			"element":
				var ec: Color = g.ELEM_COLORS[g.element_index]
				base = ec.darkened(0.35)
				label = g.ELEM_SHORT[g.element_index]
				size = 24
		_circle_btn(c, b.r, base, label, size, cd, glow and g.state == g.State.PLAY)
		if action == "element":
			_tc("元素", c.x, c.y + b.r + 17.0, 13, Color(1.0, 0.93, 0.76, 0.75), 3, INK, 40)
		if g.btn_flash.has(action) and float(g.btn_flash[action]) > 0.0:
			draw_circle(c, b.r, Color(1, 1, 1, clampf(float(g.btn_flash[action]) / 0.16, 0.0, 1.0) * 0.45), true, -1.0, true)


# =====================================================================
#  BANNER
# =====================================================================

func _draw_banner() -> void:
	if g.banner_t <= 0.0:
		return
	var a: float = clampf(g.banner_t / 0.35, 0.0, 1.0)
	var pop: float = 1.0 + 0.25 * clampf((g.banner_t - 1.7), 0.0, 0.4) if g.banner_t > 1.7 else 1.0
	var size: int = int(56.0 * pop)
	_tc(g.banner, 640, 190, size, Color(1.0, 0.92, 0.62, a), 12, Color(0.13, 0.11, 0.19, a))
	if g.banner_sub != "":
		_tc(g.banner_sub, 640, 226, 20, Color(1.0, 0.97, 0.88, a), 6, Color(0.13, 0.11, 0.19, a))


# =====================================================================
#  UPGRADE CARDS
# =====================================================================

func _draw_upgrade() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.06, 0.13, 0.78))
	_tc("选择一项强化", 640, 112, 50, CREAM, 11, INK)
	_tc("强化只在本局生效 · 点击卡片选择", 640, 146, 19, Color(0.8, 0.88, 0.96, 0.85), 4, INK)
	for i in range(g.cards.size()):
		var card: Dictionary = g.cards[i]
		var rect: Rect2 = g._card_rect(i)
		var t: float = clampf((g.card_t - float(i) * 0.07) / 0.28, 0.0, 1.0)
		t = 1.0 - pow(1.0 - t, 3.0)
		var oy: float = (1.0 - t) * 70.0
		var a: float = t
		var r := Rect2(rect.position + Vector2(0, oy), rect.size)
		var rare: bool = int(card.rarity) == 1
		var ribbon: Color = Color(1.0, 0.72, 0.3) if rare else Color(0.32, 0.62, 0.88)
		if a < 0.99:
			# keep fade simple: draw with alpha applied on overlay by skipping until mostly in
			pass
		# shadow
		_rr(Rect2(r.position + Vector2(0, 9), r.size), Color(0.02, 0.03, 0.07, 0.5 * a), 26)
		# card body
		_rr(r, Color(1.0, 0.95, 0.84), 26, INK, 6)
		# top ribbon
		var rb := Rect2(r.position.x + 6, r.position.y + 6, r.size.x - 12, 150)
		draw_style_box(_sb_top(ribbon, 20, Color(0, 0, 0, 0), 0), rb)
		_rr(Rect2(rb.position.x, rb.position.y + 132, rb.size.x, 20), Color(1.0, 0.95, 0.84), 0)
		# deco dots in ribbon
		for k in range(5):
			var ang: float = g.card_t * 1.2 + float(k) * TAU / 5.0
			draw_circle(Vector2(r.position.x + r.size.x * 0.5 + cos(ang) * 102.0, r.position.y + 84 + sin(ang) * 50.0), 5.0, Color(1, 1, 1, 0.16), true, -1.0, true)
		# icon medallion
		var mc := Vector2(r.position.x + r.size.x * 0.5, r.position.y + 92)
		draw_circle(mc + Vector2(0, 4), 58.0, Color(0.04, 0.05, 0.1, 0.3), true, -1.0, true)
		draw_circle(mc, 62.0, INK, true, -1.0, true)
		draw_circle(mc, 57.0, Color(1.0, 0.97, 0.9), true, -1.0, true)
		draw_arc(mc, 57.0, 0.0, TAU, 40, ribbon, 7.0, true)
		_ui_icon(str(card.icon), mc, 34.0, ribbon.darkened(0.25) if rare else ribbon.darkened(0.15), ribbon)
		# name
		_tc(str(card.name), r.position.x + r.size.x * 0.5, r.position.y + 224, 31, Color(0.2, 0.14, 0.1), 0, INK, 130)
		# rarity pill
		var pill := Rect2(r.position.x + r.size.x * 0.5 - 42, r.position.y + 238, 84, 28)
		_rr(pill, ribbon, 14, INK, 3)
		_tc("稀有" if rare else "普通", pill.position.x + 42, pill.position.y + 21, 17, Color(0.15, 0.1, 0.05) if rare else Color.WHITE, 0, INK, 42)
		# description
		var lines: Array = _wrap(str(card.desc), 20, r.size.x - 56)
		for li in range(lines.size()):
			_tc(str(lines[li]), r.position.x + r.size.x * 0.5, r.position.y + 300 + li * 28, 20, Color(0.33, 0.27, 0.24), 0, INK, 140)
		# level pips
		var st: int = g._st(str(card.id))
		var mx: int = int(card.max)
		var start_x: float = r.position.x + r.size.x * 0.5 - float(mx - 1) * 11.0
		for k in range(mx):
			var pc := Vector2(start_x + float(k) * 22.0, r.position.y + 360)
			if k < st:
				draw_circle(pc, 7.0, ribbon.darkened(0.1), true, -1.0, true)
			elif k == st:
				draw_circle(pc, 8.0, ribbon.lightened(0.15), true, -1.0, true)
				draw_arc(pc, 8.0, 0.0, TAU, 20, INK, 2.5, true)
			else:
				draw_circle(pc, 6.0, Color(0.78, 0.72, 0.62), true, -1.0, true)
				draw_arc(pc, 6.0, 0.0, TAU, 20, Color(0.42, 0.36, 0.3), 2.0, true)
		# footer
		var key_hint := "点击选择"
		if not g.touch_mode:
			key_hint = "按 %d 选择" % (i + 1)
		_tc(key_hint, r.position.x + r.size.x * 0.5, r.position.y + 388, 15, Color(0.5, 0.42, 0.34, 0.8), 0, INK, 80)
		# shine on chosen card
		if g.card_chosen == i:
			_rr(r.grow(6), Color(1, 1, 1, 0.0), 30, Color(1.0, 0.95, 0.6), 6)


func _ui_icon(kind: String, c: Vector2, s: float, col: Color, accent: Color) -> void:
	match kind:
		"sword":
			draw_line(c + Vector2(-s * 0.62, s * 0.62), c + Vector2(s * 0.55, -s * 0.55), col, s * 0.3, true)
			draw_line(c + Vector2(-s * 0.7, s * 0.05), c + Vector2(-s * 0.05, s * 0.7), accent.darkened(0.1), s * 0.22, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.85, -s * 0.85), c + Vector2(s * 0.4, -s * 0.5), c + Vector2(s * 0.55, -s * 0.35)]), col)
			draw_circle(c + Vector2(-s * 0.7, s * 0.7), s * 0.14, col, true, -1.0, true)
		"bolt":
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.15, -s), c + Vector2(-s * 0.55, s * 0.15), c + Vector2(-s * 0.05, s * 0.15), c + Vector2(-s * 0.2, s * 0.95), c + Vector2(s * 0.6, -s * 0.2), c + Vector2(s * 0.08, -s * 0.2)]), col)
		"fan":
			for i in range(3):
				var a: float = -0.55 + float(i) * 0.55
				var d := Vector2.from_angle(a)
				draw_line(c + Vector2(-s * 0.7, s * 0.6), c + d * s * 0.85, col, s * 0.2, true)
				draw_circle(c + d * s * 0.95, s * 0.2, accent, true, -1.0, true)
				draw_arc(c + d * s * 0.95, s * 0.2, 0.0, TAU, 16, col, 2.5, true)
		"arrow":
			draw_line(c + Vector2(-s * 0.8, 0), c + Vector2(s * 0.55, 0), col, s * 0.26, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.9, 0), c + Vector2(s * 0.25, -s * 0.45), c + Vector2(s * 0.25, s * 0.45)]), col)
			draw_line(c + Vector2(-s * 0.2, -s * 0.6), c + Vector2(-s * 0.2, s * 0.6), accent, s * 0.16, true)
		"bomb":
			draw_circle(c + Vector2(-s * 0.1, s * 0.15), s * 0.62, col, true, -1.0, true)
			draw_circle(c + Vector2(-s * 0.3, -s * 0.05), s * 0.16, Color(1, 1, 1, 0.6), true, -1.0, true)
			draw_line(c + Vector2(s * 0.3, -s * 0.35), c + Vector2(s * 0.6, -s * 0.75), INK, s * 0.18, true)
			_star(c + Vector2(s * 0.68, -s * 0.82), s * 0.3, s * 0.12, accent)
		"target":
			draw_arc(c, s * 0.82, 0.0, TAU, 32, col, s * 0.2, true)
			draw_arc(c, s * 0.46, 0.0, TAU, 24, col, s * 0.16, true)
			draw_circle(c, s * 0.16, col, true, -1.0, true)
			draw_line(c + Vector2(-s, 0), c + Vector2(-s * 0.4, 0), col, s * 0.14, true)
			draw_line(c + Vector2(s * 0.4, 0), c + Vector2(s, 0), col, s * 0.14, true)
		"chain":
			draw_circle(c + Vector2(-s * 0.45, s * 0.3), s * 0.32, col, true, -1.0, true)
			draw_circle(c + Vector2(s * 0.45, -s * 0.3), s * 0.32, accent.darkened(0.15), true, -1.0, true)
			draw_line(c + Vector2(-s * 0.45, s * 0.3), c + Vector2(s * 0.45, -s * 0.3), INK, s * 0.18, true)
			draw_circle(c + Vector2(-s * 0.45, s * 0.3), s * 0.15, Color(1, 1, 1, 0.55), true, -1.0, true)
		"fire":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.55, 0), c + Vector2(s * 0.62, s * 0.45), c + Vector2(s * 0.25, s * 0.85), c + Vector2(-s * 0.25, s * 0.85), c + Vector2(-s * 0.62, s * 0.45), c + Vector2(-s * 0.5, 0)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.15), c + Vector2(s * 0.3, s * 0.35), c + Vector2(0, s * 0.72), c + Vector2(-s * 0.3, s * 0.35)]), accent.lightened(0.2))
		"ice":
			for i in range(3):
				var d := Vector2.from_angle(float(i) * PI / 3.0)
				draw_line(c - d * s * 0.85, c + d * s * 0.85, col, s * 0.2, true)
				for side in [-1.0, 1.0]:
					var base: Vector2 = c + d * s * 0.55 * side
					draw_line(base, base + d.rotated(0.7) * s * 0.3 * side, col, s * 0.12, true)
					draw_line(base, base + d.rotated(-0.7) * s * 0.3 * side, col, s * 0.12, true)
		"zap":
			_star(c, s * 0.9, s * 0.36, col, 6, 0.0)
			draw_circle(c, s * 0.2, accent.lightened(0.2), true, -1.0, true)
		"boot":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, -s * 0.85), c + Vector2(s * 0.15, -s * 0.85), c + Vector2(s * 0.15, s * 0.15), c + Vector2(s * 0.85, s * 0.3), c + Vector2(s * 0.85, s * 0.7), c + Vector2(-s * 0.4, s * 0.7)]), col)
			draw_line(c + Vector2(-s * 0.4, s * 0.45), c + Vector2(s * 0.85, s * 0.45), Color(1, 1, 1, 0.5), s * 0.12, true)
			draw_line(c + Vector2(-s * 0.85, -s * 0.5), c + Vector2(-s * 0.5, -s * 0.5), accent, s * 0.12, true)
			draw_line(c + Vector2(-s * 0.95, -s * 0.15), c + Vector2(-s * 0.55, -s * 0.15), accent, s * 0.12, true)
		"heart":
			_heart(c, s * 0.78, col)
			draw_circle(c + Vector2(-s * 0.35, -s * 0.35), s * 0.14, Color(1, 1, 1, 0.55), true, -1.0, true)
		"drop":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.9), c + Vector2(s * 0.55, s * 0.15), c + Vector2(0, s * 0.85), c + Vector2(-s * 0.55, s * 0.15)]), col)
			draw_circle(c + Vector2(0, s * 0.25), s * 0.5, col, true, -1.0, true)
			draw_circle(c + Vector2(-s * 0.2, s * 0.25), s * 0.14, Color(1, 1, 1, 0.55), true, -1.0, true)
		"dragon":
			draw_circle(c + Vector2(0, s * 0.2), s * 0.62, col, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.4, -s * 0.2), c + Vector2(-s * 0.05, -s * 0.95), c + Vector2(s * 0.1, -s * 0.25)]), col)
			draw_circle(c + Vector2(-s * 0.22, s * 0.05), s * 0.14, Color.WHITE, true, -1.0, true)
			draw_circle(c + Vector2(s * 0.22, s * 0.05), s * 0.14, Color.WHITE, true, -1.0, true)
			draw_circle(c + Vector2(-s * 0.2, s * 0.08), s * 0.07, INK, true, -1.0, true)
			draw_circle(c + Vector2(s * 0.24, s * 0.08), s * 0.07, INK, true, -1.0, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.6, s * 0.1), c + Vector2(-s * 0.95, -s * 0.35), c + Vector2(-s * 0.42, s * 0.42)]), accent.darkened(0.15))
		"pulse":
			draw_arc(c, s * 0.85, 0.0, TAU, 32, accent, s * 0.14, true)
			draw_arc(c, s * 0.58, 0.0, TAU, 28, col, s * 0.16, true)
			draw_arc(c, s * 0.32, 0.0, TAU, 20, col, s * 0.16, true)
			draw_circle(c, s * 0.15, col, true, -1.0, true)
		"star":
			_star(c, s * 0.9, s * 0.42, col)
			draw_circle(c + Vector2(-s * 0.2, -s * 0.2), s * 0.13, Color(1, 1, 1, 0.6), true, -1.0, true)
		"dash":
			for i in range(3):
				var yy: float = c.y - s * 0.45 + float(i) * s * 0.45
				draw_line(Vector2(c.x - s * 0.85, yy), Vector2(c.x + s * 0.1 - float(i) * 0.2 * s, yy), col, s * 0.2, true)
			draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.9, 0), c + Vector2(s * 0.2, -s * 0.6), c + Vector2(s * 0.2, s * 0.6)]), accent.darkened(0.1))
		_:
			draw_circle(c, s * 0.6, col, true, -1.0, true)


# =====================================================================
#  PAUSE
# =====================================================================

func _draw_pause() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.06, 0.13, 0.66))
	var p: Rect2 = g.panel_pause
	_rr(Rect2(p.position + Vector2(0, 9), p.size), Color(0.02, 0.03, 0.07, 0.5), 30)
	_rr(p, NAVY, 30, CREAM, 5)
	_tc("暂 停", 640, 268, 54, CREAM, 10, INK)
	_tc("第 %d 波 · 分数 %d" % [g.wave_num, g.score], 640, 310, 20, Color(0.8, 0.88, 0.96, 0.85), 0, INK)
	_btn(g.btn_resume, "继续冒险", ORANGE, 30, Color(0.23, 0.1, 0.04))
	_btn(g.btn_replay, "重新开始", NAVY_L, 26, CREAM)
	_btn(g.btn_title, "返回标题", Color(0.14, 0.17, 0.3), 22, Color(0.86, 0.9, 0.97))
	_tc("按 Esc 继续", 640, 610, 15, Color(0.78, 0.86, 0.94, 0.6), 0, INK, 100)


# =====================================================================
#  RESULT
# =====================================================================

func _draw_result() -> void:
	var win: bool = g.state == g.State.VICTORY
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.04, 0.06, 0.13, 0.74))
	var p: Rect2 = g.panel_result
	_rr(Rect2(p.position + Vector2(0, 9), p.size), Color(0.02, 0.03, 0.07, 0.55), 32)
	_rr(p, NAVY, 32, CREAM if win else Color(0.6, 0.7, 0.85), 6)
	if win:
		# victory rays
		for i in range(12):
			var a: float = g.title_t * 0.4 + float(i) * TAU / 12.0
			var p1: Vector2 = Vector2(640, 200) + Vector2(cos(a), sin(a)) * 130.0
			var p2: Vector2 = Vector2(640, 200) + Vector2(cos(a), sin(a)) * 215.0
			draw_line(p1, p2, Color(1.0, 0.85, 0.45, 0.22), 10.0, true)
	_tc("胜  利  ！" if win else "冒 险 结 束", 640, 232, 68, GOLD if win else Color(0.68, 0.82, 1.0), 12, INK)
	_tc("熔核巨人已被击败，森林重归宁静" if win else "整装待发，下一次会走得更远", 640, 272, 20, Color(0.86, 0.92, 0.98, 0.9), 0, INK)
	# stat cards
	var stats := [
		["到达波次", "%d" % g.wave_num],
		["击杀敌人", "%d" % g.kills],
		["最终得分", "%d" % g.score],
		["冒险用时", "%d:%02d" % [int(g.run_time) / 60, int(g.run_time) % 60]]
	]
	for i in range(4):
		var cx: float = 392.0 + float(i % 2) * 252.0
		var cy: float = 300.0 + float(i / 2) * 76.0
		var cr := Rect2(cx, cy, 236, 64)
		_rr(cr, NAVY_L, 16, Color(1.0, 0.93, 0.76, 0.35), 2)
		_t(str(stats[i][0]), cr.position.x + 18, cr.position.y + 26, 16, Color(0.75, 0.84, 0.94, 0.85))
		_tc(str(stats[i][1]), cr.position.x + 170, cr.position.y + 50, 30, CREAM, 0, INK, 60)
	_btn(g.btn_replay, "再来一局", ORANGE, 32, Color(0.23, 0.1, 0.04))
	_btn(g.btn_title, "返回标题", Color(0.16, 0.2, 0.34), 22, Color(0.86, 0.9, 0.97))
	_tc("按 Enter 快速重开", 640, 612, 14, Color(0.78, 0.86, 0.94, 0.55), 0, INK, 120)
