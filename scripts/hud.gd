class_name GloamHUD
extends Control

signal start_pressed
signal pause_pressed
signal resume_pressed
signal restart_pressed
signal continue_pressed
signal menu_pressed
signal upgrade_chosen(index: int)
signal music_toggled
signal settings_pressed
signal settings_closed
signal setting_changed(name: String, value: float)
signal achievements_pressed
signal achievements_closed
signal reroll_pressed

const FONT = preload("res://assets/fonts/NotoSansSC-UI.ttf")

var state: String = "menu"
var chinese: bool = true
var data: Dictionary = {}
var _button_regions: Array[Dictionary] = []
var _pointer_position := Vector2(-10000.0, -10000.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process_input(true)


func set_state(next_state: String) -> void:
	state = next_state
	queue_redraw()


func update_data(next_data: Dictionary) -> void:
	data = next_data
	queue_redraw()


func toggle_language() -> void:
	chinese = not chinese
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer_position = event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_position = event.position
		queue_redraw()
		if event.pressed and activate_at(event.position):
			get_viewport().set_input_as_handled()
		return


func activate_at(point: Vector2) -> bool:
	for button in _button_regions:
		if button["rect"].has_point(point):
			_activate(str(button["id"]))
			return true
	return false


func _activate(button_id: String) -> void:
	match button_id:
		"start":
			start_pressed.emit()
		"pause":
			pause_pressed.emit()
		"resume":
			resume_pressed.emit()
		"restart", "play_again":
			restart_pressed.emit()
		"continue":
			continue_pressed.emit()
		"menu":
			menu_pressed.emit()
		"language":
			toggle_language()
		"music":
			music_toggled.emit()
		"settings":
			settings_pressed.emit()
		"settings_back":
			settings_closed.emit()
		"achievements":
			achievements_pressed.emit()
		"achievements_back":
			achievements_closed.emit()
		"reroll":
			reroll_pressed.emit()
		"music_volume_down":
			_change_volume("music_volume", -0.1)
		"music_volume_up":
			_change_volume("music_volume", 0.1)
		"effects_volume_down":
			_change_volume("effects_volume", -0.1)
		"effects_volume_up":
			_change_volume("effects_volume", 0.1)
		"upgrade_0":
			upgrade_chosen.emit(0)
		"upgrade_1":
			upgrade_chosen.emit(1)
		"upgrade_2":
			upgrade_chosen.emit(2)


func _change_volume(setting_name: String, amount: float) -> void:
	var current := float(data.get(setting_name, 1.0))
	setting_changed.emit(setting_name, clampf(current + amount, 0.0, 1.0))


func _draw() -> void:
	_button_regions.clear()
	var size := get_rect().size
	if size.x < 100.0 or size.y < 100.0:
		size = get_viewport_rect().size
	match state:
		"menu":
			_draw_menu(size)
		"playing":
			_draw_game_hud(size)
		"upgrade":
			_draw_upgrade(size)
		"settings":
			_draw_settings(size)
		"achievements":
			_draw_achievements(size)
		"paused":
			_draw_game_hud(size)
			_draw_pause(size)
		"game_over":
			_draw_end_card(size, false)
		"victory":
			_draw_end_card(size, true)


func _draw_menu(size: Vector2) -> void:
	var center_x := size.x * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.035, 0.055, 0.37), true)
	var panel := Rect2(center_x - 302.0, 105.0, 604.0, 508.0)
	_panel(panel, Color(0.027, 0.065, 0.082, 0.91), Color(0.66, 0.75, 0.65, 0.25))
	_text("G L O A M W A T C H", Vector2(center_x, 190), 17, Color("#c1cdb9"), true)
	_text("GLOAMWATCH", Vector2(center_x, 270), 51, Color("#fff0bd"), true)
	_text(_tr("THE LAST LIGHT", "THE LAST LIGHT"), Vector2(center_x, 308), 17, Color("#d5a96c"), true)
	draw_line(Vector2(center_x - 104, 330), Vector2(center_x + 104, 330), Color(0.87, 0.69, 0.43, 0.38), 1.0, true)
	_text(_tr("五分钟，守住最后一束灯火。", "Five minutes. One light. Hold the line."),
			Vector2(center_x, 365), 19, Color("#e1e6d9"), true)
	_text(_tr("潮影自海雾而来。收集余烬，点亮你的守夜之路。", "Shadows rise from the tide. Gather embers. Become the light."),
			Vector2(center_x, 395), 13, Color("#99aaa5"), true)
	_button(Rect2(center_x - 143, 431, 286, 55),
			_tr("开始守夜", "BEGIN THE WATCH"), "start", true)
	_text(_tr("WASD 移动    E 灯影步    SPACE 脉冲    Shift + 鼠标指定潮影",
			"WASD MOVE    E DASH    SPACE PULSE    SHIFT + MOUSE TO FOCUS"),
			Vector2(center_x, 526), 12, Color("#b5c3b9"), true)
	_text(_tr("ESC 暂停  ·  L 切换语言  ·  M 音乐  ·  F11 全屏",
			"ESC PAUSE  ·  L LANGUAGE  ·  M MUSIC  ·  F11 FULLSCREEN"),
			Vector2(center_x, 550), 11, Color("#778d89"), true)
	_text(_tr("最佳守夜", "BEST WATCH"), Vector2(center_x - 80, 582), 11, Color("#819590"), true)
	_text(_format_time(float(data.get("best_time", 0.0))), Vector2(center_x + 1, 583), 16, Color("#f0d496"), true)
	_button(Rect2(center_x + 208, 122, 70, 32), _tr("中文", "中文"), "language", false, 11)
	_button(Rect2(center_x + 130, 122, 70, 32),
			"♫ " + _tr("开", "ON") if bool(data.get("music_enabled", true)) else "♫ " + _tr("关", "OFF"),
			"music", false, 11)
	_button(Rect2(center_x + 52, 122, 70, 32), _tr("设置", "SET"), "settings", false, 10)
	_button(Rect2(center_x - 278, 122, 70, 32),
			_tr("徽章 %d/%d" % [int(data.get("achievement_count", 0)), int(data.get("achievement_total", 0))],
			"BADGES %d/%d" % [int(data.get("achievement_count", 0)), int(data.get("achievement_total", 0))]),
			"achievements", false, 9)


