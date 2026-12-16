extends SceneTree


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
	game.persist_settings = false
	game.audio.set_enabled(false)
	game.achievements.clear()
	assert(game.state == "menu", "Game should start at the title screen.")
	game.call("_open_achievements")
	assert(game.state == "achievements", "The title screen should open the badge collection.")
	game.call("_close_achievements")
	assert(game.state == "menu", "Closing badges should return to the title screen.")
	game.call("_open_settings")
	assert(game.state == "settings", "The title screen should open settings.")
	game.call("_on_setting_changed", "music_volume", 0.4)
	assert(is_equal_approx(game.audio.music_volume, 0.4), "Settings should update music volume.")
	game.call("_on_setting_changed", "effects_volume", 0.6)
	assert(is_equal_approx(game.audio.effects_volume, 0.6), "Settings should update effect volume.")
	game.call("_close_settings")
	assert(game.state == "menu", "Settings should return to the title screen.")

	game.call("_start_run")
	assert(game.state == "playing", "Starting a run should enter gameplay.")
	assert(game.world.player.health == 5, "Keeper should start with five hearts.")

	var start_x: float = game.world.player.position.x
	Input.action_press("move_right")
	game.call("_process", 0.4)
	Input.action_release("move_right")
	assert(game.world.player.position.x > start_x + 20.0, "WASD movement should move the keeper.")

	var before_dash: Vector2 = game.world.player.position
	game.simulate_step(0.05, {"movement": Vector2.RIGHT, "dash": true})
	assert(game.world.player.dash_cooldown > 0.0, "Pressing dash should start its cooldown.")
	assert(game.world.player.position.x > before_dash.x + 20.0, "Dash should move the keeper quickly.")
	assert(not game.world.player.take_hit(), "Dash should grant a brief invulnerability window.")

	var pulse_target = game.world.spawn_enemy("wisp", 1.0)
	pulse_target.position = game.world.player.position + Vector2(48.0, 0.0)
	game.world.trigger_pulse(game.world.player)
	assert(pulse_target.is_dead, "A lantern pulse should banish a nearby wisp.")
	assert(game.kills == 1, "Banishes should count toward the run score.")

	game.world.apply_upgrade("orbit")
	assert(game.world.player.orbit_count == 1, "Orbiting Ember should add one satellite.")
	var orbit_target = game.world.spawn_enemy("wisp", 1.0)
	orbit_target.position = game.world.player.orbit_world_positions()[0]
	game.world._update_enemies(0.01)
	assert(orbit_target.is_dead, "An orbiting ember should banish a shade it touches.")
	game.world.apply_upgrade("orbit")
	game.world.apply_upgrade("orbit")
	assert(game.world.player.orbit_count == 3, "Orbiting embers should cap at three satellites.")
	game.world.apply_upgrade("orbit")
	assert(game.world.player.orbit_damage == 2, "Further orbit upgrades should improve their damage.")

	var brute = game.world.spawn_enemy("brute", 1.0)
	brute.position = game.world.player.position + Vector2(220.0, 0.0)
	brute.attack_timer = 0.0
	brute.simulate(0.01, game.world.player.position)
	assert(brute.is_brute_winding, "A Brute should telegraph before charging.")
	var locked_charge_direction: Vector2 = brute.brute_charge_direction
	brute.simulate(0.8, game.world.player.position + Vector2(0.0, 180.0))
	assert(brute.is_brute_charging, "A Brute should charge after its warning.")
	assert(brute.brute_charge_direction.distance_to(locked_charge_direction) < 0.001,
			"The charge direction should stay locked during its wind-up.")
	var before_charge: Vector2 = brute.position
	brute.simulate(0.1, game.world.player.position)
	assert(brute.position.distance_to(before_charge) > 20.0, "A charging Brute should move decisively.")
	brute.is_dead = true
	game.world.enemies.erase(brute)
	brute.queue_free()

	var moth = game.world.spawn_enemy("moth", 1.0)
	moth.position = game.world.player.position + Vector2(220.0, 0.0)
	moth.attack_timer = 0.0
	moth.simulate(0.01, game.world.player.position)
	assert(moth.is_moth_winding, "A Moth should telegraph before its swoop.")
	var locked_swoop_direction: Vector2 = moth.moth_swoop_direction
	moth.simulate(0.5, game.world.player.position + Vector2(0.0, 180.0))
	assert(moth.is_moth_swooping, "A Moth should swoop after its warning.")
	assert(moth.moth_swoop_direction.distance_to(locked_swoop_direction) < 0.001,
			"The Moth swoop direction should stay locked during its wind-up.")
	var before_swoop: Vector2 = moth.position
	moth.simulate(0.1, game.world.player.position)
	assert(moth.position.distance_to(before_swoop) > 20.0, "A swooping Moth should dart quickly.")
	moth.is_dead = true
	game.world.enemies.erase(moth)
	moth.queue_free()

	for i in range(75):
		game.call("_process", 0.016)
		await process_frame
	assert(game.world.get_enemy_count() >= 0, "World simulation should remain valid.")

	game.call("_on_xp_collected", 5)
	assert(game.state == "upgrade", "Reaching the first threshold should open the upgrade draft.")
	assert(game.level >= 2, "Reaching the first threshold should increase the level.")
	assert(game.rerolls_left == 1, "A fresh run should start with one upgrade reroll.")
	game.call("_reroll_upgrades")
	assert(game.state == "upgrade" and game.upgrade_choices.size() == 3,
			"Rerolling should replace the draft with three fresh choices.")
	assert(game.rerolls_left == 0, "Rerolling should consume the run's reroll.")
	game.call("_reroll_upgrades")
	assert(game.state == "upgrade", "Rerolling without charges should keep the current choices.")
	game.call("_choose_upgrade", 0)
	while game.state == "upgrade":
		game.call("_choose_upgrade", 0)
	assert(game.state == "playing", "Picking an upgrade should resume the run.")

	var frozen_time: float = game.run_time
	game.call("_set_state", "paused")
	game.call("_process", 1.0)
	assert(is_equal_approx(game.run_time, frozen_time), "The timer should stop while paused.")
	game.call("_resume_run")
	assert(game.state == "playing", "Resume should return to gameplay.")

	game.call("_finish_run", true)
	assert(game.state == "victory", "A completed run should reach the victory screen.")
	assert(game.best_score > 0, "A completed run should produce a score.")

	game.call("_start_run")
	var cursor_target = game.world.spawn_enemy("wisp", 1.0)
	var other_target = game.world.spawn_enemy("wisp", 1.0)
	cursor_target.position = game.world.player.position + Vector2(130.0, 0.0)
	other_target.position = game.world.player.position + Vector2(0.0, 130.0)
	var focused = game.world.closest_enemy_to_point(
		game.world.player.position, cursor_target.position + Vector2(12.0, 0.0), 430.0, 64.0
	)
	assert(focused == cursor_target, "Mouse focus should prioritize the shade under the cursor.")
	assert(
		game.world.closest_enemy_to_point(
			game.world.player.position, Vector2(12000.0, 12000.0), 430.0, 64.0
		) == null,
		"Mouse focus should fall back when the cursor is not near a shade."
	)
	var caller = game.world.spawn_enemy("bellcaller", 1.0)
	caller.position = game.world.player.position + Vector2(280.0, 0.0)
	caller.attack_timer = 0.0
	assert(not caller.tick_bell_attack(0.01, game.world.player.position))
	assert(caller.is_bell_winding, "A Bellcaller should warn before shooting.")
	var locked_bell_target: Vector2 = caller.bell_target
	assert(caller.tick_bell_attack(0.9, game.world.player.position + Vector2(0.0, 180.0)))
	assert(caller.bell_target == locked_bell_target, "The Bellcaller shot should stay aimed at the warned position.")
	caller.is_dead = true
	game.world.enemies.erase(caller)
	caller.queue_free()

	game.upgrade_ranks = {"power": 3, "haste": 2, "pulse": 1}
	game.world.player.orbit_count = 3
	var available_evolutions: Array[Dictionary] = game.available_evolutions()
	assert(available_evolutions.size() == 2, "Both evolution recipes should unlock at their thresholds.")
	game.call("_show_upgrade")
	var offered_evolution := false
	for choice in game.upgrade_choices:
		if str(choice["id"]).begins_with("evo_"):
			offered_evolution = true
	assert(offered_evolution, "An unlocked evolution should be guaranteed in the next draft.")
	game.call("_set_state", "playing")
	var initial_damage: int = game.world.player.attack_damage
	game.upgrade_choices = [available_evolutions[0]]
	game.pending_upgrades = 1
	game.call("_set_state", "upgrade")
	game.call("_choose_upgrade", 0)
	assert(game.world.player.starfire, "Solar Lance should visually evolve the lantern bolts.")
	assert(game.world.player.attack_damage == initial_damage + 2, "Solar Lance should add bolt damage.")
	assert(game.chosen_evolutions.has("evo_starfire"), "Chosen evolutions should not be offered again.")
	assert(bool(game.achievements.get("solar_lance", false)), "Solar Lance should unlock its badge.")
	assert(str(game.hud.data.get("badge_toast_name_en", "")) == "Solar Lance",
			"Unlocking a badge should show an immediate toast.")
	var remaining_evolutions: Array[Dictionary] = game.available_evolutions()
	assert(remaining_evolutions.size() == 1, "The selected evolution should be removed from future drafts.")
	game.upgrade_choices = [remaining_evolutions[0]]
	game.pending_upgrades = 1
	game.call("_set_state", "upgrade")
	game.call("_choose_upgrade", 0)
	assert(game.world.player.orbit_crown, "Cinder Crown should evolve the orbiting embers.")
	assert(game.world.player.pulse_damage == 4, "Cinder Crown should empower the pulse.")
	assert(bool(game.achievements.get("cinder_crown", false)), "Cinder Crown should unlock its badge.")

	game.call("_start_run")
	game.run_time = 300.0
	game._boss_spawned = true
	game.call("_finish_run", true)
	assert(game.state == "victory", "A standard run should end in victory at dawn.")
	assert(bool(game.hud.data.get("can_continue", false)), "Victory should offer Beyond Dawn.")
	assert(bool(game.achievements.get("first_dawn", false)), "Victory should unlock First Dawn.")
	assert(bool(game.achievements.get("untouched", false)), "A hit-free run should unlock Untouched.")
	game.call("_continue_endless")
	assert(game.state == "playing", "Victory should allow continuing into endless mode.")
	assert(game.run_mode == "endless", "Continuing past dawn should switch to endless mode.")
	assert(bool(game.achievements.get("beyond_dawn", false)), "Entering endless mode should unlock Nightfarer.")
	game.simulate_step(0.5)
	assert(game.state == "playing" and game.run_time > 300.4,
			"Endless mode should keep counting past five minutes.")
	assert(is_equal_approx(game._next_boss_time, 375.0), "The next endless boss should be scheduled.")
	game.run_time = 375.1
	game.call("_update_spawning", 0.1)
	assert(game.world.get_enemy_count_by_kind("drowned") >= 1,
			"Endless mode should summon another Drowned boss.")
	game.run_time = 419.9
	game.simulate_step(0.2)
	assert(bool(game.achievements.get("deep_watch", false)),
			"Holding the endless watch past seven minutes should unlock its badge.")
	game.call("_finish_run", false)
	assert(game.state == "game_over", "An endless run should still finish when the keeper falls.")

	game.call("_start_run")
	game.call("_on_enemy_killed", Vector2.ZERO, "drowned")
	assert(bool(game.achievements.get("boss_slayer", false)), "Felling a Drowned should unlock its badge.")
	var enrage_boss = game.world.spawn_enemy("drowned", 1.0)
	enrage_boss.position = game.world.player.position + Vector2(260.0, 0.0)
	enrage_boss.attack_timer = 0.0
	enrage_boss.tick_boss_attack(0.01, game.world.player.position)
	assert(enrage_boss.is_charging and not enrage_boss.radial_attack,
			"A healthy Drowned should telegraph an aimed shot first.")
	enrage_boss._charge_timer = 0.0
	var bolts_before_boss: int = game.world.dark_bolts.size()
	game.world._update_enemies(0.01)
	assert(game.world.dark_bolts.size() == bolts_before_boss + 1,
			"A healthy Drowned should fire one aimed bolt.")
	enrage_boss.hp = int(enrage_boss.max_hp / 2) + 1
	enrage_boss.take_damage(2, Vector2.RIGHT)
	assert(enrage_boss.enraged, "The Drowned should enter its rage below half health.")
	assert(game.world.boss_enraged(), "The world should report the boss enrage state.")
	enrage_boss.is_charging = true
	enrage_boss.radial_attack = false
	enrage_boss._charge_timer = 0.0
	bolts_before_boss = game.world.dark_bolts.size()
	game.world._update_enemies(0.01)
	assert(game.world.dark_bolts.size() == bolts_before_boss + 3,
			"The enraged Drowned should fire a three-way aimed spread.")
	enrage_boss.is_charging = true
	enrage_boss.radial_attack = true
	enrage_boss._charge_timer = 0.0
	bolts_before_boss = game.world.dark_bolts.size()
	game.world._update_enemies(0.01)
	assert(game.world.dark_bolts.size() == bolts_before_boss + 10,
			"The enraged Drowned should fire a ten-way radial volley.")
	game.audio.shutdown()
	root.remove_child(game)
	game.free()
	await process_frame
	await process_frame
	print("GLOAMWATCH_SMOKE_TEST: PASS")
	quit(0)
