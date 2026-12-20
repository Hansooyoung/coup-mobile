class_name GameTableScreen
extends Control

## Landscape 1280x720 Medieval Coup arena hosting 2-6 player horseshoe layout, pot/timer center, fanned local hand, action dock, bot stepping, and animations.

signal exit_match_requested()
signal rules_requested()
signal settings_requested()

const BANNER_SHADER_PATH: String = "res://shaders/banner_sway.gdshader"
const INTERRUPT_TIMEOUT_SEC: float = 12.0
const ACTION_TIMEOUT_SEC: float = 23.0

@onready var _table_root: Control = $TableShakeRoot
@onready var _table_surface: TableSurface = $TableShakeRoot/TableSurface
@onready var _safe_margin: MarginContainer = $TableShakeRoot/SafeMargin
@onready var _hud_root: Control = $TableShakeRoot/SafeMargin/HudRoot
@onready var _opponents_layer: Control = $TableShakeRoot/SafeMargin/HudRoot/OpponentsLayer
@onready var _banner_panel: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/BannerScroll
@onready var _banner_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/BannerScroll/BannerLabel
@onready var _treasury_dish: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/PotRow/PotBox/TreasuryDish
@onready var _treasury_coins: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/PotRow/PotBox/TreasuryDish/TreasuryCoins
@onready var _treasury_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/PotRow/PotBox/TreasuryLabel
@onready var _deck_card: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/PotRow/DeckBox/DeckCard
@onready var _deck_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/PotRow/DeckBox/DeckCountLabel
@onready var _timer_bar: ProgressBar = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/InterruptTimerBar
@onready var _target_hint_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/CenterZone/TargetHintLabel
@onready var _hand_title_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/HandTitleLabel

@onready var _exit_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/ExitButton
@onready var _rules_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/RulesButton
@onready var _settings_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/SettingsButton
@onready var _speed_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/SpeedButton
@onready var _ledger_toggle_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/LedgerButton
@onready var _emote_toggle_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/EmoteButton
@onready var _chat_toggle_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/ChatButton
@onready var _turn_badge: Label = $TableShakeRoot/SafeMargin/HudRoot/TopUtilBar/TurnBadge

@onready var _local_cards_box: Control = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/CardsAnchor
@onready var _local_stats_panel: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel
@onready var _local_avatar_box: Control = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/AvatarRow
@onready var _local_avatar_tex: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/AvatarRow/AvatarIcon
@onready var _local_avatar_frame: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/AvatarRow/AvatarFrame
@onready var _local_name_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/NameLabel
@onready var _coin_pouch_tex: TextureRect = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/CoinRow/CoinPouch
@onready var _local_coins_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/LeftHandArea/LocalStatsPanel/VBox/CoinRow/CoinsLabel

@onready var _actions_panel: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel
@onready var _chronicle_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel/VBox/HeaderRow/ChronicleLabel
@onready var _turn_timer_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel/VBox/HeaderRow/TurnTimerLabel
@onready var _action_timer_bar: ProgressBar = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel/VBox/ActionTimerBar
@onready var _row_general: HBoxContainer = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel/VBox/RowGeneral
@onready var _row_roles: HBoxContainer = $TableShakeRoot/SafeMargin/HudRoot/BottomDock/ActionsPanel/VBox/RowRoles
@onready var _emote_popover: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/EmotePopover
@onready var _emote_title_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/EmotePopover/VBox/EmoteTitle
@onready var _emote_grid: GridContainer = $TableShakeRoot/SafeMargin/HudRoot/EmotePopover/VBox/EmoteGrid
@onready var _chat_drawer: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer
@onready var _chat_title_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer/VBox/TopRow/ChatTitle
@onready var _close_chat_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer/VBox/TopRow/CloseChatButton
@onready var _chat_log: RichTextLabel = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer/VBox/ChatScroll/ChatLog
@onready var _chat_input: LineEdit = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer/VBox/InputRow/ChatInput
@onready var _send_chat_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/ChatDrawer/VBox/InputRow/SendButton
@onready var _ledger_drawer: PanelContainer = $TableShakeRoot/SafeMargin/HudRoot/LedgerDrawer
@onready var _ledger_title_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/LedgerDrawer/VBox/TopRow/LedgerTitle
@onready var _close_ledger_btn: Button = $TableShakeRoot/SafeMargin/HudRoot/LedgerDrawer/VBox/TopRow/CloseLedgerButton
@onready var _ledger_dead_lbl: Label = $TableShakeRoot/SafeMargin/HudRoot/LedgerDrawer/VBox/DeadRolesLabel
@onready var _ledger_log: RichTextLabel = $TableShakeRoot/SafeMargin/HudRoot/LedgerDrawer/VBox/LedgerScroll/LedgerLog

@onready var _animator: TableAnimator = $AnimatorLayer

var _seat_scene: PackedScene = preload("res://scenes/ui/seat_plate.tscn")
var _card_scene: PackedScene = preload("res://scenes/ui/card_view.tscn")

var _net: CoupNetwork
var _audio: AudioController
var _modals: ModalsController
var _local_avatar_key: String = "bard"

var _seat_plates: Dictionary = {}
var _local_card_views: Array[CardView] = []
var _action_buttons: Dictionary = {}
var _cancel_target_btn: Button

var _current_state: Dictionary = {}
var _pending_target_action: int = -1
var _last_state_version: int = -1
var _last_banner_text: String = ""
var _last_local_cards_sig: String = ""
var _bot_timer: Timer
var _bot_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _interrupt_remaining: float = 0.0
var _interrupt_active: bool = false
var _interrupt_started_ver: int = -1
var _interrupt_auto_passed_ver: int = -1
var _action_timer_active: bool = false
var _action_remaining: float = 0.0
var _action_started_ver: int = -1
var _action_auto_sent_ver: int = -1
var _last_turn_chime_ver: int = -1
var _last_warn_tick_sec: int = -1
var _prev_local_coins: int = -1
var _was_local_turn: bool = false
var _unread_chat_count: int = 0
var _bot_chat_timer: Timer
var _bot_speed_mult: float = 1.0
var _bg_paused: bool = false
var _last_timer_sec: int = -1
var _last_timer_danger: int = -1
var _last_ledger_sig: String = ""
var _action_submitted_ver: int = -1
var _has_real_chat: bool = false
var _emote_btns: Array[Array] = []
var _recorded_game_over: bool = false


static func get_opponent_seat_rects(opp_count: int, safe_size: Vector2 = Vector2(1224.0, 672.0)) -> Array[Rect2]:
	return UiLayoutHelper.compute_opponent_seat_rects(opp_count, safe_size)


