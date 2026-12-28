extends Node2D

const WORLD := Vector2(1280.0, 720.0)
const PLAYER_SPEED := 300.0
const BULLET_SPEED := 760.0

var player_pos := Vector2(640, 390)
var player_hp := 100.0
var player_max_hp := 100.0
var invuln := 0.0
var dodge_timer := 0.0
var dodge_dir := Vector2.RIGHT
var fire_cd := 0.0
var pet_cd := 0.0
var kills := 0
var elapsed := 0.0
var game_over := false
var boss_active := false
var boss_hp := 360.0
var boss_max_hp := 360.0
var boss_pos := Vector2(640, 145)
var boss_attack_cd := 1.2
var boss_phase := 1
var boss_warning := 0.0
var weapon_index := 0
var element_index := 0
var score := 0
var room_flash := 0.0

# --- Mobile / touch controls ---
var touch_mode := false
var joy_center := Vector2(170.0, 545.0)
var joy_radius := 96.0
var joy_touch_id := -1
var joy_vec := Vector2.ZERO
var fire_touch_id := -1
var ui_buttons: Array[Dictionary] = []
var pressed_button := ""

var weapons := ["连发手枪", "星火散射枪", "雷鸣法杖"]
var elements := ["无属性", "火焰", "冰霜", "雷电"]
var weapon_desc := [
    "稳定连射 · 适合持续输出",
    "近距离扇形 · 高爆发",
    "能量弹 · 命中后连锁闪电"
]
var bullets: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var enemy_bullets: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var pet_pos := Vector2(590, 420)
var pet_angle := 0.0
var spawn_timer := 1.0
var message := "探索地牢，击败敌人，迎接熔核巨人！"
var message_timer := 4.0
var room_obstacles := [
    Rect2(250, 180, 120, 55), Rect2(920, 175, 110, 60),
    Rect2(300, 520, 150, 45), Rect2(850, 510, 130, 50)
]
var barrels := [Vector2(460, 245), Vector2(810, 450), Vector2(1040, 330)]
var water_pool := Rect2(520, 535, 230, 75)

func _ready() -> void:
    randomize()
    touch_mode = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
    if touch_mode:
        ui_buttons = [
            {"center": Vector2(1118.0, 560.0), "radius": 82.0, "label": "开火", "action": "fire"},
            {"center": Vector2(985.0, 470.0), "radius": 44.0, "label": "闪避", "action": "dodge"},
            {"center": Vector2(1100.0, 425.0), "radius": 44.0, "label": "脉冲", "action": "burst"},
            {"center": Vector2(905.0, 620.0), "radius": 40.0, "label": "换武器", "action": "weapon"},
            {"center": Vector2(805.0, 660.0), "radius": 38.0, "label": "换元素", "action": "element"}
        ]
    for i in range(5):
        _spawn_enemy()
    set_process(true)
    queue_redraw()

func _process(delta: float) -> void:
    if game_over:
        queue_redraw()
        return
    elapsed += delta
    invuln = maxf(0.0, invuln - delta)
    dodge_timer = maxf(0.0, dodge_timer - delta)
    fire_cd = maxf(0.0, fire_cd - delta)
    pet_cd = maxf(0.0, pet_cd - delta)
    boss_attack_cd = maxf(0.0, boss_attack_cd - delta)
    boss_warning = maxf(0.0, boss_warning - delta)
    room_flash = maxf(0.0, room_flash - delta)
    message_timer = maxf(0.0, message_timer - delta)

    _move_player(delta)
    _update_pet(delta)
    _handle_fire()
    _update_bullets(delta)
    _update_enemies(delta)
    _update_enemy_bullets(delta)
    _update_particles(delta)
    _update_pickups(delta)
    _update_boss(delta)

    if not boss_active:
        spawn_timer -= delta
        if spawn_timer <= 0.0 and enemies.size() < 9:
            _spawn_enemy()
            spawn_timer = randf_range(1.4, 2.5)
        if kills >= 10:
            _start_boss()

    queue_redraw()

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_down(event.index, event.position)
        else:
            _touch_up(event.index)
        return
    if event is InputEventScreenDrag:
        if event.index == joy_touch_id and joy_touch_id >= 0:
            _update_joy(event.position)
        return
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_1: weapon_index = 0; _notify("切换武器：" + weapons[weapon_index])
            KEY_2: weapon_index = 1; _notify("切换武器：" + weapons[weapon_index])
            KEY_3: weapon_index = 2; _notify("切换武器：" + weapons[weapon_index])
            KEY_Q: element_index = (element_index + 1) % elements.size(); _notify("元素模块：" + elements[element_index])
            KEY_E: _dodge()
            KEY_R: _use_burst()
            KEY_ENTER, KEY_SPACE:
                if game_over:
                    _restart()
            KEY_ESCAPE:
                get_tree().quit()

