class_name LanLobbyScreen
extends Control

## 1-Network LAN Lobby supporting ENet Hosting (with local IP display + Bot slot fill 2-6P), UDP 7778 discovery, and manual IP connect.

signal back_requested()
signal match_ready_to_play()

@onready var _bg_rect: TextureRect = $BgRect
@onready var _top_panel: PanelContainer = $SafeMargin/VBox/TopBar
@onready var _back_btn: Button = $SafeMargin/VBox/TopBar/HBox/BackButton
@onready var _title_lbl: Label = $SafeMargin/VBox/TopBar/HBox/TitleLabel
@onready var _identity_lbl: Label = $SafeMargin/VBox/TopBar/HBox/IdentityLabel

@onready var _left_panel: PanelContainer = $SafeMargin/VBox/Columns/LeftPanel
@onready var _right_panel: PanelContainer = $SafeMargin/VBox/Columns/RightPanel
@onready var _room_name_input: LineEdit = $SafeMargin/VBox/Columns/LeftPanel/VBox/HostBox/RoomNameInput
@onready var _host_btn: Button = $SafeMargin/VBox/Columns/LeftPanel/VBox/HostBox/HostButton
@onready var _host_info_lbl: Label = $SafeMargin/VBox/Columns/LeftPanel/VBox/HostBox/HostInfoLabel

@onready var _ip_input: LineEdit = $SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/ManualRow/IpInput
@onready var _port_input: LineEdit = $SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/ManualRow/PortInput
@onready var _join_ip_btn: Button = $SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/ManualRow/JoinIpButton
@onready var _rooms_list: VBoxContainer = $SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/RoomsScroll/RoomsList
@onready var _status_lbl: Label = $SafeMargin/VBox/Columns/LeftPanel/VBox/StatusLabel

@onready var _seats_title: Label = $SafeMargin/VBox/Columns/RightPanel/VBox/SeatsTitle
@onready var _seats_list: VBoxContainer = $SafeMargin/VBox/Columns/RightPanel/VBox/SeatsScroll/SeatsList
@onready var _bot_bar: HBoxContainer = $SafeMargin/VBox/Columns/RightPanel/VBox/HostControls/BotBar
@onready var _start_btn: Button = $SafeMargin/VBox/Columns/RightPanel/VBox/HostControls/ActionRow/StartButton
@onready var _leave_btn: Button = $SafeMargin/VBox/Columns/RightPanel/VBox/HostControls/ActionRow/LeaveButton

var _net: CoupNetwork
var _audio: AudioController
var _player_name: String = "Player"
var _avatar_key: String = "bard"

var _discovered_rooms: Dictionary = {}
var _bot_cycle_idx: int = 0
var _discovery_started: bool = false
var _bot_add_btns: Array[Array] = []
var _last_lobby_players: Array[Dictionary] = []
var _last_rooms_sig: String = ""
var _stale_check_accum: float = 0.0
var _status_state_key: String = "ready"
var _status_state_args: Array = []
var _connecting: bool = false


func _ready() -> void:
	if theme == null:
		theme = MedievalTheme.build_global_theme()
	UiLayoutHelper.attach_safe_area($SafeMargin as MarginContainer, 40, 26, 40, 26)
	_bg_rect.visible = false
	var tint_rect: ColorRect = get_node_or_null("Tint") as ColorRect
	if tint_rect != null:
		MedievalTheme.apply_clean_backdrop(tint_rect, false)
		MedievalTheme.add_court_frame_overlay(self, 16.0, tint_rect.get_index() + 1)
	else:
		MedievalTheme.add_court_frame_overlay(self, 16.0, 1)

	_top_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 20.0, 12.0))
	_left_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 22.0, 18.0))
	_right_panel.add_theme_stylebox_override("panel", MedievalTheme.make_panel_box("wood", 22.0, 18.0))

	MedievalTheme.style_label(_title_lbl, 24, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_DISPLAY_PATH, 0, true)
	MedievalTheme.style_label(_identity_lbl, 15, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_UI_BOLD_PATH)
	MedievalTheme.style_label(_host_info_lbl, 14, MedievalTheme.COL_GOLD, MedievalTheme.FONT_UI_BOLD_PATH)
	MedievalTheme.style_label(_status_lbl, 14, MedievalTheme.COL_PARCHMENT, MedievalTheme.FONT_UI_MED_PATH)
	MedievalTheme.style_label(_seats_title, 20, MedievalTheme.COL_GOLD, MedievalTheme.FONT_DISPLAY_PATH, 0, true)

	for lbl_node: Node in find_children("*Header*", "Label", true, false):
		var lbl: Label = lbl_node as Label
		MedievalTheme.style_label(lbl, 17, MedievalTheme.COL_MINT_BRIGHT, MedievalTheme.FONT_DISPLAY_PATH)

	MedievalTheme.style_button(_back_btn, "slate", 16)
	MedievalTheme.style_button(_host_btn, "mint", 18)
	MedievalTheme.style_button(_join_ip_btn, "slate", 16)
	MedievalTheme.style_button(_start_btn, "amber", 21, true)
	MedievalTheme.style_button(_leave_btn, "slate", 16)

	_build_add_bot_buttons()

	_back_btn.pressed.connect(_on_back_pressed)
	_host_btn.pressed.connect(_on_host_pressed)
	_join_ip_btn.pressed.connect(_on_join_ip_pressed)
	_start_btn.pressed.connect(_on_start_match_pressed)
	_leave_btn.pressed.connect(_on_leave_room_pressed)

	_apply_locale_texts()
	_refresh_room_controls_state(false, false)
	_rebuild_rooms_list()
	_on_lobby_updated([])
	CoupLocale.register_listener(_apply_locale_texts)
	_host_btn.grab_focus()