func _ready() -> void:
	if theme == null:
		theme = MedievalTheme.build_global_theme()
	_bot_rng.randomize()
	UiLayoutHelper.attach_safe_area(_safe_margin, 28, 24, 28, 24)
	_hud_root.resized.connect(_relayout_seats)

	_treasury_dish.texture = MedievalTheme.get_tex("res://assets/arena/treasury_dish.png")
	_treasury_coins.texture = MedievalTheme.get_tex("res://assets/ui/coins/coin_stack_10.png")
	_deck_card.texture = MedievalTheme.get_tex("res://assets/cards/png/card_back.png")
	_coin_pouch_tex.texture = MedievalTheme.get_tex("res://assets/ui/coins/coin_pouch.png")

	_banner_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("banner", 28.0, 9.0))

	MedievalTheme.style_progress_bar(_timer_bar, MedievalTheme.COL_CRIMSON)
	_timer_bar.max_value = INTERRUPT_TIMEOUT_SEC
	_timer_bar.step = 0.05
	_timer_bar.visible = false

	MedievalTheme.style_progress_bar(_action_timer_bar, MedievalTheme.COL_MINT)
	_action_timer_bar.max_value = ACTION_TIMEOUT_SEC
	_action_timer_bar.step = 0.05
	_action_timer_bar.visible = false

	MedievalTheme.style_label(_banner_lbl, 19, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	MedievalTheme.style_label(_treasury_lbl, 14, MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_BOLD_PATH, 0, true)
	MedievalTheme.style_label(_deck_lbl, 14, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH, 0, true)
	MedievalTheme.style_label(_hand_title_lbl, 13, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	MedievalTheme.style_label(_turn_badge, 16, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH)
	_turn_badge.add_theme_stylebox_override("normal", MedievalTheme.make_pill_box(Color("#121720"), Color(MedievalTheme.COL_GOLD.r, MedievalTheme.COL_GOLD.g, MedievalTheme.COL_GOLD.b, 0.72), 2, 10, 12.0, 4.0))
	MedievalTheme.style_label(_target_hint_lbl, 18, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_DISPLAY_PATH, 2, true)

	_local_stats_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 16.0, 12.0))
	_actions_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 22.0, 16.0))

	MedievalTheme.style_label(_local_name_lbl, 17, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_DISPLAY_PATH)
	MedievalTheme.style_label(_local_coins_lbl, 24, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	MedievalTheme.style_label(_chronicle_lbl, 14, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
	MedievalTheme.style_label(_turn_timer_lbl, 15, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH)

	_style_top_buttons()
	_build_local_cards()
	_build_action_buttons()
	_build_social_bar_and_chat()

	_bot_timer = Timer.new()
	_bot_timer.one_shot = true
	_bot_timer.timeout.connect(_on_bot_timer_timeout)
	add_child(_bot_timer)

	_bot_chat_timer = Timer.new()
	_bot_chat_timer.one_shot = true
	add_child(_bot_chat_timer)
	CoupLocale.register_listener(_apply_locale_texts)
	_apply_locale_texts()
	_rules_btn.grab_focus()


func _exit_tree() -> void:
	cleanup_before_exit()
	CoupLocale.unregister_listener(_apply_locale_texts)


func cleanup_before_exit() -> void:
	if _bot_timer != null:
		_bot_timer.stop()
	if _bot_chat_timer != null:
		_bot_chat_timer.stop()
	if _net != null:
		if _net.state_received.is_connected(_on_state_received):
			_net.state_received.disconnect(_on_state_received)
		if _net.action_rejected.is_connected(_on_action_rejected):
			_net.action_rejected.disconnect(_on_action_rejected)
		if _net.chat_message_received.is_connected(_on_chat_message_received):
			_net.chat_message_received.disconnect(_on_chat_message_received)
		if _net.host_disconnected.is_connected(_on_host_disconnected):
			_net.host_disconnected.disconnect(_on_host_disconnected)
	if _modals != null:
		if _modals.pass_chosen.is_connected(_on_modal_pass):
			_modals.pass_chosen.disconnect(_on_modal_pass)
		if _modals.challenge_chosen.is_connected(_on_modal_challenge):
			_modals.challenge_chosen.disconnect(_on_modal_challenge)
		if _modals.block_chosen.is_connected(_on_modal_block):
			_modals.block_chosen.disconnect(_on_modal_block)
		if _modals.lose_card_chosen.is_connected(_on_modal_lose_card):
			_modals.lose_card_chosen.disconnect(_on_modal_lose_card)
		if _modals.exchange_chosen.is_connected(_on_modal_exchange):
			_modals.exchange_chosen.disconnect(_on_modal_exchange)
		if _modals.settings_closed.is_connected(_on_modals_settings_closed):
			_modals.settings_closed.disconnect(_on_modals_settings_closed)


func set_background_paused(paused: bool) -> void:
	_bg_paused = paused
	if _bot_timer != null:
		_bot_timer.paused = paused
	if _bot_chat_timer != null:
		_bot_chat_timer.paused = paused


func handle_back_action() -> bool:
	if _pending_target_action >= 0:
		_pending_target_action = -1
		_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
		_target_hint_lbl.visible = false
		_play_sfx("back")
		_render_state(_current_state)
		return true
	if _chat_drawer.visible:
		_set_drawer_visible(_chat_drawer, false, true)
		return true
	if _ledger_drawer.visible:
		_set_drawer_visible(_ledger_drawer, false, true)
		return true
	if _emote_popover.visible:
		_set_drawer_visible(_emote_popover, false, true)
		return true
	return false


func _apply_locale_texts() -> void:
	if not is_inside_tree():
		return
	_exit_btn.text = CoupLocale.t("exit")
	_rules_btn.text = CoupLocale.t("rules")
	_settings_btn.text = CoupLocale.t("settings")
	_ledger_toggle_btn.text = CoupLocale.t("history")
	_emote_toggle_btn.text = CoupLocale.t("emote")
	if _unread_chat_count > 0:
		_chat_toggle_btn.text = CoupLocale.t("chat_unread", [_unread_chat_count])
	else:
		_chat_toggle_btn.text = CoupLocale.t("chat")
	_treasury_lbl.text = CoupLocale.t("treasury")
	var lp_alive: bool = true
	if not _current_state.is_empty() and _net != null:
		var lid: String = _net.get_local_player_id()
		for pv: Variant in (_current_state.get("players", []) as Array):
			if pv is Dictionary and str((pv as Dictionary).get("id", "")) == lid:
				lp_alive = bool((pv as Dictionary).get("alive", true))
				break
	_hand_title_lbl.text = CoupLocale.t("your_hand" if lp_alive else "spectating_hand")
	_chat_title_lbl.text = CoupLocale.t("table_chat")
	_chat_input.placeholder_text = CoupLocale.t("chat_ph")
	_send_chat_btn.text = CoupLocale.t("send")
	_close_chat_btn.text = CoupLocale.t("close")
	_ledger_title_lbl.text = CoupLocale.t("claim_history")
	_close_ledger_btn.text = CoupLocale.t("close")
	_cancel_target_btn.text = CoupLocale.t("cancel")

	var action_keys: Dictionary = {
		CoupTypes.ActionType.INCOME: "act_income",
		CoupTypes.ActionType.FOREIGN_AID: "act_foreign_aid",
		CoupTypes.ActionType.COUP: "act_coup",
		CoupTypes.ActionType.TAX: "act_tax",
		CoupTypes.ActionType.ASSASSINATE: "act_assassinate",
		CoupTypes.ActionType.STEAL: "act_steal",
		CoupTypes.ActionType.EXCHANGE: "act_exchange",
	}
	for act_var: Variant in _action_buttons.keys():
		var act_id: int = int(act_var)
		var ab: Button = _action_buttons[act_var] as Button
		if ab != null and action_keys.has(act_id):
			ab.text = CoupLocale.t(str(action_keys[act_id]))

	_last_banner_text = ""
	_last_local_cards_sig = ""
	_last_ledger_sig = ""
	for pair: Array in _emote_btns:
		var eb: Button = pair[0] as Button
		if is_instance_valid(eb):
			eb.text = CoupLocale.t(str(pair[1]))
	if _pending_target_action >= 0:
		_target_hint_lbl.text = CoupLocale.t("target_hint", [CoupLocale.action_name(_pending_target_action)])
	if not _has_real_chat and _chat_log != null:
		_chat_log.clear()
		_chat_log.append_text("[color=#9EA7B5]%s[/color]\n" % CoupLocale.t("chat_intro"))
	if not _current_state.is_empty():
		_render_state(_current_state)
	else:
		_turn_badge.text = CoupLocale.t("turn_n", [1])
		_deck_lbl.text = CoupLocale.t("deck_n", [7])
		_banner_lbl.text = CoupLocale.t("match_ready")
		_chronicle_lbl.text = CoupLocale.t("match_started")
		_ledger_dead_lbl.text = CoupLocale.t("dead_cards_prefix") + CoupLocale.t("dead_none")


func _process(delta: float) -> void:
	if not visible or _bg_paused:
		return
	var kb_h: int = DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	if _chat_drawer.visible and _chat_input.has_focus() and kb_h > 0:
		var shift_y: float = -minf(float(kb_h) * 0.45, 220.0)
		_chat_drawer.offset_top = -125.0 + shift_y
		_chat_drawer.offset_bottom = 125.0 + shift_y
	elif _chat_drawer.offset_top != -125.0:
		_chat_drawer.offset_top = -125.0
		_chat_drawer.offset_bottom = 125.0

	var dt: float = minf(delta, 0.25)
	if _interrupt_active:
		_interrupt_remaining = maxf(0.0, _interrupt_remaining - dt)
		_timer_bar.value = _interrupt_remaining
		var rsec: int = ceili(_interrupt_remaining)
		if rsec != _last_timer_sec:
			_last_timer_sec = rsec
			_turn_timer_lbl.text = "%ds" % rsec
		if _interrupt_remaining <= 3.0 and _interrupt_remaining > 0.0:
			if rsec != _last_warn_tick_sec:
				_last_warn_tick_sec = rsec
				if _audio != null:
					_audio.play_sfx("timer_tick")
			var blink: float = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.015)
			_timer_bar.modulate = Color(1.0, blink, blink, 1.0)
			if _last_timer_danger != 1:
				_last_timer_danger = 1
				_turn_timer_lbl.add_theme_color_override("font_color", MedievalTheme.COL_DANGER_TEXT)
		else:
			_last_warn_tick_sec = -1
			_timer_bar.modulate = Color.WHITE
			if _last_timer_danger != 0:
				_last_timer_danger = 0
				_turn_timer_lbl.add_theme_color_override("font_color", MedievalTheme.COL_GOLD)

		if _interrupt_remaining <= 0.0:
			var ver: int = int(_current_state.get("state_version", -1))
			if _interrupt_auto_passed_ver != ver:
				_interrupt_auto_passed_ver = ver
				_interrupt_active = false
				if _net != null:
					_net.send_pass_reaction()
	elif _action_timer_active:
		_action_remaining = maxf(0.0, _action_remaining - dt)
		_action_timer_bar.value = _action_remaining
		var asec: int = ceili(_action_remaining)
		if asec != _last_timer_sec:
			_last_timer_sec = asec
			_turn_timer_lbl.text = "%ds" % asec
		if _action_remaining <= 3.0 and _action_remaining > 0.0:
			if asec != _last_warn_tick_sec:
				_last_warn_tick_sec = asec
				if _audio != null:
					_audio.play_sfx("timer_tick")
			var ablink: float = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.015)
			_action_timer_bar.modulate = Color(1.0, ablink, ablink, 1.0)
			if _last_timer_danger != 1:
				_last_timer_danger = 1
				_turn_timer_lbl.add_theme_color_override("font_color", MedievalTheme.COL_DANGER_TEXT)
		elif _action_remaining <= 8.0:
			_last_warn_tick_sec = -1
			_action_timer_bar.modulate = Color(1.0, 0.85, 0.45, 1.0)
			if _last_timer_danger != 3:
				_last_timer_danger = 3
				_turn_timer_lbl.add_theme_color_override("font_color", MedievalTheme.COL_GOLD)
		else:
			if _action_remaining > 3.0:
				_last_warn_tick_sec = -1
			_action_timer_bar.modulate = Color.WHITE
			if _last_timer_danger != 2:
				_last_timer_danger = 2
				_turn_timer_lbl.add_theme_color_override("font_color", MedievalTheme.COL_MINT_BRIGHT)

		if _action_remaining <= 0.0:
			var aver: int = int(_current_state.get("state_version", -1))
			if _action_auto_sent_ver != aver:
				_action_auto_sent_ver = aver
				_action_timer_active = false
				_send_timeout_action_fallback()


