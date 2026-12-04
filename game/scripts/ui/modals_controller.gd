class_name ModalsController
extends Control

## Manages Medieval overlay modals: Interrupt (Challenge/Block/Pass), Lose Influence, Exchange Picker, Cheat Sheet, and Game Over.

signal pass_chosen()
signal challenge_chosen()
signal block_chosen(role: int)
signal lose_card_chosen(card_index: int)
signal exchange_chosen(keep_indices: Array[int])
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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_scrim = ColorRect.new()
	_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.055, 0.075, 0.105, 0.56)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)

	_host_box = CenterContainer.new()
	_host_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_host_box)

	_dialog_panel = PanelContainer.new()
	_dialog_panel.custom_minimum_size = Vector2(580.0, 230.0)
	_dialog_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("parchment", 34.0, 26.0))
	_host_box.add_child(_dialog_panel)

	_vignette_bg = TextureRect.new()
	_vignette_bg.visible = false
	_vignette_bg.modulate = Color(1, 1, 1, 0.22)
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
	MedievalTheme.style_label(_title_lbl, 26, MedievalTheme.COL_INK, MedievalTheme.FONT_UI_BOLD_PATH)
	_dialog_vbox.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(_desc_lbl, 17, MedievalTheme.COL_INK, MedievalTheme.FONT_UI_BOLD_PATH)
	_dialog_vbox.add_child(_desc_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(_sub_lbl, 15, MedievalTheme.COL_INK_SOFT, MedievalTheme.FONT_UI_MED_PATH)
	_dialog_vbox.add_child(_sub_lbl)

	_timer_row = VBoxContainer.new()
	_timer_row.visible = false
	_timer_row.add_theme_constant_override("separation", 6)
	_dialog_vbox.add_child(_timer_row)

	_modal_timer_lbl = Label.new()
	_modal_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	MedievalTheme.style_label(_modal_timer_lbl, 14, MedievalTheme.COL_CRIMSON, MedievalTheme.FONT_UI_BOLD_PATH)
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
	if not visible or not _modal_timer_active:
		return
	_modal_timer_remaining = maxf(0.0, _modal_timer_remaining - delta)
	_modal_timer_bar.value = _modal_timer_remaining
	var sec_ceil: int = ceili(_modal_timer_remaining)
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
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	if was_vis and _audio != null:
		_audio.play_sfx("modal_close")


func is_showing_rules() -> bool:
	return visible and _active_mode == "rules"


func show_rules_cheat_sheet() -> void:
	_clear_dynamic_rows()
	_active_mode = "rules"
	_modal_timer_active = false
	_timer_row.visible = false
	_vignette_bg.visible = false
	_dialog_panel.custom_minimum_size = Vector2(780.0, 440.0)
	_scrim.color = Color(0.055, 0.075, 0.105, 0.62)

	_title_lbl.text = "How to Play"
	_desc_lbl.text = "Each player starts with 2 hidden cards and 2 coins. At 10 or more coins, Coup is mandatory."
	_sub_lbl.text = "Any character claim or block can be Challenged. Losing a challenge reveals 1 card; Assassin's 3 coins refund only if caught bluffing on challenge."

	var grid: VBoxContainer = VBoxContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 8)
	var rows_data: Array[Array] = [
		[CoupTypes.Role.DUKE, "Duke", "Tax gains 3 coins. Blocks Foreign Aid.", "Challengeable"],
		[CoupTypes.Role.ASSASSIN, "Assassin", "Pay 3 coins to remove 1 opponent card.", "Blocked by Contessa"],
		[CoupTypes.Role.CAPTAIN, "Captain", "Steal up to 2 coins from an opponent.", "Blocked by Captain or Ambassador"],
		[CoupTypes.Role.AMBASSADOR, "Ambassador", "Draw 2 cards, keep up to 2, return rest.", "Blocks Steal"],
		[CoupTypes.Role.CONTESSA, "Contessa", "Blocks an Assassin targeting you.", "Challengeable"],
	]
	for item: Array in rows_data:
		var r_row: HBoxContainer = HBoxContainer.new()
		r_row.add_theme_constant_override("separation", 12)
		var medal: TextureRect = TextureRect.new()
		medal.custom_minimum_size = Vector2(34.0, 34.0)
		medal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		medal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		medal.texture = MedievalTheme.get_medal_texture(int(item[0]))
		r_row.add_child(medal)

		var name_lbl: Label = Label.new()
		name_lbl.custom_minimum_size = Vector2(120.0, 0.0)
		name_lbl.text = str(item[1])
		MedievalTheme.style_label(name_lbl, 17, MedievalTheme.COL_INK, MedievalTheme.FONT_UI_BOLD_PATH)
		r_row.add_child(name_lbl)

		var eff_lbl: Label = Label.new()
		eff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eff_lbl.text = "%s  •  %s" % [str(item[2]), str(item[3])]
		eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalTheme.style_label(eff_lbl, 14, MedievalTheme.COL_INK_SOFT, MedievalTheme.FONT_UI_BOLD_PATH)
		r_row.add_child(eff_lbl)
		grid.add_child(r_row)

	var gen_lbl: Label = Label.new()
	gen_lbl.text = "General Actions — Income gains 1 coin • Foreign Aid gains 2 coins, Duke blocks • Coup costs 7 coins, unblockable."
	gen_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gen_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	MedievalTheme.style_label(gen_lbl, 14, MedievalTheme.COL_CRIMSON, MedievalTheme.FONT_UI_BOLD_PATH)
	grid.add_child(gen_lbl)

	_cards_row.add_child(grid)

	var close_btn: Button = Button.new()
	close_btn.text = "Close"
	close_btn.custom_minimum_size = Vector2(150.0, 48.0)
	MedievalTheme.style_button(close_btn, "slate", 16)
	close_btn.pressed.connect(hide_modal)
	_footer_row.add_child(close_btn)

	_open_animated()
	close_btn.grab_focus()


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
			_show_interrupt(phase, pending, local_id, int(state.get("state_version", 0)), name_lookup)
			return

	if _active_mode != "":
		hide_modal()


