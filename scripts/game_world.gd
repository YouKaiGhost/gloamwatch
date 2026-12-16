class_name GameWorld
extends Node2D

signal player_hit(health: int)
signal player_died
signal enemy_killed(position: Vector2, kind: String)
signal xp_collected(amount: int)
signal health_collected
signal bolt_fired
signal pulse_fired
signal dash_triggered
signal boss_spawned

const KeeperScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/shadow_enemy.gd")
const BoltScript = preload("res://scripts/ember_bolt.gd")
const OrbScript = preload("res://scripts/ember_orb.gd")
const DarkBoltScript = preload("res://scripts/dark_bolt.gd")

var player
var enemies: Array = []
var bolts: Array = []
var dark_bolts: Array = []
var orbs: Array = []
var _particles: Array[Dictionary] = []
var _decor: Array[Dictionary] = []
var _water_specks: Array[Vector2] = []
var _rng := RandomNumberGenerator.new()
var _visual_time: float = 0.0
var _pulse_position := Vector2.ZERO
var _pulse_age: float = 1.0
var _death_reported: bool = false
var _player_previous_position := Vector2.ZERO
var boss_attacks_fired: int = 0
var boss_aimed_attacks_fired: int = 0
var boss_radial_attacks_fired: int = 0
var brute_charges_started: int = 0
var moth_swoops_started: int = 0
var bell_shots_fired: int = 0


func _ready() -> void:
	_rng.randomize()
	for i in range(74):
		var angle := _rng.randf_range(0.0, TAU)
		var distance := _rng.randf_range(80.0, 285.0)
		_decor.append({
			"offset": Vector2.RIGHT.rotated(angle) * distance,
			"kind": _rng.randi_range(0, 2),
			"size": _rng.randf_range(2.0, 6.0),
			"phase": _rng.randf_range(0.0, TAU)
		})
	for i in range(112):
		_water_specks.append(Vector2(
			_rng.randf_range(8.0, 1272.0),
			_rng.randf_range(12.0, 708.0)
		))
	queue_redraw()


func arena_center() -> Vector2:
	return get_viewport_rect().size * 0.5 + Vector2(0.0, 7.0)


func arena_radius() -> float:
	return minf(get_viewport_rect().size.x, get_viewport_rect().size.y) * 0.405


func clamp_to_arena(point: Vector2, margin: float = 0.0) -> Vector2:
	var center := arena_center()
	var offset := point - center
	var allowed := arena_radius() - margin
	if offset.length() > allowed:
		offset = offset.normalized() * allowed
	return center + offset


func start_run() -> void:
	for child in get_children():
		child.queue_free()
	player = KeeperScript.new()
	player.position = arena_center() + Vector2(-4.0, 72.0)
	_player_previous_position = player.position
	player.z_index = 20
	add_child(player)
	enemies.clear()
	bolts.clear()
	dark_bolts.clear()
	orbs.clear()
	_particles.clear()
	_pulse_age = 1.0
	_death_reported = false
	boss_attacks_fired = 0
	boss_aimed_attacks_fired = 0
	boss_radial_attacks_fired = 0
	brute_charges_started = 0
	moth_swoops_started = 0
	bell_shots_fired = 0
	_visual_time = 0.0
	queue_redraw()


func animate(delta: float) -> void:
	_visual_time += delta
	_pulse_age = minf(1.0, _pulse_age + delta)
	queue_redraw()


func simulate(delta: float, controls: Dictionary = {}) -> void:
	_visual_time += delta
	_pulse_age = minf(1.0, _pulse_age + delta)
	if player == null or _death_reported:
		_update_particles(delta)
		queue_redraw()
		return

	_player_previous_position = player.position
	player.simulate(delta, self, controls)
	_update_enemies(delta)
	_update_bolts(delta)
	_update_dark_bolts(delta)
	_update_orbs(delta)
	_update_particles(delta)
	queue_redraw()