func _draw_game_hud(size: Vector2) -> void:
	draw_rect(Rect2(0, 0, size.x, 82), Color(0.018, 0.039, 0.052, 0.86), true)
	draw_rect(Rect2(0, 81, size.x, 1), Color(0.65, 0.72, 0.61, 0.16), true)

	_text(_tr("守夜人", "KEEPER"), Vector2(34, 30), 12, Color("#98aaa0"))
	_text("LV. %02d" % int(data.get("level", 1)), Vector2(34, 57), 20, Color("#f0d18a"))
	var health := int(data.get("health", 0))
	var max_health := int(data.get("max_health", 5))
	for i in range(max_health):
		var heart_center := Vector2(115.0 + float(i) * 21.0, 44.0)
		var heart_color := Color("#ee9a83") if i < health else Color("#34444a")
		draw_circle(heart_center + Vector2(-4, 0), 5.2, heart_color)
		draw_circle(heart_center + Vector2(4, 0), 5.2, heart_color)
		draw_colored_polygon(PackedVector2Array([
			heart_center + Vector2(-9, 2),
			heart_center + Vector2(9, 2),
			heart_center + Vector2(0, 11)
		]), heart_color)

	var endless := bool(data.get("endless", false))
	var elapsed := float(data.get("elapsed", 0.0))
	var timer_text := _format_time(elapsed) if endless else _format_time(maxf(0.0, float(data.get("duration", 300.0)) - elapsed))
	_text(timer_text, Vector2(size.x * 0.5, 43), 31, Color("#fff0bd"), true)
	_text(_tr("无尽守夜", "BEYOND DAWN") if endless else _tr("直到黎明", "UNTIL DAWN"),
			Vector2(size.x * 0.5, 64), 10, Color("#8ea59c") if not endless else Color("#8fd9cf"), true)
	var progress_width := 280.0
	var progress := 1.0 if endless else clampf(elapsed / maxf(1.0, float(data.get("duration", 300.0))), 0.0, 1.0)
	_progress(Rect2(size.x * 0.5 - progress_width * 0.5, 75, progress_width, 3), progress,
			Color("#e9bd73"), Color(0.55, 0.62, 0.56, 0.18))

	var right_x := size.x - 182.0
	_text(_tr("击退", "BANISHED"), Vector2(right_x, 31), 10, Color("#91a39a"))
	_text("%04d" % int(data.get("kills", 0)), Vector2(right_x, 57), 21, Color("#e4c88f"))
	_button(Rect2(size.x - 67, 19, 42, 42), "Ⅱ", "pause", false, 20)

	var badge_toast := float(data.get("badge_toast", 0.0))
	if badge_toast > 0.0:
		var toast_alpha := clampf(badge_toast, 0.0, 1.0)
		var toast_rect := Rect2(24, 94, 240, 35)
		_panel(toast_rect, Color(0.045, 0.095, 0.105, 0.93 * toast_alpha),
				Color(0.86, 0.72, 0.43, 0.58 * toast_alpha))
		draw_circle(Vector2(42, 111), 5.0, Color(0.95, 0.77, 0.45, toast_alpha))
		draw_circle(Vector2(42, 111), 2.0, Color(1.0, 0.95, 0.8, toast_alpha))
		_text(_tr("徽章点亮", "BADGE LIT"), Vector2(54, 107), 8,
				Color(0.8, 0.86, 0.79, toast_alpha))
		_text(
			_tr(str(data.get("badge_toast_name_zh", "")), str(data.get("badge_toast_name_en", ""))),
			Vector2(54, 121), 11, Color(1.0, 0.92, 0.72, toast_alpha)
		)

	var boss_ratio := float(data.get("boss_ratio", -1.0))
	if boss_ratio >= 0.0:
		var boss_enraged := bool(data.get("boss_enraged", false))
		_text(
			_tr("潮渊巨兽 · 溺亡者 · 狂潮", "THE DROWNED · TIDEBOUND") if boss_enraged
					else _tr("潮渊巨兽 · 溺亡者", "THE DROWNED"),
			Vector2(size.x * 0.5, 108), 12,
			Color("#ffb27d") if boss_enraged else Color("#e2a0a5"), true
		)
		_progress(Rect2(size.x * 0.5 - 190, 116, 380, 7), boss_ratio,
				Color("#ff9d6f") if boss_enraged else Color("#c97889"), Color(0.19, 0.1, 0.18, 0.8))

	var phase_banner := float(data.get("phase_banner", 0.0))
	if phase_banner > 0.0:
		var phase_rect := Rect2(size.x * 0.5 - 202, 139, 404, 66)
		var phase_fill := Color(0.018, 0.045, 0.058, 0.9)
		phase_fill.a *= clampf(phase_banner, 0.35, 1.0)
		var phase_border := Color(0.78, 0.63, 0.39, 0.48)
		phase_border.a *= clampf(phase_banner, 0.4, 1.0)
		_panel(phase_rect, phase_fill, phase_border)
		_text(_tr(str(data.get("phase_title_zh", "")), str(data.get("phase_title_en", ""))),
				Vector2(size.x * 0.5, 165), 17, Color("#f0d195"), true)
		_text(_tr(str(data.get("phase_subtitle_zh", "")), str(data.get("phase_subtitle_en", ""))),
				Vector2(size.x * 0.5, 190), 11, Color("#b2c0b3"), true)

	var xp_bar := Rect2(34, size.y - 28, size.x - 68, 6)
	var xp_ratio := float(data.get("xp", 0)) / maxf(1.0, float(data.get("xp_goal", 5)))
	_progress(xp_bar, xp_ratio, Color("#e5b66e"), Color(0.39, 0.46, 0.43, 0.44))
	_text(_tr("余烬", "EMBER"), Vector2(34, size.y - 38), 10, Color("#9eafa3"))
	_text(" %d / %d" % [int(data.get("xp", 0)), int(data.get("xp_goal", 5))],
			Vector2(76, size.y - 38), 10, Color("#d9c89d"))
	var orbit_count := int(data.get("orbit_count", 0))
	if orbit_count > 0:
		_text(_tr("环绕余烬 ×%d" % orbit_count, "EMBER ORBITS ×%d" % orbit_count),
				Vector2(size.x - 81, size.y - 145), 10, Color("#f0ce84"), true)

	var dash_center := Vector2(size.x - 165, size.y - 94)
	draw_circle(dash_center, 27, Color(0.025, 0.056, 0.065, 0.83))
	draw_arc(dash_center, 27.0, 0.0, TAU, 48, Color(0.68, 0.75, 0.66, 0.24), 1.0, true)
	var dash_max := maxf(0.1, float(data.get("dash_cooldown_max", 3.2)))
	var dash_cooldown := float(data.get("dash_cooldown", 0.0))
	var dash_ready_ratio := 1.0 - clampf(dash_cooldown / dash_max, 0.0, 1.0)
	if dash_ready_ratio > 0.0:
		draw_arc(dash_center, 27.0, -PI * 0.5, -PI * 0.5 + TAU * dash_ready_ratio, 48,
				Color("#8de0d5"), 2.5, true)
	_text("E", dash_center + Vector2(0, 4), 11, Color("#bfeae2"), true)
	_text(_tr("就绪", "READY") if dash_cooldown <= 0.0 else "%.1fs" % dash_cooldown,
			dash_center + Vector2(0, 16), 8, Color("#9fb0a4"), true)
	_text(_tr("灯影步", "DASH"), Vector2(dash_center.x, size.y - 47), 9, Color("#8f9f97"), true)

	var pulse_center := Vector2(size.x - 81, size.y - 94)
	draw_circle(pulse_center, 37, Color(0.025, 0.056, 0.065, 0.83))
	draw_arc(pulse_center, 37.0, 0.0, TAU, 60, Color(0.68, 0.75, 0.66, 0.24), 1.0, true)
	var pulse_max := maxf(0.1, float(data.get("pulse_cooldown_max", 7.5)))
	var pulse_cooldown := float(data.get("pulse_cooldown", 0.0))
	var ready_ratio := 1.0 - clampf(pulse_cooldown / pulse_max, 0.0, 1.0)
	if ready_ratio > 0.0:
		draw_arc(pulse_center, 37.0, -PI * 0.5, -PI * 0.5 + TAU * ready_ratio, 64,
				Color("#f2c578"), 3.0, true)
	_text("SPACE", pulse_center + Vector2(0, 4), 10, Color("#f0d9a8"), true)
	_text(_tr("就绪", "READY") if pulse_cooldown <= 0.0 else "%.1fs" % pulse_cooldown,
			pulse_center + Vector2(0, 19), 9, Color("#9fb0a4"), true)
	_text(_tr("灯火脉冲", "LANTERN PULSE"), Vector2(size.x - 81, size.y - 47), 9, Color("#8f9f97"), true)
	_text(_tr("移动躲避 · E 灯影步 · Shift + 鼠标指定潮影", "DODGE · E TO DASH · SHIFT + MOUSE TO FOCUS A SHADE"),
			Vector2(34, size.y - 53), 10, Color(0.68, 0.76, 0.7, 0.68))


