class_name MainMenuScreen
extends Control

## Center-focused Clean Matte Main Menu (Play + Settings) with interactive hero card fan and two-step Play modal.

signal solo_start_requested(player_name: String, avatar_key: String, total_players: int, bot_mode: String)
signal lan_lobby_requested(player_name: String, avatar_key: String)
signal settings_requested()

const HERO_ROLES: Array[int] = [
	CoupTypes.Role.CONTESSA,
	CoupTypes.Role.CAPTAIN,
	CoupTypes.Role.DUKE,
	CoupTypes.Role.ASSASSIN,
	CoupTypes.Role.AMBASSADOR,
]

@onready var _tint_overlay: ColorRect = $TintOverlay
@onready var _wordmark: TextureRect = $SafeMargin/HudCanvas/CenterStack/Wordmark
@onready var _subtitle_lbl: Label = $SafeMargin/HudCanvas/CenterStack/SubtitleLabel
@onready var _card_hero_stage: Control = $SafeMargin/HudCanvas/CenterStack/CardHeroStage
@onready var _lore_banner: PanelContainer = $SafeMargin/HudCanvas/CenterStack/RoleLoreBanner
@onready var _lore_lbl: Label = $SafeMargin/HudCanvas/CenterStack/RoleLoreBanner/RoleLoreLabel
@onready var _play_btn: Button = $SafeMargin/HudCanvas/CenterStack/ActionRow/PlayButton
@onready var _settings_btn: Button = $SafeMargin/HudCanvas/CenterStack/ActionRow/SettingsButton

@onready var _play_overlay: Control = $PlayOverlay
@onready var _play_scrim: ColorRect = $PlayOverlay/PlayScrim
@onready var _play_modal_panel: PanelContainer = $PlayOverlay/PlayCenter/PlayModalPanel
@onready var _play_modal_title: Label = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/PlayModalTitle
@onready var _mode_step: VBoxContainer = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/ModeStep
@onready var _solo_mode_btn: Button = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/ModeStep/ModeRow/SoloModeButton
@onready var _lan_mode_btn: Button = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/ModeStep/ModeRow/LanModeButton
@onready var _mode_close_btn: Button = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/ModeStep/ModeCloseButton

@onready var _solo_step: VBoxContainer = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep
@onready var _header_players_lbl: Label = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/HeaderCourtSize
@onready var _count_row: HBoxContainer = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/CountRow
@onready var _header_bot_lbl: Label = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/HeaderBotStyle
@onready var _bot_row: HBoxContainer = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/BotStyleRow
@onready var _solo_back_btn: Button = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/SoloFooterRow/SoloBackButton
@onready var _start_solo_btn: Button = $PlayOverlay/PlayCenter/PlayModalPanel/PlayModalVBox/SoloStep/SoloFooterRow/StartSoloButton

var _audio_ctrl: AudioController
var _selected_count: int = 4
var _selected_bot_mode: String = "mixed"

var _count_btns: Dictionary = {}
var _bot_btns: Dictionary = {}
var _hero_cards: Array[Control] = []
var _hero_base_ys: Array[float] = []
var _active_hero_slot: int = 2
var _bob_time: float = 0.0
var _styled_count: int = -1
var _styled_bot_mode: String = ""
var _fan_tween: Tween
var _modal_tween: Tween


