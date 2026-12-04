class_name CoupBot
extends RefCounted

const _CT := preload("res://scripts/core/coup_types.gd")

const BLUFF_ESTABLISHED_WEIGHT: float = 3.5

const _PERSONALITY_PARAMS: Dictionary = {
	_CT.BotPersonality.ANALYTICAL: {
		"bluff_action_rate": 0.14,
		"bluff_block_rate": 0.08,
		"contessa_desperation_rate": 0.82,
		"challenge_base": 0.06,
		"challenge_one_seen": 0.16,
		"challenge_two_seen": 0.48,
		"coup_at_seven_prob": 0.85,
		"foreign_aid_weight": 1.1,
		"honest_block_rate": 0.92,
	},
	_CT.BotPersonality.AGGRESSIVE: {
		"bluff_action_rate": 0.22,
		"bluff_block_rate": 0.14,
		"contessa_desperation_rate": 0.88,
		"challenge_base": 0.11,
		"challenge_one_seen": 0.22,
		"challenge_two_seen": 0.56,
		"coup_at_seven_prob": 0.95,
		"foreign_aid_weight": 0.85,
		"honest_block_rate": 0.96,
	},
	_CT.BotPersonality.DECEPTIVE: {
		"bluff_action_rate": 0.38,
		"bluff_block_rate": 0.28,
		"contessa_desperation_rate": 0.92,
		"challenge_base": 0.04,
		"challenge_one_seen": 0.12,
		"challenge_two_seen": 0.36,
		"coup_at_seven_prob": 0.72,
		"foreign_aid_weight": 0.9,
		"honest_block_rate": 0.88,
	},
	_CT.BotPersonality.CAUTIOUS: {
		"bluff_action_rate": 0.05,
		"bluff_block_rate": 0.03,
		"contessa_desperation_rate": 0.68,
		"challenge_base": 0.02,
		"challenge_one_seen": 0.08,
		"challenge_two_seen": 0.28,
		"coup_at_seven_prob": 0.78,
		"foreign_aid_weight": 1.35,
		"honest_block_rate": 0.90,
	},
}


