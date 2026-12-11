class_name MainMenuUI
extends Control

## Textbook cover & Table of Contents screen with chapter cards, completion stamps, and quick settings.

signal chapter_selected(chapter_id: String)

const CHAPTER_ENTRIES: Array[Dictionary] = [
	{
		"id": "chapter_1",
		"node": "CardChapter1",
		"title": "§1. Тяготение и Отскок",
		"desc": "Законы: g, e  |  Катапульта, батуты и антигравитация",
	},
	{
		"id": "chapter_2",
		"node": "CardChapter2",
		"title": "§2. Трение и Сокрушительный Импульс",
		"desc": "Законы: μ, m  |  Калька, весы-качели и таран стен",
	},
	{
		"id": "chapter_3",
		"node": "CardChapter3",
		"title": "§3. Магнетизм и Цепная Реакция",
		"desc": "Законы: B + g, μ, m  |  Мосты, ускоритель и задача со звёздочкой",
	},
	{
		"id": "chapter_4",
		"node": "CardChapter4",
		"title": "§4. Плавучесть (Закон Архимеда)",
		"desc": "Законы: ρ, m, g  |  Резервуары воды, плоты и подводные шлюзы",
	},
	{
		"id": "chapter_5",
		"node": "CardChapter5",
		"title": "§5. Оптика и Зеркала",
		"desc": "Законы: θ, m, B, g  |  Лазеры, зеркала и фотодатчики",
	},
	{
		"id": "chapter_6",
		"node": "CardChapter6",
		"title": "§6. Контрольная работа",
		"desc": "Все 7 законов: g, e, μ, m, B, ρ, θ  |  Финальный экзамен",
	},
	{
		"id": "sandbox",
		"node": "CardSandbox",
		"title": "Черновик (Свободная песочница)",
		"desc": "Все 7 формул открыты  |  11 объектов для опытов",
	},
]

@onready var _cover_panel: PanelContainer = $ScrollContainer/CenterMargin/CoverPanel
@onready var _title_label: Label = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/TitleLabel
@onready var _subtitle_label: Label = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/SubtitleLabel
@onready var _red_rule: ColorRect = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/RedRule
@onready var _cards_grid: GridContainer = $ScrollContainer/CenterMargin/CoverPanel/VBox/CardsGrid
@onready var _mute_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/MuteButton
@onready var _vectors_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/VectorsButton
@onready var _touch_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/TouchModeButton

var _card_refs: Dictionary = {}


func _ready() -> void:
	_apply_styles()
	_wire_cards()
	_wire_settings()
	refresh_from_save()

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)

	resized.connect(_update_grid_columns)
	_update_grid_columns()


func _exit_tree() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)


## Refreshes completion stamps, best times, stars, and settings toggles from SaveManager.
func refresh_from_save() -> void:
	var save_mgr: Node = _get_save_manager()

	for entry: Dictionary in CHAPTER_ENTRIES:
		var cid: String = str(entry["id"])
		var refs: Dictionary = _card_refs.get(cid, {}) as Dictionary
		var status_lbl: Label = refs.get("status_label") as Label
		var stamp_lbl: Label = refs.get("stamp_label") as Label
		if status_lbl == null or stamp_lbl == null:
			continue

		var completed: bool = false
		var best_time: float = 0.0
		var stars: int = 0
		if save_mgr != null and save_mgr.has_method("get_chapter_progress"):
			var prog: Dictionary = save_mgr.call("get_chapter_progress", cid)
			completed = bool(prog.get("completed", false))
			best_time = float(prog.get("best_time", 0.0))
			stars = int(prog.get("stars", 0))

		if completed:
			stamp_lbl.visible = true
			stamp_lbl.text = "РЕШЕНО!"
			status_lbl.text = "%s  |  Лучшее: %s" % [
				TextbookTheme.format_stars(stars),
				TextbookTheme.format_time_short(best_time),
			]
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_TEXT)
		else:
			stamp_lbl.visible = false
			status_lbl.text = "Свободный опыт" if cid == "sandbox" else "Открыть параграф"
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_MUTED)

	var muted: bool = false
	var show_vectors: bool = true
	var touch_mode: String = "auto"
	if save_mgr != null and save_mgr.has_method("get_setting"):
		muted = bool(save_mgr.call("get_setting", "muted", false))
		show_vectors = bool(save_mgr.call("get_setting", "show_vectors", true))
		touch_mode = str(save_mgr.call("get_setting", "touch_mode", "auto"))

	if _mute_btn != null:
		_mute_btn.text = "Звук: Выкл" if muted else "Звук: Вкл"
	if _vectors_btn != null:
		_vectors_btn.text = "Векторы сил: Вкл" if show_vectors else "Векторы сил: Выкл"
	if _touch_btn != null:
		var mode_ru: String = "Авто"
		if touch_mode == "on":
			mode_ru = "Вкл"
		elif touch_mode == "off":
			mode_ru = "Выкл"
		_touch_btn.text = "Тач-кнопки: %s" % mode_ru


