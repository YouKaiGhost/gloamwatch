extends Node2D

const WorldScript = preload("res://scripts/game_world.gd")
const HudScript = preload("res://scripts/hud.gd")
const AudioScript = preload("res://scripts/audio_manager.gd")

const RUN_LENGTH := 300.0
const RUN_PHASES := [
	{
		"end": 60.0,
		"title_zh": "潮线 I · 雾起",
		"title_en": "TIDE I · FIRST MIST",
		"subtitle_zh": "潮影正在试探海岸。",
		"subtitle_en": "The shades are testing the shore.",
		"interval": 2.5,
		"floor": 2.1,
		"cap": 17,
		"pack": 0.0,
		"triple": 0.0
	},
	{
		"end": 145.0,
		"title_zh": "潮线 II · 回潮",
		"title_en": "TIDE II · RETURNING TIDE",
		"subtitle_zh": "更快的潮影正在靠近。",
		"subtitle_en": "Faster shadows are closing in.",
		"interval": 1.95,
		"floor": 1.55,
		"cap": 27,
		"pack": 0.3,
		"triple": 0.0
	},
	{
		"end": 205.0,
		"title_zh": "潮线 III · 黑水",
		"title_en": "TIDE III · BLACK WATER",
		"subtitle_zh": "海雾正在吞没礁石。",
		"subtitle_en": "The black water is rising.",
		"interval": 1.52,
		"floor": 1.18,
		"cap": 38,
		"pack": 0.42,
		"triple": 0.1
	},
	{
		"end": RUN_LENGTH,
		"title_zh": "黎明之前 · 溺亡者",
		"title_en": "BEFORE DAWN · THE DROWNED",
		"subtitle_zh": "看清预警，躲开红色标记。",
		"subtitle_en": "Read the warning. Leave the red mark.",
		"interval": 1.45,
		"floor": 1.15,
		"cap": 34,
		"pack": 0.32,
		"triple": 0.06
	}
]

const ENDLESS_PHASE := {
	"title_zh": "无尽守夜 · 长夜未央",
	"title_en": "BEYOND DAWN · THE LONG NIGHT",
	"subtitle_zh": "黎明之后，潮影不息。",
	"subtitle_en": "Past dawn, the tide does not sleep.",
	"interval": 1.45,
	"floor": 1.05,
	"cap": 36,
	"pack": 0.34,
	"triple": 0.07
}