func _show_interrupt(phase: int, pending: Dictionary, local_id: String, state_ver: int, name_lookup: Dictionary) -> void:
	var key: String = "%d|%d|%s|%s" % [state_ver, phase, str(pending.get("actor_id", "")), str(pending.get("block", {}))]
	if _active_mode == "interrupt" and _last_interrupt_key == key and visible:
		return
	_last_interrupt_key = key
	_active_mode = "interrupt"
	_clear_dynamic_rows()
	_vignette_bg.visible = false
	_sub_lbl.visible = false
	_dialog_panel.custom_minimum_size = Vector2(520.0, 190.0)
	_scrim.color = Color(0.055, 0.075, 0.105, 0.36)

	var actor_id: String = str(pending.get("actor_id", ""))
	var target_id: String = str(pending.get("target_id", ""))
	var action: int = int(pending.get("action", -1))
	var actor_name: String = str(name_lookup.get(actor_id, actor_id))
	var target_name: String = str(name_lookup.get(target_id, target_id))
	var act_name: String = CoupTypes.get_action_name(action)

	if phase == CoupTypes.Phase.ACTION_CHALLENGE:
		var claimed: int = int(pending.get("claimed_role", CoupTypes.ROLE_HIDDEN))
		var role_name: String = CoupTypes.get_role_name(claimed)
		_title_lbl.text = "Challenge?"
		_desc_lbl.text = "%s claims %s (%s%s)" % [actor_name, role_name, act_name, " → %s" % target_name if not target_id.is_empty() else ""]
	elif phase == CoupTypes.Phase.BLOCK:
		_title_lbl.text = "Block?"
		_desc_lbl.text = "%s uses %s%s" % [actor_name, act_name, " on YOU" if target_id == local_id else ""]
	else:
		var blk: Dictionary = pending.get("block", {}) as Dictionary
		var blocker_id: String = str(blk.get("blocker_id", ""))
		var b_role: int = int(blk.get("role", CoupTypes.ROLE_HIDDEN))
		var blocker_name: String = str(name_lookup.get(blocker_id, blocker_id))
		_title_lbl.text = "Challenge Block?"
		_desc_lbl.text = "%s blocks with %s" % [blocker_name, CoupTypes.get_role_name(b_role)]

	_start_modal_timer(INTERRUPT_MODAL_TIMEOUT)

	var pass_btn: Button = Button.new()
	pass_btn.text = "Allow" if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK else "Accept"
	pass_btn.icon = MedievalTheme.get_ui_icon("pass")
	pass_btn.expand_icon = true
	pass_btn.custom_minimum_size = Vector2(150.0, 48.0)
	MedievalTheme.style_button(pass_btn, "parchment", 17, false, true, 18)
	pass_btn.pressed.connect(func() -> void: pass_chosen.emit())
	_buttons_row.add_child(pass_btn)

	if phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		var chal_btn: Button = Button.new()
		chal_btn.text = "Challenge!"
		chal_btn.icon = MedievalTheme.get_ui_icon("challenge")
		chal_btn.expand_icon = true
		chal_btn.custom_minimum_size = Vector2(168.0, 48.0)
		MedievalTheme.style_button(chal_btn, "crimson", 18)
		chal_btn.pressed.connect(func() -> void: challenge_chosen.emit())
		_buttons_row.add_child(chal_btn)
	elif phase == CoupTypes.Phase.BLOCK:
		var blockers: Array[int] = CoupTypes.get_valid_blockers(action)
		for role_id: int in blockers:
			var variant: String = "parchment"
			if role_id == CoupTypes.Role.CONTESSA:
				variant = "crimson"
			elif role_id == CoupTypes.Role.CAPTAIN:
				variant = "slate"
			var blk_btn: Button = Button.new()
			blk_btn.text = CoupTypes.get_role_name(role_id)
			blk_btn.icon = MedievalTheme.get_medal_texture(role_id)
			blk_btn.expand_icon = true
			blk_btn.custom_minimum_size = Vector2(168.0, 48.0)
			MedievalTheme.style_button(blk_btn, variant, 17, false, false, 24)
			var captured_role: int = role_id
			blk_btn.pressed.connect(func() -> void: block_chosen.emit(captured_role))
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

	_title_lbl.text = "Lose 1 Card"
	_desc_lbl.text = "Tap a card to reveal it."
	_sub_lbl.visible = false
	_modal_fallback_lose_idx = -1
	_start_modal_timer(DECISION_MODAL_TIMEOUT)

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
				cv.card_pressed.connect(func(ci: int) -> void: lose_card_chosen.emit(ci))
	_open_animated()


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

	_title_lbl.text = "Exchange Cards"
	_desc_lbl.text = "Keep %d card%s." % [_exchange_keep_count, "s" if _exchange_keep_count > 1 else ""]
	_sub_lbl.visible = true
	_sub_lbl.text = "Selected 0 / %d" % _exchange_keep_count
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
	_confirm_exchange_btn.text = "Confirm %d %s" % [_exchange_keep_count, "Card" if _exchange_keep_count == 1 else "Cards"]
	_confirm_exchange_btn.custom_minimum_size = Vector2(210.0, 46.0)
	_confirm_exchange_btn.disabled = true
	MedievalTheme.style_button(_confirm_exchange_btn, "slate", 18)
	_confirm_exchange_btn.pressed.connect(func() -> void:
		if _exchange_selected.size() == _exchange_keep_count:
			exchange_chosen.emit(_exchange_selected.duplicate())
	)
	_footer_row.add_child(_confirm_exchange_btn)
	_open_animated()


