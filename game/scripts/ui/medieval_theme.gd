class_name MedievalTheme
extends RefCounted

## Eye-Comfortable Editorial Cut-Paper & Matte Gouache palette (60-30-10 Card-Anchored), typography, clean anti-aliased StyleBoxes, and button juice.

const FONT_BLACKLETTER_PATH: String = "res://assets/fonts/UnifrakturCook-Bold.ttf"
const FONT_DISPLAY_PATH: String = "res://assets/fonts/Almendra-Bold.ttf"
const FONT_BODY_SERIF_PATH: String = "res://assets/fonts/Almendra-Regular.ttf"
const FONT_UI_BOLD_PATH: String = "res://assets/fonts/AlegreyaSans-Bold.ttf"
const FONT_UI_MED_PATH: String = "res://assets/fonts/AlegreyaSans-Medium.ttf"

# 60% Dominant Quiet Matte Charcoal Canvas (rests eyes, frames ivory cards cleanly)
const COL_WOOD_DARK: Color = Color("#11161E")
const COL_WOOD: Color = Color("#1A222E")
const COL_SLATE: Color = Color("#222C3B")

# 30% Elevated Panels, Modals & Crisp Ink / Paper Text
const COL_INK: Color = Color("#151921")
const COL_INK_SOFT: Color = Color("#8C99AC")
const COL_MUTED_LIGHT: Color = Color("#9BA8BA")
const COL_PARCHMENT: Color = Color("#ECE6D9")
const COL_PARCHMENT_LIGHT: Color = Color("#F7F3EA")

# 10% Desaturated Editorial Card Accents (WCAG AA + OKLCH/CVD verified)
const COL_MINT: Color = Color("#62BFA9")
const COL_MINT_BRIGHT: Color = Color("#7BD2BD")
const COL_GOLD: Color = Color("#CFA048")
const COL_CRIMSON: Color = Color("#BA3B4B")
const COL_DANGER_TEXT: Color = Color("#F07C88")
const COL_VERMILION: Color = Color("#D95B38")
const COL_CYAN: Color = Color("#1F678A")
const COL_MOSS: Color = Color("#2F6C4E")
const COL_POISON: Color = Color("#B8406B")

const BACKDROP_SHADER_CODE: String = """shader_type canvas_item;
uniform vec4 center_col : source_color = vec4(0.098, 0.125, 0.169, 1.0);
uniform vec4 edge_col : source_color = vec4(0.055, 0.071, 0.102, 1.0);
void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.18, 1.0);
	float dist = clamp(length(d) * 1.42, 0.0, 1.0);
	float smooth_t = smoothstep(0.0, 1.0, dist);
	COLOR = mix(center_col, edge_col, smooth_t);
}
"""

const HUMAN_AVATARS: Array[String] = ["bard", "knight", "merchant", "alchemist"]


static func get_font(path: String) -> Font:
	if ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
		return load(path) as Font
	return ThemeDB.fallback_font


static func get_tex(path: String) -> Texture2D:
	if ResourceLoader.has_cached(path) or ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func get_role_color(role: int) -> Color:
	match role:
		CoupTypes.Role.DUKE:
			return Color("#F5CA5D")
		CoupTypes.Role.CAPTAIN:
			return Color("#55BCE8")
		CoupTypes.Role.ASSASSIN:
			return Color("#EC5C6A")
		CoupTypes.Role.AMBASSADOR:
			return Color("#62C98A")
		CoupTypes.Role.CONTESSA:
			return Color("#C08CF5")
		_:
			return COL_GOLD