static func decide_action(state: Dictionary, bot_id: String, personality: int, rng: RandomNumberGenerator) -> Dictionary:
	var rand: RandomNumberGenerator = _ensure_rng(rng)
	var bot: Dictionary = _find_player(state, bot_id)
	if bot.is_empty():
		return {"action": _CT.ActionType.INCOME, "target_id": ""}

	var coins: int = int(bot.get("coins", 0))
	var opponents: Array[Dictionary] = _get_alive_opponents(state, bot_id)
	if opponents.is_empty():
		return {"action": _CT.ActionType.INCOME, "target_id": ""}

	var best_target: String = _pick_target(opponents, personality, false, rand)

	# Mandatory Coup rule at 10+ coins
	if coins >= _CT.MANDATORY_COUP_COINS:
		return {"action": _CT.ActionType.COUP, "target_id": best_target}

	var params: Dictionary = _get_params(personality)
	var steal_opponents: Array[Dictionary] = []
	for opp: Dictionary in opponents:
		if int(opp.get("coins", 0)) >= 1:
			steal_opponents.append(opp)

	var alive_count: int = opponents.size() + 1
	var is_1v1: bool = (alive_count == 2)
	var max_opp_coins: int = 0
	for opp: Dictionary in opponents:
		max_opp_coins = maxi(max_opp_coins, int(opp.get("coins", 0)))

	# Strong Coup priority at 7-9 coins
	if coins >= _CT.COUP_COST:
		var coup_prob: float = float(params["coup_at_seven_prob"])
		if max_opp_coins >= 7 or is_1v1:
			coup_prob = minf(0.98, coup_prob + 0.12)
		if rand.randf() < coup_prob:
			return {"action": _CT.ActionType.COUP, "target_id": best_target}

	var memory: Dictionary = _scan_bluff_memory(state, bot_id)
	var burnt: Dictionary = memory["burnt"] as Dictionary
	var established: Dictionary = memory["established"] as Dictionary
	var board_roles: Dictionary = _inspect_board_roles(state, bot_id)
	var visible_counts: Dictionary = board_roles["visible"] as Dictionary
	var revealed_table: Dictionary = board_roles["revealed"] as Dictionary

	var has_duke: bool = _bot_has_role(bot, _CT.Role.DUKE)
	var has_assassin: bool = _bot_has_role(bot, _CT.Role.ASSASSIN)
	var has_captain: bool = _bot_has_role(bot, _CT.Role.CAPTAIN)
	var has_ambassador: bool = _bot_has_role(bot, _CT.Role.AMBASSADOR)

	var candidates: Array[Dictionary] = []

	# Safe / general income choices
	var income_weight: float = 0.85 if personality == _CT.BotPersonality.CAUTIOUS else 0.45
	if coins == 2 and has_assassin:
		income_weight += 0.65
	candidates.append({"action": _CT.ActionType.INCOME, "target_id": "", "weight": income_weight})

	var duke_revealed_count: int = int(revealed_table.get(_CT.Role.DUKE, 0))
	var aid_weight: float = float(params["foreign_aid_weight"])
	if duke_revealed_count >= 2:
		aid_weight *= 1.8
	elif not is_1v1 and max_opp_coins >= coins + 2:
		aid_weight *= 1.25
	candidates.append({"action": _CT.ActionType.FOREIGN_AID, "target_id": "", "weight": aid_weight})

	# Honest character actions
	if has_duke:
		candidates.append({"action": _CT.ActionType.TAX, "target_id": "", "weight": 3.4})

	if has_assassin and coins >= _CT.ASSASSINATE_COST:
		var assn_w: float = 3.2 if personality != _CT.BotPersonality.CAUTIOUS else 2.2
		if personality == _CT.BotPersonality.AGGRESSIVE:
			assn_w += 1.4
		candidates.append({"action": _CT.ActionType.ASSASSINATE, "target_id": best_target, "weight": assn_w})

	if has_captain and not steal_opponents.is_empty():
		var steal_target: String = _pick_target(steal_opponents, personality, true, rand)
		var steal_w: float = 3.6 if is_1v1 else 2.5
		candidates.append({"action": _CT.ActionType.STEAL, "target_id": steal_target, "weight": steal_w})

	if has_ambassador:
		var exch_w: float = 1.4 if personality == _CT.BotPersonality.CAUTIOUS else 0.85
		if _bot_has_weak_hand(bot, is_1v1):
			exch_w += 1.2
		candidates.append({"action": _CT.ActionType.EXCHANGE, "target_id": "", "weight": exch_w})

	# Calculated bluff actions (respecting burnt = 0 and established = 3.5x)
	var bluff_rate: float = float(params["bluff_action_rate"])
	if rand.randf() < bluff_rate:
		var bluff_candidates: Array[Dictionary] = []

		if not has_duke and _can_bluff_role(_CT.Role.DUKE, burnt, visible_counts):
			var w: float = 1.5 * _bluff_multiplier(_CT.Role.DUKE, established)
			bluff_candidates.append({"action": _CT.ActionType.TAX, "target_id": "", "weight": w})

		if not has_captain and not steal_opponents.is_empty() and _can_bluff_role(_CT.Role.CAPTAIN, burnt, visible_counts):
			var steal_target_b: String = _pick_target(steal_opponents, personality, true, rand)
			var w: float = (1.35 if is_1v1 else 0.95) * _bluff_multiplier(_CT.Role.CAPTAIN, established)
			bluff_candidates.append({"action": _CT.ActionType.STEAL, "target_id": steal_target_b, "weight": w})

		if not has_assassin and coins >= _CT.ASSASSINATE_COST and _can_bluff_role(_CT.Role.ASSASSIN, burnt, visible_counts):
			var w: float = (1.3 if personality == _CT.BotPersonality.AGGRESSIVE else 0.85) * _bluff_multiplier(_CT.Role.ASSASSIN, established)
			bluff_candidates.append({"action": _CT.ActionType.ASSASSINATE, "target_id": best_target, "weight": w})

		if not has_ambassador and _can_bluff_role(_CT.Role.AMBASSADOR, burnt, visible_counts):
			var w: float = 0.65 * _bluff_multiplier(_CT.Role.AMBASSADOR, established)
			bluff_candidates.append({"action": _CT.ActionType.EXCHANGE, "target_id": "", "weight": w})

		if not bluff_candidates.is_empty():
			var chosen_bluff: Dictionary = _weighted_pick(bluff_candidates, rand)
			return {"action": int(chosen_bluff["action"]), "target_id": str(chosen_bluff["target_id"])}

	var picked: Dictionary = _weighted_pick(candidates, rand)
	return {"action": int(picked["action"]), "target_id": str(picked["target_id"])}