func _draw_upgrade(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.018, 0.028, 0.76), true)
	var center_x := size.x * 0.5
	_text(_tr("灯火回应了你", "THE LIGHT ANSWERS"), Vector2(center_x, 150), 31, Color("#fff0bd"), true)
	_text(_tr("选择一枚余烬，强化你的守夜。", "Choose an ember. Strengthen the watch."),
			Vector2(center_x, 184), 14, Color("#b1c1b6"), true)
	var cards: Array = data.get("upgrades", [])
	var card_width := 278.0
	var card_height := 304.0
	var gap := 20.0
	var total_width := card_width * 3.0 + gap * 2.0
	var start_x := center_x - total_width * 0.5
	for i in range(mini(3, cards.size())):
		var rect := Rect2(start_x + float(i) * (card_width + gap), 226, card_width, card_height)
		var hovered := rect.has_point(_pointer_position)
		var is_evolution := str(cards[i].get("id", "")).begins_with("evo_")
		_button_regions.append({"id": "upgrade_%d" % i, "rect": rect})
		var fill := Color(0.052, 0.11, 0.13, 0.97) if not hovered else Color(0.074, 0.15, 0.16, 0.99)
		var border := Color(0.78, 0.66, 0.43, 0.56) if not hovered else Color("#f0cf8b")
		if is_evolution:
			border = Color("#82d7cf", 0.76) if not hovered else Color("#b5fff0")
		_panel(rect, fill, border)
		if is_evolution:
			_text(_tr("进化祝福", "EVOLUTION"), Vector2(rect.position.x + card_width * 0.5,
					rect.position.y + 35), 10, Color("#8ce0d4"), true)
		var icon := str(cards[i].get("icon", "✦"))
		draw_circle(Vector2(rect.position.x + card_width * 0.5, rect.position.y + 75), 38,
				Color(0.91, 0.68, 0.34, 0.11))
		draw_arc(Vector2(rect.position.x + card_width * 0.5, rect.position.y + 75), 38, 0.0, TAU, 48,
				Color(0.9, 0.71, 0.43, 0.35), 1.0, true)
		_text(icon, Vector2(rect.position.x + card_width * 0.5, rect.position.y + 86), 30,
				Color("#f3d28d"), true)
		_text(_tr(str(cards[i].get("name_zh", "")), str(cards[i].get("name_en", ""))),
				Vector2(rect.position.x + card_width * 0.5, rect.position.y + 156), 20,
				Color("#fff0c8"), true)
		_text(_tr(str(cards[i].get("desc_zh", "")), str(cards[i].get("desc_en", ""))),
				Vector2(rect.position.x + card_width * 0.5, rect.position.y + 191), 12,
				Color("#aebdb3"), true)
		_button(Rect2(rect.position.x + 22, rect.position.y + 236, card_width - 44, 42),
				"%s   %d" % [_tr("选择", "SELECT"), i + 1], "upgrade_%d" % i, false, 12)
	var rerolls_left := int(data.get("rerolls_left", 0))
	if rerolls_left > 0:
		_button(Rect2(center_x - 102, 547, 204, 32),
				_tr("重抽 · 剩余 %d 次 (R)" % rerolls_left, "REROLL · %d LEFT (R)" % rerolls_left),
				"reroll", false, 11)
	else:
		_text(_tr("本局重抽已用尽", "NO REROLLS LEFT THIS RUN"),
				Vector2(center_x, 568), 11, Color("#748c83"), true)
	_text(_tr("按 1、2、3 选择", "PRESS 1, 2 OR 3"), Vector2(center_x, 599), 11, Color("#748c83"), true)


