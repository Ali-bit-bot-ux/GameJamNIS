class_name ResultsModal
extends Control

## Exam-style chapter completion modal with red "РЕШЕНО!" stamp, stars, time, and navigation.

signal next_requested()
signal replay_requested()
signal menu_requested()

@onready var _card_panel: PanelContainer = $CenterContainer/ExamCard
@onready var _stamp_label: Label = $CenterContainer/ExamCard/VBox/StampHolder/StampLabel
@onready var _title_label: Label = $CenterContainer/ExamCard/VBox/ChapterTitleLabel
@onready var _stars_label: Label = $CenterContainer/ExamCard/VBox/StarsLabel
@onready var _time_label: Label = $CenterContainer/ExamCard/VBox/TimeLabel
@onready var _best_label: Label = $CenterContainer/ExamCard/VBox/BestTimeLabel
@onready var _grade_label: Label = get_node_or_null("CenterContainer/ExamCard/VBox/GradeLabel") as Label
@onready var _switches_label: Label = get_node_or_null("CenterContainer/ExamCard/VBox/SwitchesLabel") as Label
@onready var _flawless_label: Label = get_node_or_null("CenterContainer/ExamCard/VBox/FlawlessLabel") as Label
@onready var _time_rank_label: Label = get_node_or_null("CenterContainer/ExamCard/VBox/TimeRankLabel") as Label
@onready var _top_times_label: Label = get_node_or_null("CenterContainer/ExamCard/VBox/TopTimesLabel") as Label
@onready var _next_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/NextButton
@onready var _replay_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/ReplayButton
@onready var _menu_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/MenuButton


var _last_chapter_id: String = ""
var _last_chapter_title: String = ""
var _last_elapsed_time: float = 0.0
var _last_stars: int = 0
var _last_best_time: float = 0.0
var _last_law_switches: int = -1
var _last_flawless: bool = false
var _last_time_rank: String = ""
var _last_top_times: Array = []


func _ready() -> void:
	_ensure_metric_labels()
	_sync_large_font_from_save()
	_apply_styles()
	if _next_btn != null and not _next_btn.pressed.is_connected(_on_next_pressed):
		_next_btn.pressed.connect(_on_next_pressed)
	if _replay_btn != null and not _replay_btn.pressed.is_connected(_on_replay_pressed):
		_replay_btn.pressed.connect(_on_replay_pressed)
	if _menu_btn != null and not _menu_btn.pressed.is_connected(_on_menu_pressed):
		_menu_btn.pressed.connect(_on_menu_pressed)

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if not loc.is_connected("language_changed", _on_language_changed):
			loc.connect("language_changed", _on_language_changed)


func _exit_tree() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if loc.is_connected("language_changed", _on_language_changed):
			loc.disconnect("language_changed", _on_language_changed)


## Displays the results modal populated with completion metrics, grade, and next-chapter availability.
func show_results(
	chapter_id: String,
	chapter_title: String,
	elapsed_time: float,
	stars: int,
	best_time: float,
	law_switches: int = -1,
	flawless: bool = false,
	time_rank: String = "",
	top_times: Array = []
) -> void:
	_last_chapter_id = chapter_id
	_last_chapter_title = chapter_title
	_last_elapsed_time = elapsed_time
	_last_stars = stars
	_last_best_time = best_time
	_last_law_switches = law_switches
	_last_flawless = flawless
	_last_time_rank = time_rank.strip_edges().to_lower()
	_last_top_times = top_times.duplicate()

	if _last_top_times.is_empty() or _last_time_rank.is_empty():
		var save_mgr: Node = _get_save_manager()
		if save_mgr != null and save_mgr.has_method("get_time_trial_leaderboard"):
			var lb: Dictionary = save_mgr.call("get_time_trial_leaderboard", chapter_id) as Dictionary
			if _last_top_times.is_empty():
				_last_top_times = (lb.get("top_times", []) as Array).duplicate()
			if _last_time_rank.is_empty():
				_last_time_rank = str(lb.get("best_rank", ""))

	_ensure_metric_labels()
	_populate_texts()
	visible = true