func spawn_enemy(kind: String, difficulty: float) -> Node2D:
	var angle := _rng.randf_range(0.0, TAU)
	var spawn_point := arena_center() + Vector2.RIGHT.rotated(angle) * (arena_radius() - 13.0)
	var enemy = EnemyScript.new()
	enemy.setup(kind, difficulty, _rng)
	enemy.position = spawn_point
	enemy.z_index = 8
	add_child(enemy)
	enemies.append(enemy)
	var spawn_color := Color("#a985be")
	if kind == "drowned":
		spawn_color = Color("#dc8e9b")
	elif kind == "bellcaller":
		spawn_color = Color("#78d8ce")
	_burst(spawn_point, spawn_color, 7, 42.0)
	if kind == "drowned":
		boss_spawned.emit()
	return enemy


func closest_enemy(from: Vector2, max_distance: float) -> Node2D:
	var nearest: Node2D
	var nearest_distance := max_distance
	for enemy in enemies:
		if enemy.is_dead:
			continue
		var distance: float = from.distance_to(enemy.position)
		if distance < nearest_distance:
			nearest = enemy
			nearest_distance = distance
	return nearest


func closest_enemy_to_point(
	from: Vector2,
	focus_point: Vector2,
	max_distance: float,
	focus_radius: float = 160.0
) -> Node2D:
	var focused_enemy: Node2D
	var closest_focus_distance := focus_radius
	for enemy in enemies:
		if enemy.is_dead or from.distance_to(enemy.position) > max_distance:
			continue
		var focus_distance: float = focus_point.distance_to(enemy.position)
		if focus_distance < closest_focus_distance:
			focused_enemy = enemy
			closest_focus_distance = focus_distance
	return focused_enemy


func spawn_bolt(from: Vector2, direction: Vector2, damage: int, speed: float,
		extra_pierce: int, starfire: bool = false) -> void:
	var bolt = BoltScript.new()
	bolt.position = from
	bolt.setup(direction, damage, speed, extra_pierce, starfire)
	bolt.z_index = 14
	add_child(bolt)
	bolts.append(bolt)
	bolt_fired.emit()
	_burst(from, Color("#ffd487"), 2, 18.0)


func trigger_pulse(actor) -> void:
	_pulse_position = actor.position
	_pulse_age = 0.0
	pulse_fired.emit()
	_burst(actor.position, Color("#fff0b0"), 30, 180.0)
	for enemy in enemies.duplicate():
		if enemy.is_dead:
			continue
		var offset: Vector2 = enemy.position - actor.position
		if offset.length() <= actor.pulse_radius + enemy.radius:
			var direction := offset.normalized()
			if direction == Vector2.ZERO:
				direction = Vector2.RIGHT
			_damage_enemy(enemy, actor.pulse_damage, direction)
			if not enemy.is_dead:
				enemy.push(direction, 310.0)


func apply_upgrade(upgrade_id: String) -> void:
	if player == null:
		return
	match upgrade_id:
		"power":
			player.attack_damage += 1
		"haste":
			player.fire_interval = maxf(0.23, player.fire_interval * 0.82)
		"swift":
			player.move_speed += 24.0
		"reach":
			player.attack_range += 65.0
		"heart":
			player.max_health += 1
			player.health = player.max_health
		"pierce":
			player.pierce += 1
		"pulse":
			player.pulse_radius += 34.0
			player.pulse_cooldown_max = maxf(4.0, player.pulse_cooldown_max - 1.0)
		"orbit":
			if player.orbit_count < 3:
				player.orbit_count += 1
			else:
				player.orbit_damage += 1
		"evo_starfire":
			player.attack_damage += 2
			player.fire_interval = maxf(0.18, player.fire_interval * 0.78)
			player.pierce += 2
			player.starfire = true
		"evo_crown":
			player.pulse_damage += 2
			player.pulse_radius += 36.0
			player.pulse_cooldown_max = maxf(3.5, player.pulse_cooldown_max - 1.0)
			player.orbit_damage += 1
			player.orbit_radius += 10.0
			player.orbit_speed += 0.7
			player.orbit_crown = true


