# res://tests/test_runner.gd
# godot --headless --path . --script res://tests/test_runner.gd
extends SceneTree

var passed: int = 0
var failed: int = 0

var _live_main: MainCoordinator = null
var _live_stage: int = 0
var _live_elapsed: float = 0.0
var _finished: bool = false


func _initialize() -> void:
	var tests: Array[String] = [
		"test_medieval_cards_and_frames_load",
		"test_arena_branding_and_avatars_load",
		"test_ui_panels_buttons_coins_icons_load",
		"test_fonts_shaders_and_audio_load",
		"test_ui_scripts_and_scenes_instantiate",
		"test_landscape_horseshoe_seat_geometry",
	]
	for t: String in tests:
		if call(t) != true:
			failed += 1
			push_error("FAIL %s: did not finish" % t)

	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert_true(main_packed != null, "solo_main_packed")
	if main_packed != null:
		_live_main = main_packed.instantiate() as MainCoordinator
		assert_true(_live_main != null, "solo_main_inst")
		if _live_main != null:
			get_root().add_child(_live_main)
			return
	_finish_suite()


func _process(delta: float) -> bool:
	if _finished:
		return _finished
	if _live_stage == 2:
		_finish_suite()
		return true
	if _live_main == null:
		return false
	_live_elapsed += delta

	if _live_stage == 0 and _live_main.is_node_ready():
		_live_stage = 1
		_live_main._on_solo_start("Tester", "bard", 4, "mixed")
		var net: CoupNetwork = _live_main.get_node("CoupNetwork") as CoupNetwork
		var modals: ModalsController = _live_main.get_node("ModalsController") as ModalsController
		assert_true(net != null and net.is_host_node(), "solo_net_host")
		assert_true(modals != null, "solo_modals_ready")
		var st: Dictionary = net.get_local_state()
		assert_true(int(st.get("phase", -1)) == CoupTypes.Phase.ACTION, "solo_initial_action_phase")
		assert_true((st.get("players", []) as Array).size() == 4, "solo_four_players")

		modals.show_rules_cheat_sheet()
		assert_true(modals.is_showing_rules(), "solo_rules_modal_opens")
		modals.hide_modal()
		assert_true(not modals.is_showing_rules(), "solo_rules_modal_closes")

		var chat_log_hits: Array = []
		net.chat_message_received.connect(func(_sid: String, _sn: String, txt: String, _em: bool) -> void:
			chat_log_hits.append(txt)
		)
		net.send_chat_message("Bluff!", true)
		assert_true(chat_log_hits.size() == 1 and chat_log_hits[0] == "Bluff!", "solo_chat_emote_emits")

		var cur_pid: String = str(st.get("current_player_id", ""))
		var prev_ver: int = int(st.get("state_version", 0))
		if cur_pid == net.get_local_player_id():
			net.send_declare_action(CoupTypes.ActionType.TAX, "")
		else:
			net.step_bot_once()
		var st_after: Dictionary = net.get_local_state()
		assert_true(int(st_after.get("state_version", 0)) > prev_ver, "solo_turn_advances_state")
		_live_elapsed = 0.0
	elif _live_stage == 1 and _live_elapsed >= 1.10:
		var screen_host: Control = _live_main.get_node("ScreenHost") as Control
		assert_true(screen_host != null and screen_host.get_child_count() == 1, "solo_game_table_mounted")
		if screen_host != null and screen_host.get_child_count() == 1:
			var active: Node = screen_host.get_child(0)
			assert_true(active is GameTableScreen, "solo_active_is_gametable")
			if active is GameTableScreen:
				var tbl: GameTableScreen = active as GameTableScreen
				assert_true(tbl._local_card_views.size() == 2, "local_cards_count")
				for ci: int in range(tbl._local_card_views.size()):
					var card_v: CardView = tbl._local_card_views[ci]
					assert_true(card_v.modulate.a > 0.9, "local_card_visible_%d" % ci)
					assert_true(card_v.position.distance_to(card_v.rest_local_pos) < 1.0, "local_card_rest_pos_%d" % ci)

		_live_stage = 3
		_live_elapsed = 0.0
		_live_main._on_open_lan_lobby("Tester", "bard")
		return false
	elif _live_stage == 3 and _live_elapsed >= 0.35:
		var screen_host_lobby: Control = _live_main.get_node("ScreenHost") as Control
		var lobby_mounted: bool = screen_host_lobby != null and screen_host_lobby.get_child_count() >= 1 and (screen_host_lobby.get_child(screen_host_lobby.get_child_count() - 1) is LanLobbyScreen)
		assert_true(lobby_mounted, "lan_lobby_mounted_cleanly")
		_live_stage = 2
		_live_elapsed = 0.0
		var ac: Node = _live_main.get_node_or_null("AudioController")
		if ac != null and ac.has_method("stop_all"):
			ac.call("stop_all")
		_live_main.queue_free()
		_live_main = null
		return false
	elif _live_stage == 3:
		return false
	elif _live_stage == 2:
		if _live_elapsed < 0.15:
			return false
		_finish_suite()
		return true
	elif _live_elapsed >= 3.0:
		failed += 1
		push_error("FAIL solo_live_timeout")
		if is_instance_valid(_live_main):
			_live_main.free()
			_live_main = null
		_finish_suite()
		return true
	return false


