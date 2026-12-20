class_name MainCoordinator
extends Control

## Root Coordinator switching cleanly between MainMenu, LanLobby, and GameTable with parchment curtain transitions (N16).

@onready var _network: CoupNetwork = $CoupNetwork
@onready var _audio: AudioController = $AudioController
@onready var _screen_host: Control = $ScreenHost
@onready var _modals: ModalsController = $ModalsController
@onready var _curtain: ColorRect = $TransitionCurtain
@onready var _loading: LoadingOverlay = $LoadingOverlay

var _menu_scene: PackedScene = preload("res://scenes/main_menu.tscn")
var _lobby_scene: PackedScene = preload("res://scenes/lan_lobby.tscn")
var _table_scene: PackedScene = preload("res://scenes/game_table.tscn")

var _active_screen: Control
var _cached_name: String = "Player"
var _cached_avatar: String = "bard"
var _cached_solo_count: int = 4
var _cached_solo_mode: String = "mixed"
var _in_solo_mode: bool = true
var _swap_tween: Tween


func _ready() -> void:
	CoupLocale.ensure_loaded()
	theme = MedievalTheme.build_global_theme()
	get_tree().set_quit_on_go_back(false)
	_modals.z_index = 50
	_curtain.z_index = 60
	_loading.z_index = 70
	_cached_name = CoupLocale.get_player_name()
	_cached_avatar = CoupLocale.get_avatar_key()
	if _audio != null:
		_audio.set_bgm_volume(CoupLocale.get_bgm_volume())
		_audio.set_sfx_volume(CoupLocale.get_sfx_volume())
		_audio.set_bgm_muted(CoupLocale.is_bgm_muted())
		_audio.set_sfx_muted(CoupLocale.is_sfx_muted())
	if _modals != null:
		_modals.bind_audio(_audio)
	_curtain.color = Color(0.082, 0.114, 0.149, 0.0)
	_curtain.visible = false

	_modals.quit_to_menu_requested.connect(_on_quit_to_menu)
	_modals.play_again_requested.connect(_on_play_again)
	_network.game_started.connect(_on_network_game_started)

	_show_main_menu(false)
	if _loading != null:
		_loading.bind_audio(_audio)
		_loading.start_boot_sequence()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_android_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("mobile"):
			_set_app_backgrounded(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if OS.has_feature("mobile"):
			_set_app_backgrounded(false)


func _set_app_backgrounded(bg: bool) -> void:
	if _audio != null:
		_audio.set_app_paused(bg)
	if _active_screen is GameTableScreen and _in_solo_mode:
		(_active_screen as GameTableScreen).set_background_paused(bg)


func _handle_android_back() -> void:
	if _loading != null and _loading.visible:
		return
	if _modals != null and _modals.visible:
		if _modals.is_showing_settings():
			_modals.hide_modal()
			_modals.settings_closed.emit()
		elif _modals.is_showing_rules():
			_modals.hide_modal()
		elif _modals.is_showing_game_over() or _modals.is_showing_host_left():
			_on_quit_to_menu()
		return
	if _active_screen is GameTableScreen:
		if (_active_screen as GameTableScreen).handle_back_action():
			return
		_on_quit_to_menu()
	elif _active_screen is LanLobbyScreen:
		(_active_screen as LanLobbyScreen).handle_back_action()
	elif _active_screen is MainMenuScreen:
		if (_active_screen as MainMenuScreen).handle_back_action():
			return
		get_tree().quit()


func _show_main_menu(animate: bool = true) -> void:
	_modals.hide_modal()
	_cleanup_screen(_active_screen)
	_network.stop_network()
	var menu: MainMenuScreen = _menu_scene.instantiate() as MainMenuScreen
	menu.bind_audio(_audio)
	menu.solo_start_requested.connect(_on_solo_start)
	menu.lan_lobby_requested.connect(_on_open_lan_lobby)
	menu.settings_requested.connect(func() -> void: _modals.show_settings_modal(true))
	_swap_screen(menu, animate, func() -> void: _audio.play_bgm("menu", true))


func _on_solo_start(p_name: String, avatar_key: String, total_players: int, bot_mode: String) -> void:
	_cached_name = p_name
	_cached_avatar = avatar_key
	_cached_solo_count = total_players
	_cached_solo_mode = bot_mode
	_in_solo_mode = true
	_launch_solo_match()


func _launch_solo_match() -> void:
	_modals.hide_modal()
	_cleanup_screen(_active_screen)
	_network.host_offline_solo(_cached_name, _cached_avatar)
	var personalities: Array[int] = _resolve_bot_personalities(_cached_solo_mode)
	var bot_titles: Array[String] = ["Bot Clara", "Bot Bruno", "Bot Elena", "Bot Darius", "Bot Marcus"]
	for i: int in range(_cached_solo_count - 1):
		var pers: int = personalities[i % personalities.size()]
		var bname: String = "%s" % bot_titles[i % bot_titles.size()]
		_network.add_bot(pers, bname)

	var res: Dictionary = _network.start_match()
	if bool(res.get("ok", false)):
		_open_game_table(true)


func _on_open_lan_lobby(p_name: String, avatar_key: String) -> void:
	_modals.hide_modal()
	_cleanup_screen(_active_screen)
	_cached_name = p_name
	_cached_avatar = avatar_key
	_in_solo_mode = false
	var lobby: LanLobbyScreen = _lobby_scene.instantiate() as LanLobbyScreen
	lobby.back_requested.connect(func() -> void: _show_main_menu(true))
	lobby.match_ready_to_play.connect(func() -> void: _open_game_table(true))
	_swap_screen(lobby, true, func() -> void:
		lobby.setup(_network, _audio, p_name, avatar_key)
		_audio.play_bgm("menu", true)
	)


func _open_game_table(animate: bool) -> void:
	_modals.hide_modal()
	_cleanup_screen(_active_screen)
	var table: GameTableScreen = _table_scene.instantiate() as GameTableScreen
	table.exit_match_requested.connect(_on_quit_to_menu)
	table.rules_requested.connect(func() -> void: _modals.show_rules_cheat_sheet())
	table.settings_requested.connect(func() -> void: _modals.show_settings_modal(false))
	if animate and _loading != null:
		_loading.start_match_transition(
			CoupLocale.t("loading_match"),
			CoupLocale.t("loading_shuffle"),
			func() -> void:
				_swap_screen(table, false, func() -> void:
					table.bind_services(_network, _audio, _modals, _cached_avatar)
					_audio.play_bgm("calm", true)
				),
			func() -> void:
				if is_instance_valid(table):
					table.play_opening_deal()
		)
	else:
		_swap_screen(table, false, func() -> void:
			table.bind_services(_network, _audio, _modals, _cached_avatar)
			_audio.play_bgm("calm", true)
		)


func _on_network_game_started() -> void:
	if not _network.is_host_node() and _active_screen is GameTableScreen:
		_cleanup_screen(_active_screen)
		_open_game_table(true)


func _on_quit_to_menu() -> void:
	_show_main_menu(true)


func _on_play_again() -> void:
	_modals.hide_modal()
	_cleanup_screen(_active_screen)
	_cached_name = CoupLocale.get_player_name()
	_cached_avatar = CoupLocale.get_avatar_key()
	if _in_solo_mode:
		_launch_solo_match()
	elif _network.is_host_node():
		_network.update_local_profile(_cached_name, _cached_avatar)
		var res: Dictionary = _network.start_match()
		if bool(res.get("ok", false)):
			_open_game_table(true)
	else:
		_on_open_lan_lobby(_cached_name, _cached_avatar)


func _resolve_bot_personalities(mode: String) -> Array[int]:
	match mode:
		"easy", "cautious":
			return [CoupTypes.BotPersonality.CAUTIOUS]
		"normal", "analytical":
			return [CoupTypes.BotPersonality.ANALYTICAL]
		"hard", "aggressive":
			return [CoupTypes.BotPersonality.AGGRESSIVE]
		"tricky", "deceptive":
			return [CoupTypes.BotPersonality.DECEPTIVE]
		_:
			return [
				CoupTypes.BotPersonality.ANALYTICAL,
				CoupTypes.BotPersonality.DECEPTIVE,
				CoupTypes.BotPersonality.AGGRESSIVE,
				CoupTypes.BotPersonality.CAUTIOUS,
			]


func _cleanup_screen(scr: Control) -> void:
	if is_instance_valid(scr) and scr.has_method("cleanup_before_exit"):
		scr.call("cleanup_before_exit")


func _swap_screen(next_screen: Control, animate: bool, post_bind: Callable = Callable()) -> void:
	if _swap_tween != null and _swap_tween.is_valid():
		_swap_tween.kill()
		_swap_tween = null
	if not animate:
		_curtain.visible = false
		_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_instance_valid(_active_screen):
			_cleanup_screen(_active_screen)
			_active_screen.queue_free()
		_active_screen = next_screen
		_screen_host.add_child(_active_screen)
		if post_bind.is_valid():
			post_bind.call()
		return

	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	_curtain.visible = true
	_curtain.modulate.a = 0.0
	_swap_tween = create_tween()
	_swap_tween.tween_property(_curtain, "modulate:a", 1.0, 0.16)
	_swap_tween.tween_callback(func() -> void:
		if is_instance_valid(_active_screen):
			_cleanup_screen(_active_screen)
			_active_screen.queue_free()
		_active_screen = next_screen
		_screen_host.add_child(_active_screen)
		if post_bind.is_valid():
			post_bind.call()
	)
	_swap_tween.tween_property(_curtain, "modulate:a", 0.0, 0.18)
	_swap_tween.tween_callback(func() -> void:
		_curtain.visible = false
		_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	)
