class_name MedievalTheme
extends RefCounted

## Central Editorial Gouache visual palette, font loader, texture resolver, and 9-slice StyleBox builder.

const FONT_BLACKLETTER_PATH: String = "res://assets/fonts/UnifrakturCook-Bold.ttf"
const FONT_DISPLAY_PATH: String = "res://assets/fonts/Almendra-Bold.ttf"
const FONT_BODY_SERIF_PATH: String = "res://assets/fonts/Almendra-Regular.ttf"
const FONT_UI_BOLD_PATH: String = "res://assets/fonts/AlegreyaSans-Bold.ttf"
const FONT_UI_MED_PATH: String = "res://assets/fonts/AlegreyaSans-Medium.ttf"

const COL_WOOD: Color = Color("#202731")
const COL_WOOD_DARK: Color = Color("#161B22")
const COL_INK: Color = Color("#1C222B")
const COL_INK_SOFT: Color = Color("#5A6472")
const COL_PARCHMENT: Color = Color("#F3EFE6")
const COL_PARCHMENT_LIGHT: Color = Color("#FAF7F0")
const COL_CRIMSON: Color = Color("#B83B3B")
const COL_GOLD: Color = Color("#D6B678")
const COL_MOSS: Color = Color("#5C7A52")
const COL_SLATE: Color = Color("#262F3B")
const COL_CYAN: Color = Color("#B83B3B")
const COL_POISON: Color = Color("#8C3A3A")

const HUMAN_AVATARS: Array[String] = ["bard", "knight", "merchant", "alchemist"]


static func get_font(path: String) -> Font:
	if ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
		return load(path) as Font
	return ThemeDB.fallback_font


static func get_tex(path: String) -> Texture2D:
	if ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func get_card_texture(role: int, revealed_face: bool) -> Texture2D:
	if not revealed_face or role < 0:
		return get_tex("res://assets/cards/png/card_back.png")
	match role:
		CoupTypes.Role.DUKE:
			return get_tex("res://assets/cards/composed/duke_card.png")
		CoupTypes.Role.ASSASSIN:
			return get_tex("res://assets/cards/composed/assassin_card.png")
		CoupTypes.Role.CAPTAIN:
			return get_tex("res://assets/cards/composed/captain_card.png")
		CoupTypes.Role.AMBASSADOR:
			return get_tex("res://assets/cards/composed/ambassador_card.png")
		CoupTypes.Role.CONTESSA:
			return get_tex("res://assets/cards/composed/contessa_card.png")
		_:
			return get_tex("res://assets/cards/png/card_back.png")


static func get_medal_texture(role: int) -> Texture2D:
	match role:
		CoupTypes.Role.DUKE:
			return get_tex("res://assets/cards/medals/medal_duke.png")
		CoupTypes.Role.ASSASSIN:
			return get_tex("res://assets/cards/medals/medal_assassin.png")
		CoupTypes.Role.CAPTAIN:
			return get_tex("res://assets/cards/medals/medal_captain.png")
		CoupTypes.Role.AMBASSADOR:
			return get_tex("res://assets/cards/medals/medal_ambassador.png")
		CoupTypes.Role.CONTESSA:
			return get_tex("res://assets/cards/medals/medal_contessa.png")
		_:
			return get_tex("res://assets/ui/icons/icon_help.png")


static func get_action_icon(action: int) -> Texture2D:
	match action:
		CoupTypes.ActionType.INCOME:
			return get_tex("res://assets/ui/icons/icon_income.png")
		CoupTypes.ActionType.FOREIGN_AID:
			return get_tex("res://assets/ui/icons/icon_foreign_aid.png")
		CoupTypes.ActionType.COUP:
			return get_tex("res://assets/ui/icons/icon_coup.png")
		CoupTypes.ActionType.TAX:
			return get_tex("res://assets/ui/icons/icon_tax.png")
		CoupTypes.ActionType.ASSASSINATE:
			return get_tex("res://assets/ui/icons/icon_assassinate.png")
		CoupTypes.ActionType.STEAL:
			return get_tex("res://assets/ui/icons/icon_steal.png")
		CoupTypes.ActionType.EXCHANGE:
			return get_tex("res://assets/ui/icons/icon_exchange.png")
		_:
			return get_tex("res://assets/ui/icons/icon_help.png")


