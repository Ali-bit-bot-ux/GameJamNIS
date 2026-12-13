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
		"id": "chapter_9",
		"node": "CardChapter9",
		"title": "§9. Взлом Формул",
		"desc": "Подмена переменных  |  Зачёркивание массы и трения",
	},
	{
		"id": "chapter_10",
		"node": "CardChapter10",
		"title": "§10. Сгиб Страницы",
		"desc": "3D-складка листа  |  Смыкание берегов и прямой лазер",
	},
	{
		"id": "chapter_11",
		"node": "CardChapter11",
		"title": "§11. Калька-Призрак",
		"desc": "Двойник-призрак  |  Кооператив на нефиксируемых весах",
	},
	{
		"id": "sandbox",
		"node": "CardSandbox",
		"title": "Черновик (Свободная песочница)",
		"desc": "Все 9 формул открыты  |  13 объектов и стенды",
	},
]

const CHAPTER_ACCENT_COLORS: Dictionary = {
	"chapter_1": Color("#C88A24"),
	"chapter_2": Color("#C88A24"),
	"chapter_3": Color("#C88A24"),
	"chapter_4": Color("#2A6FA8"),
	"chapter_5": Color("#C9383E"),
	"chapter_6": Color("#9E2525"),
	"chapter_7": Color("#28857A"),
	"chapter_8": Color("#A6681E"),
	"chapter_9": Color("#5E40B5"),
	"chapter_10": Color("#5E40B5"),
	"chapter_11": Color("#5E40B5"),
	"sandbox": Color("#2C7D4E"),
}

const JOURNAL_CHAPTER_IDS: Array[String] = [
	"chapter_0",
	"chapter_1",
	"chapter_2",
	"chapter_3",
	"chapter_4",
	"chapter_5",
	"chapter_6",
	"chapter_7",
	"chapter_8",
	"chapter_9",
	"chapter_10",
	"chapter_11",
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
@onready var _settings_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/SettingsButton") as Button
@onready var _language_quick_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/SettingsRow/LanguageQuickButton") as Button
@onready var _scroll_container: ScrollContainer = get_node_or_null("ScrollContainer") as ScrollContainer
@onready var _journal_scroll: ScrollContainer = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalScroll") as ScrollContainer
@onready var _settings_scroll: ScrollContainer = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll") as ScrollContainer
@onready var _prologue_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/PrologueRow/PrologueButton") as Button
@onready var _tutorial_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/PrologueRow/TutorialButton") as Button
@onready var _tutorial_banner: PanelContainer = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/TutorialBanner") as PanelContainer
@onready var _tutorial_banner_label: Label = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/TutorialBanner/BannerRow/TutorialBannerLabel") as Label
@onready var _tutorial_start_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/TutorialBanner/BannerRow/TutorialStartButton") as Button
@onready var _tutorial_skip_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/TutorialBanner/BannerRow/TutorialSkipButton") as Button
@onready var _daily_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/PrologueRow/DailyChallengeButton") as Button
@onready var _boss_pen_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/PrologueRow/BossPenButton") as Button
@onready var _alchemy_btn: Button = get_node_or_null("ScrollContainer/CenterMargin/CoverPanel/VBox/PrologueRow/AlchemyButton") as Button

@onready var _journal_overlay: Control = get_node_or_null("JournalOverlay") as Control
@onready var _journal_panel: PanelContainer = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel") as PanelContainer
@onready var _journal_title_label: Label = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalHeaderRow/JournalTitleLabel") as Label
@onready var _journal_close_btn: Button = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalHeaderRow/JournalCloseButton") as Button
@onready var _tab_grades_btn: Button = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalTabsRow/TabGradesButton") as Button
@onready var _tab_achievements_btn: Button = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalTabsRow/TabAchievementsButton") as Button
@onready var _journal_summary_label: Label = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalSummaryLabel") as Label
@onready var _journal_rule: ColorRect = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalRule") as ColorRect
@onready var _journal_rows: VBoxContainer = get_node_or_null("JournalOverlay/JournalCenter/JournalPanel/JournalVBox/JournalScroll/JournalRows") as VBoxContainer

@onready var _settings_overlay: Control = get_node_or_null("SettingsOverlay") as Control
@onready var _settings_panel: PanelContainer = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel") as PanelContainer
@onready var _settings_title_label: Label = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsHeaderRow/SettingsTitleLabel") as Label
@onready var _settings_close_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsHeaderRow/SettingsCloseButton") as Button
@onready var _settings_rule: ColorRect = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsRule") as ColorRect
@onready var _music_vol_label: Label = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/MusicVolRow/MusicVolLabel") as Label
@onready var _music_vol_slider: HSlider = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/MusicVolRow/MusicVolumeSlider") as HSlider
@onready var _sfx_vol_label: Label = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/SfxVolRow/SfxVolLabel") as Label
@onready var _sfx_vol_slider: HSlider = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/SfxVolRow/SfxVolumeSlider") as HSlider
@onready var _large_font_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/AccessibilityRow/LargeFontButton") as Button
@onready var _colorblind_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/AccessibilityRow/ColorblindButton") as Button
@onready var _language_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/AccessibilityRow/LanguageButton") as Button
@onready var _reset_progress_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/ResetRow/ResetProgressButton") as Button
@onready var _reset_confirm_row: Control = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/ResetConfirmRow") as Control
@onready var _reset_confirm_label: Label = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/ResetConfirmRow/ResetConfirmLabel") as Label
@onready var _confirm_yes_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/ResetConfirmRow/ConfirmResetYes") as Button
@onready var _confirm_no_btn: Button = get_node_or_null("SettingsOverlay/SettingsCenter/SettingsPanel/SettingsVBox/SettingsScroll/SettingsBody/ResetConfirmRow/ConfirmResetNo") as Button

var _card_refs: Dictionary = {}
var _syncing_settings_ui: bool = false
var _journal_tab: String = "grades"


func _ready() -> void:
	_sync_large_font_from_save()
	_apply_styles()
	_wire_cards()
	_wire_settings()
	_setup_gamepad_focus()
	refresh_from_save()

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)

	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if not loc.is_connected("language_changed", _on_language_changed):
			loc.connect("language_changed", _on_language_changed)

	resized.connect(_update_grid_columns)
	_update_grid_columns()
	if is_visible_in_tree():
		call_deferred("grab_initial_focus")