func _ready() -> void:
	CoupLocale.ensure_loaded()
	if theme == null:
		theme = MedievalTheme.build_global_theme()
	UiLayoutHelper.attach_safe_area($SafeMargin as MarginContainer, 36, 24, 36, 26)

	$BgRect.visible = false
	$CloudsLayer.visible = false
	MedievalTheme.apply_clean_backdrop(_tint_overlay, false)
	MedievalTheme.add_court_frame_overlay(self, 16.0, _tint_overlay.get_index() + 1)

	_wordmark.texture = MedievalTheme.get_tex("res://assets/branding/wordmark.png")
	MedievalTheme.style_label(_subtitle_lbl, 15, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH, 0, true)

	_lore_banner.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("banner", 24.0, 10.0))
	MedievalTheme.style_label(_lore_lbl, 14, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)

	_play_modal_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("modal_dark", 28.0, 24.0))
	MedievalTheme.style_label(_play_modal_title, 27, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	for lbl_node: Node in _solo_step.find_children("*Header*", "Label", true, false):
		var lbl: Label = lbl_node as Label
		MedievalTheme.style_label(lbl, 17, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)

	_build_hero_card_fan()
	_build_count_buttons()
	_build_bot_style_buttons()

	MedievalTheme.style_button(_play_btn, "amber", 23, true, true, 22)
	MedievalTheme.style_button(_settings_btn, "slate", 17, false, true, 18)
	_settings_btn.icon = MedievalTheme.get_ui_icon("settings")
	_settings_btn.expand_icon = true

	MedievalTheme.style_button(_solo_mode_btn, "amber", 18, false, true, 24)
	_solo_mode_btn.icon = MedievalTheme.get_ui_icon("coup")
	_solo_mode_btn.expand_icon = true

	MedievalTheme.style_button(_lan_mode_btn, "mint", 18, false, true, 24)
	_lan_mode_btn.icon = MedievalTheme.get_ui_icon("lan")
	_lan_mode_btn.expand_icon = true

	MedievalTheme.style_button(_mode_close_btn, "slate", 15)
	MedievalTheme.style_button(_solo_back_btn, "slate", 16)
	MedievalTheme.style_button(_start_solo_btn, "amber", 21, true)

	_play_btn.pressed.connect(open_play_overlay)
	_settings_btn.pressed.connect(func() -> void:
		_play_sfx("click")
		settings_requested.emit()
	)
	_solo_mode_btn.pressed.connect(_on_solo_mode_selected)
	_lan_mode_btn.pressed.connect(_on_lan_pressed)
	_mode_close_btn.pressed.connect(_on_close_play_overlay)
	_solo_back_btn.pressed.connect(_on_solo_back_to_modes)
	_start_solo_btn.pressed.connect(_on_solo_pressed)
	_play_scrim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_on_close_play_overlay()
	)

	CoupLocale.register_listener(_apply_locale_texts)
	_apply_locale_texts()
	_refresh_selection_visuals()
	_layout_hero_fan(false)
	_play_btn.grab_focus()


func _exit_tree() -> void:
	CoupLocale.unregister_listener(_apply_locale_texts)


func _process(delta: float) -> void:
	if not visible:
		return
	var dt: float = minf(delta, 0.05)
	_bob_time += dt * 1.6
	if _wordmark.pivot_offset != _wordmark.size * 0.5:
		_wordmark.pivot_offset = _wordmark.size * 0.5
	var s: float = 1.0 + 0.010 * sin(_bob_time)
	_wordmark.scale = Vector2(s, s)

	if (_fan_tween == null or not _fan_tween.is_valid()) and _hero_cards.size() == _hero_base_ys.size():
		for i: int in range(_hero_cards.size()):
			var hc: Control = _hero_cards[i]
			if is_instance_valid(hc):
				hc.position.y = _hero_base_ys[i] + sin(_bob_time + float(i) * 0.85) * 3.5


func bind_audio(audio_ctrl: AudioController) -> void:
	_audio_ctrl = audio_ctrl


func handle_back_action() -> bool:
	if _play_overlay.visible:
		if _solo_step.visible:
			_on_solo_back_to_modes()
		else:
			_on_close_play_overlay()
		return true
	return false


func open_play_overlay() -> void:
	_play_sfx("scroll_open")
	_mode_step.visible = true
	_solo_step.visible = false
	_play_modal_title.text = CoupLocale.t("choose_mode")
	_play_modal_panel.custom_minimum_size = Vector2(540.0, 290.0)
	_play_overlay.visible = true
	_animate_modal_card(_play_modal_panel, _play_scrim)
	_solo_mode_btn.grab_focus()


func _on_solo_mode_selected() -> void:
	_play_sfx("toggle")
	_mode_step.visible = false
	_solo_step.visible = true
	_play_modal_title.text = CoupLocale.t("solo_setup")
	_play_modal_panel.custom_minimum_size = Vector2(540.0, 340.0)
	_animate_step_content(_solo_step)
	_start_solo_btn.grab_focus()


func _on_solo_back_to_modes() -> void:
	_play_sfx("back")
	_solo_step.visible = false
	_mode_step.visible = true
	_play_modal_title.text = CoupLocale.t("choose_mode")
	_play_modal_panel.custom_minimum_size = Vector2(540.0, 290.0)
	_animate_step_content(_mode_step)
	_solo_mode_btn.grab_focus()


func _on_close_play_overlay() -> void:
	if not _play_overlay.visible:
		return
	_play_sfx("modal_close")
	_play_overlay.visible = false
	_play_btn.grab_focus()