static func get_ui_icon(key: String) -> Texture2D:
	return get_tex("res://assets/ui/icons/icon_%s.png" % key)


static func get_vfx_tex(key: String) -> Texture2D:
	return get_tex("res://assets/ui/vfx/vfx_%s.png" % key)


static func get_coin_texture(coins: int) -> Texture2D:
	if coins >= 10:
		return get_tex("res://assets/ui/coins/coin_stack_10.png")
	if coins >= 5:
		return get_tex("res://assets/ui/coins/coin_stack_5.png")
	return get_tex("res://assets/ui/coins/coin_1.png")


static func get_avatar_texture(avatar_key: String, is_bot: bool, personality: int) -> Texture2D:
	if is_bot:
		match personality:
			CoupTypes.BotPersonality.ANALYTICAL:
				return get_tex("res://assets/avatars/avatar_bot_analytical.png")
			CoupTypes.BotPersonality.AGGRESSIVE:
				return get_tex("res://assets/avatars/avatar_bot_aggressive.png")
			CoupTypes.BotPersonality.DECEPTIVE:
				return get_tex("res://assets/avatars/avatar_bot_deceptive.png")
			_:
				return get_tex("res://assets/avatars/avatar_bot_cautious.png")
	var safe_key: String = avatar_key if avatar_key in HUMAN_AVATARS else "bard"
	return get_tex("res://assets/avatars/avatar_%s.png" % safe_key)


static func get_avatar_frame(state: String) -> Texture2D:
	match state:
		"active", "target", "eliminated", "normal":
			return get_tex("res://assets/avatars/avatar_frame_%s.png" % state)
		_:
			return get_tex("res://assets/avatars/avatar_frame_normal.png")


static func make_panel_box(kind: String, pad_h: float = 20.0, pad_v: float = 16.0) -> StyleBox:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(10)
	box.set_border_width_all(1)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	box.shadow_size = 8
	box.shadow_offset = Vector2(0.0, 3.0)
	match kind:
		"parchment":
			box.bg_color = COL_PARCHMENT
			box.border_color = Color("#D5CCBA")
		"seat":
			box.bg_color = Color(0.118, 0.145, 0.184, 0.94)
			box.border_color = Color("#344050")
			box.shadow_size = 6
		"banner":
			box.bg_color = Color(0.110, 0.137, 0.173, 0.94)
			box.border_color = Color("#3A4759")
			box.set_corner_radius_all(8)
			box.shadow_size = 6
		_:
			box.bg_color = COL_WOOD
			box.border_color = Color("#344050")
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func make_button_box(variant: String, tint: Color = Color.WHITE, extra_top: float = 0.0) -> StyleBox:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(8)
	box.set_border_width_all(1)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.20)
	box.shadow_size = 3
	box.shadow_offset = Vector2(0.0, 2.0)

	var base_bg: Color = Color("#28313E")
	var base_border: Color = Color("#3C4A5E")
	match variant:
		"disabled":
			base_bg = Color("#1A2029")
			base_border = Color("#2C3542")
		"crimson":
			base_bg = COL_CRIMSON
			base_border = Color("#D15454")
		"parchment":
			base_bg = Color("#EDE6D8")
			base_border = Color("#CBC0AA")
		_:
			base_bg = Color("#28313E")
			base_border = Color("#3C4A5E")

	box.bg_color = Color(
		clampf(base_bg.r * tint.r, 0.0, 1.0),
		clampf(base_bg.g * tint.g, 0.0, 1.0),
		clampf(base_bg.b * tint.b, 0.0, 1.0),
		base_bg.a * tint.a
	)
	box.border_color = Color(base_border.r, base_border.g, base_border.b, base_bg.a * tint.a)
	box.content_margin_left = 12.0
	box.content_margin_right = 12.0
	box.content_margin_top = 8.0 + extra_top
	box.content_margin_bottom = 9.0
	return box