func _on_exchange_card_toggled(idx: int) -> void:
	if idx in _exchange_selected:
		_exchange_selected.erase(idx)
	else:
		if _exchange_selected.size() >= _exchange_keep_count:
			_exchange_selected.pop_front()
		_exchange_selected.append(idx)

	for i: int in range(_exchange_cards.size()):
		var is_sel: bool = i in _exchange_selected
		_exchange_cards[i].set_selectable(true, is_sel)

	_sub_lbl.text = "Selected %d of %d" % [_exchange_selected.size(), _exchange_keep_count]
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
	_scrim.color = Color(0.05, 0.07, 0.10, 0.74)

	var winner_id: String = str(state.get("winner_id", ""))
	var is_victory: bool = (winner_id == local_id)
	_vignette_bg.texture = MedievalTheme.get_tex("res://assets/arena/%s.png" % ("win_bg" if is_victory else "lose_bg"))
	_vignette_bg.visible = true

	_title_lbl.text = "You Win!" if is_victory else "Match Over"
	var w_name: String = str(name_lookup.get(winner_id, winner_id))
	_desc_lbl.text = "%s won the match in %d turns." % [w_name, int(state.get("turn_number", 0))]
	_sub_lbl.visible = true
	_sub_lbl.text = "Final Standings"

	var rank_box: VBoxContainer = VBoxContainer.new()
	rank_box.add_theme_constant_override("separation", 6)
	var placements: Array = state.get("placements", []) as Array
	for r_i: int in range(placements.size()):
		var pid: String = str(placements[r_i])
		var row_lbl: Label = Label.new()
		row_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var mark: String = "  •  You" if pid == local_id else ""
		row_lbl.text = "#%d  %s%s" % [r_i + 1, str(name_lookup.get(pid, pid)), mark]
		MedievalTheme.style_label(row_lbl, 18 if r_i == 0 else 15, MedievalTheme.COL_CRIMSON if r_i == 0 else MedievalTheme.COL_INK, MedievalTheme.FONT_UI_BOLD_PATH)
		rank_box.add_child(row_lbl)
	_cards_row.add_child(rank_box)

	var replay_btn: Button = Button.new()
	replay_btn.text = "Play Again"
	replay_btn.custom_minimum_size = Vector2(180.0, 48.0)
	MedievalTheme.style_button(replay_btn, "crimson", 19)
	replay_btn.pressed.connect(func() -> void: play_again_requested.emit())
	_footer_row.add_child(replay_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Main Menu"
	menu_btn.custom_minimum_size = Vector2(160.0, 48.0)
	MedievalTheme.style_button(menu_btn, "slate", 18)
	menu_btn.pressed.connect(func() -> void: quit_to_menu_requested.emit())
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
	for box: Node in [_cards_row, _buttons_row, _footer_row]:
		for c: Node in box.get_children():
			c.queue_free()


func _extract_queue_id(entry: Variant) -> String:
	if entry is Dictionary:
		return str((entry as Dictionary).get("player_id", ""))
	return str(entry)