func _draw_pause(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.018, 0.028, 0.72), true)
	var center_x := size.x * 0.5
	var panel := Rect2(center_x - 220, size.y * 0.5 - 192, 440, 384)
	_panel(panel, Color(0.027, 0.065, 0.082, 0.97), Color(0.72, 0.73, 0.61, 0.34))
	_text(_tr("守夜暂停", "WATCH PAUSED"), Vector2(center_x, panel.position.y + 66), 29, Color("#fff0bd"), true)
	_text(_tr("潮声暂歇，灯火仍在。", "The tide can wait. The light remains."),
			Vector2(center_x, panel.position.y + 105), 13, Color("#aebdb2"), true)
	_button(Rect2(center_x - 132, panel.position.y + 143, 264, 49),
			_tr("继续守夜", "RESUME WATCH"), "resume", true)
	_button(Rect2(center_x - 132, panel.position.y + 207, 264, 43),
			_tr("重新开始", "START OVER"), "restart", false, 12)
	_button(Rect2(center_x - 132, panel.position.y + 264, 264, 40),
			_tr("返回主菜单", "RETURN TO TITLE"), "menu", false, 11)
	_button(Rect2(center_x + 126, panel.position.y + 20, 72, 32),
			_tr("音乐", "MUSIC"), "music", false, 10)
	_button(Rect2(center_x + 44, panel.position.y + 20, 72, 32),
			_tr("设置", "SETTINGS"), "settings", false, 10)