func _touch_down(index: int, pos: Vector2) -> void:
    if game_over:
        if pos.distance_to(Vector2(640.0, 430.0)) < 240.0:
            _restart()
        return
    for b in ui_buttons:
        if pos.distance_to(b.center) <= b.radius:
            pressed_button = b.action
            match b.action:
                "fire": fire_touch_id = index
                "dodge": _dodge()
                "burst": _use_burst()
                "weapon":
                    weapon_index = (weapon_index + 1) % weapons.size()
                    _notify("切换武器：" + weapons[weapon_index])
                "element":
                    element_index = (element_index + 1) % elements.size()
                    _notify("元素模块：" + elements[element_index])
            return
    if pos.distance_to(joy_center) <= joy_radius * 1.7:
        joy_touch_id = index
        _update_joy(pos)

func _touch_up(index: int) -> void:
    if index == fire_touch_id:
        fire_touch_id = -1
    if index == joy_touch_id:
        joy_touch_id = -1
        joy_vec = Vector2.ZERO
    pressed_button = ""

func _update_joy(pos: Vector2) -> void:
    var v := (pos - joy_center) / joy_radius
    if v.length() > 1.0:
        v = v.normalized()
    joy_vec = v

func _aim_dir() -> Vector2:
    if touch_mode:
        if boss_active:
            return player_pos.direction_to(boss_pos)
        var target := Vector2.ZERO
        var best := INF
        for e in enemies:
            var d: float = player_pos.distance_to(e.pos)
            if d < best:
                best = d
                target = e.pos
        if best < 640.0:
            return player_pos.direction_to(target)
        if joy_vec.length() > 0.2:
            return joy_vec.normalized()
        return Vector2.RIGHT
    var mouse_aim := get_global_mouse_position() - player_pos
    if mouse_aim.length() < 1.0:
        return Vector2.RIGHT
    return mouse_aim.normalized()

func _move_player(delta: float) -> void:
    var direction := Vector2.ZERO
    direction.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
    direction.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
    if Input.is_key_pressed(KEY_A): direction.x -= 1.0
    if Input.is_key_pressed(KEY_D): direction.x += 1.0
    if Input.is_key_pressed(KEY_W): direction.y -= 1.0
    if Input.is_key_pressed(KEY_S): direction.y += 1.0
    if joy_vec.length() > 0.15:
        direction = joy_vec
    if direction.length() > 1.0:
        direction = direction.normalized()
    if dodge_timer > 0.0:
        player_pos += dodge_dir * 760.0 * delta
    else:
        player_pos += direction * PLAYER_SPEED * delta
    player_pos.x = clampf(player_pos.x, 55.0, WORLD.x - 55.0)
    player_pos.y = clampf(player_pos.y, 105.0, WORLD.y - 55.0)

func _dodge() -> void:
    if dodge_timer > 0.0:
        return
    var direction := _aim_dir()
    if joy_vec.length() > 0.2:
        direction = joy_vec.normalized()
    if direction.length() < 0.1:
        direction = Vector2.RIGHT
    dodge_dir = direction.normalized()
    dodge_timer = 0.18
    invuln = 0.35
    _burst_particles(player_pos, Color(0.4, 0.85, 1.0), 12, 150.0)

func _handle_fire() -> void:
    if fire_cd > 0.0:
        return
    if fire_touch_id < 0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_key_pressed(KEY_SPACE):
        return
    var aim := _aim_dir()
    if aim.length() < 2.0:
        return
    aim = aim.normalized()
    var damage := 13.0
    var cooldown := 0.19
    var count := 1
    var spread := 0.0
    var speed := BULLET_SPEED
    match weapon_index:
        0:
            damage = 15.0
            cooldown = 0.16
        1:
            damage = 10.0
            cooldown = 0.52
            count = 5
            spread = 0.52
            speed = 650.0
        2:
            damage = 24.0
            cooldown = 0.42
            speed = 560.0
    fire_cd = cooldown
    for i in range(count):
        var angle := 0.0
        if count > 1:
            angle = lerpf(-spread * 0.5, spread * 0.5, float(i) / float(count - 1))
        var dir := aim.rotated(angle)
        bullets.append({
            "pos": player_pos + dir * 24.0,
            "vel": dir * speed,
            "damage": damage,
            "life": 1.3,
            "element": element_index,
            "weapon": weapon_index,
            "radius": 6.0 if weapon_index != 1 else 5.0,
            "pierce": 0
        })
    _burst_particles(player_pos + aim * 22.0, Color(1.0, 0.82, 0.42), 3, 70.0)

