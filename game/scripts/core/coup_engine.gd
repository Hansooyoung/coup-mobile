class_name CoupEngine
extends RefCounted

const _CT := preload("res://scripts/core/coup_types.gd")

const MAX_SANITIZED_LOG: int = 24

var _rng: RandomNumberGenerator
var _players: Array[Dictionary] = []
var _deck: Array[int] = []
var _turn_index: int = 0
var _turn_number: int = 0
var _phase: int = _CT.Phase.LOBBY
var _pending: Dictionary = {}
var _loss_queue: Array[String] = []
var _eliminated_order: Array[String] = []
var _winner_id: String = ""
var _state_version: int = 0
var _stats: Dictionary = {}
var _action_log: Array[Dictionary] = []
var _bluff_memory: Dictionary = {}
var _step_events: Array[Dictionary] = []
var _last_events: Array[Dictionary] = []


func _init(rng: RandomNumberGenerator = null) -> void:
	if rng != null:
		_rng = rng
	else:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()


func set_rng(rng: RandomNumberGenerator) -> void:
	if rng != null:
		_rng = rng


func get_rng() -> RandomNumberGenerator:
	return _rng


func get_phase() -> int:
	return _phase


func get_turn_index() -> int:
	return _turn_index


func get_turn_number() -> int:
	return _turn_number


func get_state_version() -> int:
	return _state_version


func get_winner_id() -> String:
	return _winner_id


func get_deck_count() -> int:
	return _deck.size()


func get_player_count() -> int:
	return _players.size()


func get_current_player_id() -> String:
	if _players.is_empty() or _turn_index < 0 or _turn_index >= _players.size():
		return ""
	return str(_players[_turn_index].get("id", ""))


func get_loss_queue() -> Array[String]:
	var copy: Array[String] = []
	for pid: String in _loss_queue:
		copy.append(pid)
	return copy


func get_eliminated_order() -> Array[String]:
	var copy: Array[String] = []
	for pid: String in _eliminated_order:
		copy.append(pid)
	return copy


func get_last_events() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for ev: Dictionary in _last_events:
		copy.append(ev.duplicate(true))
	return copy


func get_pending_actor_id() -> String:
	return str(_pending.get("actor_id", ""))


func get_eligible_responders() -> Array[String]:
	return _get_eligible_responders()


func get_pending_passed_ids() -> Array[String]:
	var out: Array[String] = []
	for pid_var: Variant in (_pending.get("passed_ids", []) as Array):
		out.append(str(pid_var))
	return out


func get_first_alive_card_index(player_id: String) -> int:
	var player: Dictionary = _find_player(player_id)
	if player.is_empty():
		return -1
	var alive: Array[int] = _alive_card_indices(player)
	return alive[0] if not alive.is_empty() else -1


func get_exchange_keep_count(player_id: String) -> int:
	var player: Dictionary = _find_player(player_id)
	if player.is_empty():
		return 0
	return _alive_card_indices(player).size()


func get_default_action_fallback(actor_id: String) -> Dictionary:
	var actor: Dictionary = _find_player(actor_id)
	if actor.is_empty():
		return {"action": _CT.ActionType.INCOME, "target_id": ""}
	if int(actor.get("coins", 0)) >= _CT.MANDATORY_COUP_COINS:
		for p: Dictionary in _players:
			var pid: String = str(p.get("id", ""))
			if pid != actor_id and _is_player_alive(p):
				return {"action": _CT.ActionType.COUP, "target_id": pid}
	return {"action": _CT.ActionType.INCOME, "target_id": ""}


func set_player_connected(player_id: String, connected_flag: bool) -> bool:
	var player: Dictionary = _find_player(player_id)
	if player.is_empty():
		return false
	if bool(player.get("connected", true)) == connected_flag:
		return false
	player["connected"] = connected_flag
	_step_events.clear()
	_commit_events()
	_state_version += 1
	return true


func start_game(player_specs: Array[Dictionary]) -> Dictionary:
	_step_events.clear()
	if player_specs.size() < _CT.MIN_PLAYERS or player_specs.size() > _CT.MAX_PLAYERS:
		return _fail("Player count must be between %d and %d" % [_CT.MIN_PLAYERS, _CT.MAX_PLAYERS])

	var seen_ids: Dictionary = {}
	for spec: Dictionary in player_specs:
		var pid: String = str(spec.get("id", "")).strip_edges()
		if pid.is_empty():
			return _fail("Every player must have a non-empty id")
		if seen_ids.has(pid):
			return _fail("Duplicate player id: %s" % pid)
		seen_ids[pid] = true

	_players.clear()
	_deck.clear()
	_loss_queue.clear()
	_eliminated_order.clear()
	_action_log.clear()
	_bluff_memory.clear()
	_stats.clear()
	_pending.clear()
	_winner_id = ""
	_turn_index = 0
	_turn_number = 1
	_state_version = 1

	var all_roles: Array[int] = _CT.get_all_roles()
	for role: int in all_roles:
		for _copy_idx: int in range(_CT.MAX_DECK_COPIES):
			_deck.append(role)
	_shuffle_deck()

	var total_players: int = player_specs.size()
	for seat: int in range(total_players):
		var spec: Dictionary = player_specs[seat]
		var pid: String = str(spec.get("id", ""))
		var pname: String = str(spec.get("name", pid))
		var is_bot: bool = bool(spec.get("is_bot", false))
		var personality: int = int(spec.get("bot_personality", _CT.BotPersonality.ANALYTICAL))
		var starting_coins: int = 1 if (total_players == 2 and seat == 0) else 2

		var card0: int = _draw_card()
		var card1: int = _draw_card()
		var cards: Array[Dictionary] = [
			{"role": card0, "revealed": false},
			{"role": card1, "revealed": false},
		]

		_players.append({
			"id": pid,
			"name": pname,
			"avatar_key": str(spec.get("avatar_key", "bard")),
			"seat_index": seat,
			"is_bot": is_bot,
			"bot_personality": personality,
			"coins": starting_coins,
			"cards": cards,
			"connected": bool(spec.get("connected", true)),
		})
		_bluff_memory[pid] = {
			"established": {},
			"burnt": {},
		}

		_stats[pid] = {
			"actions_taken": 0,
			"bluffs_attempted": 0,
			"bluffs_caught": 0,
			"challenges_won": 0,
			"challenges_lost": 0,
			"blocks_succeeded": 0,
			"kills": 0,
			"coins_gained": starting_coins,
		}

		_emit_event({
			"tag": "deal",
			"actor_id": pid,
			"count": 2,
			"anim": "deal_cards",
			"sfx": "cardPlace1",
		})

	_phase = _CT.Phase.ACTION
	_emit_event({
		"tag": "anim",
		"name": "deal_cards",
		"player_count": total_players,
	})
	_emit_event({
		"tag": "sfx",
		"name": "cardFan1",
	})
	_emit_event({
		"tag": "toast",
		"text": "Match started — %d players" % total_players,
		"reason": "game_start",
	})

	_commit_events()
	return _ok()