func _unhandled_input(event: InputEvent) -> void:
	if not visible or event == null or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		var vp: Viewport = get_viewport()
		if is_journal_open():
			close_journal()
			if vp != null:
				vp.set_input_as_handled()
		elif is_settings_open():
			close_settings()
			if vp != null:
				vp.set_input_as_handled()


## Moves focus to the primary control of the active menu layer for gamepad D-Pad navigation.
func grab_initial_focus() -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	if is_journal_open() and _journal_close_btn != null:
		_journal_close_btn.grab_focus()
		return
	if is_settings_open() and _settings_close_btn != null:
		_settings_close_btn.grab_focus()
		return
	if _prologue_btn != null and _prologue_btn.visible:
		_prologue_btn.grab_focus()
		return
	for entry: Dictionary in CHAPTER_ENTRIES:
		var cid: String = str(entry["id"])
		var refs: Dictionary = _card_refs.get(cid, {}) as Dictionary
		var open_btn: Button = refs.get("button") as Button
		if open_btn != null and open_btn.visible:
			open_btn.grab_focus()
			return


func _exit_tree() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if loc.is_connected("language_changed", _on_language_changed):
			loc.disconnect("language_changed", _on_language_changed)


## Returns all card IDs in Table of Contents order.
func get_card_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for entry: Dictionary in CHAPTER_ENTRIES:
		ids.append(str(entry["id"]))
	return ids


## Opens the "Дневник оценок" overlay populated from SaveManager.
func open_journal() -> void:
	_journal_tab = "grades"
	_refresh_journal()
	if _journal_overlay != null:
		_journal_overlay.visible = true
	if is_visible_in_tree():
		call_deferred("grab_initial_focus")


## Switches the active Journal tab ("grades" or "achievements") and refreshes contents.
func set_journal_tab(tab_name: String) -> void:
	_journal_tab = "achievements" if tab_name == "achievements" else "grades"
	_refresh_journal()


## Returns the currently active Journal tab ("grades" or "achievements").
func get_journal_tab() -> String:
	return _journal_tab


## Closes the "Дневник оценок" overlay.
func close_journal() -> void:
	if _journal_overlay != null:
		_journal_overlay.visible = false
	if is_visible_in_tree():
		call_deferred("grab_initial_focus")


## Returns true if the "Дневник оценок" overlay is currently visible.
func is_journal_open() -> bool:
	return _journal_overlay != null and _journal_overlay.visible


## Opens the Settings overlay and syncs control values from SaveManager/AudioManager.
func open_settings() -> void:
	cancel_reset_progress()
	refresh_from_save()
	if _settings_overlay != null:
		_settings_overlay.visible = true
	if is_visible_in_tree():
		call_deferred("grab_initial_focus")


## Closes the Settings overlay and hides any pending reset confirmation.
func close_settings() -> void:
	cancel_reset_progress()
	if _settings_overlay != null:
		_settings_overlay.visible = false
	if is_visible_in_tree():
		call_deferred("grab_initial_focus")


## Returns true if the Settings overlay is currently visible.
func is_settings_open() -> bool:
	return _settings_overlay != null and _settings_overlay.visible


## Displays the progress reset confirmation row inside Settings.
func request_reset_progress() -> void:
	if _reset_confirm_row != null:
		_reset_confirm_row.visible = true


## Confirms full progress reset (preserving settings) and refreshes menu state.
func confirm_reset_progress() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("reset_all_progress"):
		save_mgr.call("reset_all_progress")
	if _reset_confirm_row != null:
		_reset_confirm_row.visible = false
	refresh_from_save()


## Cancels the progress reset confirmation prompt.
func cancel_reset_progress() -> void:
	if _reset_confirm_row != null:
		_reset_confirm_row.visible = false


## Returns true if the progress reset confirmation prompt is currently visible.
func is_reset_confirm_open() -> bool:
	return _reset_confirm_row != null and _reset_confirm_row.visible