func _update_bullets(delta: float) -> void:
    for i in range(bullets.size() - 1, -1, -1):
        var b: Dictionary = bullets[i]
        b.pos += b.vel * delta
        b.life -= delta
        var removed = b.life <= 0.0 or b.pos.x < 0 or b.pos.x > WORLD.x or b.pos.y < 0 or b.pos.y > WORLD.y
        if not removed:
            for j in range(enemies.size() - 1, -1, -1):
                var enemy: Dictionary = enemies[j]
                if b.pos.distance_to(enemy.pos) < enemy.radius + b.radius:
                    _damage_enemy(j, b.damage, b.element)
                    removed = true
                    break
        if not removed and boss_active and b.pos.distance_to(boss_pos) < 64.0:
            _damage_boss(b.damage, b.element)
            removed = true
        # Explosive barrels are destructible environmental objects.
        if not removed:
            for barrel_index in range(barrels.size() - 1, -1, -1):
                if b.pos.distance_to(barrels[barrel_index]) < 19.0:
                    var blast_pos: Vector2 = barrels[barrel_index]
                    barrels.remove_at(barrel_index)
                    _burst_particles(blast_pos, Color(1.0, 0.38, 0.12), 28, 230.0)
                    for enemy_index in range(enemies.size() - 1, -1, -1):
                        if enemies[enemy_index].pos.distance_to(blast_pos) < 105.0:
                            _damage_enemy(enemy_index, 42.0, 1)
                    if boss_active and boss_pos.distance_to(blast_pos) < 115.0:
                        _damage_boss(35.0, 1)
                    removed = true
                    _notify("炸药桶爆炸！")
                    break
        # Lightning shots crossing the pool electrify nearby targets.
        if not removed and b.element == 3 and water_pool.has_point(b.pos):
            _burst_particles(b.pos, Color(0.55, 0.85, 1.0), 22, 210.0)
            for enemy_index in range(enemies.size() - 1, -1, -1):
                if enemies[enemy_index].pos.distance_to(b.pos) < 125.0:
                    _damage_enemy(enemy_index, 26.0, 3)
            if boss_active and boss_pos.distance_to(b.pos) < 140.0:
                _damage_boss(30.0, 3)
            removed = true
            _notify("水域导电！")
        if removed:
            bullets.remove_at(i)
        else:
            bullets[i] = b

func _spawn_enemy() -> void:
    var side := randi() % 4
    var pos := Vector2.ZERO
    match side:
        0: pos = Vector2(randf_range(70, 1210), 110)
        1: pos = Vector2(1210, randf_range(130, 660))
        2: pos = Vector2(randf_range(70, 1210), 660)
        3: pos = Vector2(70, randf_range(130, 660))
    var ranged := randf() < 0.35
    enemies.append({
        "pos": pos,
        "hp": 48.0 if not ranged else 38.0,
        "max_hp": 48.0 if not ranged else 38.0,
        "speed": randf_range(75, 110) if not ranged else 65.0,
        "radius": 19.0 if not ranged else 17.0,
        "ranged": ranged,
        "attack_cd": randf_range(0.6, 1.8),
        "hit_flash": 0.0,
        "color": Color(0.95, 0.42, 0.34) if not ranged else Color(0.62, 0.48, 0.96)
    })

func _update_enemies(delta: float) -> void:
    for i in range(enemies.size() - 1, -1, -1):
        var e: Dictionary = enemies[i]
        e.hit_flash = maxf(0.0, e.hit_flash - delta)
        e.attack_cd -= delta
        var to_player = player_pos - e.pos
        var distance = to_player.length()
        if e.ranged:
            if distance > 270.0:
                e.pos += to_player.normalized() * e.speed * delta
            elif distance < 190.0:
                e.pos -= to_player.normalized() * e.speed * delta
            if e.attack_cd <= 0.0 and distance < 470.0:
                var dir = to_player.normalized()
                enemy_bullets.append({"pos": e.pos, "vel": dir * 280.0, "life": 3.0, "damage": 8.0, "color": Color(0.75, 0.55, 1.0)})
                e.attack_cd = 1.8
        else:
            e.pos += to_player.normalized() * e.speed * delta
        if distance < e.radius + 17.0 and invuln <= 0.0:
            _hurt_player(10.0)
        enemies[i] = e

