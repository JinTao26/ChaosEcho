extends Node2D
## 异界：混沌回响 —— 核心玩法控制器（状态机 / 输入 / 战斗逻辑 / 波次 / 肉鸽强化）

const WORLD := Vector2(1280.0, 720.0)
const ARENA := Rect2(26.0, 78.0, 1228.0, 606.0)
const WATER := Rect2(520.0, 498.0, 250.0, 104.0)
const PLAYER_R := 17.0

enum State { TITLE, PLAY, UPGRADE, PAUSE, VICTORY, DEFEAT }

const WEAPONS := [
	{"name": "连发手枪", "tag": "速射", "interval": 0.15, "dmg": 14.0, "speed": 800.0, "count": 1, "spread": 0.06, "radius": 6.0, "life": 1.05, "splash": 0.0},
	{"name": "星火散射枪", "tag": "散射", "interval": 0.50, "dmg": 10.0, "speed": 700.0, "count": 5, "spread": 0.60, "radius": 5.0, "life": 0.52, "splash": 0.0},
	{"name": "雷鸣法杖", "tag": "重击", "interval": 0.38, "dmg": 26.0, "speed": 560.0, "count": 1, "spread": 0.05, "radius": 11.0, "life": 1.5, "splash": 62.0}
]
const ELEMENTS := ["无属性", "火焰", "冰霜", "雷电"]
const ELEM_SHORT := ["无", "火", "冰", "雷"]
const ELEM_COLORS := [
	Color(1.0, 0.9, 0.62), Color(1.0, 0.5, 0.2), Color(0.5, 0.86, 1.0), Color(0.78, 0.72, 1.0)
]

const UPGRADES := [
	{"id": "power", "name": "火力强化", "desc": "所有武器伤害 +20%", "rarity": 0, "max": 5, "icon": "sword"},
	{"id": "rapid", "name": "极速扳机", "desc": "攻击间隔缩短 15%", "rarity": 0, "max": 4, "icon": "bolt"},
	{"id": "multi", "name": "多重弹幕", "desc": "每次攻击多发射 1 发子弹", "rarity": 1, "max": 2, "icon": "fan"},
	{"id": "pierce", "name": "穿甲弹", "desc": "子弹可多穿透 1 个敌人", "rarity": 0, "max": 3, "icon": "arrow"},
	{"id": "explosive", "name": "爆裂弹", "desc": "子弹命中时产生小范围爆炸", "rarity": 1, "max": 2, "icon": "bomb"},
	{"id": "homing", "name": "追踪弹", "desc": "子弹会自动追踪附近敌人", "rarity": 1, "max": 1, "icon": "target"},
	{"id": "chain", "name": "弹射闪电", "desc": "命中后弹射到附近 1 个敌人", "rarity": 1, "max": 2, "icon": "chain"},
	{"id": "ignite", "name": "火焰附魔", "desc": "攻击附带灼烧效果", "rarity": 1, "max": 1, "icon": "fire"},
	{"id": "frost", "name": "冰霜附魔", "desc": "攻击减速敌人，叠满可冻结", "rarity": 1, "max": 1, "icon": "ice"},
	{"id": "shock", "name": "雷电附魔", "desc": "攻击有概率触发连锁闪电", "rarity": 1, "max": 1, "icon": "zap"},
	{"id": "swift", "name": "疾风之靴", "desc": "移速 +10%，闪避冷却 -15%", "rarity": 0, "max": 3, "icon": "boot"},
	{"id": "vigor", "name": "强健体魄", "desc": "生命上限 +25，并回复 25 生命", "rarity": 0, "max": 3, "icon": "heart"},
	{"id": "vampire", "name": "生命汲取", "desc": "击杀敌人回复 3 点生命", "rarity": 0, "max": 3, "icon": "drop"},
	{"id": "pet", "name": "幼龙成长", "desc": "小焰伤害 +35%，攻速 +12%", "rarity": 0, "max": 3, "icon": "dragon"},
	{"id": "skill", "name": "混沌核心", "desc": "脉冲冷却 -20%，范围 +15%", "rarity": 0, "max": 3, "icon": "pulse"},
	{"id": "luck", "name": "幸运星", "desc": "掉落率 +12%，回复量 +4", "rarity": 0, "max": 2, "icon": "star"},
	{"id": "dashboom", "name": "冲刺冲击", "desc": "冲刺穿过敌人时造成伤害", "rarity": 1, "max": 1, "icon": "dash"}
]

# ---------- UI geometry (shared with hud.gd) ----------
var btn_start := Rect2(460.0, 512.0, 360.0, 92.0)
var btn_sound := Vector2(1228.0, 40.0)
var btn_pause := Rect2(1204.0, 14.0, 52.0, 52.0)
var btn_replay := Rect2(470.0, 444.0, 340.0, 72.0)
var btn_title := Rect2(470.0, 532.0, 340.0, 56.0)
var btn_resume := Rect2(470.0, 356.0, 340.0, 72.0)
var panel_result := Rect2(320.0, 120.0, 640.0, 500.0)
var panel_pause := Rect2(420.0, 170.0, 440.0, 450.0)

# ---------- node refs ----------
var world_root: Node2D
var world_view: Node2D
var hud: Node2D

# ---------- state ----------
var state: int = State.TITLE
var touch_mode := false
var elapsed := 0.0
var run_time := 0.0
var title_t := 0.0
var hitstop := 0.0
var shake_amt := 0.0
var shake_t := 0.0
var game_speed := 1.0
var hurt_flash := 0.0
var banner := ""
var banner_t := 0.0
var banner_sub := ""

# ---------- player ----------
var p_pos := Vector2(640.0, 380.0)
var p_hp := 100.0
var p_max_hp := 100.0
var p_speed := 290.0
var p_invuln := 0.0
var p_aim := Vector2.RIGHT
var p_dash_t := 0.0
var p_dash_cd := 0.0
var p_dash_cd_max := 0.85
var p_dash_dir := Vector2.RIGHT
var p_skill_cd := 0.0
var p_skill_cd_max := 7.0
var p_switch_cd := 0.0
var p_fire_cd := 0.0
var p_walk := 0.0
var p_moving := false
var trail: Array = []
var dash_hit: Array = []
var weapon_index := 0
var element_index := 0
var dash_boom := false

# ---------- derived modifiers ----------
var up_stacks := {}
var dmg_mult := 1.0
var rate_mult := 1.0
var extra_shots := 0
var pierce_extra := 0
var explosive_lv := 0
var homing_lv := 0
var chain_lv := 0
var ignite_lv := 0
var frost_lv := 0
var shock_lv := 0
var vampire_heal := 0.0
var pet_dmg_mult := 1.0
var pet_rate_mult := 1.0
var skill_size_mult := 1.0
var drop_bonus := 0.0
var heal_bonus := 0.0

# ---------- input ----------
var joy_active := false
var joy_id := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var aim_active := false
var aim_id := -1
var aim_origin := Vector2.ZERO
var aim_vec := Vector2.ZERO
var touch_buttons: Array = []
var btn_flash := {}

# ---------- entities ----------
var bullets: Array = []
var enemies: Array = []
var enemy_bullets: Array = []
var particles: Array = []
var rings: Array = []
var texts: Array = []
var bolts: Array = []
var pickups: Array = []
var telegraphs: Array = []
var barrels: Array = []
var crates: Array = []
var spawn_queue: Array = []
var spawn_timer := 0.0
var boss = null
var pet := {"pos": Vector2(600.0, 400.0), "angle": 0.0, "cd": 0.5, "anim": 0.0}
var next_id := 1

# ---------- run stats ----------
var wave_num := 0
var kills := 0
var score := 0
var wave_clear_delay := -1.0
var wave_cleared_show := 0.0

# ---------- upgrade cards ----------
var cards: Array = []
var card_t := 0.0
var card_chosen := -1

# ---------- autotest ----------
var test_mode := false
var test_dir := ""
var test_t := 0.0
var test_step := 0
var test_flags := {}

signal request_quit


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == State.PLAY:
			_pause()
		elif state == State.PAUSE:
			state = State.PLAY
		elif state == State.UPGRADE:
			pass
		elif state == State.TITLE:
			get_tree().quit()
		else:
			_to_title()