static func get_action_accent_color(action: int) -> Color:
	match action:
		CoupTypes.ActionType.TAX:
			return get_role_color(CoupTypes.Role.DUKE)
		CoupTypes.ActionType.ASSASSINATE:
			return get_role_color(CoupTypes.Role.ASSASSIN)
		CoupTypes.ActionType.STEAL:
			return get_role_color(CoupTypes.Role.CAPTAIN)
		CoupTypes.ActionType.EXCHANGE:
			return get_role_color(CoupTypes.Role.AMBASSADOR)
		CoupTypes.ActionType.COUP:
			return COL_CRIMSON
		CoupTypes.ActionType.FOREIGN_AID:
			return COL_MINT
		_:
			return COL_INK_SOFT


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


static func apply_clean_backdrop(target: ColorRect, subtle_warmth: bool = false) -> void:
	if target == null:
		return
	var sh: Shader = Shader.new()
	sh.code = BACKDROP_SHADER_CODE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	if subtle_warmth:
		mat.set_shader_parameter("center_col", Color("#1A2230"))
		mat.set_shader_parameter("edge_col", Color("#0E131B"))
	else:
		mat.set_shader_parameter("center_col", Color("#171F2B"))
		mat.set_shader_parameter("edge_col", Color("#0D1118"))
	target.material = mat
	target.color = Color.WHITE


static func add_court_frame_overlay(parent: Control, pad: float = 16.0, after_idx: int = 1) -> void:
	if parent == null:
		return
	var frame: Control = Control.new()
	frame.name = "CourtHairlineFrame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func() -> void:
		var sz: Vector2 = frame.size
		if sz.x < 120.0 or sz.y < 120.0:
			return
		var outer: Rect2 = Rect2(Vector2(pad, pad), sz - Vector2(pad * 2.0, pad * 2.0))
		var inner: Rect2 = outer.grow(-6.0)
		frame.draw_rect(outer, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.22), false, 1.2)
		frame.draw_rect(inner, Color(COL_MINT.r, COL_MINT.g, COL_MINT.b, 0.12), false, 1.0)
	)
	parent.add_child(frame)
	parent.move_child(frame, clampi(after_idx, 0, parent.get_child_count() - 1))


static func style_avatar_ring(frame_node: CanvasItem, avatar_box: Control, state: String) -> void:
	if frame_node != null:
		frame_node.visible = false
	if avatar_box == null:
		return
	var ring_col: Color = Color("#3A485E")
	match state:
		"active":
			ring_col = COL_MINT
		"target":
			ring_col = COL_CRIMSON
		"eliminated":
			ring_col = Color("#464E5A")
	var bg_panel: Panel = avatar_box.get_node_or_null("CleanAvatarRing") as Panel
	if bg_panel == null:
		bg_panel = Panel.new()
		bg_panel.name = "CleanAvatarRing"
		bg_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_box.add_child(bg_panel)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = ring_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(999)
	bg_panel.add_theme_stylebox_override("panel", sb)