func _damage_enemy(index: int, damage: float, element: int) -> void:
    if index < 0 or index >= enemies.size():
        return
    var e: Dictionary = enemies[index]
    var final_damage := damage
    if element == 1:
        final_damage *= 1.15
        _burst_particles(e.pos, Color(1.0, 0.35, 0.12), 5, 100.0)
    elif element == 2:
        e.speed *= 0.72
        _burst_particles(e.pos, Color(0.45, 0.85, 1.0), 5, 85.0)
    elif element == 3:
        final_damage *= 1.2
        _burst_particles(e.pos, Color(0.9, 0.9, 1.0), 6, 125.0)
    e.hp -= final_damage
    e.hit_flash = 0.12
    if e.hp <= 0.0:
        _burst_particles(e.pos, e.color, 14, 180.0)
        if randf() < 0.23:
            pickups.append({"pos": e.pos, "kind": "heal", "life": 12.0})
        enemies.remove_at(index)
        kills += 1
        score += 10
    else:
        enemies[index] = e

func _update_enemy_bullets(delta: float) -> void:
    for i in range(enemy_bullets.size() - 1, -1, -1):
        var b: Dictionary = enemy_bullets[i]
        b.pos += b.vel * delta
        b.life -= delta
        if b.pos.distance_to(player_pos) < 18.0 and invuln <= 0.0:
            _hurt_player(b.damage)
            b.life = 0.0
        if b.life <= 0.0:
            enemy_bullets.remove_at(i)
        else:
            enemy_bullets[i] = b

func _update_pet(delta: float) -> void:
    pet_angle += delta * 1.8
    var target := player_pos + Vector2(cos(pet_angle) * 52.0, sin(pet_angle * 1.3) * 38.0)
    pet_pos = pet_pos.lerp(target, minf(1.0, delta * 5.0))
    if pet_cd <= 0.0 and enemies.size() > 0:
        var nearest: Dictionary = enemies[0]
        for e in enemies:
            if pet_pos.distance_to(e.pos) < pet_pos.distance_to(nearest.pos):
                nearest = e
        if pet_pos.distance_to(nearest.pos) < 360.0:
            var dir := pet_pos.direction_to(nearest.pos)
            bullets.append({"pos": pet_pos, "vel": dir * 470.0, "damage": 9.0, "life": 1.0, "element": 1, "weapon": 3, "radius": 5.0, "pierce": 0})
            pet_cd = 1.15

func _start_boss() -> void:
    boss_active = true
    boss_pos = Vector2(640, 160)
    boss_hp = boss_max_hp
    message = "警告：熔核巨人苏醒！"
    message_timer = 5.0
    room_flash = 0.7
    enemies.clear()

func _update_boss(delta: float) -> void:
    if not boss_active:
        return
    var to_player := player_pos - boss_pos
    var distance := to_player.length()
    boss_phase = 2 if boss_hp < boss_max_hp * 0.5 else 1
    boss_pos.x = lerpf(boss_pos.x, 640.0 + sin(elapsed * 0.65) * 250.0, delta * 0.55)
    boss_pos.y = lerpf(boss_pos.y, 170.0 + cos(elapsed * 0.8) * 35.0, delta * 0.55)
    if boss_attack_cd <= 0.0:
        if boss_phase == 1:
            for i in range(8):
                var a := TAU * float(i) / 8.0 + elapsed
                var dir := Vector2(cos(a), sin(a))
                enemy_bullets.append({"pos": boss_pos, "vel": dir * 235.0, "life": 3.2, "damage": 11.0, "color": Color(1.0, 0.45, 0.15)})
            boss_attack_cd = 2.2
        else:
            boss_warning = 0.7
            boss_attack_cd = 1.55
            for i in range(3):
                var dir2 := boss_pos.direction_to(player_pos).rotated((float(i) - 1.0) * 0.35)
                enemy_bullets.append({"pos": boss_pos, "vel": dir2 * 330.0, "life": 3.0, "damage": 13.0, "color": Color(1.0, 0.25, 0.1)})
    if distance < 78.0 and invuln <= 0.0:
        _hurt_player(16.0)

func _damage_boss(damage: float, element: int) -> void:
    var multiplier := 1.0
    if element == 2:
        multiplier = 1.5
        message = "冰霜克制：熔核冷却！"
        message_timer = 0.7
    elif element == 1:
        multiplier = 0.75
    boss_hp -= damage * multiplier
    _burst_particles(boss_pos + Vector2(randf_range(-25,25), randf_range(-25,25)), Color(1.0, 0.65, 0.25), 3, 95.0)
    if boss_hp <= 0.0:
        boss_active = false
        game_over = true
        score += 1000
        message = "胜利！熔核巨人已被击败。"
        message_timer = 999.0
        _burst_particles(boss_pos, Color(1.0, 0.65, 0.2), 70, 320.0)