func _exit_tree() -> void:
	cleanup_before_exit()
	CoupLocale.unregister_listener(_apply_locale_texts)


func handle_back_action() -> void:
	_on_back_pressed()


func cleanup_before_exit() -> void:
	if _net != null:
		if _net.room_discovered.is_connected(_on_room_discovered):
			_net.room_discovered.disconnect(_on_room_discovered)
		if _net.lobby_updated.is_connected(_on_lobby_updated):
			_net.lobby_updated.disconnect(_on_lobby_updated)
		if _net.connected_to_room.is_connected(_on_connected_to_room):
			_net.connected_to_room.disconnect(_on_connected_to_room)
		if _net.connection_failed.is_connected(_on_connection_failed):
			_net.connection_failed.disconnect(_on_connection_failed)
		if _net.host_disconnected.is_connected(_on_host_disconnected):
			_net.host_disconnected.disconnect(_on_host_disconnected)
		if _net.game_started.is_connected(_on_game_started):
			_net.game_started.disconnect(_on_game_started)


func _set_status(loc_key: String, args: Array = []) -> void:
	_status_state_key = loc_key
	_status_state_args = args
	_status_lbl.text = CoupLocale.t(loc_key, args) if not loc_key.is_empty() else ""


func _apply_locale_texts() -> void:
	if not is_inside_tree():
		return
	_back_btn.text = CoupLocale.t("back")
	_title_lbl.text = CoupLocale.t("lan_title")
	_identity_lbl.text = "%s (%s)" % [_player_name, CoupLocale.avatar_label(_avatar_key)]
	_host_btn.text = CoupLocale.t("host_room")
	_join_ip_btn.text = CoupLocale.t("join_ip")
	_start_btn.text = CoupLocale.t("start_match")
	_leave_btn.text = CoupLocale.t("leave")
	var hdr_host: Label = get_node_or_null("SafeMargin/VBox/Columns/LeftPanel/VBox/HostBox/HeaderHost") as Label
	if hdr_host != null:
		hdr_host.text = CoupLocale.t("create_room")
	var hdr_join: Label = get_node_or_null("SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/HeaderJoin") as Label
	if hdr_join != null:
		hdr_join.text = CoupLocale.t("join_room")
	var hdr_rooms: Label = get_node_or_null("SafeMargin/VBox/Columns/LeftPanel/VBox/JoinBox/HeaderRooms") as Label
	if hdr_rooms != null:
		hdr_rooms.text = CoupLocale.t("avail_rooms")
	for pair: Array in _bot_add_btns:
		var btn: Button = pair[0] as Button
		if is_instance_valid(btn):
			btn.text = CoupLocale.t(str(pair[1]))
	_room_name_input.placeholder_text = CoupLocale.t("room_default")
	if _room_name_input.text == "My Game Room" or _room_name_input.text == "Meja Permainanku":
		_room_name_input.text = CoupLocale.t("room_default")
	if not _status_state_key.is_empty():
		_status_lbl.text = CoupLocale.t(_status_state_key, _status_state_args)
	if _net != null and _net.is_host_node() and _net.multiplayer != null and _net.multiplayer.multiplayer_peer != null:
		var ips: PackedStringArray = _net.get_local_ips()
		var ip_str: String = ", ".join(ips) if not ips.is_empty() else "127.0.0.1"
		_host_info_lbl.text = CoupLocale.t("room_ip_fmt", [ip_str, CoupNetwork.DEFAULT_PORT])
	_last_rooms_sig = "__force__"
	_rebuild_rooms_list()
	_on_lobby_updated(_last_lobby_players)


