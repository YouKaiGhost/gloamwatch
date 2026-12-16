extends SceneTree

const TICK := 0.1
const MAX_STEPS := 3400


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed_scene := load("res://scenes/main.tscn")
	assert(packed_scene != null, "Main scene should load.")
	var game = packed_scene.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.persist_records = false
	game.audio.set_enabled(false)
	game._rng.seed = 246813579
	game.world._rng.seed = 975318642
	game.call("_start_run")

	var steps := 0
	while (game.state == "playing" or game.state == "upgrade") and steps < MAX_STEPS:
		if game.state == "upgrade":
			game.call("_choose_upgrade", _best_upgrade_index(game))
			continue

		var movement := _bot_movement(game)
		var pulse_now := _should_pulse(game)
		game.simulate_step(TICK, {"movement": movement, "pulse": pulse_now}, false)
		steps += 1
		if steps % 100 == 0:
			await process_frame
		if steps % 500 == 0:
			print(
				"FULL_RUN_PROGRESS: t=%.0fs hp=%d shades=%d phase=%d"
				% [game.run_time, game.world.player.health, game.world.get_enemy_count(), game.phase_index]
			)

	var failure := ""
	if game.run_time < game.RUN_LENGTH:
		var player = game.world.player
		var threat_summary := PackedStringArray()
		if player != null:
			for enemy in game.world.enemies:
				threat_summary.append("%s@%.0f" % [enemy.kind, player.position.distance_to(enemy.position)])
		failure = "ended at %.1fs in state %s (hp=%d, enemies=%d, phase=%d)" % [
			game.run_time,
			game.state,
			game.world.player.health if game.world.player != null else 0,
			game.world.get_enemy_count(),
			game.phase_index
		]
		if player != null:
			failure += " kills=%d level=%d pos=%s threats=[%s]" % [
				game.kills,
				game.level,
				str(player.position),
				", ".join(threat_summary)
			]
	elif game.state != "victory":
		failure = "five minutes elapsed but final state was %s" % game.state
	elif game.phase_index != 3:
		failure = "did not reach the final tide phase"
	elif game.world.boss_attacks_fired < 2:
		failure = "The Drowned only fired %d attacks" % game.world.boss_attacks_fired
	elif game.world.boss_aimed_attacks_fired < 1:
		failure = "no warned aimed shot was fired"
	elif game.world.boss_radial_attacks_fired < 1:
		failure = "no warned radial volley was fired"
	elif game.world.brute_charges_started < 1:
		failure = "no Brute charge warning was triggered"
	elif game.world.moth_swoops_started < 1:
		failure = "no Moth swoop warning was triggered"
	elif game.world.bell_shots_fired < 1:
		failure = "no Bellcaller shot was fired"
	elif game.chosen_evolutions.is_empty():
		failure = "no evolution was selected (ranks=%s, orbits=%d)" % [
			str(game.upgrade_ranks),
			game.world.player.orbit_count
		]

	if not failure.is_empty():
		push_error("FULL_RUN_TEST: FAIL — " + failure)
		_cleanup_and_quit(game, 1)
		return

	print(
		"FULL_RUN_TEST: PASS — time=%.1fs kills=%d level=%d orbits=%d evolutions=%d brute_charges=%d moth_swoops=%d bell_shots=%d boss_attacks=%d radial=%d"
		% [
			game.run_time,
			game.kills,
			game.level,
			game.world.player.orbit_count,
			game.chosen_evolutions.size(),
			game.world.brute_charges_started,
			game.world.moth_swoops_started,
			game.world.bell_shots_fired,
			game.world.boss_attacks_fired,
			game.world.boss_radial_attacks_fired
		]
	)
	_cleanup_and_quit(game, 0)


func _cleanup_and_quit(game, exit_code: int) -> void:
	game.audio.shutdown()
	root.remove_child(game)
	game.free()
	await process_frame
	await process_frame
	quit(exit_code)


