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


func _ready() -> void:
	CoupLocale.ensure_loaded()
	theme = MedievalTheme.build_global_theme()
	_cached_name = CoupLocale.get_player_name()
	_cached_avatar = CoupLocale.get_avatar_key()
	if _audio != null:
		_audio.set_bgm_muted(CoupLocale.is_bgm_muted())
		_audio.set_sfx_muted(CoupLocale.is_sfx_muted())
	_curtain.color = Color(0.082, 0.114, 0.149, 0.0)
	_curtain.visible = false

	_modals.quit_to_menu_requested.connect(_on_quit_to_menu)
	_modals.play_again_requested.connect(_on_play_again)
	_network.game_started.connect(_on_network_game_started)

	_show_main_menu(false)
	if _loading != null:
		_loading.bind_audio(_audio)
		_loading.start_boot_sequence()


func _show_main_menu(animate: bool = true) -> void:
	_modals.hide_modal()
	_network.stop_network()
	var menu: MainMenuScreen = _menu_scene.instantiate() as MainMenuScreen
	menu.bind_audio(_audio)
	menu.solo_start_requested.connect(_on_solo_start)
	menu.lan_lobby_requested.connect(_on_open_lan_lobby)
	menu.rules_requested.connect(func() -> void: _modals.show_rules_cheat_sheet())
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
		_open_game_table(true)


func _on_quit_to_menu() -> void:
	_show_main_menu(true)


func _on_play_again() -> void:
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


func _swap_screen(next_screen: Control, animate: bool, post_bind: Callable = Callable()) -> void:
	if not animate:
		if _active_screen != null:
			_active_screen.queue_free()
		_active_screen = next_screen
		_screen_host.add_child(_active_screen)
		if post_bind.is_valid():
			post_bind.call()
		return

	_curtain.visible = true
	_curtain.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(_curtain, "modulate:a", 1.0, 0.16)
	tw.tween_callback(func() -> void:
		if _active_screen != null:
			_active_screen.queue_free()
		_active_screen = next_screen
		_screen_host.add_child(_active_screen)
		if post_bind.is_valid():
			post_bind.call()
	)
	tw.tween_property(_curtain, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void: _curtain.visible = false)