func _hurt_player(damage: float) -> void:
    if invuln > 0.0:
        return
    player_hp -= damage
    invuln = 0.65
    _burst_particles(player_pos, Color(1.0, 0.3, 0.3), 10, 150.0)
    if player_hp <= 0.0:
        player_hp = 0.0
        game_over = true
        message = "冒险结束 · 按 Enter 重新开始"
        message_timer = 999.0

func _use_burst() -> void:
    if game_over:
        return
    var radius := 175.0
    for i in range(enemies.size() - 1, -1, -1):
        if enemies[i].pos.distance_to(player_pos) < radius:
            _damage_enemy(i, 35.0, element_index)
    if boss_active and boss_pos.distance_to(player_pos) < radius + 70.0:
        _damage_boss(45.0, element_index)
    _burst_particles(player_pos, Color(0.55, 0.8, 1.0), 34, 300.0)
    _notify("释放混沌脉冲！")

func _update_particles(delta: float) -> void:
    for i in range(particles.size() - 1, -1, -1):
        var p: Dictionary = particles[i]
        p.pos += p.vel * delta
        p.vel *= 0.94
        p.life -= delta
        if p.life <= 0.0:
            particles.remove_at(i)
        else:
            particles[i] = p

func _burst_particles(pos: Vector2, color: Color, amount: int, speed: float) -> void:
    for i in range(amount):
        var angle := randf() * TAU
        var velocity := Vector2(cos(angle), sin(angle)) * randf_range(speed * 0.25, speed)
        particles.append({"pos": pos, "vel": velocity, "life": randf_range(0.2, 0.55), "max_life": 0.55, "color": color, "size": randf_range(2.0, 5.0)})

func _update_pickups(delta: float) -> void:
    for i in range(pickups.size() - 1, -1, -1):
        var p: Dictionary = pickups[i]
        p.life -= delta
        if p.pos.distance_to(player_pos) < 28.0:
            player_hp = minf(player_max_hp, player_hp + 18.0)
            _notify("生命恢复 +18")
            pickups.remove_at(i)
        elif p.life <= 0.0:
            pickups.remove_at(i)
        else:
            pickups[i] = p

func _notify(text: String) -> void:
    message = text
    message_timer = 1.8

func _restart() -> void:
    player_pos = Vector2(640, 390)
    player_hp = player_max_hp
    invuln = 0.0
    kills = 0
    score = 0
    elapsed = 0.0
    game_over = false
    boss_active = false
    boss_hp = boss_max_hp
    weapon_index = 0
    element_index = 0
    bullets.clear()
    enemies.clear()
    enemy_bullets.clear()
    particles.clear()
    pickups.clear()
    spawn_timer = 1.0
    for i in range(5):
        _spawn_enemy()
    _notify("新的冒险开始！")

func _draw() -> void:
    _draw_background()
    _draw_obstacles()
    _draw_pickups()
    _draw_bullets()
    _draw_enemies()
    _draw_boss()
    _draw_pet()
    _draw_player()
    _draw_particles()
    _draw_ui()
    if game_over:
        draw_rect(Rect2(0, 0, WORLD.x, WORLD.y), Color(0.02, 0.03, 0.06, 0.72))
        draw_string(ThemeDB.fallback_font, Vector2(0, 315), "胜利！" if boss_hp <= 0.0 else "冒险结束", HORIZONTAL_ALIGNMENT_CENTER, WORLD.x, 48, Color(1, 0.88, 0.55))
        draw_string(ThemeDB.fallback_font, Vector2(0, 365), "点击屏幕重新开始" if touch_mode else "按 Enter 重新开始", HORIZONTAL_ALIGNMENT_CENTER, WORLD.x, 22, Color.WHITE)
        if touch_mode:
            draw_arc(Vector2(640.0, 430.0), 74.0 + sin(elapsed * 4.0) * 4.0, 0.0, TAU, 48, Color(1.0, 0.88, 0.55, 0.8), 3.0)
            draw_string(ThemeDB.fallback_font, Vector2(0, 438), "重开", HORIZONTAL_ALIGNMENT_CENTER, WORLD.x, 20, Color(1.0, 0.88, 0.55))