func _draw_settings(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.018, 0.028, 0.78), true)
	var center_x := size.x * 0.5
	var panel := Rect2(center_x - 280, 124, 560, 472)
	_panel(panel, Color(0.027, 0.065, 0.082, 0.98), Color(0.72, 0.73, 0.61, 0.38))
	_text(_tr("灯塔设置", "LIGHTHOUSE SETTINGS"),
			Vector2(center_x, panel.position.y + 52), 27, Color("#fff0bd"), true)
	_text(_tr("调整守夜时的音量偏好。", "Tune the sound of the watch."),
			Vector2(center_x, panel.position.y + 84), 12, Color("#9eafa5"), true)
	_draw_volume_row(
		_tr("环境音乐", "AMBIENCE"),
		"music_volume",
		float(data.get("music_volume", 1.0)),
		center_x,
		panel.position.y + 151
	)
	_draw_volume_row(
		_tr("战斗音效", "SOUND EFFECTS"),
		"effects_volume",
		float(data.get("effects_volume", 1.0)),
		center_x,
		panel.position.y + 226
	)
	_button(Rect2(center_x - 136, panel.position.y + 306, 126, 40),
			_tr("音乐：开", "MUSIC: ON") if bool(data.get("music_enabled", true))
					else _tr("音乐：关", "MUSIC: OFF"),
			"music", false, 11)
	_button(Rect2(center_x + 10, panel.position.y + 306, 126, 40),
			_tr("切换语言", "LANGUAGE"), "language", false, 11)
	_text(_tr("也可按 M 切换音乐，L 切换语言。", "Press M for music and L for language."),
			Vector2(center_x, panel.position.y + 382), 11, Color("#81958d"), true)
	_button(Rect2(center_x - 132, panel.position.y + 414, 264, 42),
			_tr("返回", "BACK"), "settings_back", true, 12)