const UPGRADE_POOL := [
	{
		"id": "power",
		"name_zh": "余烬锋芒",
		"name_en": "Hotter Embers",
		"desc_zh": "灵焰伤害 +1",
		"desc_en": "Lantern bolts deal +1 damage.",
		"icon": "✦"
	},
	{
		"id": "haste",
		"name_zh": "急燃灯芯",
		"name_en": "Quick Wick",
		"desc_zh": "攻击速度提升 18%",
		"desc_en": "Fire lantern bolts 18% faster.",
		"icon": "↟"
	},
	{
		"id": "swift",
		"name_zh": "潮间疾行",
		"name_en": "Fleetfoot",
		"desc_zh": "移动速度 +24",
		"desc_en": "Move 24 pixels faster per second.",
		"icon": "➤"
	},
	{
		"id": "reach",
		"name_zh": "长明之眼",
		"name_en": "Far Sight",
		"desc_zh": "自动索敌范围 +65",
		"desc_en": "Acquire shadows from farther away.",
		"icon": "◎"
	},
	{
		"id": "heart",
		"name_zh": "守夜人的心",
		"name_en": "Keeper's Heart",
		"desc_zh": "最大生命 +1，并完全恢复",
		"desc_en": "Gain 1 maximum heart and fully heal.",
		"icon": "♥"
	},
	{
		"id": "pierce",
		"name_zh": "穿雾之火",
		"name_en": "Piercing Light",
		"desc_zh": "灵焰可额外穿透 1 个敌人",
		"desc_en": "Lantern bolts pierce one extra shadow.",
		"icon": "⟶"
	},
	{
		"id": "pulse",
		"name_zh": "扩散光环",
		"name_en": "Wide Beacon",
		"desc_zh": "脉冲范围 +34，冷却 -1 秒",
		"desc_en": "Pulse farther and recharge 1 second sooner.",
		"icon": "◉"
	},
	{
		"id": "orbit",
		"name_zh": "余烬伴星",
		"name_en": "Orbiting Ember",
		"desc_zh": "获得环绕余烬，触碰潮影造成伤害",
		"desc_en": "Gain a circling ember that burns nearby shades.",
		"icon": "✦"
	}
]
const ACHIEVEMENTS := [
	{
		"id": "first_dawn",
		"name_zh": "初见黎明",
		"name_en": "First Dawn",
		"desc_zh": "在标准守夜中撑过五分钟。",
		"desc_en": "Survive five minutes in a standard watch."
	},
	{
		"id": "untouched",
		"name_zh": "不染潮雾",
		"name_en": "Untouched",
		"desc_zh": "一次都不受伤地迎来黎明。",
		"desc_en": "Reach dawn without taking a single hit."
	},
	{
		"id": "boss_slayer",
		"name_zh": "退潮者",
		"name_en": "Tidebreaker",
		"desc_zh": "驱散一只溺亡者。",
		"desc_en": "Banish a Drowned."
	},
	{
		"id": "solar_lance",
		"name_zh": "日冕长枪",
		"name_en": "Solar Lance",
		"desc_zh": "完成日冕长枪进化。",
		"desc_en": "Forge the Solar Lance evolution."
	},
	{
		"id": "cinder_crown",
		"name_zh": "余烬王冠",
		"name_en": "Cinder Crown",
		"desc_zh": "完成余烬王冠进化。",
		"desc_en": "Forge the Cinder Crown evolution."
	},
	{
		"id": "beyond_dawn",
		"name_zh": "长夜行者",
		"name_en": "Nightfarer",
		"desc_zh": "进入无尽守夜模式。",
		"desc_en": "Enter Beyond Dawn endless mode."
	},
	{
		"id": "deep_watch",
		"name_zh": "七分钟守夜",
		"name_en": "Seven-Minute Watch",
		"desc_zh": "在无尽守夜中坚持到 07:00。",
		"desc_en": "Hold the endless watch past 07:00."
	}
]

const EVOLUTION_POOL := [
	{
		"id": "evo_starfire",
		"name_zh": "日冕长枪",
		"name_en": "Solar Lance",
		"desc_zh": "灵焰伤害 +2、穿透 +2、攻速提升",
		"desc_en": "Bolts gain damage, pierce and fire faster.",
		"icon": "✦"
	},
	{
		"id": "evo_crown",
		"name_zh": "余烬王冠",
		"name_en": "Cinder Crown",
		"desc_zh": "强化脉冲，并加快、强化环绕余烬",
		"desc_en": "Empower the pulse and orbiting embers.",
		"icon": "◉"
	}
]

var world
var hud
var audio
var state: String = "menu"
var run_mode: String = "standard"
var run_time: float = 0.0
var spawn_timer: float = 1.0
var level: int = 1
var xp: int = 0
var xp_goal: int = 5
var kills: int = 0
var score: int = 0
var best_time: float = 0.0
var best_score: int = 0
var persist_records: bool = true
var persist_settings: bool = true
var pending_upgrades: int = 0
var upgrade_choices: Array = []
var upgrade_ranks: Dictionary = {}
var chosen_evolutions: Dictionary = {}
var rerolls_left: int = 1
var achievements: Dictionary = {}
var hits_taken: int = 0
var _boss_spawned: bool = false
var _next_boss_time: float = 375.0
var phase_index: int = -1
var phase_banner_timer: float = 0.0
var _badge_toast_timer: float = 0.0
var _badge_toast_entry: Dictionary = {}
var _settings_return_state: String = "menu"
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	world = WorldScript.new()
	add_child(world)
	hud = HudScript.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.z_index = 100
	add_child(hud)
	audio = AudioScript.new()
	add_child(audio)

	hud.start_pressed.connect(_start_run)
	hud.pause_pressed.connect(func() -> void: _set_state("paused"))
	hud.resume_pressed.connect(_resume_run)
	hud.restart_pressed.connect(_start_run)
	hud.menu_pressed.connect(_return_to_menu)
	hud.upgrade_chosen.connect(_choose_upgrade)
	hud.reroll_pressed.connect(_reroll_upgrades)
	hud.music_toggled.connect(_toggle_music)
	hud.continue_pressed.connect(_continue_endless)
	hud.settings_pressed.connect(_open_settings)
	hud.settings_closed.connect(_close_settings)
	hud.setting_changed.connect(_on_setting_changed)
	hud.achievements_pressed.connect(_open_achievements)
	hud.achievements_closed.connect(_close_achievements)

	world.player_hit.connect(_on_player_hit)
	world.player_died.connect(_on_player_died)
	world.enemy_killed.connect(_on_enemy_killed)
	world.xp_collected.connect(_on_xp_collected)
	world.health_collected.connect(_on_health_collected)
	world.bolt_fired.connect(_on_bolt_fired)
	world.pulse_fired.connect(_on_pulse_fired)
	world.dash_triggered.connect(_on_dash_triggered)
	world.boss_spawned.connect(_on_boss_spawned)

	_load_record()
	_set_state("menu")