func _finish_suite() -> void:
	if _finished:
		return
	_finished = true
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s" % label)


func _assert_resource_batch(prefix: String, items: Array[String], suffix: String, tag: String) -> void:
	for item: String in items:
		var path: String = "%s%s%s" % [prefix, item, suffix]
		assert_true(ResourceLoader.exists(path), "%s:%s" % [tag, item])


func test_medieval_cards_and_frames_load() -> bool:
	var roles: Array[String] = ["duke", "assassin", "captain", "ambassador", "contessa"]
	_assert_resource_batch("res://assets/cards/composed/", roles, "_card.png", "composed_card")
	_assert_resource_batch("res://assets/cards/medals/medal_", roles, ".png", "medal")
	assert_true(ResourceLoader.exists("res://assets/cards/frame/card_frame_medieval.png"), "card_frame_medieval")
	assert_true(ResourceLoader.exists("res://assets/cards/png/card_back.png"), "card_back")
	return true


func test_arena_branding_and_avatars_load() -> bool:
	var arena: Array[String] = ["table_bg", "treasury_dish", "menu_bg", "lobby_bg", "win_bg", "lose_bg", "clouds_overlay"]
	_assert_resource_batch("res://assets/arena/", arena, ".png", "arena")
	var branding: Array[String] = ["app_icon", "app_icon_fg", "wordmark"]
	_assert_resource_batch("res://assets/branding/", branding, ".png", "branding")
	var avatars: Array[String] = [
		"avatar_bard", "avatar_knight", "avatar_merchant", "avatar_alchemist",
		"avatar_bot_analytical", "avatar_bot_aggressive", "avatar_bot_deceptive", "avatar_bot_cautious",
		"avatar_frame_normal", "avatar_frame_active", "avatar_frame_target", "avatar_frame_eliminated",
	]
	_assert_resource_batch("res://assets/avatars/", avatars, ".png", "avatar")
	return true


func test_ui_panels_buttons_coins_icons_load() -> bool:
	assert_true(ResourceLoader.exists("res://assets/ui/exposed_stamp.png"), "exposed_stamp")
	var panels: Array[String] = ["panel_wood", "panel_parchment", "seat_plate", "banner_scroll", "timer_bg", "timer_fill"]
	_assert_resource_batch("res://assets/ui/panels/", panels, ".png", "panel")
	var buttons: Array[String] = ["button_parchment", "button_crimson", "button_amber", "button_moss", "button_slate"]
	_assert_resource_batch("res://assets/ui/buttons/", buttons, ".png", "button")
	var coins: Array[String] = ["coin_1", "coin_stack_5", "coin_stack_10", "coin_pouch"]
	_assert_resource_batch("res://assets/ui/coins/", coins, ".png", "coin")
	var icons: Array[String] = [
		"income", "foreign_aid", "coup", "tax", "assassinate", "steal", "exchange",
		"challenge", "block", "pass", "lan", "help", "settings", "sound", "music",
		"exit", "eliminated", "target_reticle", "host_crown",
	]
	_assert_resource_batch("res://assets/ui/icons/icon_", icons, ".png", "icon")
	var vfx_assets: Array[String] = [
		"burn_noise", "clash_swords", "confetti_wax", "coup_seal",
		"dagger_blade", "eliminated_scrawl", "shield_crest", "slash_arc", "spark_grain",
	]
	_assert_resource_batch("res://assets/ui/vfx/vfx_", vfx_assets, ".png", "vfx")
	return true