static func make_panel_box(kind: String, pad_h: float = 20.0, pad_v: float = 16.0) -> StyleBox:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.set_corner_radius_all(14)
	box.set_border_width_all(2)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
	box.shadow_size = 10
	box.shadow_offset = Vector2(0.0, 4.0)

	match kind:
		"parchment":
			box.bg_color = Color("#EDE7DA")
			box.border_color = Color("#B8AE9A")
			box.shadow_size = 6
		"modal_dark":
			box.bg_color = Color(0.102, 0.133, 0.180, 0.98)
			box.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65)
			box.set_corner_radius_all(16)
			box.shadow_size = 16
			box.shadow_offset = Vector2(0.0, 6.0)
		"seat":
			box.bg_color = Color(0.106, 0.137, 0.184, 0.95)
			box.border_color = Color("#2E3B4E")
			box.set_corner_radius_all(12)
			box.shadow_size = 6
			box.shadow_offset = Vector2(0.0, 3.0)
		"seat_active":
			box.bg_color = Color(0.125, 0.172, 0.220, 0.98)
			box.border_color = COL_MINT
			box.set_corner_radius_all(12)
			box.shadow_color = Color(COL_MINT.r, COL_MINT.g, COL_MINT.b, 0.20)
			box.shadow_size = 8
		"seat_target":
			box.bg_color = Color(0.180, 0.120, 0.145, 0.98)
			box.border_color = COL_CRIMSON
			box.set_corner_radius_all(12)
			box.shadow_color = Color(COL_CRIMSON.r, COL_CRIMSON.g, COL_CRIMSON.b, 0.24)
			box.shadow_size = 8
		"banner":
			box.bg_color = Color(0.106, 0.141, 0.192, 0.96)
			box.border_color = Color(COL_MINT.r, COL_MINT.g, COL_MINT.b, 0.62)
			box.set_corner_radius_all(18)
			box.shadow_size = 6
			box.shadow_offset = Vector2(0.0, 2.0)
		_:
			box.bg_color = Color(0.102, 0.133, 0.180, 0.96)
			box.border_color = Color("#2F3C4F")
			box.shadow_size = 8

	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func make_pill_box(bg: Color, border: Color, border_w: int = 2, radius: int = 12, pad_h: float = 14.0, pad_v: float = 8.0) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(radius)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	box.shadow_size = 5
	box.shadow_offset = Vector2(0.0, 3.0)
	box.content_margin_left = pad_h
	box.content_margin_right = pad_h
	box.content_margin_top = pad_v
	box.content_margin_bottom = pad_v
	return box


static func _adjust_color(col: Color, mult: float) -> Color:
	return Color(
		clampf(col.r * mult, 0.0, 1.0),
		clampf(col.g * mult, 0.0, 1.0),
		clampf(col.b * mult, 0.0, 1.0),
		col.a
	)


static func make_button_box(variant: String, tint: Color = Color.WHITE, extra_top: float = 0.0) -> StyleBox:
	var bg: Color = Color("#242E3D")
	var border: Color = Color("#39485E")
	var border_bottom: int = 4
	match variant:
		"disabled":
			bg = Color("#161C26")
			border = Color("#252F3F")
			border_bottom = 2
		"amber", "gold":
			bg = COL_GOLD
			border = Color("#9B7228")
		"mint":
			bg = COL_MINT
			border = Color("#3B8D7A")
		"crimson":
			bg = COL_CRIMSON
			border = Color("#842431")
		"moss":
			bg = COL_MOSS
			border = Color("#1F4B35")
		"cyan":
			bg = COL_CYAN
			border = Color("#14465F")
		"parchment":
			bg = COL_PARCHMENT
			border = Color("#B5AA96")
		"role_duke":
			bg = Color("#242B39")
			border = get_role_color(CoupTypes.Role.DUKE)
		"role_assassin":
			bg = Color("#28212B")
			border = get_role_color(CoupTypes.Role.ASSASSIN)
		"role_captain":
			bg = Color("#1F2B38")
			border = get_role_color(CoupTypes.Role.CAPTAIN)
		"role_ambassador":
			bg = Color("#1E2C28")
			border = get_role_color(CoupTypes.Role.AMBASSADOR)
		"role_contessa":
			bg = Color("#241E2E")
			border = get_role_color(CoupTypes.Role.CONTESSA)
		_:
			bg = Color("#242E3D")
			border = Color("#39485E")

	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(
		clampf(bg.r * tint.r, 0.0, 1.0),
		clampf(bg.g * tint.g, 0.0, 1.0),
		clampf(bg.b * tint.b, 0.0, 1.0),
		bg.a * tint.a
	)
	box.border_color = _adjust_color(border, 1.0 if tint.r >= 1.0 else 0.85)
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = border_bottom if extra_top <= 0.5 else 2
	box.set_corner_radius_all(12)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.24)
	box.shadow_size = 4
	box.shadow_offset = Vector2(0.0, 2.0 if extra_top <= 0.5 else 1.0)
	box.content_margin_left = 14.0
	box.content_margin_right = 14.0
	box.content_margin_top = 8.0 + extra_top
	box.content_margin_bottom = 9.0
	return box