func _process(delta: float) -> void:
	simulate_step(delta)


func simulate_step(delta: float, controls: Dictionary = {}, refresh_hud: bool = true) -> void:
	if _badge_toast_timer > 0.0:
		_badge_toast_timer = maxf(0.0, _badge_toast_timer - delta)
	if state == "playing":
		if run_mode == "endless":
			run_time += delta
			if run_time >= 420.0:
				_unlock_achievement("deep_watch")
		else:
			run_time = minf(RUN_LENGTH, run_time + delta)
		_update_spawning(delta)
		world.simulate(delta, controls)
		if state == "playing" and run_mode != "endless" and run_time >= RUN_LENGTH:
			_finish_run(true)
	else:
		world.animate(delta)
	if refresh_hud:
		_update_hud()


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if state == "playing":
			_set_state("paused")
		elif state == "paused":
			_resume_run()
		elif state == "settings":
			_close_settings()
		elif state == "achievements":
			_close_achievements()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if state == "menu":
			_start_run()
		elif state == "paused":
			_resume_run()
		elif state == "game_over" or state == "victory":
			_start_run()
	elif event.keycode == KEY_C and state == "victory":
		_continue_endless()
	elif state == "upgrade" and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		_choose_upgrade(event.keycode - KEY_1)
	elif state == "upgrade" and event.keycode == KEY_R:
		_reroll_upgrades()
	elif event.keycode == KEY_P:
		if state == "playing":
			_set_state("paused")
		elif state == "paused":
			_resume_run()
	elif event.keycode == KEY_L:
		hud.toggle_language()
	elif event.keycode == KEY_M:
		_toggle_music()
	elif event.keycode == KEY_F11:
		var current_mode := DisplayServer.window_get_mode()
		if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _start_run() -> void:
	world.start_run()
	run_mode = "standard"
	run_time = 0.0
	spawn_timer = 1.2
	level = 1
	xp = 0
	xp_goal = 5
	kills = 0
	score = 0
	hits_taken = 0
	pending_upgrades = 0
	upgrade_choices.clear()
	upgrade_ranks.clear()
	chosen_evolutions.clear()
	rerolls_left = 1
	_boss_spawned = false
	_next_boss_time = 375.0
	phase_index = -1
	phase_banner_timer = 0.0
	_badge_toast_timer = 0.0
	_badge_toast_entry = {}
	_set_state("playing")
	audio.start_music()


func _resume_run() -> void:
	if state == "paused":
		_set_state("playing")


func _return_to_menu() -> void:
	run_mode = "standard"
	_badge_toast_timer = 0.0
	_badge_toast_entry = {}
	if world != null:
		world.start_run()
		world.player = null
	_set_state("menu")


func _continue_endless() -> void:
	if state != "victory" or run_mode != "standard":
		return
	run_mode = "endless"
	_next_boss_time = run_time + 75.0
	phase_banner_timer = 4.0
	_unlock_achievement("beyond_dawn")
	_set_state("playing")
	audio.start_music()


