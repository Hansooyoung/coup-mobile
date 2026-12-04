class_name CoupTypes
extends RefCounted

enum Role {
	DUKE = 0,
	ASSASSIN = 1,
	CAPTAIN = 2,
	AMBASSADOR = 3,
	CONTESSA = 4,
}

enum ActionType {
	INCOME = 0,
	FOREIGN_AID = 1,
	COUP = 2,
	TAX = 3,
	ASSASSINATE = 4,
	STEAL = 5,
	EXCHANGE = 6,
}

enum Phase {
	LOBBY = 0,
	ACTION = 1,
	ACTION_CHALLENGE = 2,
	BLOCK = 3,
	BLOCK_CHALLENGE = 4,
	LOSE_CARD = 5,
	EXCHANGE = 6,
	GAME_OVER = 7,
}

enum BotPersonality {
	ANALYTICAL = 0,
	AGGRESSIVE = 1,
	DECEPTIVE = 2,
	CAUTIOUS = 3,
}

const ROLE_HIDDEN: int = -1
const MAX_DECK_COPIES: int = 3
const TOTAL_DECK_SIZE: int = 15
const MIN_PLAYERS: int = 2
const MAX_PLAYERS: int = 6
const MANDATORY_COUP_COINS: int = 10
const COUP_COST: int = 7
const ASSASSINATE_COST: int = 3
const STEAL_MAX_COINS: int = 2
const EXCHANGE_DRAW_COUNT: int = 2

const ROLE_NAMES: Dictionary = {
	Role.DUKE: "Duke",
	Role.ASSASSIN: "Assassin",
	Role.CAPTAIN: "Captain",
	Role.AMBASSADOR: "Ambassador",
	Role.CONTESSA: "Contessa",
}

const ROLE_TAGS: Dictionary = {
	Role.DUKE: "+3 Coins",
	Role.ASSASSIN: "-3 Coins",
	Role.CAPTAIN: "Steal 2",
	Role.AMBASSADOR: "Swap 2",
	Role.CONTESSA: "Guard",
}

const ROLE_ACTION_TEXT: Dictionary = {
	Role.DUKE: "Take 3 coins",
	Role.ASSASSIN: "Pay 3 coins to burn an enemy card",
	Role.CAPTAIN: "Steal 2 coins from an enemy",
	Role.AMBASSADOR: "Draw 2 cards and swap",
	Role.CONTESSA: "No action on your turn",
}

const ROLE_COUNTER_TEXT: Dictionary = {
	Role.DUKE: "Blocks Foreign Aid",
	Role.ASSASSIN: "Blocked by Contessa",
	Role.CAPTAIN: "Blocks Steal",
	Role.AMBASSADOR: "Blocks Steal",
	Role.CONTESSA: "Blocks Assassination",
}

const ACTION_NAMES: Dictionary = {
	ActionType.INCOME: "Income",
	ActionType.FOREIGN_AID: "Foreign Aid",
	ActionType.COUP: "Coup",
	ActionType.TAX: "Tax",
	ActionType.ASSASSINATE: "Assassinate",
	ActionType.STEAL: "Steal",
	ActionType.EXCHANGE: "Exchange",
}

const ACTION_COSTS: Dictionary = {
	ActionType.INCOME: 0,
	ActionType.FOREIGN_AID: 0,
	ActionType.COUP: 7,
	ActionType.TAX: 0,
	ActionType.ASSASSINATE: 3,
	ActionType.STEAL: 0,
	ActionType.EXCHANGE: 0,
}

const ACTION_REQUIRES_TARGET: Dictionary = {
	ActionType.INCOME: false,
	ActionType.FOREIGN_AID: false,
	ActionType.COUP: true,
	ActionType.TAX: false,
	ActionType.ASSASSINATE: true,
	ActionType.STEAL: true,
	ActionType.EXCHANGE: false,
}

const REQUIRED_CLAIM_FOR_ACTION: Dictionary = {
	ActionType.TAX: Role.DUKE,
	ActionType.ASSASSINATE: Role.ASSASSIN,
	ActionType.STEAL: Role.CAPTAIN,
	ActionType.EXCHANGE: Role.AMBASSADOR,
}

