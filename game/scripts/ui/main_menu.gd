class_name MainMenuScreen
extends Control

## Medieval Main Menu (Landscape 1280x720) with drifting clouds, avatar picker, Solo AI setup (2-6 players), and LAN Multiplayer entry.

signal solo_start_requested(player_name: String, avatar_key: String, total_players: int, bot_mode: String)
signal lan_lobby_requested(player_name: String, avatar_key: String)
signal rules_requested()

@onready var _clouds_a: TextureRect = $CloudsLayer/CloudsA
@onready var _clouds_b: TextureRect = $CloudsLayer/CloudsB
@onready var _wordmark: TextureRect = $SafeMargin/Columns/LeftCol/Wordmark
@onready var _subtitle_panel: PanelContainer = $SafeMargin/Columns/LeftCol/SubtitleBanner
@onready var _subtitle_lbl: Label = $SafeMargin/Columns/LeftCol/SubtitleBanner/SubtitleLabel
@onready var _identity_panel: PanelContainer = $SafeMargin/Columns/LeftCol/IdentityPanel
@onready var _name_input: LineEdit = $SafeMargin/Columns/LeftCol/IdentityPanel/VBox/NameRow/NameInput
@onready var _avatar_row: HBoxContainer = $SafeMargin/Columns/LeftCol/IdentityPanel/VBox/AvatarRow

@onready var _play_panel: PanelContainer = $SafeMargin/Columns/RightCol/PlayPanel
@onready var _count_row: HBoxContainer = $SafeMargin/Columns/RightCol/PlayPanel/VBox/CountRow
@onready var _bot_row: HBoxContainer = $SafeMargin/Columns/RightCol/PlayPanel/VBox/BotStyleRow
@onready var _solo_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/SoloButton
@onready var _lan_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/LanButton
@onready var _rules_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/UtilRow/RulesButton
@onready var _bgm_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/UtilRow/BgmButton
@onready var _sfx_btn: Button = $SafeMargin/Columns/RightCol/PlayPanel/VBox/UtilRow/SfxButton

var _audio_ctrl: AudioController
var _selected_avatar: String = "bard"
var _selected_count: int = 4
var _selected_bot_mode: String = "mixed"

var _avatar_btns: Dictionary = {}
var _count_btns: Dictionary = {}
var _bot_btns: Dictionary = {}
var _bob_time: float = 0.0


func _ready() -> void:
	theme = MedievalTheme.build_global_theme()
	UiLayoutHelper.attach_safe_area($SafeMargin as MarginContainer, 44, 30, 44, 30)

	$BgRect.visible = false
	_clouds_a.visible = false
	_clouds_b.visible = false
	_wordmark.texture = MedievalTheme.get_tex("res://assets/branding/wordmark.png")

	_subtitle_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	MedievalTheme.style_label(_subtitle_lbl, 15, Color("#A8B2C1"), MedievalTheme.FONT_UI_MED_PATH)

	_identity_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 24.0, 20.0))
	_play_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 24.0, 20.0))

	for lbl_node: Node in find_children("*Header*", "Label", true, false):
		var lbl: Label = lbl_node as Label
		MedievalTheme.style_label(lbl, 16, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_BOLD_PATH)

	_build_avatar_picker()
	_build_count_buttons()
	_build_bot_style_buttons()

	MedievalTheme.style_button(_solo_btn, "crimson", 20, false)
	MedievalTheme.style_button(_lan_btn, "slate", 18, false)
	_lan_btn.icon = MedievalTheme.get_ui_icon("lan")
	_lan_btn.expand_icon = true

	MedievalTheme.style_button(_rules_btn, "parchment", 16, false)
	_rules_btn.icon = MedievalTheme.get_ui_icon("help")
	_rules_btn.expand_icon = true

	MedievalTheme.style_button(_bgm_btn, "slate", 15, false)
	_bgm_btn.icon = MedievalTheme.get_ui_icon("music")
	_bgm_btn.expand_icon = true

	MedievalTheme.style_button(_sfx_btn, "slate", 15, false)
	_sfx_btn.icon = MedievalTheme.get_ui_icon("sound")
	_sfx_btn.expand_icon = true

	_solo_btn.pressed.connect(_on_solo_pressed)
	_lan_btn.pressed.connect(_on_lan_pressed)
	_rules_btn.pressed.connect(func() -> void:
		_play_click()
		rules_requested.emit()
	)
	_bgm_btn.pressed.connect(_on_toggle_bgm)
	_sfx_btn.pressed.connect(_on_toggle_sfx)

	_refresh_selection_visuals()
	_solo_btn.grab_focus()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_bob_time += dt * 1.4
	_wordmark.pivot_offset = _wordmark.size * 0.5
	var s: float = 1.0 + 0.012 * sin(_bob_time)
	_wordmark.scale = Vector2(s, s)


