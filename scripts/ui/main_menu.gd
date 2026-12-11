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
		"id": "chapter_7",
		"node": "CardChapter7",
		"title": "§7. Аэродинамика и Потоки",
		"desc": "Законы: W, m, g  |  Воздушные потоки и балконы",
	},
	{
		"id": "chapter_8",
		"node": "CardChapter8",
		"title": "§8. Масштаб времени",
		"desc": "Законы: dt, g, e, m  |  Хроно-шлюзы и замедление времени",
	},
	{
		"id": "sandbox",
		"node": "CardSandbox",
		"title": "Черновик (Свободная песочница)",
		"desc": "Все 9 формул открыты  |  13 объектов и стенды",
	},
]

const JOURNAL_CHAPTER_IDS: Array[String] = [
	"chapter_1",
	"chapter_2",
	"chapter_3",
	"chapter_4",
	"chapter_5",
	"chapter_6",
	"chapter_7",
	"chapter_8",
]

@onready var _cover_panel: PanelContainer = $ScrollContainer/CenterMargin/CoverPanel
@onready var _title_label: Label = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/TitleLabel
@onready var _subtitle_label: Label = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/SubtitleLabel
@onready var _red_rule: ColorRect = $ScrollContainer/CenterMargin/CoverPanel/VBox/HeaderBox/RedRule
@onready var _cards_grid: GridContainer = $ScrollContainer/CenterMargin/CoverPanel/VBox/CardsGrid
@onready var _mute_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/MuteButton
@onready var _music_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/MusicButton") as Button
@onready var _vectors_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/VectorsButton
@onready var _touch_btn: Button = $ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/TouchModeButton
@onready var _journal_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/JournalButton") as Button

@onready var _journal_overlay: Control = get_node_or_null("JournalOverlay") as Control
@onready var _journal_panel: PanelContainer = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel") as PanelContainer
@onready var _journal_title_label: Label = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalHeaderRow/JournalTitleLabel") as Label
@onready var _journal_close_btn: Button = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalHeaderRow/JournalCloseButton") as Button
@onready var _journal_summary_label: Label = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalSummaryLabel") as Label
@onready var _journal_rule: ColorRect = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalRule") as ColorRect
@onready var _journal_rows: VBoxContainer = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalScroll/JournalRows") as VBoxContainer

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


## Returns all card IDs in Table of Contents order.
func get_card_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for entry: Dictionary in CHAPTER_ENTRIES:
		ids.append(str(entry["id"]))
	return ids


## Opens the "Дневник оценок" overlay populated from SaveManager.
func open_journal() -> void:
	_refresh_journal()
	if _journal_overlay != null:
		_journal_overlay.visible = true


## Closes the "Дневник оценок" overlay.
func close_journal() -> void:
	if _journal_overlay != null:
		_journal_overlay.visible = false


## Returns true if the "Дневник оценок" overlay is currently visible.
func is_journal_open() -> bool:
	return _journal_overlay != null and _journal_overlay.visible