func test_fonts_shaders_and_audio_load() -> bool:
	var fonts: Array[String] = [
		"UnifrakturCook-Bold", "Almendra-Bold", "Almendra-Regular", "AlegreyaSans-Bold", "AlegreyaSans-Medium",
	]
	_assert_resource_batch("res://assets/fonts/", fonts, ".ttf", "font")
	assert_true(ResourceLoader.exists("res://shaders/card_dissolve.gdshader"), "shader_dissolve")
	assert_true(ResourceLoader.exists("res://shaders/banner_sway.gdshader"), "shader_banner")
	assert_true(ResourceLoader.exists("res://audio/default_bus_layout.tres"), "audio_bus_layout")

	var bgms: Array[String] = ["bgm_menu_lute", "bgm_arena_calm", "bgm_arena_tense", "stinger_win", "stinger_lose"]
	_assert_resource_batch("res://assets/audio/bgm/", bgms, ".wav", "bgm")
	var sfx_medieval: Array[String] = [
		"sfx_sword_clash", "sfx_shield_block", "sfx_dagger_strike", "sfx_scroll_open", "sfx_coup_stamp", "sfx_wood_click",
		"sfx_turn_chime", "sfx_timer_tick",
	]
	_assert_resource_batch("res://assets/audio/sfx/", sfx_medieval, ".wav", "sfx_medieval")
	for ph_val: int in [0, 1, 2, 3, 4, 5, 6, 7]:
		var ph_lbl: String = CoupTypes.get_phase_label(ph_val)
		assert_true(not ph_lbl.is_empty() and not ph_lbl.contains("_"), "phase_label_clean:%d" % ph_val)
	var sfx_kenney: Array[String] = [
		"back_001", "bong_001", "cardFan1", "cardPlace1", "cardPlace2", "cardShove1",
		"cardShuffle", "cardSlide1", "cardSlide4", "chipLay1", "chipLay2", "chipsHandle1",
		"chipsStack1", "click1", "click3", "confirmation_001", "error_001", "maximize_001",
		"minimize_001", "rollover1", "select_001", "switch1",
	]
	_assert_resource_batch("res://assets/audio/sfx/", sfx_kenney, ".wav", "sfx_kenney")
	return true


func test_ui_scripts_and_scenes_instantiate() -> bool:
	var scripts: Array[String] = [
		"res://scripts/audio/audio_controller.gd",
		"res://scripts/ui/medieval_theme.gd",
		"res://scripts/core/coup_locale.gd",
		"res://scripts/ui/ui_layout_helper.gd",
		"res://scripts/ui/card_view.gd",
		"res://scripts/ui/seat_plate.gd",
		"res://scripts/ui/table_animator.gd",
		"res://scripts/ui/table_surface.gd",
		"res://scripts/ui/modals_controller.gd",
		"res://scripts/ui/loading_overlay.gd",
		"res://scripts/ui/main_menu.gd",
		"res://scripts/ui/lan_lobby.gd",
		"res://scripts/ui/game_table.gd",
		"res://scripts/main.gd",
	]
	for sp: String in scripts:
		var scr: Script = load(sp) as Script
		assert_true(scr != null and scr.can_instantiate(), "script_valid:%s" % sp.get_file())

	var scene_paths: Array[String] = [
		"res://scenes/ui/card_view.tscn",
		"res://scenes/ui/seat_plate.tscn",
		"res://scenes/main_menu.tscn",
		"res://scenes/lan_lobby.tscn",
		"res://scenes/game_table.tscn",
		"res://scenes/main.tscn",
	]
	for path: String in scene_paths:
		var packed: PackedScene = load(path) as PackedScene
		assert_true(packed != null, "scene_loads:%s" % path.get_file())
		if packed != null:
			var inst: Node = packed.instantiate()
			assert_true(inst != null, "scene_instantiates:%s" % path.get_file())
			if inst != null:
				inst.free()
	return true