func boss_health_ratio() -> float:
	for enemy in enemies:
		if enemy.kind == "drowned" and not enemy.is_dead:
			return clampf(float(enemy.hp) / float(enemy.max_hp), 0.0, 1.0)
	return -1.0


func boss_enraged() -> bool:
	for enemy in enemies:
		if enemy.kind == "drowned" and not enemy.is_dead and enemy.enraged:
			return true
	return false


func get_enemy_count() -> int:
	return enemies.size()


func get_enemy_count_by_kind(kind: String) -> int:
	var count := 0
	for enemy in enemies:
		if not enemy.is_dead and enemy.kind == kind:
			count += 1
	return count


func _update_enemies(delta: float) -> void:
	var orbit_positions: Array[Vector2] = []
	if player.orbit_count > 0:
		orbit_positions = player.orbit_world_positions()
	for enemy in enemies:
		if enemy.is_dead:
			continue
		var previous_position: Vector2 = enemy.position
		var was_brute_charging: bool = enemy.is_brute_charging
		var was_brute_winding: bool = enemy.is_brute_winding
		var was_moth_swooping: bool = enemy.is_moth_swooping
		var was_moth_winding: bool = enemy.is_moth_winding
		enemy.simulate(delta, player.position)
		if enemy.kind == "brute" and not was_brute_winding and enemy.is_brute_winding:
			brute_charges_started += 1
		if enemy.kind == "moth" and not was_moth_winding and enemy.is_moth_winding:
			moth_swoops_started += 1
		if enemy.kind == "drowned" and enemy.tick_boss_attack(delta, player.position):
			boss_attacks_fired += 1
			if enemy.radial_attack:
				boss_radial_attacks_fired += 1
				var bolt_count := 10 if enemy.enraged else 8
				for i in range(bolt_count):
					var direction := Vector2.RIGHT.rotated(TAU * float(i) / float(bolt_count))
					_spawn_dark_bolt(enemy.position, enemy.position + direction * 120.0)
			else:
				boss_aimed_attacks_fired += 1
				_spawn_dark_bolt(enemy.position, enemy.charge_target)
				if enemy.enraged:
					var aim_direction: Vector2 = (enemy.charge_target - enemy.position).normalized()
					var target_distance: float = enemy.position.distance_to(enemy.charge_target)
					for spread_angle in [-0.24, 0.24]:
						var spread_direction := aim_direction.rotated(float(spread_angle))
						_spawn_dark_bolt(enemy.position,
								enemy.position + spread_direction * target_distance)
		if enemy.kind == "bellcaller" and enemy.tick_bell_attack(delta, player.position):
			bell_shots_fired += 1
			_spawn_dark_bolt(enemy.position, enemy.bell_target, Color("#68d6d0"), 155.0)
		if not orbit_positions.is_empty() and enemy.orbit_hit_cooldown <= 0.0:
			for orbit_position in orbit_positions:
				if orbit_position.distance_to(enemy.position) <= enemy.radius + 9.0:
					enemy.orbit_hit_cooldown = 0.38
					var orbit_direction: Vector2 = (enemy.position - orbit_position).normalized()
					if orbit_direction == Vector2.ZERO:
						orbit_direction = Vector2.RIGHT
					_damage_enemy(enemy, player.orbit_damage, orbit_direction)
					if not enemy.is_dead:
						enemy.push(orbit_direction, 115.0)
					break
		var contact_distance: float = player.collision_radius + enemy.radius - 1.0
		var regular_contact: bool = player.position.distance_to(enemy.position) <= contact_distance
		var relative_start: Vector2 = previous_position - _player_previous_position
		var relative_end: Vector2 = enemy.position - player.position
		var swept_contact: bool = _distance_to_segment(Vector2.ZERO, relative_start, relative_end) <= contact_distance
		var brute_charge_contact: bool = (
			enemy.kind == "brute"
			and (was_brute_charging or enemy.is_brute_charging)
			and swept_contact
		)
		var moth_swoop_contact: bool = (
			enemy.kind == "moth"
			and (was_moth_swooping or enemy.is_moth_swooping)
			and swept_contact
		)
		if not enemy.is_dead and (regular_contact or swept_contact):
			var impact_direction: Vector2 = (player.position - enemy.position).normalized()
			if impact_direction == Vector2.ZERO:
				if brute_charge_contact:
					impact_direction = -enemy.brute_charge_direction
				elif moth_swoop_contact:
					impact_direction = -enemy.moth_swoop_direction
				else:
					impact_direction = Vector2.RIGHT
			var impact_force: float = 82.0
			if brute_charge_contact:
				impact_force = 320.0
			elif moth_swoop_contact:
				impact_force = 245.0
			if player.take_hit(impact_direction * impact_force):
				player_hit.emit(player.health)
				_burst(player.position, Color("#ff8c82"), 16, 115.0)
				enemy.push((enemy.position - player.position).normalized(), 210.0)
				if brute_charge_contact:
					enemy.interrupt_brute_charge()
				if moth_swoop_contact:
					enemy.interrupt_moth_swoop()
				if player.health <= 0 and not _death_reported:
					_death_reported = true
					player_died.emit()
	_cleanup_dead(enemies, "is_dead", true)


