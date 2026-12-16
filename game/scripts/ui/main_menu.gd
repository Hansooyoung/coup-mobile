class_name MainMenuScreen
extends Control

## Medieval Main Menu with compact profile card (opens Settings for Language/Name/Avatar/Audio), Solo AI, and LAN entry.

signal solo_start_requested(player_name: String, avatar_key: String, total_players: int, bot_mode: String)
signal lan_lobby_requested(player_name: String, avatar_key: String)
signal rules_requested()
signal settings_requested()

@onready var _clouds_a: TextureRect = $CloudsLayer/CloudsA
@onready var _clouds_b: TextureRect = $CloudsLayer/CloudsB
@onready var _wordmark: TextureRect = $SafeMargin/Columns/LeftCol/Wordmark
@onready var _subtitle_panel: PanelContainer = $SafeMargin/Columns/LeftCol/SubtitleBanner
@onready var _subtitle_lbl: Label = $SafeMargin/Columns/LeftCol/SubtitleBanner/SubtitleLabel
@onready var _profile_panel: PanelContainer = $SafeMargin/Columns/LeftCol/ProfileCard
@onready var _avatar_preview: TextureRect = $SafeMargin/Columns/LeftCol/ProfileCard/HBox/AvatarPreview
@onready var _profile_name_lbl: Label = $SafeMargin/Columns/LeftCol/ProfileCard/HBox/InfoCol/ProfileNameLabel
@onready var _profile_meta_lbl: Label = $SafeMargin/Columns/LeftCol/ProfileCard/HBox/InfoCol/ProfileMetaLabel
@onready var _profile_settings_btn: Button = $SafeMargin/Columns/LeftCol/ProfileCard/HBox/ProfileSettingsButton

@onready var _play_panel: PanelContainer = $SafeMargin/Columns/RightCol/PlayPanel
@onready var _header_players_lbl: Label = $SafeMargin/Columns/RightCol/PlayPanel/VBox/HeaderCourtSize
@onready var _count_row: HBoxContainer = $SafeMargin/Columns/RightCol/PlayPanel/VBox/CountRow
@onready var _header_bot_lbl: Label = $SafeMargin/Columns/RightCol/PlayPanel/VBox/HeaderBotStyle
@onready var _bot_row: HBoxContainer = $SafeMargin/Columns/RightCol/PlayPanel/VBox/BotStyleRow
@onready var _solo_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/SoloButton
@onready var _lan_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/LanButton
@onready var _rules_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/UtilRow/RulesButton
@onready var _settings_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/UtilRow/SettingsButton

var _audio_ctrl: AudioController
var _selected_count: int = 4
var _selected_bot_mode: String = "mixed"

var _count_btns: Dictionary = {}
var _bot_btns: Dictionary = {}
var _bob_time: float = 0.0
var _styled_count: int = -1
var _styled_bot_mode: String = ""