func _populate_texts() -> void:
	if _stamp_label != null:
		_stamp_label.text = _tr("results.solved", "РЕШЕНО!")
	if _title_label != null:
		var fallback_title: String = _last_chapter_title if not _last_chapter_title.is_empty() else _last_chapter_id
		var loc: Node = _get_localization()
		if loc != null and loc.has_method("get_language") and str(loc.call("get_language")) != "ru":
			var key: String = "%s.title" % _last_chapter_id
			if loc.has_method("has_key") and bool(loc.call("has_key", key)):
				fallback_title = str(loc.call("tr_key", key, fallback_title))
		_title_label.text = fallback_title
	if _stars_label != null:
		_show_stars(_last_stars)
	if _time_label != null:
		_time_label.text = "%s: %s" % [_tr("results.time", "Время"), _format_time_localized(_last_elapsed_time)]
	if _best_label != null:
		var resolved_best: float = _last_best_time if _last_best_time > 0.0 else _last_elapsed_time
		_best_label.text = "%s: %s" % [_tr("results.best_time", "Лучшее время"), _format_time_localized(resolved_best)]

	var grade: String = SaveManagerScript.compute_grade(_last_stars, _last_flawless)
	if _grade_label != null:
		_grade_label.text = "%s: %s" % [_tr("results.grade", "Оценка"), grade]
		_grade_label.visible = true
	if _switches_label != null:
		if _last_law_switches >= 0:
			_switches_label.text = "%s: %d" % [_tr("results.switches", "Переключений законов"), _last_law_switches]
			_switches_label.visible = true
		else:
			_switches_label.visible = false
	if _flawless_label != null:
		_flawless_label.text = _tr("results.flawless", "БЕЗ ОШИБОК!")
		_flawless_label.visible = _last_flawless

	if _time_rank_label != null:
		match _last_time_rank:
			"gold":
				_time_rank_label.text = _tr("hud.time_rank_gold", "Ранг времени: ЗОЛОТО")
				TextbookTheme.style_label(_time_rank_label, 15, Color("b47b12"))
				_time_rank_label.visible = true
			"silver":
				_time_rank_label.text = _tr("hud.time_rank_silver", "Ранг времени: СЕРЕБРО")
				TextbookTheme.style_label(_time_rank_label, 14, Color("5a626b"))
				_time_rank_label.visible = true
			"bronze":
				_time_rank_label.text = _tr("hud.time_rank_bronze", "Ранг времени: БРОНЗА")
				TextbookTheme.style_label(_time_rank_label, 14, Color("8a532b"))
				_time_rank_label.visible = true
			_:
				_time_rank_label.visible = false

	if _top_times_label != null:
		if not _last_top_times.is_empty():
			var parts: Array[String] = []
			var max_items: int = mini(3, _last_top_times.size())
			for i: int in range(max_items):
				parts.append("#%d %s" % [i + 1, _format_time_localized(float(_last_top_times[i]))])
			_top_times_label.text = "%s: %s" % [_tr("hud.top_times", "Топ-3 времени"), "  |  ".join(parts)]
			_top_times_label.visible = true
		else:
			_top_times_label.visible = false

	if _next_btn != null:
		if _last_chapter_id == "chapter_13":
			_next_btn.text = _tr("results.to_sandbox", "В «Черновик»")
			_next_btn.visible = true
		elif _last_chapter_id == "sandbox" or _last_chapter_id == "daily_challenge":
			_next_btn.visible = false
		else:
			_next_btn.text = _tr("results.next_chapter", "Следующая глава")
			_next_btn.visible = true
	if _replay_btn != null:
		_replay_btn.text = _tr("results.replay", "Переиграть")
	if _menu_btn != null:
		_menu_btn.text = _tr("results.menu", "Оглавление")


## Hides the results modal.
func hide_modal() -> void:
	visible = false