func debug_set_hands_and_deck(hands: Dictionary, remaining_deck: Array[int], coins_override: Dictionary = {}) -> bool:
	var counts: Dictionary = {}
	for role: int in _CT.get_all_roles():
		counts[role] = 0

	for p: Dictionary in _players:
		var pid: String = str(p["id"])
		if not hands.has(pid):
			return false
		var new_cards: Array = hands[pid] as Array
		if new_cards.size() != 2:
			return false
		for c: Variant in new_cards:
			var r: int = int(c)
			if not counts.has(r):
				return false
			counts[r] = int(counts[r]) + 1

	for r: int in remaining_deck:
		if not counts.has(r):
			return false
		counts[r] = int(counts[r]) + 1

	for role: int in _CT.get_all_roles():
		if int(counts[role]) != _CT.MAX_DECK_COPIES:
			return false

	for p: Dictionary in _players:
		var pid: String = str(p["id"])
		var new_cards: Array = hands[pid] as Array
		var rebuilt: Array[Dictionary] = []
		for idx: int in range(new_cards.size()):
			rebuilt.append({
				"role": int(new_cards[idx]),
				"revealed": false,
			})
		p["cards"] = rebuilt
		if coins_override.has(pid):
			p["coins"] = maxi(0, int(coins_override[pid]))

	_deck.clear()
	for r: int in remaining_deck:
		_deck.append(r)

	_state_version += 1
	return true


func declare_action(actor_id: String, action: int, target_id: String = "") -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.ACTION:
		return _fail("Wait for the current step (%s) to finish" % _CT.get_phase_label(_phase))

	var actor: Dictionary = _find_player(actor_id)
	if actor.is_empty():
		return _fail("Player is no longer at the table")
	if actor_id != get_current_player_id():
		return _fail("Wait for your turn")
	if not _is_player_alive(actor):
		return _fail("Eliminated player cannot act")
	if not _CT.ACTION_NAMES.has(action):
		return _fail("Invalid action selected")

	var actor_coins: int = int(actor["coins"])
	if actor_coins >= _CT.MANDATORY_COUP_COINS and action != _CT.ActionType.COUP:
		return _fail("You must Coup when holding 10 or more coins")

	var cost: int = _CT.get_action_cost(action)
	if actor_coins < cost:
		return _fail("Not enough coins for %s" % _CT.get_action_name(action))

	var resolved_target: String = ""
	if _CT.action_requires_target(action):
		if target_id.is_empty() or target_id == actor_id:
			return _fail("Choose a valid opponent for %s" % _CT.get_action_name(action))
		var target: Dictionary = _find_player(target_id)
		if target.is_empty() or not _is_player_alive(target):
			return _fail("Selected opponent is already eliminated")
		if action == _CT.ActionType.STEAL and int(target["coins"]) < 1:
			return _fail("Target has no coins to steal")
		resolved_target = target_id

	if cost > 0:
		actor["coins"] = actor_coins - cost
		_emit_event({
			"tag": "coins",
			"actor_id": actor_id,
			"target_id": "",
			"delta": -cost,
			"reason": "action_cost",
			"anim": "coin_fly",
			"sfx": "chipsHandle1",
		})

	var actor_stats: Dictionary = _stats[actor_id]
	actor_stats["actions_taken"] = int(actor_stats["actions_taken"]) + 1

	var claimed_role: int = _CT.get_required_claim(action)
	if claimed_role != _CT.ROLE_HIDDEN and not _player_has_role(actor, claimed_role):
		actor_stats["bluffs_attempted"] = int(actor_stats["bluffs_attempted"]) + 1

	var action_summary: String = "%s %s" % [str(actor["name"]), _CT.get_action_name(action)]
	if action == _CT.ActionType.INCOME:
		action_summary = "%s takes Income, +1 coin" % str(actor["name"])
	elif action == _CT.ActionType.FOREIGN_AID:
		action_summary = "%s seeks Foreign Aid" % str(actor["name"])
	elif action == _CT.ActionType.COUP:
		action_summary = "%s launches Coup on %s" % [str(actor["name"]), _player_name(resolved_target)]
	elif claimed_role != _CT.ROLE_HIDDEN:
		action_summary = "%s claims %s for %s" % [str(actor["name"]), _CT.get_role_name(claimed_role), _CT.get_action_name(action)]
		if not resolved_target.is_empty():
			action_summary += " against %s" % _player_name(resolved_target)

	var log_entry: Dictionary = {
		"turn": _turn_number,
		"type": "action",
		"actor_id": actor_id,
		"action": action,
		"target_id": resolved_target,
		"claimed_role": claimed_role,
		"challenged": false,
		"challenge_failed": false,
		"bluff_caught": false,
		"resolved": false,
		"summary": action_summary,
	}
	var log_idx: int = _action_log.size()
	_action_log.append(log_entry)

	_pending = {
		"action": action,
		"actor_id": actor_id,
		"target_id": resolved_target,
		"claimed_role": claimed_role,
		"cost_paid": cost,
		"passed_ids": [],
		"block": {},
		"drawn_cards": [],
		"resume_after_loss": "NEXT_TURN",
		"action_log_idx": log_idx,
		"block_log_idx": -1,
		"double_loss_candidate": false,
	}

	if action == _CT.ActionType.INCOME:
		actor["coins"] = int(actor["coins"]) + 1
		actor_stats["coins_gained"] = int(actor_stats["coins_gained"]) + 1
		log_entry["resolved"] = true
		_emit_event({
			"tag": "anim",
			"name": "declare_action",
			"action": action,
			"actor_id": actor_id,
			"target_id": "",
		})
		_emit_event({
			"tag": "coins",
			"actor_id": actor_id,
			"target_id": "",
			"delta": 1,
			"reason": "income",
			"anim": "coin_fly",
			"sfx": "chipLay1",
		})
		_emit_event({
			"tag": "toast",
			"actor_id": actor_id,
			"text": "%s takes Income, +1 coin" % str(actor["name"]),
			"reason": "income",
		})
		_advance_turn()
		_commit_events()
		return _ok()

	if action == _CT.ActionType.COUP:
		log_entry["resolved"] = true
		_emit_event({
			"tag": "anim",
			"name": "coup_stamp",
			"actor_id": actor_id,
			"target_id": resolved_target,
		})
		_emit_event({
			"tag": "sfx",
			"name": "bong_001",
			"actor_id": actor_id,
		})
		_emit_event({
			"tag": "toast",
			"actor_id": actor_id,
			"target_id": resolved_target,
			"text": "%s launches Coup on %s!" % [str(actor["name"]), _player_name(resolved_target)],
			"reason": "coup",
		})
		actor_stats["kills"] = int(actor_stats["kills"]) + 1
		_loss_queue.append(resolved_target)
		_pending["resume_after_loss"] = "NEXT_TURN"
		_process_loss_queue()
		_commit_events()
		return _ok()

	if action == _CT.ActionType.FOREIGN_AID:
		_phase = _CT.Phase.BLOCK
		_emit_event({
			"tag": "anim",
			"name": "declare_action",
			"action": action,
			"actor_id": actor_id,
			"target_id": "",
		})
		_emit_event({
			"tag": "toast",
			"actor_id": actor_id,
			"text": "%s requests Foreign Aid" % str(actor["name"]),
			"reason": "foreign_aid_declared",
		})
		_emit_event({"tag": "sfx", "name": "click1"})
		_state_version += 1
		_commit_events()
		return _ok()

	# Challengeable character actions: TAX, ASSASSINATE, STEAL, EXCHANGE
	_phase = _CT.Phase.ACTION_CHALLENGE
	_emit_event({
		"tag": "anim",
		"name": "declare_action",
		"action": action,
		"actor_id": actor_id,
		"target_id": resolved_target,
	})
	if action == _CT.ActionType.ASSASSINATE:
		_emit_event({
			"tag": "anim",
			"name": "assassinate_declare",
			"actor_id": actor_id,
			"target_id": resolved_target,
		})
	var claim_toast: String = "%s claims %s for %s" % [
		str(actor["name"]),
		_CT.get_role_name(claimed_role),
		_CT.get_action_name(action),
	]
	if not resolved_target.is_empty():
		claim_toast += " on %s" % _player_name(resolved_target)
	_emit_event({
		"tag": "toast",
		"actor_id": actor_id,
		"target_id": resolved_target,
		"text": claim_toast,
		"reason": "claim_declared",
	})
	_emit_event({"tag": "sfx", "name": "click3"})
	_state_version += 1
	_commit_events()
	return _ok()


