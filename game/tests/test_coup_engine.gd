# res://tests/test_coup_engine.gd
# Run: Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Project\coup-mobile\game --script res://tests/test_coup_engine.gd
extends SceneTree

const _CT := preload("res://scripts/core/coup_types.gd")
const _CE := preload("res://scripts/core/coup_engine.gd")
const _CB := preload("res://scripts/core/coup_bot.gd")
const _CN := preload("res://scripts/net/coup_network.gd")

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	call_deferred("_run_all_tests")


func _run_all_tests() -> void:
	var start_ms: int = Time.get_ticks_msec()

	_run_test("test_types_metadata", test_types_metadata)
	_run_test("test_player_init_2_to_6_and_2p_one_coin", test_player_init_2_to_6_and_2p_one_coin)
	_run_test("test_mandatory_coup_at_10_coins", test_mandatory_coup_at_10_coins)
	_run_test("test_income_tax_and_foreign_aid_duke_block", test_income_tax_and_foreign_aid_duke_block)
	_run_test("test_steal_clamp_and_captain_ambassador_block", test_steal_clamp_and_captain_ambassador_block)
	_run_test("test_exchange_preserves_deck_15", test_exchange_preserves_deck_15)
	_run_test("test_assassinate_bluff_refund_vs_contessa_burn", test_assassinate_bluff_refund_vs_contessa_burn)
	_run_test("test_prove_and_reshuffle_preserves_counts", test_prove_and_reshuffle_preserves_counts)
	_run_test("test_assassinate_double_loss_and_one_card_autolose", test_assassinate_double_loss_and_one_card_autolose)
	_run_test("test_sanitize_for_anti_cheat", test_sanitize_for_anti_cheat)
	_run_test("test_disconnect_forfeit_never_deadlocks", test_disconnect_forfeit_never_deadlocks)
	_run_test("test_bot_card_counting_and_bluff_memory", test_bot_card_counting_and_bluff_memory)
	_run_test("test_event_contracts_avatar_and_memory", test_event_contracts_avatar_and_memory)
	await _run_async_test("test_network_lan_discovery_enet_and_antispoof", test_network_lan_discovery_enet_and_antispoof)
	await _run_async_test("test_network_contracts_kick_timeout_and_rematch", test_network_contracts_kick_timeout_and_rematch)
	_run_test("test_250_bot_simulations", test_250_bot_simulations)

	var elapsed_ms: int = Time.get_ticks_msec() - start_ms
	print("FINAL RESULTS: %d passed, %d failed (elapsed: %d ms)" % [passed, failed, elapsed_ms])
	quit(1 if failed > 0 else 0)


func _run_test(label: String, fn: Callable) -> void:
	var ok: bool = bool(fn.call())
	if not ok:
		failed += 1
		push_error("TEST RETURNED FALSE: %s" % label)


func _run_async_test(label: String, fn: Callable) -> void:
	var ok: bool = bool(await fn.call())
	if not ok:
		failed += 1
		push_error("ASYNC TEST RETURNED FALSE: %s" % label)


func _assert(cond: bool, label: String) -> bool:
	if cond:
		passed += 1
		return true
	failed += 1
	push_error("ASSERT FAILED: %s" % label)
	return false


func _make_rng(seed_val: int) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val
	return rng


func _make_specs(count: int, bots: bool = false) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	for i: int in range(count):
		specs.append({
			"id": "p%d" % i,
			"name": "Player %d" % i,
			"is_bot": bots,
			"bot_personality": i % 4,
		})
	return specs


func _count_total_cards_via_engine(engine: _CE, specs: Array[Dictionary]) -> int:
	var total: int = engine.get_deck_count()
	for s: Dictionary in specs:
		var snap: Dictionary = engine.sanitize_for(str(s["id"]))
		var players: Array = snap["players"] as Array
		for p_var: Variant in players:
			var p: Dictionary = p_var as Dictionary
			if str(p["id"]) == str(s["id"]):
				total += (p["cards"] as Array).size()
	return total


func test_types_metadata() -> bool:
	var roles: Array[int] = _CT.get_all_roles()
	_assert(roles.size() == 5, "types:5_roles")
	for r: int in roles:
		_assert(not str(_CT.ROLE_NAMES.get(r, "")).is_empty(), "types:role_name_%d" % r)
		_assert(not str(_CT.ROLE_TAGS.get(r, "")).is_empty(), "types:role_tag_%d" % r)
		_assert(not str(_CT.ROLE_ACTION_TEXT.get(r, "")).is_empty(), "types:role_action_%d" % r)
		_assert(not str(_CT.ROLE_COUNTER_TEXT.get(r, "")).is_empty(), "types:role_counter_%d" % r)

	var aid_blockers: Array[int] = _CT.get_valid_blockers(_CT.ActionType.FOREIGN_AID)
	_assert(aid_blockers.size() == 1 and aid_blockers[0] == _CT.Role.DUKE, "types:aid_blocked_by_duke")

	var steal_blockers: Array[int] = _CT.get_valid_blockers(_CT.ActionType.STEAL)
	_assert(_CT.Role.CAPTAIN in steal_blockers and _CT.Role.AMBASSADOR in steal_blockers, "types:steal_blocked_by_captain_ambassador")

	var assn_blockers: Array[int] = _CT.get_valid_blockers(_CT.ActionType.ASSASSINATE)
	_assert(assn_blockers.size() == 1 and assn_blockers[0] == _CT.Role.CONTESSA, "types:assn_blocked_by_contessa")
	return true


func test_player_init_2_to_6_and_2p_one_coin() -> bool:
	var bad_eng: _CE = _CE.new(_make_rng(1))
	var bad_1: Dictionary = bad_eng.start_game(_make_specs(1))
	_assert(not bool(bad_1["ok"]), "init:reject_1_player")
	var bad_7: Dictionary = bad_eng.start_game(_make_specs(7))
	_assert(not bool(bad_7["ok"]), "init:reject_7_players")

	for n: int in range(2, 7):
		var eng: _CE = _CE.new(_make_rng(100 + n))
		var specs: Array[Dictionary] = _make_specs(n)
		var res: Dictionary = eng.start_game(specs)
		_assert(bool(res["ok"]), "init:%dp_ok" % n)
		_assert(eng.get_deck_count() == 15 - 2 * n, "init:%dp_deck_count" % n)

		var snap: Dictionary = eng.sanitize_for("p0")
		var players: Array = snap["players"] as Array
		_assert(players.size() == n, "init:%dp_player_count" % n)
		for i: int in range(n):
			var p: Dictionary = players[i] as Dictionary
			var expected_coins: int = 1 if (n == 2 and i == 0) else 2
			_assert(int(p["coins"]) == expected_coins, "init:%dp_seat%d_coins_%d" % [n, i, expected_coins])
			_assert(int(p["alive_card_count"]) == 2, "init:%dp_seat%d_cards" % [n, i])
	return true