## Refreshes completion stamps, best times, stars, grades, journal, prologue, and settings from SaveManager.
func refresh_from_save() -> void:
	var save_mgr: Node = _get_save_manager()

	if _title_label != null:
		_title_label.text = _tr("menu.title", "Формулы на полях")
	if _subtitle_label != null:
		_subtitle_label.text = _tr("menu.subtitle", "Учебник физики, в который играют")

	for entry: Dictionary in CHAPTER_ENTRIES:
		var cid: String = str(entry["id"])
		var refs: Dictionary = _card_refs.get(cid, {}) as Dictionary
		var title_lbl: Label = refs.get("title_label") as Label
		var desc_lbl: Label = refs.get("desc_label") as Label
		var status_lbl: Label = refs.get("status_label") as Label
		var stamp_lbl: Label = refs.get("stamp_label") as Label
		var open_btn: Button = refs.get("button") as Button
		if title_lbl != null:
			title_lbl.text = _tr("%s.title" % cid, str(entry["title"]))
		if desc_lbl != null:
			desc_lbl.text = _tr("%s.desc" % cid, str(entry["desc"]))
		if open_btn != null:
			open_btn.text = _tr("menu.open", "Открыть")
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
			stamp_lbl.text = _tr("menu.solved_stamp", "РЕШЕНО!")
			if cid == "sandbox" or grade.is_empty():
				status_lbl.text = "%s  |  %s: %s" % [
					TextbookTheme.format_stars(stars),
					_tr("menu.best_prefix", "Лучшее"),
					_format_time_localized(best_time),
				]
			else:
				status_lbl.text = "%s  |  %s: %s  |  %s" % [
					TextbookTheme.format_stars(stars),
					_tr("menu.grade_prefix", "Оценка"),
					grade,
					_format_time_localized(best_time),
				]
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_TEXT)
		else:
			stamp_lbl.visible = false
			status_lbl.text = _tr("menu.free_exp", "Свободный опыт") if cid == "sandbox" else _tr("menu.open_chapter", "Открыть параграф")
			TextbookTheme.style_label(status_lbl, 13, TextbookTheme.COLOR_INK_MUTED)

	var prologue_done: bool = false
	if save_mgr != null and save_mgr.has_method("is_chapter_completed"):
		prologue_done = bool(save_mgr.call("is_chapter_completed", "chapter_0"))
	_refresh_prologue_button(prologue_done)
	_refresh_tutorial_ui(save_mgr)
	_refresh_daily_button(save_mgr)
	_refresh_boss_pen_button(save_mgr)
	_refresh_alchemy_button(save_mgr)

	var muted: bool = false
	var music_enabled: bool = true
	var show_vectors: bool = true
	var touch_mode: String = "auto"
	var music_vol: float = 0.6
	var sfx_vol: float = 0.9
	var large_font: bool = false
	var colorblind_mode: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		muted = bool(save_mgr.call("get_setting", "muted", false))
		music_enabled = bool(save_mgr.call("get_setting", "music_enabled", true))
		show_vectors = bool(save_mgr.call("get_setting", "show_vectors", true))
		touch_mode = str(save_mgr.call("get_setting", "touch_mode", "auto"))
		music_vol = clampf(float(save_mgr.call("get_setting", "music_volume", 0.6)), 0.0, 1.0)
		sfx_vol = clampf(float(save_mgr.call("get_setting", "sfx_volume", 0.9)), 0.0, 1.0)
		large_font = bool(save_mgr.call("get_setting", "large_font", false))
		colorblind_mode = bool(save_mgr.call("get_setting", "colorblind_mode", false))

	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null:
		if audio_mgr.has_method("is_muted"):
			muted = bool(audio_mgr.call("is_muted"))
		if audio_mgr.has_method("is_music_enabled"):
			music_enabled = bool(audio_mgr.call("is_music_enabled"))
		if audio_mgr.has_method("get_music_volume"):
			music_vol = float(audio_mgr.call("get_music_volume"))
		if audio_mgr.has_method("get_sfx_volume"):
			sfx_vol = float(audio_mgr.call("get_sfx_volume"))

	if _mute_btn != null:
		_mute_btn.text = _tr("menu.sound_off", "Звук: Выкл") if muted else _tr("menu.sound_on", "Звук: Вкл")
	if _music_btn != null:
		_music_btn.text = _tr("menu.music_on", "Музыка: Вкл") if music_enabled else _tr("menu.music_off", "Музыка: Выкл")
	if _vectors_btn != null:
		_vectors_btn.text = _tr("menu.vectors_on", "Векторы сил: Вкл") if show_vectors else _tr("menu.vectors_off", "Векторы сил: Выкл")
	if _touch_btn != null:
		if touch_mode == "on":
			_touch_btn.text = _tr("menu.touch_on", "Тач-кнопки: Вкл")
		elif touch_mode == "off":
			_touch_btn.text = _tr("menu.touch_off", "Тач-кнопки: Выкл")
		else:
			_touch_btn.text = _tr("menu.touch_auto", "Тач-кнопки: Авто")
	if _journal_btn != null:
		_journal_btn.text = _tr("menu.journal", "Дневник")
	if _settings_btn != null:
		_settings_btn.text = _tr("menu.settings", "Настройки")
	if _language_quick_btn != null:
		var active_lang: String = _get_active_language()
		_language_quick_btn.text = _tr("menu.lang_en", "Lang: EN") if active_lang == "en" else _tr("menu.lang_ru", "Язык: RU")
	if _journal_title_label != null:
		_journal_title_label.text = _tr("journal.title", "Дневник оценок")
	if _journal_close_btn != null:
		_journal_close_btn.text = _tr("menu.close", "Закрыть")

	_syncing_settings_ui = true
	if _music_vol_slider != null:
		_music_vol_slider.set_value_no_signal(music_vol)
	if _sfx_vol_slider != null:
		_sfx_vol_slider.set_value_no_signal(sfx_vol)
	_syncing_settings_ui = false

	if _settings_title_label != null:
		_settings_title_label.text = _tr("settings.title", "Настройки")
	if _settings_close_btn != null:
		_settings_close_btn.text = _tr("menu.close", "Закрыть")
	if _music_vol_label != null:
		_music_vol_label.text = _tr("settings.music_vol", "Громкость музыки")
	if _sfx_vol_label != null:
		_sfx_vol_label.text = _tr("settings.sfx_vol", "Громкость эффектов")
	if _large_font_btn != null:
		_large_font_btn.text = _tr("settings.large_font_on", "Крупный шрифт: Вкл") if large_font else _tr("settings.large_font_off", "Крупный шрифт: Выкл")
	if _colorblind_btn != null:
		_colorblind_btn.text = _tr("settings.colorblind_on", "Дальтонизм: Вкл") if colorblind_mode else _tr("settings.colorblind_off", "Дальтонизм: Выкл")
	if _language_btn != null:
		_language_btn.text = _tr("settings.language", "Язык: RU / EN")
	if _reset_progress_btn != null:
		_reset_progress_btn.text = _tr("settings.reset_progress", "Сбросить прогресс")
	if _reset_confirm_label != null:
		_reset_confirm_label.text = _tr("settings.reset_confirm", "Точно сбросить весь прогресс прохождения?")
	if _confirm_yes_btn != null:
		_confirm_yes_btn.text = _tr("settings.yes", "Да")
	if _confirm_no_btn != null:
		_confirm_no_btn.text = _tr("settings.no", "Нет")

	_refresh_journal()