func pass_reaction(player_id: String) -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.ACTION_CHALLENGE and _phase != _CT.Phase.BLOCK and _phase != _CT.Phase.BLOCK_CHALLENGE:
		return _fail("Cannot pass right now")

	var eligible: Array[String] = _get_eligible_responders()
	if not (player_id in eligible):
		return _fail("You cannot respond right now")

	var passed_raw: Array = _pending.get("passed_ids", []) as Array
	if player_id in passed_raw:
		return _fail("Already responded")

	passed_raw.append(player_id)
	_pending["passed_ids"] = passed_raw
	_emit_event({
		"tag": "anim",
		"name": "pass_reaction",
		"actor_id": player_id,
	})
	_check_all_passed()
	_commit_events()
	return _ok()


func challenge(challenger_id: String) -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.ACTION_CHALLENGE and _phase != _CT.Phase.BLOCK_CHALLENGE:
		return _fail("Nothing to challenge right now")

	var eligible: Array[String] = _get_eligible_responders()
	if not (challenger_id in eligible):
		return _fail("You cannot challenge right now")
	var passed_raw: Array = _pending.get("passed_ids", []) as Array
	if challenger_id in passed_raw:
		return _fail("Already responded")

	var challenger: Dictionary = _find_player(challenger_id)
	var challenger_stats: Dictionary = _stats[challenger_id]

	if _phase == _CT.Phase.ACTION_CHALLENGE:
		var actor_id: String = str(_pending["actor_id"])
		var actor: Dictionary = _find_player(actor_id)
		var actor_stats: Dictionary = _stats[actor_id]
		var declared_action: int = int(_pending["action"])
		var claimed_role: int = int(_pending["claimed_role"])
		var has_claim: bool = _player_has_role(actor, claimed_role)

		var log_idx: int = int(_pending.get("action_log_idx", -1))
		if log_idx >= 0 and log_idx < _action_log.size():
			_action_log[log_idx]["challenged"] = true
			_action_log[log_idx]["challenge_failed"] = has_claim
			_action_log[log_idx]["bluff_caught"] = not has_claim
			if has_claim:
				_action_log[log_idx]["summary"] = "%s proves %s vs %s" % [str(actor["name"]), _CT.get_role_name(claimed_role), str(challenger["name"])]
			else:
				_action_log[log_idx]["summary"] = "%s caught %s bluffing %s" % [str(challenger["name"]), str(actor["name"]), _CT.get_role_name(claimed_role)]
		if not has_claim:
			_record_bluff_memory(actor_id, claimed_role, true)

		_emit_event({
			"tag": "challenge",
			"challenger_id": challenger_id,
			"challenger_name": str(challenger["name"]),
			"accused_id": actor_id,
			"accused_name": str(actor["name"]),
			"action": declared_action,
			"role": claimed_role,
			"bluff_caught": not has_claim,
			"phase": "action_challenge",
			"anim": "challenge_clash",
			"sfx": "maximize_001",
		})
		_emit_event({
			"tag": "anim",
			"name": "challenge_clash",
			"actor_id": challenger_id,
			"target_id": actor_id,
			"challenger_id": challenger_id,
			"accused_id": actor_id,
		})

		if has_claim:
			challenger_stats["challenges_lost"] = int(challenger_stats["challenges_lost"]) + 1
			_prove_and_reshuffle(actor, claimed_role)
			_emit_event({
				"tag": "toast",
				"actor_id": actor_id,
				"target_id": challenger_id,
				"text": "%s proves %s! %s loses influence" % [
					str(actor["name"]),
					_CT.get_role_name(claimed_role),
					str(challenger["name"]),
				],
				"reason": "challenge_failed",
			})
			_loss_queue.append(challenger_id)
			if declared_action == _CT.ActionType.TAX or declared_action == _CT.ActionType.EXCHANGE:
				_pending["resume_after_loss"] = "RESOLVE_ACTION"
			else:
				var target_id: String = str(_pending.get("target_id", ""))
				_pending["double_loss_candidate"] = (declared_action == _CT.ActionType.ASSASSINATE and challenger_id == target_id)
				_pending["resume_after_loss"] = "TO_BLOCK"
			_process_loss_queue()
		else:
			challenger_stats["challenges_won"] = int(challenger_stats["challenges_won"]) + 1
			actor_stats["bluffs_caught"] = int(actor_stats["bluffs_caught"]) + 1
			var cost_paid: int = int(_pending.get("cost_paid", 0))
			if declared_action == _CT.ActionType.ASSASSINATE and cost_paid > 0:
				actor["coins"] = int(actor["coins"]) + cost_paid
				_pending["cost_paid"] = 0
				_emit_event({
					"tag": "coins",
					"actor_id": actor_id,
					"target_id": "",
					"delta": cost_paid,
					"reason": "assassinate_refund",
					"anim": "coin_fly",
					"sfx": "chipLay2",
				})
				_emit_event({
					"tag": "toast",
					"actor_id": actor_id,
					"text": "%s caught bluffing Assassin — 3 coins refunded" % str(actor["name"]),
					"reason": "assassinate_refund",
				})
			else:
				_emit_event({
					"tag": "toast",
					"actor_id": challenger_id,
					"target_id": actor_id,
					"text": "%s caught %s bluffing %s!" % [
						str(challenger["name"]),
						str(actor["name"]),
						_CT.get_role_name(claimed_role),
					],
					"reason": "bluff_caught",
				})
			_emit_event({"tag": "sfx", "name": "error_001"})
			_loss_queue.append(actor_id)
			_pending["resume_after_loss"] = "NEXT_TURN"
			_process_loss_queue()

		_commit_events()
		return _ok()

	# BLOCK_CHALLENGE
	var block_info: Dictionary = _pending.get("block", {}) as Dictionary
	var blocker_id: String = str(block_info.get("blocker_id", ""))
	var blocker: Dictionary = _find_player(blocker_id)
	var blocker_stats: Dictionary = _stats[blocker_id]
	var block_role: int = int(block_info.get("role", _CT.ROLE_HIDDEN))
	var action: int = int(_pending["action"])
	var has_block_card: bool = _player_has_role(blocker, block_role)

	var block_log_idx: int = int(_pending.get("block_log_idx", -1))
	if block_log_idx >= 0 and block_log_idx < _action_log.size():
		_action_log[block_log_idx]["challenged"] = true
		_action_log[block_log_idx]["challenge_failed"] = has_block_card
		_action_log[block_log_idx]["bluff_caught"] = not has_block_card
		if has_block_card:
			_action_log[block_log_idx]["summary"] = "%s proves %s block vs %s" % [str(blocker["name"]), _CT.get_role_name(block_role), str(challenger["name"])]
		else:
			_action_log[block_log_idx]["summary"] = "%s caught %s bluffing %s block" % [str(challenger["name"]), str(blocker["name"]), _CT.get_role_name(block_role)]
	if not has_block_card:
		_record_bluff_memory(blocker_id, block_role, true)

	_emit_event({
		"tag": "challenge",
		"challenger_id": challenger_id,
		"challenger_name": str(challenger["name"]),
		"accused_id": blocker_id,
		"accused_name": str(blocker["name"]),
		"action": action,
		"role": block_role,
		"bluff_caught": not has_block_card,
		"phase": "block_challenge",
		"anim": "challenge_clash",
		"sfx": "maximize_001",
	})
	_emit_event({
		"tag": "anim",
		"name": "challenge_clash",
		"actor_id": challenger_id,
		"target_id": blocker_id,
		"challenger_id": challenger_id,
		"accused_id": blocker_id,
	})

	if has_block_card:
		challenger_stats["challenges_lost"] = int(challenger_stats["challenges_lost"]) + 1
		blocker_stats["blocks_succeeded"] = int(blocker_stats["blocks_succeeded"]) + 1
		if block_log_idx >= 0 and block_log_idx < _action_log.size():
			_action_log[block_log_idx]["resolved"] = true
		_prove_and_reshuffle(blocker, block_role)
		_emit_event({
			"tag": "block",
			"blocker_id": blocker_id,
			"role": block_role,
			"action": action,
			"succeeded": true,
			"anim": "block_shield",
			"sfx": "confirmation_001",
		})
		if action == _CT.ActionType.ASSASSINATE:
			_emit_event({
				"tag": "toast",
				"actor_id": str(_pending["actor_id"]),
				"target_id": blocker_id,
				"text": "Assassinate blocked by %s with %s — 3 coins lost" % [str(blocker["name"]), _CT.get_role_name(block_role)],
				"reason": "coins_lost_blocked",
			})
		else:
			_emit_event({
				"tag": "toast",
				"actor_id": blocker_id,
				"target_id": challenger_id,
				"text": "%s proves %s! Block succeeds" % [str(blocker["name"]), _CT.get_role_name(block_role)],
				"reason": "block_proven",
			})
		_loss_queue.append(challenger_id)
		_pending["resume_after_loss"] = "NEXT_TURN"
		_process_loss_queue()
	else:
		challenger_stats["challenges_won"] = int(challenger_stats["challenges_won"]) + 1
		blocker_stats["bluffs_caught"] = int(blocker_stats["bluffs_caught"]) + 1
		_emit_event({
			"tag": "block",
			"blocker_id": blocker_id,
			"role": block_role,
			"action": action,
			"succeeded": false,
			"anim": "block_shield_break",
			"sfx": "error_001",
		})
		_emit_event({
			"tag": "toast",
			"actor_id": challenger_id,
			"target_id": blocker_id,
			"text": "%s caught %s bluffing %s block!" % [
				str(challenger["name"]),
				str(blocker["name"]),
				_CT.get_role_name(block_role),
			],
			"reason": "block_bluff_caught",
		})
		_loss_queue.append(blocker_id)
		if action == _CT.ActionType.ASSASSINATE:
			_pending["double_loss_candidate"] = true
			_loss_queue.append(str(_pending["target_id"]))
			_pending["resume_after_loss"] = "NEXT_TURN"
		else:
			_pending["resume_after_loss"] = "RESOLVE_ACTION"
		_process_loss_queue()

	_commit_events()
	return _ok()


