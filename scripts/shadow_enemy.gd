class_name ShadowEnemy
extends Node2D

var kind: String = "wisp"
var hp: int = 1
var max_hp: int = 1
var speed: float = 70.0
var radius: float = 12.0
var xp_value: int = 1
var is_dead: bool = false
var attack_timer: float = 2.4
var orbit_hit_cooldown: float = 0.0
var is_charging: bool = false
var radial_attack: bool = false
var charge_target: Vector2 = Vector2.ZERO
var attacks_fired: int = 0
var enraged: bool = false
var is_brute_winding: bool = false
var is_brute_charging: bool = false
var brute_charge_direction: Vector2 = Vector2.ZERO
var brute_charge_target: Vector2 = Vector2.ZERO
var is_moth_winding: bool = false
var is_moth_swooping: bool = false
var moth_swoop_direction: Vector2 = Vector2.ZERO
var moth_swoop_target: Vector2 = Vector2.ZERO
var is_bell_winding: bool = false
var bell_target: Vector2 = Vector2.ZERO
var bell_shots_fired: int = 0

var _knockback: Vector2 = Vector2.ZERO
var _flash: float = 0.0
var _clock: float = 0.0
var _phase: float = 0.0
var _charge_timer: float = 0.0
var _attack_count: int = 0
var _brute_windup_timer: float = 0.0
var _brute_charge_timer: float = 0.0
var _brute_recovery_timer: float = 0.0
var _moth_windup_timer: float = 0.0
var _moth_swoop_timer: float = 0.0
var _moth_recovery_timer: float = 0.0
var _bell_windup_timer: float = 0.0
var _body_color: Color = Color("#786d9f")


func setup(enemy_kind: String, difficulty: float, rng: RandomNumberGenerator) -> void:
	kind = enemy_kind
	_phase = rng.randf_range(0.0, TAU)
	match kind:
		"brute":
			max_hp = 3 + int(maxf(0.0, difficulty - 1.0) * 0.7)
			speed = 42.0 + minf(difficulty * 1.8, 15.0)
			radius = 19.0
			xp_value = 2
			_body_color = Color("#586877")
			attack_timer = 2.6
		"moth":
			max_hp = 2 + int(maxf(0.0, difficulty - 1.0) * 0.3)
			speed = 93.0 + minf(difficulty * 2.0, 18.0)
			radius = 14.0
			xp_value = 2
			_body_color = Color("#a66e91")
			attack_timer = 1.55
		"bellcaller":
			max_hp = 4 + int(maxf(0.0, difficulty - 1.0) * 0.35)
			speed = 34.0 + minf(difficulty * 0.9, 9.0)
			radius = 16.0
			xp_value = 3
			_body_color = Color("#587e8c")
			attack_timer = 1.45
		"drowned":
			max_hp = 74 + int(difficulty * 7.0)
			speed = 35.0 + minf(difficulty * 1.2, 12.0)
			radius = 34.0
			xp_value = 12
			_body_color = Color("#5d405f")
			attack_timer = 1.8
		_:
			max_hp = 1 + int(maxf(0.0, difficulty - 1.0) * 0.18)
			speed = 66.0 + minf(difficulty * 2.8, 24.0)
			radius = 12.0
			xp_value = 1
			_body_color = Color("#8876ae")
	hp = max_hp


func tick_boss_attack(delta: float, target: Vector2) -> bool:
	if kind != "drowned" or is_dead:
		return false
	if is_charging:
		_charge_timer -= delta
		if _charge_timer <= 0.0:
			is_charging = false
			attack_timer = 4.7 if enraged else 5.0
			attacks_fired += 1
			queue_redraw()
			return true
		return false

	attack_timer -= delta
	if attack_timer <= 0.0:
		is_charging = true
		_charge_timer = 1.05
		radial_attack = _attack_count % 2 == 1
		_attack_count += 1
		charge_target = target
		queue_redraw()
	return false


func tick_bell_attack(delta: float, target: Vector2) -> bool:
	if kind != "bellcaller" or is_dead:
		return false
	if is_bell_winding:
		_bell_windup_timer -= delta
		if _bell_windup_timer <= 0.0:
			is_bell_winding = false
			attack_timer = 3.8
			bell_shots_fired += 1
			queue_redraw()
			return true
		return false

	attack_timer -= delta
	if attack_timer <= 0.0:
		is_bell_winding = true
		_bell_windup_timer = 0.82
		bell_target = target
		queue_redraw()
	return false