static func decide_reaction(state: Dictionary, bot_id: String, personality: int, rng: RandomNumberGenerator) -> Dictionary:
	var rand: RandomNumberGenerator = _ensure_rng(rng)
	var phase: int = int(state.get("phase", _CT.Phase.ACTION))
	var pending: Dictionary = state.get("pending", {}) as Dictionary
	if pending.is_empty():
		return {"type": "pass"}

	var eligible_raw: Array = pending.get("eligible_responders", []) as Array
	if not (bot_id in eligible_raw):
		return {"type": "pass"}

	var passed_raw: Array = pending.get("passed_ids", []) as Array
	if bot_id in passed_raw:
		return {"type": "pass"}

	var bot: Dictionary = _find_player(state, bot_id)
	if bot.is_empty():
		return {"type": "pass"}

	var params: Dictionary = _get_params(personality)
	var visible_counts: Dictionary = _count_visible_roles(state, bot_id)

	if phase == _CT.Phase.ACTION_CHALLENGE or phase == _CT.Phase.BLOCK_CHALLENGE:
		var claimed_role: int = int(pending.get("claimed_role", _CT.ROLE_HIDDEN))
		if phase == _CT.Phase.BLOCK_CHALLENGE:
			var block_info: Dictionary = pending.get("block", {}) as Dictionary
			claimed_role = int(block_info.get("role", _CT.ROLE_HIDDEN))

		if claimed_role < 0:
			return {"type": "pass"}

		var seen: int = int(visible_counts.get(claimed_role, 0))
		# Deterministic card-counting rule: if all 3 copies are visible (hand + table), 100% challenge!
		if seen >= _CT.MAX_DECK_COPIES:
			return {"type": "challenge"}

		var prob: float = float(params["challenge_base"])
		if seen == 2:
			prob = float(params["challenge_two_seen"])
		elif seen == 1:
			prob = float(params["challenge_one_seen"])

		var action: int = int(pending.get("action", -1))
		var target_id: String = str(pending.get("target_id", ""))
		var bot_cards_left: int = int(bot.get("alive_card_count", 0))
		# Facing Assassinate at 1 life without Contessa increases willingness to challenge
		if phase == _CT.Phase.ACTION_CHALLENGE and action == _CT.ActionType.ASSASSINATE and target_id == bot_id:
			if bot_cards_left == 1 and not _bot_has_role(bot, _CT.Role.CONTESSA):
				prob = maxf(prob, 0.35 if seen == 0 else 0.65)

		if rand.randf() < prob:
			return {"type": "challenge"}
		return {"type": "pass"}

	if phase == _CT.Phase.BLOCK:
		var action: int = int(pending.get("action", -1))
		var valid_blockers: Array[int] = _CT.get_valid_blockers(action)
		if valid_blockers.is_empty():
			return {"type": "pass"}

		# 1. Check honest block first
		var held_blockers: Array[int] = []
		for role: int in valid_blockers:
			if _bot_has_role(bot, role):
				held_blockers.append(role)

		if not held_blockers.is_empty():
			if action == _CT.ActionType.ASSASSINATE:
				return {"type": "block", "role": _CT.Role.CONTESSA}
			if rand.randf() < float(params["honest_block_rate"]):
				var pick_idx: int = rand.randi_range(0, held_blockers.size() - 1)
				return {"type": "block", "role": held_blockers[pick_idx]}
			return {"type": "pass"}

		# 2. Consider bluff block
		var memory: Dictionary = _scan_bluff_memory(state, bot_id)
		var burnt: Dictionary = memory["burnt"] as Dictionary
		var established: Dictionary = memory["established"] as Dictionary
		var bot_cards_left: int = int(bot.get("alive_card_count", 0))

		if action == _CT.ActionType.ASSASSINATE:
			if bot_cards_left == 1:
				# Passing at 1 life is guaranteed elimination; bluff Contessa unless proven impossible
				if int(visible_counts.get(_CT.Role.CONTESSA, 0)) < _CT.MAX_DECK_COPIES:
					if rand.randf() < float(params["contessa_desperation_rate"]):
						return {"type": "block", "role": _CT.Role.CONTESSA}
				return {"type": "pass"}

			if _can_bluff_role(_CT.Role.CONTESSA, burnt, visible_counts):
				var bluff_prob: float = float(params["bluff_block_rate"]) * _bluff_multiplier(_CT.Role.CONTESSA, established)
				if rand.randf() < minf(0.65, bluff_prob):
					return {"type": "block", "role": _CT.Role.CONTESSA}
			return {"type": "pass"}

		var bluff_candidates: Array[int] = []
		for role: int in valid_blockers:
			if _can_bluff_role(role, burnt, visible_counts):
				bluff_candidates.append(role)

		if not bluff_candidates.is_empty():
			var chosen_role: int = bluff_candidates[rand.randi_range(0, bluff_candidates.size() - 1)]
			var prob: float = float(params["bluff_block_rate"]) * _bluff_multiplier(chosen_role, established)
			if rand.randf() < minf(0.60, prob):
				return {"type": "block", "role": chosen_role}

	return {"type": "pass"}