func _apply_styles() -> void:
	if _cover_panel != null:
		_cover_panel.add_theme_stylebox_override("panel", TextbookTheme.make_book_cover_style(16, 8))
	if _title_label != null:
		TextbookTheme.style_label(_title_label, 28, TextbookTheme.COLOR_INK_TEXT)
		_title_label.add_theme_color_override("font_shadow_color", Color(0.75, 0.58, 0.30, 0.35))
		_title_label.add_theme_constant_override("shadow_offset_x", 1)
		_title_label.add_theme_constant_override("shadow_offset_y", 2)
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
	if _settings_btn != null:
		TextbookTheme.style_paper_button(_settings_btn, 13, 12, 6)
	if _language_quick_btn != null:
		TextbookTheme.style_paper_button(_language_quick_btn, 13, 12, 6)
	_apply_tutorial_banner_styles()
	_apply_flagship_button_styles()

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

	if _settings_panel != null:
		TextbookTheme.style_panel(_settings_panel, true, 16, 12)
	if _settings_title_label != null:
		TextbookTheme.style_label(_settings_title_label, 20, TextbookTheme.COLOR_INK_TEXT)
	if _settings_rule != null:
		_settings_rule.color = TextbookTheme.COLOR_RED_RULE
	if _settings_close_btn != null:
		TextbookTheme.style_paper_button(_settings_close_btn, 13, 12, 5)
	if _music_vol_label != null:
		TextbookTheme.style_label(_music_vol_label, 14, TextbookTheme.COLOR_INK_TEXT)
	if _sfx_vol_label != null:
		TextbookTheme.style_label(_sfx_vol_label, 14, TextbookTheme.COLOR_INK_TEXT)
	if _music_vol_slider != null:
		TextbookTheme.style_slider(_music_vol_slider)
	if _sfx_vol_slider != null:
		TextbookTheme.style_slider(_sfx_vol_slider)
	for sbtn: Button in [_large_font_btn, _colorblind_btn, _language_btn]:
		if sbtn != null:
			TextbookTheme.style_paper_button(sbtn, 13, 12, 6)
	if _reset_progress_btn != null:
		TextbookTheme.style_button(_reset_progress_btn, 13, TextbookTheme.COLOR_PAPER_CREAM, TextbookTheme.COLOR_RED_RULE, 14, 6)
	if _reset_confirm_label != null:
		TextbookTheme.style_label(_reset_confirm_label, 13, TextbookTheme.COLOR_RED_RULE)
	if _confirm_yes_btn != null:
		TextbookTheme.style_button(_confirm_yes_btn, 13, TextbookTheme.COLOR_RED_RULE, TextbookTheme.COLOR_PAPER_CREAM, 14, 6)
	if _confirm_no_btn != null:
		TextbookTheme.style_paper_button(_confirm_no_btn, 13, 14, 6)


func _wire_cards() -> void:
	if _cards_grid == null:
		return

	for entry: Dictionary in CHAPTER_ENTRIES:
		var cid: String = str(entry["id"])
		var card_name: String = str(entry["node"])
		var card: PanelContainer = _cards_grid.get_node_or_null(card_name) as PanelContainer
		if card == null:
			continue

		_apply_card_style(card, cid, false)
		if not card.mouse_entered.is_connected(_on_card_hovered):
			card.mouse_entered.connect(_on_card_hovered.bind(card, cid, true))
		if not card.mouse_exited.is_connected(_on_card_hovered):
			card.mouse_exited.connect(_on_card_hovered.bind(card, cid, false))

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
			"title_label": title_lbl,
			"desc_label": desc_lbl,
			"status_label": status_lbl,
			"stamp_label": stamp_lbl,
			"button": open_btn,
		}