## Refreshes completion stamps, best times, stars, grades, journal, and settings toggles from SaveManager.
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
		var grade: String = ""
		if save_mgr != null and save_mgr.has_method("get_chapter_progress"):
			var prog: Dictionary = save_mgr.call("get_chapter_progress", cid)
			completed = bool(prog.get("completed", false))
			best_time = float(prog.get("best_time", 0.0))
			stars = int(prog.get("stars", 0))
			grade = str(prog.get("grade", ""))

		if completed:
			stamp_lbl.visible = true
			stamp_lbl.text = "РЕШЕНО!"
			if cid == "sandbox" or grade.is_empty():
				status_lbl.text = "%s  |  Лучшее: %s" % [
					TextbookTheme.format_stars(stars),
					TextbookTheme.format_time_short(best_time),
				]
			else:
				status_lbl.text = "%s  |  Оценка: %s  |  %s" % [
					TextbookTheme.format_stars(stars),
					grade,
					TextbookTheme.format_time_short(best_time),
				]
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_TEXT)
		else:
			stamp_lbl.visible = false
			status_lbl.text = "Свободный опыт" if cid == "sandbox" else "Открыть параграф"
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_MUTED)

	var muted: bool = false
	var music_enabled: bool = true
	var show_vectors: bool = true
	var touch_mode: String = "auto"
	if save_mgr != null and save_mgr.has_method("get_setting"):
		muted = bool(save_mgr.call("get_setting", "muted", false))
		music_enabled = bool(save_mgr.call("get_setting", "music_enabled", true))
		show_vectors = bool(save_mgr.call("get_setting", "show_vectors", true))
		touch_mode = str(save_mgr.call("get_setting", "touch_mode", "auto"))

	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null:
		if audio_mgr.has_method("is_muted"):
			muted = bool(audio_mgr.call("is_muted"))
		if audio_mgr.has_method("is_music_enabled"):
			music_enabled = bool(audio_mgr.call("is_music_enabled"))

	if _mute_btn != null:
		_mute_btn.text = "Звук: Выкл" if muted else "Звук: Вкл"
	if _music_btn != null:
		_music_btn.text = "Музыка: Вкл" if music_enabled else "Музыка: Выкл"
	if _vectors_btn != null:
		_vectors_btn.text = "Векторы сил: Вкл" if show_vectors else "Векторы сил: Выкл"
	if _touch_btn != null:
		var mode_ru: String = "Авто"
		if touch_mode == "on":
			mode_ru = "Вкл"
		elif touch_mode == "off":
			mode_ru = "Выкл"
		_touch_btn.text = "Тач-кнопки: %s" % mode_ru

	_refresh_journal()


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
	if _music_btn != null:
		TextbookTheme.style_paper_button(_music_btn, 13, 12, 6)
	if _vectors_btn != null:
		TextbookTheme.style_paper_button(_vectors_btn, 13, 12, 6)
	if _touch_btn != null:
		TextbookTheme.style_paper_button(_touch_btn, 13, 12, 6)
	if _journal_btn != null:
		TextbookTheme.style_button(_journal_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 14, 6)

	if _journal_panel != null:
		TextbookTheme.style_panel(_journal_panel, true, 16, 12)
	if _journal_title_label != null:
		TextbookTheme.style_label(_journal_title_label, 20, TextbookTheme.COLOR_INK_TEXT)
	if _journal_summary_label != null:
		TextbookTheme.style_label(_journal_summary_label, 14, TextbookTheme.COLOR_INK_MUTED)
	if _journal_rule != null:
		_journal_rule.color = TextbookTheme.COLOR_RED_RULE
	if _journal_close_btn != null:
		TextbookTheme.style_paper_button(_journal_close_btn, 13, 12, 5)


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
	if _music_btn != null and not _music_btn.pressed.is_connected(_on_music_pressed):
		_music_btn.pressed.connect(_on_music_pressed)
	if _vectors_btn != null and not _vectors_btn.pressed.is_connected(_on_vectors_pressed):
		_vectors_btn.pressed.connect(_on_vectors_pressed)
	if _touch_btn != null and not _touch_btn.pressed.is_connected(_on_touch_mode_pressed):
		_touch_btn.pressed.connect(_on_touch_mode_pressed)
	if _journal_btn != null and not _journal_btn.pressed.is_connected(_on_journal_pressed):
		_journal_btn.pressed.connect(_on_journal_pressed)
	if _journal_close_btn != null and not _journal_close_btn.pressed.is_connected(_on_journal_close_pressed):
		_journal_close_btn.pressed.connect(_on_journal_close_pressed)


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


func _on_music_pressed() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("is_music_enabled") and audio_mgr.has_method("set_music_enabled"):
		var next_enabled: bool = not bool(audio_mgr.call("is_music_enabled"))
		audio_mgr.call("set_music_enabled", next_enabled)
	else:
		var save_mgr: Node = _get_save_manager()
		if save_mgr == null:
			return
		var current: bool = bool(save_mgr.call("get_setting", "music_enabled", true))
		save_mgr.call("set_setting", "music_enabled", not current)
	_play_ui_click()
	refresh_from_save()


func _on_journal_pressed() -> void:
	_play_ui_click()
	open_journal()


func _on_journal_close_pressed() -> void:
	_play_ui_click()
	close_journal()