func test_mandatory_coup_at_10_coins() -> bool:
	var eng: _CE = _CE.new(_make_rng(202))
	var specs: Array[Dictionary] = _make_specs(2)
	eng.start_game(specs)
	var hands: Dictionary = {
		"p0": [_CT.Role.DUKE, _CT.Role.CAPTAIN],
		"p1": [_CT.Role.CONTESSA, _CT.Role.AMBASSADOR],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN,
		_CT.Role.CAPTAIN, _CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	_assert(eng.debug_set_hands_and_deck(hands, deck, {"p0": 10, "p1": 2}), "coup10:debug_setup")

	for act: int in [_CT.ActionType.INCOME, _CT.ActionType.FOREIGN_AID, _CT.ActionType.TAX, _CT.ActionType.EXCHANGE]:
		_assert(not bool(eng.declare_action("p0", act)["ok"]), "coup10:reject_%d" % act)
	_assert(not bool(eng.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")["ok"]), "coup10:reject_assassinate")
	_assert(not bool(eng.declare_action("p0", _CT.ActionType.STEAL, "p1")["ok"]), "coup10:reject_steal")

	var coup_res: Dictionary = eng.declare_action("p0", _CT.ActionType.COUP, "p1")
	_assert(bool(coup_res["ok"]), "coup10:accept_coup")
	_assert(eng.get_phase() == _CT.Phase.LOSE_CARD, "coup10:p1_must_lose_card")
	eng.choose_lose_card("p1", 0)
	var snap: Dictionary = eng.sanitize_for("p0")
	_assert(int((snap["players"][0] as Dictionary)["coins"]) == 3, "coup10:spent_7_coins")
	_assert(int((snap["players"][1] as Dictionary)["alive_card_count"]) == 1, "coup10:p1_has_1_card")
	return true


func test_income_tax_and_foreign_aid_duke_block() -> bool:
	var eng: _CE = _CE.new(_make_rng(303))
	eng.start_game(_make_specs(3))
	var hands: Dictionary = {
		"p0": [_CT.Role.DUKE, _CT.Role.CONTESSA],
		"p1": [_CT.Role.DUKE, _CT.Role.CAPTAIN],
		"p2": [_CT.Role.ASSASSIN, _CT.Role.AMBASSADOR],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.CAPTAIN, _CT.Role.CAPTAIN,
		_CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng.debug_set_hands_and_deck(hands, deck)

	# p0 Tax unchallenged -> +3 (2 -> 5)
	_assert(bool(eng.declare_action("p0", _CT.ActionType.TAX)["ok"]), "tax:declare")
	_assert(bool(eng.pass_reaction("p1")["ok"]), "tax:p1_pass")
	_assert(bool(eng.pass_reaction("p2")["ok"]), "tax:p2_pass")
	var snap: Dictionary = eng.sanitize_for("p0")
	_assert(int((snap["players"][0] as Dictionary)["coins"]) == 5, "tax:p0_has_5_coins")

	# p1 Foreign Aid blocked by p0 (Duke), unchallenged -> +0 coins
	_assert(bool(eng.declare_action("p1", _CT.ActionType.FOREIGN_AID)["ok"]), "aid:declare")
	_assert(bool(eng.block("p0", _CT.Role.DUKE)["ok"]), "aid:p0_blocks_duke")
	_assert(bool(eng.pass_reaction("p1")["ok"]), "aid:p1_passes_block_challenge")
	_assert(bool(eng.pass_reaction("p2")["ok"]), "aid:p2_passes_block_challenge")
	snap = eng.sanitize_for("p1")
	_assert(int((snap["players"][1] as Dictionary)["coins"]) == 2, "aid:blocked_stays_2")

	# p2 Income -> +1 (2 -> 3)
	_assert(bool(eng.declare_action("p2", _CT.ActionType.INCOME)["ok"]), "income:p2")
	snap = eng.sanitize_for("p2")
	_assert(int((snap["players"][2] as Dictionary)["coins"]) == 3, "income:p2_has_3")
	return true


func test_steal_clamp_and_captain_ambassador_block() -> bool:
	var eng: _CE = _CE.new(_make_rng(404))
	var specs: Array[Dictionary] = _make_specs(3)
	eng.start_game(specs)
	var hands: Dictionary = {
		"p0": [_CT.Role.CAPTAIN, _CT.Role.DUKE],
		"p1": [_CT.Role.CAPTAIN, _CT.Role.CONTESSA],
		"p2": [_CT.Role.AMBASSADOR, _CT.Role.ASSASSIN],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.CAPTAIN,
		_CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng.debug_set_hands_and_deck(hands, deck, {"p0": 2, "p1": 1, "p2": 0})

	# Steal from p2 (0 coins) rejected
	_assert(not bool(eng.declare_action("p0", _CT.ActionType.STEAL, "p2")["ok"]), "steal:reject_0_coin_target")

	# Steal from p1 (1 coin) -> clamp to 1 coin!
	_assert(bool(eng.declare_action("p0", _CT.ActionType.STEAL, "p1")["ok"]), "steal:p0_steals_p1")
	eng.pass_reaction("p1")
	eng.pass_reaction("p2")
	eng.pass_reaction("p1") # pass block
	var snap: Dictionary = eng.sanitize_for("p0")
	_assert(int((snap["players"][0] as Dictionary)["coins"]) == 3, "steal:clamp_p0_gained_1")
	_assert(int((snap["players"][1] as Dictionary)["coins"]) == 0, "steal:clamp_p1_at_0")

	# p1 Income (p1 -> 1), p2 Income (p2 -> 1), then p0 steals from p1 blocked by Captain; next steals from p2 blocked by Ambassador
	eng.declare_action("p1", _CT.ActionType.INCOME)
	eng.declare_action("p2", _CT.ActionType.INCOME)
	eng.declare_action("p0", _CT.ActionType.STEAL, "p1")
	eng.pass_reaction("p1")
	eng.pass_reaction("p2")
	_assert(bool(eng.block("p1", _CT.Role.CAPTAIN)["ok"]), "steal:block_by_captain")
	eng.pass_reaction("p0")
	eng.pass_reaction("p2")

	eng.declare_action("p1", _CT.ActionType.INCOME)
	eng.declare_action("p2", _CT.ActionType.INCOME)
	eng.declare_action("p0", _CT.ActionType.STEAL, "p2")
	eng.pass_reaction("p1")
	eng.pass_reaction("p2")
	_assert(bool(eng.block("p2", _CT.Role.AMBASSADOR)["ok"]), "steal:block_by_ambassador")
	return true


func test_exchange_preserves_deck_15() -> bool:
	var eng: _CE = _CE.new(_make_rng(505))
	var specs: Array[Dictionary] = _make_specs(2)
	eng.start_game(specs)
	var before_total: int = _count_total_cards_via_engine(eng, specs)
	_assert(before_total == 15, "exchange:total_before_15")

	_assert(bool(eng.declare_action("p0", _CT.ActionType.EXCHANGE)["ok"]), "exchange:declare")
	_assert(bool(eng.pass_reaction("p1")["ok"]), "exchange:p1_pass")
	_assert(eng.get_phase() == _CT.Phase.EXCHANGE, "exchange:phase_exchange")

	var snap_p0: Dictionary = eng.sanitize_for("p0")
	var snap_p1: Dictionary = eng.sanitize_for("p1")
	var pool: Array = (snap_p0["pending"] as Dictionary).get("exchange_pool", []) as Array
	_assert(pool.size() == 4, "exchange:pool_size_4_for_actor")
	_assert(not (snap_p1["pending"] as Dictionary).has("exchange_pool"), "exchange:pool_hidden_for_opponent")

	# Reject wrong count or duplicate
	_assert(not bool(eng.choose_exchange("p0", [0])["ok"]), "exchange:reject_1_index")
	_assert(not bool(eng.choose_exchange("p0", [1, 1])["ok"]), "exchange:reject_dup_index")

	_assert(bool(eng.choose_exchange("p0", [2, 3])["ok"]), "exchange:keep_drawn_cards")
	_assert(eng.get_deck_count() == 11, "exchange:deck_restored_11")
	_assert(_count_total_cards_via_engine(eng, specs) == 15, "exchange:total_after_15")
	return true


func test_assassinate_bluff_refund_vs_contessa_burn() -> bool:
	# Case A: Bluff caught -> 3 coins REFUNDED!
	var eng_a: _CE = _CE.new(_make_rng(601))
	eng_a.start_game(_make_specs(2))
	var hands_a: Dictionary = {
		"p0": [_CT.Role.DUKE, _CT.Role.CAPTAIN],
		"p1": [_CT.Role.AMBASSADOR, _CT.Role.CONTESSA],
	}
	var deck_a: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN,
		_CT.Role.CAPTAIN, _CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng_a.debug_set_hands_and_deck(hands_a, deck_a, {"p0": 4, "p1": 2})
	_assert(bool(eng_a.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")["ok"]), "assn_refund:declare")
	var mid_snap: Dictionary = eng_a.sanitize_for("p0")
	_assert(int((mid_snap["players"][0] as Dictionary)["coins"]) == 1, "assn_refund:paid_3_upfront")

	var chal_res: Dictionary = eng_a.challenge("p1")
	_assert(bool(chal_res["ok"]), "assn_refund:p1_challenges_bluff")
	var after_snap: Dictionary = eng_a.sanitize_for("p0")
	_assert(int((after_snap["players"][0] as Dictionary)["coins"]) == 4, "assn_refund:3_coins_refunded")
	var has_refund_toast: bool = false
	for ev_var: Variant in (chal_res["events"] as Array):
		var ev: Dictionary = ev_var as Dictionary
		if str(ev.get("tag", "")) == "toast" and str(ev.get("reason", "")) == "assassinate_refund":
			has_refund_toast = true
	_assert(has_refund_toast, "assn_refund:toast_emitted")

	# Case B: Unchallenged / proven Assassin, then blocked by Contessa -> 3 coins BURNED!
	var eng_b: _CE = _CE.new(_make_rng(602))
	eng_b.start_game(_make_specs(2))
	var hands_b: Dictionary = {
		"p0": [_CT.Role.ASSASSIN, _CT.Role.DUKE],
		"p1": [_CT.Role.CONTESSA, _CT.Role.CAPTAIN],
	}
	var deck_b: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.CAPTAIN,
		_CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng_b.debug_set_hands_and_deck(hands_b, deck_b, {"p0": 4, "p1": 2})
	eng_b.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")
	eng_b.pass_reaction("p1")
	_assert(bool(eng_b.block("p1", _CT.Role.CONTESSA)["ok"]), "assn_burn:p1_blocks_contessa")
	var block_pass: Dictionary = eng_b.pass_reaction("p0")
	_assert(bool(block_pass["ok"]), "assn_burn:p0_accepts_block")
	var snap_b: Dictionary = eng_b.sanitize_for("p0")
	_assert(int((snap_b["players"][0] as Dictionary)["coins"]) == 1, "assn_burn:3_coins_remain_burned")
	_assert(int((snap_b["players"][1] as Dictionary)["alive_card_count"]) == 2, "assn_burn:p1_unharmed")
	return true


func test_prove_and_reshuffle_preserves_counts() -> bool:
	var eng: _CE = _CE.new(_make_rng(707))
	var specs: Array[Dictionary] = _make_specs(2)
	eng.start_game(specs)
	var hands: Dictionary = {
		"p0": [_CT.Role.DUKE, _CT.Role.CONTESSA],
		"p1": [_CT.Role.CAPTAIN, _CT.Role.AMBASSADOR],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN,
		_CT.Role.CAPTAIN, _CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng.debug_set_hands_and_deck(hands, deck)
	eng.declare_action("p0", _CT.ActionType.TAX)
	var res: Dictionary = eng.challenge("p1")
	_assert(bool(res["ok"]), "prove:p1_challenges_real_duke")
	_assert(eng.get_phase() == _CT.Phase.LOSE_CARD, "prove:p1_loses_card")
	eng.choose_lose_card("p1", 0)
	var snap_p0: Dictionary = eng.sanitize_for("p0")
	_assert(int((snap_p0["players"][0] as Dictionary)["alive_card_count"]) == 2, "prove:p0_still_has_2_hidden_cards")
	_assert(int((snap_p0["players"][0] as Dictionary)["coins"]) == 4, "prove:p0_still_gets_tax_3_coins")
	_assert(eng.get_deck_count() == 11, "prove:deck_still_11")
	_assert(_count_total_cards_via_engine(eng, specs) == 15, "prove:total_15")
	return true


func test_assassinate_double_loss_and_one_card_autolose() -> bool:
	# Subcase A: 2-card target challenges real Assassin -> loses 1 card -> passes block -> auto-loses 2nd card immediately!
	var eng: _CE = _CE.new(_make_rng(808))
	eng.start_game(_make_specs(2))
	var hands: Dictionary = {
		"p0": [_CT.Role.ASSASSIN, _CT.Role.DUKE],
		"p1": [_CT.Role.CAPTAIN, _CT.Role.AMBASSADOR],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.CAPTAIN,
		_CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng.debug_set_hands_and_deck(hands, deck, {"p0": 4, "p1": 2})

	eng.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")
	eng.challenge("p1")
	_assert(eng.get_phase() == _CT.Phase.LOSE_CARD, "dbl_loss:p1_loses_challenge_card_first")
	eng.choose_lose_card("p1", 0)
	_assert(eng.get_phase() == _CT.Phase.BLOCK, "dbl_loss:enters_block_with_1_card_left")

	var pass_res: Dictionary = eng.pass_reaction("p1")
	_assert(bool(pass_res["ok"]), "dbl_loss:p1_passes_block")
	# Because p1 only had 1 hidden card left, LOSE_CARD auto-revealed it without prompt -> GAME_OVER!
	_assert(eng.get_phase() == _CT.Phase.GAME_OVER, "dbl_loss:auto_lose_2nd_card_reaches_game_over")
	_assert(eng.get_winner_id() == "p0", "dbl_loss:p0_wins")

	# Subcase B: Target challenges real Assassin, loses 1 card, then blocks with real Contessa -> survives!
	var eng2: _CE = _CE.new(_make_rng(809))
	eng2.start_game(_make_specs(2))
	var hands2: Dictionary = {
		"p0": [_CT.Role.ASSASSIN, _CT.Role.DUKE],
		"p1": [_CT.Role.CAPTAIN, _CT.Role.CONTESSA],
	}
	var deck2: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.CAPTAIN,
		_CT.Role.CAPTAIN, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR, _CT.Role.CONTESSA, _CT.Role.CONTESSA,
	]
	eng2.debug_set_hands_and_deck(hands2, deck2, {"p0": 4, "p1": 2})
	eng2.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")
	eng2.challenge("p1")
	eng2.choose_lose_card("p1", 0) # drop Captain, keep Contessa
	_assert(bool(eng2.block("p1", _CT.Role.CONTESSA)["ok"]), "dbl_loss_save:p1_blocks_contessa")
	eng2.pass_reaction("p0")
	var snap2: Dictionary = eng2.sanitize_for("p1")
	_assert(eng2.get_phase() == _CT.Phase.ACTION, "dbl_loss_save:game_continues")
	_assert(int((snap2["players"][1] as Dictionary)["alive_card_count"]) == 1, "dbl_loss_save:p1_survives_with_1")
	_assert(int((snap2["players"][0] as Dictionary)["coins"]) == 1, "dbl_loss_save:p0_coins_burned")

	# Subcase C: Fake Contessa caught -> loses both cards immediately (1 choice + 1 auto-lose)
	var eng3: _CE = _CE.new(_make_rng(810))
	eng3.start_game(_make_specs(2))
	eng3.debug_set_hands_and_deck(hands, deck, {"p0": 4, "p1": 2})
	eng3.declare_action("p0", _CT.ActionType.ASSASSINATE, "p1")
	eng3.pass_reaction("p1")
	eng3.block("p1", _CT.Role.CONTESSA) # fake!
	eng3.challenge("p0")
	_assert(eng3.get_phase() == _CT.Phase.LOSE_CARD, "fake_contessa:p1_picks_first_card")
	eng3.choose_lose_card("p1", 0)
	_assert(eng3.get_phase() == _CT.Phase.GAME_OVER, "fake_contessa:2nd_card_autolost_game_over")
	return true


func test_sanitize_for_anti_cheat() -> bool:
	var eng: _CE = _CE.new(_make_rng(909))
	eng.start_game(_make_specs(3))
	var s0: Dictionary = eng.sanitize_for("p0")
	_assert(not s0.has("deck"), "sanitize:no_deck_array")
	_assert(int(s0["deck_count"]) == 9, "sanitize:deck_count_9")

	var players: Array = s0["players"] as Array
	var p0_cards: Array = (players[0] as Dictionary)["cards"] as Array
	var p1_cards: Array = (players[1] as Dictionary)["cards"] as Array
	_assert(int((p0_cards[0] as Dictionary)["role"]) >= 0, "sanitize:own_card_visible")
	_assert(int((p1_cards[0] as Dictionary)["role"]) == _CT.ROLE_HIDDEN, "sanitize:opp_card_hidden_0")
	_assert(int((p1_cards[1] as Dictionary)["role"]) == _CT.ROLE_HIDDEN, "sanitize:opp_card_hidden_1")
	return true


func test_disconnect_forfeit_never_deadlocks() -> bool:
	# 1) Forfeit during ACTION_CHALLENGE where actor waits on disconnected p2
	var eng: _CE = _CE.new(_make_rng(1001))
	eng.start_game(_make_specs(3))
	eng.declare_action("p0", _CT.ActionType.TAX)
	eng.pass_reaction("p1")
	_assert(eng.get_phase() == _CT.Phase.ACTION_CHALLENGE, "forfeit:waiting_on_p2")
	eng.forfeit_player("p2")
	# All remaining responders (p1) passed -> Tax resolves and advances to p1's turn!
	_assert(eng.get_phase() == _CT.Phase.ACTION, "forfeit:unblocked_action_advances")
	_assert(eng.get_current_player_id() == "p1", "forfeit:turn_advanced_to_p1")
	var snap: Dictionary = eng.sanitize_for("p0")
	_assert(int((snap["players"][0] as Dictionary)["coins"]) == 5, "forfeit:p0_got_tax")
	var p2_cards: Array = (snap["players"][2] as Dictionary)["cards"] as Array
	_assert(bool((p2_cards[0] as Dictionary)["revealed"]) and bool((p2_cards[1] as Dictionary)["revealed"]), "forfeit:p2_cards_revealed")

	# 2) Forfeit mid-EXCHANGE preserves deck invariant 15
	var eng2: _CE = _CE.new(_make_rng(1002))
	var specs2: Array[Dictionary] = _make_specs(3)
	eng2.start_game(specs2)
	eng2.declare_action("p0", _CT.ActionType.EXCHANGE)
	eng2.pass_reaction("p1")
	eng2.pass_reaction("p2")
	_assert(eng2.get_phase() == _CT.Phase.EXCHANGE, "forfeit_exch:in_exchange")
	eng2.forfeit_player("p0")
	_assert(eng2.get_phase() == _CT.Phase.ACTION, "forfeit_exch:recovered_to_action")
	_assert(_count_total_cards_via_engine(eng2, specs2) == 15, "forfeit_exch:deck_15_preserved")
	return true


func test_bot_card_counting_and_bluff_memory() -> bool:
	# 3 copies of Duke visible (1 in bot hand + 2 revealed on opponent) -> 100% challenge across ALL personalities!
	var fake_state: Dictionary = {
		"phase": _CT.Phase.ACTION_CHALLENGE,
		"players": [
			{
				"id": "opp",
				"name": "Opp",
				"coins": 2,
				"alive": true,
				"alive_card_count": 0,
				"cards": [
					{"role": _CT.Role.DUKE, "revealed": true},
					{"role": _CT.Role.DUKE, "revealed": true},
				],
			},
			{
				"id": "bot",
				"name": "Bot",
				"coins": 2,
				"alive": true,
				"alive_card_count": 2,
				"cards": [
					{"role": _CT.Role.DUKE, "revealed": false},
					{"role": _CT.Role.CONTESSA, "revealed": false},
				],
			},
		],
		"pending": {
			"action": _CT.ActionType.TAX,
			"actor_id": "opp",
			"target_id": "",
			"claimed_role": _CT.Role.DUKE,
			"eligible_responders": ["bot"],
			"passed_ids": [],
		},
		"action_log": [],
	}
	var rng: RandomNumberGenerator = _make_rng(1111)
	for pers: int in [_CT.BotPersonality.ANALYTICAL, _CT.BotPersonality.AGGRESSIVE, _CT.BotPersonality.DECEPTIVE, _CT.BotPersonality.CAUTIOUS]:
		var all_challenged: bool = true
		for _t: int in range(25):
			var react: Dictionary = _CB.decide_reaction(fake_state, "bot", pers, rng)
			if str(react.get("type", "")) != "challenge":
				all_challenged = false
				break
		_assert(all_challenged, "bot_card_count:100pct_challenge_pers_%d" % pers)

	# Verify bluff memory marks burnt vs established
	var mem_state: Dictionary = {
		"action_log": [
			{"actor_id": "bot", "claimed_role": _CT.Role.ASSASSIN, "bluff_caught": true, "resolved": false, "challenged": true},
			{"actor_id": "bot", "claimed_role": _CT.Role.DUKE, "bluff_caught": false, "resolved": true, "challenged": false},
		],
	}
	var mem: Dictionary = _CB._scan_bluff_memory(mem_state, "bot")
	_assert(bool((mem["burnt"] as Dictionary).get(_CT.Role.ASSASSIN, false)), "bot_mem:assassin_burnt")
	_assert(bool((mem["established"] as Dictionary).get(_CT.Role.DUKE, false)), "bot_mem:duke_established")
	return true


func test_network_lan_discovery_enet_and_antispoof() -> bool:
	var host_branch: Node = Node.new()
	host_branch.name = "HostBranch"
	var client_branch: Node = Node.new()
	client_branch.name = "ClientBranch"
	root.add_child(host_branch)
	root.add_child(client_branch)
	await process_frame

	set_multiplayer(MultiplayerAPI.create_default_interface(), host_branch.get_path())
	set_multiplayer(MultiplayerAPI.create_default_interface(), client_branch.get_path())

	var host_net: _CN = _CN.new()
	host_net.name = "CoupNetwork"
	var client_net: _CN = _CN.new()
	client_net.name = "CoupNetwork"
	host_branch.add_child(host_net)
	client_branch.add_child(client_net)
	await process_frame

	var discovered_rooms: Array[Dictionary] = []
	client_net.room_discovered.connect(func(info: Dictionary) -> void:
		discovered_rooms.append(info)
	)
	var client_states: Array[Dictionary] = []
	client_net.state_received.connect(func(st: Dictionary) -> void:
		client_states.append(st)
	)
	var client_connected_info: Dictionary = {"id": "", "token": ""}
	client_net.connected_to_room.connect(func(pid: String, tok: String) -> void:
		client_connected_info["id"] = pid
		client_connected_info["token"] = tok
	)

	var listen_err: int = client_net.start_discovery_listener(_CN.DISCOVERY_PORT)
	_assert(listen_err == OK, "net:discovery_listener_bound")

	var test_port: int = 17777
	var host_err: int = host_net.host_room("Tavern Table", "DaniHost", test_port)
	_assert(host_err == OK, "net:host_room_ok")

	# Wait briefly for UDP discovery packet on loopback
	for _f: int in range(25):
		await process_frame
		if not discovered_rooms.is_empty():
			break

	_assert(not discovered_rooms.is_empty(), "net:udp_room_discovered")
	if not discovered_rooms.is_empty():
		_assert(str(discovered_rooms[0]["room_name"]) == "Tavern Table", "net:udp_room_name")
		_assert(int(discovered_rooms[0]["port"]) == test_port, "net:udp_port")

	client_net.stop_discovery_listener()
	var join_err: int = client_net.join_room("127.0.0.1", test_port, "GuestClient")
	_assert(join_err == OK, "net:client_join_ok")

	for _f: int in range(60):
		await process_frame
		if not str(client_connected_info["id"]).is_empty():
			break

	_assert(not str(client_connected_info["id"]).is_empty(), "net:client_received_welcome")
	_assert(host_net.get_lobby_players().size() == 2, "net:lobby_has_2_players")

	# Verify anti-spoofing peer lookup rejects unknown peer IDs
	_assert(host_net.validate_rpc_sender(1) == "p1", "net:host_peer_maps_p1")
	_assert(host_net.validate_rpc_sender(999999) == "", "net:spoof_peer_rejected")

	var match_res: Dictionary = host_net.start_match(_make_rng(1212))
	_assert(bool(match_res["ok"]), "net:start_match_ok")

	for _f: int in range(30):
		await process_frame
		if not client_states.is_empty():
			break

	_assert(not client_states.is_empty(), "net:client_received_sanitized_state")
	if not client_states.is_empty():
		var st: Dictionary = client_states[client_states.size() - 1]
		var players: Array = st["players"] as Array
		var host_cards: Array = (players[0] as Dictionary)["cards"] as Array
		var client_cards: Array = (players[1] as Dictionary)["cards"] as Array
		_assert(int((host_cards[0] as Dictionary)["role"]) == _CT.ROLE_HIDDEN, "net:client_cannot_see_host_cards")
		_assert(int((client_cards[0] as Dictionary)["role"]) >= 0, "net:client_sees_own_cards")

		# Drive real ENet RPC turn round-trip: Host Tax -> Client passes -> Client Income
		var prev_count: int = client_states.size()
		host_net.send_declare_action(_CT.ActionType.TAX)
		for _f: int in range(30):
			await process_frame
			if client_states.size() > prev_count:
				break
		_assert(client_states.size() > prev_count, "net:client_saw_action_challenge")

		prev_count = client_states.size()
		client_net.send_pass_reaction()
		for _f: int in range(30):
			await process_frame
			if client_states.size() > prev_count:
				break
		var after_tax: Dictionary = client_states[client_states.size() - 1]
		_assert(int((after_tax["players"][0] as Dictionary)["coins"]) == 4, "net:host_tax_resolved_via_rpc")
		_assert(str(after_tax["current_player_id"]) == str(client_connected_info["id"]), "net:turn_passed_to_client")

		prev_count = client_states.size()
		client_net.send_declare_action(_CT.ActionType.INCOME)
		for _f: int in range(30):
			await process_frame
			if client_states.size() > prev_count:
				break
		var after_inc: Dictionary = client_states[client_states.size() - 1]
		_assert(int((after_inc["players"][1] as Dictionary)["coins"]) == 3, "net:client_income_resolved_via_rpc")

		# Verify sessionToken reconnect while grace timeout is active
		host_net.set_grace_timeout(15.0)
		var saved_token: String = str(client_connected_info["token"])
		var disconnected_ids: Array[String] = []
		host_net.player_disconnected_game.connect(func(pid: String, _peer: int) -> void:
			disconnected_ids.append(pid)
		)
		client_net.stop_network()
		for _f: int in range(40):
			await process_frame
			if not disconnected_ids.is_empty():
				break
		_assert(not disconnected_ids.is_empty(), "net:disconnect_detected_by_host")

		# Reconnect with saved sessionToken -> should immediately sync state back!
		prev_count = client_states.size()
		client_connected_info["id"] = ""
		var rejoin_err: int = client_net.join_room("127.0.0.1", test_port, "GuestClient", saved_token)
		_assert(rejoin_err == OK, "net:reconnect_join_ok")
		for _f: int in range(60):
			await process_frame
			if not str(client_connected_info["id"]).is_empty() and client_states.size() > prev_count:
				break
		_assert(str(client_connected_info["id"]) == disconnected_ids[0], "net:reconnect_restored_same_player_id")
		_assert(client_states.size() > prev_count, "net:reconnect_synced_state")

		# Verify immediate forfeit on permanent disconnect ends game cleanly without stall
		host_net.set_grace_timeout(0.0)
		var host_states: Array[Dictionary] = []
		host_net.state_received.connect(func(hst: Dictionary) -> void:
			host_states.append(hst)
		)
		client_net.stop_network()
		for _f: int in range(40):
			await process_frame
			if not host_states.is_empty() and int(host_states[host_states.size() - 1].get("phase", -1)) == _CT.Phase.GAME_OVER:
				break
		_assert(not host_states.is_empty() and int(host_states[host_states.size() - 1].get("phase", -1)) == _CT.Phase.GAME_OVER, "net:forfeit_ends_game_cleanly")

	client_net.stop_network()
	host_net.stop_network()
	host_branch.queue_free()
	client_branch.queue_free()
	await process_frame
	return true


func test_250_bot_simulations() -> bool:
	var total_games: int = 250
	var completed: int = 0
	var total_turns: int = 0
	var max_turns_seen: int = 0
	var personality_wins: Dictionary = {0: 0, 1: 0, 2: 0, 3: 0}

	for g: int in range(total_games):
		var player_count: int = 2 + (g % 5) # 50 games each for 2, 3, 4, 5, 6 players
		var rng: RandomNumberGenerator = _make_rng(50000 + g * 31)
		var eng: _CE = _CE.new(rng)
		var specs: Array[Dictionary] = []
		var pers_by_id: Dictionary = {}
		for i: int in range(player_count):
			var pid: String = "b%d" % i
			var pers: int = (g + i) % 4
			pers_by_id[pid] = pers
			specs.append({
				"id": pid,
				"name": "Bot %d" % i,
				"is_bot": true,
				"bot_personality": pers,
			})

		var start_res: Dictionary = eng.start_game(specs)
		if not bool(start_res["ok"]):
			push_error("Sim %d failed to start" % g)
			return false

		var safety_steps: int = 0
		var max_steps: int = 1200
		while eng.get_phase() != _CT.Phase.GAME_OVER and safety_steps < max_steps:
			safety_steps += 1
			var phase: int = eng.get_phase()

			if phase == _CT.Phase.ACTION:
				var curr: String = eng.get_current_player_id()
				var st: Dictionary = eng.sanitize_for(curr)
				var act: Dictionary = _CB.decide_action(st, curr, int(pers_by_id[curr]), rng)
				var r: Dictionary = eng.declare_action(curr, int(act["action"]), str(act["target_id"]))
				if not bool(r["ok"]):
					push_error("Sim %d action error: %s" % [g, str(r["error"])])
					return false
			elif phase == _CT.Phase.LOSE_CARD:
				var lq: Array[String] = eng.get_loss_queue()
				var victim: String = lq[0]
				var st: Dictionary = eng.sanitize_for(victim)
				var idx: int = _CB.decide_lose_card(st, victim, int(pers_by_id[victim]), rng)
				var r: Dictionary = eng.choose_lose_card(victim, idx)
				if not bool(r["ok"]):
					push_error("Sim %d lose_card error: %s" % [g, str(r["error"])])
					return false
			elif phase == _CT.Phase.EXCHANGE:
				var snap: Dictionary = eng.sanitize_for("")
				var actor_id: String = str((snap["pending"] as Dictionary)["actor_id"])
				var st: Dictionary = eng.sanitize_for(actor_id)
				var keep: Array[int] = _CB.decide_exchange(st, actor_id, int(pers_by_id[actor_id]), rng)
				var r: Dictionary = eng.choose_exchange(actor_id, keep)
				if not bool(r["ok"]):
					push_error("Sim %d exchange error: %s" % [g, str(r["error"])])
					return false
			elif phase == _CT.Phase.ACTION_CHALLENGE or phase == _CT.Phase.BLOCK or phase == _CT.Phase.BLOCK_CHALLENGE:
				var snap: Dictionary = eng.sanitize_for("")
				var pending: Dictionary = snap["pending"] as Dictionary
				var eligible: Array = pending["eligible_responders"] as Array
				var passed_arr: Array = pending["passed_ids"] as Array
				var acted: bool = false
				for resp_var: Variant in eligible:
					var resp_id: String = str(resp_var)
					if resp_id in passed_arr:
						continue
					var st: Dictionary = eng.sanitize_for(resp_id)
					var react: Dictionary = _CB.decide_reaction(st, resp_id, int(pers_by_id[resp_id]), rng)
					var rtype: String = str(react["type"])
					var r: Dictionary
					if rtype == "challenge":
						r = eng.challenge(resp_id)
					elif rtype == "block":
						r = eng.block(resp_id, int(react["role"]))
					else:
						r = eng.pass_reaction(resp_id)
					if not bool(r["ok"]):
						push_error("Sim %d react error: %s" % [g, str(r["error"])])
						return false
					acted = true
					break
				if not acted:
					push_error("Sim %d deadlock in phase %d" % [g, phase])
					return false

		if eng.get_phase() != _CT.Phase.GAME_OVER:
			push_error("Sim %d exceeded max_steps (%d)" % [g, max_steps])
			return false

		var final_snap: Dictionary = eng.sanitize_for("")
		var placements: Array = final_snap["placements"] as Array
		var winner_id: String = eng.get_winner_id()
		if winner_id.is_empty() or placements.size() != player_count or str(placements[0]) != winner_id:
			push_error("Sim %d invalid placements or winner" % g)
			return false
		if _count_total_cards_via_engine(eng, specs) != 15:
			push_error("Sim %d card conservation violated!" % g)
			return false

		completed += 1
		var turns: int = eng.get_turn_number()
		total_turns += turns
		max_turns_seen = maxi(max_turns_seen, turns)
		var win_pers: int = int(pers_by_id[winner_id])
		personality_wins[win_pers] = int(personality_wins[win_pers]) + 1

	_assert(completed == total_games, "sim:all_250_completed")
	var avg_turns: float = float(total_turns) / float(total_games)
	print("SIM STATS: %d/%d finished | avg_turns=%.1f | max_turns=%d | wins(Anal=%d, Aggr=%d, Decp=%d, Caut=%d)" % [
		completed,
		total_games,
		avg_turns,
		max_turns_seen,
		int(personality_wins[0]),
		int(personality_wins[1]),
		int(personality_wins[2]),
		int(personality_wins[3]),
	])
	return true


func test_event_contracts_avatar_and_memory() -> bool:
	var eng: _CE = _CE.new(_make_rng(7701))
	var specs: Array[Dictionary] = [
		{"id": "p1", "name": "Alice", "avatar_key": "sentinel", "is_bot": false},
		{"id": "p2", "name": "Bob", "avatar_key": "assassin_hood", "is_bot": false},
	]
	_assert(bool(eng.start_game(specs)["ok"]), "contracts:start_ok")
	var init_st: Dictionary = eng.sanitize_for("p1")
	_assert(str((init_st["players"][0] as Dictionary).get("avatar_key", "")) == "sentinel", "contracts:avatar_p1")
	_assert(str((init_st["players"][1] as Dictionary).get("avatar_key", "")) == "assassin_hood", "contracts:avatar_p2")

	var prev_ver: int = eng.get_state_version()
	_assert(eng.set_player_connected("p2", false), "contracts:disconnect_changes_state")
	_assert(eng.get_state_version() == prev_ver + 1, "contracts:disconnect_bumps_version")
	_assert(not bool((eng.sanitize_for("p1")["players"][1] as Dictionary).get("connected", true)), "contracts:p2_offline")
	_assert(eng.set_player_connected("p2", true), "contracts:reconnect_restores_state")
	_assert(bool((eng.sanitize_for("p1")["players"][1] as Dictionary).get("connected", false)), "contracts:p2_online")

	var hands: Dictionary = {
		"p1": [_CT.Role.DUKE, _CT.Role.CAPTAIN],
		"p2": [_CT.Role.CONTESSA, _CT.Role.AMBASSADOR],
	}
	var deck: Array[int] = [
		_CT.Role.DUKE, _CT.Role.DUKE,
		_CT.Role.CAPTAIN, _CT.Role.CAPTAIN,
		_CT.Role.CONTESSA, _CT.Role.CONTESSA,
		_CT.Role.AMBASSADOR, _CT.Role.AMBASSADOR,
		_CT.Role.ASSASSIN, _CT.Role.ASSASSIN, _CT.Role.ASSASSIN,
	]
	_assert(eng.debug_set_hands_and_deck(hands, deck, {"p1": 4, "p2": 2}), "contracts:debug_hands_ok")

	_assert(bool(eng.declare_action("p1", _CT.ActionType.ASSASSINATE, "p2")["ok"]), "contracts:p1_assassinate_bluff")
	var ch_res: Dictionary = eng.challenge("p2")
	_assert(bool(ch_res["ok"]), "contracts:p2_challenge_ok")
	var evs: Array = ch_res.get("events", []) as Array
	var saw_clash: bool = false
	var saw_refund_coin: bool = false
	var saw_refund_toast: bool = false
	for ev_var: Variant in evs:
		var ev: Dictionary = ev_var as Dictionary
		if str(ev.get("tag", "")) == "anim" and str(ev.get("name", "")) == "challenge_clash":
			saw_clash = (str(ev.get("challenger_id", "")) == "p2" and str(ev.get("accused_id", "")) == "p1" and str(ev.get("actor_id", "")) == "p2" and str(ev.get("target_id", "")) == "p1")
		elif str(ev.get("tag", "")) == "coins" and str(ev.get("reason", "")) == "assassinate_refund":
			saw_refund_coin = true
		elif str(ev.get("tag", "")) == "toast" and str(ev.get("reason", "")) == "assassinate_refund":
			saw_refund_toast = true
	_assert(saw_clash, "contracts:challenge_clash_keys")
	_assert(saw_refund_coin, "contracts:assassinate_refund_coins")
	_assert(saw_refund_toast, "contracts:assassinate_refund_toast")

	var mem_p1: Dictionary = eng.sanitize_for("p1").get("bot_memory", {}) as Dictionary
	_assert((mem_p1.get("burnt", {}) as Dictionary).has(_CT.Role.ASSASSIN), "contracts:incremental_burnt_memory")

	var lose_res: Dictionary = eng.choose_lose_card("p1", 1)
	_assert(bool(lose_res["ok"]), "contracts:p1_loses_card")
	var saw_lose_anim: bool = false
	for ev_var: Variant in (lose_res.get("events", []) as Array):
		var ev: Dictionary = ev_var as Dictionary
		if str(ev.get("tag", "")) == "anim" and str(ev.get("name", "")) == "lose_influence":
			saw_lose_anim = (str(ev.get("player_id", "")) == "p1" and str(ev.get("actor_id", "")) == "p1" and int(ev.get("action", -1)) == _CT.ActionType.ASSASSINATE and str(ev.get("attacker_id", "")) == "p1")
	_assert(saw_lose_anim, "contracts:lose_influence_payload")

	_assert(bool(eng.declare_action("p2", _CT.ActionType.TAX)["ok"]), "contracts:p2_tax_ok")
	_assert(bool(eng.pass_reaction("p1")["ok"]), "contracts:p1_pass_tax")
	var mem_p2: Dictionary = eng.sanitize_for("p2").get("bot_memory", {}) as Dictionary
	_assert((mem_p2.get("established", {}) as Dictionary).has(_CT.Role.DUKE), "contracts:incremental_established_memory")

	var log_after: Array = eng.sanitize_for("p1").get("action_log", []) as Array
	_assert(not log_after.is_empty() and not str((log_after[log_after.size() - 1] as Dictionary).get("summary", "")).is_empty(), "contracts:log_has_summary")

	for _i: int in range(28):
		var cur: String = eng.get_current_player_id()
		if eng.get_phase() == _CT.Phase.ACTION:
			var coins_now: int = 0
			for p_var: Variant in (eng.sanitize_for(cur).get("players", []) as Array):
				var pd: Dictionary = p_var as Dictionary
				if str(pd.get("id", "")) == cur:
					coins_now = int(pd.get("coins", 0))
			if coins_now >= _CT.MANDATORY_COUP_COINS:
				break
			eng.declare_action(cur, _CT.ActionType.INCOME)
	_assert((eng.sanitize_for("p1").get("action_log", []) as Array).size() <= _CE.MAX_SANITIZED_LOG, "contracts:action_log_capped")
	return true


func test_network_contracts_kick_timeout_and_rematch() -> bool:
	var host_branch: Node = Node.new()
	host_branch.name = "HostBranch2"
	var client1_branch: Node = Node.new()
	client1_branch.name = "Client1Branch"
	var client2_branch: Node = Node.new()
	client2_branch.name = "Client2Branch"

	var host_net: _CN = _CN.new()
	host_net.name = "CoupNetwork"
	var client1_net: _CN = _CN.new()
	client1_net.name = "CoupNetwork"
	var client2_net: _CN = _CN.new()
	client2_net.name = "CoupNetwork"

	host_branch.add_child(host_net)
	client1_branch.add_child(client1_net)
	client2_branch.add_child(client2_net)
	root.add_child(host_branch)
	root.add_child(client1_branch)
	root.add_child(client2_branch)
	host_branch.get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), host_branch.get_path())
	client1_branch.get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), client1_branch.get_path())
	client2_branch.get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), client2_branch.get_path())
	await process_frame

	var test_port: int = 17931
	_assert(host_net.host_room("Contract Table", "Hosty", test_port, "noble") == OK, "net2:host_ok")
	var c1_joined: Array[String] = []
	var c1_restarted: Array[bool] = []
	var c1_states: Array[Dictionary] = []
	client1_net.connected_to_room.connect(func(pid: String, _tok: String) -> void: c1_joined.append(pid))
	client1_net.game_started.connect(func() -> void: c1_restarted.append(true))
	client1_net.state_received.connect(func(st: Dictionary) -> void: c1_states.append(st))

	var long_name: String = "VeryLongNameExceedingTwentyFourCharactersHere"
	_assert(client1_net.join_room("127.0.0.1", test_port, long_name, "", "merchant") == OK, "net2:c1_join_ok")
	var t0: int = Time.get_ticks_msec()
	while c1_joined.is_empty() and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	_assert(not c1_joined.is_empty(), "net2:c1_welcomed")

	var lobby: Array[Dictionary] = host_net.get_lobby_players()
	_assert(lobby.size() == 2, "net2:lobby_2p")
	_assert(str(lobby[1].get("name", "")).length() <= _CN.MAX_PLAYER_NAME_LEN, "net2:name_clamped_24")
	_assert(str(lobby[1].get("avatar_key", "")) == "merchant", "net2:avatar_merchant_synced")

	host_net.set_grace_timeout(15.0)
	host_net.set_server_interrupt_timeout(0.08)
	_assert(bool(host_net.start_match(_make_rng(8801))["ok"]), "net2:start_match_ok")
	t0 = Time.get_ticks_msec()
	while c1_states.is_empty() and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	_assert(not c1_states.is_empty(), "net2:c1_received_initial_state")
	var prev_restarts: int = c1_restarted.size()

	# Server interrupt timeout should auto-pass stalled client on host TAX
	var host_states: Array[Dictionary] = []
	host_net.state_received.connect(func(st: Dictionary) -> void: host_states.append(st))
	host_net.send_declare_action(_CT.ActionType.TAX)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		await process_frame
		if not host_states.is_empty() and int(host_states[host_states.size() - 1].get("phase", -1)) == _CT.Phase.ACTION and str(host_states[host_states.size() - 1].get("current_player_id", "")) == c1_joined[0]:
			break
	_assert(not host_states.is_empty() and int((host_states[host_states.size() - 1]["players"][0] as Dictionary).get("coins", 0)) == 4, "net2:server_interrupt_timeout_autopasses")

	# Server per-turn ACTION timeout should auto-fallback stalled client to INCOME
	host_net.set_server_action_timeout(0.08)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		await process_frame
		if str(host_states[host_states.size() - 1].get("current_player_id", "")) == "p1" and int(host_states[host_states.size() - 1].get("turn_number", 0)) >= 3:
			break
	var after_turn_timeout: Dictionary = host_states[host_states.size() - 1]
	_assert(str(after_turn_timeout.get("current_player_id", "")) == "p1", "net2:server_action_timeout_advances_turn")
	_assert(int((after_turn_timeout["players"][1] as Dictionary).get("coins", 0)) == 3, "net2:server_action_timeout_took_income")
	host_net.set_server_action_timeout(25.0)

	# Rematch emitted to client
	_assert(bool(host_net.start_match(_make_rng(8802))["ok"]), "net2:rematch_ok")
	t0 = Time.get_ticks_msec()
	while c1_restarted.size() <= prev_restarts and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	_assert(c1_restarted.size() > prev_restarts, "net2:c1_received_rematch_signal")

	# Reject & kick client2 trying to join active match
	var c2_rejected: Array[String] = []
	var c2_disconnected: Array[bool] = []
	client2_net.action_rejected.connect(func(r: String) -> void: c2_rejected.append(r))
	client2_net.host_disconnected.connect(func() -> void: c2_disconnected.append(true))
	_assert(client2_net.join_room("127.0.0.1", test_port, "LateComer") == OK, "net2:c2_join_attempt")
	t0 = Time.get_ticks_msec()
	while (c2_rejected.is_empty() or c2_disconnected.is_empty()) and Time.get_ticks_msec() - t0 < 2500:
		await process_frame
	_assert(not c2_rejected.is_empty(), "net2:c2_rejected_midmatch")
	_assert(not c2_disconnected.is_empty(), "net2:c2_disconnected_after_reject")

	client2_net.stop_network()
	client1_net.stop_network()
	host_net.stop_network()
	host_branch.queue_free()
	client1_branch.queue_free()
	client2_branch.queue_free()
	await process_frame
	return true