func block(blocker_id: String, role: int) -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.BLOCK:
		return _fail("Cannot block right now")

	var eligible: Array[String] = _get_eligible_responders()
	if not (blocker_id in eligible):
		return _fail("You cannot block this action")
	var passed_raw: Array = _pending.get("passed_ids", []) as Array
	if blocker_id in passed_raw:
		return _fail("Already responded")

	var action: int = int(_pending["action"])
	if not _CT.is_valid_blocker_role(action, role):
		return _fail("%s cannot block %s" % [_CT.get_role_name(role), _CT.get_action_name(action)])

	var blocker: Dictionary = _find_player(blocker_id)
	var blocker_stats: Dictionary = _stats[blocker_id]
	if not _player_has_role(blocker, role):
		blocker_stats["bluffs_attempted"] = int(blocker_stats["bluffs_attempted"]) + 1

	var block_log_idx: int = _action_log.size()
	_action_log.append({
		"turn": _turn_number,
		"type": "block",
		"actor_id": blocker_id,
		"action": action,
		"target_id": str(_pending.get("actor_id", "")),
		"claimed_role": role,
		"challenged": false,
		"challenge_failed": false,
		"bluff_caught": false,
		"resolved": false,
		"summary": "%s blocks %s with %s" % [str(blocker["name"]), _CT.get_action_name(action), _CT.get_role_name(role)],
	})

	_pending["block"] = {
		"blocker_id": blocker_id,
		"role": role,
	}
	_pending["block_log_idx"] = block_log_idx
	_pending["passed_ids"] = []
	_phase = _CT.Phase.BLOCK_CHALLENGE

	_emit_event({
		"tag": "block",
		"blocker_id": blocker_id,
		"role": role,
		"action": action,
		"declared": true,
		"anim": "block_shield",
		"sfx": "switch1",
	})
	_emit_event({
		"tag": "anim",
		"name": "block_shield",
		"actor_id": blocker_id,
		"target_id": str(_pending.get("actor_id", "")),
	})
	_emit_event({
		"tag": "toast",
		"actor_id": blocker_id,
		"text": "%s blocks with %s!" % [str(blocker["name"]), _CT.get_role_name(role)],
		"reason": "block_declared",
	})

	_state_version += 1
	_commit_events()
	return _ok()


func choose_lose_card(player_id: String, card_index: int) -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.LOSE_CARD:
		return _fail("Not choosing a card to lose right now")
	if _loss_queue.is_empty() or _loss_queue[0] != player_id:
		return _fail("Wait for the other player to choose")

	var player: Dictionary = _find_player(player_id)
	if player.is_empty():
		return _fail("Player not found")

	var cards: Array = player["cards"] as Array
	if card_index < 0 or card_index >= cards.size():
		return _fail("Invalid card selected")
	var card: Dictionary = cards[card_index] as Dictionary
	if bool(card.get("revealed", false)):
		return _fail("That card is already revealed")

	_loss_queue.pop_front()
	_reveal_card(player, card_index, false)
	_process_loss_queue()
	_commit_events()
	return _ok()