func simulate(delta: float, target: Vector2) -> void:
	_clock += delta
	_flash = maxf(0.0, _flash - delta)
	orbit_hit_cooldown = maxf(0.0, orbit_hit_cooldown - delta)
	var direction := global_position.direction_to(target)
	if kind == "brute":
		if is_brute_charging:
			position += brute_charge_direction * 315.0 * delta + _knockback * delta
			_brute_charge_timer -= delta
			if _brute_charge_timer <= 0.0:
				is_brute_charging = false
				_brute_recovery_timer = 0.82
				attack_timer = 3.6
			_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
			queue_redraw()
			return
		if _brute_recovery_timer > 0.0:
			_brute_recovery_timer = maxf(0.0, _brute_recovery_timer - delta)
			position += (direction * speed * 0.28 + _knockback) * delta
			_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
			queue_redraw()
			return
		if is_brute_winding:
			_brute_windup_timer -= delta
			if _brute_windup_timer <= 0.0:
				is_brute_winding = false
				is_brute_charging = true
				_brute_charge_timer = 0.58
			queue_redraw()
			return
		attack_timer -= delta
		if attack_timer <= 0.0:
			is_brute_winding = true
			_brute_windup_timer = 0.72
			brute_charge_target = target
			brute_charge_direction = direction
			_knockback = Vector2.ZERO
			queue_redraw()
			return
	if kind == "moth":
		if is_moth_swooping:
			position += moth_swoop_direction * 330.0 * delta + _knockback * delta
			_moth_swoop_timer -= delta
			if _moth_swoop_timer <= 0.0:
				is_moth_swooping = false
				_moth_recovery_timer = 0.68
				attack_timer = 3.1
			_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
			queue_redraw()
			return
		if _moth_recovery_timer > 0.0:
			_moth_recovery_timer = maxf(0.0, _moth_recovery_timer - delta)
			position += (direction * speed * 0.35 + _knockback) * delta
			_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
			queue_redraw()
			return
		if is_moth_winding:
			_moth_windup_timer -= delta
			if _moth_windup_timer <= 0.0:
				is_moth_winding = false
				is_moth_swooping = true
				_moth_swoop_timer = 0.42
			queue_redraw()
			return
		attack_timer -= delta
		if attack_timer <= 0.0:
			is_moth_winding = true
			_moth_windup_timer = 0.48
			moth_swoop_target = target
			moth_swoop_direction = direction
			_knockback = Vector2.ZERO
			queue_redraw()
			return
	if kind == "bellcaller":
		if is_bell_winding:
			queue_redraw()
			return
		var distance_to_target := global_position.distance_to(target)
		var approach_direction := direction
		if distance_to_target < 215.0:
			approach_direction = -direction
		elif distance_to_target < 315.0:
			approach_direction = (direction.orthogonal() * 0.85 + direction * 0.2).normalized()
		var drift := Vector2(cos(_clock * 2.0 + _phase), sin(_clock * 2.7 + _phase)) * 4.0
		position += (approach_direction * speed + drift + _knockback) * delta
		_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
		queue_redraw()
		return

	var drift := Vector2(cos(_clock * 2.2 + _phase), sin(_clock * 2.7 + _phase)) * 5.0
	position += (direction * speed + drift + _knockback) * delta
	_knockback = _knockback.move_toward(Vector2.ZERO, 460.0 * delta)
	queue_redraw()


func take_damage(amount: int, from_direction: Vector2) -> bool:
	if is_dead:
		return false
	hp -= amount
	_flash = 0.13
	if kind != "drowned":
		_knockback += from_direction * 125.0
	is_dead = hp <= 0
	if kind == "drowned" and not is_dead and hp * 2 <= max_hp:
		enraged = true
	queue_redraw()
	return is_dead


func push(direction: Vector2, force: float) -> void:
	if kind != "drowned":
		_knockback += direction * force


func interrupt_brute_charge() -> void:
	if not is_brute_charging:
		return
	is_brute_charging = false
	_brute_charge_timer = 0.0
	_brute_recovery_timer = 1.0
	attack_timer = 3.6
	_knockback = -brute_charge_direction * 130.0
	queue_redraw()


func interrupt_moth_swoop() -> void:
	if not is_moth_swooping:
		return
	is_moth_swooping = false
	_moth_swoop_timer = 0.0
	_moth_recovery_timer = 0.82
	attack_timer = 2.8
	_knockback = -moth_swoop_direction * 100.0
	queue_redraw()