func test_landscape_horseshoe_seat_geometry() -> bool:
	var table_script: Script = load("res://scripts/ui/game_table.gd") as Script
	assert_true(table_script != null, "game_table_script_loaded")

	var safe_sizes: Array[Vector2] = [
		Vector2(1248.0, 702.0),  # 1280x720 - SafeMargin(16,8,16,10)
		Vector2(1568.0, 702.0),  # 1600x720 (20:9 mobile landscape)
		Vector2(992.0, 750.0),   # 1024x768 (4:3 tablet)
	]
	for safe_sz: Vector2 in safe_sizes:
		var viewport: Rect2 = Rect2(Vector2.ZERO, safe_sz)
		var top_bar: Rect2 = Rect2(0.0, 0.0, safe_sz.x, 48.0)
		var bottom_dock: Rect2 = Rect2(0.0, safe_sz.y - 242.0, safe_sz.x, 242.0)
		var center_zone: Rect2 = Rect2(safe_sz.x * 0.5 - 236.0, safe_sz.y * 0.41 - 88.0, 472.0, 216.0)
		var emote_popover: Rect2 = Rect2(0.0, safe_sz.y - 384.0, 256.0, 132.0)
		var chat_drawer: Rect2 = Rect2(safe_sz.x * 0.5 - 240.0, safe_sz.y * 0.44 - 125.0, 480.0, 250.0)
		var ledger_drawer: Rect2 = Rect2(safe_sz.x * 0.5 - 255.0, safe_sz.y * 0.44 - 130.0, 510.0, 260.0)
		var tag: String = "%dx%d" % [int(safe_sz.x), int(safe_sz.y)]

		assert_true(not emote_popover.intersects(center_zone), "emote_clear_center:" + tag)
		assert_true(not emote_popover.intersects(bottom_dock), "emote_clear_bottom_dock:" + tag)
		assert_true(not emote_popover.intersects(top_bar), "emote_clear_top_bar:" + tag)
		assert_true(not chat_drawer.intersects(bottom_dock), "chat_clear_bottom_dock:" + tag)
		assert_true(not chat_drawer.intersects(top_bar), "chat_clear_top_bar:" + tag)
		assert_true(not ledger_drawer.intersects(bottom_dock), "ledger_clear_bottom_dock:" + tag)
		assert_true(not ledger_drawer.intersects(top_bar), "ledger_clear_top_bar:" + tag)

		for opp_count: int in [1, 2, 3, 4, 5]:
			var rects: Array = GameTableScreen.get_opponent_seat_rects(opp_count, safe_sz)
			assert_true(rects.size() == opp_count, "seat_count_%s_%d" % [tag, opp_count + 1])
			for i: int in range(rects.size()):
				var r_i: Rect2 = rects[i] as Rect2
				assert_true(not r_i.intersects(emote_popover), "seat_clear_emote:%s:%d:%d" % [tag, opp_count + 1, i])
				assert_true(not r_i.intersects(chat_drawer), "seat_clear_chat:%s:%d:%d" % [tag, opp_count + 1, i])
				assert_true(not r_i.intersects(ledger_drawer), "seat_clear_ledger:%s:%d:%d" % [tag, opp_count + 1, i])
				assert_true(viewport.encloses(r_i), "in_viewport_%s_%dp_%d" % [tag, opp_count + 1, i])
				assert_true(not r_i.intersects(center_zone), "clear_center_%s_%dp_%d" % [tag, opp_count + 1, i])
				assert_true(not r_i.intersects(bottom_dock), "clear_bottom_%s_%dp_%d" % [tag, opp_count + 1, i])
				assert_true(not r_i.intersects(top_bar), "clear_topbar_%s_%dp_%d" % [tag, opp_count + 1, i])
				for j: int in range(i + 1, rects.size()):
					var r_j: Rect2 = rects[j] as Rect2
					assert_true(not r_i.intersects(r_j), "no_seat_overlap_%s_%dp_%d_%d" % [tag, opp_count + 1, i, j])
	return true