func _ready() -> void:
	touch_mode = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	touch_buttons = [
		{"action": "dash", "center": Vector2(1186.0, 622.0), "r": 52.0, "label": "闪避"},
		{"action": "skill", "center": Vector2(1064.0, 650.0), "r": 48.0, "label": "脉冲"},
		{"action": "weapon", "center": Vector2(1214.0, 498.0), "r": 42.0, "label": "武器"},
		{"action": "element", "center": Vector2(1112.0, 516.0), "r": 40.0, "label": "元素"}
	]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autotest="):
			test_mode = true
			test_dir = a.substr(11)
	world_root = Node2D.new()
	world_root.name = "WorldRoot"
	add_child(world_root)
	var ground = load("res://scripts/ground.gd").new()
	ground.g = self
	world_root.add_child(ground)
	world_view = load("res://scripts/world_view.gd").new()
	world_view.g = self
	world_root.add_child(world_view)
	hud = load("res://scripts/hud.gd").new()
	hud.g = self
	add_child(hud)
	_reset_entities()
	_reset_player()


func _reset_player() -> void:
	p_pos = Vector2(640.0, 380.0)
	p_aim = Vector2.UP
	p_invuln = 0.0
	p_dash_t = 0.0
	p_dash_cd = 0.0
	p_skill_cd = 0.0
	p_switch_cd = 0.0
	p_fire_cd = 0.0
	p_walk = 0.0
	p_moving = false
	hurt_flash = 0.0
	trail.clear()
	dash_hit.clear()


func _reset_entities() -> void:
	bullets.clear()
	enemies.clear()
	enemy_bullets.clear()
	particles.clear()
	rings.clear()
	texts.clear()
	bolts.clear()
	pickups.clear()
	telegraphs.clear()
	spawn_queue.clear()
	boss = null
	pet = {"pos": Vector2(600.0, 400.0), "angle": 0.0, "cd": 0.5, "anim": 0.0}
	barrels.clear()
	for p in [Vector2(300.0, 220.0), Vector2(985.0, 215.0), Vector2(395.0, 560.0), Vector2(915.0, 560.0)]:
		barrels.append({"pos": p, "alive": true, "flash": 0.0})
	crates.clear()
	for p in [Vector2(180.0, 470.0), Vector2(1105.0, 410.0)]:
		crates.append({"pos": p, "alive": true, "flash": 0.0})
	spawn_timer = 0.0
	wave_clear_delay = -1.0
	wave_cleared_show = 0.0


# =====================================================================
#  STATE TRANSITIONS
# =====================================================================

func _to_title() -> void:
	state = State.TITLE
	_reset_entities()
	_reset_player()
	up_stacks.clear()
	_recalc()
	p_hp = 100.0
	p_max_hp = 100.0
	weapon_index = 0
	element_index = 0
	wave_num = 0
	kills = 0
	score = 0
	banner_t = 0.0
	joy_active = false
	joy_vec = Vector2.ZERO
	aim_active = false
	aim_vec = Vector2.ZERO


func _start_run() -> void:
	state = State.PLAY
	_reset_entities()
	_reset_player()
	up_stacks.clear()
	_recalc()
	p_hp = p_max_hp
	weapon_index = 0
	element_index = 0
	wave_num = 0
	kills = 0
	score = 0
	run_time = 0.0
	shake_amt = 0.0
	hurt_flash = 0.0
	joy_active = false
	joy_vec = Vector2.ZERO
	aim_active = false
	aim_vec = Vector2.ZERO
	Sfx.play("click")
	_next_wave()


func _wave_plan(n: int) -> Array:
	match n:
		1: return [["slime", 4, false], ["bat", 2, false]]
		2: return [["slime", 5, false], ["caster", 2, false]]
		3: return [["slime", 4, false], ["bat", 3, false], ["brute", 1, false]]
		4: return [["slime", 4, false], ["caster", 3, false], ["brute", 2, false]]
		5: return [["slime", 5, false], ["bat", 4, false], ["caster", 2, false], ["brute", 1, false], ["brute", 1, true]]
	return []


func _next_wave() -> void:
	wave_num += 1
	spawn_queue.clear()
	if wave_num <= 5:
		var plan := _wave_plan(wave_num)
		# interleave spawns so enemy types mix
		var pools: Array = []
		for item in plan:
			for i in range(int(item[1])):
				pools.append([item[0], item[2]])
		var idx := 0
		while pools.size() > 0:
			idx = (idx + 3) % pools.size()
			var pick = pools.pop_at(idx)
			spawn_queue.append({"type": pick[0], "elite": pick[1]})
		spawn_timer = 0.35
		banner = "第 %d 波" % wave_num
		banner_sub = "清除全部敌人"
		banner_t = 2.0
		Sfx.play("wave", 1.0, -5.0)
	else:
		banner = "熔核巨人"
		banner_sub = "冰霜可以加速它冷却！"
		banner_t = 2.6
		_spawn_boss()


func _spawn_boss() -> void:
	var bp := Vector2(640.0, 200.0)
	boss = {
		"pos": bp, "hp": 900.0, "max_hp": 900.0, "r": 56.0, "phase": 1,
		"flash": 0.0, "anim": 0.0, "cool": 0.0, "stun": 0.0,
		"ring_cd": 1.4, "burst_cd": 1.0, "summon_cd": 4.0, "lava_cd": 3.0,
		"spawn": 1.0, "hurt_text": 0.0
	}
	rings.append({"pos": bp, "r0": 20.0, "r1": 180.0, "life": 0.6, "max_life": 0.6, "color": Color(1.0, 0.5, 0.2, 0.8), "width": 10.0})
	shake(14.0)
	Sfx.play("boss_roar", 0.9, -2.0)


func _get_state_name() -> String:
	return State.keys()[state]


# =====================================================================
#  INPUT
# =====================================================================

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
		return
	if event is InputEventScreenDrag:
		_touch_drag(event.index, event.position)
		return
	if touch_mode:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_ui_click(event.position)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key_down(event.keycode)


func _key_down(code: int) -> void:
	match state:
		State.TITLE:
			if code == KEY_ENTER or code == KEY_SPACE or code == KEY_KP_ENTER:
				_start_run()
		State.PLAY:
			match code:
				KEY_1: _switch_weapon(0)
				KEY_2: _switch_weapon(1)
				KEY_3: _switch_weapon(2)
				KEY_Q, KEY_TAB: _cycle_element()
				KEY_E, KEY_SHIFT: _do_dash()
				KEY_R, KEY_F: _do_skill()
				KEY_ESCAPE, KEY_P: _pause()
		State.UPGRADE:
			if card_chosen < 0:
				if code == KEY_1: _choose_card(0)
				elif code == KEY_2: _choose_card(1)
				elif code == KEY_3: _choose_card(2)
		State.PAUSE:
			if code == KEY_ESCAPE or code == KEY_P:
				state = State.PLAY
			elif code == KEY_ENTER:
				_start_run()
		State.VICTORY, State.DEFEAT:
			if code == KEY_ENTER or code == KEY_SPACE or code == KEY_KP_ENTER:
				_start_run()
			elif code == KEY_ESCAPE:
				_to_title()


func _pause() -> void:
	if state != State.PLAY:
		return
	state = State.PAUSE
	joy_active = false
	joy_vec = Vector2.ZERO
	aim_active = false
	aim_vec = Vector2.ZERO
	Sfx.play("click")


func _ui_click(pos: Vector2) -> void:
	match state:
		State.TITLE:
			if btn_start.has_point(pos):
				_start_run()
			elif pos.distance_to(btn_sound) <= 30.0:
				Sfx.toggle()
				Sfx.play("click")
		State.UPGRADE:
			if card_chosen < 0:
				for i in range(cards.size()):
					if _card_rect(i).has_point(pos):
						_choose_card(i)
						break
		State.PAUSE:
			if btn_resume.has_point(pos):
				state = State.PLAY
				Sfx.play("click")
			elif btn_replay.has_point(pos):
				_start_run()
			elif btn_title.has_point(pos):
				_to_title()
				Sfx.play("click")
		State.VICTORY, State.DEFEAT:
			if btn_replay.has_point(pos):
				_start_run()
			elif btn_title.has_point(pos):
				_to_title()
				Sfx.play("click")
		State.PLAY:
			if btn_pause.has_point(pos):
				_pause()
		_:
			pass