func bind_services(net: CoupNetwork, audio: AudioController, modals: ModalsController, avatar_key: String) -> void:
	_net = net
	_audio = audio
	_modals = modals
	if _modals != null:
		_modals.bind_audio(_audio)
	_local_avatar_key = avatar_key

	if not _net.state_received.is_connected(_on_state_received):
		_net.state_received.connect(_on_state_received)
	if not _net.action_rejected.is_connected(_on_action_rejected):
		_net.action_rejected.connect(_on_action_rejected)
	if not _net.chat_message_received.is_connected(_on_chat_message_received):
		_net.chat_message_received.connect(_on_chat_message_received)
	if not _net.host_disconnected.is_connected(_on_host_disconnected):
		_net.host_disconnected.connect(_on_host_disconnected)

	if not _modals.pass_chosen.is_connected(_on_modal_pass):
		_modals.pass_chosen.connect(_on_modal_pass)
		_modals.challenge_chosen.connect(_on_modal_challenge)
		_modals.block_chosen.connect(_on_modal_block)
		_modals.lose_card_chosen.connect(_on_modal_lose_card)
		_modals.exchange_chosen.connect(_on_modal_exchange)
		_modals.settings_closed.connect(_on_modals_settings_closed)

	_reset_match_visuals()
	var init_state: Dictionary = _net.get_local_state()
	if not init_state.is_empty():
		_on_state_received(init_state)


func _reset_match_visuals() -> void:
	_pending_target_action = -1
	_last_state_version = -1
	_last_banner_text = ""
	_last_local_cards_sig = ""
	_interrupt_active = false
	_interrupt_started_ver = -1
	_action_timer_active = false
	_last_turn_chime_ver = -1
	_last_warn_tick_sec = -1
	_last_timer_sec = -1
	_last_timer_danger = -1
	_last_ledger_sig = ""
	_recorded_game_over = false
	_action_submitted_ver = -1
	_has_real_chat = false
	_prev_local_coins = -1
	_was_local_turn = false
	_timer_bar.visible = false
	_action_timer_bar.visible = false
	_turn_timer_lbl.visible = false
	_target_hint_lbl.visible = false
	_emote_popover.visible = false
	_chat_drawer.visible = false
	_ledger_drawer.visible = false
	_unread_chat_count = 0
	if _ledger_log != null:
		_ledger_log.clear()
		_ledger_log.append_text("[color=#9EA7B5]%s[/color]\n" % CoupLocale.t("no_claims"))
	if _ledger_dead_lbl != null:
		_ledger_dead_lbl.text = CoupLocale.t("dead_cards_prefix") + CoupLocale.t("dead_none")
	if _chat_log != null:
		_chat_log.clear()
		_chat_log.append_text("[color=#9EA7B5]%s[/color]\n" % CoupLocale.t("chat_intro"))
	if _chat_toggle_btn != null:
		_chat_toggle_btn.text = CoupLocale.t("chat")
	_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
	for c: Node in _opponents_layer.get_children():
		c.queue_free()
	_seat_plates.clear()


func _style_top_buttons() -> void:
	MedievalTheme.style_button(_exit_btn, "slate", 15, false, true, 16)
	_exit_btn.icon = MedievalTheme.get_ui_icon("exit")
	_exit_btn.expand_icon = true
	_exit_btn.pressed.connect(func() -> void:
		_play_sfx("back")
		_bot_timer.stop()
		exit_match_requested.emit()
	)

	MedievalTheme.style_button(_rules_btn, "slate", 15, false, true, 16)
	_rules_btn.icon = MedievalTheme.get_ui_icon("help")
	_rules_btn.expand_icon = true
	_rules_btn.pressed.connect(func() -> void:
		_play_click()
		rules_requested.emit()
	)

	MedievalTheme.style_button(_settings_btn, "slate", 15, false, true, 16)
	_settings_btn.icon = MedievalTheme.get_ui_icon("settings")
	_settings_btn.expand_icon = true
	_settings_btn.pressed.connect(func() -> void:
		_play_click()
		settings_requested.emit()
	)


func _build_local_cards() -> void:
	for i: int in range(2):
		var cv: CardView = _card_scene.instantiate() as CardView
		cv.custom_minimum_size = Vector2(122.0, 174.0)
		cv.size = Vector2(122.0, 174.0)
		var rest_p: Vector2 = Vector2(float(i) * 130.0, 6.0)
		var rest_rot: float = -3.0 if i == 0 else 3.0
		cv.rest_local_pos = rest_p
		cv.rest_rotation_deg = rest_rot
		cv.position = rest_p
		cv.rotation_degrees = rest_rot
		cv.card_pressed.connect(_on_local_card_tapped)
		_local_cards_box.add_child(cv)
		cv.set_peekable(true)
		_local_card_views.append(cv)


