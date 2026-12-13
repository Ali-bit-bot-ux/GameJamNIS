extends TestCase

const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const ITCH_PAGE_RES_PATH: String = "res://ITCH_PAGE.md"
const ITCH_COVER_RES_PATH: String = "res://build/itch_media/itch_cover_630x500.png"
const ITCH_BANNER_RES_PATH: String = "res://build/itch_media/itch_banner_960x300.png"


func run_tests(tree: SceneTree) -> void:
	await _test_main_menu_editorial_redesign(tree)
	await _test_main_3d_diorama_props(tree)
	_test_itch_kit_files_and_dimensions()


func _test_main_menu_editorial_redesign(tree: SceneTree) -> void:
	var packed: PackedScene = load(MAIN_MENU_SCENE_PATH) as PackedScene
	assert_not_null(packed, "main_menu.tscn must load")
	if packed == null:
		return

	var menu: MainMenuUI = packed.instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame

	var cover_panel: PanelContainer = menu.find_child("CoverPanel", true, false) as PanelContainer
	assert_not_null(cover_panel, "MainMenu must contain CoverPanel")
	if cover_panel != null:
		var panel_sb: StyleBox = cover_panel.get_theme_stylebox("panel")
		assert_true(panel_sb is StyleBoxFlat, "CoverPanel panel override must be StyleBoxFlat")
		if panel_sb is StyleBoxFlat:
			var flat: StyleBoxFlat = panel_sb as StyleBoxFlat
			assert_true(flat.border_width_left >= 6, "CoverPanel hardcover spine border_width_left must be >= 6")
			assert_true(flat.shadow_size >= 12, "CoverPanel shadow_size must be >= 12")

	var gold_rule: ColorRect = menu.find_child("GoldRule", true, false) as ColorRect
	assert_not_null(gold_rule, "HeaderBox must contain decorative GoldRule ColorRect")

	var category_cards: Array[String] = [
		"CardChapter1",
		"CardChapter4",
		"CardChapter5",
		"CardChapter9",
		"CardSandbox",
	]
	var accent_colors: Dictionary = {}
	for card_name: String in category_cards:
		var card: PanelContainer = menu.find_child(card_name, true, false) as PanelContainer
		assert_not_null(card, "CardsGrid must contain %s" % card_name)
		if card != null:
			var card_sb: StyleBox = card.get_theme_stylebox("panel")
			assert_true(card_sb is StyleBoxFlat, "%s must use StyleBoxFlat override" % card_name)
			if card_sb is StyleBoxFlat:
				var cflat: StyleBoxFlat = card_sb as StyleBoxFlat
				assert_true(cflat.border_width_left >= 5, "%s left accent strip must be >= 5px" % card_name)
				accent_colors[card_name] = cflat.border_color

	if accent_colors.size() == category_cards.size():
		assert_true(accent_colors["CardChapter1"] != accent_colors["CardChapter4"], "Chapter 1 and Chapter 4 cards must have distinct accent colors")
		assert_true(accent_colors["CardChapter4"] != accent_colors["CardChapter5"], "Chapter 4 and Chapter 5 cards must have distinct accent colors")
		assert_true(accent_colors["CardChapter5"] != accent_colors["CardChapter9"], "Chapter 5 and Chapter 9 cards must have distinct accent colors")
		assert_true(accent_colors["CardChapter9"] != accent_colors["CardSandbox"], "Chapter 9 and Sandbox cards must have distinct accent colors")

	menu.queue_free()
	await tree.process_frame


func _test_main_3d_diorama_props(tree: SceneTree) -> void:
	var packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	assert_not_null(packed, "main.tscn must load")
	if packed == null:
		return

	var main_node: Node = packed.instantiate()
	tree.root.add_child(main_node)
	await tree.process_frame

	var backdrop: Node3D = main_node.get_node_or_null("MenuBackdrop3D") as Node3D
	assert_not_null(backdrop, "Main scene must contain MenuBackdrop3D")
	if backdrop != null:
		assert_not_null(backdrop.get_node_or_null("MenuPendulum"), "MenuBackdrop3D must contain MenuPendulum")
		assert_not_null(backdrop.get_node_or_null("MenuEraserLeft"), "MenuBackdrop3D must contain MenuEraserLeft")
		assert_not_null(backdrop.get_node_or_null("MenuDominoRight"), "MenuBackdrop3D must contain MenuDominoRight")

	main_node.queue_free()
	await tree.process_frame
	await tree.physics_frame


func _test_itch_kit_files_and_dimensions() -> void:
	assert_true(FileAccess.file_exists(ITCH_PAGE_RES_PATH), "ITCH_PAGE.md must exist")
	if FileAccess.file_exists(ITCH_PAGE_RES_PATH):
		var md: String = FileAccess.get_file_as_string(ITCH_PAGE_RES_PATH)
		assert_true(md.contains("itch_cover_630x500.png"), "ITCH_PAGE.md must reference itch_cover_630x500.png")
		assert_true(md.contains("itch_banner_960x300.png"), "ITCH_PAGE.md must reference itch_banner_960x300.png")
		assert_true(md.contains("tutorial_stage.png"), "ITCH_PAGE.md must reference tutorial_stage.png")
		assert_true(md.contains("web_nothreads"), "ITCH_PAGE.md must mention web_nothreads compatibility")

	var cover_abs: String = ProjectSettings.globalize_path(ITCH_COVER_RES_PATH)
	assert_true(FileAccess.file_exists(cover_abs), "itch_cover_630x500.png must exist at %s" % cover_abs)
	if FileAccess.file_exists(cover_abs):
		var cover_img := Image.load_from_file(cover_abs)
		assert_not_null(cover_img, "itch_cover_630x500.png must decode as Image")
		if cover_img != null:
			assert_eq(cover_img.get_width(), 630, "itch_cover_630x500.png width must be 630")
			assert_eq(cover_img.get_height(), 500, "itch_cover_630x500.png height must be 500")

	var banner_abs: String = ProjectSettings.globalize_path(ITCH_BANNER_RES_PATH)
	assert_true(FileAccess.file_exists(banner_abs), "itch_banner_960x300.png must exist at %s" % banner_abs)
	if FileAccess.file_exists(banner_abs):
		var banner_img := Image.load_from_file(banner_abs)
		assert_not_null(banner_img, "itch_banner_960x300.png must decode as Image")
		if banner_img != null:
			assert_eq(banner_img.get_width(), 960, "itch_banner_960x300.png width must be 960")
			assert_eq(banner_img.get_height(), 300, "itch_banner_960x300.png height must be 300")

