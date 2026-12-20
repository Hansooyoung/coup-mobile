class_name SeatPlate
extends Control

## Opponent seat plate for Landscape 2-6 player Coup: wood/parchment frame, avatar crest, coins, mini influence cards, thinking dots, and target reticle.

signal seat_targeted(player_id: String)

@onready var _plate_panel: PanelContainer = $PlatePanel
@onready var _host_crown: TextureRect = $PlatePanel/VBox/HeaderRow/HostCrown
@onready var _name_label: Label = $PlatePanel/VBox/HeaderRow/NameLabel
@onready var _thinking_label: Label = $PlatePanel/VBox/HeaderRow/ThinkingDots
@onready var _avatar_box: Control = $PlatePanel/VBox/BodyRow/AvatarBox
@onready var _avatar_icon: TextureRect = $PlatePanel/VBox/BodyRow/AvatarBox/AvatarIcon
@onready var _avatar_frame: TextureRect = $PlatePanel/VBox/BodyRow/AvatarBox/AvatarFrame
@onready var _coin_icon: TextureRect = $PlatePanel/VBox/BodyRow/StatsCol/CoinRow/CoinIcon
@onready var _coin_label: Label = $PlatePanel/VBox/BodyRow/StatsCol/CoinRow/CoinLabel
@onready var _role_tag: Label = $PlatePanel/VBox/BodyRow/StatsCol/RoleTag
@onready var _mini_cards_row: HBoxContainer = $PlatePanel/VBox/BodyRow/MiniCards
@onready var _target_reticle: TextureRect = $TargetReticle
@onready var _elim_overlay: ColorRect = $EliminatedOverlay
@onready var _elim_scrawl: TextureRect = $EliminatedOverlay/ElimScrawl
@onready var _elim_icon: TextureRect = $EliminatedOverlay/ElimIcon
@onready var _target_btn: Button = $TargetButton

var player_id: String = ""
var _card_scene: PackedScene = preload("res://scenes/ui/card_view.tscn")
var _mini_cards: Array[CardView] = []
var _was_alive: bool = true
var _prev_coins: int = -1
var _pulse_tween: Tween
var _coin_tween: Tween
var _elim_tween: Tween
var _sb_normal: StyleBox
var _sb_active: StyleBox
var _sb_target: StyleBox
var _thinking_active: bool = false
var _think_accum: float = 0.0
var _think_step: int = 0
var _target_selectable: bool = false
var _is_current_turn: bool = false