func _on_local_card_tapped(card_idx: int) -> void:
	if card_idx < 0 or card_idx >= _local_card_views.size():
		return
	var cv: CardView = _local_card_views[card_idx]
	if not is_instance_valid(cv) or cv.current_role < 0:
		return
	_play_sfx("card_place")
	var pop: Tween = cv.create_tween()
	pop.tween_property(cv, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(cv, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var r_name: String = CoupTypes.get_role_name(cv.current_role)
	var summary: String = CoupLocale.t("role_summary_fmt", [r_name, CoupLocale.role_action(cv.current_role), CoupLocale.role_counter(cv.current_role)])
	_animator.push_toast(summary, "info")


func _build_action_buttons() -> void:
	var gen_specs: Array[Array] = [
		[CoupTypes.ActionType.INCOME, "Income (+1)", "slate"],
		[CoupTypes.ActionType.FOREIGN_AID, "Foreign Aid (+2)", "slate"],
		[CoupTypes.ActionType.COUP, "Coup (-7)", "crimson"],
	]
	for spec: Array in gen_specs:
		var act_id: int = int(spec[0])
		var btn: Button = _make_action_btn(act_id, str(spec[1]), str(spec[2]))
		_row_general.add_child(btn)

	_cancel_target_btn = Button.new()
	_cancel_target_btn.text = "Cancel"
	_cancel_target_btn.visible = false
	_cancel_target_btn.custom_minimum_size = Vector2(116.0, 62.0)
	MedievalTheme.style_button(_cancel_target_btn, "slate", 15)
	_cancel_target_btn.pressed.connect(func() -> void:
		_play_sfx("back")
		_pending_target_action = -1
		_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
		_target_hint_lbl.visible = false
		_render_state(_current_state)
	)
	_row_general.add_child(_cancel_target_btn)

	var role_specs: Array[Array] = [
		[CoupTypes.ActionType.TAX, "Tax (+3)\nDuke", "role_duke"],
		[CoupTypes.ActionType.ASSASSINATE, "Assassinate (-3)\nAssassin", "role_assassin"],
		[CoupTypes.ActionType.STEAL, "Steal (+2)\nCaptain", "role_captain"],
		[CoupTypes.ActionType.EXCHANGE, "Exchange\nAmbassador", "role_ambassador"],
	]
	for spec: Array in role_specs:
		var act_id: int = int(spec[0])
		var btn: Button = _make_action_btn(act_id, str(spec[1]), str(spec[2]))
		_row_roles.add_child(btn)


func _make_action_btn(act_id: int, label_text: String, variant: String) -> Button:
	var btn: Button = Button.new()
	btn.text = label_text
	btn.icon = MedievalTheme.get_action_icon(act_id)
	btn.expand_icon = true
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 62.0)
	MedievalTheme.style_button(btn, variant, 15, false, true, 22)
	btn.pressed.connect(func() -> void: _on_action_btn_pressed(act_id))
	_action_buttons[act_id] = btn
	return btn


func _on_state_received(state: Dictionary) -> void:
	if not is_inside_tree() or is_queued_for_deletion() or state.is_empty():
		return
	var ver: int = int(state.get("state_version", -1))
	var is_new_ver: bool = (ver != _last_state_version)
	_last_state_version = ver
	_current_state = state

	if is_new_ver:
		_pending_target_action = -1
		_action_submitted_ver = -1
		_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
		_target_hint_lbl.visible = false

	_render_state(state)

	if is_new_ver:
		_update_bgm_mood(state)
		_dispatch_state_events(state)
		_schedule_bot_if_needed(state)


func _render_state(state: Dictionary) -> void:
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	var players: Array = state.get("players", []) as Array
	if players.is_empty():
		return

	var name_lookup: Dictionary = {}
	var local_idx: int = -1
	var local_player: Dictionary = {}
	for i: int in range(players.size()):
		var p: Dictionary = players[i] as Dictionary
		var pid: String = str(p.get("id", ""))
		name_lookup[pid] = str(p.get("name", pid))
		if pid == local_id:
			local_idx = i
			local_player = p

	var opponents: Array[Dictionary] = []
	if local_idx >= 0:
		for offset: int in range(1, players.size()):
			var idx: int = (local_idx + offset) % players.size()
			opponents.append(players[idx] as Dictionary)
	else:
		for p_var: Variant in players:
			opponents.append(p_var as Dictionary)

	_ensure_seat_plates(opponents.size())
	var rects: Array[Rect2] = get_opponent_seat_rects(opponents.size(), _hud_root.size)
	var cur_pid: String = str(state.get("current_player_id", ""))
	var choosing_target: bool = (_pending_target_action >= 0)

	for i: int in range(opponents.size()):
		var opp: Dictionary = opponents[i]
		var opp_id: String = str(opp.get("id", ""))
		var plate: SeatPlate = _seat_plates.get(i) as SeatPlate
		if plate == null:
			continue
		plate.position = rects[i].position
		plate.size = rects[i].size
		var is_host_seat: bool = (opp_id == "p1")
		var selectable: bool = choosing_target and bool(opp.get("alive", true))
		if selectable and _pending_target_action == CoupTypes.ActionType.STEAL:
			selectable = int(opp.get("coins", 0)) >= 1
		var seat_idx_num: int = int(opp.get("seat_index", i))
		var av_key: String = str(opp.get("avatar_key", ""))
		if av_key.is_empty():
			av_key = MedievalTheme.HUMAN_AVATARS[seat_idx_num % MedievalTheme.HUMAN_AVATARS.size()]
		plate.update_from_player(opp, opp_id == cur_pid, is_host_seat, selectable, av_key)

	if not local_player.is_empty():
		_render_local_player(local_player, cur_pid == local_id)

	var deck_count: int = int(state.get("deck_count", 0))
	var turn_num: int = int(state.get("turn_number", 0))
	var phase_now: int = int(state.get("phase", 0))
	if phase_now == CoupTypes.Phase.GAME_OVER and not _recorded_game_over:
		_recorded_game_over = true
		CoupLocale.record_match_result(str(state.get("winner_id", "")) == local_id)
	_deck_lbl.text = CoupLocale.t("deck_n", [deck_count])
	_turn_badge.text = CoupLocale.t("turn_n", [turn_num])
	if _table_surface != null:
		_table_surface.set_tense_mode(
			phase_now == CoupTypes.Phase.ACTION_CHALLENGE
			or phase_now == CoupTypes.Phase.BLOCK
			or phase_now == CoupTypes.Phase.BLOCK_CHALLENGE
		)

	_update_banner_and_timer(state, local_id, name_lookup)
	_update_action_buttons(state, local_player, cur_pid == local_id)
	_update_chronicle(state, name_lookup)
	_update_claim_ledger(state, name_lookup)

	if _modals != null:
		_modals.sync_from_state(state, local_id, name_lookup)
		if _modals.visible:
			_set_drawer_visible(_emote_popover, false, false)
			_set_drawer_visible(_chat_drawer, false, false)
			_set_drawer_visible(_ledger_drawer, false, false)


func _relayout_seats() -> void:
	if _seat_plates.is_empty():
		return
	var rects: Array[Rect2] = get_opponent_seat_rects(_seat_plates.size(), _hud_root.size)
	for i: int in range(mini(_seat_plates.size(), rects.size())):
		var plate: SeatPlate = _seat_plates.get(i) as SeatPlate
		if plate != null:
			plate.position = rects[i].position
			plate.size = rects[i].size


func _ensure_seat_plates(opp_count: int) -> void:
	if _seat_plates.size() == opp_count:
		return
	for c: Node in _opponents_layer.get_children():
		c.queue_free()
	_seat_plates.clear()
	for i: int in range(opp_count):
		var plate: SeatPlate = _seat_scene.instantiate() as SeatPlate
		plate.seat_targeted.connect(_on_seat_targeted)
		_opponents_layer.add_child(plate)
		_seat_plates[i] = plate


func _render_local_player(lp: Dictionary, is_my_turn: bool) -> void:
	_local_name_lbl.text = str(lp.get("name", "You"))
	var coins: int = int(lp.get("coins", 0))
	_local_coins_lbl.text = str(coins)
	_coin_pouch_tex.texture = MedievalTheme.get_coin_texture(coins) if coins < 5 else MedievalTheme.get_tex("res://assets/ui/coins/coin_pouch.png")
	if _prev_local_coins >= 0 and coins != _prev_local_coins:
		var cdelta: int = coins - _prev_local_coins
		_local_coins_lbl.pivot_offset = _local_coins_lbl.size * 0.5
		_local_coins_lbl.scale = Vector2(1.25, 1.25)
		_local_coins_lbl.modulate = MedievalTheme.COL_GOLD if cdelta > 0 else MedievalTheme.COL_DANGER_TEXT
		var ctw: Tween = create_tween().set_parallel(true)
		ctw.tween_property(_local_coins_lbl, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		ctw.tween_property(_local_coins_lbl, "modulate", MedievalTheme.COL_GOLD, 0.35)
	_prev_local_coins = coins

	_local_avatar_tex.texture = MedievalTheme.get_avatar_texture(_local_avatar_key, false, 0)
	var alive: bool = bool(lp.get("alive", true))
	_hand_title_lbl.text = CoupLocale.t("your_hand" if alive else "spectating_hand")
	_hand_title_lbl.add_theme_color_override("font_color", MedievalTheme.COL_MUTED_LIGHT if alive else Color("#E58B94"))
	var active_turn: bool = is_my_turn and alive and int(_current_state.get("phase", 0)) == CoupTypes.Phase.ACTION
	var frame_state: String = "eliminated" if not alive else ("active" if is_my_turn else "normal")
	MedievalTheme.style_avatar_ring(_local_avatar_frame, _local_avatar_box, frame_state)
	if active_turn != _was_local_turn:
		_was_local_turn = active_turn
		var target_y: float = 26.0 if active_turn else 34.0
		var ltw: Tween = create_tween().set_parallel(true)
		ltw.tween_property(_local_cards_box, "position:y", target_y, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ltw.tween_property(_local_stats_panel, "modulate", Color(1.06, 1.09, 1.05, 1.0) if active_turn else Color.WHITE, 0.22)

	var cards: Array = lp.get("cards", []) as Array
	var sig_parts: Array[String] = []
	for i: int in range(mini(cards.size(), 2)):
		var c: Dictionary = cards[i] as Dictionary
		var r: int = int(c.get("role", -1))
		var rev: bool = bool(c.get("revealed", false))
		sig_parts.append("%d:%s" % [r, "1" if rev else "0"])
	var sig: String = "|".join(sig_parts)

	if sig != _last_local_cards_sig:
		var was_empty: bool = _last_local_cards_sig.is_empty()
		_last_local_cards_sig = sig
		for i: int in range(mini(cards.size(), 2)):
			var c: Dictionary = cards[i] as Dictionary
			var r: int = int(c.get("role", -1))
			var rev: bool = bool(c.get("revealed", false))
			var cv: CardView = _local_card_views[i]
			var prev_rev: bool = cv.is_revealed
			var prev_role: int = cv.current_role
			cv.configure(i, r, rev, true, false)
			var r_name: String = CoupTypes.get_role_name(r)
			var act_t: String = CoupLocale.role_action(r)
			var blk_t: String = CoupLocale.role_counter(r)
			cv.tooltip_text = CoupLocale.t("role_summary_fmt", [r_name, act_t, blk_t]) if r >= 0 else ""
			if was_empty:
				cv.position = cv.rest_local_pos
				cv.rotation_degrees = cv.rest_rotation_deg
				cv.scale = Vector2.ONE
				cv.modulate.a = 1.0
			elif rev and not prev_rev:
				cv.play_burn_slain()
			elif not rev and prev_role >= 0 and prev_role != r:
				cv.play_flip_reveal(r, Callable(), true)


func _update_banner_and_timer(state: Dictionary, local_id: String, name_lookup: Dictionary) -> void:
	var phase: int = int(state.get("phase", 0))
	var cur_pid: String = str(state.get("current_player_id", ""))
	var cur_name: String = str(name_lookup.get(cur_pid, cur_pid))
	var pending: Dictionary = state.get("pending", {}) as Dictionary

	var msg: String = ""
	match phase:
		CoupTypes.Phase.ACTION:
			if cur_pid == local_id:
				var local_coins_now: int = 0
				for pv: Variant in (state.get("players", []) as Array):
					if pv is Dictionary and str((pv as Dictionary).get("id", "")) == local_id:
						local_coins_now = int((pv as Dictionary).get("coins", 0))
						break
				msg = CoupLocale.t("your_turn_forced_coup" if local_coins_now >= CoupTypes.MANDATORY_COUP_COINS else "your_turn")
			else:
				msg = CoupLocale.t("waiting_for", [cur_name])
		CoupTypes.Phase.ACTION_CHALLENGE:
			var act_name: String = CoupLocale.action_name(int(pending.get("action", 0)))
			var actor_n: String = str(name_lookup.get(str(pending.get("actor_id", "")), CoupLocale.t("player_label")))
			msg = CoupLocale.t("decl_chal", [actor_n, act_name])
		CoupTypes.Phase.BLOCK:
			var act_name: String = CoupLocale.action_name(int(pending.get("action", 0)))
			var actor_n: String = str(name_lookup.get(str(pending.get("actor_id", "")), CoupLocale.t("player_label")))
			msg = CoupLocale.t("decl_blk", [actor_n, act_name])
		CoupTypes.Phase.BLOCK_CHALLENGE:
			var blk: Dictionary = pending.get("block", {}) as Dictionary
			var blocker_n: String = str(name_lookup.get(str(blk.get("blocker_id", "")), CoupLocale.t("player_label")))
			msg = CoupLocale.t("claim_blk_chal", [blocker_n])
		CoupTypes.Phase.LOSE_CARD:
			var q: Array = state.get("loss_queue", []) as Array
			var victim: String = str(name_lookup.get(str(q[0]), CoupLocale.t("player_label"))) if not q.is_empty() else CoupLocale.t("player_label")
			msg = CoupLocale.t("must_lose_card", [victim])
		CoupTypes.Phase.EXCHANGE:
			var actor_n: String = str(name_lookup.get(str(pending.get("actor_id", "")), CoupLocale.t("player_label")))
			msg = CoupLocale.t("exchanging", [actor_n])
		CoupTypes.Phase.GAME_OVER:
			var w_n: String = str(name_lookup.get(str(state.get("winner_id", "")), CoupLocale.t("player_label")))
			msg = CoupLocale.t("wins_game", [w_n])

	if msg != _last_banner_text:
		_last_banner_text = msg
		_animator.show_banner_unfurl(_banner_panel, _banner_lbl, msg)

	var in_interrupt: bool = (phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE)
	var eligible: Array = pending.get("eligible_responders", []) as Array
	var passed: Array = pending.get("passed_ids", []) as Array
	var needs_my_response: bool = in_interrupt and (local_id in eligible) and not (local_id in passed)

	var my_action_turn: bool = (phase == CoupTypes.Phase.ACTION and cur_pid == local_id)
	var cur_ver: int = int(state.get("state_version", -1))
	if needs_my_response:
		_action_timer_active = false
		_action_timer_bar.visible = false
		if not _interrupt_active or _interrupt_started_ver != cur_ver:
			_interrupt_started_ver = cur_ver
			_interrupt_active = true
			_interrupt_remaining = INTERRUPT_TIMEOUT_SEC
		_timer_bar.max_value = INTERRUPT_TIMEOUT_SEC
		_timer_bar.value = _interrupt_remaining
		_timer_bar.visible = true
		_turn_timer_lbl.visible = true
	elif my_action_turn:
		_interrupt_active = false
		_interrupt_started_ver = -1
		_timer_bar.visible = false
		if _last_turn_chime_ver != cur_ver:
			_last_turn_chime_ver = cur_ver
			if _audio != null:
				_audio.play_sfx("turn_chime")
		if not _action_timer_active or _action_started_ver != cur_ver:
			_action_started_ver = cur_ver
			_action_remaining = ACTION_TIMEOUT_SEC
			_action_timer_active = true
		_action_timer_bar.max_value = ACTION_TIMEOUT_SEC
		_action_timer_bar.value = _action_remaining
		_action_timer_bar.visible = true
		_turn_timer_lbl.visible = true
	else:
		_interrupt_active = false
		_interrupt_started_ver = -1
		_action_timer_active = false
		_action_started_ver = -1
		_timer_bar.visible = false
		_action_timer_bar.visible = false
		_turn_timer_lbl.visible = false


func _update_action_buttons(state: Dictionary, lp: Dictionary, is_my_turn: bool) -> void:
	var phase: int = int(state.get("phase", 0))
	var alive: bool = bool(lp.get("alive", true))
	_hand_title_lbl.text = CoupLocale.t("your_hand" if alive else "spectating_hand")
	_hand_title_lbl.add_theme_color_override("font_color", MedievalTheme.COL_MUTED_LIGHT if alive else Color("#E58B94"))
	var coins: int = int(lp.get("coins", 0))
	var local_id: String = str(lp.get("id", ""))
	var has_steal_target: bool = false
	for p_var: Variant in (state.get("players", []) as Array):
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) != local_id and bool(p.get("alive", false)) and int(p.get("coins", 0)) >= 1:
			has_steal_target = true
			break
	var cur_ver: int = int(state.get("state_version", -1))
	var can_act: bool = (phase == CoupTypes.Phase.ACTION) and is_my_turn and alive and (_action_submitted_ver != cur_ver)
	var forced_coup: bool = coins >= CoupTypes.MANDATORY_COUP_COINS

	for act_var: Variant in _action_buttons.keys():
		var act_id: int = int(act_var)
		var btn: Button = _action_buttons[act_var] as Button
		var cost: int = CoupTypes.get_action_cost(act_id)
		var ok: bool = can_act and (coins >= cost)
		if act_id == CoupTypes.ActionType.STEAL and not has_steal_target:
			ok = false
		if forced_coup and act_id != CoupTypes.ActionType.COUP:
			ok = false
		btn.disabled = not ok
	_cancel_target_btn.visible = (_pending_target_action >= 0)


func _update_chronicle(state: Dictionary, name_lookup: Dictionary = {}) -> void:
	var log_arr: Array = state.get("action_log", []) as Array
	if log_arr.is_empty():
		_chronicle_lbl.text = CoupLocale.t("match_started")
		return
	var last_entry: Dictionary = log_arr[log_arr.size() - 1] as Dictionary
	var summary: String = CoupLocale.format_log_summary(last_entry, name_lookup)
	if summary.is_empty():
		summary = CoupLocale.t("turn_n", [int(state.get("turn_number", 0))])
	_chronicle_lbl.text = summary


func _on_action_btn_pressed(action: int) -> void:
	_set_drawer_visible(_emote_popover, false, false)
	_set_drawer_visible(_chat_drawer, false, false)
	_set_drawer_visible(_ledger_drawer, false, false)
	if CoupTypes.action_requires_target(action):
		_play_sfx("toggle")
		_pending_target_action = action
		_target_hint_lbl.text = CoupLocale.t("target_hint", [CoupLocale.action_name(action)])
		_target_hint_lbl.visible = true
		_target_hint_lbl.pivot_offset = _target_hint_lbl.size * 0.5
		_target_hint_lbl.scale = Vector2(0.86, 0.86)
		var htw: Tween = create_tween()
		htw.tween_property(_target_hint_lbl, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_render_state(_current_state)
		return
	_play_click()
	_action_submitted_ver = int(_current_state.get("state_version", -1))
	for btn_var: Variant in _action_buttons.values():
		(btn_var as Button).disabled = true
	if _net != null:
		_net.send_declare_action(action, "")


func _on_seat_targeted(target_id: String) -> void:
	_play_click()
	if _pending_target_action < 0 or _net == null:
		return
	var act: int = _pending_target_action
	var to_pos: Vector2 = _seat_center_by_id(target_id)
	var from_pos: Vector2 = _local_avatar_tex.global_position + _local_avatar_tex.size * 0.5
	_animator.set_target_beam(from_pos, to_pos, true)
	_pending_target_action = -1
	_action_submitted_ver = int(_current_state.get("state_version", -1))
	for btn_var: Variant in _action_buttons.values():
		(btn_var as Button).disabled = true
	_target_hint_lbl.visible = false
	_net.send_declare_action(act, target_id)


func _on_modal_pass() -> void:
	_play_click()
	_interrupt_active = false
	_interrupt_started_ver = -1
	if _net != null:
		_net.send_pass_reaction()


func _on_modal_challenge() -> void:
	_play_click()
	_interrupt_active = false
	_interrupt_started_ver = -1
	if _net != null:
		_net.send_challenge()


func _on_modal_block(role: int) -> void:
	_play_click()
	_interrupt_active = false
	_interrupt_started_ver = -1
	if _net != null:
		_net.send_block(role)


func _on_modals_settings_closed() -> void:
	if _modals == null or _current_state.is_empty():
		return
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	var name_lookup: Dictionary = {}
	for pv: Variant in (_current_state.get("players", []) as Array):
		if pv is Dictionary:
			var pd: Dictionary = pv as Dictionary
			name_lookup[str(pd.get("id", ""))] = str(pd.get("name", "Player"))
	_modals.sync_from_state(_current_state, local_id, name_lookup)


func _on_modal_lose_card(card_index: int) -> void:
	_play_click()
	if _net != null:
		_net.send_choose_lose_card(card_index)


func _on_modal_exchange(keep_indices: Array[int]) -> void:
	_play_click()
	if _net != null:
		_net.send_choose_exchange(keep_indices)


func _on_action_rejected(reason: String) -> void:
	_action_submitted_ver = -1
	_render_state(_current_state)
	if _audio != null:
		_audio.play_sfx("error")
	_animator.push_toast(CoupLocale.localize_error(reason), "warn")


func _on_host_disconnected() -> void:
	_interrupt_active = false
	_action_timer_active = false
	_pending_target_action = -1
	_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
	if _target_hint_lbl != null:
		_target_hint_lbl.visible = false
	if _audio != null:
		_audio.play_sfx("error")
	if _modals != null:
		_modals.show_host_disconnected_modal()
	else:
		_animator.push_toast(CoupLocale.t("host_left"), "warn")


func _dispatch_state_events(state: Dictionary) -> void:
	var events: Array = state.get("events", []) as Array
	var treasury_pos: Vector2 = _treasury_dish.global_position + _treasury_dish.size * 0.5
	var deck_pos: Vector2 = _deck_card.global_position + _deck_card.size * 0.5
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	var names_map: Dictionary = {}
	for pv: Variant in (state.get("players", []) as Array):
		if pv is Dictionary:
			var pd: Dictionary = pv as Dictionary
			names_map[str(pd.get("id", ""))] = str(pd.get("name", "Player"))

	for ev_var: Variant in events:
		if not (ev_var is Dictionary):
			continue
		var ev: Dictionary = ev_var as Dictionary
		var tag: String = str(ev.get("tag", ""))
		match tag:
			"deal":
				var d_actor: String = str(ev.get("actor_id", ""))
				var d_count: int = int(ev.get("count", 1))
				if not d_actor.is_empty() and d_actor != local_id:
					_animator.play_card_flight(deck_pos, _player_center_pos(d_actor), d_count)
				if _audio != null:
					_audio.play_sfx("card_deal")
			"coins":
				var actor_id: String = str(ev.get("actor_id", ""))
				var target_id: String = str(ev.get("target_id", ""))
				var delta: int = int(ev.get("delta", 0))
				var from_pos: Vector2 = treasury_pos
				var to_pos: Vector2 = treasury_pos
				if not target_id.is_empty():
					from_pos = _player_coin_pos(target_id)
					to_pos = _player_coin_pos(actor_id)
					_animator.play_coin_delta_popup(from_pos, -absi(delta))
					_animator.play_coin_delta_popup(to_pos, absi(delta))
				elif delta > 0:
					from_pos = treasury_pos
					to_pos = _player_coin_pos(actor_id)
					_animator.play_coin_delta_popup(to_pos, delta)
				else:
					from_pos = _player_coin_pos(actor_id)
					to_pos = treasury_pos
					_animator.play_coin_delta_popup(from_pos, delta)
				_animator.spawn_coin_flight(from_pos, to_pos, absi(delta))
				if actor_id == local_id or target_id == local_id:
					UiLayoutHelper.haptic_ms(14)
				if _audio != null:
					_audio.play_sfx("coin" if absi(delta) < 3 else "coins_stack")
			"challenge":
				var c_name: String = str(ev.get("challenger_name", str(ev.get("challenger_id", "Challenger"))))
				var a_name: String = str(ev.get("accused_name", str(ev.get("accused_id", "Accused"))))
				var ch_role: int = int(ev.get("role", -1))
				var bluff: bool = bool(ev.get("bluff_caught", false))
				var is_blk_ch: bool = (str(ev.get("phase", "")) == "block_challenge")
				_animator.play_challenge_spotlight(c_name, a_name, ch_role, bluff, is_blk_ch)
				UiLayoutHelper.haptic_ms(38)
				if _audio != null:
					_audio.play_sfx("error" if bluff else "confirm")
			"block":
				var blocker_id: String = str(ev.get("blocker_id", ""))
				var b_role: int = int(ev.get("role", -1))
				_animator.play_block_shield(_player_center_pos(blocker_id))
				_animator.play_seat_badge(_player_center_pos(blocker_id), CoupLocale.t("badge_block", [CoupTypes.get_role_name(b_role)]), "crimson")
				UiLayoutHelper.haptic_ms(26)
				if _audio != null:
					_audio.play_sfx("shield_block")
			"flip":
				var flip_reason: String = str(ev.get("reason", ""))
				if flip_reason == "prove_and_reshuffle":
					var f_actor: String = str(ev.get("actor_id", ""))
					if not f_actor.is_empty():
						_animator.play_card_flight(_player_center_pos(f_actor), deck_pos, 1, 0.34)
					if _audio != null:
						_audio.play_sfx("card_place")
				else:
					_animator.play_shake(_table_root, 4.0, 0.16)
					if _audio != null:
						_audio.play_sfx("card_slain", true)
			"sfx":
				if _audio != null:
					var sfx_raw: String = str(ev.get("name", ""))
					var sfx_map: Dictionary = {
						"click1": "click",
						"click3": "scroll_open",
						"cardShove1": "card_shove",
						"cardShuffle": "card_shuffle",
						"bong_001": "coup_stamp",
						"error_001": "error",
					}
					_audio.play_sfx(str(sfx_map.get(sfx_raw, sfx_raw)))
			"anim":
				var anim_name: String = str(ev.get("name", ""))
				if anim_name == "declare_action":
					var da_actor: String = str(ev.get("actor_id", ""))
					var da_target: String = str(ev.get("target_id", ""))
					var da_act: int = int(ev.get("action", -1))
					var da_role: int = CoupTypes.get_required_claim(da_act)
					var to_p: Vector2 = _player_center_pos(da_target) if not da_target.is_empty() else Vector2.ZERO
					var a_lbl: String = str(names_map.get(da_actor, "Player"))
					var t_lbl: String = str(names_map.get(da_target, ""))
					_animator.play_action_declaration(_player_center_pos(da_actor), to_p, da_act, da_role, a_lbl, t_lbl)
					if _audio != null:
						if da_act == CoupTypes.ActionType.INCOME:
							_audio.play_sfx("card_shove")
						elif da_role >= 0:
							_audio.play_sfx("scroll_open")
						else:
							_audio.play_sfx("click")
				elif anim_name == "pass_reaction":
					var pr_actor: String = str(ev.get("actor_id", ""))
					if not pr_actor.is_empty() and pr_actor != local_id:
						_animator.play_seat_badge(_player_center_pos(pr_actor), CoupLocale.t("allow"), "slate")
				elif anim_name == "coup_stamp":
					var cp_target: String = str(ev.get("target_id", ""))
					if not cp_target.is_empty():
						_animator.play_coup_stamp(_player_center_pos(cp_target), _table_root)
						UiLayoutHelper.haptic_ms(55)
						if _audio != null:
							_audio.play_sfx("coup_stamp", true)
				elif anim_name == "assassinate_declare":
					var ad_actor: String = str(ev.get("actor_id", ""))
					var ad_target: String = str(ev.get("target_id", ""))
					_animator.play_seat_badge(_player_center_pos(ad_actor), CoupLocale.t("badge_assassin"), "crimson")
					if not ad_target.is_empty():
						_animator.set_target_beam(_player_center_pos(ad_actor), _player_center_pos(ad_target), true)
				elif anim_name == "assassinate_strike":
					var as_actor: String = str(ev.get("actor_id", ""))
					var as_target: String = str(ev.get("target_id", ""))
					_animator.play_dagger_strike(_player_center_pos(as_actor), _player_center_pos(as_target), _table_root)
					UiLayoutHelper.haptic_ms(42)
					if _audio != null:
						_audio.play_sfx("dagger_strike", true)
				elif anim_name == "challenge_clash":
					var c_id: String = str(ev.get("challenger_id", ev.get("actor_id", "")))
					var a_id: String = str(ev.get("accused_id", ev.get("target_id", "")))
					_animator.play_challenge_clash(_player_center_pos(c_id), _player_center_pos(a_id), _table_root)
					if _audio != null:
						_audio.play_sfx("sword_clash", true)
				elif anim_name == "exchange_fan":
					var ex_actor: String = str(ev.get("actor_id", ""))
					if not ex_actor.is_empty():
						_animator.play_card_flight(deck_pos, _player_center_pos(ex_actor), 2, 0.34)
					if _audio != null:
						_audio.play_sfx("card_fan")
				elif anim_name == "lose_influence":
					var v_id: String = str(ev.get("player_id", ev.get("actor_id", "")))
					var pending_dict: Dictionary = state.get("pending", {}) as Dictionary
					var act: int = int(ev.get("action", pending_dict.get("action", -1)))
					if act == CoupTypes.ActionType.COUP:
						_animator.play_coup_stamp(_player_center_pos(v_id), _table_root)
						if _audio != null:
							_audio.play_sfx("coup_stamp", true)
					elif act == CoupTypes.ActionType.ASSASSINATE:
						var aid: String = str(ev.get("attacker_id", pending_dict.get("actor_id", "")))
						_animator.play_dagger_strike(_player_center_pos(aid), _player_center_pos(v_id), _table_root)
						if _audio != null:
							_audio.play_sfx("dagger_strike", true)
				elif anim_name == "player_eliminated":
					if _audio != null:
						_audio.play_sfx("eliminated", true)
			"toast":
				var reason: String = str(ev.get("reason", ""))
				var show_reasons: Array[String] = ["bluff_caught", "block_bluff_caught", "assassinate_refund", "double_loss", "eliminated", "forfeit", "game_over"]
				if not (reason in show_reasons):
					continue
				var txt: String = CoupLocale.format_toast_event(ev, names_map)
				var tone: String = "info"
				if reason == "assassinate_refund" or reason == "game_over":
					tone = "good"
				elif reason == "bluff_caught" or reason == "block_bluff_caught" or reason == "eliminated" or reason == "double_loss" or reason == "forfeit":
					tone = "warn"
				_animator.push_toast(txt, tone)

	if int(state.get("phase", 0)) == CoupTypes.Phase.GAME_OVER:
		var local_won: bool = (str(state.get("winner_id", "")) == local_id)
		if _audio != null:
			_audio.play_sfx("confirm" if local_won else "eliminated")
		if local_won:
			_animator.play_victory_confetti(get_viewport_rect().size * Vector2(0.5, 0.45))


func _update_bgm_mood(state: Dictionary) -> void:
	if _audio == null:
		return
	var phase: int = int(state.get("phase", 0))
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	if phase == CoupTypes.Phase.GAME_OVER:
		var win: bool = str(state.get("winner_id", "")) == local_id
		_audio.play_bgm("win" if win else "lose", false)
	elif phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		_audio.play_bgm("tense", true)
	else:
		_audio.play_bgm("calm", true)


func _schedule_bot_if_needed(state: Dictionary) -> void:
	_bot_timer.stop()
	for sp_var: Variant in _seat_plates.values():
		(sp_var as SeatPlate).set_thinking(false)
	if _net == null or not _net.is_host_node():
		return
	var phase: int = int(state.get("phase", 0))
	if phase == CoupTypes.Phase.GAME_OVER or phase == CoupTypes.Phase.LOBBY:
		return

	var bot_id_waiting: String = _find_bot_needing_step(state)
	if bot_id_waiting.is_empty():
		return
	for sp_var: Variant in _seat_plates.values():
		var sp: SeatPlate = sp_var as SeatPlate
		if sp.player_id == bot_id_waiting:
			sp.set_thinking(true)
			break
	var is_reaction: bool = (phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE)
	var extra_dramatic: float = 0.0
	for ev_var: Variant in (state.get("events", []) as Array):
		if ev_var is Dictionary:
			var t: String = str((ev_var as Dictionary).get("tag", ""))
			var n: String = str((ev_var as Dictionary).get("name", ""))
			if t == "challenge" or n == "coup_stamp" or n == "assassinate_strike":
				extra_dramatic = 1.2
				break
			elif n == "declare_action" or t == "coins":
				extra_dramatic = maxf(extra_dramatic, 0.45)
	_bot_timer.wait_time = ((randf_range(0.65, 1.05) if is_reaction else randf_range(0.95, 1.50)) + extra_dramatic) * _bot_speed_mult
	_bot_timer.start()


func _find_bot_needing_step(state: Dictionary) -> String:
	var bot_ids: Dictionary = {}
	for p_var: Variant in (state.get("players", []) as Array):
		var p: Dictionary = p_var as Dictionary
		if bool(p.get("is_bot", false)) and bool(p.get("alive", true)):
			bot_ids[str(p.get("id", ""))] = true

	var phase: int = int(state.get("phase", 0))
	var pending: Dictionary = state.get("pending", {}) as Dictionary
	var q: Array = state.get("loss_queue", []) as Array
	if not q.is_empty():
		var q0: String = str(q[0])
		return q0 if bot_ids.has(q0) else ""
	if phase == CoupTypes.Phase.ACTION:
		var cid: String = str(state.get("current_player_id", ""))
		return cid if bot_ids.has(cid) else ""
	if phase == CoupTypes.Phase.EXCHANGE:
		var aid: String = str(pending.get("actor_id", ""))
		return aid if bot_ids.has(aid) else ""
	if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		var eligible: Array = pending.get("eligible_responders", []) as Array
		var passed: Array = pending.get("passed_ids", []) as Array
		for r_var: Variant in eligible:
			var rid: String = str(r_var)
			if not (rid in passed) and bot_ids.has(rid):
				return rid
	return ""


func _on_bot_timer_timeout() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	if _net != null and _net.is_host_node():
		_net.step_bot_once(_bot_rng)


func play_opening_deal() -> void:
	for i: int in range(_local_card_views.size()):
		var cv: CardView = _local_card_views[i]
		if is_instance_valid(cv):
			cv.play_deal_in(_deck_card.global_position, float(i) * 0.14)
	if _audio != null:
		_audio.play_sfx("card_fan")


func _send_timeout_action_fallback() -> void:
	if _net == null:
		return
	_pending_target_action = -1
	_target_hint_lbl.visible = false
	_animator.set_target_beam(Vector2.ZERO, Vector2.ZERO, false)
	for btn_var: Variant in _action_buttons.values():
		(btn_var as Button).disabled = true
	var local_id: String = _net.get_local_player_id()
	var coins_now: int = 0
	var first_opp: String = ""
	for p_var: Variant in (_current_state.get("players", []) as Array):
		var pd: Dictionary = p_var as Dictionary
		var pid: String = str(pd.get("id", ""))
		if pid == local_id:
			coins_now = int(pd.get("coins", 0))
		elif bool(pd.get("alive", false)) and first_opp.is_empty():
			first_opp = pid
	if coins_now >= CoupTypes.MANDATORY_COUP_COINS and not first_opp.is_empty():
		_net.send_declare_action(CoupTypes.ActionType.COUP, first_opp)
	else:
		_net.send_declare_action(CoupTypes.ActionType.INCOME, "")


func _player_center_pos(pid: String) -> Vector2:
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	if pid == local_id:
		return _local_avatar_tex.global_position + _local_avatar_tex.size * 0.5
	return _seat_center_by_id(pid)


func _build_social_bar_and_chat() -> void:
	_emote_popover.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 16.0, 12.0))
	MedievalTheme.style_label(_emote_title_lbl, 13, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH)

	_chat_drawer.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 18.0, 14.0))
	MedievalTheme.style_label(_chat_title_lbl, 19, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 2)
	MedievalTheme.style_button(_close_chat_btn, "slate", 12, false, true, 14)
	MedievalTheme.style_button(_send_chat_btn, "amber", 15)
	_close_chat_btn.pressed.connect(func() -> void:
		_set_drawer_visible(_chat_drawer, false, true)
	)
	_send_chat_btn.pressed.connect(_on_send_chat_pressed)
	_chat_input.text_submitted.connect(func(_txt: String) -> void: _on_send_chat_pressed())

	_ledger_drawer.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 18.0, 14.0))
	MedievalTheme.style_label(_ledger_title_lbl, 19, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 2)
	MedievalTheme.style_label(_ledger_dead_lbl, 13, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	MedievalTheme.style_button(_close_ledger_btn, "slate", 12, false, true, 14)
	_close_ledger_btn.pressed.connect(func() -> void:
		_set_drawer_visible(_ledger_drawer, false, true)
	)

	var emotes: Array[String] = ["emote_bluff", "emote_trust", "emote_nice", "emote_wait", "emote_uhoh", "emote_gg"]
	_emote_btns.clear()
	for em_key: String in emotes:
		var eb: Button = Button.new()
		eb.text = CoupLocale.t(em_key)
		eb.custom_minimum_size = Vector2(60.0, 48.0)
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		MedievalTheme.style_button(eb, "slate", 12)
		var captured_key: String = em_key
		eb.pressed.connect(func() -> void:
			_play_click()
			_set_drawer_visible(_emote_popover, false, false)
			if _net != null:
				_net.send_chat_message(CoupLocale.t(captured_key), true)
		)
		_emote_grid.add_child(eb)
		_emote_btns.append([eb, em_key])

	MedievalTheme.style_button(_speed_btn, "slate", 14, false, true, 16)
	_speed_btn.pressed.connect(func() -> void:
		_play_sfx("toggle")
		_bot_speed_mult = 0.42 if _bot_speed_mult > 0.7 else 1.0
		var fast: bool = (_bot_speed_mult < 0.7)
		_speed_btn.text = "2x" if fast else "1x"
		MedievalTheme.style_button(_speed_btn, "amber" if fast else "slate", 14, false, true, 16)
	)

	MedievalTheme.style_button(_ledger_toggle_btn, "slate", 14, false, true, 16)
	_ledger_toggle_btn.pressed.connect(func() -> void:
		var next_vis: bool = not _ledger_drawer.visible
		_set_drawer_visible(_ledger_drawer, next_vis, true)
		if next_vis:
			_set_drawer_visible(_emote_popover, false, false)
			_set_drawer_visible(_chat_drawer, false, false)
	)

	MedievalTheme.style_button(_emote_toggle_btn, "slate", 14, false, true, 16)
	_emote_toggle_btn.pressed.connect(func() -> void:
		var next_vis: bool = not _emote_popover.visible
		_set_drawer_visible(_emote_popover, next_vis, true)
		if next_vis:
			_set_drawer_visible(_chat_drawer, false, false)
			_set_drawer_visible(_ledger_drawer, false, false)
	)

	MedievalTheme.style_button(_chat_toggle_btn, "slate", 14, false, true, 16)
	_chat_toggle_btn.pressed.connect(func() -> void:
		var next_vis: bool = not _chat_drawer.visible
		_set_drawer_visible(_chat_drawer, next_vis, true)
		if next_vis:
			_set_drawer_visible(_emote_popover, false, false)
			_set_drawer_visible(_ledger_drawer, false, false)
			_unread_chat_count = 0
			_chat_toggle_btn.text = CoupLocale.t("chat")
			_chat_input.grab_focus()
	)


func _update_claim_ledger(state: Dictionary, name_lookup: Dictionary) -> void:
	if _ledger_log == null or _ledger_dead_lbl == null:
		return
	var dead_counts: Dictionary = {}
	for p_var: Variant in (state.get("players", []) as Array):
		if not (p_var is Dictionary):
			continue
		for c_var: Variant in ((p_var as Dictionary).get("cards", []) as Array):
			if not (c_var is Dictionary):
				continue
			var card: Dictionary = c_var as Dictionary
			if bool(card.get("revealed", false)):
				var r: int = int(card.get("role", -1))
				if r >= 0:
					dead_counts[r] = int(dead_counts.get(r, 0)) + 1

	var role_parts: Array[String] = []
	for r_val: int in [
		CoupTypes.Role.DUKE,
		CoupTypes.Role.ASSASSIN,
		CoupTypes.Role.CAPTAIN,
		CoupTypes.Role.AMBASSADOR,
		CoupTypes.Role.CONTESSA,
	]:
		var cnt: int = int(dead_counts.get(r_val, 0))
		if cnt > 0:
			role_parts.append("%s %d/3" % [CoupTypes.get_role_name(r_val), cnt])
	_ledger_dead_lbl.text = CoupLocale.t("dead_cards_prefix") + (", ".join(role_parts) if not role_parts.is_empty() else CoupLocale.t("dead_none"))

	var log_arr: Array = state.get("action_log", []) as Array
	var ledger_sig: String = "%s|%d|%s" % [CoupLocale.get_locale(), log_arr.size(), _ledger_dead_lbl.text]
	if ledger_sig == _last_ledger_sig:
		return
	_last_ledger_sig = ledger_sig
	_ledger_log.clear()
	if log_arr.is_empty():
		_ledger_log.append_text("[color=#9EA7B5]%s[/color]\n" % CoupLocale.t("no_claims"))
		return
	var start_idx: int = maxi(0, log_arr.size() - 24)
	var lines: PackedStringArray = PackedStringArray()
	for idx: int in range(log_arr.size() - 1, start_idx - 1, -1):
		var entry: Dictionary = log_arr[idx] as Dictionary
		var turn_num: int = int(entry.get("turn", 0))
		var summary: String = CoupLocale.format_log_summary(entry, name_lookup).replace("[", "").replace("]", "")
		var etype: String = str(entry.get("type", "action"))
		var caught: bool = bool(entry.get("bluff_caught", false))
		var claimed_role: int = int(entry.get("claimed_role", entry.get("role", -1)))
		var dead_warn: String = ""
		if (etype == "action" or etype == "block") and claimed_role >= 0 and int(dead_counts.get(claimed_role, 0)) >= 3:
			dead_warn = " [color=#F07C88][3/3 %s][/color]" % CoupLocale.t("dead_tag")
		var col: String = "#F3EFE6"
		if caught:
			col = "#F07C88"
		elif etype == "block":
			col = "#E8BA56"
		elif etype == "lose_card" or etype == "forfeit":
			col = "#F07C88"
		lines.append("[color=#9BA8BA]T%d[/color] [color=%s]%s[/color]%s" % [turn_num, col, summary, dead_warn])
	_ledger_log.append_text("\n".join(lines) + "\n")


func _on_send_chat_pressed() -> void:
	var raw: String = _chat_input.text.strip_edges()
	if raw.is_empty():
		return
	_chat_input.text = ""
	if _net != null:
		_net.send_chat_message(raw, false)


func _on_chat_message_received(sender_id: String, sender_name: String, text: String, is_emote: bool) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_has_real_chat = true
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	var anchor: Vector2 = _player_center_pos(sender_id)
	_animator.play_speech_bubble(anchor, sender_name, text, is_emote, sender_id == local_id)
	if _audio != null and sender_id != local_id:
		_audio.play_sfx("ui_hover")

	if _chat_log != null:
		var name_col: String = "#D6B678" if sender_id == local_id else "#F3EFE6"
		var msg_col: String = "#E06D6D" if is_emote else "#D4CFC5"
		_chat_log.append_text("[b][color=%s]%s:[/color][/b] [color=%s]%s[/color]\n" % [
			name_col,
			sender_name.replace("[", "").replace("]", ""),
			msg_col,
			text.replace("[", "").replace("]", ""),
		])
	if not _chat_drawer.visible and _chat_toggle_btn != null and sender_id != local_id:
		_unread_chat_count += 1
		_chat_toggle_btn.text = CoupLocale.t("chat_unread", [_unread_chat_count])

	if _net != null and _net.is_host_node() and sender_id == local_id:
		_maybe_schedule_bot_chat_reply(text)


func _maybe_schedule_bot_chat_reply(player_text: String) -> void:
	if _bot_chat_timer == null or not _bot_chat_timer.is_stopped():
		return
	var bots: Array[Dictionary] = []
	for pv: Variant in (_current_state.get("players", []) as Array):
		if pv is Dictionary:
			var p: Dictionary = pv as Dictionary
			if bool(p.get("is_bot", false)) and bool(p.get("alive", true)):
				bots.append(p)
	if bots.is_empty() or _bot_rng.randf() > 0.65:
		return
	var responder: Dictionary = bots[_bot_rng.randi_range(0, bots.size() - 1)]
	var bid: String = str(responder.get("id", ""))
	var bname: String = str(responder.get("name", "Bot"))
	var lower_txt: String = player_text.to_lower()
	var is_id: bool = (CoupLocale.get_locale() == "id")
	var replies: Array = ["Lihat nanti...", "Langkah menarik.", "Jaga koinmu!", "Hati-hati."] if is_id else ["Let's see...", "Interesting move.", "Watch your coins!", "Careful now."]
	if "bluff" in lower_txt or "gertak" in lower_txt:
		replies = ["100% asli!", "Berani tantang?", "Nggak gertak.", "Coba aja!"] if is_id else ["100% legit!", "Dare to challenge?", "Never bluffing.", "Try me!"]
	elif "trust" in lower_txt or "yakin" in lower_txt:
		replies = ["Nggak janji!", "Mungkin...", "Jangan harap!", "Sepakat, sementara."] if is_id else ["No promises!", "Maybe...", "Keep dreaming!", "Deal, for now."]
	elif "nice" in lower_txt or "mantap" in lower_txt:
		replies = ["Makasih!", "Baru pemanasan.", "Sip!"] if is_id else ["Thanks!", "Just getting started.", "Cheers!"]
	elif "uh oh" in lower_txt or "wait" in lower_txt or "tunggu" in lower_txt or "gawat" in lower_txt:
		replies = ["Telat!", "Gawat beneran!", "Pilih yang bener."] if is_id else ["Too late!", "Uh oh indeed!", "Pick wisely."]
	var chosen: String = str(replies[_bot_rng.randi_range(0, replies.size() - 1)])
	for conn: Dictionary in _bot_chat_timer.timeout.get_connections():
		_bot_chat_timer.timeout.disconnect(conn["callable"] as Callable)
	_bot_chat_timer.timeout.connect(func() -> void:
		if _net != null and is_inside_tree():
			_net.send_bot_chat(bid, bname, chosen, true)
	)
	_bot_chat_timer.wait_time = _bot_rng.randf_range(0.7, 1.35)
	_bot_chat_timer.start()


func _player_coin_pos(pid: String) -> Vector2:
	var local_id: String = _net.get_local_player_id() if _net != null else "p1"
	if pid == local_id:
		return _coin_pouch_tex.global_position + _coin_pouch_tex.size * 0.5
	for sp_var: Variant in _seat_plates.values():
		var sp: SeatPlate = sp_var as SeatPlate
		if sp.player_id == pid:
			return sp.get_coin_anchor_global()
	return Vector2(640.0, 320.0)


func _seat_center_by_id(pid: String) -> Vector2:
	for sp_var: Variant in _seat_plates.values():
		var sp: SeatPlate = sp_var as SeatPlate
		if sp.player_id == pid:
			return sp.get_center_global()
	return Vector2(640.0, 120.0)


func _set_drawer_visible(panel: Control, show: bool, with_sfx: bool = true) -> void:
	if panel == null:
		return
	var was_vis: bool = panel.visible
	if panel.has_meta("_drawer_tw"):
		var old_tw: Variant = panel.get_meta("_drawer_tw")
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
	if not show:
		panel.visible = false
		if was_vis and with_sfx:
			_play_sfx("modal_close")
		return
	panel.visible = true
	if with_sfx:
		_play_sfx("scroll_open")
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.86, 0.86)
	panel.modulate.a = 0.0
	var tw: Tween = panel.create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)
	panel.set_meta("_drawer_tw", tw)


func _play_click() -> void:
	_play_sfx("click")


func _play_sfx(key: String) -> void:
	if _audio != null:
		_audio.play_sfx(key)