func _touch_down(index: int, pos: Vector2) -> void:
	# UI states
	if state != State.PLAY:
		_ui_click(pos)
		return
	# pause button
	if btn_pause.has_point(pos):
		_pause()
		return
	# action buttons
	for b in touch_buttons:
		if pos.distance_to(b.center) <= b.r * 1.12:
			btn_flash[b.action] = 0.16
			match b.action:
				"dash": _do_dash()
				"skill": _do_skill()
				"weapon": _switch_weapon((weapon_index + 1) % WEAPONS.size())
				"element": _cycle_element()
			return
	if pos.x < 600.0:
		joy_active = true
		joy_id = index
		joy_origin = pos
		joy_vec = Vector2.ZERO
	else:
		aim_active = true
		aim_id = index
		aim_origin = pos
		aim_vec = Vector2.ZERO


func _touch_drag(index: int, pos: Vector2) -> void:
	if index == joy_id and joy_active:
		var v := (pos - joy_origin) / 68.0
		if v.length() > 1.0:
			v = v.normalized()
		joy_vec = v
	elif index == aim_id and aim_active:
		var v := (pos - aim_origin) / 56.0
		if v.length() > 1.0:
			v = v.normalized()
		aim_vec = v


func _touch_up(index: int) -> void:
	if index == joy_id:
		joy_active = false
		joy_id = -1
		joy_vec = Vector2.ZERO
	elif index == aim_id:
		aim_active = false
		aim_id = -1
		aim_vec = Vector2.ZERO


func _move_input() -> Vector2:
	if touch_mode:
		return joy_vec
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _fire_input() -> bool:
	if touch_mode:
		return aim_active
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_key_pressed(KEY_SPACE)


func _nearest_enemy(pos: Vector2, skip: int = -1, max_dist: float = 99999.0):
	var best = null
	var best_d := max_dist
	for e in enemies:
		if e.id == skip:
			continue
		var d: float = pos.distance_to(e.pos)
		if d < best_d:
			best_d = d
			best = e
	if boss != null and boss.spawn <= 0.0:
		var bd: float = pos.distance_to(boss.pos)
		if bd < best_d:
			best_d = bd
			best = {"pos": boss.pos, "r": boss.r, "is_boss": true}
	return best


func _auto_aim_dir() -> Vector2:
	var t = _nearest_enemy(p_pos, -1, 700.0)
	if t != null:
		return p_pos.direction_to(t.pos)
	if p_aim.length() > 0.1:
		return p_aim
	return Vector2.RIGHT


# =====================================================================
#  MAIN LOOP
# =====================================================================

func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	title_t += delta
	_update_shake(delta)
	for k in btn_flash.keys():
		btn_flash[k] = maxf(0.0, float(btn_flash[k]) - delta)
	if test_mode:
		_test_tick(delta)
	if state != State.PLAY:
		if state == State.UPGRADE:
			card_t += delta
		if state == State.TITLE or state == State.VICTORY or state == State.DEFEAT:
			_update_particles(delta * 0.6)
		return
	if hitstop > 0.0:
		hitstop -= delta
		return
	var dt := delta
	elapsed += dt
	run_time += dt
	if banner_t > 0.0:
		banner_t -= dt
	hurt_flash = maxf(0.0, hurt_flash - dt)
	p_invuln = maxf(0.0, p_invuln - dt)
	p_dash_cd = maxf(0.0, p_dash_cd - dt)
	p_skill_cd = maxf(0.0, p_skill_cd - dt)
	p_switch_cd = maxf(0.0, p_switch_cd - dt)
	p_fire_cd = maxf(0.0, p_fire_cd - dt)
	wave_cleared_show = maxf(0.0, wave_cleared_show - dt)

	_update_player(dt)
	_update_pet(dt)
	_update_fire(dt)
	_update_bullets(dt)
	_update_enemies(dt)
	_update_enemy_bullets(dt)
	_update_boss(dt)
	_update_pickups(dt)
	_update_telegraphs(dt)
	_update_fx(dt)
	_update_spawner(dt)
	_update_wave_flow(dt)


func shake(amount: float) -> void:
	shake_amt = maxf(shake_amt, amount)
	shake_t = 0.2


func _update_shake(delta: float) -> void:
	if shake_amt > 0.05:
		shake_amt = maxf(0.0, shake_amt - delta * 42.0)
		var off := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amt
		world_root.position = off
	else:
		shake_amt = 0.0
		world_root.position = Vector2.ZERO


# =====================================================================
#  PLAYER
# =====================================================================

func _update_player(delta: float) -> void:
	var mv := _move_input()
	p_moving = mv.length() > 0.15
	if p_moving:
		p_walk += delta * (8.0 + mv.length() * 4.0)
	# aim
	if touch_mode:
		if aim_active and aim_vec.length() > 0.28:
			p_aim = aim_vec.normalized()
		elif aim_active or _nearest_enemy(p_pos, -1, 700.0) != null:
			p_aim = p_aim.slerp(_auto_aim_dir(), minf(1.0, delta * 16.0)).normalized()
	else:
		var m := get_global_mouse_position() - p_pos
		if m.length() > 4.0:
			p_aim = m.normalized()
	# movement
	if p_dash_t > 0.0:
		p_dash_t -= delta
		p_pos += p_dash_dir * 820.0 * delta
		trail.append({"pos": p_pos, "life": 0.22, "max_life": 0.22})
		if dash_boom:
			for i in range(enemies.size() - 1, -1, -1):
				var e = enemies[i]
				if not dash_hit.has(e.id) and p_pos.distance_to(e.pos) < e.r + 30.0:
					dash_hit.append(e.id)
					_hit_enemy(i, 28.0 * dmg_mult, element_index, p_dash_dir, false)
	else:
		p_pos += mv * p_speed * delta
	p_pos.x = clampf(p_pos.x, ARENA.position.x + 24.0, ARENA.end.x - 24.0)
	p_pos.y = clampf(p_pos.y, ARENA.position.y + 24.0, ARENA.end.y - 24.0)
	# pet follows
	if p_invuln <= 0.0 and p_hp > 0.0:
		pass


func _do_dash() -> void:
	if state != State.PLAY or p_dash_cd > 0.0 or p_dash_t > 0.0:
		return
	var dirv := _move_input()
	if dirv.length() < 0.2:
		dirv = p_aim
	p_dash_dir = dirv.normalized()
	p_dash_t = 0.16
	p_dash_cd = p_dash_cd_max
	p_invuln = maxf(p_invuln, 0.36)
	dash_hit.clear()
	Sfx.play("dash", randf_range(0.95, 1.1), -6.0)
	_puff(p_pos, Color(0.6, 0.9, 1.0, 0.9), 8, 120.0, 5.0)


func _do_skill() -> void:
	if state != State.PLAY or p_skill_cd > 0.0:
		return
	p_skill_cd = p_skill_cd_max
	var radius := 185.0 * skill_size_mult
	Sfx.play("pulse", randf_range(0.95, 1.05), -3.0)
	shake(8.0)
	rings.append({"pos": p_pos, "r0": 20.0, "r1": radius, "life": 0.35, "max_life": 0.35, "color": Color(0.55, 0.85, 1.0, 0.95), "width": 12.0})
	rings.append({"pos": p_pos, "r0": 10.0, "r1": radius * 0.7, "life": 0.45, "max_life": 0.45, "color": Color(1.0, 0.9, 0.6, 0.6), "width": 6.0})
	_puff(p_pos, Color(0.6, 0.86, 1.0), 22, 320.0, 6.0)
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if e.pos.distance_to(p_pos) < radius + e.r:
			var dirv: Vector2 = p_pos.direction_to(e.pos)
			_hit_enemy(i, 45.0 * dmg_mult, element_index, dirv, true)
	if boss != null and boss.pos.distance_to(p_pos) < radius + boss.r + 20.0:
		_damage_boss(55.0 * dmg_mult, element_index)
	_ftext(p_pos + Vector2(0, -40), "混沌脉冲！", Color(0.7, 0.92, 1.0), 24, 0.7)


func _switch_weapon(i: int) -> void:
	if state != State.PLAY or i == weapon_index or p_switch_cd > 0.0:
		return
	weapon_index = i
	p_switch_cd = 0.22
	p_fire_cd = maxf(p_fire_cd, 0.08)
	Sfx.play("click", 1.3, -10.0)
	_ftext(p_pos + Vector2(0, -36), WEAPONS[i].name, Color(1.0, 0.92, 0.66), 18, 0.7)