func _ready() -> void:
	pivot_offset = size * 0.5
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	_sb_normal = MedievalTheme.make_panel_box("seat", 12.0, 8.0)
	_sb_active = MedievalTheme.make_panel_box("seat_active", 12.0, 8.0)
	_sb_target = MedievalTheme.make_panel_box("seat_target", 12.0, 8.0)
	_plate_panel.add_theme_stylebox_override("panel", _sb_normal)
	MedievalTheme.style_label(_name_label, 15, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH, 0, true)
	MedievalTheme.style_label(_thinking_label, 16, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_DISPLAY_PATH)
	MedievalTheme.style_label(_coin_label, 18, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	MedievalTheme.style_label(_role_tag, 12, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH, 0)

	_host_crown.texture = MedievalTheme.get_ui_icon("host_crown")
	_target_reticle.texture = MedievalTheme.get_ui_icon("target_reticle")
	_elim_scrawl.visible = false
	_elim_icon.texture = MedievalTheme.get_ui_icon("eliminated")
	_elim_overlay.color = Color(0.05, 0.07, 0.10, 0.72)

	for i: int in range(2):
		var cv: CardView = _card_scene.instantiate() as CardView
		cv.custom_minimum_size = Vector2(34.0, 50.0)
		cv.size = Vector2(34.0, 50.0)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mini_cards_row.add_child(cv)
		_mini_cards.append(cv)

	_target_btn.button_down.connect(func() -> void:
		if _target_selectable:
			scale = Vector2(0.95, 0.95)
	)
	_target_btn.pressed.connect(func() -> void:
		scale = Vector2.ONE
		if _target_selectable and not player_id.is_empty():
			seat_targeted.emit(player_id)
	)
	_target_btn.mouse_entered.connect(func() -> void:
		if _target_selectable and not DisplayServer.is_touchscreen_available():
			scale = Vector2(1.05, 1.05)
	)
	_target_btn.mouse_exited.connect(func() -> void:
		scale = Vector2.ONE
	)
	set_process(false)


func _process(delta: float) -> void:
	if _thinking_active:
		_think_accum += delta
		if _think_accum >= 0.28:
			_think_accum = 0.0
			_think_step = (_think_step + 1) % 4
			_thinking_label.text = ".".repeat(_think_step)
	if _target_reticle.visible:
		_target_reticle.rotation += delta * 1.15
		var s: float = 1.0 + 0.09 * sin(Time.get_ticks_msec() * 0.008)
		_target_reticle.scale = Vector2(s, s)


func update_from_player(pdata: Dictionary, is_current_turn: bool, is_host_seat: bool, target_selectable: bool, avatar_key: String = "bard") -> void:
	var next_id: String = str(pdata.get("id", ""))
	var same_player: bool = (not player_id.is_empty() and player_id == next_id)
	player_id = next_id
	var p_name: String = str(pdata.get("name", "Player"))
	var is_bot: bool = bool(pdata.get("is_bot", false))
	var personality: int = int(pdata.get("bot_personality", 0))
	var coins: int = int(pdata.get("coins", 0))
	var alive: bool = bool(pdata.get("alive", true))
	var connected: bool = bool(pdata.get("connected", true))
	var cards: Array = pdata.get("cards", [])

	_name_label.text = p_name
	_host_crown.visible = is_host_seat
	_coin_icon.texture = MedievalTheme.get_coin_texture(coins)
	_coin_label.text = str(coins)
	if same_player and _prev_coins >= 0 and coins != _prev_coins:
		var coin_delta: int = coins - _prev_coins
		_coin_label.pivot_offset = _coin_label.size * 0.5
		_coin_label.scale = Vector2(1.32, 1.32)
		_coin_label.modulate = MedievalTheme.COL_GOLD if coin_delta > 0 else MedievalTheme.COL_DANGER_TEXT
		if _coin_tween != null and _coin_tween.is_valid():
			_coin_tween.kill()
		_coin_tween = create_tween().set_parallel(true)
		_coin_tween.tween_property(_coin_label, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_coin_tween.tween_property(_coin_label, "modulate", Color.WHITE, 0.35)
	_prev_coins = coins

	if not connected and not is_bot:
		_role_tag.text = CoupLocale.t("offline_label")
	elif is_bot:
		_role_tag.text = CoupLocale.difficulty_label(personality)
	else:
		_role_tag.text = CoupLocale.t("player_label")

	_avatar_icon.texture = MedievalTheme.get_avatar_texture(avatar_key, is_bot, personality)

	var frame_state: String = "normal"
	if not alive:
		frame_state = "eliminated"
	elif target_selectable:
		frame_state = "target"
	elif is_current_turn:
		frame_state = "active"
	MedievalTheme.style_avatar_ring(_avatar_frame, _avatar_box, frame_state)

	for i: int in range(2):
		var cv: CardView = _mini_cards[i]
		if i < cards.size():
			cv.visible = true
			var c_dict: Dictionary = cards[i] as Dictionary
			var role: int = int(c_dict.get("role", CoupTypes.ROLE_HIDDEN))
			var revealed: bool = bool(c_dict.get("revealed", false))
			var prev_rev: bool = cv.is_revealed
			cv.configure(i, role, revealed, revealed, true)
			if same_player and revealed and not prev_rev:
				cv.play_flip_reveal(role, func() -> void: cv.play_burn_slain(), true)
		else:
			cv.visible = false

	_target_selectable = target_selectable and alive
	_target_btn.disabled = not _target_selectable
	if not _target_selectable:
		scale = Vector2.ONE
	_target_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _target_selectable else Control.CURSOR_ARROW
	_target_reticle.visible = _target_selectable
	if not _target_selectable:
		_target_reticle.scale = Vector2.ONE
	_elim_overlay.visible = not alive

	if not alive and _was_alive:
		_play_elimination_fx()
	_was_alive = alive

	if _target_selectable and alive:
		_plate_panel.add_theme_stylebox_override("panel", _sb_target)
	elif is_current_turn != _is_current_turn:
		_is_current_turn = is_current_turn
		_update_turn_pulse(is_current_turn and alive)
	elif not _target_selectable:
		_plate_panel.add_theme_stylebox_override("panel", _sb_active if (_is_current_turn and alive) else _sb_normal)

	set_process(_thinking_active or _target_reticle.visible)


func set_thinking(active: bool) -> void:
	_thinking_active = active
	_thinking_label.visible = active
	if not active:
		_thinking_label.text = ""
	set_process(_thinking_active or _target_reticle.visible)


func get_coin_anchor_global() -> Vector2:
	return _coin_icon.global_position + _coin_icon.size * 0.5


func get_center_global() -> Vector2:
	return global_position + size * 0.5


func _update_turn_pulse(active: bool) -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	_plate_panel.modulate = Color.WHITE
	_plate_panel.add_theme_stylebox_override("panel", _sb_active if active else _sb_normal)
	if not active:
		return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.tween_property(_plate_panel, "modulate", Color(1.06, 1.04, 1.04, 1.0), 0.55)
	_pulse_tween.tween_property(_plate_panel, "modulate", Color.WHITE, 0.55)


func _play_elimination_fx() -> void:
	if _elim_tween != null and _elim_tween.is_valid():
		_elim_tween.kill()
	_elim_overlay.modulate.a = 0.0
	_elim_icon.scale = Vector2(2.0, 2.0)
	_elim_tween = create_tween().set_parallel(true)
	_elim_tween.tween_property(_elim_overlay, "modulate:a", 1.0, 0.28)
	_elim_tween.tween_property(_elim_icon, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
