class_name TextbookTheme
extends RefCounted

## Shared warm textbook parchment, ink, red margin, and brass UI styling helpers.

const COLOR_PAPER_CREAM: Color = Color("f7eedc")
const COLOR_PAPER_MARGIN: Color = Color("efe2c6")
const COLOR_INK_BORDER: Color = Color("3c2f24")
const COLOR_RED_RULE: Color = Color("c94038")
const COLOR_BRASS_BTN: Color = Color("d9a441")
const COLOR_BRASS_HOVER: Color = Color("e7b85e")
const COLOR_BRASS_PRESSED: Color = Color("ba8629")
const COLOR_INK_TEXT: Color = Color("241b15")
const COLOR_INK_MUTED: Color = Color("5a493c")
const COLOR_PAPER_HOVER: Color = Color("fcf5e6")
const COLOR_PAPER_PRESSED: Color = Color("e3d3b4")
const COLOR_SHADOW: Color = Color(0.14, 0.1, 0.08, 0.22)
const COLOR_TOUCH_BG: Color = Color(0.97, 0.93, 0.86, 0.72)
const COLOR_TOUCH_HOVER: Color = Color(0.99, 0.96, 0.90, 0.88)
const COLOR_TOUCH_PRESSED: Color = Color(0.85, 0.64, 0.25, 0.88)
const LARGE_FONT_SCALE: float = 1.25

static var _font_scale: float = 1.0
static var _panel_style_cache: Dictionary = {}
static var _button_style_cache: Dictionary = {}


## Enables or disables 1.25x accessible font scaling.
static func set_large_font(enabled: bool) -> void:
	_font_scale = LARGE_FONT_SCALE if enabled else 1.0


## Returns true if large font accessibility scaling is enabled.
static func is_large_font() -> bool:
	return _font_scale > 1.01


## Returns current UI font scale multiplier (1.0 or 1.25).
static func get_font_scale() -> float:
	return _font_scale


## Scales a base font size by the current accessibility font scale (exact 1:1 when 1.0).
static func scaled_font(base_size: int) -> int:
	if is_equal_approx(_font_scale, 1.0):
		return base_size
	return maxi(10, int(round(float(base_size) * _font_scale)))


## Creates a warm parchment StyleBoxFlat for panels and cards.
static func make_paper_panel_style(
	bg_color: Color = COLOR_PAPER_CREAM,
	border_color: Color = COLOR_INK_BORDER,
	border_width: int = 2,
	corner_radius: int = 8,
	pad_h: int = 12,
	pad_v: int = 10
) -> StyleBoxFlat:
	var key: String = "%s|%s|%d|%d|%d|%d" % [
		bg_color.to_html(true),
		border_color.to_html(true),
		border_width,
		corner_radius,
		pad_h,
		pad_v,
	]
	if _panel_style_cache.has(key):
		return _panel_style_cache[key] as StyleBoxFlat
	var box := StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border_color
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(corner_radius)
	box.set_content_margin_all(0)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.shadow_color = COLOR_SHADOW
	box.shadow_size = 5
	box.shadow_offset = Vector2(2.0, 3.0)
	_panel_style_cache[key] = box
	return box


## Creates a lined margin paper StyleBoxFlat for the right-hand "Формулы на полях" card.
static func make_margin_panel_style(pad_h: int = 12, pad_v: int = 10) -> StyleBoxFlat:
	return make_paper_panel_style(COLOR_PAPER_MARGIN, COLOR_INK_BORDER, 2, 8, pad_h, pad_v)