func _apply_styles() -> void:
	if _card_panel != null:
		TextbookTheme.style_panel(_card_panel, false, 24, 20)
	if _stamp_label != null:
		_stamp_label.add_theme_stylebox_override("normal", TextbookTheme.make_stamp_style())
		TextbookTheme.style_label(_stamp_label, 22, TextbookTheme.COLOR_RED_RULE)
		_stamp_label.rotation_degrees = -6.0
		_stamp_label.pivot_offset = Vector2(72.0, 20.0)
	if _title_label != null:
		TextbookTheme.style_label(_title_label, 20, TextbookTheme.COLOR_INK_TEXT)
	if _stars_label != null:
		TextbookTheme.style_label(_stars_label, 34, Color("c88414"))
	if _time_label != null:
		TextbookTheme.style_label(_time_label, 16, TextbookTheme.COLOR_INK_TEXT)
	if _best_label != null:
		TextbookTheme.style_label(_best_label, 14, TextbookTheme.COLOR_INK_MUTED)
	if _grade_label != null:
		TextbookTheme.style_label(_grade_label, 18, TextbookTheme.COLOR_RED_RULE)
	if _switches_label != null:
		TextbookTheme.style_label(_switches_label, 14, TextbookTheme.COLOR_INK_MUTED)
	if _flawless_label != null:
		TextbookTheme.style_label(_flawless_label, 15, Color("256b38"))
	if _time_rank_label != null:
		TextbookTheme.style_label(_time_rank_label, 15, Color("b47b12"))
	if _top_times_label != null:
		TextbookTheme.style_label(_top_times_label, 13, TextbookTheme.COLOR_INK_MUTED)

	if _next_btn != null:
		TextbookTheme.style_button(_next_btn, 15, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 14, 8)
	if _replay_btn != null:
		TextbookTheme.style_paper_button(_replay_btn, 15, 14, 8)
	if _menu_btn != null:
		TextbookTheme.style_paper_button(_menu_btn, 15, 14, 8)


func _on_next_pressed() -> void:
	_play_ui_click()
	next_requested.emit()


func _on_replay_pressed() -> void:
	_play_ui_click()
	replay_requested.emit()


func _on_menu_pressed() -> void:
	_play_ui_click()
	menu_requested.emit()


func _ensure_metric_labels() -> void:
	var vbox: VBoxContainer = get_node_or_null("CenterContainer/ExamCard/VBox") as VBoxContainer
	if vbox == null:
		return
	var buttons_row: Node = vbox.get_node_or_null("ButtonsRow")
	if _grade_label == null:
		_grade_label = Label.new()
		_grade_label.name = "GradeLabel"
		_grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(_grade_label)
		if buttons_row != null:
			vbox.move_child(_grade_label, buttons_row.get_index())
	if _switches_label == null:
		_switches_label = Label.new()
		_switches_label.name = "SwitchesLabel"
		_switches_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_switches_label.visible = false
		vbox.add_child(_switches_label)
		if buttons_row != null:
			vbox.move_child(_switches_label, buttons_row.get_index())
	if _flawless_label == null:
		_flawless_label = Label.new()
		_flawless_label.name = "FlawlessLabel"
		_flawless_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_flawless_label.visible = false
		vbox.add_child(_flawless_label)
		if buttons_row != null:
			vbox.move_child(_flawless_label, buttons_row.get_index())
	if _time_rank_label == null:
		_time_rank_label = Label.new()
		_time_rank_label.name = "TimeRankLabel"
		_time_rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_time_rank_label.visible = false
		vbox.add_child(_time_rank_label)
		if buttons_row != null:
			vbox.move_child(_time_rank_label, buttons_row.get_index())
	if _top_times_label == null:
		_top_times_label = Label.new()
		_top_times_label.name = "TopTimesLabel"
		_top_times_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_top_times_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_top_times_label.visible = false
		vbox.add_child(_top_times_label)
		if buttons_row != null:
			vbox.move_child(_top_times_label, buttons_row.get_index())


func _play_ui_click() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")


func _on_save_settings_changed(key: String, _value: Variant) -> void:
	if key == "large_font":
		_sync_large_font_from_save()
		_apply_styles()


func _on_language_changed(_lang: String) -> void:
	if visible:
		_populate_texts()


func _sync_large_font_from_save() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		TextbookTheme.set_large_font(bool(save_mgr.call("get_setting", "large_font", false)))


func _format_time_localized(seconds: float) -> String:
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("get_language") and str(loc.call("get_language")) == "en":
		return "%.1f s" % maxf(0.0, seconds)
	return TextbookTheme.format_time_short(seconds)


func _tr(key: String, fallback: String) -> String:
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("tr_key"):
		return str(loc.call("tr_key", key, fallback))
	return fallback


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


func _get_localization() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("Localization")


func _show_stars(stars: int) -> void:
	var row: StarRow = _stars_label.get_node_or_null("StarRow") as StarRow
	if row == null:
		row = StarRow.new()
		row.name = "StarRow"
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stars_label.add_child(row)
	_stars_label.text = " "
	row.set_stars(stars)