func _apply_styles() -> void:
	if _cover_panel != null:
		TextbookTheme.style_panel(_cover_panel, false, 18, 14)
	if _title_label != null:
		TextbookTheme.style_label(_title_label, 28, TextbookTheme.COLOR_INK_TEXT)
	if _subtitle_label != null:
		TextbookTheme.style_label(_subtitle_label, 15, TextbookTheme.COLOR_INK_MUTED)
	if _red_rule != null:
		_red_rule.color = TextbookTheme.COLOR_RED_RULE

	if _mute_btn != null:
		TextbookTheme.style_paper_button(_mute_btn, 13, 12, 6)
	if _vectors_btn != null:
		TextbookTheme.style_paper_button(_vectors_btn, 13, 12, 6)
	if _touch_btn != null:
		TextbookTheme.style_paper_button(_touch_btn, 13, 12, 6)


func _wire_cards() -> void:
	if _cards_grid == null:
		return

	for entry: Dictionary in CHAPTER_ENTRIES:
		var cid: String = str(entry["id"])
		var card_name: String = str(entry["node"])
		var card: PanelContainer = _cards_grid.get_node_or_null(card_name) as PanelContainer
		if card == null:
			continue

		TextbookTheme.style_panel(card, true, 12, 9)

		var title_lbl: Label = card.get_node_or_null("CardVBox/TopRow/TitleLabel") as Label
		var stamp_lbl: Label = card.get_node_or_null("CardVBox/TopRow/StampLabel") as Label
		var desc_lbl: Label = card.get_node_or_null("CardVBox/DescLabel") as Label
		var status_lbl: Label = card.get_node_or_null("CardVBox/BottomRow/StatusLabel") as Label
		var open_btn: Button = card.get_node_or_null("CardVBox/BottomRow/OpenButton") as Button

		if title_lbl != null:
			title_lbl.text = str(entry["title"])
			TextbookTheme.style_label(title_lbl, 15, TextbookTheme.COLOR_INK_TEXT)
		if desc_lbl != null:
			desc_lbl.text = str(entry["desc"])
			TextbookTheme.style_label(desc_lbl, 12, TextbookTheme.COLOR_INK_MUTED)
		if stamp_lbl != null:
			stamp_lbl.add_theme_stylebox_override("normal", TextbookTheme.make_stamp_style())
			TextbookTheme.style_label(stamp_lbl, 11, TextbookTheme.COLOR_RED_RULE)
		if open_btn != null:
			open_btn.text = "Открыть"
			TextbookTheme.style_button(open_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 12, 5)
			if not open_btn.pressed.is_connected(_on_card_pressed):
				open_btn.pressed.connect(_on_card_pressed.bind(cid))

		_card_refs[cid] = {
			"card": card,
			"status_label": status_lbl,
			"stamp_label": stamp_lbl,
			"button": open_btn,
		}


func _wire_settings() -> void:
	if _mute_btn != null and not _mute_btn.pressed.is_connected(_on_mute_pressed):
		_mute_btn.pressed.connect(_on_mute_pressed)
	if _vectors_btn != null and not _vectors_btn.pressed.is_connected(_on_vectors_pressed):
		_vectors_btn.pressed.connect(_on_vectors_pressed)
	if _touch_btn != null and not _touch_btn.pressed.is_connected(_on_touch_mode_pressed):
		_touch_btn.pressed.connect(_on_touch_mode_pressed)


func _on_card_pressed(chapter_id: String) -> void:
	_play_ui_click()
	chapter_selected.emit(chapter_id)


func _on_mute_pressed() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("is_muted") and audio_mgr.has_method("set_muted"):
		var next_muted: bool = not bool(audio_mgr.call("is_muted"))
		audio_mgr.call("set_muted", next_muted)
	else:
		var save_mgr: Node = _get_save_manager()
		if save_mgr == null:
			return
		var current: bool = bool(save_mgr.call("get_setting", "muted", false))
		save_mgr.call("set_setting", "muted", not current)
	_play_ui_click()
	refresh_from_save()


func _on_vectors_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null:
		return
	var current: bool = bool(save_mgr.call("get_setting", "show_vectors", true))
	save_mgr.call("set_setting", "show_vectors", not current)
	refresh_from_save()


func _on_touch_mode_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null:
		return
	var current: String = str(save_mgr.call("get_setting", "touch_mode", "auto"))
	var next_mode: String = "on"
	if current == "on":
		next_mode = "off"
	elif current == "off":
		next_mode = "auto"
	save_mgr.call("set_setting", "touch_mode", next_mode)
	refresh_from_save()


func _on_save_settings_changed(_key: String, _value: Variant) -> void:
	refresh_from_save()


func _update_grid_columns() -> void:
	if _cards_grid == null:
		return
	_cards_grid.columns = 1 if size.x < 720.0 else 2


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


func _get_audio_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("AudioManager")


func _play_ui_click() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")