func _cycle_element() -> void:
	if state != State.PLAY:
		return
	element_index = (element_index + 1) % ELEMENTS.size()
	Sfx.play("click", 1.1, -10.0)
	_ftext(p_pos + Vector2(0, -36), "元素：" + ELEMENTS[element_index], ELEM_COLORS[element_index], 18, 0.7)


func _update_fire(delta: float) -> void:
	if not _fire_input() or p_fire_cd > 0.0:
		return
	var w: Dictionary = WEAPONS[weapon_index]
	var interval: float = float(w.interval) * rate_mult
	var dmg: float = float(w.dmg) * dmg_mult
	var count: int = int(w.count) + extra_shots
	var spread: float = maxf(0.06, float(w.spread) + (count - int(w.count)) * 0.14)
	var speed: float = w.speed
	var bullet_r: float = w.radius
	var life: float = w.life
	p_fire_cd = interval
	var base_angle := p_aim.angle()
	for i in range(count):
		var ang := base_angle
		if count > 1:
			ang += lerpf(-spread * 0.5, spread * 0.5, float(i) / float(count - 1))
		elif float(w.spread) > 0.08:
			ang += randf_range(-float(w.spread), float(w.spread))
		var dirv := Vector2.from_angle(ang)
		bullets.append({
			"pos": p_pos + dirv * 24.0, "vel": dirv * speed, "dmg": dmg, "life": life, "r": bullet_r,
			"elem": element_index, "pierce": pierce_extra, "hit": [], "splash": float(w.splash),
			"homing": homing_lv > 0, "bounces": chain_lv, "weapon": weapon_index, "trail": p_pos + dirv * 24.0
		})
	# muzzle fx
	var muzzle := p_pos + p_aim * 26.0
	if weapon_index == 0:
		_puff(muzzle, Color(1.0, 0.9, 0.62), 3, 90.0, 4.0)
		Sfx.play("shoot_pistol", randf_range(0.95, 1.08), -8.0)
		shake(1.5)
	elif weapon_index == 1:
		_puff(muzzle, Color(1.0, 0.72, 0.36), 9, 190.0, 5.0)
		Sfx.play("shoot_shotgun", randf_range(0.94, 1.06), -4.0)
		shake(4.0)
	else:
		_puff(muzzle, ELEM_COLORS[element_index], 6, 130.0, 5.5)
		Sfx.play("shoot_staff", randf_range(0.95, 1.06), -5.0)
		shake(2.5)
	p_pos -= p_aim * 1.5
	# keep player inside arena after recoil
	p_pos.x = clampf(p_pos.x, ARENA.position.x + 24.0, ARENA.end.x - 24.0)
	p_pos.y = clampf(p_pos.y, ARENA.position.y + 24.0, ARENA.end.y - 24.0)


# =====================================================================
#  PET
# =====================================================================

func _update_pet(delta: float) -> void:
	pet.anim += delta
	pet.angle += delta * 1.9
	var target := p_pos + Vector2(cos(pet.angle) * 54.0, sin(pet.angle * 1.3) * 38.0 - 4.0)
	pet.pos = pet.pos.lerp(target, minf(1.0, delta * 6.0))
	if pet.cd > 0.0:
		pet.cd -= delta
	elif enemies.size() > 0 or (boss != null and boss.spawn <= 0.0):
		var t = _nearest_enemy(pet.pos, -1, 420.0)
		if t != null:
			var dirv: Vector2 = pet.pos.direction_to(t.pos)
			bullets.append({
				"pos": pet.pos + dirv * 12.0, "vel": dirv * 500.0, "dmg": 9.0 * pet_dmg_mult, "life": 1.0, "r": 6.0,
				"elem": 1, "pierce": 0, "hit": [], "splash": 0.0, "homing": true, "bounces": 0, "weapon": 3, "trail": pet.pos
			})
			pet.cd = 1.1 * pet_rate_mult
			_puff(pet.pos + dirv * 12.0, Color(1.0, 0.55, 0.2), 3, 70.0, 4.0)


# =====================================================================
#  BULLETS
# =====================================================================