func choose_exchange(player_id: String, keep_indices: Array[int]) -> Dictionary:
	_step_events.clear()
	if _phase != _CT.Phase.EXCHANGE:
		return _fail("Not exchanging cards right now")

	var actor_id: String = str(_pending.get("actor_id", ""))
	if player_id != actor_id:
		return _fail("Only the active player can confirm Exchange")

	var actor: Dictionary = _find_player(actor_id)
	if actor.is_empty() or not _is_player_alive(actor):
		return _fail("Player is unavailable")

	var alive_slots: Array[int] = _alive_card_indices(actor)
	var keep_count: int = alive_slots.size()
	var pool: Array[int] = _build_exchange_pool(actor)

	if keep_indices.size() != keep_count:
		return _fail("Select %d %s to keep" % [keep_count, "card" if keep_count == 1 else "cards"])

	var seen: Dictionary = {}
	for idx: int in keep_indices:
		if idx < 0 or idx >= pool.size():
			return _fail("Selected card is unavailable")
		if seen.has(idx):
			return _fail("Select distinct cards")
		seen[idx] = true

	var cards: Array = actor["cards"] as Array
	for slot_pos: int in range(keep_count):
		var slot_idx: int = alive_slots[slot_pos]
		var chosen_role: int = pool[keep_indices[slot_pos]]
		var card: Dictionary = cards[slot_idx] as Dictionary
		card["role"] = chosen_role
		card["revealed"] = false

	var returned_count: int = 0
	for pool_idx: int in range(pool.size()):
		if not seen.has(pool_idx):
			_deck.append(pool[pool_idx])
			returned_count += 1
	_shuffle_deck()

	_mark_action_log_resolved(true)
	_emit_event({
		"tag": "exchange",
		"actor_id": actor_id,
		"kept_count": keep_count,
		"returned_count": returned_count,
		"anim": "exchange_fan",
		"sfx": "cardShuffle",
	})
	_emit_event({
		"tag": "toast",
		"actor_id": actor_id,
		"text": "%s completes Ambassador Exchange" % str(actor["name"]),
		"reason": "exchange_done",
	})

	_advance_turn()
	_commit_events()
	return _ok()


func forfeit_player(player_id: String) -> Dictionary:
	_step_events.clear()
	var player: Dictionary = _find_player(player_id)
	if player.is_empty():
		return _fail("Unknown player: %s" % player_id)

	player["connected"] = false
	if _phase == _CT.Phase.LOBBY or _phase == _CT.Phase.GAME_OVER:
		_state_version += 1
		_commit_events()
		return _ok()
	if not _is_player_alive(player):
		return _fail("Player is already eliminated")

	var cards: Array = player["cards"] as Array
	for idx: int in range(cards.size()):
		var card: Dictionary = cards[idx] as Dictionary
		if not bool(card.get("revealed", false)):
			_reveal_card(player, idx, false)

	_action_log.append({
		"turn": _turn_number,
		"type": "forfeit",
		"actor_id": player_id,
		"claimed_role": _CT.ROLE_HIDDEN,
		"resolved": true,
		"summary": "%s forfeited" % str(player["name"]),
	})
	_emit_event({
		"tag": "toast",
		"actor_id": player_id,
		"text": "%s disconnected and forfeited!" % str(player["name"]),
		"reason": "forfeit",
	})

	# Remove forfeited player from loss_queue
	var filtered_queue: Array[String] = []
	for qid: String in _loss_queue:
		if qid != player_id:
			filtered_queue.append(qid)
	_loss_queue = filtered_queue

	if _count_alive_players() <= 1:
		_finish_game()
		_commit_events()
		return _ok()

	if _phase == _CT.Phase.ACTION:
		if get_current_player_id() == player_id:
			_advance_turn()
		else:
			_state_version += 1
	elif _phase == _CT.Phase.ACTION_CHALLENGE:
		var actor_id: String = str(_pending.get("actor_id", ""))
		var target_id: String = str(_pending.get("target_id", ""))
		if player_id == actor_id:
			_advance_turn()
		elif player_id == target_id:
			var refund: int = int(_pending.get("cost_paid", 0))
			if refund > 0:
				var actor: Dictionary = _find_player(actor_id)
				if not actor.is_empty():
					actor["coins"] = int(actor["coins"]) + refund
			_advance_turn()
		else:
			_check_all_passed()
	elif _phase == _CT.Phase.BLOCK:
		var actor_id: String = str(_pending.get("actor_id", ""))
		var target_id: String = str(_pending.get("target_id", ""))
		if player_id == actor_id or player_id == target_id:
			_advance_turn()
		else:
			_check_all_passed()
	elif _phase == _CT.Phase.BLOCK_CHALLENGE:
		var actor_id: String = str(_pending.get("actor_id", ""))
		var block_info: Dictionary = _pending.get("block", {}) as Dictionary
		var blocker_id: String = str(block_info.get("blocker_id", ""))
		if player_id == actor_id:
			_advance_turn()
		elif player_id == blocker_id:
			_resolve_unblocked_action()
		else:
			_check_all_passed()
	elif _phase == _CT.Phase.LOSE_CARD:
		_process_loss_queue()
	elif _phase == _CT.Phase.EXCHANGE:
		var actor_id: String = str(_pending.get("actor_id", ""))
		if player_id == actor_id:
			var drawn: Array = _pending.get("drawn_cards", []) as Array
			for r: Variant in drawn:
				_deck.append(int(r))
			_pending["drawn_cards"] = []
			_shuffle_deck()
			_advance_turn()
		else:
			_state_version += 1

	_commit_events()
	return _ok()