static func style_progress_bar(bar: ProgressBar, accent: Color = COL_MINT) -> void:
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color("#10151D")
	bg.border_color = Color("#2A3648")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)

	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = accent
	fill.set_corner_radius_all(5)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func _variant_uses_dark_ink(variant: String) -> bool:
	return variant == "parchment" or variant == "mint" or variant == "amber" or variant == "gold"


static func style_button(btn: Button, variant: String, font_size: int = 17, use_display: bool = false, tint_icon: bool = true, max_icon_px: int = 20) -> void:
	btn.add_theme_stylebox_override("normal", make_button_box(variant, Color.WHITE, 0.0))
	btn.add_theme_stylebox_override("hover", make_button_box(variant, Color(1.08, 1.08, 1.08, 1.0), 0.0))
	btn.add_theme_stylebox_override("pressed", make_button_box(variant, Color(0.88, 0.88, 0.88, 1.0), 2.0))
	btn.add_theme_stylebox_override("disabled", make_button_box("disabled", Color.WHITE, 0.0))
	var focus_ring: StyleBoxFlat = StyleBoxFlat.new()
	focus_ring.draw_center = false
	focus_ring.border_color = COL_GOLD
	focus_ring.set_border_width_all(2)
	focus_ring.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("focus", focus_ring)

	var font_path: String = FONT_DISPLAY_PATH if use_display else FONT_UI_BOLD_PATH
	btn.add_theme_font_override("font", get_font(font_path))
	btn.add_theme_font_size_override("font_size", font_size)

	var dark_ink: bool = _variant_uses_dark_ink(variant)
	var text_col: Color = COL_INK if dark_ink else COL_PARCHMENT_LIGHT
	var disabled_col: Color = Color("#636E7E")
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", disabled_col)
	var icon_col: Color = text_col if tint_icon else Color.WHITE
	var icon_dis: Color = disabled_col if tint_icon else Color(1.0, 1.0, 1.0, 0.42)
	btn.add_theme_color_override("icon_normal_color", icon_col)
	btn.add_theme_color_override("icon_hover_color", icon_col)
	btn.add_theme_color_override("icon_pressed_color", icon_col)
	btn.add_theme_color_override("icon_focus_color", icon_col)
	btn.add_theme_color_override("icon_disabled_color", icon_dis)
	btn.add_theme_constant_override("icon_max_width", max_icon_px)
	btn.add_theme_constant_override("h_separation", 7)
	btn.add_theme_constant_override("outline_size", 0)

	bind_press_juice(btn)


static func bind_press_juice(btn: BaseButton) -> void:
	if btn == null or btn.has_meta("_press_juice_bound"):
		return
	btn.set_meta("_press_juice_bound", true)
	btn.pivot_offset = btn.size * 0.5
	btn.resized.connect(func() -> void:
		if is_instance_valid(btn):
			btn.pivot_offset = btn.size * 0.5
	)
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		_tween_btn_scale(btn, Vector2(0.95, 0.94), 0.06, Tween.TRANS_QUAD)
	)
	btn.button_up.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled:
			return
		var target: Vector2 = Vector2(1.025, 1.025) if (btn.is_hovered() and not DisplayServer.is_touchscreen_available()) else Vector2.ONE
		_tween_btn_scale(btn, target, 0.15, Tween.TRANS_BACK)
	)
	btn.mouse_entered.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled or DisplayServer.is_touchscreen_available():
			return
		btn.pivot_offset = btn.size * 0.5
		_tween_btn_scale(btn, Vector2(1.025, 1.025), 0.10, Tween.TRANS_QUAD)
	)
	btn.mouse_exited.connect(func() -> void:
		if not is_instance_valid(btn):
			return
		_tween_btn_scale(btn, Vector2.ONE, 0.12, Tween.TRANS_QUAD)
	)