const VALID_BLOCKERS_FOR_ACTION: Dictionary = {
	ActionType.FOREIGN_AID: [Role.DUKE],
	ActionType.ASSASSINATE: [Role.CONTESSA],
	ActionType.STEAL: [Role.CAPTAIN, Role.AMBASSADOR],
}

const PERSONALITY_NAMES: Dictionary = {
	BotPersonality.ANALYTICAL: "Analytical",
	BotPersonality.AGGRESSIVE: "Aggressive",
	BotPersonality.DECEPTIVE: "Deceptive",
	BotPersonality.CAUTIOUS: "Cautious",
}

const DIFFICULTY_LABELS: Dictionary = {
	BotPersonality.CAUTIOUS: "Easy AI",
	BotPersonality.ANALYTICAL: "Normal AI",
	BotPersonality.AGGRESSIVE: "Hard AI",
	BotPersonality.DECEPTIVE: "Tricky AI",
}

const PHASE_NAMES: Dictionary = {
	Phase.LOBBY: "lobby",
	Phase.ACTION: "action",
	Phase.ACTION_CHALLENGE: "action_challenge",
	Phase.BLOCK: "block",
	Phase.BLOCK_CHALLENGE: "block_challenge",
	Phase.LOSE_CARD: "lose_card",
	Phase.EXCHANGE: "exchange",
	Phase.GAME_OVER: "game_over",
}

const PHASE_LABELS: Dictionary = {
	Phase.LOBBY: "Lobby",
	Phase.ACTION: "Action",
	Phase.ACTION_CHALLENGE: "Challenge",
	Phase.BLOCK: "Block",
	Phase.BLOCK_CHALLENGE: "Block Challenge",
	Phase.LOSE_CARD: "Lose Card",
	Phase.EXCHANGE: "Exchange",
	Phase.GAME_OVER: "Game Over",
}


static func get_all_roles() -> Array[int]:
	return [
		Role.DUKE,
		Role.ASSASSIN,
		Role.CAPTAIN,
		Role.AMBASSADOR,
		Role.CONTESSA,
	]


static func get_role_name(role: int) -> String:
	if role == ROLE_HIDDEN:
		return "Hidden"
	return str(ROLE_NAMES.get(role, "Unknown"))


static func get_action_name(action: int) -> String:
	return str(ACTION_NAMES.get(action, "Unknown"))


static func get_action_cost(action: int) -> int:
	return int(ACTION_COSTS.get(action, 0))


static func action_requires_target(action: int) -> bool:
	return bool(ACTION_REQUIRES_TARGET.get(action, false))


static func get_required_claim(action: int) -> int:
	return int(REQUIRED_CLAIM_FOR_ACTION.get(action, ROLE_HIDDEN))


static func is_action_challengeable(action: int) -> bool:
	return REQUIRED_CLAIM_FOR_ACTION.has(action)


static func is_action_blockable(action: int) -> bool:
	return VALID_BLOCKERS_FOR_ACTION.has(action)


static func get_valid_blockers(action: int) -> Array[int]:
	var result: Array[int] = []
	if not VALID_BLOCKERS_FOR_ACTION.has(action):
		return result
	var raw: Array = VALID_BLOCKERS_FOR_ACTION[action] as Array
	for item: Variant in raw:
		result.append(int(item))
	return result


static func is_valid_blocker_role(action: int, role: int) -> bool:
	var valid: Array[int] = get_valid_blockers(action)
	return role in valid


static func is_block_target_only(action: int) -> bool:
	return action == ActionType.ASSASSINATE or action == ActionType.STEAL


static func get_personality_name(personality: int) -> String:
	return str(PERSONALITY_NAMES.get(personality, "Analytical"))


static func get_difficulty_label(personality: int) -> String:
	return str(DIFFICULTY_LABELS.get(personality, "Normal Bot"))


static func get_phase_name(phase: int) -> String:
	return str(PHASE_NAMES.get(phase, "unknown"))


static func get_phase_label(phase: int) -> String:
	return str(PHASE_LABELS.get(phase, "In Match"))
