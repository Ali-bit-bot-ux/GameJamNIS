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
@onready var _next_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/NextButton
@onready var _replay_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/ReplayButton
@onready var _menu_btn: Button = $CenterContainer/ExamCard/VBox/ButtonsRow/MenuButton


func _ready() -> void:
	_ensure_metric_labels()
	_apply_styles()
	if _next_btn != null and not _next_btn.pressed.is_connected(_on_next_pressed):
		_next_btn.pressed.connect(_on_next_pressed)
	if _replay_btn != null and not _replay_btn.pressed.is_connected(_on_replay_pressed):
		_replay_btn.pressed.connect(_on_replay_pressed)
	if _menu_btn != null and not _menu_btn.pressed.is_connected(_on_menu_pressed):
		_menu_btn.pressed.connect(_on_menu_pressed)


## Displays the results modal populated with completion metrics, grade, and next-chapter availability.
func show_results(
	chapter_id: String,
	chapter_title: String,
	elapsed_time: float,
	stars: int,
	best_time: float,
	law_switches: int = -1,
	flawless: bool = false
) -> void:
	_ensure_metric_labels()
	if _title_label != null:
		_title_label.text = chapter_title if not chapter_title.is_empty() else chapter_id
	if _stars_label != null:
		_stars_label.text = TextbookTheme.format_stars(stars)
	if _time_label != null:
		_time_label.text = "Время: %s" % TextbookTheme.format_time_short(elapsed_time)
	if _best_label != null:
		var resolved_best: float = best_time if best_time > 0.0 else elapsed_time
		_best_label.text = "Лучшее время: %s" % TextbookTheme.format_time_short(resolved_best)

	var grade: String = SaveManagerScript.compute_grade(stars, flawless)
	if _grade_label != null:
		_grade_label.text = "Оценка: %s" % grade
		_grade_label.visible = true
	if _switches_label != null:
		if law_switches >= 0:
			_switches_label.text = "Переключений законов: %d" % law_switches
			_switches_label.visible = true
		else:
			_switches_label.visible = false
	if _flawless_label != null:
		_flawless_label.text = "БЕЗ ОШИБОК!"
		_flawless_label.visible = flawless

	if _next_btn != null:
		if chapter_id == "chapter_8":
			_next_btn.text = "В «Черновик»"
			_next_btn.visible = true
		elif chapter_id == "sandbox":
			_next_btn.visible = false
		else:
			_next_btn.text = "Следующая глава"
			_next_btn.visible = true

	visible = true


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


func _play_ui_click() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")