func _draw_achievements(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.018, 0.028, 0.78), true)
	var center_x := size.x * 0.5
	var panel := Rect2(center_x - 320, 70, 640, 580)
	_panel(panel, Color(0.027, 0.065, 0.082, 0.98), Color(0.72, 0.73, 0.61, 0.38))
	_text(_tr("灯塔徽章", "LIGHTHOUSE BADGES"),
			Vector2(center_x, panel.position.y + 42), 27, Color("#fff0bd"), true)
	var entries: Array = data.get("achievements", [])
	var unlocked_count := int(data.get("achievement_count", 0))
	_text(
		_tr("已点亮 %d / %d 枚徽章" % [unlocked_count, entries.size()],
				"LIT %d OF %d BADGES" % [unlocked_count, entries.size()]),
		Vector2(center_x, panel.position.y + 68), 12, Color("#9eafa5"), true
	)
	for i in range(mini(7, entries.size())):
		var row := Rect2(center_x - 284, panel.position.y + 90 + float(i) * 56.0, 568, 48)
		var unlocked := bool(entries[i].get("unlocked", false))
		draw_rect(row, Color(0.06, 0.12, 0.14, 0.84) if unlocked else Color(0.035, 0.075, 0.09, 0.62), true)
		draw_rect(row, Color(0.73, 0.66, 0.45, 0.44) if unlocked else Color(0.42, 0.5, 0.47, 0.22),
				false, 1.0, true)
		var icon_center := Vector2(row.position.x + 30, row.position.y + 24)
		draw_circle(icon_center, 13,
				Color(0.92, 0.7, 0.36, 0.22) if unlocked else Color(0.3, 0.38, 0.38, 0.35))
		if unlocked:
			draw_colored_polygon(PackedVector2Array([
				icon_center + Vector2(0, -7),
				icon_center + Vector2(6, 0),
				icon_center + Vector2(0, 7),
				icon_center + Vector2(-6, 0)
			]), Color("#ffe4a3"))
		else:
			draw_arc(icon_center, 6.0, 0.0, TAU, 20, Color("#89a39c"), 1.4, true)
		_text(
			_tr(str(entries[i].get("name_zh", "")), str(entries[i].get("name_en", ""))),
			Vector2(row.position.x + 56, row.position.y + 21), 14,
			Color("#fff0c8") if unlocked else Color("#8da19b")
		)
		_text(
			_tr(str(entries[i].get("desc_zh", "")), str(entries[i].get("desc_en", ""))),
			Vector2(row.position.x + 56, row.position.y + 39), 10,
			Color("#afbdb2") if unlocked else Color("#738781")
		)
		_text(
			_tr("已点亮", "LIT") if unlocked else _tr("未点亮", "DARK"),
			Vector2(row.position.x + 536, row.position.y + 28), 10,
			Color("#e8c681") if unlocked else Color("#667c76"), true
		)
	_button(Rect2(center_x - 120, panel.position.y + 510, 240, 38),
			_tr("返回", "BACK"), "achievements_back", true, 12)