func _draw() -> void:
	var float_y := sin(_clock * 3.0 + _phase) * 2.0
	var body := _body_color
	if kind == "drowned" and enraged:
		body = Color("#8c4f7a")
	if _flash > 0.0:
		body = Color("#fff1c5")
	elif is_brute_winding:
		body = Color("#e7aa70")
	elif is_brute_charging:
		body = Color("#ee8c69")
	elif is_moth_winding:
		body = Color("#f0c083")
	elif is_moth_swooping:
		body = Color("#f4a1bf")
	elif is_bell_winding:
		body = Color("#9be0d5")
	var glow := body
	glow.a = 0.11 if kind != "drowned" else (0.22 if enraged else 0.16)

	if kind == "drowned":
		if enraged:
			draw_arc(Vector2.ZERO, radius + 17.0 + sin(_clock * 6.0) * 3.0, 0.0, TAU, 72,
					Color(1.0, 0.45, 0.6, 0.55), 2.4, true)
			draw_circle(Vector2.ZERO, radius + 26.0, Color(1.0, 0.28, 0.4, 0.06))
		if is_charging:
			var charge_strength := 0.12 + 0.08 * absf(sin(_clock * 15.0))
			draw_circle(Vector2.ZERO, radius + 24.0, Color(1.0, 0.25, 0.37, charge_strength))
			if radial_attack:
				var charge_progress := 1.0 - clampf(_charge_timer / 1.05, 0.0, 1.0)
				var warning_radius := lerpf(radius + 22.0, radius + 112.0, charge_progress)
				draw_arc(Vector2.ZERO, warning_radius, 0.0, TAU, 88,
						Color(1.0, 0.33, 0.44, 0.68), 2.5, true)
				for i in range(8):
					var warning_dir := Vector2.RIGHT.rotated(TAU * float(i) / 8.0 + _clock * 0.05)
					draw_line(warning_dir * (radius + 8.0), warning_dir * (warning_radius + 12.0),
							Color(1.0, 0.46, 0.5, 0.48), 1.5, true)
			else:
				var target_local := charge_target - global_position
				draw_line(Vector2.ZERO, target_local, Color(1.0, 0.34, 0.44, 0.34), 2.0, true)
				draw_circle(target_local, 23.0, Color(1.0, 0.24, 0.35, 0.10))
				draw_arc(target_local, 23.0 + absf(sin(_clock * 13.0)) * 4.0, 0.0, TAU, 44,
						Color(1.0, 0.47, 0.51, 0.86), 2.2, true)
				draw_line(target_local + Vector2(-30, 0), target_local + Vector2(-15, 0),
						Color("#ff9a9e"), 2.0, true)
				draw_line(target_local + Vector2(15, 0), target_local + Vector2(30, 0),
						Color("#ff9a9e"), 2.0, true)
		draw_circle(Vector2.ZERO, radius + 15.0, glow)
		draw_arc(Vector2.ZERO, radius + 9.0 + sin(_clock * 2.0) * 2.0, 0.0, TAU, 72,
				Color(0.8, 0.52, 0.75, 0.45), 2.0, true)
		for i in range(5):
			var angle := TAU * float(i) / 5.0 + _clock * 0.22
			var outer := Vector2.RIGHT.rotated(angle) * (radius + 12.0)
			var inner := Vector2.RIGHT.rotated(angle + 0.25) * radius * 0.48
			draw_line(inner, outer, Color("#9b688e"), 3.0, true)
		draw_circle(Vector2(0, float_y), radius, body)
		draw_arc(Vector2.ZERO, radius - 7.0, 0.0, TAU, 48, Color("#b7788f"), 2.0, true)
		draw_circle(Vector2(-11, float_y - 4), 4.0, Color("#ffb678"))
		draw_circle(Vector2(11, float_y - 4), 4.0, Color("#ffb678"))
		draw_circle(Vector2(-11, float_y - 4), 1.5, Color("#fff0bd"))
		draw_circle(Vector2(11, float_y - 4), 1.5, Color("#fff0bd"))
		draw_line(Vector2(-7, float_y + 11), Vector2(7, float_y + 11), Color("#251b32"), 3.0, true)
		return

	draw_circle(Vector2.ZERO, radius + 7.0, glow)
	if kind == "bellcaller" and is_bell_winding:
		var aim_local := bell_target - global_position
		draw_line(Vector2.ZERO, aim_local, Color(0.37, 0.91, 0.85, 0.34), 2.0, true)
		draw_circle(aim_local, 22.0, Color(0.25, 0.9, 0.82, 0.08))
		draw_arc(aim_local, 22.0 + absf(sin(_clock * 14.0)) * 3.0, 0.0, TAU, 40,
				Color("#78e2d5"), 2.0, true)
	match kind:
		"brute":
			if is_brute_winding:
				var aim_local := brute_charge_target - global_position
				draw_line(Vector2.ZERO, aim_local, Color(1.0, 0.48, 0.32, 0.48), 3.0, true)
				draw_circle(aim_local, 22.0, Color(1.0, 0.38, 0.28, 0.1))
				draw_arc(aim_local, 22.0 + absf(sin(_clock * 14.0)) * 3.0,
						0.0, TAU, 40, Color("#f6af75"), 2.0, true)
			elif is_brute_charging:
				draw_line(-brute_charge_direction * 42.0, Vector2.ZERO,
						Color(1.0, 0.52, 0.31, 0.56), 7.0, true)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-radius * 0.82, float_y - 8),
				Vector2(-radius * 0.65, float_y - radius * 0.72),
				Vector2(-radius * 0.12, float_y - radius),
				Vector2(radius * 0.62, float_y - radius * 0.72),
				Vector2(radius * 0.86, float_y + 1),
				Vector2(radius * 0.55, float_y + radius * 0.72),
				Vector2(-radius * 0.68, float_y + radius * 0.72)
			]), body)
			draw_line(Vector2(-radius * 0.72, float_y + 2), Vector2(radius * 0.68, float_y + 2),
					Color("#8393a0", 0.55), 2.0, true)
		"moth":
			if is_moth_winding:
				var aim_local := moth_swoop_target - global_position
				draw_line(Vector2.ZERO, aim_local, Color(1.0, 0.48, 0.7, 0.42), 2.2, true)
				draw_circle(aim_local, 19.0, Color(1.0, 0.39, 0.69, 0.08))
				draw_arc(aim_local, 19.0 + absf(sin(_clock * 17.0)) * 3.0,
						0.0, TAU, 36, Color("#f1a0c4"), 2.0, true)
			elif is_moth_swooping:
				draw_line(-moth_swoop_direction * 32.0, Vector2.ZERO,
						Color(1.0, 0.55, 0.74, 0.5), 4.0, true)
			var wing_color := body.lightened(0.1)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-2, float_y), Vector2(-radius * 1.6, float_y - 12),
				Vector2(-radius * 0.85, float_y + 4), Vector2(-radius * 1.45, float_y + 13),
				Vector2(-1, float_y + 7)
			]), wing_color)
			draw_colored_polygon(PackedVector2Array([
				Vector2(2, float_y), Vector2(radius * 1.6, float_y - 12),
				Vector2(radius * 0.85, float_y + 4), Vector2(radius * 1.45, float_y + 13),
				Vector2(1, float_y + 7)
			]), wing_color)
			draw_circle(Vector2(0, float_y), radius * 0.62, Color("#392c48"))
		"bellcaller":
			draw_colored_polygon(PackedVector2Array([
				Vector2(-radius * 0.82, float_y - 4),
				Vector2(-radius * 0.64, float_y - radius * 0.72),
				Vector2(0, float_y - radius),
				Vector2(radius * 0.64, float_y - radius * 0.72),
				Vector2(radius * 0.82, float_y - 4),
				Vector2(radius * 0.58, float_y + radius * 0.68),
				Vector2(-radius * 0.58, float_y + radius * 0.68)
			]), body)
			draw_arc(Vector2(0, float_y - 3), radius * 0.62, 0.15, TAU - 0.15, 32,
					Color("#a7e8d8", 0.58), 1.4, true)
			draw_circle(Vector2(-4, float_y - 2), 2.2, Color("#9df8e8"))
			draw_circle(Vector2(4, float_y - 2), 2.2, Color("#9df8e8"))
			draw_line(Vector2(-4, float_y + 8), Vector2(0, float_y + 13),
					Color("#b6eee0", 0.75), 1.6, true)
		_:
			draw_circle(Vector2(0, float_y), radius, body)
			draw_arc(Vector2.ZERO, radius * 0.72, -2.5, 2.5, 28, Color("#c0a9d1", 0.55), 1.5, true)
			draw_line(Vector2(-radius * 0.2, float_y + 7), Vector2(-radius * 0.75, float_y + 14),
					Color("#78658f"), 2.0, true)
			draw_line(Vector2(radius * 0.2, float_y + 7), Vector2(radius * 0.75, float_y + 14),
					Color("#78658f"), 2.0, true)

	draw_circle(Vector2(-4, float_y - 2), 2.2, Color("#ffd68c"))
	draw_circle(Vector2(4, float_y - 2), 2.2, Color("#ffd68c"))
	draw_circle(Vector2(-4, float_y - 2), 0.9, Color("#fff7d6"))
	draw_circle(Vector2(4, float_y - 2), 0.9, Color("#fff7d6"))

	if kind == "brute" and hp < max_hp:
		var bar_width := radius * 1.7
		draw_rect(Rect2(Vector2(-bar_width * 0.5, -radius - 9), Vector2(bar_width, 3)), Color("#26303a"))
		draw_rect(Rect2(Vector2(-bar_width * 0.5, -radius - 9),
				Vector2(bar_width * float(hp) / float(max_hp), 3)), Color("#e5a56d"))