func _update_spawning(delta: float) -> void:
	phase_banner_timer = maxf(0.0, phase_banner_timer - delta)
	var next_phase := _phase_for_time(run_time)
	if run_mode == "endless":
		next_phase = RUN_PHASES.size() - 1
	if next_phase != phase_index:
		phase_index = next_phase
		phase_banner_timer = 3.8

	if not _boss_spawned and run_time >= 205.0:
		_boss_spawned = true
		world.spawn_enemy("drowned", 1.0 + run_time / 52.0)
	if run_mode == "endless" and run_time >= _next_boss_time:
		_next_boss_time += 75.0
		world.spawn_enemy("drowned", 1.0 + run_time / 52.0)

	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var phase: Dictionary = ENDLESS_PHASE if run_mode == "endless" else RUN_PHASES[phase_index]
	var living_cap := int(phase["cap"])
	if run_mode == "endless":
		living_cap += mini(24, int((run_time - RUN_LENGTH) / 60.0) * 4)
	if world.get_enemy_count() < living_cap:
		var difficulty := 1.0 + run_time / 48.0
		var count := 1
		if _rng.randf() < float(phase["pack"]):
			count = 2
		if _rng.randf() < float(phase["triple"]):
			count = 3
		for i in range(count):
			world.spawn_enemy(_pick_enemy_kind(), difficulty)
	var phase_start: float = 0.0
	if run_mode == "endless":
		phase_start = RUN_LENGTH
	elif phase_index > 0:
		phase_start = float(RUN_PHASES[phase_index - 1]["end"])
	var phase_age := run_time - phase_start
	var interval := maxf(float(phase["floor"]), float(phase["interval"]) - phase_age * 0.0035)
	spawn_timer = interval * _rng.randf_range(0.78, 1.2)


func _phase_for_time(time: float) -> int:
	for index in range(RUN_PHASES.size() - 1):
		if time < float(RUN_PHASES[index]["end"]):
			return index
	return RUN_PHASES.size() - 1


func _pick_enemy_kind() -> String:
	var roll := _rng.randf()
	match phase_index:
		0:
			return "wisp"
		1:
			if roll < 0.18:
				return "brute"
			if run_time >= 88.0 and roll > 0.82:
				return "moth"
		2:
			if roll < 0.3:
				return "brute"
			if roll > 0.98 and world.get_enemy_count_by_kind("bellcaller") == 0:
				return "bellcaller"
			if roll > 0.7:
				return "moth"
		_:
			if roll < 0.26:
				return "brute"
			if roll > 0.95 and world.get_enemy_count_by_kind("bellcaller") == 0:
				return "bellcaller"
			if roll > 0.6:
				return "moth"
	return "wisp"


func _on_player_hit(_health: int) -> void:
	hits_taken += 1
	audio.play_effect("hurt")


func _on_player_died() -> void:
	_finish_run(false)


func _on_enemy_killed(_position: Vector2, kind: String) -> void:
	kills += 1
	if kind == "drowned":
		audio.play_effect("boss")
		_unlock_achievement("boss_slayer")


func _on_xp_collected(amount: int) -> void:
	xp += amount
	audio.play_effect("collect")
	while xp >= xp_goal:
		xp -= xp_goal
		level += 1
		xp_goal += 3
		pending_upgrades += 1
	if pending_upgrades > 0 and state == "playing":
		_show_upgrade()


func _on_health_collected() -> void:
	audio.play_effect("collect")


func _on_bolt_fired() -> void:
	audio.play_effect("shot")


func _on_pulse_fired() -> void:
	audio.play_effect("pulse")


func _on_dash_triggered() -> void:
	audio.play_effect("dash")


func _on_boss_spawned() -> void:
	phase_banner_timer = maxf(phase_banner_timer, 4.2)
	audio.play_effect("boss")


func _toggle_music() -> void:
	if audio != null:
		audio.toggle_music()
		_update_hud()


func _open_settings() -> void:
	if state != "menu" and state != "paused":
		return
	_settings_return_state = state
	_set_state("settings")


func _close_settings() -> void:
	if state == "settings":
		_set_state(_settings_return_state)


func _open_achievements() -> void:
	if state == "menu":
		_set_state("achievements")


func _close_achievements() -> void:
	if state == "achievements":
		_set_state("menu")