func _process(delta: float) -> void:
	if not visible:
		return
	var kb_h: int = DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	if kb_h > 0 and (_ip_input.has_focus() or _port_input.has_focus()):
		var shift_y: float = -minf(float(kb_h) * 0.45, 220.0)
		_left_panel.position.y = shift_y
	elif _left_panel.position.y != 0.0:
		_left_panel.position.y = 0.0

	if _discovered_rooms.is_empty():
		return
	_stale_check_accum += delta
	if _stale_check_accum < 0.5:
		return
	_stale_check_accum = 0.0
	var now_ms: int = Time.get_ticks_msec()
	var stale: Array[String] = []
	for k: Variant in _discovered_rooms:
		var info: Dictionary = _discovered_rooms[k] as Dictionary
		if now_ms - int(info.get("_seen_ms", now_ms)) > 4500:
			stale.append(str(k))
	if not stale.is_empty():
		for k: String in stale:
			_discovered_rooms.erase(k)
		_rebuild_rooms_list()


func setup(net: CoupNetwork, audio: AudioController, p_name: String, av_key: String) -> void:
	_net = net
	_audio = audio
	_player_name = p_name
	_avatar_key = av_key
	_identity_lbl.text = "%s (%s)" % [p_name, CoupLocale.avatar_label(av_key)]

	if not _net.room_discovered.is_connected(_on_room_discovered):
		_net.room_discovered.connect(_on_room_discovered)
		_net.lobby_updated.connect(_on_lobby_updated)
		_net.connected_to_room.connect(_on_connected_to_room)
		_net.connection_failed.connect(_on_connection_failed)
		_net.host_disconnected.connect(_on_host_disconnected)
		_net.game_started.connect(_on_game_started)

	if not _net.get_local_player_id().is_empty() and _net.multiplayer != null and _net.multiplayer.multiplayer_peer != null:
		_refresh_room_controls_state(true, _net.is_host_node())
		_on_lobby_updated(_net.get_lobby_players())
		if not _net.is_host_node():
			_set_status("connected_wait")
	elif not _discovery_started:
		var err: int = _net.start_discovery_listener(CoupNetwork.DISCOVERY_PORT)
		_discovery_started = (err == OK)
		_set_status("searching_lan" if _discovery_started else "scan_unavail")


func _build_add_bot_buttons() -> void:
	var bot_specs: Array[Array] = [
		[CoupTypes.BotPersonality.CAUTIOUS, "bot_add_easy"],
		[CoupTypes.BotPersonality.ANALYTICAL, "bot_add_normal"],
		[CoupTypes.BotPersonality.AGGRESSIVE, "bot_add_hard"],
		[CoupTypes.BotPersonality.DECEPTIVE, "bot_add_tricky"],
	]
	_bot_add_btns.clear()
	for item: Array in bot_specs:
		var pers: int = int(item[0])
		var title_key: String = str(item[1])
		var b: Button = Button.new()
		b.text = CoupLocale.t(title_key)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 48.0)
		MedievalTheme.style_button(b, "slate", 13)
		b.pressed.connect(func() -> void:
			_play_click()
			if _net != null and _net.is_host_node():
				_bot_cycle_idx += 1
				var added: Dictionary = _net.add_bot(pers, "%s %d" % [CoupLocale.difficulty_label(pers), _bot_cycle_idx])
				if added.is_empty():
					_set_status("room_full")
		)
		_bot_bar.add_child(b)
		_bot_add_btns.append([b, title_key])


func _on_host_pressed() -> void:
	_play_click()
	if _net == null or _connecting:
		return
	var rname: String = _room_name_input.text.strip_edges()
	var err: int = _net.host_room(rname, _player_name, CoupNetwork.DEFAULT_PORT, _avatar_key)
	if err != OK:
		_set_status("host_port_fail", [CoupNetwork.DEFAULT_PORT])
		return
	var ips: PackedStringArray = _net.get_local_ips()
	var ip_str: String = ", ".join(ips) if not ips.is_empty() else "127.0.0.1"
	_host_info_lbl.text = CoupLocale.t("room_ip_fmt", [ip_str, CoupNetwork.DEFAULT_PORT])
	_set_status("room_open")
	_refresh_room_controls_state(true, true)