static func decide_lose_card(state: Dictionary, bot_id: String, personality: int, _rng: RandomNumberGenerator) -> int:
	var bot: Dictionary = _find_player(state, bot_id)
	if bot.is_empty():
		return 0
	var cards: Array = bot.get("cards", []) as Array
	var opp_info: Dictionary = _opponent_summary(state, bot_id)
	var is_1v1: bool = int(opp_info["alive_count"]) <= 1
	var max_opp_coins: int = int(opp_info["max_coins"])

	var best_drop_idx: int = -1
	var lowest_value: float = 999999.0
	for i: int in range(cards.size()):
		var c: Dictionary = cards[i] as Dictionary
		if bool(c.get("revealed", false)):
			continue
		var role: int = int(c.get("role", _CT.ROLE_HIDDEN))
		var val: float = _score_role_utility(role, is_1v1, max_opp_coins, personality)
		if val < lowest_value:
			lowest_value = val
			best_drop_idx = i

	return maxi(0, best_drop_idx)


static func decide_exchange(state: Dictionary, bot_id: String, personality: int, _rng: RandomNumberGenerator) -> Array[int]:
	var pending: Dictionary = state.get("pending", {}) as Dictionary
	var raw_pool: Array = pending.get("exchange_pool", []) as Array
	var keep_count: int = int(pending.get("exchange_keep_count", 1))
	if raw_pool.is_empty():
		return []

	var opp_info: Dictionary = _opponent_summary(state, bot_id)
	var is_1v1: bool = int(opp_info["alive_count"]) <= 1
	var max_opp_coins: int = int(opp_info["max_coins"])

	var scored: Array[Dictionary] = []
	for idx: int in range(raw_pool.size()):
		var role: int = int(raw_pool[idx])
		var score: float = _score_role_utility(role, is_1v1, max_opp_coins, personality)
		scored.append({"idx": idx, "role": role, "score": score})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)

	var chosen: Array[int] = []
	var seen_roles: Dictionary = {}
	# Prefer diverse strong roles first
	for item: Dictionary in scored:
		if chosen.size() >= keep_count:
			break
		var r: int = int(item["role"])
		if not seen_roles.has(r):
			seen_roles[r] = true
			chosen.append(int(item["idx"]))

	# Fill remaining slots if duplicate roles are needed
	for item: Dictionary in scored:
		if chosen.size() >= keep_count:
			break
		var idx: int = int(item["idx"])
		if not (idx in chosen):
			chosen.append(idx)

	return chosen