func _unlock_achievement(achievement_id: String) -> void:
	if bool(achievements.get(achievement_id, false)):
		return
	achievements[achievement_id] = true
	for achievement in ACHIEVEMENTS:
		if achievement["id"] == achievement_id:
			_badge_toast_entry = achievement.duplicate(true)
			_badge_toast_timer = 3.6
			break
	if persist_records:
		_save_achievements()


func _on_setting_changed(setting_name: String, value: float) -> void:
	match setting_name:
		"music_volume":
			audio.set_music_volume(value)
		"effects_volume":
			audio.set_effects_volume(value)
	if persist_settings:
		_save_settings()
	_update_hud()


func _show_upgrade() -> void:
	var pool: Array = UPGRADE_POOL.duplicate(true)
	upgrade_choices.clear()
	var evolutions := available_evolutions()
	if not evolutions.is_empty():
		var evolution_index := _rng.randi_range(0, evolutions.size() - 1)
		upgrade_choices.append(evolutions.pop_at(evolution_index))
	pool.append_array(evolutions)
	while upgrade_choices.size() < 3:
		var index := _rng.randi_range(0, pool.size() - 1)
		var choice: Dictionary = pool.pop_at(index)
		if choice["id"] == "orbit" and world.player.orbit_count >= 3:
			choice["name_zh"] = "余烬共鸣"
			choice["name_en"] = "Ember Resonance"
			choice["desc_zh"] = "环绕余烬伤害 +1"
			choice["desc_en"] = "Orbiting embers deal +1 damage."
		upgrade_choices.append(choice)
	audio.play_effect("level")
	_set_state("upgrade")


func _reroll_upgrades() -> void:
	if state != "upgrade" or rerolls_left <= 0:
		return
	rerolls_left -= 1
	_show_upgrade()


func _choose_upgrade(index: int) -> void:
	if state != "upgrade" or index < 0 or index >= upgrade_choices.size():
		return
	var upgrade_id: String = upgrade_choices[index]["id"]
	world.apply_upgrade(upgrade_id)
	if upgrade_id.begins_with("evo_"):
		chosen_evolutions[upgrade_id] = true
		if upgrade_id == "evo_starfire":
			_unlock_achievement("solar_lance")
		elif upgrade_id == "evo_crown":
			_unlock_achievement("cinder_crown")
	else:
		upgrade_ranks[upgrade_id] = int(upgrade_ranks.get(upgrade_id, 0)) + 1
	pending_upgrades = maxi(0, pending_upgrades - 1)
	if pending_upgrades > 0:
		_show_upgrade()
	else:
		upgrade_choices.clear()
		_set_state("playing")


func available_evolutions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if (
		int(upgrade_ranks.get("power", 0)) >= 3
		and int(upgrade_ranks.get("haste", 0)) >= 2
		and not chosen_evolutions.get("evo_starfire", false)
	):
		result.append(EVOLUTION_POOL[0].duplicate(true))
	if (
		world != null
		and world.player != null
		and world.player.orbit_count >= 3
		and int(upgrade_ranks.get("pulse", 0)) >= 1
		and not chosen_evolutions.get("evo_crown", false)
	):
		result.append(EVOLUTION_POOL[1].duplicate(true))
	return result


func _finish_run(won: bool) -> void:
	if state == "victory" or state == "game_over":
		return
	score = int(run_time * 12.0) + kills * 35 + (level - 1) * 100
	if run_time > best_time:
		best_time = run_time
	if score > best_score:
		best_score = score
	if won:
		_unlock_achievement("first_dawn")
		if hits_taken == 0:
			_unlock_achievement("untouched")
	if persist_records:
		_save_record()
	_set_state("victory" if won else "game_over")


func _set_state(new_state: String) -> void:
	state = new_state
	if hud != null:
		hud.set_state(state)
		_update_hud()