## Creates a hardcover textbook cover StyleBoxFlat with thick leather spine edge and soft elevation shadow.
static func make_book_cover_style(pad_h: int = 16, pad_v: int = 8) -> StyleBoxFlat:
	var key: String = "book_cover|%d|%d" % [pad_h, pad_v]
	if _panel_style_cache.has(key):
		return _panel_style_cache[key] as StyleBoxFlat
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.98, 0.953, 0.894, 0.95)
	box.border_color = Color("#4A2E1B")
	box.border_width_left = 8
	box.border_width_top = 3
	box.border_width_right = 3
	box.border_width_bottom = 3
	box.corner_radius_top_left = 6
	box.corner_radius_bottom_left = 6
	box.corner_radius_top_right = 14
	box.corner_radius_bottom_right = 14
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.shadow_color = Color(0.10, 0.07, 0.04, 0.42)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0.0, 8.0)
	_panel_style_cache[key] = box
	return box


## Creates a color-accented chapter card StyleBoxFlat with left category stripe and hover warmth.
static func make_chapter_card_style(
	accent_color: Color,
	hovered: bool = false,
	pad_h: int = 11,
	pad_v: int = 7
) -> StyleBoxFlat:
	var key: String = "card|%s|%s|%d|%d" % [accent_color.to_html(true), str(hovered), pad_h, pad_v]
	if _panel_style_cache.has(key):
		return _panel_style_cache[key] as StyleBoxFlat
	var box := StyleBoxFlat.new()
	box.bg_color = Color("#FFF6DF") if hovered else Color("#FFFBF2")
	box.border_color = accent_color
	box.border_width_left = 5
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 1
	box.corner_radius_top_left = 4
	box.corner_radius_bottom_left = 4
	box.corner_radius_top_right = 8
	box.corner_radius_bottom_right = 8
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	box.shadow_color = Color(0.14, 0.10, 0.08, 0.24 if hovered else 0.14)
	box.shadow_size = 7 if hovered else 4
	box.shadow_offset = Vector2(1.0, 3.0 if hovered else 2.0)
	_panel_style_cache[key] = box
	return box


## Creates a button StyleBoxFlat with ink border and padding.
static func make_button_style(
	bg_color: Color = COLOR_BRASS_BTN,
	border_color: Color = COLOR_INK_BORDER,
	corner_radius: int = 6,
	pad_h: int = 12,
	pad_v: int = 6
) -> StyleBoxFlat:
	var key: String = "%s|%s|%d|%d|%d" % [
		bg_color.to_html(true),
		border_color.to_html(true),
		corner_radius,
		pad_h,
		pad_v,
	]
	if _button_style_cache.has(key):
		return _button_style_cache[key] as StyleBoxFlat
	var box := StyleBoxFlat.new()
	box.bg_color = bg_color
	box.border_color = border_color
	box.set_border_width_all(2)
	box.set_corner_radius_all(corner_radius)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	_button_style_cache[key] = box
	return box


## Creates a red teacher-pen stamp StyleBoxFlat.
static func make_stamp_style() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.99, 0.94, 0.92, 0.85)
	box.border_color = COLOR_RED_RULE
	box.set_border_width_all(3)
	box.set_corner_radius_all(6)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