func _draw_background() -> void:
    draw_rect(Rect2(Vector2.ZERO, WORLD), Color(0.10, 0.13, 0.18))
    for x in range(0, 1280, 48):
        for y in range(80, 720, 48):
            var c := Color(0.15, 0.19, 0.24) if ((x / 48 + y / 48) % 2 == 0) else Color(0.13, 0.17, 0.22)
            draw_rect(Rect2(x, y, 47, 47), c)
    draw_rect(Rect2(0, 0, WORLD.x, 78), Color(0.07, 0.09, 0.14))
    draw_rect(Rect2(18, 94, 1244, 608), Color(0.24, 0.29, 0.32, 0.08), false, 4.0)
    # Water pool: conductive environment.
    draw_rect(water_pool, Color(0.12, 0.46, 0.68, 0.62))
    for i in range(5):
        var yy := water_pool.position.y + 12 + i * 13
        draw_line(Vector2(water_pool.position.x + 12, yy), Vector2(water_pool.end.x - 12, yy + sin(elapsed * 2.0 + i) * 5.0), Color(0.42, 0.82, 0.96, 0.55), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(590, 582), "导电水域", HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color(0.75, 0.94, 1.0))
    if room_flash > 0.0:
        draw_rect(Rect2(0, 78, WORLD.x, WORLD.y - 78), Color(1, 0.45, 0.1, room_flash * 0.22))

func _draw_obstacles() -> void:
    for rect in room_obstacles:
        draw_rect(rect, Color(0.32, 0.36, 0.39))
        draw_rect(Rect2(rect.position + Vector2(5,5), rect.size - Vector2(10,10)), Color(0.42, 0.47, 0.49))
        draw_line(rect.position + Vector2(8, 8), rect.end - Vector2(8, 8), Color(0.55, 0.61, 0.62), 2.0)
    for barrel in barrels:
        draw_circle(barrel + Vector2(0, 4), 17, Color(0,0,0,0.25))
        draw_circle(barrel, 16, Color(0.68, 0.29, 0.16))
        draw_rect(Rect2(barrel.x - 12, barrel.y - 5, 24, 10), Color(0.88, 0.58, 0.25))
        draw_circle(barrel, 5, Color(1.0, 0.83, 0.38))

func _draw_player() -> void:
    var aim := _aim_dir()
    draw_circle(player_pos + Vector2(0, 17), 20, Color(0,0,0,0.28))
    if invuln > 0.0 and int(elapsed * 18.0) % 2 == 0:
        return
    draw_circle(player_pos, 20, Color(0.25, 0.67, 0.88))
    draw_circle(player_pos + Vector2(-5, -5), 8, Color(0.55, 0.88, 1.0))
    draw_circle(player_pos + Vector2(6, -4), 3, Color(0.06, 0.13, 0.2))
    draw_line(player_pos, player_pos + aim.normalized() * 31.0, Color(1.0, 0.86, 0.55), 7.0)
    draw_circle(player_pos + aim.normalized() * 31.0, 5, Color(0.98, 0.78, 0.42))
    if dodge_timer > 0.0:
        draw_arc(player_pos, 29, 0, TAU, 40, Color(0.5, 0.9, 1.0, 0.8), 3.0)

func _draw_pet() -> void:
    draw_circle(pet_pos + Vector2(0, 10), 13, Color(0,0,0,0.25))
    draw_circle(pet_pos, 13, Color(1.0, 0.43, 0.18))
    draw_circle(pet_pos + Vector2(3, -4), 7, Color(1.0, 0.72, 0.31))
    draw_circle(pet_pos + Vector2(7, -5), 2, Color(0.15, 0.08, 0.05))
    draw_circle(pet_pos + Vector2(-11, -8), 5, Color(0.94, 0.3, 0.16))
    draw_string(ThemeDB.fallback_font, pet_pos + Vector2(-20, 30), "小焰", HORIZONTAL_ALIGNMENT_LEFT, 50, 11, Color(1,0.8,0.55))

func _draw_enemies() -> void:
    for e in enemies:
        var c: Color = Color.WHITE if e.hit_flash > 0.0 else e.color
        draw_circle(e.pos + Vector2(0, 8), e.radius + 2, Color(0,0,0,0.25))
        if e.ranged:
            draw_colored_polygon(PackedVector2Array([e.pos + Vector2(0,-20), e.pos + Vector2(19,0), e.pos + Vector2(0,20), e.pos + Vector2(-19,0)]), c)
        else:
            draw_circle(e.pos, e.radius, c)
            draw_circle(e.pos + Vector2(-6,-4), 4, Color(1,0.85,0.65))
            draw_circle(e.pos + Vector2(7,-4), 4, Color(1,0.85,0.65))
        draw_rect(Rect2(e.pos.x - 21, e.pos.y - e.radius - 13, 42, 5), Color(0.12,0.1,0.12))
        draw_rect(Rect2(e.pos.x - 21, e.pos.y - e.radius - 13, 42 * clampf(e.hp/e.max_hp,0,1), 5), Color(0.35,0.9,0.45))