func _update_hud() -> void:
	if hud == null:
		return
	var current_health := 0
	var maximum_health := 5
	var pulse_cooldown := 0.0
	var pulse_cooldown_max := 7.5
	var dash_cooldown := 0.0
	var dash_cooldown_max := 3.2
	if world != null and world.player != null:
		current_health = world.player.health
		maximum_health = world.player.max_health
		pulse_cooldown = world.player.pulse_cooldown
		pulse_cooldown_max = world.player.pulse_cooldown_max
		dash_cooldown = world.player.dash_cooldown
		dash_cooldown_max = world.player.dash_cooldown_max
	var current_phase: Dictionary = RUN_PHASES[clampi(phase_index, 0, RUN_PHASES.size() - 1)]
	if run_mode == "endless":
		current_phase = ENDLESS_PHASE
	var achievement_list: Array[Dictionary] = []
	var achievement_count := 0
	for achievement in ACHIEVEMENTS:
		var entry: Dictionary = achievement.duplicate(true)
		var unlocked := bool(achievements.get(achievement["id"], false))
		entry["unlocked"] = unlocked
		if unlocked:
			achievement_count += 1
		achievement_list.append(entry)
	var data := {
		"elapsed": run_time,
		"duration": RUN_LENGTH,
		"endless": run_mode == "endless",
		"can_continue": state == "victory" and run_mode == "standard",
		"health": current_health,
		"max_health": maximum_health,
		"xp": xp,
		"xp_goal": xp_goal,
		"level": level,
		"kills": kills,
		"score": score,
		"best_time": best_time,
		"best_score": best_score,
		"pulse_cooldown": pulse_cooldown,
		"pulse_cooldown_max": pulse_cooldown_max,
		"dash_cooldown": dash_cooldown,
		"dash_cooldown_max": dash_cooldown_max,
		"orbit_count": world.player.orbit_count if world != null and world.player != null else 0,
		"orbit_damage": world.player.orbit_damage if world != null and world.player != null else 0,
		"boss_ratio": world.boss_health_ratio() if world != null else -1.0,
		"boss_enraged": world.boss_enraged() if world != null else false,
		"phase_banner": phase_banner_timer,
		"phase_title_zh": current_phase["title_zh"],
		"phase_title_en": current_phase["title_en"],
		"phase_subtitle_zh": current_phase["subtitle_zh"],
		"phase_subtitle_en": current_phase["subtitle_en"],
		"music_enabled": audio._music_enabled if audio != null else true,
		"music_volume": audio.music_volume if audio != null else 1.0,
		"effects_volume": audio.effects_volume if audio != null else 1.0,
		"achievements": achievement_list,
		"achievement_count": achievement_count,
		"achievement_total": achievement_list.size(),
		"badge_toast": _badge_toast_timer,
		"badge_toast_name_zh": str(_badge_toast_entry.get("name_zh", "")),
		"badge_toast_name_en": str(_badge_toast_entry.get("name_en", "")),
		"rerolls_left": rerolls_left,
		"upgrades": upgrade_choices
	}
	hud.update_data(data)


func _load_record() -> void:
	var config := ConfigFile.new()
	if config.load("user://gloamwatch.cfg") == OK:
		best_time = float(config.get_value("record", "best_time", 0.0))
		best_score = int(config.get_value("record", "best_score", 0))
		if audio != null:
			audio.set_music_volume(float(config.get_value("settings", "music_volume", 1.0)))
			audio.set_effects_volume(float(config.get_value("settings", "effects_volume", 1.0)))
		for achievement in ACHIEVEMENTS:
			achievements[achievement["id"]] = bool(config.get_value(
				"achievements", achievement["id"], false
			))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load("user://gloamwatch.cfg")
	config.set_value("settings", "music_volume", audio.music_volume)
	config.set_value("settings", "effects_volume", audio.effects_volume)
	config.save("user://gloamwatch.cfg")


func _save_achievements() -> void:
	var config := ConfigFile.new()
	config.load("user://gloamwatch.cfg")
	for achievement in ACHIEVEMENTS:
		config.set_value("achievements", achievement["id"],
				bool(achievements.get(achievement["id"], false)))
	config.save("user://gloamwatch.cfg")


func _save_record() -> void:
	var config := ConfigFile.new()
	config.load("user://gloamwatch.cfg")
	config.set_value("record", "best_time", best_time)
	config.set_value("record", "best_score", best_score)
	config.save("user://gloamwatch.cfg")