static func _score_role_utility(role: int, is_1v1: bool, max_opp_coins: int, personality: int) -> float:
	match role:
		_CT.Role.DUKE:
			return 9.2 if not is_1v1 else 7.8
		_CT.Role.CAPTAIN:
			return 9.8 if is_1v1 else 8.4
		_CT.Role.ASSASSIN:
			var base: float = 7.4
			if personality == _CT.BotPersonality.AGGRESSIVE:
				base += 1.6
			return base
		_CT.Role.CONTESSA:
			if max_opp_coins >= _CT.ASSASSINATE_COST:
				return 7.1 if is_1v1 else 7.6
			return 3.8 if is_1v1 else 5.2
		_CT.Role.AMBASSADOR:
			return 6.3 if personality == _CT.BotPersonality.CAUTIOUS else 5.7
		_:
			return 0.0


static func _pick_target(opponents: Array[Dictionary], personality: int, for_steal: bool, rand: RandomNumberGenerator) -> String:
	var best_id: String = str(opponents[0]["id"])
	var best_score: float = -9999.0
	for opp: Dictionary in opponents:
		var coins: int = int(opp.get("coins", 0))
		var cards_left: int = int(opp.get("alive_card_count", 1))
		var score: float = float(coins) * 2.0
		if for_steal:
			score += float(mini(2, coins)) * 4.0
		else:
			if cards_left == 1:
				score += 3.5 if personality == _CT.BotPersonality.AGGRESSIVE else 2.2
			else:
				score += 1.0
		score += rand.randf_range(0.0, 0.35)
		if score > best_score:
			best_score = score
			best_id = str(opp["id"])
	return best_id


static func _inspect_board_roles(state: Dictionary, bot_id: String) -> Dictionary:
	var visible: Dictionary = {}
	var revealed_counts: Dictionary = {}
	for r: int in _CT.get_all_roles():
		visible[r] = 0
		revealed_counts[r] = 0
	var players: Array = state.get("players", []) as Array
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		var pid: String = str(p.get("id", ""))
		var is_viewer: bool = (pid == bot_id)
		var cards: Array = p.get("cards", []) as Array
		for c_var: Variant in cards:
			var c: Dictionary = c_var as Dictionary
			var role: int = int(c.get("role", _CT.ROLE_HIDDEN))
			if role < 0:
				continue
			var revealed: bool = bool(c.get("revealed", false))
			if revealed:
				revealed_counts[role] = int(revealed_counts.get(role, 0)) + 1
			if revealed or is_viewer:
				visible[role] = int(visible.get(role, 0)) + 1
	return {
		"visible": visible,
		"revealed": revealed_counts,
	}


static func _count_visible_roles(state: Dictionary, bot_id: String) -> Dictionary:
	return _inspect_board_roles(state, bot_id)["visible"] as Dictionary


static func _count_revealed_on_table(state: Dictionary) -> Dictionary:
	return _inspect_board_roles(state, "")["revealed"] as Dictionary