func _on_join_ip_pressed() -> void:
	_play_click()
	var ip_str: String = _ip_input.text.strip_edges()
	if ip_str.is_empty():
		ip_str = "127.0.0.1"
	var port_num: int = int(_port_input.text.strip_edges())
	if port_num <= 0:
		port_num = CoupNetwork.DEFAULT_PORT
	_join_target(ip_str, port_num)


func _join_target(ip_str: String, port_num: int) -> void:
	if _net == null or _connecting:
		return
	_connecting = true
	_host_btn.disabled = true
	_join_ip_btn.disabled = true
	_set_status("connecting_to", [ip_str, port_num])
	_last_rooms_sig = "__force__"
	_rebuild_rooms_list()
	var err: int = _net.join_room(ip_str, port_num, _player_name, "", _avatar_key)
	if err != OK:
		_connecting = false
		_refresh_room_controls_state(false, false)
		_set_status("failed_connect", [ip_str, port_num])
		_last_rooms_sig = "__force__"
		_rebuild_rooms_list()


func _on_room_discovered(room_info: Dictionary) -> void:
	var key: String = "%s:%d" % [str(room_info.get("host_ip", "")), int(room_info.get("port", 7777))]
	var copy: Dictionary = room_info.duplicate()
	copy["_seen_ms"] = Time.get_ticks_msec()
	_discovered_rooms[key] = copy
	_rebuild_rooms_list()


