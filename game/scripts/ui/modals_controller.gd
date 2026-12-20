class_name ModalsController
extends Control

## Manages Medieval overlay modals: Interrupt (Challenge/Block/Pass), Lose Influence, Exchange Picker, Cheat Sheet, and Game Over.

signal pass_chosen()
signal challenge_chosen()
signal block_chosen(role: int)
signal lose_card_chosen(card_index: int)
signal exchange_chosen(keep_indices: Array[int])
signal settings_closed()
signal play_again_requested()
signal quit_to_menu_requested()

const INTERRUPT_MODAL_TIMEOUT: float = 12.0
const DECISION_MODAL_TIMEOUT: float = 14.0

var _card_scene: PackedScene = preload("res://scenes/ui/card_view.tscn")

var _scrim: ColorRect
var _host_box: CenterContainer
var _dialog_panel: PanelContainer
var _dialog_vbox: VBoxContainer

var _title_lbl: Label
var _desc_lbl: Label
var _sub_lbl: Label
var _timer_row: VBoxContainer
var _modal_timer_lbl: Label
var _modal_timer_bar: ProgressBar
var _cards_row: HBoxContainer
var _buttons_row: HBoxContainer
var _footer_row: HBoxContainer
var _vignette_bg: TextureRect

var _audio: AudioController
var _active_mode: String = ""
var _last_interrupt_key: String = ""
var _last_exchange_key: String = ""
var _last_lose_key: String = ""
var _exchange_keep_count: int = 1
var _exchange_selected: Array[int] = []
var _exchange_cards: Array[CardView] = []
var _confirm_exchange_btn: Button
var _modal_timer_active: bool = false
var _modal_timer_remaining: float = 0.0
var _modal_fallback_lose_idx: int = -1
var _modal_timeout_fired_key: String = ""
var _last_tick_sec: int = -1
var _last_modal_sec: int = -1
var _modal_submitted: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_scrim = ColorRect.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.72)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)

	_host_box = CenterContainer.new()
	_host_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_host_box)

	_dialog_panel = PanelContainer.new()
	_dialog_panel.custom_minimum_size = Vector2(580.0, 230.0)
	_dialog_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("modal_dark", 34.0, 26.0))
	_dialog_panel.resized.connect(func() -> void: _dialog_panel.pivot_offset = _dialog_panel.size * 0.5)
	_host_box.add_child(_dialog_panel)

	_vignette_bg = TextureRect.new()
	_vignette_bg.visible = false
	_vignette_bg.modulate = Color(1, 1, 1, 0.0)
	_vignette_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_vignette_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dialog_panel.add_child(_vignette_bg)

	_dialog_vbox = VBoxContainer.new()
	_dialog_vbox.add_theme_constant_override("separation", 16)
	_dialog_panel.add_child(_dialog_vbox)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalTheme.style_label(_title_lbl, 29, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	_dialog_vbox.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(_desc_lbl, 17, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	_dialog_vbox.add_child(_desc_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(_sub_lbl, 15, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
	_dialog_vbox.add_child(_sub_lbl)

	_timer_row = VBoxContainer.new()
	_timer_row.visible = false
	_timer_row.add_theme_constant_override("separation", 6)
	_dialog_vbox.add_child(_timer_row)

	_modal_timer_lbl = Label.new()
	_modal_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalTheme.style_label(_modal_timer_lbl, 14, MedievalTheme.COL_DANGER_TEXT, MedievalTheme.FONT_UI_BOLD_PATH)
	_timer_row.add_child(_modal_timer_lbl)

	_modal_timer_bar = ProgressBar.new()
	_modal_timer_bar.custom_minimum_size = Vector2(280.0, 10.0)
	_modal_timer_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_modal_timer_bar.step = 0.05
	MedievalTheme.style_progress_bar(_modal_timer_bar, MedievalTheme.COL_CRIMSON)
	_timer_row.add_child(_modal_timer_bar)

	_cards_row = HBoxContainer.new()
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", 22)
	_dialog_vbox.add_child(_cards_row)

	_buttons_row = HBoxContainer.new()
	_buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons_row.add_theme_constant_override("separation", 16)
	_dialog_vbox.add_child(_buttons_row)

	_footer_row = HBoxContainer.new()
	_footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_footer_row.add_theme_constant_override("separation", 16)
	_dialog_vbox.add_child(_footer_row)


func bind_audio(audio: AudioController) -> void:
	_audio = audio


func _process(delta: float) -> void:
	if not visible:
		return
	var kb_h: int = DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	if kb_h > 0 and _active_mode == "settings":
		_host_box.offset_bottom = -minf(float(kb_h) * 0.45, 220.0)
	elif _host_box.offset_bottom != 0.0:
		_host_box.offset_bottom = 0.0

	if not _modal_timer_active:
		return
	var dt: float = minf(delta, 0.25)
	_modal_timer_remaining = maxf(0.0, _modal_timer_remaining - dt)
	_modal_timer_bar.value = _modal_timer_remaining
	var sec_ceil: int = ceili(_modal_timer_remaining)
	if sec_ceil != _last_modal_sec:
		_last_modal_sec = sec_ceil
		_modal_timer_lbl.text = "%ds" % sec_ceil
	if _modal_timer_remaining <= 3.0 and _modal_timer_remaining > 0.0:
		if sec_ceil != _last_tick_sec:
			_last_tick_sec = sec_ceil
			if _audio != null and _active_mode != "interrupt":
				_audio.play_sfx("timer_tick")
		var pulse: float = 0.60 + 0.40 * sin(Time.get_ticks_msec() * 0.015)
		_modal_timer_bar.modulate = Color(1.0, pulse, pulse, 1.0)
	else:
		_modal_timer_bar.modulate = Color.WHITE
		_last_tick_sec = -1

	if _modal_timer_remaining <= 0.0:
		var cur_key: String = "%s|%s|%s" % [_active_mode, _last_lose_key, _last_exchange_key]
		if _active_mode == "lose" and _modal_fallback_lose_idx >= 0 and _modal_timeout_fired_key != cur_key:
			_modal_timeout_fired_key = cur_key
			_modal_timer_active = false
			lose_card_chosen.emit(_modal_fallback_lose_idx)
		elif _active_mode == "exchange" and _modal_timeout_fired_key != cur_key:
			_modal_timeout_fired_key = cur_key
			_modal_timer_active = false
			var fallback_keep: Array[int] = []
			for i: int in range(mini(_exchange_keep_count, _exchange_cards.size())):
				fallback_keep.append(i)
			if not fallback_keep.is_empty():
				exchange_chosen.emit(fallback_keep)
		elif _active_mode == "interrupt":
			_modal_timer_active = false


func _start_modal_timer(duration: float, _label_prefix: String = "") -> void:
	_modal_timer_active = duration > 0.0
	_modal_timer_remaining = duration
	_last_tick_sec = -1
	_last_modal_sec = -1
	_modal_submitted = false
	_timer_row.visible = _modal_timer_active
	_modal_timer_bar.max_value = maxf(1.0, duration)
	_modal_timer_bar.value = duration
	_modal_timer_bar.modulate = Color.WHITE
	_modal_timer_lbl.text = "%ds" % ceili(duration)


func hide_modal() -> void:
	var was_vis: bool = visible
	visible = false
	_active_mode = ""
	_last_interrupt_key = ""
	_last_exchange_key = ""
	_last_lose_key = ""
	_modal_submitted = false
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	if was_vis and _audio != null:
		_audio.play_sfx("modal_close")


func is_showing_rules() -> bool:
	return visible and _active_mode == "rules"


func is_showing_settings() -> bool:
	return visible and _active_mode == "settings"


func is_showing_game_over() -> bool:
	return visible and _active_mode == "gameover"


func is_showing_host_left() -> bool:
	return visible and _active_mode == "host_left"


func _disable_action_inputs() -> void:
	_modal_submitted = true
	for box: Node in [_buttons_row, _footer_row]:
		for c: Node in box.get_children():
			if c is Button:
				(c as Button).disabled = true
	for c: Node in _cards_row.get_children():
		if c is CardView:
			(c as CardView).set_selectable(false, false)


func show_settings_modal(allow_identity_edit: bool = true) -> void:
	_clear_dynamic_rows()
	_active_mode = "settings"
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	_dialog_panel.custom_minimum_size = Vector2(650.0, 480.0)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.72)

	_title_lbl.text = CoupLocale.t("settings_title")
	var desc_txt: String = CoupLocale.t("settings_desc")
	_desc_lbl.visible = not desc_txt.is_empty()
	_desc_lbl.text = desc_txt
	_sub_lbl.visible = true
	if not allow_identity_edit:
		_sub_lbl.text = CoupLocale.t("mid_match_note")
	else:
		_sub_lbl.text = CoupLocale.format_career_record()

	var settings_box: VBoxContainer = VBoxContainer.new()
	settings_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_box.add_theme_constant_override("separation", 10)

	var name_edit: LineEdit = LineEdit.new()
	var lang_row: HBoxContainer = HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 10)
	var lang_lbl: Label = Label.new()
	lang_lbl.custom_minimum_size = Vector2(146.0, 0.0)
	lang_lbl.text = CoupLocale.t("language_lbl")
	MedievalTheme.style_label(lang_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	lang_row.add_child(lang_lbl)

	var en_btn: Button = Button.new()
	en_btn.text = "English"
	en_btn.custom_minimum_size = Vector2(0.0, 48.0)
	en_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MedievalTheme.style_button(en_btn, "mint" if CoupLocale.get_locale() == "en" else "slate", 15)
	en_btn.pressed.connect(func() -> void:
		if _audio != null:
			_audio.play_sfx("click")
		CoupLocale.set_player_name(name_edit.text)
		CoupLocale.set_locale("en")
		show_settings_modal(allow_identity_edit)
	)
	lang_row.add_child(en_btn)

	var id_btn: Button = Button.new()
	id_btn.text = "Bahasa Indonesia"
	id_btn.custom_minimum_size = Vector2(0.0, 48.0)
	id_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MedievalTheme.style_button(id_btn, "mint" if CoupLocale.get_locale() == "id" else "slate", 15)
	id_btn.pressed.connect(func() -> void:
		if _audio != null:
			_audio.play_sfx("click")
		CoupLocale.set_player_name(name_edit.text)
		CoupLocale.set_locale("id")
		show_settings_modal(allow_identity_edit)
	)
	lang_row.add_child(id_btn)
	settings_box.add_child(lang_row)

	var name_row: HBoxContainer = HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	var name_lbl: Label = Label.new()
	name_lbl.custom_minimum_size = Vector2(146.0, 0.0)
	name_lbl.text = CoupLocale.t("player_name_lbl")
	MedievalTheme.style_label(name_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	name_row.add_child(name_lbl)

	name_edit.custom_minimum_size = Vector2(0.0, 48.0)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.max_length = 16
	name_edit.placeholder_text = CoupLocale.t("player_name_ph")
	name_edit.text = CoupLocale.get_player_name()
	name_edit.text_submitted.connect(func(new_txt: String) -> void:
		CoupLocale.set_player_name(new_txt)
	)
	name_edit.focus_exited.connect(func() -> void:
		if is_instance_valid(name_edit):
			CoupLocale.set_player_name(name_edit.text)
	)
	name_row.add_child(name_edit)
	settings_box.add_child(name_row)

	var av_row: HBoxContainer = HBoxContainer.new()
	av_row.add_theme_constant_override("separation", 10)
	var av_lbl: Label = Label.new()
	av_lbl.custom_minimum_size = Vector2(146.0, 0.0)
	av_lbl.text = CoupLocale.t("avatar_lbl")
	MedievalTheme.style_label(av_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	av_row.add_child(av_lbl)

	var av_list: HBoxContainer = HBoxContainer.new()
	av_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av_list.add_theme_constant_override("separation", 10)
	for av_key: String in MedievalTheme.HUMAN_AVATARS:
		var av_col: VBoxContainer = VBoxContainer.new()
		av_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		av_col.alignment = BoxContainer.ALIGNMENT_CENTER
		av_col.add_theme_constant_override("separation", 4)

		var av_btn: Button = Button.new()
		av_btn.custom_minimum_size = Vector2(74.0, 60.0)
		av_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		av_btn.icon = MedievalTheme.get_avatar_texture(av_key, false, 0)
		av_btn.expand_icon = true
		av_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalTheme.style_button(av_btn, "mint" if CoupLocale.get_avatar_key() == av_key else "slate", 13, false, false, 40)
		var captured_av: String = av_key
		av_btn.pressed.connect(func() -> void:
			if _audio != null:
				_audio.play_sfx("click")
			CoupLocale.set_player_name(name_edit.text)
			CoupLocale.set_avatar_key(captured_av)
			show_settings_modal(allow_identity_edit)
		)
		av_col.add_child(av_btn)

		var cap: Label = Label.new()
		cap.text = CoupLocale.avatar_label(av_key)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalTheme.style_label(cap, 12, MedievalTheme.COL_MINT_BRIGHT if CoupLocale.get_avatar_key() == av_key else MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
		av_col.add_child(cap)
		av_list.add_child(av_col)
	av_row.add_child(av_list)
	settings_box.add_child(av_row)

	var bgm_vol_val: float = _audio.get_bgm_volume() if _audio != null else CoupLocale.get_bgm_volume()
	var sfx_vol_val: float = _audio.get_sfx_volume() if _audio != null else CoupLocale.get_sfx_volume()

	var bgm_row: HBoxContainer = HBoxContainer.new()
	bgm_row.add_theme_constant_override("separation", 10)
	var bgm_muted: bool = _audio.is_bgm_muted() if _audio != null else CoupLocale.is_bgm_muted()
	var bgm_btn: Button = Button.new()
	bgm_btn.text = CoupLocale.t("music_off" if bgm_muted else "music_on")
	bgm_btn.icon = MedievalTheme.get_ui_icon("music")
	bgm_btn.expand_icon = true
	bgm_btn.custom_minimum_size = Vector2(146.0, 48.0)
	MedievalTheme.style_button(bgm_btn, "slate" if bgm_muted else "moss", 13, false, true, 16)
	bgm_row.add_child(bgm_btn)

	var bgm_slider: HSlider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 1.0
	bgm_slider.step = 0.05
	bgm_slider.value = bgm_vol_val
	bgm_slider.custom_minimum_size = Vector2(160.0, 48.0)
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_row.add_child(bgm_slider)

	var bgm_pct_lbl: Label = Label.new()
	bgm_pct_lbl.custom_minimum_size = Vector2(46.0, 0.0)
	bgm_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bgm_pct_lbl.text = "%d%%" % roundi(bgm_vol_val * 100.0)
	MedievalTheme.style_label(bgm_pct_lbl, 14, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	bgm_row.add_child(bgm_pct_lbl)

	bgm_slider.value_changed.connect(func(v: float) -> void:
		if _audio != null:
			_audio.set_bgm_volume(v)
		CoupLocale.set_bgm_volume(v, false)
		if is_instance_valid(bgm_pct_lbl):
			bgm_pct_lbl.text = "%d%%" % roundi(v * 100.0)
	)
	bgm_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			CoupLocale.set_bgm_volume(bgm_slider.value, true)
	)
	bgm_btn.pressed.connect(func() -> void:
		CoupLocale.set_player_name(name_edit.text)
		var next_m: bool = _audio.toggle_bgm_mute() if _audio != null else not CoupLocale.is_bgm_muted()
		CoupLocale.set_bgm_muted(next_m)
		if _audio != null:
			_audio.play_sfx("click")
		show_settings_modal(allow_identity_edit)
	)
	settings_box.add_child(bgm_row)

	var sfx_row: HBoxContainer = HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 10)
	var sfx_muted: bool = _audio.is_sfx_muted() if _audio != null else CoupLocale.is_sfx_muted()
	var sfx_btn: Button = Button.new()
	sfx_btn.text = CoupLocale.t("sound_off" if sfx_muted else "sound_on")
	sfx_btn.icon = MedievalTheme.get_ui_icon("sound")
	sfx_btn.expand_icon = true
	sfx_btn.custom_minimum_size = Vector2(146.0, 48.0)
	MedievalTheme.style_button(sfx_btn, "slate" if sfx_muted else "moss", 13, false, true, 16)
	sfx_row.add_child(sfx_btn)

	var sfx_slider: HSlider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 1.0
	sfx_slider.step = 0.05
	sfx_slider.value = sfx_vol_val
	sfx_slider.custom_minimum_size = Vector2(160.0, 48.0)
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_row.add_child(sfx_slider)

	var sfx_pct_lbl: Label = Label.new()
	sfx_pct_lbl.custom_minimum_size = Vector2(46.0, 0.0)
	sfx_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sfx_pct_lbl.text = "%d%%" % roundi(sfx_vol_val * 100.0)
	MedievalTheme.style_label(sfx_pct_lbl, 14, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	sfx_row.add_child(sfx_pct_lbl)

	sfx_slider.value_changed.connect(func(v: float) -> void:
		if _audio != null:
			_audio.set_sfx_volume(v)
		CoupLocale.set_sfx_volume(v, false)
		if is_instance_valid(sfx_pct_lbl):
			sfx_pct_lbl.text = "%d%%" % roundi(v * 100.0)
	)
	sfx_slider.drag_ended.connect(func(changed: bool) -> void:
		if changed:
			CoupLocale.set_sfx_volume(sfx_slider.value, true)
			if _audio != null:
				_audio.play_sfx("click")
	)
	sfx_btn.pressed.connect(func() -> void:
		CoupLocale.set_player_name(name_edit.text)
		var next_m: bool = _audio.toggle_sfx_mute() if _audio != null else not CoupLocale.is_sfx_muted()
		CoupLocale.set_sfx_muted(next_m)
		if _audio != null and not next_m:
			_audio.play_sfx("click")
		show_settings_modal(allow_identity_edit)
	)
	settings_box.add_child(sfx_row)

	var haptics_row: HBoxContainer = HBoxContainer.new()
	haptics_row.add_theme_constant_override("separation", 10)
	var hap_lbl: Label = Label.new()
	hap_lbl.custom_minimum_size = Vector2(146.0, 0.0)
	hap_lbl.text = CoupLocale.t("haptics_lbl")
	MedievalTheme.style_label(hap_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
	haptics_row.add_child(hap_lbl)

	var hap_on: bool = CoupLocale.is_haptics_enabled()
	var hap_btn: Button = Button.new()
	hap_btn.text = CoupLocale.t("haptics_on" if hap_on else "haptics_off")
	hap_btn.custom_minimum_size = Vector2(0.0, 48.0)
	hap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MedievalTheme.style_button(hap_btn, "moss" if hap_on else "slate", 14)
	hap_btn.pressed.connect(func() -> void:
		CoupLocale.set_player_name(name_edit.text)
		var next_hap: bool = not CoupLocale.is_haptics_enabled()
		CoupLocale.set_haptics_enabled(next_hap)
		if next_hap:
			UiLayoutHelper.haptic_ms(18)
		if _audio != null:
			_audio.play_sfx("click")
		show_settings_modal(allow_identity_edit)
	)
	haptics_row.add_child(hap_btn)
	settings_box.add_child(haptics_row)

	_cards_row.add_child(settings_box)

	var done_btn: Button = Button.new()
	done_btn.text = CoupLocale.t("done")
	done_btn.custom_minimum_size = Vector2(180.0, 48.0)
	MedievalTheme.style_button(done_btn, "amber", 18, true)
	done_btn.pressed.connect(func() -> void:
		CoupLocale.set_player_name(name_edit.text)
		CoupLocale.set_bgm_volume(bgm_slider.value, false)
		CoupLocale.set_sfx_volume(sfx_slider.value, true)
		hide_modal()
		settings_closed.emit()
	)
	_footer_row.add_child(done_btn)

	_open_animated()
	done_btn.grab_focus()


func show_rules_cheat_sheet(active_tab: String = "roles", guide_step: int = 0) -> void:
	_clear_dynamic_rows()
	_active_mode = "rules"
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	_sub_lbl.visible = true
	_dialog_panel.custom_minimum_size = Vector2(760.0, 460.0)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.72)

	_desc_lbl.visible = true
	_title_lbl.text = CoupLocale.t("rules_title")
	_desc_lbl.text = CoupLocale.t("rules_desc")
	_sub_lbl.text = CoupLocale.t("rules_sub")

	var body_box: VBoxContainer = VBoxContainer.new()
	body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_box.add_theme_constant_override("separation", 12)

	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_row.add_theme_constant_override("separation", 12)

	var roles_tab_btn: Button = Button.new()
	roles_tab_btn.text = CoupLocale.t("guide_tab_roles")
	roles_tab_btn.custom_minimum_size = Vector2(180.0, 48.0)
	MedievalTheme.style_button(roles_tab_btn, "mint" if active_tab == "roles" else "slate", 15, active_tab == "roles")
	roles_tab_btn.pressed.connect(func() -> void:
		if _audio != null:
			_audio.play_sfx("click")
		show_rules_cheat_sheet("roles", 0)
	)
	tab_row.add_child(roles_tab_btn)

	var tour_tab_btn: Button = Button.new()
	tour_tab_btn.text = CoupLocale.t("guide_tab_tour")
	tour_tab_btn.custom_minimum_size = Vector2(180.0, 48.0)
	MedievalTheme.style_button(tour_tab_btn, "mint" if active_tab == "tour" else "slate", 15, active_tab == "tour")
	tour_tab_btn.pressed.connect(func() -> void:
		if _audio != null:
			_audio.play_sfx("click")
		show_rules_cheat_sheet("tour", 0)
	)
	tab_row.add_child(tour_tab_btn)
	body_box.add_child(tab_row)

	if active_tab == "tour":
		var clamped_step: int = clampi(guide_step, 0, 2)
		var step_panel: PanelContainer = PanelContainer.new()
		step_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		step_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("banner", 24.0, 18.0))

		var step_vbox: VBoxContainer = VBoxContainer.new()
		step_vbox.add_theme_constant_override("separation", 12)
		step_panel.add_child(step_vbox)

		var badge_lbl: Label = Label.new()
		badge_lbl.text = CoupLocale.t("guide_step_fmt", [clamped_step + 1, 3])
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalTheme.style_label(badge_lbl, 13, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
		step_vbox.add_child(badge_lbl)

		var step_titles: Array[String] = ["guide_s1_title", "guide_s2_title", "guide_s3_title"]
		var step_bodies: Array[String] = ["guide_s1_body", "guide_s2_body", "guide_s3_body"]
		var step_medals: Array[int] = [CoupTypes.Role.DUKE, CoupTypes.Role.CONTESSA, CoupTypes.Role.ASSASSIN]

		var head_row: HBoxContainer = HBoxContainer.new()
		head_row.alignment = BoxContainer.ALIGNMENT_CENTER
		head_row.add_theme_constant_override("separation", 12)
		var medal_icon: TextureRect = TextureRect.new()
		medal_icon.custom_minimum_size = Vector2(40.0, 40.0)
		medal_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medal_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		medal_icon.texture = MedievalTheme.get_medal_texture(step_medals[clamped_step])
		head_row.add_child(medal_icon)

		var s_title: Label = Label.new()
		s_title.text = CoupLocale.t(step_titles[clamped_step])
		MedievalTheme.style_label(s_title, 22, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH)
		head_row.add_child(s_title)
		step_vbox.add_child(head_row)

		var s_body: Label = Label.new()
		s_body.text = CoupLocale.t(step_bodies[clamped_step])
		s_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		s_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalTheme.style_label(s_body, 16, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
		step_vbox.add_child(s_body)

		var nav_row: HBoxContainer = HBoxContainer.new()
		nav_row.alignment = BoxContainer.ALIGNMENT_CENTER
		nav_row.add_theme_constant_override("separation", 14)

		var prev_btn: Button = Button.new()
		prev_btn.text = CoupLocale.t("guide_prev")
		prev_btn.custom_minimum_size = Vector2(140.0, 48.0)
		prev_btn.disabled = (clamped_step <= 0)
		MedievalTheme.style_button(prev_btn, "slate", 15)
		prev_btn.pressed.connect(func() -> void:
			if _audio != null:
				_audio.play_sfx("click")
			show_rules_cheat_sheet("tour", clamped_step - 1)
		)
		nav_row.add_child(prev_btn)

		var next_btn: Button = Button.new()
		next_btn.text = CoupLocale.t("guide_next")
		next_btn.custom_minimum_size = Vector2(140.0, 48.0)
		next_btn.disabled = (clamped_step >= 2)
		MedievalTheme.style_button(next_btn, "amber", 15, true)
		next_btn.pressed.connect(func() -> void:
			if _audio != null:
				_audio.play_sfx("click")
			show_rules_cheat_sheet("tour", clamped_step + 1)
		)
		nav_row.add_child(next_btn)
		step_vbox.add_child(nav_row)

		body_box.add_child(step_panel)
	else:
		var grid: VBoxContainer = VBoxContainer.new()
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("separation", 8)
		var rows_data: Array[Array] = [
			[CoupTypes.Role.DUKE, "Duke", CoupLocale.role_action(CoupTypes.Role.DUKE), CoupLocale.role_counter(CoupTypes.Role.DUKE)],
			[CoupTypes.Role.ASSASSIN, "Assassin", CoupLocale.role_action(CoupTypes.Role.ASSASSIN), CoupLocale.role_counter(CoupTypes.Role.ASSASSIN)],
			[CoupTypes.Role.CAPTAIN, "Captain", CoupLocale.role_action(CoupTypes.Role.CAPTAIN), CoupLocale.role_counter(CoupTypes.Role.CAPTAIN)],
			[CoupTypes.Role.AMBASSADOR, "Ambassador", CoupLocale.role_action(CoupTypes.Role.AMBASSADOR), CoupLocale.role_counter(CoupTypes.Role.AMBASSADOR)],
			[CoupTypes.Role.CONTESSA, "Contessa", CoupLocale.role_action(CoupTypes.Role.CONTESSA), CoupLocale.role_counter(CoupTypes.Role.CONTESSA)],
		]
		for item: Array in rows_data:
			var r_id: int = int(item[0])
			var r_row: HBoxContainer = HBoxContainer.new()
			r_row.add_theme_constant_override("separation", 12)
			var medal: TextureRect = TextureRect.new()
			medal.custom_minimum_size = Vector2(34.0, 34.0)
			medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			medal.texture = MedievalTheme.get_medal_texture(r_id)
			r_row.add_child(medal)

			var name_lbl: Label = Label.new()
			name_lbl.custom_minimum_size = Vector2(138.0, 0.0)
			name_lbl.text = str(item[1])
			MedievalTheme.style_label(name_lbl, 19, MedievalTheme.get_role_color(r_id), MedievalTheme.FONT_DISPLAY_PATH)
			r_row.add_child(name_lbl)

			var eff_lbl: Label = Label.new()
			eff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eff_lbl.text = "%s, %s" % [str(item[2]), str(item[3])]
			eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			MedievalTheme.style_label(eff_lbl, 15, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
			r_row.add_child(eff_lbl)
			grid.add_child(r_row)

		var gen_lbl: Label = Label.new()
		gen_lbl.text = CoupLocale.t("rules_gen")
		gen_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gen_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalTheme.style_label(gen_lbl, 14, MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_BOLD_PATH)
		grid.add_child(gen_lbl)
		body_box.add_child(grid)

	_cards_row.add_child(body_box)

	var close_btn: Button = Button.new()
	close_btn.text = CoupLocale.t("close")
	close_btn.custom_minimum_size = Vector2(150.0, 48.0)
	MedievalTheme.style_button(close_btn, "slate", 16)
	close_btn.pressed.connect(hide_modal)
	_footer_row.add_child(close_btn)

	_open_animated()
	close_btn.grab_focus()


func show_host_disconnected_modal() -> void:
	_clear_dynamic_rows()
	_active_mode = "host_left"
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	_dialog_panel.custom_minimum_size = Vector2(520.0, 260.0)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.78)

	_title_lbl.text = CoupLocale.t("host_left_title")
	_desc_lbl.visible = true
	_desc_lbl.text = CoupLocale.t("host_left_desc")
	_sub_lbl.visible = false

	var menu_btn: Button = Button.new()
	menu_btn.text = CoupLocale.t("main_menu")
	menu_btn.custom_minimum_size = Vector2(190.0, 50.0)
	MedievalTheme.style_button(menu_btn, "amber", 18, true)
	menu_btn.pressed.connect(func() -> void:
		if _modal_submitted:
			return
		_disable_action_inputs()
		hide_modal()
		quit_to_menu_requested.emit()
	)
	_footer_row.add_child(menu_btn)

	_open_animated()
	menu_btn.grab_focus()


func sync_from_state(state: Dictionary, local_id: String, name_lookup: Dictionary) -> void:
	var phase: int = int(state.get("phase", CoupTypes.Phase.LOBBY))
	var pending: Dictionary = state.get("pending", {}) as Dictionary
	var loss_queue: Array = state.get("loss_queue", []) as Array
	var urgent_for_local: bool = (phase == CoupTypes.Phase.GAME_OVER)
	if not urgent_for_local and not loss_queue.is_empty():
		urgent_for_local = (_extract_queue_id(loss_queue[0]) == local_id)
	if not urgent_for_local and phase == CoupTypes.Phase.EXCHANGE:
		urgent_for_local = (str(pending.get("actor_id", "")) == local_id)
	if not urgent_for_local and (phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE):
		var elig: Array = pending.get("eligible_responders", []) as Array
		var pas: Array = pending.get("passed_ids", []) as Array
		urgent_for_local = ((local_id in elig) and not (local_id in pas))
	if is_showing_settings():
		if phase == CoupTypes.Phase.GAME_OVER:
			hide_modal()
		else:
			return
	if is_showing_rules():
		if urgent_for_local:
			hide_modal()
		else:
			return

	if phase == CoupTypes.Phase.GAME_OVER:
		_show_game_over(state, local_id, name_lookup)
		return

	if not loss_queue.is_empty():
		var head_id: String = _extract_queue_id(loss_queue[0])
		if head_id == local_id:
			_show_lose_card(state, local_id)
			return

	if phase == CoupTypes.Phase.EXCHANGE and str(pending.get("actor_id", "")) == local_id:
		_show_exchange(state)
		return

	if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		var eligible: Array = pending.get("eligible_responders", []) as Array
		var passed: Array = pending.get("passed_ids", []) as Array
		if (local_id in eligible) and not (local_id in passed):
			_show_interrupt(phase, pending, local_id, int(state.get("state_version", 0)), name_lookup, state)
			return

	if _active_mode != "":
		hide_modal()


func _format_exposed_hint(state: Dictionary) -> String:
	var dead_counts: Dictionary = {}
	for pv: Variant in (state.get("players", []) as Array):
		if pv is Dictionary:
			for cv: Variant in ((pv as Dictionary).get("cards", []) as Array):
				if cv is Dictionary and bool((cv as Dictionary).get("revealed", false)):
					var r: int = int((cv as Dictionary).get("role", -1))
					if r >= 0:
						dead_counts[r] = int(dead_counts.get(r, 0)) + 1
	if dead_counts.is_empty():
		return ""
	var parts: Array[String] = []
	for rv: int in [CoupTypes.Role.DUKE, CoupTypes.Role.ASSASSIN, CoupTypes.Role.CAPTAIN, CoupTypes.Role.AMBASSADOR, CoupTypes.Role.CONTESSA]:
		var cnt: int = int(dead_counts.get(rv, 0))
		if cnt > 0:
			parts.append("%s %d/3" % [CoupTypes.get_role_name(rv), cnt])
	return CoupLocale.t("exposed_hint", [", ".join(parts)]) if not parts.is_empty() else ""


func _format_local_hand_hint(state: Dictionary, local_id: String) -> String:
	for pv: Variant in (state.get("players", []) as Array):
		if pv is Dictionary and str((pv as Dictionary).get("id", "")) == local_id:
			var held: Array[String] = []
			for cv: Variant in ((pv as Dictionary).get("cards", []) as Array):
				if cv is Dictionary and not bool((cv as Dictionary).get("revealed", false)):
					var r: int = int((cv as Dictionary).get("role", -1))
					if r >= 0:
						held.append(CoupTypes.get_role_name(r))
			if not held.is_empty():
				return CoupLocale.t("your_cards_hint", [", ".join(held)])
	return ""


func _show_interrupt(phase: int, pending: Dictionary, local_id: String, state_ver: int, name_lookup: Dictionary, state: Dictionary = {}) -> void:
	var key: String = "%d|%d|%s|%s" % [state_ver, phase, str(pending.get("actor_id", "")), str(pending.get("block", {}))]
	if _active_mode == "interrupt" and _last_interrupt_key == key and visible:
		return
	_last_interrupt_key = key
	_active_mode = "interrupt"
	_clear_dynamic_rows()
	_vignette_bg.visible = false
	var hand_txt: String = _format_local_hand_hint(state, local_id)
	var exp_txt: String = _format_exposed_hint(state)
	var sub_parts: Array[String] = []
	if not hand_txt.is_empty():
		sub_parts.append(hand_txt)
	if not exp_txt.is_empty():
		sub_parts.append(exp_txt)
	var combined_sub: String = "\n".join(sub_parts)
	_sub_lbl.visible = not combined_sub.is_empty()
	_sub_lbl.text = combined_sub
	_dialog_panel.custom_minimum_size = Vector2(520.0, 200.0)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.56)

	_desc_lbl.visible = true
	var actor_id: String = str(pending.get("actor_id", ""))
	var target_id: String = str(pending.get("target_id", ""))
	var action: int = int(pending.get("action", -1))
	var actor_name: String = str(name_lookup.get(actor_id, actor_id))
	var target_name: String = str(name_lookup.get(target_id, target_id))
	var act_name: String = CoupLocale.action_name(action)

	if phase == CoupTypes.Phase.ACTION_CHALLENGE:
		var claimed: int = int(pending.get("claimed_role", CoupTypes.ROLE_HIDDEN))
		var role_name: String = CoupTypes.get_role_name(claimed)
		_title_lbl.text = CoupLocale.t("challenge_title")
		if target_id.is_empty():
			_desc_lbl.text = CoupLocale.t("claims_role", [actor_name, role_name, act_name])
		else:
			_desc_lbl.text = CoupLocale.t("claims_with_target", [actor_name, role_name, act_name, target_name])
	elif phase == CoupTypes.Phase.BLOCK:
		_title_lbl.text = CoupLocale.t("block_title")
		if target_id == local_id:
			_desc_lbl.text = CoupLocale.t("uses_on_you", [actor_name, act_name])
		else:
			_desc_lbl.text = CoupLocale.t("seeks_aid", [actor_name])
	else:
		var blk: Dictionary = pending.get("block", {}) as Dictionary
		var blocker_id: String = str(blk.get("blocker_id", ""))
		var b_role: int = int(blk.get("role", CoupTypes.ROLE_HIDDEN))
		var blocker_name: String = str(name_lookup.get(blocker_id, blocker_id))
		_title_lbl.text = CoupLocale.t("challenge_block_title")
		_desc_lbl.text = CoupLocale.t("blocks_with_role", [blocker_name, CoupTypes.get_role_name(b_role)])

	_start_modal_timer(INTERRUPT_MODAL_TIMEOUT)

	var pass_btn: Button = Button.new()
	pass_btn.text = CoupLocale.t("allow" if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK else "accept")
	pass_btn.icon = MedievalTheme.get_ui_icon("pass")
	pass_btn.expand_icon = true
	pass_btn.custom_minimum_size = Vector2(150.0, 48.0)
	MedievalTheme.style_button(pass_btn, "slate", 17, false, true, 18)
	pass_btn.pressed.connect(func() -> void:
		if _modal_submitted:
			return
		_disable_action_inputs()
		pass_chosen.emit()
	)
	_buttons_row.add_child(pass_btn)

	if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		var chal_btn: Button = Button.new()
		chal_btn.text = CoupLocale.t("challenge_btn")
		chal_btn.icon = MedievalTheme.get_ui_icon("challenge")
		chal_btn.expand_icon = true
		chal_btn.custom_minimum_size = Vector2(168.0, 48.0)
		MedievalTheme.style_button(chal_btn, "crimson", 18)
		chal_btn.pressed.connect(func() -> void:
			if _modal_submitted:
				return
			_disable_action_inputs()
			challenge_chosen.emit()
		)
		_buttons_row.add_child(chal_btn)
	elif phase == CoupTypes.Phase.BLOCK:
		var blockers: Array[int] = CoupTypes.get_valid_blockers(action)
		for role_id: int in blockers:
			var variant: String = "slate"
			if role_id == CoupTypes.Role.CONTESSA:
				variant = "role_contessa"
			elif role_id == CoupTypes.Role.CAPTAIN:
				variant = "role_captain"
			elif role_id == CoupTypes.Role.AMBASSADOR:
				variant = "role_ambassador"
			elif role_id == CoupTypes.Role.DUKE:
				variant = "role_duke"
			var blk_btn: Button = Button.new()
			blk_btn.text = CoupTypes.get_role_name(role_id)
			blk_btn.icon = MedievalTheme.get_medal_texture(role_id)
			blk_btn.expand_icon = true
			blk_btn.custom_minimum_size = Vector2(168.0, 48.0)
			MedievalTheme.style_button(blk_btn, variant, 17, false, false, 24)
			var captured_role: int = role_id
			blk_btn.pressed.connect(func() -> void:
				if _modal_submitted:
					return
				_disable_action_inputs()
				block_chosen.emit(captured_role)
			)
			_buttons_row.add_child(blk_btn)

	_open_animated()
	pass_btn.grab_focus()


func _show_lose_card(state: Dictionary, local_id: String) -> void:
	var key: String = "%d|%s" % [int(state.get("state_version", 0)), local_id]
	if _active_mode == "lose" and _last_lose_key == key and visible:
		return
	_last_lose_key = key
	_active_mode = "lose"
	_clear_dynamic_rows()
	_vignette_bg.visible = false
	_dialog_panel.custom_minimum_size = Vector2(540.0, 320.0)
	_scrim.color = Color(0.14, 0.05, 0.08, 0.62)

	_desc_lbl.visible = true
	_title_lbl.text = CoupLocale.t("lose_title")
	_desc_lbl.text = CoupLocale.t("lose_desc")
	_sub_lbl.visible = false
	_modal_fallback_lose_idx = -1
	_start_modal_timer(DECISION_MODAL_TIMEOUT)

	var first_lose_cv: CardView = null
	var players: Array = state.get("players", []) as Array
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) == local_id:
			var cards: Array = p.get("cards", []) as Array
			for idx: int in range(cards.size()):
				var c: Dictionary = cards[idx] as Dictionary
				if bool(c.get("revealed", false)):
					continue
				if _modal_fallback_lose_idx < 0:
					_modal_fallback_lose_idx = idx
				var cv: CardView = _card_scene.instantiate() as CardView
				cv.custom_minimum_size = Vector2(138.0, 194.0)
				_cards_row.add_child(cv)
				cv.configure(idx, int(c.get("role", -1)), false, true, false)
				cv.set_selectable(true, false)
				cv.card_pressed.connect(func(ci: int) -> void:
					if _modal_submitted:
						return
					_disable_action_inputs()
					lose_card_chosen.emit(ci)
				)
				if first_lose_cv == null:
					first_lose_cv = cv
	_open_animated()
	if first_lose_cv != null:
		first_lose_cv.focus_card()


func _show_exchange(state: Dictionary) -> void:
	var pending: Dictionary = state.get("pending", {}) as Dictionary
	var key: String = "%d|ex" % int(state.get("state_version", 0))
	if _active_mode == "exchange" and _last_exchange_key == key and visible:
		return
	_last_exchange_key = key
	_active_mode = "exchange"
	_clear_dynamic_rows()
	_vignette_bg.visible = false
	_dialog_panel.custom_minimum_size = Vector2(720.0, 360.0)
	_scrim.color = Color(0.055, 0.075, 0.105, 0.58)

	var pool: Array = pending.get("exchange_pool", []) as Array
	_exchange_keep_count = maxi(1, int(pending.get("exchange_keep_count", 1)))
	_exchange_selected.clear()
	_exchange_cards.clear()

	_desc_lbl.visible = true
	_title_lbl.text = CoupLocale.t("exchange_title")
	_desc_lbl.text = CoupLocale.t("exchange_desc", [_exchange_keep_count])
	_sub_lbl.visible = true
	_sub_lbl.text = CoupLocale.t("selected_of", [0, _exchange_keep_count])
	_start_modal_timer(DECISION_MODAL_TIMEOUT)

	for idx: int in range(pool.size()):
		var role: int = int(pool[idx])
		var cv: CardView = _card_scene.instantiate() as CardView
		cv.custom_minimum_size = Vector2(126.0, 176.0)
		_cards_row.add_child(cv)
		cv.configure(idx, role, false, true, false)
		cv.set_selectable(true, false)
		cv.card_pressed.connect(_on_exchange_card_toggled)
		_exchange_cards.append(cv)

	_confirm_exchange_btn = Button.new()
	_confirm_exchange_btn.text = CoupLocale.t("confirm")
	_confirm_exchange_btn.custom_minimum_size = Vector2(210.0, 48.0)
	_confirm_exchange_btn.disabled = true
	MedievalTheme.style_button(_confirm_exchange_btn, "amber", 19, true)
	_confirm_exchange_btn.pressed.connect(func() -> void:
		if _modal_submitted or _exchange_selected.size() != _exchange_keep_count:
			return
		_disable_action_inputs()
		if _audio != null:
			_audio.play_sfx("card_shuffle")
		exchange_chosen.emit(_exchange_selected.duplicate())
	)
	_footer_row.add_child(_confirm_exchange_btn)
	_open_animated()
	if not _exchange_cards.is_empty():
		_exchange_cards[0].focus_card()


func _on_exchange_card_toggled(idx: int) -> void:
	var picked: bool = false
	if idx in _exchange_selected:
		_exchange_selected.erase(idx)
	else:
		picked = true
		if _exchange_selected.size() >= _exchange_keep_count:
			_exchange_selected.pop_front()
		_exchange_selected.append(idx)

	if _audio != null:
		_audio.play_sfx("card_deal" if picked else "card_shove")

	for i: int in range(_exchange_cards.size()):
		var is_sel: bool = i in _exchange_selected
		_exchange_cards[i].set_selectable(true, is_sel)

	_sub_lbl.text = CoupLocale.t("selected_of", [_exchange_selected.size(), _exchange_keep_count])
	if _confirm_exchange_btn != null:
		_confirm_exchange_btn.disabled = (_exchange_selected.size() != _exchange_keep_count)


func _show_game_over(state: Dictionary, local_id: String, name_lookup: Dictionary) -> void:
	var key: String = "over|%s" % str(state.get("winner_id", ""))
	if _active_mode == "gameover" and _last_lose_key == key and visible:
		return
	_last_lose_key = key
	_active_mode = "gameover"
	_modal_timer_active = false
	_timer_row.visible = false
	_clear_dynamic_rows()
	_dialog_panel.custom_minimum_size = Vector2(620.0, 380.0)
	_scrim.color = Color(0.03, 0.04, 0.06, 0.76)

	var winner_id: String = str(state.get("winner_id", ""))
	var is_victory: bool = (winner_id == local_id)
	_vignette_bg.visible = false

	_desc_lbl.visible = true
	_title_lbl.text = CoupLocale.t("you_win" if is_victory else "match_over")
	var w_name: String = str(name_lookup.get(winner_id, winner_id))
	_desc_lbl.text = CoupLocale.t("won_in_turns", [w_name, int(state.get("turn_number", 0))])
	_sub_lbl.visible = true
	_sub_lbl.text = CoupLocale.t("final_standings")

	var rank_box: VBoxContainer = VBoxContainer.new()
	rank_box.add_theme_constant_override("separation", 6)
	var placements: Array = state.get("placements", []) as Array
	for r_i: int in range(placements.size()):
		var pid: String = str(placements[r_i])
		var row_lbl: Label = Label.new()
		row_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var mark: String = " (%s)" % CoupLocale.t("you") if pid == local_id else ""
		row_lbl.text = "#%d  %s%s" % [r_i + 1, str(name_lookup.get(pid, pid)), mark]
		MedievalTheme.style_label(row_lbl, 19 if r_i == 0 else 15, MedievalTheme.COL_GOLD if r_i == 0 else MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)
		rank_box.add_child(row_lbl)
	_cards_row.add_child(rank_box)

	var rec_lbl: Label = Label.new()
	rec_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rec_lbl.text = CoupLocale.format_career_record()
	MedievalTheme.style_label(rec_lbl, 13, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
	rank_box.add_child(rec_lbl)

	var replay_btn: Button = Button.new()
	replay_btn.text = CoupLocale.t("play_again")
	replay_btn.custom_minimum_size = Vector2(190.0, 50.0)
	MedievalTheme.style_button(replay_btn, "amber", 20, true)
	replay_btn.pressed.connect(func() -> void:
		if _modal_submitted:
			return
		_disable_action_inputs()
		hide_modal()
		play_again_requested.emit()
	)
	_footer_row.add_child(replay_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = CoupLocale.t("main_menu")
	menu_btn.custom_minimum_size = Vector2(160.0, 48.0)
	MedievalTheme.style_button(menu_btn, "slate", 18)
	menu_btn.pressed.connect(func() -> void:
		if _modal_submitted:
			return
		_disable_action_inputs()
		hide_modal()
		quit_to_menu_requested.emit()
	)
	_footer_row.add_child(menu_btn)

	_open_animated()
	replay_btn.grab_focus()


func _open_animated() -> void:
	if visible:
		return
	visible = true
	if _audio != null and _active_mode != "gameover":
		_audio.play_sfx("modal_open")
	_dialog_panel.pivot_offset = _dialog_panel.size * 0.5
	_dialog_panel.scale = Vector2(0.88, 0.88)
	_dialog_panel.modulate.a = 0.0
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_dialog_panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_dialog_panel, "modulate:a", 1.0, 0.14)


func _clear_dynamic_rows() -> void:
	_modal_submitted = false
	for box: Node in [_cards_row, _buttons_row, _footer_row]:
		var children: Array = box.get_children()
		for c: Node in children:
			box.remove_child(c)
			c.queue_free()


func _extract_queue_id(entry: Variant) -> String:
	if entry is Dictionary:
		return str((entry as Dictionary).get("player_id", ""))
	return str(entry)
