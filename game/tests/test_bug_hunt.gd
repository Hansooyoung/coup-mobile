# res://tests/test_bug_hunt.gd
# godot --headless --path . --script res://tests/test_bug_hunt.gd
extends SceneTree

## Adversarial 5-layer Bug-Hunter for Coup: Court of Intrigue.
## Every test returns bool; a runtime SCRIPT ERROR aborts that function (returning null),
## which _run_sync / _run_async records as failed += 1 so Godot never falsely passes CI.

var passed: int = 0
var failed: int = 0

var _main_inst: MainCoordinator = null


func _initialize() -> void:
	await _run_all()
	print("BUG HUNT RESULTS: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("BUG FOUND [%s]" % label)


func _run_sync(label: String, fn: Callable) -> void:
	var ok: bool = bool(fn.call())
	if not ok:
		failed += 1
		push_error("BUG FOUND [test aborted or returned false: %s]" % label)


func _run_async(label: String, fn: Callable) -> void:
	var ok: bool = bool(await fn.call())
	if not ok:
		failed += 1
		push_error("BUG FOUND [async test aborted or returned false: %s]" % label)


func _run_all() -> void:
	await process_frame
	_run_sync("fsm_and_card_conservation", _test_illegal_fsm_and_card_conservation)
	_run_sync("120_adversarial_fuzz_matches", _test_120_adversarial_fuzz_matches)
	_run_sync("sanitization_and_privacy", _test_sanitization_and_privacy_invariants)
	_run_sync("deep_audit_bug_regressions", _test_deep_audit_bug_regressions)
	await _run_async("ui_lifecycle_and_orphans", _test_full_ui_lifecycle_and_orphans)


func _verify_deck_and_coin_invariants(engine: CoupEngine, state: Dictionary, tag: String) -> void:
	var phase: int = int(state.get("phase", 0))
	var players: Array = state.get("players", []) as Array
	var total_cards: int = int(state.get("deck_count", -1))
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		var coins: int = int(p.get("coins", -1))
		assert_true(coins >= 0, "%s:non_negative_coins:%s" % [tag, str(p.get("id", ""))])
		var cards: Array = p.get("cards", []) as Array
		total_cards += cards.size()
		if not bool(p.get("alive", true)):
			for c_var: Variant in cards:
				assert_true(bool((c_var as Dictionary).get("revealed", false)), "%s:dead_player_all_revealed" % tag)
	if phase == CoupTypes.Phase.EXCHANGE:
		var pend: Dictionary = state.get("pending", {}) as Dictionary
		var actor_id: String = str(pend.get("actor_id", ""))
		var actor_view: Dictionary = engine.sanitize_for(actor_id)
		var actor_pend: Dictionary = actor_view.get("pending", {}) as Dictionary
		var ex_pool: Array = actor_pend.get("exchange_pool", []) as Array
		var keep_n: int = int(actor_pend.get("exchange_keep_count", 0))
		var held_drawn: int = maxi(0, ex_pool.size() - keep_n)
		assert_true(total_cards + held_drawn == 15, "%s:exchange_total_15_got_%d_%d" % [tag, total_cards, held_drawn])
	else:
		assert_true(total_cards == 15, "%s:total_cards_15_got_%d" % [tag, total_cards])
	assert_true(engine != null, "%s:engine_alive" % tag)


func _step_any_bot(eng: CoupEngine, pers_by_id: Dictionary, rng: RandomNumberGenerator) -> void:
	var phase: int = eng.get_phase()
	if phase == CoupTypes.Phase.ACTION:
		var curr: String = eng.get_current_player_id()
		var st: Dictionary = eng.sanitize_for(curr)
		var act: Dictionary = CoupBot.decide_action(st, curr, int(pers_by_id.get(curr, 0)), rng)
		eng.declare_action(curr, int(act["action"]), str(act["target_id"]))
	elif phase == CoupTypes.Phase.LOSE_CARD:
		var lq: Array[String] = eng.get_loss_queue()
		if not lq.is_empty():
			var victim: String = lq[0]
			var idx: int = CoupBot.decide_lose_card(eng.sanitize_for(victim), victim, int(pers_by_id.get(victim, 0)), rng)
			eng.choose_lose_card(victim, idx)
	elif phase == CoupTypes.Phase.EXCHANGE:
		var snap: Dictionary = eng.sanitize_for("")
		var actor_id: String = str((snap["pending"] as Dictionary).get("actor_id", ""))
		var keep: Array[int] = CoupBot.decide_exchange(eng.sanitize_for(actor_id), actor_id, int(pers_by_id.get(actor_id, 0)), rng)
		eng.choose_exchange(actor_id, keep)
	elif phase == CoupTypes.Phase.ACTION_CHALLENGE or phase == CoupTypes.Phase.BLOCK or phase == CoupTypes.Phase.BLOCK_CHALLENGE:
		var snap: Dictionary = eng.sanitize_for("")
		var pending: Dictionary = snap["pending"] as Dictionary
		var eligible: Array = pending.get("eligible_responders", []) as Array
		var passed_arr: Array = pending.get("passed_ids", []) as Array
		for resp_var: Variant in eligible:
			var resp_id: String = str(resp_var)
			if resp_id in passed_arr:
				continue
			var resp_st: Dictionary = eng.sanitize_for(resp_id)
			var react: Dictionary = CoupBot.decide_reaction(resp_st, resp_id, int(pers_by_id.get(resp_id, 0)), rng)
			var mode: String = str(react.get("type", "pass"))
			if mode == "challenge":
				eng.challenge(resp_id)
			elif mode == "block":
				eng.block(resp_id, int(react.get("role", CoupTypes.Role.CONTESSA)))
			else:
				eng.pass_reaction(resp_id)
			return


func _test_illegal_fsm_and_card_conservation() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4242
	var eng: CoupEngine = CoupEngine.new(rng)
	var specs: Array[Dictionary] = [
		{"id": "p1", "name": "Alice", "is_bot": false},
		{"id": "p2", "name": "Bob", "is_bot": true, "bot_personality": 0},
		{"id": "p3", "name": "Cara", "is_bot": true, "bot_personality": 1},
	]
	var init_res: Dictionary = eng.start_game(specs)
	assert_true(bool(init_res.get("ok", false)), "init_3p_ok")

	var st0: Dictionary = eng.sanitize_for("p1")
	_verify_deck_and_coin_invariants(eng, st0, "init_3p")
	var v0: int = int(st0.get("state_version", 0))

	# Out-of-turn action must fail without mutating state_version
	var r1: Dictionary = eng.declare_action("p2", CoupTypes.ActionType.INCOME, "")
	assert_true(not bool(r1.get("ok", false)), "reject_out_of_turn")
	assert_true(int(eng.sanitize_for("p1").get("state_version", -1)) == v0, "out_of_turn_no_mutate")

	# Insufficient coins for Assassinate & Coup (starts with 2 coins)
	assert_true(not bool(eng.declare_action("p1", CoupTypes.ActionType.ASSASSINATE, "p2").get("ok", false)), "reject_broke_assassinate")
	assert_true(not bool(eng.declare_action("p1", CoupTypes.ActionType.COUP, "p2").get("ok", false)), "reject_broke_coup")

	# Self-targeting must fail
	assert_true(not bool(eng.declare_action("p1", CoupTypes.ActionType.STEAL, "p1").get("ok", false)), "reject_self_steal")

	# Wrong-phase challenge/block/pass must fail
	assert_true(not bool(eng.challenge("p2").get("ok", false)), "reject_wrong_phase_challenge")
	assert_true(not bool(eng.block("p2", CoupTypes.Role.CAPTAIN).get("ok", false)), "reject_wrong_phase_block")
	assert_true(not bool(eng.pass_reaction("p2").get("ok", false)), "reject_wrong_phase_pass")

	# Mandatory coup >= 10 coins check during mixed active play
	var pers: Dictionary = {"p2": 0, "p3": 1}
	var guard: int = 0
	var mandatory_tested: bool = false
	while eng.get_phase() != CoupTypes.Phase.GAME_OVER and guard < 240:
		guard += 1
		var st: Dictionary = eng.sanitize_for("p1")
		var cur_p: String = eng.get_current_player_id()
		if eng.get_phase() == CoupTypes.Phase.ACTION and cur_p == "p1":
			var p1_coins: int = int((st.get("players", [])[0] as Dictionary).get("coins", 0))
			var target_id: String = "p2" if bool((st.get("players", [])[1] as Dictionary).get("alive", false)) else "p3"
			if p1_coins >= CoupTypes.MANDATORY_COUP_COINS:
				mandatory_tested = true
				assert_true(not bool(eng.declare_action("p1", CoupTypes.ActionType.INCOME, "").get("ok", false)), "reject_income_at_10_plus")
				eng.declare_action("p1", CoupTypes.ActionType.COUP, target_id)
			else:
				eng.declare_action("p1", CoupTypes.ActionType.TAX, "")
		elif eng.get_phase() == CoupTypes.Phase.LOSE_CARD and not eng.get_loss_queue().is_empty() and eng.get_loss_queue()[0] == "p1":
			eng.choose_lose_card("p1", 0)
		elif eng.get_phase() == CoupTypes.Phase.EXCHANGE and str((st.get("pending", {}) as Dictionary).get("actor_id", "")) == "p1":
			var keep: Array[int] = CoupBot.decide_exchange(st, "p1", 0, rng)
			eng.choose_exchange("p1", keep)
		elif (eng.get_phase() == CoupTypes.Phase.ACTION_CHALLENGE or eng.get_phase() == CoupTypes.Phase.BLOCK or eng.get_phase() == CoupTypes.Phase.BLOCK_CHALLENGE):
			var pend: Dictionary = st.get("pending", {}) as Dictionary
			var elig: Array = pend.get("eligible_responders", []) as Array
			var passed_ids: Array = pend.get("passed_ids", []) as Array
			if ("p1" in elig) and not ("p1" in passed_ids):
				eng.pass_reaction("p1")
			else:
				_step_any_bot(eng, pers, rng)
		else:
			_step_any_bot(eng, pers, rng)
		_verify_deck_and_coin_invariants(eng, eng.sanitize_for("p1"), "fsm_guard_%d" % guard)
	assert_true(mandatory_tested or eng.get_phase() == CoupTypes.Phase.GAME_OVER, "fsm_loop_resolved")
	return true


func _test_120_adversarial_fuzz_matches() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261204
	var completed: int = 0
	for m: int in range(120):
		var pcount: int = 2 + (m % 5)
		var roster: Array[Dictionary] = []
		var pers: Dictionary = {}
		for i: int in range(pcount):
			var pid: String = "p%d" % (i + 1)
			var ptype: int = (m + i) % 4
			pers[pid] = ptype
			roster.append({
				"id": pid,
				"name": "Bot%d" % (i + 1),
				"is_bot": true,
				"bot_personality": ptype,
			})
		var eng: CoupEngine = CoupEngine.new(rng)
		assert_true(bool(eng.start_game(roster).get("ok", false)), "fuzz_start_%d" % m)
		var steps: int = 0
		while eng.get_phase() != CoupTypes.Phase.GAME_OVER and steps < 600:
			steps += 1
			if steps % 19 == 0:
				eng.choose_lose_card("p1", 99)
				eng.choose_exchange("p1", [99])
				eng.block("p1", 99)
			_step_any_bot(eng, pers, rng)
			if steps % 20 == 0:
				_verify_deck_and_coin_invariants(eng, eng.sanitize_for("p1"), "fuzz_m%d_s%d" % [m, steps])
		var final_st: Dictionary = eng.sanitize_for("p1")
		if eng.get_phase() == CoupTypes.Phase.GAME_OVER:
			completed += 1
			_verify_deck_and_coin_invariants(eng, final_st, "fuzz_end_%d" % m)
			assert_true(not bool(eng.declare_action("p1", CoupTypes.ActionType.INCOME, "").get("ok", false)), "reject_post_gameover_%d" % m)
	assert_true(completed == 120, "all_120_fuzz_matches_finished_got_%d" % completed)
	return true


func _test_sanitization_and_privacy_invariants() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 555
	var eng: CoupEngine = CoupEngine.new(rng)
	eng.start_game([
		{"id": "p1", "name": "Alice", "is_bot": false},
		{"id": "p2", "name": "Bob", "is_bot": true, "bot_personality": 0},
	])
	var p1_view: Dictionary = eng.sanitize_for("p1")
	var pls: Array = p1_view.get("players", []) as Array
	assert_true(pls.size() == 2, "privacy_two_players")
	for pv: Variant in pls:
		var pd: Dictionary = pv as Dictionary
		var pid: String = str(pd.get("id", ""))
		for cv: Variant in (pd.get("cards", []) as Array):
			var cd: Dictionary = cv as Dictionary
			if pid == "p1":
				assert_true(int(cd.get("role", -1)) >= 0, "local_sees_own_roles")
			elif not bool(cd.get("revealed", false)):
				assert_true(int(cd.get("role", -2)) == CoupTypes.ROLE_HIDDEN, "no_opponent_role_leak")

	var net: CoupNetwork = CoupNetwork.new()
	net.host_offline_solo("  [b][color=red]Player[/color][/b]\n\r   ", "bard")
	var lp_arr: Array[Dictionary] = net.get_lobby_players()
	assert_true(lp_arr.size() == 1 and not str(lp_arr[0]["name"]).contains("\n") and not str(lp_arr[0]["name"]).contains("\r"), "sanitize_strips_newlines")
	net.update_local_profile("Dani\n\tKsatria", "knight")
	lp_arr = net.get_lobby_players()
	assert_true(str(lp_arr[0].get("avatar_key", "")) == "knight" and not str(lp_arr[0].get("name", "")).contains("\t"), "update_local_profile_syncs")
	var bot_added: Dictionary = net.add_bot(CoupTypes.BotPersonality.ANALYTICAL, "Bot Tes")
	assert_true(bot_added.has("avatar_key"), "add_bot_has_avatar_key")

	# CoupLocale EN <-> ID parity and log/toast formatting
	var en_dict: Dictionary = CoupLocale.STRINGS.get("en", {}) as Dictionary
	var id_dict: Dictionary = CoupLocale.STRINGS.get("id", {}) as Dictionary
	assert_true(en_dict.size() == id_dict.size() and en_dict.size() > 150, "locale_dict_same_size")
	for k: Variant in en_dict.keys():
		assert_true(id_dict.has(k), "locale_id_has_%s" % str(k))
	CoupLocale.set_locale("id")
	var fmt_log: String = CoupLocale.format_log_summary({"turn": 2, "type": "action", "action": CoupTypes.ActionType.TAX, "actor_id": "p1", "claimed_role": CoupTypes.Role.DUKE}, {"p1": "Dani"})
	var fmt_toast: String = CoupLocale.format_toast_event({"reason": "tax", "actor_id": "p1"}, {"p1": "Dani"})
	assert_true(fmt_log.contains("Pajak") and fmt_toast.contains("Pajak"), "locale_id_formats_log_and_toast")
	CoupLocale.set_locale("en")
	var received: Array[String] = []
	net.chat_message_received.connect(func(_sid: String, _sn: String, txt: String, _em: bool) -> void:
		received.append(txt)
	)
	net.send_chat_message("   \n\r   ", false)
	assert_true(received.is_empty(), "empty_whitespace_chat_ignored")
	var long_msg: String = "A".repeat(200)
	net.send_chat_message(long_msg, false)
	assert_true(received.size() == 1 and received[0].length() <= 80, "chat_length_capped_80")
	net.stop_network()
	net.free()
	return true


func _test_deep_audit_bug_regressions() -> bool:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7777
	var eng: CoupEngine = CoupEngine.new(rng)
	eng.start_game([
		{"id": "p1", "name": "Alice", "is_bot": false},
		{"id": "p2", "name": "Bob", "is_bot": false},
		{"id": "p3", "name": "Cara", "is_bot": false},
	])

	# 1. Passed player must NOT be allowed to challenge or block
	eng.declare_action("p1", CoupTypes.ActionType.TAX, "")
	assert_true(bool(eng.pass_reaction("p2").get("ok", false)), "audit_p2_passes_challenge")
	assert_true(not bool(eng.challenge("p2").get("ok", false)), "audit_passed_p2_cannot_challenge")
	eng.pass_reaction("p3")
	eng.declare_action("p2", CoupTypes.ActionType.FOREIGN_AID, "")
	assert_true(bool(eng.pass_reaction("p1").get("ok", false)), "audit_p1_passes_block")
	assert_true(not bool(eng.block("p1", CoupTypes.Role.DUKE).get("ok", false)), "audit_passed_p1_cannot_block")
	eng.pass_reaction("p3")

	# 2. set_player_connected() must clear _last_events so reconnect does not replay old turn events
	eng.declare_action("p3", CoupTypes.ActionType.INCOME, "")
	var before_conn: Dictionary = eng.sanitize_for("p1")
	assert_true(not (before_conn.get("events", []) as Array).is_empty(), "audit_income_emits_events")
	assert_true(eng.set_player_connected("p2", false), "audit_disconnect_updates")
	var after_conn: Dictionary = eng.sanitize_for("p1")
	assert_true((after_conn.get("events", []) as Array).is_empty(), "audit_conn_clears_last_events")

	# 3. Dead spectator forfeit must be rejected cleanly without bumping state_version
	eng.set_player_connected("p2", true)
	var p2_cards: Array = eng._players[1]["cards"] as Array
	(p2_cards[0] as Dictionary)["revealed"] = true
	(p2_cards[1] as Dictionary)["revealed"] = true
	var ver_before_dead_forfeit: int = int(eng.sanitize_for("p1").get("state_version", -1))
	var f_dead: Dictionary = eng.forfeit_player("p2")
	assert_true(not bool(f_dead.get("ok", false)), "audit_dead_spectator_forfeit_rejected")
	assert_true(int(eng.sanitize_for("p1").get("state_version", -1)) == ver_before_dead_forfeit, "audit_dead_forfeit_no_ver_bump")

	# 4. Dead actor during LOSE_CARD (TO_BLOCK) must advance turn cleanly instead of entering zombie BLOCK
	var eng2: CoupEngine = CoupEngine.new(rng)
	eng2.start_game([
		{"id": "p1", "name": "Alice", "is_bot": false},
		{"id": "p2", "name": "Bob", "is_bot": false},
		{"id": "p3", "name": "Cara", "is_bot": false},
	])
	eng2._players[0]["coins"] = 7
	(eng2._players[0]["cards"][0] as Dictionary)["role"] = CoupTypes.Role.CAPTAIN
	(eng2._players[0]["cards"][1] as Dictionary)["role"] = CoupTypes.Role.DUKE
	(eng2._players[1]["cards"][0] as Dictionary)["role"] = CoupTypes.Role.CONTESSA
	(eng2._players[2]["cards"][0] as Dictionary)["role"] = CoupTypes.Role.DUKE
	eng2.declare_action("p1", CoupTypes.ActionType.STEAL, "p2")
	eng2.challenge("p3") # p3 loses challenge against Captain, enters LOSE_CARD -> resume TO_BLOCK
	eng2.forfeit_player("p1") # actor dies while p3 is losing card
	eng2.choose_lose_card("p3", 0)
	assert_true(eng2.get_phase() != CoupTypes.Phase.BLOCK, "audit_dead_actor_skips_zombie_block")

	# 5. 1-card Assassin challenge loser dies with "eliminated", not false "double_loss"
	var eng3: CoupEngine = CoupEngine.new(rng)
	eng3.start_game([
		{"id": "p1", "name": "Alice", "is_bot": false},
		{"id": "p2", "name": "Bob", "is_bot": false},
		{"id": "p3", "name": "Cara", "is_bot": false},
	])
	eng3._players[0]["coins"] = 3
	(eng3._players[0]["cards"][0] as Dictionary)["role"] = CoupTypes.Role.ASSASSIN
	(eng3._players[1]["cards"][0] as Dictionary)["revealed"] = true
	(eng3._players[1]["cards"][1] as Dictionary)["role"] = CoupTypes.Role.DUKE
	eng3.declare_action("p1", CoupTypes.ActionType.ASSASSINATE, "p2")
	var chal_res: Dictionary = eng3.challenge("p2")
	var evs: Array = chal_res.get("events", []) as Array
	var saw_double_loss: bool = false
	for ev: Variant in evs:
		if ev is Dictionary and str((ev as Dictionary).get("reason", "")) == "double_loss":
			saw_double_loss = true
	assert_true(not saw_double_loss, "audit_no_false_double_loss_on_challenge")

	# 6. Locale dead_tag must not repeat "3/3"
	assert_true(CoupLocale.t("dead_tag") == "dead", "audit_dead_tag_clean_en")
	CoupLocale.set_locale("id")
	assert_true(CoupLocale.t("dead_tag") == "mati", "audit_dead_tag_clean_id")
	CoupLocale.set_locale("en")
	return true


func _test_full_ui_lifecycle_and_orphans() -> bool:
	var before_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert_true(main_packed != null, "hunt_main_packed")
	_main_inst = main_packed.instantiate() as MainCoordinator
	assert_true(_main_inst != null, "hunt_main_inst")
	root.add_child(_main_inst)
	await process_frame
	await process_frame

	var screen_host: Control = _main_inst.get_node("ScreenHost") as Control
	assert_true(screen_host.get_child_count() == 1 and (screen_host.get_child(0) is MainMenuScreen), "hunt_boot_main_menu")

	# Flow 1: Open LAN Lobby -> Host -> Leave -> Back
	_main_inst._on_open_lan_lobby("BugHunter", "knight")
	for _i: int in range(16):
		await create_timer(0.03).timeout
	assert_true(screen_host.get_child(screen_host.get_child_count() - 1) is LanLobbyScreen, "hunt_lan_mounted")
	var lobby: LanLobbyScreen = screen_host.get_child(screen_host.get_child_count() - 1) as LanLobbyScreen
	lobby._on_host_pressed()
	var net: CoupNetwork = _main_inst.get_node("CoupNetwork") as CoupNetwork
	assert_true(net.is_host_node(), "hunt_lan_hosted")
	net.add_bot(CoupTypes.BotPersonality.CAUTIOUS, "Bot Touch")
	await process_frame
	var found_small_rm: bool = false
	for btn_n: Node in lobby.find_children("*", "Button", true, false):
		var b: Button = btn_n as Button
		if b.text == CoupLocale.t("remove") and b.size.y < 48.0:
			found_small_rm = true
	assert_true(not found_small_rm, "hunt_lan_remove_btn_min_48dp")
	lobby._on_leave_room_pressed()
	lobby._on_back_pressed()
	for _i: int in range(16):
		await create_timer(0.03).timeout
	assert_true(screen_host.get_child(screen_host.get_child_count() - 1) is MainMenuScreen, "hunt_back_to_menu")

	# Flow 2: Start 6P Solo -> Drawers/Speed -> Modals -> Play Again Reset
	_main_inst._on_solo_start("BugHunter", "bard", 6, "mixed")
	for _i: int in range(24):
		await create_timer(0.05).timeout
	var tbl: GameTableScreen = screen_host.get_child(screen_host.get_child_count() - 1) as GameTableScreen
	assert_true(tbl != null, "hunt_6p_gametable_mounted")
	if tbl != null:
		assert_true(tbl._local_card_views.size() == 2, "hunt_2_local_cards")
		for ci: int in range(2):
			var cv: CardView = tbl._local_card_views[ci]
			assert_true(cv.modulate.a > 0.9, "hunt_card_visible_%d" % ci)
			assert_true(cv.position.distance_to(cv.rest_local_pos) < 1.0, "hunt_card_rest_pos_%d" % ci)

		tbl._speed_btn.pressed.emit()
		assert_true(tbl._speed_btn.text == "2x", "hunt_speed_2x_toggle")
		tbl._ledger_toggle_btn.pressed.emit()
		assert_true(tbl._ledger_drawer.visible, "hunt_ledger_opens")
		tbl._emote_toggle_btn.pressed.emit()
		assert_true(tbl._emote_popover.visible and not tbl._ledger_drawer.visible, "hunt_emote_closes_ledger")
		tbl._chat_toggle_btn.pressed.emit()
		assert_true(tbl._chat_drawer.visible and not tbl._emote_popover.visible, "hunt_chat_closes_emote")

		var modals: ModalsController = _main_inst.get_node("ModalsController") as ModalsController
		modals.show_rules_cheat_sheet()
		assert_true(modals.visible, "hunt_modal_opens")
		modals.hide_modal()

		assert_true(tbl._settings_btn.custom_minimum_size.x >= 140.0, "hunt_settings_btn_wide_for_icon")
		modals.show_settings_modal(false)
		assert_true(modals.is_showing_settings(), "hunt_settings_modal_opens")
		CoupLocale.set_locale("id")
		modals.show_settings_modal(false)
		assert_true(modals._cards_row.get_child_count() == 1, "hunt_settings_clears_previous_rows_immediately")
		assert_true(tbl._exit_btn.text == "Keluar" and tbl._settings_btn.text == "Pengaturan", "hunt_live_id_translation")
		# Ensure non-urgent state update does not dismiss open Settings modal
		var mock_non_urgent: Dictionary = tbl._current_state.duplicate(true)
		mock_non_urgent["phase"] = CoupTypes.Phase.ACTION
		mock_non_urgent["current_player_id"] = "bot_2"
		modals.sync_from_state(mock_non_urgent, "p1", {"p1": "BugHunter"})
		assert_true(modals.is_showing_settings(), "hunt_settings_survives_bot_turn_sync")
		CoupLocale.set_avatar_key("knight")
		assert_true(CoupLocale.get_avatar_key() == "knight", "hunt_avatar_saved")
		CoupLocale.set_locale("en")
		CoupLocale.set_avatar_key("bard")
		CoupLocale.set_player_name("Player")
		modals.hide_modal()

		# Regression checks: volume buses, haptics pref, Quick Guide tabs, Host Dropped modal, error localization
		var ac_chk: AudioController = _main_inst.get_node_or_null("AudioController") as AudioController
		assert_true(ac_chk != null, "audit_audio_controller_present")
		if ac_chk != null:
			ac_chk.set_bgm_volume(0.5)
			ac_chk.set_sfx_volume(0.25)
			assert_true(absf(ac_chk.get_bgm_volume() - 0.5) < 0.01 and absf(ac_chk.get_sfx_volume() - 0.25) < 0.01, "audit_audio_volume_setters")
			ac_chk.set_bgm_volume(1.0)
			ac_chk.set_sfx_volume(1.0)
		CoupLocale.set_haptics_enabled(false)
		assert_true(not CoupLocale.is_haptics_enabled(), "audit_haptics_toggle_off")
		CoupLocale.set_haptics_enabled(true)
		assert_true(CoupLocale.is_haptics_enabled(), "audit_haptics_toggle_on")

		CoupLocale.set_locale("id")
		assert_true(CoupLocale.localize_error("k:err_room_full").contains("penuh"), "audit_err_key_id")
		assert_true(CoupLocale.localize_error("Wait for your turn").contains("giliranmu"), "audit_err_engine_id")
		CoupLocale.set_locale("en")
		assert_true(CoupLocale.localize_error("k:err_room_full").contains("full"), "audit_err_key_en")

		modals.show_rules_cheat_sheet("tour", 1)
		assert_true(modals.is_showing_rules() and modals.visible, "audit_quick_guide_opens")
		modals._disable_action_inputs()
		tbl._on_host_disconnected()
		assert_true(modals.is_showing_host_left() and modals.visible and not modals._modal_submitted, "audit_host_left_modal_opens_unlocked")
		modals.hide_modal()
		if not tbl._local_card_views.is_empty():
			var first_cv: CardView = tbl._local_card_views[0]
			first_cv._hit_btn.pressed.emit()
			assert_true(first_cv._is_peekable, "audit_local_card_peekable")

		# Regression checks: WCAG/CVD role color separation, forced coup cue, career stats
		var c_duke: Color = MedievalTheme.get_role_color(CoupTypes.Role.DUKE)
		var c_assn: Color = MedievalTheme.get_role_color(CoupTypes.Role.ASSASSIN)
		var c_cont: Color = MedievalTheme.get_role_color(CoupTypes.Role.CONTESSA)
		assert_true(c_duke.h != c_assn.h and absf(c_duke.h - c_cont.h) > 0.15, "audit_role_colors_cvd_separated")
		assert_true(MedievalTheme.COL_DANGER_TEXT.get_luminance() > 0.25, "audit_danger_text_bright_on_dark")
		assert_true(CoupLocale.t("your_turn_forced_coup").contains("10+"), "audit_forced_coup_cue_present")
		var prev_gp: int = CoupLocale.get_games_played()
		var prev_gw: int = CoupLocale.get_games_won()
		CoupLocale.record_match_result(true)
		assert_true(CoupLocale.get_games_played() == prev_gp + 1 and CoupLocale.get_games_won() == prev_gw + 1, "audit_career_stats_increment")
		CoupLocale._games_played = prev_gp
		CoupLocale._games_won = prev_gw
		CoupLocale.save_settings()

		# Regression check: Interrupt timer must reset when state_version changes from BLOCK -> BLOCK_CHALLENGE
		var local_id_chk: String = net.get_local_player_id()
		var st_blk: Dictionary = tbl._current_state.duplicate(true)
		st_blk["state_version"] = 901
		st_blk["phase"] = CoupTypes.Phase.BLOCK
		st_blk["pending"] = {"actor_id": "bot_2", "action": CoupTypes.ActionType.FOREIGN_AID, "eligible_responders": [local_id_chk], "passed_ids": [], "block": {}}
		tbl._render_state(st_blk)
		tbl._interrupt_remaining = 3.5
		var st_blk_ch: Dictionary = st_blk.duplicate(true)
		st_blk_ch["state_version"] = 902
		st_blk_ch["phase"] = CoupTypes.Phase.BLOCK_CHALLENGE
		st_blk_ch["pending"] = {"actor_id": "bot_2", "action": CoupTypes.ActionType.FOREIGN_AID, "eligible_responders": [local_id_chk], "passed_ids": [], "block": {"blocker_id": "bot_3", "role": CoupTypes.Role.DUKE}}
		tbl._render_state(st_blk_ch)
		assert_true(tbl._interrupt_remaining > 11.5, "hunt_interrupt_timer_resets_on_new_phase_ver")
		modals.hide_modal()

		_main_inst._on_play_again()
		for _i: int in range(24):
			await create_timer(0.05).timeout
		var tbl2: GameTableScreen = screen_host.get_child(screen_host.get_child_count() - 1) as GameTableScreen
		assert_true(tbl2 != null and tbl2._local_card_views.size() == 2, "hunt_replay_remounts_cards")
		if tbl2 != null:
			for ci2: int in range(2):
				var cv2: CardView = tbl2._local_card_views[ci2]
				assert_true(cv2.modulate.a > 0.9, "hunt_replay_card_visible_%d" % ci2)
			# Touch-drag ScrollContainer fix + layer order above AnimatorLayer
			assert_true(not tbl2._chat_log.scroll_active and tbl2._chat_log.mouse_filter == Control.MOUSE_FILTER_PASS, "audit_chat_scroll_touch_pass")
			assert_true(not tbl2._ledger_log.scroll_active and tbl2._ledger_log.mouse_filter == Control.MOUSE_FILTER_PASS, "audit_ledger_scroll_touch_pass")
			assert_true(tbl2._chat_drawer.z_index > tbl2._animator.z_index, "audit_drawer_above_animator")
			# Outgoing GameTableScreen cleanup disconnects net signals cleanly
			tbl2.cleanup_before_exit()
			assert_true(not net.state_received.is_connected(tbl2._on_state_received), "audit_gametable_disconnects_net")

		# LAN client Play Again must dismiss Game Over modal before mounting LanLobby
		modals.show_rules_cheat_sheet()
		_main_inst._in_solo_mode = false
		_main_inst._on_play_again()
		for _i: int in range(16):
			await create_timer(0.03).timeout
		assert_true(not modals.visible, "audit_lan_play_again_hides_modal")

	var ac: Node = _main_inst.get_node_or_null("AudioController")
	if ac != null and ac.has_method("stop_all"):
		ac.call("stop_all")
	_main_inst.queue_free()
	_main_inst = null
	await create_timer(0.25).timeout
	for _i: int in range(6):
		await process_frame

	var after_orphans: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	assert_true(after_orphans <= before_orphans, "no_orphan_node_leak_before_%d_after_%d" % [before_orphans, after_orphans])
	return true