func _bot_movement(game) -> Vector2:
	var game_world = game.world
	var player = game_world.player
	var center: Vector2 = game_world.arena_center()
	var orbit_angle: float = game.run_time * 0.86
	var orbit_target: Vector2 = center + Vector2.RIGHT.rotated(orbit_angle) * 132.0
	var movement: Vector2 = (orbit_target - player.position).normalized()
	var center_offset: Vector2 = player.position - center
	if center_offset.length() > game_world.arena_radius() * 0.70:
		var inward := -center_offset.normalized()
		movement = (movement * 0.3 + inward * 0.7).normalized()
	var nearest = game_world.closest_enemy(player.position, 350.0)
	var avoidance := Vector2.ZERO
	for enemy in game_world.enemies:
		if enemy.is_dead:
			continue
		var offset: Vector2 = player.position - enemy.position
		var distance := offset.length()
		if distance < 235.0 and distance > 0.0:
			var weight := (235.0 - distance) / 235.0
			avoidance += offset.normalized() * weight * weight
	if avoidance.length_squared() > 0.01:
		movement = (movement * 0.2 + avoidance.normalized() * 0.8).normalized()
	if nearest != null:
		var away: Vector2 = player.position - nearest.position
		if away.length_squared() > 0.0:
			if nearest.kind == "bellcaller" and nearest.is_bell_winding:
				var sidestep: Vector2 = (nearest.bell_target - nearest.position).orthogonal()
				if sidestep.dot(movement) < 0.0:
					sidestep = -sidestep
				movement = sidestep
			elif nearest.kind == "moth" and nearest.is_moth_winding:
				var sidestep: Vector2 = nearest.moth_swoop_direction.orthogonal()
				if sidestep.dot(movement) < 0.0:
					sidestep = -sidestep
				movement = sidestep
			elif nearest.kind == "moth" and nearest.is_moth_swooping:
				var sidestep: Vector2 = away.normalized().orthogonal()
				if sidestep.dot(movement) < 0.0:
					sidestep = -sidestep
				movement = sidestep
			elif nearest.kind == "brute" and nearest.is_brute_winding:
				var sidestep: Vector2 = nearest.brute_charge_direction.orthogonal()
				if sidestep.dot(movement) < 0.0:
					sidestep = -sidestep
				movement = sidestep
			elif nearest.kind == "brute" and nearest.is_brute_charging:
				var sidestep: Vector2 = away.normalized().orthogonal()
				if sidestep.dot(movement) < 0.0:
					sidestep = -sidestep
				movement = sidestep
			elif nearest.kind == "drowned" and nearest.is_charging:
				if nearest.radial_attack:
					var tangent := away.normalized().orthogonal()
					if tangent.dot(movement) < 0.0:
						tangent = -tangent
					movement = tangent
				else:
					var aim_direction: Vector2 = (nearest.charge_target - nearest.position).normalized()
					var dodge_direction := aim_direction.orthogonal()
					if dodge_direction.dot(movement) < 0.0:
						dodge_direction = -dodge_direction
					movement = dodge_direction
			elif away.length() < 190.0:
				movement = (movement * 0.22 + away.normalized() * 0.78).normalized()

	var winding_bellcaller
	var bellcaller_distance := INF
	for enemy in game_world.enemies:
		if enemy.kind != "bellcaller" or not enemy.is_bell_winding:
			continue
		var distance_to_bellcaller: float = player.position.distance_to(enemy.position)
		if distance_to_bellcaller < bellcaller_distance:
			winding_bellcaller = enemy
			bellcaller_distance = distance_to_bellcaller
	var urgent_bell_warning := false
	if winding_bellcaller != null:
		urgent_bell_warning = (
			bellcaller_distance < 380.0
			and player.position.distance_to(winding_bellcaller.bell_target) < 120.0
			and (nearest == null or player.position.distance_to(nearest.position) > 105.0)
		)
	if urgent_bell_warning:
		var aim_direction: Vector2 = (winding_bellcaller.bell_target - winding_bellcaller.position).normalized()
		var dodge_direction: Vector2 = aim_direction.orthogonal()
		if dodge_direction.dot(movement) < 0.0:
			dodge_direction = -dodge_direction
		movement = dodge_direction

	for dark_bolt in game_world.dark_bolts:
		var offset: Vector2 = player.position - dark_bolt.position
		if offset.length() < 145.0 and dark_bolt.velocity.dot(offset.normalized()) > 0.0:
			var dodge_direction: Vector2 = dark_bolt.velocity.normalized().orthogonal()
			if dodge_direction.dot(offset) < 0.0:
				dodge_direction = -dodge_direction
			movement = (movement * 0.18 + dodge_direction * 0.82).normalized()

	return movement


func _should_pulse(game) -> bool:
	var player = game.world.player
	if player.pulse_cooldown > 0.0:
		return false
	for enemy in game.world.enemies:
		if not enemy.is_dead and player.position.distance_to(enemy.position) <= player.pulse_radius + enemy.radius + 16.0:
			return true
	for dark_bolt in game.world.dark_bolts:
		if player.position.distance_to(dark_bolt.position) <= 90.0:
			return true
	return false



func _best_upgrade_index(game) -> int:
	var best_index := 0
	var best_score := -INF
	var player = game.world.player
	for i in range(game.upgrade_choices.size()):
		var upgrade_id: String = game.upgrade_choices[i]["id"]
		var choice_score := 0.0
		match upgrade_id:
			"evo_starfire":
				choice_score = 250.0
			"evo_crown":
				choice_score = 250.0
			"heart":
				choice_score = 38.0 + (100.0 if player.health < player.max_health else 0.0)
				if player.health <= 2:
					choice_score += 300.0
			"power":
				choice_score = 105.0 if int(game.upgrade_ranks.get("power", 0)) < 3 else 48.0
			"haste":
				choice_score = 160.0 if int(game.upgrade_ranks.get("haste", 0)) < 2 else 68.0
			"pierce":
				choice_score = 66.0
			"orbit":
				choice_score = 112.0 if player.orbit_count < 3 else 45.0
			"pulse":
				choice_score = 150.0 if player.orbit_count >= 3 and int(game.upgrade_ranks.get("pulse", 0)) < 1 else 58.0
			"swift":
				choice_score = 62.0
			"reach":
				choice_score = 42.0
		if choice_score > best_score:
			best_score = choice_score
			best_index = i
	return best_index