func _rebuild_rooms_list() -> void:
	var keys: Array = _discovered_rooms.keys()
	keys.sort()
	var sig_parts: Array[String] = []
	for k: Variant in keys:
		var info: Dictionary = _discovered_rooms[k] as Dictionary
		sig_parts.append("%s:%s:%s:%d:%d:%s" % [
			str(k),
			str(info.get("room_name", "")),
			str(info.get("host_name", "")),
			int(info.get("players", 1)),
			int(info.get("max_players", 6)),
			"1" if _connecting else "0",
		])
	var next_sig: String = "|".join(sig_parts)
	if next_sig == _last_rooms_sig:
		return
	_last_rooms_sig = next_sig

	for c: Node in _rooms_list.get_children():
		c.queue_free()
	if _discovered_rooms.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = CoupLocale.t("no_rooms")
		empty_lbl.clip_text = true
		empty_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		MedievalTheme.style_label(empty_lbl, 14, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
		_rooms_list.add_child(empty_lbl)
		return

	for k: Variant in keys:
		var info: Dictionary = _discovered_rooms[k] as Dictionary
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.text = "%s (%s) %d/%d" % [
			str(info.get("room_name", "Room")),
			str(info.get("host_name", "Host")),
			int(info.get("players", 1)),
			int(info.get("max_players", 6)),
		]
		MedievalTheme.style_label(lbl, 14, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)

		var jbtn: Button = Button.new()
		jbtn.text = CoupLocale.t("join")
		jbtn.disabled = _connecting
		jbtn.mouse_filter = Control.MOUSE_FILTER_PASS
		jbtn.custom_minimum_size = Vector2(84.0, 48.0)
		MedievalTheme.style_button(jbtn, "amber", 15, false)
		var host_ip: String = str(info.get("host_ip", "127.0.0.1"))
		var host_port: int = int(info.get("port", CoupNetwork.DEFAULT_PORT))
		jbtn.pressed.connect(func() -> void:
			_play_click()
			_join_target(host_ip, host_port)
		)
		row.add_child(lbl)
		row.add_child(jbtn)
		_rooms_list.add_child(row)


func _on_connected_to_room(_local_id: String, _tok: String) -> void:
	_connecting = false
	var is_host: bool = _net != null and _net.is_host_node()
	_refresh_room_controls_state(true, is_host)
	if not is_host:
		_set_status("connected_wait")


func _on_lobby_updated(players: Array[Dictionary]) -> void:
	_last_lobby_players = players.duplicate(true)
	for c: Node in _seats_list.get_children():
		c.queue_free()
	var is_host: bool = _net != null and _net.is_host_node()
	_seats_title.text = CoupLocale.t("players_count", [players.size()])
	if players.is_empty():
		var guide_lbl: Label = Label.new()
		guide_lbl.text = CoupLocale.t("seats_empty")
		guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		MedievalTheme.style_label(guide_lbl, 14, MedievalTheme.COL_MUTED_LIGHT, MedievalTheme.FONT_UI_MED_PATH)
		_seats_list.add_child(guide_lbl)
		_start_btn.disabled = true
		return
	for p: Dictionary in players:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var av: TextureRect = TextureRect.new()
		av.custom_minimum_size = Vector2(36.0, 36.0)
		av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var is_bot: bool = bool(p.get("is_bot", false))
		var pers: int = int(p.get("bot_personality", 0))
		var player_av: String = str(p.get("avatar_key", _avatar_key))
		av.texture = MedievalTheme.get_avatar_texture(player_av, is_bot, pers)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var seat_idx: int = int(p.get("seat_index", 0)) + 1
		var tag: String = CoupLocale.difficulty_label(pers) if is_bot else (CoupLocale.t("host_tag") if seat_idx == 1 else CoupLocale.t("guest_tag"))
		lbl.text = "%d. %s (%s)" % [seat_idx, str(p.get("name", "Player")), tag]
		MedievalTheme.style_label(lbl, 15, MedievalTheme.COL_PARCHMENT_LIGHT, MedievalTheme.FONT_UI_BOLD_PATH)

		row.add_child(av)
		row.add_child(lbl)

		if is_host and is_bot:
			var rm_btn: Button = Button.new()
			rm_btn.text = CoupLocale.t("remove")
			rm_btn.mouse_filter = Control.MOUSE_FILTER_PASS
			rm_btn.custom_minimum_size = Vector2(96.0, 48.0)
			MedievalTheme.style_button(rm_btn, "crimson", 14)
			var pid: String = str(p.get("id", ""))
			rm_btn.pressed.connect(func() -> void:
				_play_click()
				if _net != null:
					_net.remove_bot(pid)
			)
			row.add_child(rm_btn)

		_seats_list.add_child(row)

	_start_btn.disabled = not is_host or players.size() < 2


func _on_start_match_pressed() -> void:
	_play_click()
	if _net != null and _net.is_host_node():
		var res: Dictionary = _net.start_match()
		if not bool(res.get("ok", false)):
			_status_state_key = ""
			_status_lbl.text = CoupLocale.localize_error(str(res.get("error", "k:err_match_inactive")))


func _on_leave_room_pressed() -> void:
	_play_sfx("back")
	_connecting = false
	if _net != null:
		_net.stop_network()
		_discovery_started = (_net.start_discovery_listener(CoupNetwork.DISCOVERY_PORT) == OK)
	_host_info_lbl.text = ""
	_set_status("left_room")
	_refresh_room_controls_state(false, false)
	_last_rooms_sig = "__force__"
	_rebuild_rooms_list()
	_host_btn.grab_focus()
	for c: Node in _seats_list.get_children():
		c.queue_free()
	_on_lobby_updated([])


func _on_back_pressed() -> void:
	_play_sfx("back")
	_connecting = false
	if _net != null:
		_net.stop_network()
	_discovery_started = false
	back_requested.emit()


func _on_connection_failed(reason: String) -> void:
	_connecting = false
	_refresh_room_controls_state(false, false)
	_status_state_key = ""
	_status_lbl.text = CoupLocale.localize_error(reason)
	_last_rooms_sig = "__force__"
	_rebuild_rooms_list()


func _on_host_disconnected() -> void:
	_connecting = false
	_set_status("host_left")
	_refresh_room_controls_state(false, false)
	_last_rooms_sig = "__force__"
	_rebuild_rooms_list()
	_on_lobby_updated([])
	_host_btn.grab_focus()


func _on_game_started() -> void:
	match_ready_to_play.emit()


func _refresh_room_controls_state(in_room: bool, is_host: bool) -> void:
	_host_btn.disabled = in_room
	_join_ip_btn.disabled = in_room
	_bot_bar.visible = in_room and is_host
	_start_btn.visible = in_room and is_host
	_leave_btn.visible = in_room
	if in_room:
		if is_host and _start_btn.visible:
			_start_btn.grab_focus()
		elif _leave_btn.visible:
			_leave_btn.grab_focus()


func _play_click() -> void:
	_play_sfx("click")


func _play_sfx(key: String) -> void:
	if _audio != null:
		_audio.play_sfx(key)