## Applies warm brass button styling and crisp ink text colors.
static func style_button(
	btn: Button,
	font_size: int = 14,
	bg_color: Color = COLOR_BRASS_BTN,
	text_color: Color = COLOR_INK_TEXT,
	pad_h: int = 12,
	pad_v: int = 6
) -> void:
	if btn == null:
		return
	var hover_col: Color = COLOR_BRASS_HOVER if bg_color == COLOR_BRASS_BTN else bg_color.lightened(0.1)
	var press_col: Color = COLOR_BRASS_PRESSED if bg_color == COLOR_BRASS_BTN else bg_color.darkened(0.12)
	btn.add_theme_stylebox_override("normal", make_button_style(bg_color, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_col, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", make_button_style(press_col, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_col, COLOR_RED_RULE, 6, pad_h, pad_v))
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_focus_color", text_color)
	btn.add_theme_font_size_override("font_size", scaled_font(font_size))


## Applies cream-paper button styling for secondary actions and textbook cards.
static func style_paper_button(
	btn: Button,
	font_size: int = 14,
	pad_h: int = 12,
	pad_v: int = 6
) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", make_button_style(COLOR_PAPER_CREAM, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("hover", make_button_style(COLOR_PAPER_HOVER, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("pressed", make_button_style(COLOR_PAPER_PRESSED, COLOR_INK_BORDER, 6, pad_h, pad_v))
	btn.add_theme_stylebox_override("focus", make_button_style(COLOR_PAPER_HOVER, COLOR_RED_RULE, 6, pad_h, pad_v))
	btn.add_theme_color_override("font_color", COLOR_INK_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_INK_TEXT)
	btn.add_theme_color_override("font_pressed_color", COLOR_INK_TEXT)
	btn.add_theme_color_override("font_focus_color", COLOR_INK_TEXT)
	btn.add_theme_font_size_override("font_size", scaled_font(font_size))


## Applies semi-transparent ergonomic touch button styling.
static func style_touch_button(btn: Button, font_size: int = 24) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", make_button_style(COLOR_TOUCH_BG, COLOR_INK_BORDER, 12, 14, 10))
	btn.add_theme_stylebox_override("hover", make_button_style(COLOR_TOUCH_HOVER, COLOR_INK_BORDER, 12, 14, 10))
	btn.add_theme_stylebox_override("pressed", make_button_style(COLOR_TOUCH_PRESSED, COLOR_INK_BORDER, 12, 14, 10))
	btn.add_theme_stylebox_override("focus", make_button_style(COLOR_TOUCH_HOVER, COLOR_RED_RULE, 12, 14, 10))
	btn.add_theme_color_override("font_color", COLOR_INK_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_INK_TEXT)
	btn.add_theme_color_override("font_pressed_color", COLOR_INK_TEXT)
	btn.add_theme_font_size_override("font_size", scaled_font(font_size))


## Applies parchment panel styling to a PanelContainer.
static func style_panel(panel: PanelContainer, is_margin: bool = false, pad_h: int = 12, pad_v: int = 10) -> void:
	if panel == null:
		return
	var style: StyleBoxFlat = make_margin_panel_style(pad_h, pad_v) if is_margin else make_paper_panel_style(COLOR_PAPER_CREAM, COLOR_INK_BORDER, 2, 8, pad_h, pad_v)
	panel.add_theme_stylebox_override("panel", style)


## Applies ink font color and readable size to a Label.
static func style_label(lbl: Label, font_size: int = 14, color: Color = COLOR_INK_TEXT) -> void:
	if lbl == null:
		return
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", scaled_font(font_size))


## Applies ink track and brass fill styling to an HSlider.
static func style_slider(slider: HSlider) -> void:
	if slider == null:
		return
	var track := StyleBoxFlat.new()
	track.bg_color = Color("cbb99a")
	track.border_color = COLOR_INK_BORDER
	track.set_border_width_all(1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 4
	track.content_margin_bottom = 4

	var fill := StyleBoxFlat.new()
	fill.bg_color = COLOR_BRASS_BTN
	fill.border_color = COLOR_INK_BORDER
	fill.set_border_width_all(1)
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4
	fill.content_margin_bottom = 4

	var fill_hl := fill.duplicate() as StyleBoxFlat
	fill_hl.bg_color = COLOR_BRASS_HOVER

	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hl)
	slider.custom_minimum_size.y = 26.0


## Formats elapsed seconds as MM:SS for HUD timers.
static func format_time_mm_ss(seconds: float) -> String:
	var clamped: float = maxf(0.0, seconds)
	var total_sec: int = int(floorf(clamped))
	var mins: int = int(total_sec / 60)
	var secs: int = total_sec % 60
	return "%02d:%02d" % [mins, secs]


## Formats elapsed seconds cleanly with tenths for results & best times.
static func format_time_short(seconds: float) -> String:
	var clamped: float = maxf(0.0, seconds)
	return "%.1f с" % clamped


## Builds a 3-character star string using font-safe ASCII symbols.
static func format_stars(stars: int) -> String:
	var count: int = clampi(stars, 0, 3)
	var out: String = ""
	for i: int in range(3):
		out += "*" if i < count else "."
	return out