func bind_audio(audio_ctrl: AudioController) -> void:
	_audio_ctrl = audio_ctrl


func _build_avatar_picker() -> void:
	var labels: Dictionary = {
		"bard": "Bard",
		"knight": "Knight",
		"merchant": "Merchant",
		"alchemist": "Alchemist",
	}
	for av_key: String in MedievalTheme.HUMAN_AVATARS:
		var holder: VBoxContainer = VBoxContainer.new()
		holder.alignment = BoxContainer.ALIGNMENT_CENTER
		holder.add_theme_constant_override("separation", 8)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(68.0, 68.0)
		btn.icon = MedievalTheme.get_avatar_texture(av_key, false, 0)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.pressed.connect(func() -> void:
			_play_click()
			_selected_avatar = av_key
			_refresh_selection_visuals()
		)

		var cap: Label = Label.new()
		cap.text = str(labels.get(av_key, av_key.capitalize()))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		MedievalTheme.style_label(cap, 13, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_MED_PATH)

		holder.add_child(btn)
		holder.add_child(cap)
		_avatar_row.add_child(holder)
		_avatar_btns[av_key] = btn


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
		["mixed", "Mixed"],
		["easy", "Easy"],
		["normal", "Normal"],
		["hard", "Hard"],
	]
	for pair: Array in modes:
		var mode_key: String = str(pair[0])
		var mode_lbl: String = str(pair[1])
		var btn: Button = Button.new()
		btn.text = mode_lbl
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
	for av_key: Variant in _avatar_btns.keys():
		var btn: Button = _avatar_btns[av_key] as Button
		var active: bool = str(av_key) == _selected_avatar
		MedievalTheme.style_button(btn, "crimson" if active else "slate", 14, false, false, 48)

	for count: Variant in _count_btns.keys():
		var btn: Button = _count_btns[count] as Button
		var active: bool = int(count) == _selected_count
		MedievalTheme.style_button(btn, "crimson" if active else "slate", 16, false)

	for mode_key: Variant in _bot_btns.keys():
		var btn: Button = _bot_btns[mode_key] as Button
		var active: bool = str(mode_key) == _selected_bot_mode
		MedievalTheme.style_button(btn, "crimson" if active else "slate", 14, false, false, 48)


func _player_name_clean() -> String:
	var raw: String = _name_input.text.strip_edges()
	return raw if not raw.is_empty() else "Player"


func _on_solo_pressed() -> void:
	_play_click()
	solo_start_requested.emit(_player_name_clean(), _selected_avatar, _selected_count, _selected_bot_mode)


func _on_lan_pressed() -> void:
	_play_click()
	lan_lobby_requested.emit(_player_name_clean(), _selected_avatar)


func _on_toggle_bgm() -> void:
	_play_click()
	if _audio_ctrl != null:
		var muted: bool = _audio_ctrl.toggle_bgm_mute()
		_bgm_btn.text = "Music Off" if muted else "Music On"


func _on_toggle_sfx() -> void:
	if _audio_ctrl != null:
		var muted: bool = _audio_ctrl.toggle_sfx_mute()
		_sfx_btn.text = "Sound Off" if muted else "Sound On"
		if not muted:
			_audio_ctrl.play_sfx("click")


func _play_click() -> void:
	if _audio_ctrl != null:
		_audio_ctrl.play_sfx("click")