func _draw_volume_row(label: String, setting_name: String, value: float,
		center_x: float, y: float) -> void:
	_text(label, Vector2(center_x - 218, y + 6), 12, Color("#cad4c8"))
	_button(Rect2(center_x - 132, y - 18, 38, 36), "−", setting_name + "_down", false, 17)
	_progress(Rect2(center_x - 82, y - 3, 144, 6), value,
			Color("#e8bf79"), Color(0.4, 0.49, 0.46, 0.45))
	_button(Rect2(center_x + 72, y - 18, 38, 36), "+", setting_name + "_up", false, 17)
	_text("%d%%" % int(round(value * 100.0)), Vector2(center_x + 164, y + 6),
			12, Color("#f0d195"), true)


func _draw_end_card(size: Vector2, won: bool) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.022, 0.031, 0.8), true)
	var center_x := size.x * 0.5
	var panel := Rect2(center_x - 264, size.y * 0.5 - 245, 528, 490)
	_panel(panel, Color(0.025, 0.061, 0.077, 0.97),
			Color(0.77, 0.66, 0.43, 0.4) if won else Color(0.63, 0.38, 0.43, 0.42))
	var can_continue := won and bool(data.get("can_continue", false))
	_text(_tr("黎明来了", "DAWN HAS COME") if won else _tr("灯火熄灭", "THE LIGHT WENT OUT"),
			Vector2(center_x, panel.position.y + 83), 31,
			Color("#f2d394") if won else Color("#e49b91"), true)
	_text(_tr("海雾退去。仍有余烬未熄……", "The fog recedes. Some embers still burn...")
			if can_continue else _tr("海雾退去，岸上又有了路。", "The fog recedes. The shore remembers the way."),
			Vector2(center_x, panel.position.y + 119), 13, Color("#adbbb0"), true)
	_text(_tr("守夜时长", "TIME HELD"), Vector2(center_x - 98, panel.position.y + 177), 11, Color("#80958b"), true)
	_text(_format_time(float(data.get("elapsed", 0.0))), Vector2(center_x + 83, panel.position.y + 177),
			21, Color("#f2e7ca"), true)
	_text(_tr("潮影驱散", "SHADES BANISHED"), Vector2(center_x - 98, panel.position.y + 218),
			11, Color("#80958b"), true)
	_text("%d" % int(data.get("kills", 0)), Vector2(center_x + 83, panel.position.y + 218),
			18, Color("#f2e7ca"), true)
	_text(_tr("最终得分", "FINAL SCORE"), Vector2(center_x - 98, panel.position.y + 259),
			11, Color("#80958b"), true)
	_text("%06d" % int(data.get("score", 0)), Vector2(center_x + 83, panel.position.y + 259),
			20, Color("#f2d394"), true)
	_text(_tr("个人最佳", "PERSONAL BEST"), Vector2(center_x - 98, panel.position.y + 299),
			11, Color("#80958b"), true)
	_text("%06d" % int(data.get("best_score", 0)), Vector2(center_x + 83, panel.position.y + 299),
			15, Color("#d9c89d"), true)
	if can_continue:
		_button(Rect2(center_x - 137, panel.position.y + 342, 274, 42),
				_tr("继续守夜 · 无尽", "BEYOND DAWN"), "continue", true, 12)
		_button(Rect2(center_x - 137, panel.position.y + 392, 274, 35),
				_tr("再守一夜", "KEEP WATCH AGAIN"), "play_again", false, 11)
		_button(Rect2(center_x - 137, panel.position.y + 435, 274, 33),
				_tr("返回主菜单", "RETURN TO TITLE"), "menu", false, 10)
	else:
		_button(Rect2(center_x - 137, panel.position.y + 346, 274, 48),
				_tr("再守一夜", "KEEP WATCH AGAIN"), "play_again", true)
		_button(Rect2(center_x - 137, panel.position.y + 406, 274, 39),
				_tr("返回主菜单", "RETURN TO TITLE"), "menu", false, 11)