func _update_bullets(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		var prev: Vector2 = b.pos
		if b.homing:
			var t = _nearest_enemy(b.pos, -1, 240.0)
			if t != null:
				var want: Vector2 = b.pos.direction_to(t.pos) * b.vel.length()
				b.vel = b.vel.lerp(want, minf(1.0, delta * 5.5))
		b.pos += b.vel * delta
		b.trail = prev
		b.life -= delta
		var removed: bool = b.life <= 0.0 or b.pos.x < ARENA.position.x - 10.0 or b.pos.x > ARENA.end.x + 10.0 or b.pos.y < ARENA.position.y - 10.0 or b.pos.y > ARENA.end.y + 10.0
		# enemies
		if not removed:
			for j in range(enemies.size() - 1, -1, -1):
				var e = enemies[j]
				if b.hit.has(e.id):
					continue
				if b.pos.distance_to(e.pos) < e.r + b.r:
					b.hit.append(e.id)
					var handled: bool = _bullet_hit_target(b, e.pos, e)
					if handled:
						removed = true
					elif b.pierce > 0:
						b.pierce -= 1
					else:
						removed = true
					break
		# boss
		if not removed and boss != null and boss.spawn <= 0.0:
			if b.pos.distance_to(boss.pos) < boss.r + b.r:
				_damage_boss(b.dmg, b.elem)
				_bullet_after_hit(b, boss.pos, null)
				removed = true
		# barrels
		if not removed:
			for k in range(barrels.size() - 1, -1, -1):
				var br = barrels[k]
				if br.alive and b.pos.distance_to(br.pos) < 19.0 + b.r:
					_explode_barrel(k)
					removed = true
					break
		# crates
		if not removed:
			for k in range(crates.size() - 1, -1, -1):
				var cr = crates[k]
				if cr.alive and b.pos.distance_to(cr.pos) < 19.0 + b.r:
					_break_crate(k)
					removed = true
					break
		# water conduction
		if not removed and b.elem == 3 and WATER.has_point(b.pos):
			_conduct_water(b.pos)
			removed = true
		if removed:
			bullets.remove_at(i)
		else:
			bullets[i] = b


func _bullet_hit_target(b: Dictionary, hit_pos: Vector2, e) -> bool:
	# returns true if bullet should stop
	var dirv: Vector2 = b.vel.normalized()
	var elem: int = b.elem
	var dmg: float = b.dmg
	if e != null:
		var idx := enemies.find(e)
		if idx < 0:
			return true
		_hit_enemy(idx, dmg, elem, dirv, false)
	return _bullet_after_hit(b, hit_pos, e)


func _bullet_after_hit(b: Dictionary, hit_pos: Vector2, e) -> bool:
	# returns true if bullet stops
	var stop: bool = b.pierce <= 0
	# splash / explosive
	if b.splash > 0.0 or explosive_lv > 0:
		var rad: float = maxf(b.splash, 46.0 + 16.0 * explosive_lv)
		var sdmg: float = b.dmg * (0.55 if b.splash > 0.0 else 0.5 + 0.2 * (explosive_lv - 1))
		_area_damage(hit_pos, rad, sdmg, b.elem, e)
		rings.append({"pos": hit_pos, "r0": 8.0, "r1": rad, "life": 0.22, "max_life": 0.22, "color": _elem_color(b.elem, 0.75), "width": 6.0})
		_puff(hit_pos, _elem_color(b.elem, 1.0), 8, 200.0, 5.0)
		if explosive_lv > 0:
			Sfx.play("explosion", randf_range(1.2, 1.5), -12.0)
			shake(3.0)
		stop = true
	# chain / bounce
	var bounces: int = b.bounces
	if bounces > 0:
		var t = _nearest_enemy(hit_pos, -1, 170.0)
		if t != null and not t.has("is_boss"):
			var target_pos: Vector2 = t.pos
			var dirv2: Vector2 = hit_pos.direction_to(target_pos)
			b.dmg = b.dmg * 0.65
			b.bounces = bounces - 1
			b.hit = [t.id]
			b.vel = dirv2 * b.vel.length()
			b.pos = hit_pos
			b.pierce = maxi(b.pierce, 0)
			_bolt(hit_pos, target_pos, Color(0.8, 0.78, 1.0))
			Sfx.play("lightning", randf_range(1.1, 1.3), -12.0)
			return false
	return stop


func _area_damage(pos: Vector2, radius: float, dmg: float, elem: int, skip) -> void:
	var skip_id: int = -1
	if skip != null:
		skip_id = skip.id
	for j in range(enemies.size() - 1, -1, -1):
		if j >= enemies.size():
			continue
		var e = enemies[j]
		if e.id == skip_id:
			continue
		if e.pos.distance_to(pos) < radius + e.r:
			var dirv: Vector2 = pos.direction_to(e.pos)
			_hit_enemy(j, dmg, elem, dirv, false, true)
	if boss != null and boss.spawn <= 0.0 and boss.pos.distance_to(pos) < radius + boss.r:
		_damage_boss(dmg * 0.8, elem)


func _elem_color(elem: int, alpha: float = 1.0) -> Color:
	var c: Color = ELEM_COLORS[clampi(elem, 0, 3)]
	return Color(c.r, c.g, c.b, alpha)


func _conduct_water(pos: Vector2) -> void:
	_puff(pos, Color(0.6, 0.9, 1.0), 14, 180.0, 6.0)
	rings.append({"pos": pos, "r0": 10.0, "r1": 125.0, "life": 0.35, "max_life": 0.35, "color": Color(0.7, 0.92, 1.0, 0.9), "width": 8.0})
	shake(5.0)
	Sfx.play("lightning", 0.9, -5.0)
	for j in range(enemies.size() - 1, -1, -1):
		var e = enemies[j]
		if e.pos.distance_to(pos) < 125.0 + e.r:
			_bolt(pos, e.pos, Color(0.85, 0.9, 1.0))
			_hit_enemy(j, 26.0 * dmg_mult, 3, pos.direction_to(e.pos), false)
	if boss != null and boss.spawn <= 0.0 and boss.pos.distance_to(pos) < 140.0 + boss.r:
		_bolt(pos, boss.pos, Color(0.85, 0.9, 1.0))
		_damage_boss(30.0 * dmg_mult, 3)
	_ftext(pos + Vector2(0, -30), "水域导电！", Color(0.7, 0.92, 1.0), 22, 0.8)


func _explode_barrel(k: int) -> void:
	var br = barrels[k]
	if not br.alive:
		return
	br.alive = false
	var pos: Vector2 = br.pos
	shake(11.0)
	Sfx.play("explosion", randf_range(0.92, 1.05), -2.0)
	rings.append({"pos": pos, "r0": 12.0, "r1": 118.0, "life": 0.3, "max_life": 0.3, "color": Color(1.0, 0.6, 0.25, 0.9), "width": 12.0})
	_puff(pos, Color(1.0, 0.5, 0.2), 22, 300.0, 8.0)
	_puff(pos, Color(0.4, 0.36, 0.36), 10, 120.0, 10.0)
	for j in range(enemies.size() - 1, -1, -1):
		var e = enemies[j]
		if e.pos.distance_to(pos) < 112.0 + e.r:
			_hit_enemy(j, 48.0 * dmg_mult, 1, pos.direction_to(e.pos), true)
	if boss != null and boss.spawn <= 0.0 and boss.pos.distance_to(pos) < 118.0 + boss.r:
		_damage_boss(45.0 * dmg_mult, 1)
	for k2 in range(barrels.size()):
		if barrels[k2].alive and barrels[k2].pos.distance_to(pos) < 115.0:
			_explode_barrel(k2)
	for k2 in range(crates.size()):
		if crates[k2].alive and crates[k2].pos.distance_to(pos) < 100.0:
			_break_crate(k2)


func _break_crate(k: int) -> void:
	var cr = crates[k]
	if not cr.alive:
		return
	cr.alive = false
	_puff(cr.pos, Color(0.8, 0.62, 0.36), 12, 180.0, 6.0)
	Sfx.play("hit", 0.7, -8.0)
	if randf() < 0.55:
		_drop_heart(cr.pos)


# =====================================================================
#  ENEMIES
# =====================================================================

func _make_enemy(type: String, pos: Vector2, elite: bool) -> Dictionary:
	var e := {
		"id": next_id, "type": type, "pos": pos, "hp": 30.0, "max_hp": 30.0, "r": 16.0, "speed": 90.0,
		"dmg": 9.0, "elite": elite, "flash": 0.0, "burn": 0.0, "slow": 0.0, "freeze": 0.0, "shock": 0.0,
		"atk_cd": randf_range(0.8, 1.8), "anim": randf() * 10.0, "kb": Vector2.ZERO, "spawn": 0.35, "score": 10
	}
	next_id += 1
	match type:
		"slime":
			e.hp = 34.0; e.r = 17.0; e.speed = randf_range(82.0, 104.0); e.dmg = 9.0; e.score = 10
		"bat":
			e.hp = 18.0; e.r = 12.0; e.speed = randf_range(140.0, 168.0); e.dmg = 7.0; e.score = 8
		"caster":
			e.hp = 30.0; e.r = 16.0; e.speed = 74.0; e.dmg = 8.0; e.score = 15
		"brute":
			e.hp = 120.0; e.r = 25.0; e.speed = 56.0; e.dmg = 16.0; e.score = 30
	if elite:
		e.max_hp = float(e.max_hp) * 1.8
		e.hp = e.max_hp
		e.r = float(e.r) * 1.28
		e.speed = float(e.speed) * 0.92
		e.dmg = float(e.dmg) * 1.25
		e.score = int(e.score) * 2
	return e


func _spawn_point() -> Vector2:
	for attempt in 12:
		var side := randi() % 4
		var p := Vector2.ZERO
		match side:
			0: p = Vector2(randf_range(ARENA.position.x + 60.0, ARENA.end.x - 60.0), ARENA.position.y + 46.0)
			1: p = Vector2(ARENA.end.x - 46.0, randf_range(ARENA.position.y + 60.0, ARENA.end.y - 60.0))
			2: p = Vector2(randf_range(ARENA.position.x + 60.0, ARENA.end.x - 60.0), ARENA.end.y - 46.0)
			_: p = Vector2(ARENA.position.x + 46.0, randf_range(ARENA.position.y + 60.0, ARENA.end.y - 60.0))
		if p.distance_to(p_pos) > 190.0 and not WATER.grow(20.0).has_point(p):
			return p
	return Vector2(ARENA.position.x + 60.0, ARENA.position.y + 60.0)


func _update_spawner(delta: float) -> void:
	if spawn_queue.is_empty():
		return
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		var item = spawn_queue.pop_front()
		var pos := _spawn_point()
		telegraphs.append({"pos": pos, "r": 30.0 if not item.elite else 40.0, "t": 0.0, "max_t": 0.5, "kind": "spawn", "enemy": item})
		spawn_timer = 0.34 if wave_num < 4 else 0.3


func _update_telegraphs(delta: float) -> void:
	for i in range(telegraphs.size() - 1, -1, -1):
		var t = telegraphs[i]
		t.t += delta
		if t.t >= t.max_t:
			if t.kind == "spawn":
				var item = t.enemy
				enemies.append(_make_enemy(item.type, t.pos, item.elite))
				_puff(t.pos, Color(0.85, 0.8, 1.0, 0.9), 8, 140.0, 5.0)
			elif t.kind == "lava":
				_lava_burst(t.pos, t.r)
			telegraphs.remove_at(i)


func _lava_burst(pos: Vector2, radius: float) -> void:
	Sfx.play("explosion", 1.3, -10.0)
	shake(6.0)
	rings.append({"pos": pos, "r0": 12.0, "r1": radius, "life": 0.28, "max_life": 0.28, "color": Color(1.0, 0.55, 0.2, 0.95), "width": 10.0})
	_puff(pos, Color(1.0, 0.55, 0.2), 16, 220.0, 7.0)
	if p_pos.distance_to(pos) < radius + PLAYER_R * 0.6:
		_hurt_player(16.0)


func _update_enemies(delta: float) -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var e = enemies[i]
		if e.pos.y < -50.0:
			pass
		e.flash = maxf(0.0, e.flash - delta)
		e.anim += delta
		e.spawn = maxf(0.0, e.spawn - delta)
		# status
		if e.burn > 0.0:
			e.burn -= delta
			e.hp -= 6.0 * dmg_mult * delta
			if randf() < delta * 8.0:
				_puff(e.pos + Vector2(randf_range(-10, 10), randf_range(-14, 0)), Color(1.0, 0.5, 0.2, 0.9), 1, 40.0, 4.0)
		if e.slow > 0.0:
			e.slow -= delta
		if e.freeze > 0.0:
			e.freeze -= delta
		if e.shock > 0.0:
			e.shock -= delta
		if e.hp <= 0.0:
			_kill_enemy(i)
			continue
		if e.spawn > 0.0:
			enemies[i] = e
			continue
		var spd: float = e.speed
		if e.freeze > 0.0:
			spd = 0.0
		elif e.slow > 0.0:
			spd *= 0.6
		var to_p: Vector2 = p_pos - e.pos
		var dist: float = to_p.length()
		var dirv := Vector2.ZERO
		if dist > 0.01:
			dirv = to_p / dist
		match e.type:
			"slime":
				var hop: float = 0.55 + 0.75 * absf(sin(e.anim * 3.2))
				dirv = dirv.rotated(sin(e.anim * 1.7) * 0.35)
				e.pos += dirv * spd * hop * delta
				e.hop = hop
			"bat":
				var perp := Vector2(-dirv.y, dirv.x)
				e.pos += (dirv + perp * sin(e.anim * 6.0) * 0.75).normalized() * spd * delta
			"caster":
				if dist < 230.0:
					e.pos -= dirv * spd * delta
				elif dist > 340.0:
					e.pos += dirv * spd * delta
				else:
					e.pos += Vector2(-dirv.y, dirv.x) * sin(e.anim * 1.3) * spd * 0.5 * delta
				e.atk_cd -= delta
				if e.atk_cd <= 0.0 and dist < 480.0 and e.freeze <= 0.0:
					e.atk_cd = 1.9
					e.cast = 0.35
					var eb := {"pos": e.pos + dirv * 18.0, "vel": dirv * 265.0, "dmg": e.dmg, "life": 3.2, "r": 7.0, "color": Color(0.78, 0.5, 1.0), "anim": 0.0}
					enemy_bullets.append(eb)
					_puff(e.pos + dirv * 18.0, Color(0.78, 0.5, 1.0), 4, 80.0, 4.0)
			"brute":
				e.pos += dirv * spd * delta
		if e.has("kb"):
			e.pos += e.kb * delta
			e.kb = e.kb * maxf(0.0, 1.0 - delta * 8.0)
		e.pos.x = clampf(e.pos.x, ARENA.position.x + e.r, ARENA.end.x - e.r)
		e.pos.y = clampf(e.pos.y, ARENA.position.y + e.r, ARENA.end.y - e.r)
		# contact damage
		if e.freeze <= 0.0 and dist < e.r + PLAYER_R and p_invuln <= 0.0:
			_hurt_player(e.dmg)
			if dist > 0.01:
				e.kb = -dirv * 260.0
		enemies[i] = e
	# separation
	for i in range(enemies.size()):
		var a = enemies[i]
		for j in range(i + 1, enemies.size()):
			var b2 = enemies[j]
			var d: Vector2 = a.pos - b2.pos
			var l: float = d.length()
			var min_d: float = a.r + b2.r
			if l > 0.01 and l < min_d:
				var push: Vector2 = d / l * (min_d - l) * 0.5
				a.pos += push
				b2.pos -= push
		enemies[i] = a


func _hit_enemy(index: int, dmg: float, elem: int, dirv: Vector2, heavy: bool = false, silent_fx: bool = false) -> void:
	if index < 0 or index >= enemies.size():
		return
	var e = enemies[index]
	var final: float = dmg
	# elemental reaction bonuses
	if elem == 1 and (e.slow > 0.0 or e.freeze > 0.0):
		final *= 1.25
		_ftext(e.pos + Vector2(0, -e.r - 12.0), "融化", Color(1.0, 0.65, 0.3), 16, 0.6)
	elif elem == 2 and e.burn > 0.0:
		final *= 1.25
		_ftext(e.pos + Vector2(0, -e.r - 12.0), "熄灭", Color(0.65, 0.9, 1.0), 16, 0.6)
	# status application
	if ignite_lv > 0 or elem == 1:
		e.burn = maxf(e.burn, 2.2)
	if frost_lv > 0 or elem == 2:
		if e.slow > 0.3:
			e.freeze = maxf(e.freeze, 1.05)
			if randf() < 0.4:
				_ftext(e.pos + Vector2(0, -e.r - 24.0), "冻结!", Color(0.65, 0.92, 1.0), 16, 0.6)
		e.slow = maxf(e.slow, 1.7)
	if elem == 3:
		e.shock = maxf(e.shock, 1.2)
	# damage
	e.hp -= final
	e.flash = 0.1
	if e.freeze <= 0.0:
		e.kb = dirv * (240.0 if not heavy else 420.0)
	# feedback
	var col: Color = _elem_color(elem)
	_ftext(e.pos + Vector2(randf_range(-8, 8), -e.r - 6.0), str(int(round(final))), col, 20 if not heavy else 24, 0.55)
	if not silent_fx:
		_puff(e.pos, col, 4, 140.0, 4.0)
		Sfx.play("hit", randf_range(0.9, 1.15), -10.0)
	# shock enchant: chance for chain lightning
	if shock_lv > 0 and randf() < 0.3:
		var t = _nearest_enemy(e.pos, e.id, 170.0)
		if t != null and not t.has("is_boss"):
			var ti: int = enemies.find(t)
			if ti >= 0:
				_bolt(e.pos, t.pos, Color(0.82, 0.8, 1.0))
				Sfx.play("lightning", randf_range(1.0, 1.2), -12.0)
				_hit_enemy(ti, final * 0.5, 3, e.pos.direction_to(t.pos), false, true)
	if e.hp <= 0.0:
		_kill_enemy(index)
	else:
		enemies[index] = e


func _kill_enemy(index: int) -> void:
	if index < 0 or index >= enemies.size():
		return
	var e = enemies[index]
	enemies.remove_at(index)
	kills += 1
	score += int(e.score)
	var col: Color = Color(0.99, 0.55, 0.42)
	if e.elite:
		col = Color(1.0, 0.82, 0.35)
	match e.type:
		"slime": col = Color(0.47, 0.86, 0.37)
		"bat": col = Color(0.55, 0.42, 0.82)
		"caster": col = Color(0.68, 0.42, 0.9)
		"brute": col = Color(0.62, 0.57, 0.52)
	_puff(e.pos, col, 14 if not e.elite else 24, 220.0, 7.0)
	rings.append({"pos": e.pos, "r0": 6.0, "r1": e.r + 22.0, "life": 0.22, "max_life": 0.22, "color": Color(col.r, col.g, col.b, 0.8), "width": 5.0})
	Sfx.play("enemy_die", randf_range(0.9, 1.15), -8.0)
	if vampire_heal > 0.0:
		p_hp = minf(p_max_hp, p_hp + vampire_heal)
		_ftext(p_pos + Vector2(0, -30), "+%d" % int(vampire_heal), Color(0.5, 1.0, 0.6), 16, 0.5)
	var chance: float = 0.16 + drop_bonus + (0.25 if e.elite else 0.0)
	if randf() < chance:
		_drop_heart(e.pos)


func _drop_heart(pos: Vector2) -> void:
	pickups.append({"pos": pos, "vel": Vector2(randf_range(-40, 40), randf_range(-70, -30)), "life": 14.0, "anim": randf() * 6.0})


func _update_enemy_bullets(delta: float) -> void:
	for i in range(enemy_bullets.size() - 1, -1, -1):
		var b = enemy_bullets[i]
		b.pos += b.vel * delta
		b.life -= delta
		b.anim += delta
		if b.pos.distance_to(p_pos) < 16.0 + b.r and p_invuln <= 0.0:
			_hurt_player(b.dmg)
			b.life = 0.0
		if b.life <= 0.0 or not ARENA.grow(30.0).has_point(b.pos):
			_puff(b.pos, b.color, 4, 90.0, 4.0)
			enemy_bullets.remove_at(i)
		else:
			enemy_bullets[i] = b


func _hurt_player(dmg: float) -> void:
	if p_invuln > 0.0 or state != State.PLAY:
		return
	p_hp -= dmg
	p_invuln = 0.85
	hurt_flash = 1.0
	hitstop = 0.05
	shake(7.0)
	Sfx.play("hurt", randf_range(0.95, 1.05), -3.0)
	_puff(p_pos, Color(1.0, 0.35, 0.35), 10, 180.0, 6.0)
	_ftext(p_pos + Vector2(0, -34), "-%d" % int(dmg), Color(1.0, 0.45, 0.42), 22, 0.7)
	if p_hp <= 0.0:
		p_hp = 0.0
		_defeat()


func _defeat() -> void:
	state = State.DEFEAT
	Sfx.play("defeat", 1.0, -3.0)
	shake(14.0)
	_puff(p_pos, Color(0.5, 0.8, 1.0), 30, 300.0, 8.0)


# =====================================================================
#  BOSS
# =====================================================================

func _update_boss(delta: float) -> void:
	if boss == null:
		return
	boss.anim += delta
	boss.flash = maxf(0.0, boss.flash - delta)
	if boss.spawn > 0.0:
		boss.spawn -= delta
		return
	if boss.stun > 0.0:
		boss.stun -= delta
		if randf() < delta * 12.0:
			_puff(boss.pos + Vector2(randf_range(-40, 40), randf_range(-40, 20)), Color(0.85, 0.92, 1.0, 0.8), 1, 60.0, 6.0)
		return
	var hp_frac: float = boss.hp / boss.max_hp
	boss.phase = 1 if hp_frac > 0.55 else 2
	# drift
	var target := Vector2(640.0 + sin(boss.anim * 0.6) * 230.0, 190.0 + cos(boss.anim * 0.85) * 34.0)
	boss.pos = boss.pos.lerp(target, minf(1.0, delta * 0.9))
	boss.ring_cd -= delta
	boss.burst_cd -= delta
	boss.summon_cd -= delta
	boss.lava_cd -= delta
	if boss.ring_cd <= 0.0:
		var n: int = 10 if boss.phase == 1 else 14
		for i in range(n):
			var a: float = TAU * float(i) / float(n) + boss.anim
			var dirv := Vector2.from_angle(a)
			enemy_bullets.append({"pos": boss.pos + dirv * 40.0, "vel": dirv * (215.0 if boss.phase == 1 else 245.0), "dmg": 12.0, "life": 3.4, "r": 8.0, "color": Color(1.0, 0.5, 0.18), "anim": 0.0})
		boss.ring_cd = 2.3 if boss.phase == 1 else 2.7
		shake(4.0)
		Sfx.play("shoot_shotgun", 0.7, -8.0)
	if boss.phase == 2:
		if boss.burst_cd <= 0.0:
			var aim: Vector2 = boss.pos.direction_to(p_pos)
			for i in range(3):
				var d2: Vector2 = aim.rotated((float(i) - 1.0) * 0.26)
				enemy_bullets.append({"pos": boss.pos + d2 * 46.0, "vel": d2 * 340.0, "dmg": 13.0, "life": 3.0, "r": 8.0, "color": Color(1.0, 0.32, 0.2), "anim": 0.0})
			boss.burst_cd = 1.65
			Sfx.play("shoot_pistol", 0.6, -10.0)
		if boss.lava_cd <= 0.0:
			boss.lava_cd = 4.4
			var base: Vector2 = p_pos
			for i in range(3):
				var lp: Vector2 = base + Vector2(randf_range(-90, 90), randf_range(-70, 70)) if i > 0 else base
				lp.x = clampf(lp.x, ARENA.position.x + 40.0, ARENA.end.x - 40.0)
				lp.y = clampf(lp.y, ARENA.position.y + 40.0, ARENA.end.y - 40.0)
				telegraphs.append({"pos": lp, "r": 62.0, "t": 0.0, "max_t": 0.9, "kind": "lava"})
		if boss.summon_cd <= 0.0:
			boss.summon_cd = 7.0
			for i in range(2):
				var sp: Vector2 = boss.pos + Vector2(randf_range(-140, 140), randf_range(60, 120))
				sp.x = clampf(sp.x, ARENA.position.x + 50.0, ARENA.end.x - 50.0)
				sp.y = clampf(sp.y, ARENA.position.y + 50.0, ARENA.end.y - 50.0)
				telegraphs.append({"pos": sp, "r": 30.0, "t": 0.0, "max_t": 0.55, "kind": "spawn", "enemy": {"type": "slime", "elite": false}})
	if p_pos.distance_to(boss.pos) < boss.r + PLAYER_R and p_invuln <= 0.0:
		_hurt_player(18.0)
		var push: Vector2 = boss.pos.direction_to(p_pos)
		p_pos += push * 46.0


func _damage_boss(dmg: float, elem: int) -> void:
	if boss == null:
		return
	var final: float = dmg
	if elem == 2:
		final *= 1.45
		boss.cool += 0.075
	elif elem == 1:
		final *= 0.8
	if boss.stun > 0.0:
		final *= 1.5
	boss.hp -= final
	boss.flash = 0.1
	_ftext(boss.pos + Vector2(randf_range(-30, 30), -boss.r - 10.0), str(int(round(final))), _elem_color(elem), 24, 0.55)
	_puff(boss.pos + Vector2(randf_range(-30, 30), randf_range(-30, 30)), _elem_color(elem), 4, 150.0, 6.0)
	Sfx.play("hit", randf_range(0.75, 0.95), -10.0)
	if boss.cool >= 1.0 and boss.stun <= 0.0:
		boss.cool = 0.0
		boss.stun = 2.8
		banner = "熔核冷却！"
		banner_sub = "巨人陷入虚弱，伤害提升"
		banner_t = 1.8
		shake(12.0)
		Sfx.play("freeze", 0.9, -2.0)
		rings.append({"pos": boss.pos, "r0": 30.0, "r1": 190.0, "life": 0.5, "max_life": 0.5, "color": Color(0.6, 0.9, 1.0, 0.9), "width": 10.0})
		_puff(boss.pos, Color(0.7, 0.92, 1.0), 26, 280.0, 7.0)
	if boss.hp <= 0.0:
		_boss_die()


func _boss_die() -> void:
	var pos: Vector2 = boss.pos
	boss = null
	score += 1000
	shake(18.0)
	Sfx.play("explosion", 0.8, 0.0)
	rings.append({"pos": pos, "r0": 20.0, "r1": 300.0, "life": 0.6, "max_life": 0.6, "color": Color(1.0, 0.7, 0.3, 0.95), "width": 16.0})
	_puff(pos, Color(1.0, 0.6, 0.25), 46, 380.0, 10.0)
	_puff(pos, Color(0.4, 0.32, 0.3), 20, 200.0, 12.0)
	enemy_bullets.clear()
	telegraphs.clear()
	enemies.clear()
	spawn_queue.clear()
	state = State.VICTORY
	Sfx.play("victory", 1.0, -2.0)


# =====================================================================
#  PICKUPS / FX / WAVE FLOW
# =====================================================================

func _update_pickups(delta: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p = pickups[i]
		p.life -= delta
		p.anim += delta
		var d: float = p.pos.distance_to(p_pos)
		if d < 130.0:
			p.pos += p.pos.direction_to(p_pos) * 300.0 * delta
		else:
			p.pos += p.vel * delta
			p.vel = p.vel * (1.0 - delta * 4.0)
		if d < 26.0:
			var heal: float = 18.0 + heal_bonus
			p_hp = minf(p_max_hp, p_hp + heal)
			_ftext(p.pos + Vector2(0, -18), "+%d" % int(heal), Color(0.5, 1.0, 0.6), 22, 0.8)
			_puff(p.pos, Color(0.45, 1.0, 0.55), 10, 150.0, 5.0)
			Sfx.play("pickup", randf_range(0.95, 1.08), -6.0)
			pickups.remove_at(i)
		elif p.life <= 0.0:
			pickups.remove_at(i)
		else:
			pickups[i] = p


func _update_fx(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p = particles[i]
		p.pos += p.vel * delta
		p.vel = p.vel * pow(0.06, delta)
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(i)
		else:
			particles[i] = p
	for i in range(rings.size() - 1, -1, -1):
		var r = rings[i]
		r.life -= delta
		if r.life <= 0.0:
			rings.remove_at(i)
	for i in range(texts.size() - 1, -1, -1):
		var t = texts[i]
		t.pos += t.vel * delta
		t.vel.y += 60.0 * delta
		t.life -= delta
		if t.life <= 0.0:
			texts.remove_at(i)
	for i in range(bolts.size() - 1, -1, -1):
		var b = bolts[i]
		b.life -= delta
		if b.life <= 0.0:
			bolts.remove_at(i)
	for i in range(trail.size() - 1, -1, -1):
		var tr = trail[i]
		tr.life -= delta
		if tr.life <= 0.0:
			trail.remove_at(i)


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p = particles[i]
		p.pos += p.vel * delta
		p.life -= delta
		if p.life <= 0.0:
			particles.remove_at(i)
	for i in range(rings.size() - 1, -1, -1):
		var r = rings[i]
		r.life -= delta
		if r.life <= 0.0:
			rings.remove_at(i)
	for i in range(texts.size() - 1, -1, -1):
		var t = texts[i]
		t.pos.y -= 30.0 * delta
		t.life -= delta
		if t.life <= 0.0:
			texts.remove_at(i)


func _update_wave_flow(delta: float) -> void:
	if wave_num >= 6:
		return
	if not spawn_queue.is_empty() or not enemies.is_empty():
		return
	for t in telegraphs:
		if t.kind == "spawn":
			return
	if wave_clear_delay < 0.0:
		wave_clear_delay = 0.55
		wave_cleared_show = 1.1
		Sfx.play("card", 1.2, -8.0)
		return
	wave_clear_delay -= delta
	if wave_clear_delay <= 0.0:
		wave_clear_delay = -1.0
		_open_upgrade()


func _open_upgrade() -> void:
	state = State.UPGRADE
	card_t = 0.0
	card_chosen = -1
	joy_active = false
	joy_vec = Vector2.ZERO
	aim_active = false
	aim_vec = Vector2.ZERO
	var pool: Array = []
	for u in UPGRADES:
		var st: int = _st(u.id)
		if st < int(u.max):
			pool.append(u)
	# shuffle
	for i in range(pool.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	cards = pool.slice(0, mini(3, pool.size()))
	Sfx.play("card", 1.0, -4.0)


func _card_rect(i: int) -> Rect2:
	return Rect2(164.0 + float(i) * 326.0, 180.0, 300.0, 400.0)


func _choose_card(i: int) -> void:
	if i < 0 or i >= cards.size() or card_chosen >= 0:
		return
	card_chosen = i
	var u = cards[i]
	var before: int = _st(u.id)
	up_stacks[u.id] = before + 1
	_recalc()
	if u.id == "vigor":
		p_hp = minf(p_max_hp, p_hp + 25.0)
	Sfx.play("pickup", 1.1, -3.0)
	_ftext(p_pos + Vector2(0, -44), u.name, Color(1.0, 0.9, 0.6), 24, 1.0)
	_puff(p_pos, Color(1.0, 0.88, 0.5), 16, 200.0, 6.0)
	state = State.PLAY
	_next_wave()


func _st(id: String) -> int:
	return int(up_stacks.get(id, 0))


func _recalc() -> void:
	dmg_mult = 1.0 + 0.2 * float(_st("power"))
	rate_mult = pow(0.85, float(_st("rapid")))
	extra_shots = _st("multi")
	pierce_extra = _st("pierce")
	explosive_lv = _st("explosive")
	homing_lv = _st("homing")
	chain_lv = _st("chain")
	ignite_lv = _st("ignite")
	frost_lv = _st("frost")
	shock_lv = _st("shock")
	p_speed = 290.0 * (1.0 + 0.1 * float(_st("swift")))
	p_dash_cd_max = 0.85 * pow(0.85, float(_st("swift")))
	p_max_hp = 100.0 + 25.0 * float(_st("vigor"))
	vampire_heal = 3.0 * float(_st("vampire"))
	pet_dmg_mult = 1.0 + 0.35 * float(_st("pet"))
	pet_rate_mult = pow(0.88, float(_st("pet")))
	p_skill_cd_max = 7.0 * pow(0.8, float(_st("skill")))
	skill_size_mult = 1.0 + 0.15 * float(_st("skill"))
	drop_bonus = 0.12 * float(_st("luck"))
	heal_bonus = 4.0 * float(_st("luck"))
	dash_boom = _st("dashboom") > 0
	p_hp = minf(p_hp, p_max_hp)


func _puff(pos: Vector2, color: Color, amount: int, speed: float, size: float = 6.0) -> void:
	for i in range(amount):
		var a := randf() * TAU
		var sp := randf_range(speed * 0.25, speed)
		var life := randf_range(0.22, 0.55)
		particles.append({"pos": pos + Vector2(randf_range(-4, 4), randf_range(-4, 4)), "vel": Vector2(cos(a), sin(a)) * sp, "life": life, "max_life": life, "size": randf_range(size * 0.6, size * 1.35), "color": color})


func _ftext(pos: Vector2, text: String, color: Color = Color.WHITE, size: int = 20, life: float = 0.8) -> void:
	texts.append({"pos": pos, "vel": Vector2(randf_range(-16, 16), -66.0), "text": text, "color": color, "life": life, "max_life": life, "size": size})


func _bolt(a: Vector2, b: Vector2, color: Color) -> void:
	bolts.append({"a": a, "b": b, "life": 0.18, "max_life": 0.18, "color": color, "seed": randi() % 1000})


# =====================================================================
#  AUTOTEST (开发期自检，正常游戏不启用)
# =====================================================================

func _shot(name: String) -> void:
	if test_dir == "":
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(test_dir.path_join(name))


func _test_tick(delta: float) -> void:
	test_t += delta
	if state == State.TITLE:
		if test_t > 0.6 and not test_flags.has("t1"):
			test_flags["t1"] = true
			_shot("01_title.png")
		if test_t > 1.1 and not test_flags.has("t_start"):
			test_flags["t_start"] = true
			_start_run()
	elif state == State.PLAY:
		joy_vec = Vector2.from_angle(test_t * 0.9)
		joy_active = true
		aim_active = true
		aim_vec = Vector2.from_angle(test_t * 1.3)
		p_invuln = 999.0 if test_flags.has("t3") else p_invuln
		if test_flags.has("u2"):
			# after upgrading: jump straight to the boss
			if not test_flags.has("t_boss"):
				test_flags["t_boss"] = true
				p_hp = p_max_hp
				p_invuln = 999.0
				wave_num = 5
				spawn_queue.clear()
				enemies.clear()
				_next_wave()
				test_flags["t_boss_t"] = test_t
			elif test_t > float(test_flags["t_boss_t"]) + 2.6 and not test_flags.has("t4"):
				test_flags["t4"] = true
				_shot("03_boss.png")
			elif test_t > float(test_flags["t_boss_t"]) + 3.6 and not test_flags.has("t5"):
				test_flags["t5"] = true
				_boss_die()
			return
		if test_t > 3.0 and not test_flags.has("t2"):
			test_flags["t2"] = true
			_shot("02_play.png")
		if test_t > 3.6 and not test_flags.has("t_pause"):
			test_flags["t_pause"] = true
			_pause()
		if test_t > 5.0 and not test_flags.has("t3"):
			test_flags["t3"] = true
			enemies.clear()
			spawn_queue.clear()
			_open_upgrade()
	elif state == State.PAUSE:
		joy_active = false
		aim_active = false
		if not test_flags.has("p1"):
			test_flags["p1"] = true
			_shot("08_pause.png")
		if test_t > 4.3 and not test_flags.has("p2"):
			test_flags["p2"] = true
			state = State.PLAY
	elif state == State.UPGRADE:
		joy_active = false
		aim_active = false
		if not test_flags.has("u1") and card_t > 0.5:
			test_flags["u1"] = true
			_shot("04_upgrade.png")
		if card_t > 0.95 and test_flags.has("u1") and not test_flags.has("u2"):
			test_flags["u2"] = true
			test_t = 0.0
			_choose_card(0)
	elif state == State.VICTORY:
		joy_active = false
		aim_active = false
		if not test_flags.has("v1"):
			test_flags["v1"] = true
			test_flags["v1_t"] = test_t
			_shot("05_victory.png")
		if test_t > float(test_flags.get("v1_t", 0.0)) + 0.6 and not test_flags.has("d1"):
			test_flags["d1"] = true
			state = State.DEFEAT
			_shot("07_defeat.png")
	elif state == State.DEFEAT:
		if not test_flags.has("quit"):
			test_flags["quit"] = true
			get_tree().quit()
