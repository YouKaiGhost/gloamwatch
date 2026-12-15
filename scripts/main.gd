extends Node2D

const WorldScript = preload("res://scripts/game_world.gd")
const HudScript = preload("res://scripts/hud.gd")
const AudioScript = preload("res://scripts/audio_manager.gd")

const RUN_LENGTH := 300.0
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
	}
]

var world
var hud
var audio
var state: String = "menu"
var run_time: float = 0.0
var spawn_timer: float = 1.0
var level: int = 1
var xp: int = 0
var xp_goal: int = 5
var kills: int = 0
var score: int = 0
var best_time: float = 0.0
var best_score: int = 0
var pending_upgrades: int = 0
var upgrade_choices: Array = []
var _boss_spawned: bool = false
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
	hud.music_toggled.connect(_toggle_music)

	world.player_hit.connect(_on_player_hit)
	world.player_died.connect(_on_player_died)
	world.enemy_killed.connect(_on_enemy_killed)
	world.xp_collected.connect(_on_xp_collected)
	world.health_collected.connect(_on_health_collected)
	world.bolt_fired.connect(_on_bolt_fired)
	world.pulse_fired.connect(_on_pulse_fired)
	world.boss_spawned.connect(_on_boss_spawned)

	_load_record()
	_set_state("menu")


func _process(delta: float) -> void:
	if state == "playing":
		run_time = minf(RUN_LENGTH, run_time + delta)
		_update_spawning(delta)
		world.simulate(delta)
		if state == "playing" and run_time >= RUN_LENGTH:
			_finish_run(true)
	else:
		world.animate(delta)
	_update_hud()


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if state == "playing":
			_set_state("paused")
		elif state == "paused":
			_resume_run()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if state == "menu":
			_start_run()
		elif state == "paused":
			_resume_run()
		elif state == "game_over" or state == "victory":
			_start_run()
	elif state == "upgrade" and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		_choose_upgrade(event.keycode - KEY_1)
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
	run_time = 0.0
	spawn_timer = 1.2
	level = 1
	xp = 0
	xp_goal = 5
	kills = 0
	score = 0
	pending_upgrades = 0
	upgrade_choices.clear()
	_boss_spawned = false
	_set_state("playing")
	audio.start_music()


func _resume_run() -> void:
	if state == "paused":
		_set_state("playing")


func _return_to_menu() -> void:
	if world != null:
		world.start_run()
		world.player = null
	_set_state("menu")


func _update_spawning(delta: float) -> void:
	if not _boss_spawned and run_time >= 205.0:
		_boss_spawned = true
		world.spawn_enemy("drowned", 1.0 + run_time / 52.0)

	spawn_timer -= delta
	if spawn_timer > 0.0:
		return

	var living_cap := 38 + int(run_time / 65.0) * 3
	if world.get_enemy_count() < living_cap:
		var difficulty := 1.0 + run_time / 48.0
		var count := 1
		if run_time > 72.0 and _rng.randf() < 0.3:
			count = 2
		if run_time > 165.0 and _rng.randf() < 0.12:
			count = 3
		for i in range(count):
			var roll := _rng.randf()
			var kind := "wisp"
			if run_time > 35.0 and roll < 0.22:
				kind = "brute"
			elif run_time > 88.0 and roll > 0.76:
				kind = "moth"
			elif run_time > 185.0 and roll < 0.42:
				kind = "moth"
			world.spawn_enemy(kind, difficulty)
	var interval := maxf(0.58, 2.25 - run_time * 0.0052)
	spawn_timer = interval * _rng.randf_range(0.78, 1.2)


func _on_player_hit(_health: int) -> void:
	audio.play_effect("hurt")


func _on_player_died() -> void:
	_finish_run(false)


func _on_enemy_killed(_position: Vector2, kind: String) -> void:
	kills += 1
	if kind == "drowned":
		audio.play_effect("boss")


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


func _on_boss_spawned() -> void:
	audio.play_effect("boss")


func _toggle_music() -> void:
	if audio != null:
		audio.toggle_music()
		_update_hud()


func _show_upgrade() -> void:
	var pool: Array = UPGRADE_POOL.duplicate(true)
	upgrade_choices.clear()
	for i in range(3):
		var index := _rng.randi_range(0, pool.size() - 1)
		upgrade_choices.append(pool.pop_at(index))
	audio.play_effect("level")
	_set_state("upgrade")


func _choose_upgrade(index: int) -> void:
	if state != "upgrade" or index < 0 or index >= upgrade_choices.size():
		return
	world.apply_upgrade(upgrade_choices[index]["id"])
	pending_upgrades = maxi(0, pending_upgrades - 1)
	if pending_upgrades > 0:
		_show_upgrade()
	else:
		upgrade_choices.clear()
		_set_state("playing")


func _finish_run(won: bool) -> void:
	if state == "victory" or state == "game_over":
		return
	score = int(run_time * 12.0) + kills * 35 + (level - 1) * 100
	if run_time > best_time:
		best_time = run_time
	if score > best_score:
		best_score = score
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
	if world != null and world.player != null:
		current_health = world.player.health
		maximum_health = world.player.max_health
		pulse_cooldown = world.player.pulse_cooldown
		pulse_cooldown_max = world.player.pulse_cooldown_max
	var data := {
		"elapsed": run_time,
		"duration": RUN_LENGTH,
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
		"boss_ratio": world.boss_health_ratio() if world != null else -1.0,
		"music_enabled": audio._music_enabled if audio != null else true,
		"upgrades": upgrade_choices
	}
	hud.update_data(data)


func _load_record() -> void:
	var config := ConfigFile.new()
	if config.load("user://gloamwatch.cfg") == OK:
		best_time = float(config.get_value("record", "best_time", 0.0))
		best_score = int(config.get_value("record", "best_score", 0))


func _save_record() -> void:
	var config := ConfigFile.new()
	config.set_value("record", "best_time", best_time)
	config.set_value("record", "best_score", best_score)
	config.save("user://gloamwatch.cfg")