func sanitize_for(viewer_id: String) -> Dictionary:
	var sanitized_players: Array[Dictionary] = []
	for p: Dictionary in _players:
		var pid: String = str(p["id"])
		var raw_cards: Array = p["cards"] as Array
		var out_cards: Array[Dictionary] = []
		var alive_cards: int = 0
		for c_var: Variant in raw_cards:
			var c: Dictionary = c_var as Dictionary
			var is_rev: bool = bool(c.get("revealed", false))
			if not is_rev:
				alive_cards += 1
			var out_role: int = int(c.get("role", _CT.ROLE_HIDDEN)) if (is_rev or pid == viewer_id) else _CT.ROLE_HIDDEN
			out_cards.append({
				"role": out_role,
				"revealed": is_rev,
			})
		sanitized_players.append({
			"id": pid,
			"name": str(p["name"]),
			"avatar_key": str(p.get("avatar_key", "bard")),
			"seat_index": int(p["seat_index"]),
			"is_bot": bool(p["is_bot"]),
			"bot_personality": int(p["bot_personality"]),
			"coins": int(p["coins"]),
			"connected": bool(p["connected"]),
			"alive": alive_cards > 0,
			"alive_card_count": alive_cards,
			"cards": out_cards,
		})

	var sanitized_pending: Dictionary = {}
	if not _pending.is_empty():
		var passed_copy: Array[String] = []
		for pid_var: Variant in (_pending.get("passed_ids", []) as Array):
			passed_copy.append(str(pid_var))

		var block_copy: Dictionary = {}
		var raw_block: Dictionary = _pending.get("block", {}) as Dictionary
		if not raw_block.is_empty():
			block_copy = {
				"blocker_id": str(raw_block.get("blocker_id", "")),
				"role": int(raw_block.get("role", _CT.ROLE_HIDDEN)),
			}

		var eligible: Array[String] = _get_eligible_responders()
		sanitized_pending = {
			"action": int(_pending.get("action", -1)),
			"actor_id": str(_pending.get("actor_id", "")),
			"target_id": str(_pending.get("target_id", "")),
			"claimed_role": int(_pending.get("claimed_role", _CT.ROLE_HIDDEN)),
			"cost_paid": int(_pending.get("cost_paid", 0)),
			"block": block_copy,
			"passed_ids": passed_copy,
			"eligible_responders": eligible,
		}

		if _phase == _CT.Phase.EXCHANGE and viewer_id == str(_pending.get("actor_id", "")):
			var actor: Dictionary = _find_player(viewer_id)
			var pool: Array[int] = _build_exchange_pool(actor)
			sanitized_pending["exchange_pool"] = pool
			sanitized_pending["exchange_keep_count"] = _alive_card_indices(actor).size()

	var placements: Array[String] = []
	if _phase == _CT.Phase.GAME_OVER and not _winner_id.is_empty():
		placements.append(_winner_id)
		for i: int in range(_eliminated_order.size() - 1, -1, -1):
			placements.append(_eliminated_order[i])

	var log_copy: Array[Dictionary] = []
	var log_start: int = maxi(0, _action_log.size() - MAX_SANITIZED_LOG)
	for log_idx: int in range(log_start, _action_log.size()):
		log_copy.append(_action_log[log_idx].duplicate(true))

	var events_copy: Array[Dictionary] = []
	for ev: Dictionary in _last_events:
		events_copy.append(ev.duplicate(true))

	var memory_copy: Dictionary = {}
	if _bluff_memory.has(viewer_id):
		memory_copy = (_bluff_memory[viewer_id] as Dictionary).duplicate(true)

	return {
		"phase": _phase,
		"turn_index": _turn_index,
		"current_player_id": get_current_player_id(),
		"turn_number": _turn_number,
		"state_version": _state_version,
		"winner_id": _winner_id,
		"deck_count": _deck.size(),
		"players": sanitized_players,
		"pending": sanitized_pending,
		"loss_queue": get_loss_queue(),
		"eliminated_order": get_eliminated_order(),
		"placements": placements,
		"stats": _stats.duplicate(true),
		"action_log": log_copy,
		"bot_memory": memory_copy,
		"events": events_copy,
	}


func _check_all_passed() -> void:
	var eligible: Array[String] = _get_eligible_responders()
	var passed_raw: Array = _pending.get("passed_ids", []) as Array
	for req_id: String in eligible:
		if not (req_id in passed_raw):
			_state_version += 1
			return

	# All eligible responders passed!
	if _phase == _CT.Phase.ACTION_CHALLENGE:
		var action: int = int(_pending["action"])
		if action == _CT.ActionType.TAX or action == _CT.ActionType.EXCHANGE:
			_resolve_unblocked_action()
		else:
			# STEAL or ASSASSINATE proceeds to BLOCK window
			_move_to_block_phase_or_finish()
	elif _phase == _CT.Phase.BLOCK:
		_resolve_unblocked_action()
	elif _phase == _CT.Phase.BLOCK_CHALLENGE:
		var block_info: Dictionary = _pending.get("block", {}) as Dictionary
		var blocker_id: String = str(block_info.get("blocker_id", ""))
		var block_role: int = int(block_info.get("role", _CT.ROLE_HIDDEN))
		var action: int = int(_pending["action"])
		if _stats.has(blocker_id):
			var blocker_stats: Dictionary = _stats[blocker_id]
			blocker_stats["blocks_succeeded"] = int(blocker_stats["blocks_succeeded"]) + 1
		var block_log_idx: int = int(_pending.get("block_log_idx", -1))
		if block_log_idx >= 0 and block_log_idx < _action_log.size():
			_action_log[block_log_idx]["resolved"] = true
			if not bool(_action_log[block_log_idx].get("challenged", false)):
				_record_bluff_memory(blocker_id, block_role, false)
		_emit_event({
			"tag": "block",
			"blocker_id": blocker_id,
			"role": block_role,
			"action": action,
			"succeeded": true,
			"anim": "block_shield",
			"sfx": "confirmation_001",
		})
		if action == _CT.ActionType.ASSASSINATE:
			_emit_event({
				"tag": "toast",
				"actor_id": str(_pending.get("actor_id", "")),
				"target_id": blocker_id,
				"text": "Coins lost: blocked by Contessa",
				"reason": "coins_lost_blocked",
			})
		else:
			_emit_event({
				"tag": "toast",
				"actor_id": blocker_id,
				"text": "%s blocked by %s" % [_CT.get_action_name(action), _CT.get_role_name(block_role)],
				"reason": "action_blocked",
			})
		_advance_turn()


func _move_to_block_phase_or_finish() -> void:
	var actor_id: String = str(_pending.get("actor_id", ""))
	var actor: Dictionary = _find_player(actor_id)
	if actor.is_empty() or not _is_player_alive(actor):
		_advance_turn()
		return
	var action: int = int(_pending["action"])
	var target_id: String = str(_pending.get("target_id", ""))
	if _CT.is_block_target_only(action):
		var target: Dictionary = _find_player(target_id)
		if target.is_empty() or not _is_player_alive(target):
			_advance_turn()
			return
	_pending["passed_ids"] = []
	_phase = _CT.Phase.BLOCK
	_state_version += 1