static func style_progress_bar(bar: ProgressBar, accent: Color = COL_CRIMSON) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#28313D")
	bg.border_color = Color("#3A4759")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func style_button(btn: Button, variant: String, font_size: int = 17, use_blackletter: bool = false, tint_icon: bool = true, max_icon_px: int = 20) -> void:
	btn.add_theme_stylebox_override("normal", make_button_box(variant, Color.WHITE, 0.0))
	btn.add_theme_stylebox_override("hover", make_button_box(variant, Color(1.12, 1.12, 1.12, 1.0), 0.0))
	btn.add_theme_stylebox_override("pressed", make_button_box(variant, Color(0.86, 0.86, 0.86, 1.0), 1.0))
	btn.add_theme_stylebox_override("disabled", make_button_box("disabled", Color.WHITE, 0.0))
	btn.add_theme_stylebox_override("focus", make_button_box(variant, Color(1.06, 1.06, 1.06, 1.0), 0.0))

	var font_path: String = FONT_DISPLAY_PATH if use_blackletter else FONT_UI_BOLD_PATH
	btn.add_theme_font_override("font", get_font(font_path))
	btn.add_theme_font_size_override("font_size", font_size)

	var text_col: Color = COL_INK if variant == "parchment" else COL_PARCHMENT_LIGHT
	var disabled_col: Color = Color("#747E8C")
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", disabled_col)
	var icon_col: Color = text_col if tint_icon else Color.WHITE
	var icon_dis: Color = disabled_col if tint_icon else Color(1.0, 1.0, 1.0, 0.45)
	btn.add_theme_color_override("icon_normal_color", icon_col)
	btn.add_theme_color_override("icon_hover_color", icon_col)
	btn.add_theme_color_override("icon_pressed_color", icon_col)
	btn.add_theme_color_override("icon_focus_color", icon_col)
	btn.add_theme_color_override("icon_disabled_color", icon_dis)
	btn.add_theme_constant_override("icon_max_width", max_icon_px)
	btn.add_theme_constant_override("h_separation", 6)
	btn.add_theme_constant_override("outline_size", 0)


static func style_label(lbl: Label, font_size: int = 16, color: Color = COL_PARCHMENT, font_path: String = FONT_UI_BOLD_PATH, outline: int = 0) -> void:
	lbl.add_theme_font_override("font", get_font(font_path))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.11, 0.85))
		lbl.add_theme_constant_override("outline_size", outline)
	else:
		lbl.add_theme_constant_override("outline_size", 0)


static func build_global_theme() -> Theme:
	var theme: Theme = Theme.new()
	var default_font: Font = get_font(FONT_UI_BOLD_PATH)
	theme.default_font = default_font
	theme.default_font_size = 16

	theme.set_color("font_color", "Label", COL_PARCHMENT)
	theme.set_color("default_color", "RichTextLabel", COL_PARCHMENT)
	theme.set_stylebox("panel", "PanelContainer", make_panel_box("wood"))

	var le_normal: StyleBoxFlat = make_panel_box("parchment", 12.0, 8.0) as StyleBoxFlat
	le_normal.set_corner_radius_all(8)
	var le_focus: StyleBoxFlat = le_normal.duplicate() as StyleBoxFlat
	le_focus.border_color = COL_CRIMSON
	le_focus.set_border_width_all(2)
	theme.set_stylebox("normal", "LineEdit", le_normal)
	theme.set_stylebox("focus", "LineEdit", le_focus)
	theme.set_color("font_color", "LineEdit", COL_INK)
	theme.set_color("font_placeholder_color", "LineEdit", COL_INK_SOFT)
	theme.set_color("caret_color", "LineEdit", COL_INK)
	theme.set_font("font", "LineEdit", get_font(FONT_UI_BOLD_PATH))
	theme.set_font_size("font_size", "LineEdit", 16)

	theme.set_stylebox("normal", "Button", make_button_box("slate"))
	theme.set_stylebox("hover", "Button", make_button_box("slate", Color(1.12, 1.12, 1.12, 1.0)))
	theme.set_stylebox("pressed", "Button", make_button_box("slate", Color(0.86, 0.86, 0.86, 1.0), 1.0))
	theme.set_stylebox("disabled", "Button", make_button_box("slate", Color(0.75, 0.75, 0.75, 0.48)))
	theme.set_color("font_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_color("font_hover_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_color("font_pressed_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_font("font", "Button", default_font)
	theme.set_font_size("font_size", "Button", 16)
	return theme