func _distance_to_segment(point: Vector2, start: Vector2, end: Vector2) -> float:
	var segment := end - start
	if segment.length_squared() <= 0.0001:
		return point.distance_to(start)
	var progress := clampf((point - start).dot(segment) / segment.length_squared(), 0.0, 1.0)
	return point.distance_to(start + segment * progress)


func _update_bolts(delta: float) -> void:
	for bolt in bolts:
		if not bolt.is_alive:
			continue
		bolt.simulate(delta)
		for enemy in enemies:
			if not bolt.is_alive:
				break
			if enemy.is_dead:
				continue
			if bolt.position.distance_to(enemy.position) <= enemy.radius + 5.0:
				if bolt.register_hit(enemy.get_instance_id()):
					_damage_enemy(enemy, bolt.damage, bolt.velocity.normalized())
	_cleanup_dead(bolts, "is_alive", false)
	_cleanup_dead(enemies, "is_dead", true)


func _update_dark_bolts(delta: float) -> void:
	for bolt in dark_bolts:
		if not bolt.is_alive:
			continue
		bolt.simulate(delta)
		if bolt.position.distance_to(player.position) <= bolt.radius + player.collision_radius:
			bolt.is_alive = false
			if player.take_hit(bolt.velocity.normalized() * 88.0):
				player_hit.emit(player.health)
				_burst(player.position, Color("#ef738e"), 14, 105.0)
				if player.health <= 0 and not _death_reported:
					_death_reported = true
					player_died.emit()
	_cleanup_dead(dark_bolts, "is_alive", false)


func _update_orbs(delta: float) -> void:
	for orb in orbs:
		orb.simulate(delta, player.position)
		if orb.position.distance_to(player.position) <= player.collision_radius + 9.0:
			if orb.pickup_kind == "heart":
				if player.health < player.max_health:
					player.heal(1)
					health_collected.emit()
					_burst(orb.position, Color("#ff9390"), 12, 72.0)
					orb.queue_free()
					orb.set_meta("collected", true)
			else:
				xp_collected.emit(orb.value)
				_burst(orb.position, Color("#ffd17c"), 9, 58.0)
				orb.queue_free()
				orb.set_meta("collected", true)
	_cleanup_collected_orbs()