func _draw_boss() -> void:
    if not boss_active:
        return
    draw_circle(boss_pos + Vector2(0, 30), 70, Color(0,0,0,0.28))
    var body := Color(0.72, 0.23, 0.12) if boss_phase == 1 else Color(0.95, 0.25, 0.08)
    draw_circle(boss_pos, 61, body)
    draw_circle(boss_pos + Vector2(-23,-18), 17, Color(0.9,0.42,0.18))
    draw_circle(boss_pos + Vector2(23,-18), 17, Color(0.9,0.42,0.18))
    draw_circle(boss_pos + Vector2(-19,-7), 6, Color(1.0,0.9,0.45))
    draw_circle(boss_pos + Vector2(19,-7), 6, Color(1.0,0.9,0.45))
    draw_arc(boss_pos, 72 + sin(elapsed * 5.0) * 5.0, 0, TAU, 48, Color(1.0,0.47,0.12,0.7), 5.0)
    draw_rect(Rect2(440, 91, 400, 12), Color(0.12,0.08,0.08))
    draw_rect(Rect2(440, 91, 400 * clampf(boss_hp / boss_max_hp, 0.0, 1.0), 12), Color(1.0,0.28,0.12))
    draw_string(ThemeDB.fallback_font, Vector2(440, 85), "熔核巨人 · 阶段 " + str(boss_phase), HORIZONTAL_ALIGNMENT_LEFT, 400, 16, Color(1.0,0.8,0.55))
    if boss_warning > 0.0:
        draw_circle(player_pos, 68, Color(1.0,0.2,0.05,0.10))
        draw_arc(player_pos, 68, 0, TAU, 48, Color(1.0,0.25,0.08,0.8), 3.0)

func _draw_bullets() -> void:
    for b in bullets:
        var color := Color(1.0,0.86,0.5)
        if b.element == 1: color = Color(1.0,0.36,0.12)
        elif b.element == 2: color = Color(0.48,0.86,1.0)
        elif b.element == 3: color = Color(0.85,0.85,1.0)
        draw_circle(b.pos, b.radius, color)
        draw_circle(b.pos, b.radius * 0.45, Color.WHITE)
    for b in enemy_bullets:
        draw_circle(b.pos, 7, b.color)
        draw_circle(b.pos, 3, Color(1,0.9,0.7))

func _draw_pickups() -> void:
    for p in pickups:
        draw_circle(p.pos, 12, Color(0.3,1.0,0.55))
        draw_string(ThemeDB.fallback_font, p.pos + Vector2(-4,5), "+", HORIZONTAL_ALIGNMENT_LEFT, 10, 17, Color(0.05,0.2,0.1))

func _draw_particles() -> void:
    for p in particles:
        var color: Color = p.color
        color.a = clampf(p.life / p.max_life, 0.0, 1.0)
        draw_circle(p.pos, p.size, color)