func _animate_modal_card(panel: Control, scrim: ColorRect) -> void:
	if _modal_tween != null and _modal_tween.is_valid():
		_modal_tween.kill()
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.88, 0.88)
	panel.modulate.a = 0.0
	scrim.modulate.a = 0.0
	_modal_tween = create_tween().set_parallel(true)
	_modal_tween.tween_property(scrim, "modulate:a", 1.0, 0.14)
	_modal_tween.tween_property(panel, "scale", Vector2.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_modal_tween.tween_property(panel, "modulate:a", 1.0, 0.15)


func _animate_step_content(step_ctrl: Control) -> void:
	step_ctrl.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(step_ctrl, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _build_hero_card_fan() -> void:
	_hero_cards.clear()
	_hero_base_ys.clear()
	_card_hero_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_hero_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not _card_hero_stage.gui_input.is_connected(_on_hero_stage_gui_input):
		_card_hero_stage.gui_input.connect(_on_hero_stage_gui_input)
	for idx: int in range(HERO_ROLES.size()):
		var role_id: int = HERO_ROLES[idx]
		var card_holder: Control = Control.new()
		card_holder.size = Vector2(130.0, 184.0)
		card_holder.pivot_offset = Vector2(65.0, 92.0)
		card_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.texture = MedievalTheme.get_card_texture(role_id, true)
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_holder.add_child(tex_rect)

		_card_hero_stage.add_child(card_holder)
		_hero_cards.append(card_holder)
		_hero_base_ys.append(16.0)


func _on_hero_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_pick_hero_card_at_local(mb.position)
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_pick_hero_card_at_local(st.position)


func _pick_hero_card_at_local(local_pt: Vector2) -> void:
	var best_idx: int = -1
	var best_z: int = -999
	for i: int in range(_hero_cards.size()):
		var card: Control = _hero_cards[i]
		if not is_instance_valid(card):
			continue
		var rel: Vector2 = card.get_transform().affine_inverse() * local_pt
		if Rect2(Vector2.ZERO, card.size).has_point(rel) and card.z_index >= best_z:
			best_z = card.z_index
			best_idx = i
	if best_idx >= 0:
		_on_hero_card_tapped(best_idx)


func _on_hero_card_tapped(idx: int) -> void:
	_play_sfx("card_deal")
	_active_hero_slot = idx
	_layout_hero_fan(true)
	_update_role_lore_text()


func _layout_hero_fan(animate: bool) -> void:
	if _hero_cards.size() != HERO_ROLES.size():
		return
	if _fan_tween != null and _fan_tween.is_valid():
		_fan_tween.kill()
		_fan_tween = null
	if animate:
		_fan_tween = create_tween().set_parallel(true)

	var stage_w: float = _card_hero_stage.custom_minimum_size.x
	var center_x: float = stage_w * 0.5 - 65.0
	var count: int = _hero_cards.size()

	for i: int in range(count):
		var rel: int = i - _active_hero_slot
		if rel > 2:
			rel -= count
		elif rel < -2:
			rel += count

		var abs_rel: int = absi(rel)
		var target_pos: Vector2 = Vector2(center_x + float(rel) * 76.0, 12.0 + float(abs_rel) * 14.0)
		var target_rot: float = float(rel) * 9.5
		var target_sc: float = 1.08 if rel == 0 else (0.94 if abs_rel == 1 else 0.84)
		var target_mod: Color = Color.WHITE if rel == 0 else (Color(0.90, 0.90, 0.92, 0.95) if abs_rel == 1 else Color(0.76, 0.78, 0.82, 0.88))

		var card: Control = _hero_cards[i]
		card.z_index = 10 - abs_rel * 3
		_hero_base_ys[i] = target_pos.y

		if animate and _fan_tween != null:
			_fan_tween.tween_property(card, "position", target_pos, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_fan_tween.tween_property(card, "rotation_degrees", target_rot, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_fan_tween.tween_property(card, "scale", Vector2(target_sc, target_sc), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_fan_tween.tween_property(card, "modulate", target_mod, 0.20)
		else:
			card.position = target_pos
			card.rotation_degrees = target_rot
			card.scale = Vector2(target_sc, target_sc)
			card.modulate = target_mod


func _update_role_lore_text() -> void:
	if _lore_lbl == null:
		return
	var role_id: int = HERO_ROLES[_active_hero_slot]
	var role_name: String = CoupTypes.get_role_name(role_id)
	var act_txt: String = CoupLocale.role_action(role_id)
	var blk_txt: String = CoupLocale.role_counter(role_id)
	_lore_lbl.text = CoupLocale.t("role_summary_fmt", [role_name, act_txt, blk_txt])


func _apply_locale_texts() -> void:
	if not is_inside_tree():
		return
	_subtitle_lbl.text = CoupLocale.t("tagline")
	_play_btn.text = CoupLocale.t("play")
	_settings_btn.text = CoupLocale.t("settings")
	_play_modal_title.text = CoupLocale.t("solo_setup" if _solo_step.visible else "choose_mode")
	_solo_mode_btn.text = CoupLocale.t("solo_mode_btn")
	_lan_mode_btn.text = CoupLocale.t("lan_mode_btn")
	_mode_close_btn.text = CoupLocale.t("close")
	_header_players_lbl.text = CoupLocale.t("players")
	_header_bot_lbl.text = CoupLocale.t("ai_difficulty")
	_solo_back_btn.text = CoupLocale.t("back")
	_start_solo_btn.text = CoupLocale.t("start_match")
	_update_role_lore_text()

	var mode_keys: Dictionary = {
		"mixed": "diff_mixed",
		"easy": "diff_easy",
		"normal": "diff_normal",
		"hard": "diff_hard",
	}
	for mk: Variant in _bot_btns.keys():
		var b: Button = _bot_btns[mk] as Button
		b.text = CoupLocale.t(str(mode_keys.get(str(mk), "diff_mixed")))


func _build_count_buttons() -> void:
	for count: int in [2, 3, 4, 5, 6]:
		var btn: Button = Button.new()
		btn.text = "%dP" % count
		btn.custom_minimum_size = Vector2(54.0, 48.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_play_sfx("toggle")
			_selected_count = count
			_refresh_selection_visuals()
		)
		_count_row.add_child(btn)
		_count_btns[count] = btn


func _build_bot_style_buttons() -> void:
	var modes: Array[Array] = [
		["mixed", "diff_mixed"],
		["easy", "diff_easy"],
		["normal", "diff_normal"],
		["hard", "diff_hard"],
	]
	for pair: Array in modes:
		var mode_key: String = str(pair[0])
		var tr_key: String = str(pair[1])
		var btn: Button = Button.new()
		btn.text = CoupLocale.t(tr_key)
		btn.custom_minimum_size = Vector2(0.0, 48.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_play_sfx("toggle")
			_selected_bot_mode = mode_key
			_refresh_selection_visuals()
		)
		_bot_row.add_child(btn)
		_bot_btns[mode_key] = btn


func _refresh_selection_visuals() -> void:
	if _styled_count != _selected_count:
		if _count_btns.has(_styled_count):
			MedievalTheme.style_button(_count_btns[_styled_count] as Button, "slate", 16, false)
		if _count_btns.has(_selected_count):
			MedievalTheme.style_button(_count_btns[_selected_count] as Button, "mint", 17, false)
		if _styled_count < 0:
			for count: Variant in _count_btns.keys():
				if int(count) != _selected_count:
					MedievalTheme.style_button(_count_btns[count] as Button, "slate", 16, false)
		_styled_count = _selected_count

	if _styled_bot_mode != _selected_bot_mode:
		if _bot_btns.has(_styled_bot_mode):
			MedievalTheme.style_button(_bot_btns[_styled_bot_mode] as Button, "slate", 14, false, false, 48)
		if _bot_btns.has(_selected_bot_mode):
			MedievalTheme.style_button(_bot_btns[_selected_bot_mode] as Button, "mint", 15, false, false, 48)
		if _styled_bot_mode.is_empty():
			for mode_key: Variant in _bot_btns.keys():
				if str(mode_key) != _selected_bot_mode:
					MedievalTheme.style_button(_bot_btns[mode_key] as Button, "slate", 14, false, false, 48)
		_styled_bot_mode = _selected_bot_mode


func _on_solo_pressed() -> void:
	_play_sfx("confirm")
	_play_overlay.visible = false
	solo_start_requested.emit(CoupLocale.get_player_name(), CoupLocale.get_avatar_key(), _selected_count, _selected_bot_mode)


func _on_lan_pressed() -> void:
	_play_sfx("click")
	_play_overlay.visible = false
	lan_lobby_requested.emit(CoupLocale.get_player_name(), CoupLocale.get_avatar_key())


func _play_sfx(key: String) -> void:
	if _audio_ctrl != null:
		_audio_ctrl.play_sfx(key)