static func _tween_btn_scale(btn: BaseButton, target: Vector2, dur: float, trans: int) -> void:
	if btn.has_meta("_juice_tw"):
		var old_tw: Variant = btn.get_meta("_juice_tw")
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
	var tw: Tween = btn.create_tween()
	tw.tween_property(btn, "scale", target, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
	btn.set_meta("_juice_tw", tw)


static func style_label(lbl: Label, font_size: int = 16, color: Color = COL_PARCHMENT, font_path: String = FONT_UI_BOLD_PATH, outline: int = 0, shadow: bool = false) -> void:
	lbl.add_theme_font_override("font", get_font(font_path))
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.09, 0.85))
		lbl.add_theme_constant_override("outline_size", outline)
	else:
		lbl.add_theme_constant_override("outline_size", 0)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.03, 0.05, 0.65))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)


static func build_global_theme() -> Theme:
	var theme: Theme = Theme.new()
	var default_font: Font = get_font(FONT_UI_BOLD_PATH)
	theme.default_font = default_font
	theme.default_font_size = 16

	theme.set_color("font_color", "Label", COL_PARCHMENT)
	theme.set_color("default_color", "RichTextLabel", COL_PARCHMENT)
	theme.set_stylebox("panel", "PanelContainer", make_panel_box("wood"))

	var le_normal: StyleBoxFlat = make_pill_box(Color("#121821"), Color("#3B4A60"), 2, 10, 14.0, 9.0)
	var le_focus: StyleBoxFlat = make_pill_box(Color("#161E29"), COL_MINT, 2, 10, 14.0, 9.0)
	theme.set_stylebox("normal", "LineEdit", le_normal)
	theme.set_stylebox("focus", "LineEdit", le_focus)
	theme.set_color("font_color", "LineEdit", COL_PARCHMENT_LIGHT)
	theme.set_color("font_placeholder_color", "LineEdit", COL_MUTED_LIGHT)
	theme.set_color("caret_color", "LineEdit", COL_MINT_BRIGHT)
	theme.set_font("font", "LineEdit", get_font(FONT_UI_BOLD_PATH))
	theme.set_font_size("font_size", "LineEdit", 16)

	theme.set_stylebox("normal", "Button", make_button_box("slate"))
	theme.set_stylebox("hover", "Button", make_button_box("slate", Color(1.08, 1.08, 1.08, 1.0)))
	theme.set_stylebox("pressed", "Button", make_button_box("slate", Color(0.88, 0.88, 0.88, 1.0), 2.0))
	theme.set_stylebox("disabled", "Button", make_button_box("disabled"))
	theme.set_color("font_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_color("font_hover_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_color("font_pressed_color", "Button", COL_PARCHMENT_LIGHT)
	theme.set_font("font", "Button", default_font)
	theme.set_font_size("font_size", "Button", 16)

	var sl_bg: StyleBoxFlat = StyleBoxFlat.new()
	sl_bg.bg_color = Color("#121821")
	sl_bg.border_color = Color("#344256")
	sl_bg.set_border_width_all(1)
	sl_bg.set_corner_radius_all(5)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4

	var sl_fill: StyleBoxFlat = StyleBoxFlat.new()
	sl_fill.bg_color = COL_MINT
	sl_fill.set_corner_radius_all(5)
	sl_fill.content_margin_top = 4
	sl_fill.content_margin_bottom = 4

	var sl_fill_hi: StyleBoxFlat = StyleBoxFlat.new()
	sl_fill_hi.bg_color = COL_MINT_BRIGHT
	sl_fill_hi.set_corner_radius_all(5)
	sl_fill_hi.content_margin_top = 4
	sl_fill_hi.content_margin_bottom = 4

	theme.set_stylebox("slider", "HSlider", sl_bg)
	theme.set_stylebox("grabber_area", "HSlider", sl_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", sl_fill_hi)
	return theme