func _draw_ui() -> void:
    # Header
    draw_string(ThemeDB.fallback_font, Vector2(28, 35), "异界：混沌回响", HORIZONTAL_ALIGNMENT_LEFT, 300, 24, Color(0.95,0.9,0.76))
    draw_string(ThemeDB.fallback_font, Vector2(28, 58), "CHAOS ECHO  /  FOREST RUINS", HORIZONTAL_ALIGNMENT_LEFT, 350, 11, Color(0.5,0.68,0.72))
    draw_string(ThemeDB.fallback_font, Vector2(1050, 32), "击败 " + str(kills) + " / 10", HORIZONTAL_ALIGNMENT_LEFT, 180, 16, Color(0.9,0.86,0.7))
    draw_string(ThemeDB.fallback_font, Vector2(1050, 55), "SCORE  " + str(score), HORIZONTAL_ALIGNMENT_LEFT, 180, 13, Color(0.65,0.8,0.85))
    # HP
    draw_rect(Rect2(28, 91, 220, 15), Color(0.08,0.08,0.1))
    draw_rect(Rect2(28, 91, 220 * player_hp / player_max_hp, 15), Color(0.91,0.25,0.29))
    draw_string(ThemeDB.fallback_font, Vector2(28, 122), "HP  " + str(int(player_hp)) + " / " + str(int(player_max_hp)), HORIZONTAL_ALIGNMENT_LEFT, 220, 13, Color(1,0.83,0.78))
    if touch_mode:
        _draw_touch_controls()
    else:
        # Weapon panel
        draw_rect(Rect2(25, 610, 440, 82), Color(0.035,0.05,0.08,0.88))
        draw_rect(Rect2(25, 610, 440, 82), Color(0.4,0.58,0.64,0.8), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(43, 638), "当前武器  " + weapons[weapon_index], HORIZONTAL_ALIGNMENT_LEFT, 240, 18, Color(1.0,0.88,0.61))
        draw_string(ThemeDB.fallback_font, Vector2(43, 661), weapon_desc[weapon_index], HORIZONTAL_ALIGNMENT_LEFT, 340, 13, Color(0.67,0.77,0.81))
        draw_string(ThemeDB.fallback_font, Vector2(43, 682), "元素模块  " + elements[element_index] + "   |   Q 切换", HORIZONTAL_ALIGNMENT_LEFT, 340, 13, Color(0.62,0.85,1.0))
        # Controls
        draw_rect(Rect2(830, 610, 425, 82), Color(0.035,0.05,0.08,0.88))
        draw_rect(Rect2(830, 610, 425, 82), Color(0.4,0.58,0.64,0.8), false, 2.0)
        draw_string(ThemeDB.fallback_font, Vector2(848, 637), "WASD 移动  ·  鼠标左键攻击  ·  1/2/3 切换武器", HORIZONTAL_ALIGNMENT_LEFT, 390, 13, Color(0.85,0.9,0.91))
        draw_string(ThemeDB.fallback_font, Vector2(848, 661), "E 闪避  ·  R 混沌脉冲  ·  小焰自动喷火", HORIZONTAL_ALIGNMENT_LEFT, 390, 13, Color(0.85,0.9,0.91))
        draw_string(ThemeDB.fallback_font, Vector2(848, 682), "目标：击败 10 个敌人，挑战熔核巨人", HORIZONTAL_ALIGNMENT_LEFT, 390, 13, Color(0.62,0.78,0.82))
    if message_timer > 0.0:
        draw_rect(Rect2(390, 135, 500, 38), Color(0.03,0.05,0.08,0.78))
        draw_string(ThemeDB.fallback_font, Vector2(390, 160), message, HORIZONTAL_ALIGNMENT_CENTER, 500, 17, Color(1.0,0.87,0.59))


func _draw_touch_controls() -> void:
    # Virtual joystick (bottom-left)
    draw_circle(joy_center, joy_radius, Color(0.06, 0.1, 0.14, 0.55))
    draw_arc(joy_center, joy_radius, 0.0, TAU, 64, Color(0.45, 0.62, 0.7, 0.75), 3.0)
    draw_arc(joy_center, joy_radius * 0.55, 0.0, TAU, 48, Color(0.45, 0.62, 0.7, 0.35), 2.0)
    var knob := joy_center + joy_vec * joy_radius
    draw_circle(knob, 40.0, Color(0.35, 0.62, 0.78, 0.85))
    draw_circle(knob + Vector2(-12, -12), 16.0, Color(0.66, 0.86, 0.96, 0.65))
    draw_string(ThemeDB.fallback_font, joy_center + Vector2(-36, joy_radius + 22), "移动", HORIZONTAL_ALIGNMENT_LEFT, 80, 14, Color(0.75, 0.86, 0.9))

    # Action buttons (bottom-right)
    for b in ui_buttons:
        var r: float = b.radius
        var base := Color(0.12, 0.2, 0.26, 0.72)
        var ring := Color(0.52, 0.74, 0.82, 0.85)
        if b.action == "fire":
            base = Color(0.62, 0.22, 0.16, 0.8)
            ring = Color(1.0, 0.68, 0.42, 0.9)
        elif b.action == "dodge":
            base = Color(0.16, 0.36, 0.46, 0.78)
        elif b.action == "burst":
            base = Color(0.3, 0.24, 0.5, 0.78)
        if b.action == "fire" and fire_touch_id >= 0:
            ring = Color(1.0, 0.9, 0.5, 1.0)
        draw_circle(b.center + Vector2(0, 3), r, Color(0, 0, 0, 0.3))
        draw_circle(b.center, r, base)
        draw_arc(b.center, r, 0.0, TAU, 48, ring, 3.0)
        var fsize: int = 20 if b.action == "fire" else 14
        draw_string(ThemeDB.fallback_font, b.center + Vector2(-r, fsize * 0.35), b.label, HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsize, Color(1.0, 0.94, 0.86))

    # Compact status strip (bottom-center)
    draw_rect(Rect2(300.0, 676.0, 400.0, 34.0), Color(0.035, 0.05, 0.08, 0.8))
    draw_string(ThemeDB.fallback_font, Vector2(300, 699), weapons[weapon_index] + " · " + elements[element_index], HORIZONTAL_ALIGNMENT_CENTER, 400, 15, Color(1.0, 0.88, 0.61))