func _spawn_dark_bolt(
	origin: Vector2,
	target: Vector2,
	shot_color: Color = Color("#6a3455"),
	shot_speed: float = 190.0
) -> void:
	var bolt = DarkBoltScript.new()
	bolt.setup(origin, target, shot_color, shot_speed)
	bolt.z_index = 13
	add_child(bolt)
	dark_bolts.append(bolt)


func _damage_enemy(enemy, damage: int, direction: Vector2) -> void:
	var died: bool = enemy.take_damage(damage, direction)
	if died:
		var death_position: Vector2 = enemy.position
		var death_kind: String = enemy.kind
		enemy_killed.emit(death_position, death_kind)
		_spawn_orb("ember", enemy.xp_value, death_position)
		if death_kind == "drowned":
			for i in range(4):
				var offset := Vector2.RIGHT.rotated(TAU * float(i) / 4.0) * 26.0
				_spawn_orb("ember", 3, death_position + offset)
			_spawn_orb("heart", 1, death_position + Vector2(0, -20))
		elif _rng.randf() < 0.075 and player.health < player.max_health:
			_spawn_orb("heart", 1, death_position)
		_burst(death_position, Color("#e7a2b9") if death_kind != "drowned" else Color("#ffcf9b"), 18, 115.0)
		enemy.queue_free()
		enemy.set_meta("removed", true)
	else:
		_burst(enemy.position, Color("#ffd18b"), 3, 26.0)


func _spawn_orb(kind: String, amount: int, at: Vector2) -> void:
	var orb = OrbScript.new()
	orb.position = at
	var drift := Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU)) * _rng.randf_range(30.0, 86.0)
	orb.setup(kind, amount, drift)
	orb.z_index = 6
	add_child(orb)
	orbs.append(orb)


func _cleanup_dead(nodes: Array, status_property: String, remove_when_true: bool) -> void:
	for i in range(nodes.size() - 1, -1, -1):
		var node = nodes[i]
		if bool(node.get(status_property)) == remove_when_true:
			nodes.remove_at(i)


func _cleanup_collected_orbs() -> void:
	for i in range(orbs.size() - 1, -1, -1):
		var orb = orbs[i]
		if orb.get_meta("collected", false):
			orbs.remove_at(i)


func _burst(at: Vector2, color: Color, count: int, force: float) -> void:
	for i in range(count):
		var direction := Vector2.RIGHT.rotated(_rng.randf_range(0.0, TAU))
		var speed := _rng.randf_range(force * 0.28, force)
		_particles.append({
			"position": at,
			"velocity": direction * speed,
			"color": color,
			"life": _rng.randf_range(0.22, 0.62),
			"max_life": 0.62,
			"size": _rng.randf_range(1.2, 3.2)
		})