func _wire_settings() -> void:
	if _prologue_btn != null and not _prologue_btn.pressed.is_connected(_on_prologue_pressed):
		_prologue_btn.pressed.connect(_on_prologue_pressed)
	if _tutorial_btn != null and not _tutorial_btn.pressed.is_connected(_on_tutorial_pressed):
		_tutorial_btn.pressed.connect(_on_tutorial_pressed)
	if _tutorial_start_btn != null and not _tutorial_start_btn.pressed.is_connected(_on_tutorial_start_pressed):
		_tutorial_start_btn.pressed.connect(_on_tutorial_start_pressed)
	if _tutorial_skip_btn != null and not _tutorial_skip_btn.pressed.is_connected(_on_tutorial_skip_pressed):
		_tutorial_skip_btn.pressed.connect(_on_tutorial_skip_pressed)
	if _daily_btn != null and not _daily_btn.pressed.is_connected(_on_daily_challenge_pressed):
		_daily_btn.pressed.connect(_on_daily_challenge_pressed)
	if _boss_pen_btn != null and not _boss_pen_btn.pressed.is_connected(_on_card_pressed):
		_boss_pen_btn.pressed.connect(_on_card_pressed.bind("chapter_12"))
	if _alchemy_btn != null and not _alchemy_btn.pressed.is_connected(_on_card_pressed):
		_alchemy_btn.pressed.connect(_on_card_pressed.bind("chapter_13"))
	if _tab_grades_btn != null and not _tab_grades_btn.pressed.is_connected(_on_tab_grades_pressed):
		_tab_grades_btn.pressed.connect(_on_tab_grades_pressed)
	if _tab_achievements_btn != null and not _tab_achievements_btn.pressed.is_connected(_on_tab_achievements_pressed):
		_tab_achievements_btn.pressed.connect(_on_tab_achievements_pressed)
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
	if _settings_btn != null and not _settings_btn.pressed.is_connected(_on_settings_pressed):
		_settings_btn.pressed.connect(_on_settings_pressed)
	if _settings_close_btn != null and not _settings_close_btn.pressed.is_connected(_on_settings_close_pressed):
		_settings_close_btn.pressed.connect(_on_settings_close_pressed)
	if _music_vol_slider != null and not _music_vol_slider.value_changed.is_connected(_on_music_volume_changed):
		_music_vol_slider.value_changed.connect(_on_music_volume_changed)
	if _sfx_vol_slider != null and not _sfx_vol_slider.value_changed.is_connected(_on_sfx_volume_changed):
		_sfx_vol_slider.value_changed.connect(_on_sfx_volume_changed)
	if _large_font_btn != null and not _large_font_btn.pressed.is_connected(_on_large_font_pressed):
		_large_font_btn.pressed.connect(_on_large_font_pressed)
	if _colorblind_btn != null and not _colorblind_btn.pressed.is_connected(_on_colorblind_pressed):
		_colorblind_btn.pressed.connect(_on_colorblind_pressed)
	if _language_btn != null and not _language_btn.pressed.is_connected(_on_language_pressed):
		_language_btn.pressed.connect(_on_language_pressed)
	if _language_quick_btn != null and not _language_quick_btn.pressed.is_connected(_on_language_pressed):
		_language_quick_btn.pressed.connect(_on_language_pressed)
	if _reset_progress_btn != null and not _reset_progress_btn.pressed.is_connected(_on_reset_progress_pressed):
		_reset_progress_btn.pressed.connect(_on_reset_progress_pressed)
	if _confirm_yes_btn != null and not _confirm_yes_btn.pressed.is_connected(_on_confirm_reset_yes_pressed):
		_confirm_yes_btn.pressed.connect(_on_confirm_reset_yes_pressed)
	if _confirm_no_btn != null and not _confirm_no_btn.pressed.is_connected(_on_confirm_reset_no_pressed):
		_confirm_no_btn.pressed.connect(_on_confirm_reset_no_pressed)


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
	var unlocked_count: int = 0
	var total_ach: int = SaveManagerScript.ACHIEVEMENT_ORDER.size()
	var ach_summary: Array = []
	if save_mgr != null and save_mgr.has_method("get_achievements_summary"):
		ach_summary = save_mgr.call("get_achievements_summary") as Array
		for a_item: Variant in ach_summary:
			if a_item is Dictionary and bool((a_item as Dictionary).get("unlocked", false)):
				unlocked_count += 1

	if _tab_grades_btn != null:
		_tab_grades_btn.text = _tr("journal.tab_grades", "Оценки")
		if _journal_tab == "grades":
			TextbookTheme.style_button(_tab_grades_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 12, 5)
		else:
			TextbookTheme.style_paper_button(_tab_grades_btn, 13, 12, 5)
	if _tab_achievements_btn != null:
		_tab_achievements_btn.text = _tr("journal.tab_achievements", "Достижения (%d/14)") % unlocked_count
		if _journal_tab == "achievements":
			TextbookTheme.style_button(_tab_achievements_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 12, 5)
		else:
			TextbookTheme.style_paper_button(_tab_achievements_btn, 13, 12, 5)

	if _journal_tab == "achievements":
		_refresh_journal_achievements(ach_summary, unlocked_count, total_ach)
		return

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
		_journal_summary_label.text = _tr("journal.summary", "Пройдено: %d/%d  |  Звёзды: %d/%d  |  Без ошибок: %d  |  Средняя оценка: %s") % [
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
		_journal_rows.remove_child(child)
		child.queue_free()

	var title_by_id: Dictionary = {
		"chapter_0": _tr("chapter_0.title", "§0. Как читать поля"),
	}
	for entry_meta: Dictionary in CHAPTER_ENTRIES:
		var entry_id: String = str(entry_meta["id"])
		title_by_id[entry_id] = _tr("%s.title" % entry_id, str(entry_meta["title"]))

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
		time_lbl.text = _format_time_localized(best_time) if completed else "—"
		TextbookTheme.style_label(time_lbl, 13, TextbookTheme.COLOR_INK_MUTED)
		row.add_child(time_lbl)

		var grade_lbl := Label.new()
		grade_lbl.custom_minimum_size.x = 90.0
		grade_lbl.text = (_tr("journal.grade_fmt", "Оценка: %s") % grade) if completed and not grade.is_empty() else (_tr("journal.grade_fmt", "Оценка: %s") % "—")
		TextbookTheme.style_label(grade_lbl, 13, TextbookTheme.COLOR_RED_RULE if completed else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(grade_lbl)

		var flawless_lbl := Label.new()
		flawless_lbl.custom_minimum_size.x = 92.0
		flawless_lbl.text = _tr("journal.flawless_yes", "Без ошибок") if (completed and flawless) else "—"
		TextbookTheme.style_label(flawless_lbl, 12, Color("256b38") if (completed and flawless) else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(flawless_lbl)

		_journal_rows.add_child(row)


func _refresh_journal_achievements(ach_summary: Array, unlocked_count: int, total_ach: int) -> void:
	if _journal_summary_label != null:
		_journal_summary_label.text = _tr("journal.unlocked_ratio", "Открыто печатей: %d / %d") % [unlocked_count, total_ach]

	if _journal_rows == null:
		return

	for child: Node in _journal_rows.get_children():
		_journal_rows.remove_child(child)
		child.queue_free()

	for item_var: Variant in ach_summary:
		if not (item_var is Dictionary):
			continue
		var item: Dictionary = item_var as Dictionary
		var unlocked: bool = bool(item.get("unlocked", false))
		var title_key: String = str(item.get("title_key", ""))
		var desc_key: String = str(item.get("desc_key", ""))

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var badge_lbl := Label.new()
		badge_lbl.custom_minimum_size.x = 100.0
		badge_lbl.text = _tr("journal.ach_unlocked", "ПОЛУЧЕНО") if unlocked else _tr("journal.ach_locked", "Закрыто")
		if unlocked:
			badge_lbl.add_theme_stylebox_override("normal", TextbookTheme.make_stamp_style())
			TextbookTheme.style_label(badge_lbl, 11, TextbookTheme.COLOR_RED_RULE)
		else:
			TextbookTheme.style_label(badge_lbl, 12, TextbookTheme.COLOR_INK_MUTED)
		row.add_child(badge_lbl)

		var title_lbl := Label.new()
		title_lbl.custom_minimum_size.x = 175.0
		title_lbl.text = _tr(title_key, title_key)
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		TextbookTheme.style_label(title_lbl, 13, TextbookTheme.COLOR_INK_TEXT if unlocked else TextbookTheme.COLOR_INK_MUTED)
		row.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.text = _tr(desc_key, desc_key)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		TextbookTheme.style_label(desc_lbl, 12, TextbookTheme.COLOR_INK_MUTED)
		row.add_child(desc_lbl)

		_journal_rows.add_child(row)


func _on_tab_grades_pressed() -> void:
	_play_ui_click()
	set_journal_tab("grades")


func _on_tab_achievements_pressed() -> void:
	_play_ui_click()
	set_journal_tab("achievements")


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


func _on_save_settings_changed(key: String, _value: Variant) -> void:
	if key == "large_font":
		_sync_large_font_from_save()
		_reapply_all_styles()
		_update_grid_columns()
	refresh_from_save()


func _on_language_changed(_lang: String) -> void:
	refresh_from_save()


func _on_prologue_pressed() -> void:
	_play_ui_click()
	chapter_selected.emit("chapter_0")


func _on_daily_challenge_pressed() -> void:
	_play_ui_click()
	chapter_selected.emit("daily_challenge")


func _on_settings_pressed() -> void:
	_play_ui_click()
	open_settings()


func _on_settings_close_pressed() -> void:
	_play_ui_click()
	close_settings()


func _on_music_volume_changed(val: float) -> void:
	if _syncing_settings_ui:
		return
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("set_music_volume"):
		audio_mgr.call("set_music_volume", val)
	else:
		var save_mgr: Node = _get_save_manager()
		if save_mgr != null and save_mgr.has_method("set_setting"):
			save_mgr.call("set_setting", "music_volume", val)


func _on_sfx_volume_changed(val: float) -> void:
	if _syncing_settings_ui:
		return
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("set_sfx_volume"):
		audio_mgr.call("set_sfx_volume", val)
	else:
		var save_mgr: Node = _get_save_manager()
		if save_mgr != null and save_mgr.has_method("set_setting"):
			save_mgr.call("set_setting", "sfx_volume", val)


func _on_large_font_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null:
		return
	var current: bool = bool(save_mgr.call("get_setting", "large_font", false))
	save_mgr.call("set_setting", "large_font", not current)


func _on_colorblind_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr == null:
		return
	var current: bool = bool(save_mgr.call("get_setting", "colorblind_mode", false))
	save_mgr.call("set_setting", "colorblind_mode", not current)


func _on_language_pressed() -> void:
	_play_ui_click()
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("get_language") and loc.has_method("set_language"):
		var next_lang: String = "en" if str(loc.call("get_language")) == "ru" else "ru"
		loc.call("set_language", next_lang)


func _on_reset_progress_pressed() -> void:
	_play_ui_click()
	request_reset_progress()


func _on_confirm_reset_yes_pressed() -> void:
	_play_ui_click()
	confirm_reset_progress()


func _on_confirm_reset_no_pressed() -> void:
	_play_ui_click()
	cancel_reset_progress()


func _refresh_prologue_button(completed: bool) -> void:
	if _prologue_btn == null:
		return
	_prologue_btn.tooltip_text = _tr("chapter_0.title", "§0. Как читать поля")
	if completed:
		_prologue_btn.text = _tr("menu.prologue", "§0. Пролог")
		TextbookTheme.style_paper_button(_prologue_btn, 13, 14, 6)
	else:
		_prologue_btn.text = _tr("menu.prologue_first", "§0. Пролог (начни здесь!)")
		TextbookTheme.style_button(_prologue_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 14, 6)
		var normal_box := TextbookTheme.make_button_style(TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_RED_RULE, 6, 14, 6)
		normal_box.set_border_width_all(3)
		var hover_box := TextbookTheme.make_button_style(TextbookTheme.COLOR_BRASS_HOVER, TextbookTheme.COLOR_RED_RULE, 6, 14, 6)
		hover_box.set_border_width_all(3)
		var press_box := TextbookTheme.make_button_style(TextbookTheme.COLOR_BRASS_PRESSED, TextbookTheme.COLOR_RED_RULE, 6, 14, 6)
		press_box.set_border_width_all(3)
		_prologue_btn.add_theme_stylebox_override("normal", normal_box)
		_prologue_btn.add_theme_stylebox_override("hover", hover_box)
		_prologue_btn.add_theme_stylebox_override("pressed", press_box)


func _refresh_daily_button(save_mgr: Node) -> void:
	if _daily_btn == null:
		return
	var base_label: String = _tr("menu.daily_challenge", "Задача дня")
	var today_done: bool = false
	var streak: int = 0
	if save_mgr != null and save_mgr.has_method("get_daily_summary"):
		var dsum: Dictionary = save_mgr.call("get_daily_summary") as Dictionary
		today_done = bool(dsum.get("today_completed", false))
		streak = int(dsum.get("streak", 0))
	if today_done:
		_daily_btn.text = "%s [OK | %d]" % [base_label, maxi(1, streak)]
		TextbookTheme.style_paper_button(_daily_btn, 13, 14, 6)
	else:
		_daily_btn.text = base_label
		TextbookTheme.style_button(_daily_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 14, 6)


func _apply_flagship_button_styles() -> void:
	if _boss_pen_btn != null:
		_style_accent_badge_button(
			_boss_pen_btn,
			Color("#FCE5E2"),
			Color("#F8CFCB"),
			Color("#F2B8B2"),
			Color("#B82925"),
			Color("#7A1613")
		)
	if _alchemy_btn != null:
		_style_accent_badge_button(
			_alchemy_btn,
			Color("#EAE6FB"),
			Color("#DDD5F8"),
			Color("#CEC2F4"),
			Color("#5238A8"),
			Color("#36217A")
		)


func _style_accent_badge_button(
	btn: Button,
	bg_norm: Color,
	bg_hover: Color,
	bg_press: Color,
	border_col: Color,
	text_col: Color,
	font_size: int = 13,
	pad_h: int = 14,
	pad_v: int = 6
) -> void:
	TextbookTheme.style_button(btn, font_size, bg_norm, text_col, pad_h, pad_v)
	var norm_box := TextbookTheme.make_button_style(bg_norm, border_col, 6, pad_h, pad_v).duplicate() as StyleBoxFlat
	norm_box.set_border_width_all(3)
	var hov_box := TextbookTheme.make_button_style(bg_hover, border_col, 6, pad_h, pad_v).duplicate() as StyleBoxFlat
	hov_box.set_border_width_all(3)
	var prs_box := TextbookTheme.make_button_style(bg_press, border_col, 6, pad_h, pad_v).duplicate() as StyleBoxFlat
	prs_box.set_border_width_all(3)
	btn.add_theme_stylebox_override("normal", norm_box)
	btn.add_theme_stylebox_override("hover", hov_box)
	btn.add_theme_stylebox_override("pressed", prs_box)
	btn.add_theme_stylebox_override("focus", hov_box)


func _apply_tutorial_banner_styles() -> void:
	if _tutorial_banner != null:
		var box := TextbookTheme.make_paper_panel_style(Color("#FFF7E4"), TextbookTheme.COLOR_RED_RULE, 2, 6, 10, 3)
		_tutorial_banner.add_theme_stylebox_override("panel", box)
	if _tutorial_banner_label != null:
		TextbookTheme.style_label(_tutorial_banner_label, 12, TextbookTheme.COLOR_INK_TEXT)
	if _tutorial_start_btn != null:
		_style_accent_badge_button(
			_tutorial_start_btn,
			TextbookTheme.COLOR_BRASS_BTN,
			TextbookTheme.COLOR_BRASS_HOVER,
			TextbookTheme.COLOR_BRASS_PRESSED,
			TextbookTheme.COLOR_RED_RULE,
			TextbookTheme.COLOR_INK_TEXT,
			12,
			10,
			3
		)
	if _tutorial_skip_btn != null:
		TextbookTheme.style_paper_button(_tutorial_skip_btn, 12, 10, 3)


func _on_tutorial_pressed() -> void:
	_play_ui_click()
	chapter_selected.emit("tutorial")


func _on_tutorial_start_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "tutorial_banner_dismissed", true)
	if _tutorial_banner != null:
		_tutorial_banner.visible = false
	chapter_selected.emit("tutorial")


func _on_tutorial_skip_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("set_setting"):
		save_mgr.call("set_setting", "tutorial_banner_dismissed", true)
	if _tutorial_banner != null:
		_tutorial_banner.visible = false


func _refresh_tutorial_ui(save_mgr: Node) -> void:
	var completed: bool = false
	var dismissed: bool = false
	if save_mgr != null:
		if save_mgr.has_method("is_chapter_completed"):
			completed = bool(save_mgr.call("is_chapter_completed", "tutorial"))
		if save_mgr.has_method("get_setting"):
			dismissed = bool(save_mgr.call("get_setting", "tutorial_banner_dismissed", false))
	if _tutorial_banner != null:
		_tutorial_banner.visible = (not completed) and (not dismissed)
	if _tutorial_banner_label != null:
		_tutorial_banner_label.text = _tr(
			"menu.tutorial_banner_title",
			"Рекомендуем новичкам: короткий курс обучения по всем 9 законам и спецмеханикам (необязательно)."
		)
	if _tutorial_start_btn != null:
		_tutorial_start_btn.text = _tr("menu.tutorial_banner_start", "Пройти обучение")
	if _tutorial_skip_btn != null:
		_tutorial_skip_btn.text = _tr("menu.tutorial_banner_skip", "Пропустить")
	if _tutorial_btn != null:
		var base_label: String = _tr("menu.tutorial_btn", "Обучение")
		_tutorial_btn.text = "%s [OK]" % base_label if completed else base_label
		if completed:
			TextbookTheme.style_paper_button(_tutorial_btn, 13, 14, 6)
		else:
			_style_accent_badge_button(
				_tutorial_btn,
				Color("#FFF3D6"),
				Color("#F8E5B8"),
				Color("#EFD598"),
				Color("#B07A18"),
				TextbookTheme.COLOR_INK_TEXT
			)


func _refresh_boss_pen_button(save_mgr: Node) -> void:
	if _boss_pen_btn == null:
		return
	var base_label: String = _tr("menu.boss_pen", "§12. Босс: Красная Ручка")
	var boss_done: bool = false
	if save_mgr != null and save_mgr.has_method("is_chapter_completed"):
		boss_done = bool(save_mgr.call("is_chapter_completed", "chapter_12"))
	_boss_pen_btn.text = "%s [OK]" % base_label if boss_done else base_label
	_apply_flagship_button_styles()


func _refresh_alchemy_button(save_mgr: Node) -> void:
	if _alchemy_btn == null:
		return
	var base_label: String = _tr("menu.alchemy", "§13. Алхимия Формул")
	var done: bool = false
	if save_mgr != null and save_mgr.has_method("is_chapter_completed"):
		done = bool(save_mgr.call("is_chapter_completed", "chapter_13"))
	_alchemy_btn.text = "%s [OK]" % base_label if done else base_label
	_apply_flagship_button_styles()


func _get_card_accent_color(chapter_id: String) -> Color:
	return CHAPTER_ACCENT_COLORS.get(chapter_id, TextbookTheme.COLOR_INK_BORDER) as Color


func _apply_card_style(card: PanelContainer, chapter_id: String, hovered: bool) -> void:
	if card == null:
		return
	var accent: Color = _get_card_accent_color(chapter_id)
	card.add_theme_stylebox_override("panel", TextbookTheme.make_chapter_card_style(accent, hovered, 11, 7))


func _on_card_hovered(card: PanelContainer, chapter_id: String, hovered: bool) -> void:
	_apply_card_style(card, chapter_id, hovered)


func _reapply_all_styles() -> void:
	_apply_styles()
	for cid: String in _card_refs.keys():
		var refs: Dictionary = _card_refs[cid] as Dictionary
		var card: PanelContainer = refs.get("card") as PanelContainer
		var title_lbl: Label = refs.get("title_label") as Label
		var desc_lbl: Label = refs.get("desc_label") as Label
		var stamp_lbl: Label = refs.get("stamp_label") as Label
		var open_btn: Button = refs.get("button") as Button
		if card != null:
			_apply_card_style(card, cid, false)
		if title_lbl != null:
			TextbookTheme.style_label(title_lbl, 15, TextbookTheme.COLOR_INK_TEXT)
		if desc_lbl != null:
			TextbookTheme.style_label(desc_lbl, 12, TextbookTheme.COLOR_INK_MUTED)
		if stamp_lbl != null:
			stamp_lbl.add_theme_stylebox_override("normal", TextbookTheme.make_stamp_style())
			TextbookTheme.style_label(stamp_lbl, 11, TextbookTheme.COLOR_RED_RULE)
		if open_btn != null:
			TextbookTheme.style_button(open_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 12, 5)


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
	if _settings_panel != null and size.x > 1.0 and size.y > 1.0:
		var s_w: float = minf(560.0, maxf(300.0, size.x - 32.0))
		var s_h: float = minf(330.0, maxf(220.0, size.y - 32.0))
		_settings_panel.custom_minimum_size = Vector2(s_w, s_h)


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


func _get_localization() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("Localization")


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


func _get_audio_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("AudioManager")


func _setup_gamepad_focus() -> void:
	for scroll_ctrl: ScrollContainer in [_scroll_container, _journal_scroll, _settings_scroll]:
		if scroll_ctrl != null:
			scroll_ctrl.follow_focus = true

	var focus_controls: Array[Control] = [
		_prologue_btn,
		_tutorial_btn,
		_daily_btn,
		_boss_pen_btn,
		_alchemy_btn,
		_mute_btn,
		_music_btn,
		_vectors_btn,
		_touch_btn,
		_language_quick_btn,
		_journal_btn,
		_settings_btn,
		_journal_close_btn,
		_tab_grades_btn,
		_tab_achievements_btn,
		_settings_close_btn,
		_music_vol_slider,
		_sfx_vol_slider,
		_large_font_btn,
		_colorblind_btn,
		_language_btn,
		_reset_progress_btn,
		_confirm_yes_btn,
		_confirm_no_btn,
	]
	for ctrl: Control in focus_controls:
		if ctrl != null:
			ctrl.focus_mode = Control.FOCUS_ALL

	for cid: String in _card_refs.keys():
		var refs: Dictionary = _card_refs[cid] as Dictionary
		var card: PanelContainer = refs.get("card") as PanelContainer
		var open_btn: Button = refs.get("button") as Button
		if card != null:
			card.focus_mode = Control.FOCUS_NONE
		if open_btn != null:
			open_btn.focus_mode = Control.FOCUS_ALL


func _get_active_language() -> String:
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("get_language"):
		return str(loc.call("get_language")).strip_edges().to_lower()
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		return str(save_mgr.call("get_setting", "language", "ru")).strip_edges().to_lower()
	return "ru"


func _play_ui_click() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")