func _refresh_journal() -> void:
	var save_mgr: Node = _get_save_manager()
	var summary: Dictionary = {
		"completed_count": 0,
		"total_count": JOURNAL_CHAPTER_IDS.size(),
		"total_stars": 0,
		"max_stars": JOURNAL_CHAPTER_IDS.size() * 3,
		"flawless_count": 0,
		"average_grade": 0.0,
		"entries": [],
	}
	if save_mgr != null and save_mgr.has_method("get_journal_summary"):
		summary = save_mgr.call("get_journal_summary", JOURNAL_CHAPTER_IDS)

	var completed_count: int = int(summary.get("completed_count", 0))
	var total_count: int = int(summary.get("total_count", JOURNAL_CHAPTER_IDS.size()))
	var total_stars: int = int(summary.get("total_stars", 0))
	var max_stars: int = int(summary.get("max_stars", total_count * 3))
	var flawless_count: int = int(summary.get("flawless_count", 0))
	var avg_grade: float = float(summary.get("average_grade", 0.0))
	var avg_text: String = "—" if completed_count == 0 else "%.1f" % avg_grade

	if _journal_summary_label != null:
		_journal_summary_label.text = "Пройдено: %d/%d  |  Звёзды: %d/%d  |  Без ошибок: %d  |  Средняя оценка: %s" % [
			completed_count,
			total_count,
			total_stars,
			max_stars,
			flawless_count,
			avg_text,
		]

	if _journal_rows == null:
		return

	for child: Node in _journal_rows.get_children():
		child.queue_free()

	var title_by_id: Dictionary = {}
	for entry_meta: Dictionary in CHAPTER_ENTRIES:
		title_by_id[str(entry_meta["id"])] = str(entry_meta["title"])

	var entries: Array = summary.get("entries", []) as Array
	for item_var: Variant in entries:
		if not (item_var is Dictionary):
			continue
		var item: Dictionary = item_var as Dictionary
		var cid: String = str(item.get("chapter_id", ""))
		var completed: bool = bool(item.get("completed", false))
		var stars: int = int(item.get("stars", 0))
		var best_time: float = float(item.get("best_time", 0.0))
		var grade: String = str(item.get("grade", ""))
		var flawless: bool = bool(item.get("flawless", false))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.text = str(title_by_id.get(cid, cid))
		TextbookTheme.style_label(title_lbl, 13, TextbookTheme.COLOR_INK_TEXT if completed else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(title_lbl)

		var stars_lbl := Label.new()
		stars_lbl.custom_minimum_size.x = 42.0
		stars_lbl.text = TextbookTheme.format_stars(stars) if completed else "..."
		TextbookTheme.style_label(stars_lbl, 13, Color("c88414") if completed else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(stars_lbl)

		var time_lbl := Label.new()
		time_lbl.custom_minimum_size.x = 68.0
		time_lbl.text = TextbookTheme.format_time_short(best_time) if completed else "—"
		TextbookTheme.style_label(time_lbl, 13, TextbookTheme.COLOR_INK_MUTED)
		row.add_child(time_lbl)

		var grade_lbl := Label.new()
		grade_lbl.custom_minimum_size.x = 90.0
		grade_lbl.text = ("Оценка: %s" % grade) if completed and not grade.is_empty() else "Оценка: —"
		TextbookTheme.style_label(grade_lbl, 13, TextbookTheme.COLOR_RED_RULE if completed else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(grade_lbl)

		var flawless_lbl := Label.new()
		flawless_lbl.custom_minimum_size.x = 92.0
		flawless_lbl.text = "Без ошибок" if (completed and flawless) else "—"
		TextbookTheme.style_label(flawless_lbl, 12, Color("256b38") if (completed and flawless) else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(flawless_lbl)

		_journal_rows.add_child(row)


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
	if _cards_grid != null:
		if size.x < 720.0:
			_cards_grid.columns = 1
		elif size.x < 1060.0:
			_cards_grid.columns = 2
		else:
			_cards_grid.columns = 3
	if _journal_panel != null and size.x > 1.0 and size.y > 1.0:
		var target_w: float = minf(680.0, maxf(300.0, size.x - 32.0))
		var target_h: float = minf(340.0, maxf(240.0, size.y - 32.0))
		_journal_panel.custom_minimum_size = Vector2(target_w, target_h)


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