func _update_particles(delta: float) -> void:
	for i in range(_particles.size() - 1, -1, -1):
		var particle: Dictionary = _particles[i]
		particle["life"] = float(particle["life"]) - delta
		particle["position"] = particle["position"] + particle["velocity"] * delta
		particle["velocity"] = particle["velocity"] * 0.94
		if float(particle["life"]) <= 0.0:
			_particles.remove_at(i)
		else:
			_particles[i] = particle


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var center := arena_center()
	var radius := arena_radius()
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#07121c"))

	for i in range(_water_specks.size()):
		var speck := _water_specks[i]
		var shimmer := 0.22 + 0.12 * sin(_visual_time * 1.2 + float(i) * 0.73)
		draw_circle(speck, 1.0 + fposmod(float(i), 2.0) * 0.45, Color(0.44, 0.66, 0.68, shimmer))

	draw_circle(center, radius + 50.0, Color("#091c27"))
	draw_arc(center, radius + 36.0, 0.0, TAU, 144, Color("#25414a", 0.58), 2.0, true)
	draw_arc(center, radius + 23.0, 0.0, TAU, 144, Color("#132f38", 0.82), 1.0, true)
	draw_circle(center, radius, Color("#10242a"))
	draw_circle(center, radius - 7.0, Color("#12292d"))

	for ring in range(3):
		var ring_radius := radius * (0.32 + float(ring) * 0.2)
		draw_arc(center, ring_radius, 0.0, TAU, 112, Color(0.38, 0.59, 0.53, 0.10), 1.0, true)
	for spoke in range(28):
		var angle := TAU * float(spoke) / 28.0
		var direction := Vector2.RIGHT.rotated(angle)
		draw_line(center + direction * (radius - 7.0), center + direction * (radius + 4.0),
				Color("#63756a", 0.42), 1.0, true)

	for detail in _decor:
		var p: Vector2 = center + detail["offset"]
		var size: float = detail["size"]
		var phase: float = detail["phase"]
		var tint := 0.08 + 0.035 * sin(_visual_time * 0.9 + phase)
		match int(detail["kind"]):
			0:
				draw_line(p, p + Vector2(-size, -size * 1.4), Color(0.58, 0.69, 0.59, tint + 0.08), 1.6, true)
				draw_line(p, p + Vector2(size * 0.8, -size * 1.6), Color(0.58, 0.69, 0.59, tint), 1.3, true)
			1:
				draw_circle(p, size, Color(0.31, 0.42, 0.42, tint + 0.07))
				draw_arc(p, size, 0.1, 2.5, 12, Color(0.61, 0.69, 0.59, tint), 1.0, true)
			_:
				draw_circle(p, 1.7, Color(0.9, 0.74, 0.48, tint * 2.5))

	_draw_beacon(center, radius)

	if _pulse_age < 0.72:
		var progress := _pulse_age / 0.72
		draw_arc(_pulse_position, lerpf(20.0, 220.0, progress), 0.0, TAU, 100,
				Color(1.0, 0.82, 0.48, 1.0 - progress), 3.0 * (1.0 - progress) + 0.8, true)

	for particle in _particles:
		var ratio: float = clampf(float(particle["life"]) / float(particle["max_life"]), 0.0, 1.0)
		var particle_color: Color = particle["color"]
		particle_color.a *= ratio
		draw_circle(particle["position"], float(particle["size"]) * ratio + 0.25, particle_color)


func _draw_beacon(center: Vector2, radius: float) -> void:
	var lamp_position := center + Vector2(0.0, -23.0)
	var beam_direction := Vector2.RIGHT.rotated(_visual_time * 0.16 + 0.3)
	var beam_end_a := lamp_position + beam_direction.rotated(-0.2) * radius * 2.25
	var beam_end_b := lamp_position + beam_direction.rotated(0.2) * radius * 2.25
	draw_colored_polygon(PackedVector2Array([lamp_position, beam_end_a, beam_end_b]),
			Color(1.0, 0.8, 0.47, 0.034))
	draw_circle(center + Vector2(0.0, 7.0), 52.0, Color(1.0, 0.72, 0.36, 0.045))
	draw_circle(center + Vector2(0.0, 7.0), 36.0, Color(1.0, 0.72, 0.36, 0.04))

	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-20, -35),
		center + Vector2(-15, -4),
		center + Vector2(-12, 21),
		center + Vector2(12, 21),
		center + Vector2(15, -4),
		center + Vector2(20, -35)
	]), Color("#293d42"))
	draw_rect(Rect2(center + Vector2(-20, -39), Vector2(40, 8)), Color("#59645c"), true)
	draw_rect(Rect2(center + Vector2(-15, -51), Vector2(30, 13)), Color("#927f59"), true)
	draw_rect(Rect2(center + Vector2(-11, -48), Vector2(22, 9)), Color("#e4c57f"), true)
	draw_circle(center + Vector2(0, -44), 4.0, Color("#fff1b7"))
	draw_circle(center + Vector2(0, -44), 9.0, Color(1.0, 0.77, 0.38, 0.16))
	draw_line(center + Vector2(-23, 24), center + Vector2(23, 24), Color("#52615b"), 3.0, true)