func _resolve_unblocked_action() -> void:
	var action: int = int(_pending.get("action", -1))
	var actor_id: String = str(_pending.get("actor_id", ""))
	var target_id: String = str(_pending.get("target_id", ""))
	var actor: Dictionary = _find_player(actor_id)
	if actor.is_empty() or not _is_player_alive(actor):
		_advance_turn()
		return

	var actor_stats: Dictionary = _stats[actor_id]
	_mark_action_log_resolved(true)

	match action:
		_CT.ActionType.FOREIGN_AID:
			actor["coins"] = int(actor["coins"]) + 2
			actor_stats["coins_gained"] = int(actor_stats["coins_gained"]) + 2
			_emit_event({
				"tag": "coins",
				"actor_id": actor_id,
				"target_id": "",
				"delta": 2,
				"reason": "foreign_aid",
				"anim": "coin_fly",
				"sfx": "chipLay2",
			})
			_emit_event({
				"tag": "toast",
				"actor_id": actor_id,
				"text": "%s collects Foreign Aid, +2 coins" % str(actor["name"]),
				"reason": "foreign_aid",
			})
			_advance_turn()
		_CT.ActionType.TAX:
			actor["coins"] = int(actor["coins"]) + 3
			actor_stats["coins_gained"] = int(actor_stats["coins_gained"]) + 3
			_emit_event({
				"tag": "coins",
				"actor_id": actor_id,
				"target_id": "",
				"delta": 3,
				"reason": "tax",
				"anim": "coin_fly",
				"sfx": "chipsStack1",
			})
			_emit_event({
				"tag": "toast",
				"actor_id": actor_id,
				"text": "%s collects Tax, +3 coins" % str(actor["name"]),
				"reason": "tax",
			})
			_advance_turn()
		_CT.ActionType.STEAL:
			var target: Dictionary = _find_player(target_id)
			if target.is_empty() or not _is_player_alive(target):
				_advance_turn()
				return
			var target_coins: int = int(target["coins"])
			var stolen: int = mini(_CT.STEAL_MAX_COINS, target_coins)
			if stolen > 0:
				target["coins"] = target_coins - stolen
				actor["coins"] = int(actor["coins"]) + stolen
				actor_stats["coins_gained"] = int(actor_stats["coins_gained"]) + stolen
			_emit_event({
				"tag": "coins",
				"actor_id": actor_id,
				"target_id": target_id,
				"delta": stolen,
				"reason": "steal",
				"anim": "coin_fly",
				"sfx": "chipLay2",
			})
			var coin_word: String = "coin" if stolen == 1 else "coins"
			_emit_event({
				"tag": "toast",
				"actor_id": actor_id,
				"target_id": target_id,
				"text": "%s steals %d %s from %s" % [str(actor["name"]), stolen, coin_word, str(target["name"])],
				"reason": "steal",
			})
			_advance_turn()
		_CT.ActionType.EXCHANGE:
			_begin_exchange()
		_CT.ActionType.ASSASSINATE:
			var target: Dictionary = _find_player(target_id)
			if target.is_empty() or not _is_player_alive(target):
				_advance_turn()
				return
			actor_stats["kills"] = int(actor_stats["kills"]) + 1
			_emit_event({
				"tag": "anim",
				"name": "assassinate_strike",
				"actor_id": actor_id,
				"target_id": target_id,
			})
			_emit_event({"tag": "sfx", "name": "cardShove1"})
			_loss_queue.append(target_id)
			_pending["assassinate_strike_live"] = true
			_pending["resume_after_loss"] = "NEXT_TURN"
			_process_loss_queue()
		_:
			_advance_turn()


func _begin_exchange() -> void:
	var actor_id: String = str(_pending.get("actor_id", ""))
	var draw_count: int = mini(_CT.EXCHANGE_DRAW_COUNT, _deck.size())
	var drawn: Array[int] = []
	for _i: int in range(draw_count):
		drawn.append(_draw_card())
	_pending["drawn_cards"] = drawn
	_phase = _CT.Phase.EXCHANGE
	_emit_event({
		"tag": "exchange",
		"actor_id": actor_id,
		"drawn_count": draw_count,
		"anim": "exchange_fan",
		"sfx": "cardSlide1",
	})
	_emit_event({
		"tag": "deal",
		"actor_id": actor_id,
		"count": draw_count,
		"reason": "exchange_draw",
		"anim": "exchange_fan",
	})
	_emit_event({"tag": "anim", "name": "exchange_fan", "actor_id": actor_id})
	_state_version += 1


func _prove_and_reshuffle(holder: Dictionary, role: int) -> void:
	var cards: Array = holder["cards"] as Array
	var match_idx: int = -1
	for i: int in range(cards.size()):
		var c: Dictionary = cards[i] as Dictionary
		if not bool(c.get("revealed", false)) and int(c.get("role", _CT.ROLE_HIDDEN)) == role:
			match_idx = i
			break

	if match_idx < 0:
		return

	var holder_id: String = str(holder["id"])
	_emit_event({
		"tag": "flip",
		"actor_id": holder_id,
		"card_index": match_idx,
		"role": role,
		"reason": "prove_and_reshuffle",
		"anim": "card_flip",
		"sfx": "cardSlide1",
	})
	_emit_event({"tag": "sfx", "name": "cardShuffle"})

	_deck.append(role)
	_shuffle_deck()
	var replacement: int = _draw_card()
	var card: Dictionary = cards[match_idx] as Dictionary
	card["role"] = replacement
	card["revealed"] = false

	_emit_event({
		"tag": "deal",
		"actor_id": holder_id,
		"count": 1,
		"reason": "prove_replacement",
		"anim": "deal_cards",
		"sfx": "cardPlace2",
	})


func _process_loss_queue() -> void:
	while not _loss_queue.is_empty():
		if _count_alive_players() <= 1:
			_finish_game()
			return

		var victim_id: String = _loss_queue[0]
		var victim: Dictionary = _find_player(victim_id)
		if victim.is_empty():
			_loss_queue.pop_front()
			continue

		var alive_indices: Array[int] = _alive_card_indices(victim)
		if alive_indices.is_empty():
			_loss_queue.pop_front()
			continue

		if alive_indices.size() == 1:
			# Auto-loss when player has exactly 1 hidden card remaining
			_loss_queue.pop_front()
			_reveal_card(victim, alive_indices[0], true)
			continue

		_phase = _CT.Phase.LOSE_CARD
		_state_version += 1
		return

	if _count_alive_players() <= 1:
		_finish_game()
		return

	var resume: String = str(_pending.get("resume_after_loss", "NEXT_TURN"))
	if resume == "TO_BLOCK":
		_pending["resume_after_loss"] = "NEXT_TURN"
		_move_to_block_phase_or_finish()
	elif resume == "RESOLVE_ACTION":
		_pending["resume_after_loss"] = "NEXT_TURN"
		_resolve_unblocked_action()
	else:
		_advance_turn()


func _reveal_card(player: Dictionary, card_index: int, auto_lost: bool) -> void:
	var cards: Array = player["cards"] as Array
	var card: Dictionary = cards[card_index] as Dictionary
	if bool(card.get("revealed", false)):
		return
	card["revealed"] = true
	var pid: String = str(player["id"])
	var role: int = int(card.get("role", _CT.ROLE_HIDDEN))

	_action_log.append({
		"turn": _turn_number,
		"type": "lose_card",
		"actor_id": pid,
		"role": role,
		"resolved": true,
		"summary": "%s lost %s" % [str(player["name"]), _CT.get_role_name(role)],
	})

	_emit_event({
		"tag": "flip",
		"actor_id": pid,
		"card_index": card_index,
		"role": role,
		"auto_loss": auto_lost,
		"reason": "lose_card",
		"anim": "lose_influence",
		"sfx": "cardSlide4",
	})
	_emit_event({
		"tag": "anim",
		"name": "lose_influence",
		"actor_id": pid,
		"player_id": pid,
		"action": int(_pending.get("action", -1)),
		"attacker_id": str(_pending.get("actor_id", "")),
		"card_index": card_index,
	})

	if _alive_card_indices(player).is_empty():
		if not (pid in _eliminated_order):
			_eliminated_order.append(pid)
		_emit_event({
			"tag": "anim",
			"name": "player_eliminated",
			"actor_id": pid,
		})
		_emit_event({"tag": "sfx", "name": "bong_001"})
		if bool(_pending.get("double_loss_candidate", false)) and bool(_pending.get("assassinate_strike_live", false)) and pid == str(_pending.get("target_id", "")):
			_emit_event({
				"tag": "toast",
				"actor_id": pid,
				"text": "%s eliminated by Assassinate double loss!" % str(player["name"]),
				"reason": "double_loss",
			})
		else:
			_emit_event({
				"tag": "toast",
				"actor_id": pid,
				"text": "%s is eliminated!" % str(player["name"]),
				"reason": "eliminated",
			})


