class_name Keeper
extends Node2D

var move_speed: float = 245.0
var attack_range: float = 430.0
var attack_damage: int = 1
var fire_interval: float = 0.72
var bolt_speed: float = 565.0
var pierce: int = 0
var pulse_radius: float = 158.0
var pulse_damage: int = 2
var pulse_cooldown_max: float = 7.5
var pulse_cooldown: float = 0.0
var dash_cooldown_max: float = 3.2
var dash_cooldown: float = 0.0
var orbit_count: int = 0
var orbit_damage: int = 1
var orbit_radius: float = 49.0
var orbit_speed: float = 2.25
var orbit_crown: bool = false
var starfire: bool = false
var health: int = 5
var max_health: int = 5
var collision_radius: float = 13.0

const DASH_SPEED := 760.0
const DASH_DURATION := 0.15

var _attack_timer: float = 0.15
var _invulnerability_timer: float = 0.0
var _pulse_flash: float = 0.0
var _walk_clock: float = 0.0
var _look_direction: Vector2 = Vector2.RIGHT
var _velocity: Vector2 = Vector2.ZERO
var _orbit_clock: float = 0.0
var _dash_timer: float = 0.0
var _dash_direction: Vector2 = Vector2.RIGHT


func simulate(delta: float, world, controls: Dictionary = {}) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_invulnerability_timer = maxf(0.0, _invulnerability_timer - delta)
	_pulse_flash = maxf(0.0, _pulse_flash - delta)
	pulse_cooldown = maxf(0.0, pulse_cooldown - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	_orbit_clock = fposmod(_orbit_clock + delta * orbit_speed, TAU)

	var movement: Vector2
	if controls.has("movement"):
		movement = controls["movement"]
		if movement.length_squared() > 1.0:
			movement = movement.normalized()
	else:
		movement = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if movement.length_squared() > 0.0:
		_look_direction = movement
		_walk_clock += delta * 11.0

	var dash_pressed := bool(controls["dash"]) if controls.has("dash") else Input.is_action_just_pressed("dash")
	if dash_pressed and dash_cooldown <= 0.0 and _dash_timer <= 0.0:
		dash_cooldown = dash_cooldown_max
		_dash_timer = DASH_DURATION
		_dash_direction = movement.normalized() if movement.length_squared() > 0.0 else _look_direction
		_invulnerability_timer = maxf(_invulnerability_timer, 0.26)
		world.dash_triggered.emit()
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		position += _dash_direction * DASH_SPEED * delta
		_velocity = _dash_direction * move_speed
	else:
		_velocity = _velocity.move_toward(movement * move_speed, 1500.0 * delta)
		position += _velocity * delta
	position = world.clamp_to_arena(position, collision_radius + 4.0)

	var pulse_pressed := bool(controls["pulse"]) if controls.has("pulse") else Input.is_action_just_pressed("lantern_pulse")
	if pulse_pressed and pulse_cooldown <= 0.0:
		pulse_cooldown = pulse_cooldown_max
		_pulse_flash = 0.45
		world.trigger_pulse(self)

	if _attack_timer <= 0.0:
		var target
		if Input.is_key_pressed(KEY_SHIFT):
			target = world.closest_enemy_to_point(
				position, get_global_mouse_position(), attack_range, 160.0
			)
		if target == null:
			target = world.closest_enemy(position, attack_range)
		if target != null:
			_look_direction = (target.position - position).normalized()
			world.spawn_bolt(position + _look_direction * 15.0, _look_direction,
					attack_damage, bolt_speed, pierce, starfire)
			_attack_timer = fire_interval
		else:
			_attack_timer = 0.1

	queue_redraw()


func take_hit(knockback: Vector2 = Vector2.ZERO) -> bool:
	if _invulnerability_timer > 0.0 or health <= 0:
		return false
	health = maxi(0, health - 1)
	_invulnerability_timer = 0.95
	_velocity += knockback
	queue_redraw()
	return true


func heal(amount: int) -> void:
	health = mini(max_health, health + amount)


func orbit_world_positions() -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for i in range(orbit_count):
		var angle := _orbit_clock + TAU * float(i) / float(maxi(1, orbit_count))
		positions.append(position + Vector2.RIGHT.rotated(angle) * orbit_radius)
	return positions


func _draw() -> void:
	var bob := sin(_walk_clock) * 1.4
	var shadow_color := Color(0.015, 0.026, 0.034, 0.45)
	_draw_oval(Vector2(0, 12), Vector2(17, 7), shadow_color)

	if _dash_timer > 0.0:
		var dash_alpha := clampf(_dash_timer / DASH_DURATION, 0.0, 1.0)
		draw_line(-_dash_direction * 72.0, -_dash_direction * 12.0,
				Color(0.76, 0.95, 0.92, dash_alpha * 0.5), 7.0, true)
		draw_line(-_dash_direction * 56.0, -_dash_direction * 18.0,
				Color(0.95, 1.0, 0.94, dash_alpha * 0.75), 2.2, true)
		draw_arc(Vector2.ZERO, 19.0 + (1.0 - dash_alpha) * 8.0, 0.0, TAU, 28,
				Color(0.78, 0.97, 0.93, dash_alpha * 0.7), 1.8, true)

	if _pulse_flash > 0.0:
		var pulse_alpha: float = clampf(_pulse_flash / 0.45, 0.0, 1.0)
		draw_arc(Vector2.ZERO, pulse_radius * (1.0 - pulse_alpha * 0.45), 0.0, TAU, 72,
				Color(1.0, 0.78, 0.36, pulse_alpha * 0.82), 3.0, true)
		draw_circle(Vector2.ZERO, 24.0, Color(1.0, 0.72, 0.32, pulse_alpha * 0.12))

	draw_circle(Vector2(0, 1), 23.0, Color(0.97, 0.66, 0.28, 0.055))
	draw_circle(Vector2(0, 1), 16.0, Color(0.97, 0.66, 0.28, 0.075))
	for i in range(orbit_count):
		var angle := _orbit_clock + TAU * float(i) / float(maxi(1, orbit_count))
		var ember := Vector2.RIGHT.rotated(angle) * orbit_radius
		draw_line(Vector2.ZERO, ember, Color(1.0, 0.74, 0.35, 0.16), 1.0, true)
		var ember_size := 12.0 if orbit_crown else 10.0
		draw_circle(ember, ember_size, Color(1.0, 0.71, 0.31, 0.18 if orbit_crown else 0.14))
		draw_colored_polygon(PackedVector2Array([
			ember + Vector2(0, -7 if orbit_crown else -6),
			ember + Vector2(5 if orbit_crown else 4, 0),
			ember + Vector2(0, 7 if orbit_crown else 6),
			ember + Vector2(-5 if orbit_crown else -4, 0)
		]), Color("#fff1b1") if orbit_crown else Color("#f6cb78"))
		draw_circle(ember, 1.7, Color("#fff9d8"))

	var body_color := Color("#40535a")
	var cloak_color := Color("#253a43")
	if _invulnerability_timer > 0.0 and int(_invulnerability_timer * 15.0) % 2 == 0:
		body_color = Color("#dce8df")
		cloak_color = Color("#a5c1bb")
	var body_y := bob
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, body_y - 4),
		Vector2(9, body_y - 4),
		Vector2(15, body_y + 15),
		Vector2(-15, body_y + 15)
	]), cloak_color)
	draw_line(Vector2(-9, body_y + 4), Vector2(9, body_y + 4), Color("#71827c"), 1.2, true)
	draw_circle(Vector2(0, body_y - 9), 7.0, body_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9, body_y - 11),
		Vector2(0, body_y - 23),
		Vector2(10, body_y - 10),
		Vector2(7, body_y - 5),
		Vector2(-7, body_y - 5)
	]), Color("#182b35"))
	draw_line(Vector2(-5, body_y - 9), Vector2(5, body_y - 9), Color("#f6d88c", 0.9), 1.4, true)

	var hand := Vector2(9, body_y + 1) + _look_direction * 9.0
	draw_line(Vector2(7, body_y + 1), hand, Color("#b7ad88"), 2.4, true)
	draw_circle(hand, 5.2, Color(1.0, 0.72, 0.32, 0.18))
	draw_circle(hand, 2.8, Color("#fff1b2"))
	draw_circle(hand, 1.2, Color("#fffbe7"))


func _draw_oval(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