static func _scan_bluff_memory(state: Dictionary, bot_id: String) -> Dictionary:
	var cached_var: Variant = state.get("bot_memory", null)
	if cached_var is Dictionary:
		var cached: Dictionary = cached_var as Dictionary
		if cached.has("established") and cached.has("burnt"):
			return cached
	var established: Dictionary = {}
	var burnt: Dictionary = {}
	var log_arr: Array = state.get("action_log", []) as Array
	for entry_var: Variant in log_arr:
		var entry: Dictionary = entry_var as Dictionary
		if str(entry.get("actor_id", "")) != bot_id:
			continue
		var role: int = int(entry.get("claimed_role", _CT.ROLE_HIDDEN))
		if role < 0:
			continue
		if bool(entry.get("bluff_caught", false)):
			burnt[role] = true
			established.erase(role)
		elif bool(entry.get("resolved", false)) and not bool(entry.get("challenged", false)):
			if not burnt.has(role):
				established[role] = true
	return {
		"established": established,
		"burnt": burnt,
	}


static func _can_bluff_role(role: int, burnt: Dictionary, visible_counts: Dictionary) -> bool:
	if burnt.has(role):
		return false
	if int(visible_counts.get(role, 0)) >= _CT.MAX_DECK_COPIES:
		return false
	return true


static func _bluff_multiplier(role: int, established: Dictionary) -> float:
	return BLUFF_ESTABLISHED_WEIGHT if established.has(role) else 1.0


static func _weighted_pick(items: Array[Dictionary], rand: RandomNumberGenerator) -> Dictionary:
	var total: float = 0.0
	for item: Dictionary in items:
		total += maxf(0.0, float(item.get("weight", 0.0)))
	if total <= 0.0:
		return items[0]
	var roll: float = rand.randf() * total
	var acc: float = 0.0
	for item: Dictionary in items:
		acc += maxf(0.0, float(item.get("weight", 0.0)))
		if roll <= acc:
			return item
	return items[items.size() - 1]


static func _find_player(state: Dictionary, player_id: String) -> Dictionary:
	var players: Array = state.get("players", []) as Array
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) == player_id:
			return p
	return {}


static func _get_alive_opponents(state: Dictionary, bot_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var players: Array = state.get("players", []) as Array
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) != bot_id and bool(p.get("alive", false)):
			result.append(p)
	return result


static func _opponent_summary(state: Dictionary, bot_id: String) -> Dictionary:
	var alive_count: int = 0
	var max_c: int = 0
	var players: Array = state.get("players", []) as Array
	for p_var: Variant in players:
		var p: Dictionary = p_var as Dictionary
		if str(p.get("id", "")) != bot_id and bool(p.get("alive", false)):
			alive_count += 1
			max_c = maxi(max_c, int(p.get("coins", 0)))
	return {"alive_count": alive_count, "max_coins": max_c}


static func _get_max_opponent_coins(state: Dictionary, bot_id: String) -> int:
	return int(_opponent_summary(state, bot_id)["max_coins"])


static func _bot_has_role(bot: Dictionary, role: int) -> bool:
	var cards: Array = bot.get("cards", []) as Array
	for c_var: Variant in cards:
		var c: Dictionary = c_var as Dictionary
		if not bool(c.get("revealed", false)) and int(c.get("role", _CT.ROLE_HIDDEN)) == role:
			return true
	return false


static func _bot_has_weak_hand(bot: Dictionary, is_1v1: bool) -> bool:
	var roles: Array[int] = []
	var cards: Array = bot.get("cards", []) as Array
	for c_var: Variant in cards:
		var c: Dictionary = c_var as Dictionary
		if not bool(c.get("revealed", false)):
			roles.append(int(c.get("role", _CT.ROLE_HIDDEN)))
	if roles.size() == 2 and roles[0] == roles[1] and roles[0] == _CT.Role.CONTESSA:
		return true
	if is_1v1 and roles.size() == 1 and roles[0] == _CT.Role.CONTESSA:
		return true
	return false


static func _get_params(personality: int) -> Dictionary:
	if _PERSONALITY_PARAMS.has(personality):
		return _PERSONALITY_PARAMS[personality] as Dictionary
	return _PERSONALITY_PARAMS[_CT.BotPersonality.ANALYTICAL] as Dictionary


static func _ensure_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var fallback: RandomNumberGenerator = RandomNumberGenerator.new()
	fallback.randomize()
	return fallback