func _ready() -> void:
	CoupLocale.ensure_loaded()
	if theme == null:
		theme = MedievalTheme.build_global_theme()
	UiLayoutHelper.attach_safe_area($SafeMargin as MarginContainer, 44, 30, 44, 30)

	$BgRect.visible = false
	_clouds_a.visible = false
	_clouds_b.visible = false
	_wordmark.texture = MedievalTheme.get_tex("res://assets/branding/wordmark.png")

	_subtitle_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	MedievalTheme.style_label(_subtitle_lbl, 15, Color("#A8B2C1"), MedievalTheme.FONT_UI_MED_PATH)

	_profile_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 20.0, 16.0))
	_play_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 24.0, 20.0))

	MedievalTheme.style_label(_profile_name_lbl, 18, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	MedievalTheme.style_label(_profile_meta_lbl, 14, MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_MED_PATH)

	for lbl_node: Node in find_children("*Header*", "Label", true, false):
		var lbl: Label = lbl_node as Label
		MedievalTheme.style_label(lbl, 16, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)

	_build_count_buttons()
	_build_bot_style_buttons()

	MedievalTheme.style_button(_profile_settings_btn, "slate", 15, false, true, 16)
	_profile_settings_btn.icon = MedievalTheme.get_ui_icon("settings")
	_profile_settings_btn.expand_icon = true

	MedievalTheme.style_button(_solo_btn, "crimson", 20, false)
	MedievalTheme.style_button(_lan_btn, "slate", 18, false)
	_lan_btn.icon = MedievalTheme.get_ui_icon("lan")
	_lan_btn.expand_icon = true

	MedievalTheme.style_button(_rules_btn, "parchment", 16, false, true, 16)
	_rules_btn.icon = MedievalTheme.get_ui_icon("help")
	_rules_btn.expand_icon = true

	MedievalTheme.style_button(_settings_btn, "slate", 16, false, true, 16)
	_settings_btn.icon = MedievalTheme.get_ui_icon("settings")
	_settings_btn.expand_icon = true

	_solo_btn.pressed.connect(_on_solo_pressed)
	_lan_btn.pressed.connect(_on_lan_pressed)
	_rules_btn.pressed.connect(func() -> void:
		_play_click()
		rules_requested.emit()
	)
	_settings_btn.pressed.connect(func() -> void:
		_play_click()
		settings_requested.emit()
	)
	_profile_settings_btn.pressed.connect(func() -> void:
		_play_click()
		settings_requested.emit()
	)

	CoupLocale.register_listener(_apply_locale_and_profile)
	_apply_locale_and_profile()
	_refresh_selection_visuals()
	_solo_btn.grab_focus()


func _exit_tree() -> void:
	CoupLocale.unregister_listener(_apply_locale_and_profile)


func _process(delta: float) -> void:
	if not visible:
		return
	var dt: float = minf(delta, 0.05)
	_bob_time += dt * 1.4
	if _wordmark.pivot_offset != _wordmark.size * 0.5:
		_wordmark.pivot_offset = _wordmark.size * 0.5
	var s: float = 1.0 + 0.012 * sin(_bob_time)
	_wordmark.scale = Vector2(s, s)


func bind_audio(audio_ctrl: AudioController) -> void:
	_audio_ctrl = audio_ctrl


func _apply_locale_and_profile() -> void:
	if not is_inside_tree():
		return
	var av_key: String = CoupLocale.get_avatar_key()
	var loc_key: String = CoupLocale.get_locale()
	_subtitle_lbl.text = CoupLocale.t("tagline")
	_avatar_preview.texture = MedievalTheme.get_avatar_texture(av_key, false, 0)
	_profile_name_lbl.text = CoupLocale.get_player_name()
	_profile_meta_lbl.text = "%s  •  %s" % [
		CoupLocale.avatar_label(av_key),
		CoupLocale.t("lang_badge_id" if loc_key == "id" else "lang_badge_en"),
	]
	_profile_settings_btn.text = CoupLocale.t("edit")
	_header_players_lbl.text = CoupLocale.t("players")
	_header_bot_lbl.text = CoupLocale.t("ai_difficulty")
	_solo_btn.text = CoupLocale.t("play_solo")
	_lan_btn.text = CoupLocale.t("multiplayer_lan")
	_rules_btn.text = CoupLocale.t("rules")
	_settings_btn.text = CoupLocale.t("settings")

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
		btn.custom_minimum_size = Vector2(56.0, 48.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			_play_click()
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
			_play_click()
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
			MedievalTheme.style_button(_count_btns[_selected_count] as Button, "crimson", 16, false)
		if _styled_count < 0:
			for count: Variant in _count_btns.keys():
				if int(count) != _selected_count:
					MedievalTheme.style_button(_count_btns[count] as Button, "slate", 16, false)
		_styled_count = _selected_count

	if _styled_bot_mode != _selected_bot_mode:
		if _bot_btns.has(_styled_bot_mode):
			MedievalTheme.style_button(_bot_btns[_styled_bot_mode] as Button, "slate", 14, false, false, 48)
		if _bot_btns.has(_selected_bot_mode):
			MedievalTheme.style_button(_bot_btns[_selected_bot_mode] as Button, "crimson", 14, false, false, 48)
		if _styled_bot_mode.is_empty():
			for mode_key: Variant in _bot_btns.keys():
				if str(mode_key) != _selected_bot_mode:
					MedievalTheme.style_button(_bot_btns[mode_key] as Button, "slate", 14, false, false, 48)
		_styled_bot_mode = _selected_bot_mode


func _on_solo_pressed() -> void:
	_play_click()
	solo_start_requested.emit(CoupLocale.get_player_name(), CoupLocale.get_avatar_key(), _selected_count, _selected_bot_mode)


func _on_lan_pressed() -> void:
	_play_click()
	lan_lobby_requested.emit(CoupLocale.get_player_name(), CoupLocale.get_avatar_key())


func _play_click() -> void:
	if _audio_ctrl != null:
		_audio_ctrl.play_sfx("click")