func _button(rect: Rect2, label: String, button_id: String, accent: bool = false, font_size: int = 14) -> void:
	_button_regions.append({"id": button_id, "rect": rect})
	var hovered := rect.has_point(_pointer_position)
	var fill := Color("#d6aa68") if accent else Color(0.09, 0.17, 0.18, 0.94)
	var border := Color("#f4d493") if accent else Color(0.65, 0.74, 0.65, 0.34)
	if hovered:
		fill = fill.lightened(0.12)
		border = Color("#fff0bd") if accent else Color("#d9c78e")
	_panel(rect, fill, border)
	var text_color := Color("#18252a") if accent else Color("#d5dfd3")
	_text(label, Vector2(rect.position.x + rect.size.x * 0.5,
			rect.position.y + rect.size.y * 0.5 + float(font_size) * 0.35),
			font_size, text_color, true)


func _panel(rect: Rect2, fill: Color, border: Color) -> void:
	draw_rect(rect, fill, true)
	draw_rect(rect, border, false, 1.0, true)
	draw_line(rect.position + Vector2(8, 1), rect.position + Vector2(rect.size.x - 8, 1),
			Color(1.0, 0.94, 0.77, 0.075), 1.0, true)


func _progress(rect: Rect2, amount: float, fill: Color, back: Color) -> void:
	draw_rect(rect, back, true)
	if amount > 0.0:
		var filled := rect
		filled.size.x *= clampf(amount, 0.0, 1.0)
		draw_rect(filled, fill, true)


func _text(text: String, anchor: Vector2, font_size: int, color: Color, centered: bool = false) -> void:
	var text_width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var position := anchor
	if centered:
		position.x -= text_width * 0.5
	draw_string(FONT, position, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _format_time(seconds: float) -> String:
	var total := maxi(0, int(ceil(seconds)))
	return "%02d:%02d" % [int(total / 60), total % 60]


func _tr(zh: String, en: String) -> String:
	return zh if chinese else en