func _advance_turn() -> void:
	if _count_alive_players() <= 1:
		_finish_game()
		return

	_pending.clear()
	_loss_queue.clear()
	_phase = _CT.Phase.ACTION

	var total: int = _players.size()
	for offset: int in range(1, total + 1):
		var candidate_idx: int = (_turn_index + offset) % total
		if _is_player_alive(_players[candidate_idx]):
			_turn_index = candidate_idx
			break

	_turn_number += 1
	_state_version += 1


func _finish_game() -> void:
	_pending.clear()
	_loss_queue.clear()
	_phase = _CT.Phase.GAME_OVER
	_winner_id = ""
	var winner_name: String = ""
	for p: Dictionary in _players:
		if _is_player_alive(p):
			_winner_id = str(p["id"])
			winner_name = str(p["name"])
			break

	_emit_event({
		"tag": "anim",
		"name": "victory_confetti",
		"actor_id": _winner_id,
	})
	_emit_event({"tag": "sfx", "name": "confirmation_001"})
	if not winner_name.is_empty():
		_emit_event({
			"tag": "toast",
			"actor_id": _winner_id,
			"text": "%s wins the table!" % winner_name,
			"reason": "game_over",
		})
	_state_version += 1


func _get_eligible_responders() -> Array[String]:
	var result: Array[String] = []
	if _pending.is_empty():
		return result

	if _phase == _CT.Phase.ACTION_CHALLENGE:
		var actor_id: String = str(_pending.get("actor_id", ""))
		for p: Dictionary in _players:
			var pid: String = str(p["id"])
			if pid != actor_id and _is_player_alive(p):
				result.append(pid)
	elif _phase == _CT.Phase.BLOCK:
		var action: int = int(_pending.get("action", -1))
		var actor_id: String = str(_pending.get("actor_id", ""))
		var target_id: String = str(_pending.get("target_id", ""))
		if _CT.is_block_target_only(action):
			var target: Dictionary = _find_player(target_id)
			if not target.is_empty() and _is_player_alive(target):
				result.append(target_id)
		elif action == _CT.ActionType.FOREIGN_AID:
			for p: Dictionary in _players:
				var pid: String = str(p["id"])
				if pid != actor_id and _is_player_alive(p):
					result.append(pid)
	elif _phase == _CT.Phase.BLOCK_CHALLENGE:
		var block_info: Dictionary = _pending.get("block", {}) as Dictionary
		var blocker_id: String = str(block_info.get("blocker_id", ""))
		for p: Dictionary in _players:
			var pid: String = str(p["id"])
			if pid != blocker_id and _is_player_alive(p):
				result.append(pid)

	return result


func _build_exchange_pool(actor: Dictionary) -> Array[int]:
	var pool: Array[int] = []
	if actor.is_empty():
		return pool
	var cards: Array = actor["cards"] as Array
	for idx: int in _alive_card_indices(actor):
		var c: Dictionary = cards[idx] as Dictionary
		pool.append(int(c.get("role", _CT.ROLE_HIDDEN)))
	var drawn: Array = _pending.get("drawn_cards", []) as Array
	for d_var: Variant in drawn:
		pool.append(int(d_var))
	return pool


func _mark_action_log_resolved(val: bool) -> void:
	var log_idx: int = int(_pending.get("action_log_idx", -1))
	if log_idx >= 0 and log_idx < _action_log.size():
		var entry: Dictionary = _action_log[log_idx]
		entry["resolved"] = val
		if val and not bool(entry.get("challenged", false)):
			var actor_id: String = str(entry.get("actor_id", ""))
			var claimed_role: int = int(entry.get("claimed_role", _CT.ROLE_HIDDEN))
			if claimed_role >= 0 and not actor_id.is_empty():
				_record_bluff_memory(actor_id, claimed_role, false)


func _record_bluff_memory(pid: String, role: int, caught: bool) -> void:
	if pid.is_empty() or role < 0:
		return
	if not _bluff_memory.has(pid):
		_bluff_memory[pid] = {"established": {}, "burnt": {}}
	var mem: Dictionary = _bluff_memory[pid] as Dictionary
	var burnt: Dictionary = mem["burnt"] as Dictionary
	var established: Dictionary = mem["established"] as Dictionary
	if caught:
		burnt[role] = true
		established.erase(role)
	elif not burnt.has(role):
		established[role] = true


func _find_player(player_id: String) -> Dictionary:
	for p: Dictionary in _players:
		if str(p["id"]) == player_id:
			return p
	return {}


func _player_name(player_id: String) -> String:
	var p: Dictionary = _find_player(player_id)
	return str(p.get("name", player_id)) if not p.is_empty() else player_id


func _alive_card_indices(player: Dictionary) -> Array[int]:
	var indices: Array[int] = []
	var cards: Array = player.get("cards", []) as Array
	for i: int in range(cards.size()):
		var c: Dictionary = cards[i] as Dictionary
		if not bool(c.get("revealed", false)):
			indices.append(i)
	return indices


func _is_player_alive(player: Dictionary) -> bool:
	return not _alive_card_indices(player).is_empty()


func _count_alive_players() -> int:
	var count: int = 0
	for p: Dictionary in _players:
		if _is_player_alive(p):
			count += 1
	return count


func _player_has_role(player: Dictionary, role: int) -> bool:
	var cards: Array = player.get("cards", []) as Array
	for c_var: Variant in cards:
		var c: Dictionary = c_var as Dictionary
		if not bool(c.get("revealed", false)) and int(c.get("role", _CT.ROLE_HIDDEN)) == role:
			return true
	return false


func _shuffle_deck() -> void:
	var n: int = _deck.size()
	for i: int in range(n - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = _deck[i]
		_deck[i] = _deck[j]
		_deck[j] = tmp


func _draw_card() -> int:
	if _deck.is_empty():
		return _CT.ROLE_HIDDEN
	return int(_deck.pop_back())


func _emit_event(ev: Dictionary) -> void:
	_step_events.append(ev)


func _commit_events() -> void:
	_last_events.clear()
	for ev: Dictionary in _step_events:
		_last_events.append(ev.duplicate(true))


func _ok() -> Dictionary:
	return {
		"ok": true,
		"error": "",
		"phase": _phase,
		"state_version": _state_version,
		"events": _last_events.duplicate(true),
	}


func _fail(reason: String) -> Dictionary:
	return {
		"ok": false,
		"error": reason,
		"phase": _phase,
		"state_version": _state_version,
		"events": [],
	}
