class_name CoupNetwork
extends Node

const _CT := preload("res://scripts/core/coup_types.gd")
const _CE := preload("res://scripts/core/coup_engine.gd")
const _CB := preload("res://scripts/core/coup_bot.gd")

signal room_discovered(room_info: Dictionary)
signal lobby_updated(players: Array[Dictionary])
signal game_started()
signal state_received(sanitized_state: Dictionary)
signal event_banner(text: String, actor_id: String)
signal action_rejected(reason: String)
signal chat_message_received(sender_id: String, sender_name: String, text: String, is_emote: bool)
signal player_disconnected_game(player_id: String, peer_id: int)
signal host_disconnected()
signal connection_failed(reason: String)
signal connected_to_room(local_player_id: String, session_token: String)

const DEFAULT_PORT: int = 7777
const DISCOVERY_PORT: int = 7778
const MAX_CLIENTS: int = 5
const MAX_PLAYERS: int = 6
const MAX_PLAYER_NAME_LEN: int = 24
const BROADCAST_INTERVAL: float = 1.0
const DISCOVERY_MAGIC: String = "COUP_DISCOVER"
const DEFAULT_GRACE_SECONDS: float = 15.0
const DEFAULT_INTERRUPT_TIMEOUT_SEC: float = 14.0
const DEFAULT_ACTION_TIMEOUT_SEC: float = 25.0
const DEFAULT_DECISION_TIMEOUT_SEC: float = 16.0
const KICK_DELAY_SEC: float = 0.15

var _is_host: bool = false
var _in_match: bool = false
var _room_name: String = "Coup Table"
var _host_name: String = "Host"
var _port: int = DEFAULT_PORT
var _local_player_id: String = ""
var _local_name: String = "Player"
var _local_avatar_key: String = "bard"
var _local_session_token: String = ""
var _next_seat_seq: int = 1
var _grace_seconds: float = DEFAULT_GRACE_SECONDS
var _server_interrupt_timeout: float = DEFAULT_INTERRUPT_TIMEOUT_SEC
var _server_action_timeout: float = DEFAULT_ACTION_TIMEOUT_SEC
var _server_decision_timeout: float = DEFAULT_DECISION_TIMEOUT_SEC
var _interrupt_window_key: String = ""
var _interrupt_elapsed: float = 0.0
var _turn_window_key: String = ""
var _turn_elapsed: float = 0.0

var _engine: _CE = null
var _lobby_players: Array[Dictionary] = []
var _peer_to_player_id: Dictionary = {}
var _player_id_to_peer: Dictionary = {}
var _disconnect_timers: Dictionary = {}
var _pending_kicks: Array[Dictionary] = []
var _chat_last_ms: Dictionary = {}
var _crypto: Crypto = Crypto.new()

var _udp_broadcaster: PacketPeerUDP = null
var _udp_listener: PacketPeerUDP = null
var _broadcasting: bool = false
var _listening: bool = false
var _broadcast_timer: float = 0.0
var _signals_hooked: bool = false
var _cached_broadcast_targets: PackedStringArray = PackedStringArray()


func _exit_tree() -> void:
	stop_network()


func _process(delta: float) -> void:
	var phase_now: int = _engine.get_phase() if _engine != null else _CT.Phase.LOBBY
	var active_match_timers: bool = _is_host and _in_match and _engine != null and phase_now != _CT.Phase.GAME_OVER and phase_now != _CT.Phase.LOBBY
	if not _broadcasting and not _listening and _disconnect_timers.is_empty() and _pending_kicks.is_empty() and not active_match_timers:
		return

	var dt: float = clampf(delta, 0.0, 2.0)

	if _is_host and not _pending_kicks.is_empty():
		for idx: int in range(_pending_kicks.size() - 1, -1, -1):
			var item: Dictionary = _pending_kicks[idx]
			var left: float = float(item.get("timer", 0.0)) - dt
			if left <= 0.0:
				var kick_peer: int = int(item.get("peer_id", -1))
				_pending_kicks.remove_at(idx)
				if kick_peer > 1 and is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
					(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(kick_peer)
			else:
				item["timer"] = left

	if _broadcasting and _is_host:
		_broadcast_timer += dt
		if _broadcast_timer >= BROADCAST_INTERVAL:
			_broadcast_timer = 0.0
			_send_discovery_broadcast()

	if _listening and _udp_listener != null:
		var max_pkts: int = 8
		while max_pkts > 0 and _udp_listener.get_available_packet_count() > 0:
			max_pkts -= 1
			var raw_bytes: PackedByteArray = _udp_listener.get_packet()
			if raw_bytes.size() > 1024:
				continue
			var sender_ip: String = _udp_listener.get_packet_ip()
			var parsed: Variant = JSON.parse_string(raw_bytes.get_string_from_utf8())
			if parsed is Dictionary:
				var info: Dictionary = parsed as Dictionary
				if str(info.get("magic", "")) == DISCOVERY_MAGIC:
					var sanitized_room: Dictionary = {
						"room_name": _sanitize_name(str(info.get("room_name", "Coup Table")), "Coup Table"),
						"host_name": _sanitize_name(str(info.get("host_name", "Host")), "Host"),
						"players": clampi(int(info.get("players", 1)), 1, MAX_PLAYERS),
						"max_players": clampi(int(info.get("max_players", MAX_PLAYERS)), _CT.MIN_PLAYERS, MAX_PLAYERS),
						"port": clampi(int(info.get("port", DEFAULT_PORT)), 1024, 65535),
						"host_ip": sender_ip if not sender_ip.is_empty() else "127.0.0.1",
					}
					room_discovered.emit(sanitized_room)

	if _is_host and _in_match and active_match_timers and not _disconnect_timers.is_empty():
		var expired: Array[String] = []
		var timer_keys: Array = _disconnect_timers.keys()
		for pid_var: Variant in timer_keys:
			var pid: String = str(pid_var)
			var remaining: float = float(_disconnect_timers[pid]) - dt
			if remaining <= 0.0:
				expired.append(pid)
			else:
				_disconnect_timers[pid] = remaining
		for pid: String in expired:
			_disconnect_timers.erase(pid)
			forfeit_disconnected_player(pid)

	if active_match_timers and _server_interrupt_timeout > 0.0:
		var phase: int = _engine.get_phase()
		if phase == _CT.Phase.ACTION_CHALLENGE or phase == _CT.Phase.BLOCK or phase == _CT.Phase.BLOCK_CHALLENGE:
			var wkey: String = "%d:%d:%s" % [_engine.get_turn_number(), phase, _engine.get_pending_actor_id()]
			if wkey != _interrupt_window_key:
				_interrupt_window_key = wkey
				_interrupt_elapsed = 0.0
			else:
				_interrupt_elapsed += dt
				if _interrupt_elapsed >= _server_interrupt_timeout:
					_interrupt_elapsed = 0.0
					var eligible: Array[String] = _engine.get_eligible_responders()
					var passed: Array[String] = _engine.get_pending_passed_ids()
					var auto_passed_any: bool = false
					for resp_id: String in eligible:
						if resp_id in passed:
							continue
						var spec: Dictionary = _find_lobby_player(resp_id)
						if not spec.is_empty() and bool(spec.get("is_bot", false)):
							continue
						var res: Dictionary = _engine.pass_reaction(resp_id)
						if bool(res.get("ok", false)):
							auto_passed_any = true
							if _engine.get_phase() != phase:
								break
					if auto_passed_any:
						_broadcast_state()
		else:
			_interrupt_window_key = ""
			_interrupt_elapsed = 0.0

	if active_match_timers:
		var tphase: int = _engine.get_phase()
		if tphase == _CT.Phase.ACTION and _server_action_timeout > 0.0:
			var curr_id: String = _engine.get_current_player_id()
			var cspec: Dictionary = _find_lobby_player(curr_id)
			if not cspec.is_empty() and not bool(cspec.get("is_bot", false)):
				var tkey: String = "%d:ACT:%s" % [_engine.get_turn_number(), curr_id]
				if tkey != _turn_window_key:
					_turn_window_key = tkey
					_turn_elapsed = 0.0
				else:
					_turn_elapsed += dt
					if _turn_elapsed >= _server_action_timeout:
						_turn_elapsed = 0.0
						var fb: Dictionary = _engine.get_default_action_fallback(curr_id)
						var ares: Dictionary = _engine.declare_action(curr_id, int(fb["action"]), str(fb["target_id"]))
						if bool(ares.get("ok", false)):
							_broadcast_state()
			else:
				_turn_window_key = ""
				_turn_elapsed = 0.0
		elif tphase == _CT.Phase.LOSE_CARD and _server_decision_timeout > 0.0:
			var lq: Array[String] = _engine.get_loss_queue()
			var victim_id: String = lq[0] if not lq.is_empty() else ""
			var vspec: Dictionary = _find_lobby_player(victim_id)
			if not victim_id.is_empty() and not vspec.is_empty() and not bool(vspec.get("is_bot", false)):
				var tkey: String = "%d:LOSE:%s:%d" % [_engine.get_turn_number(), victim_id, _engine.get_state_version()]
				if tkey != _turn_window_key:
					_turn_window_key = tkey
					_turn_elapsed = 0.0
				else:
					_turn_elapsed += dt
					if _turn_elapsed >= _server_decision_timeout:
						_turn_elapsed = 0.0
						var card_idx: int = _engine.get_first_alive_card_index(victim_id)
						if card_idx >= 0:
							var lres: Dictionary = _engine.choose_lose_card(victim_id, card_idx)
							if bool(lres.get("ok", false)):
								_broadcast_state()
			else:
				_turn_window_key = ""
				_turn_elapsed = 0.0
		elif tphase == _CT.Phase.EXCHANGE and _server_decision_timeout > 0.0:
			var ex_actor: String = _engine.get_pending_actor_id()
			var espec: Dictionary = _find_lobby_player(ex_actor)
			if not ex_actor.is_empty() and not espec.is_empty() and not bool(espec.get("is_bot", false)):
				var tkey: String = "%d:EXCH:%s" % [_engine.get_turn_number(), ex_actor]
				if tkey != _turn_window_key:
					_turn_window_key = tkey
					_turn_elapsed = 0.0
				else:
					_turn_elapsed += dt
					if _turn_elapsed >= _server_decision_timeout:
						_turn_elapsed = 0.0
						var kcount: int = _engine.get_exchange_keep_count(ex_actor)
						var keep_arr: Array[int] = []
						for ki: int in range(kcount):
							keep_arr.append(ki)
						var eres: Dictionary = _engine.choose_exchange(ex_actor, keep_arr)
						if bool(eres.get("ok", false)):
							_broadcast_state()
			else:
				_turn_window_key = ""
				_turn_elapsed = 0.0
		else:
			_turn_window_key = ""
			_turn_elapsed = 0.0


func set_grace_timeout(seconds: float) -> void:
	_grace_seconds = maxf(0.0, seconds)


func set_server_interrupt_timeout(seconds: float) -> void:
	_server_interrupt_timeout = maxf(0.0, seconds)


func set_server_action_timeout(seconds: float) -> void:
	_server_action_timeout = maxf(0.0, seconds)


func set_server_decision_timeout(seconds: float) -> void:
	_server_decision_timeout = maxf(0.0, seconds)


func is_host_node() -> bool:
	return _is_host


func get_local_player_id() -> String:
	return _local_player_id


func get_lobby_players() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for p: Dictionary in _lobby_players:
		copy.append(p.duplicate(true))
	return copy


func get_local_ips() -> PackedStringArray:
	var ips: PackedStringArray = PackedStringArray()
	for addr: String in IP.get_local_addresses():
		if addr.contains(":") or addr.begins_with("127.") or addr.begins_with("169.254."):
			continue
		ips.append(addr)
	return ips


func host_room(room_name: String, host_name: String, port: int = DEFAULT_PORT, avatar_key: String = "bard") -> int:
	if not is_inside_tree():
		return ERR_UNCONFIGURED
	stop_network()

	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var err: int = enet.create_server(port, MAX_CLIENTS)
	if err != OK:
		connection_failed.emit(CoupLocale.t("err_port_unavailable", [port]))
		return err

	_hook_multiplayer_signals()
	multiplayer.multiplayer_peer = enet

	_is_host = true
	_in_match = false
	_room_name = _sanitize_name(room_name, "Coup Table")
	_host_name = _sanitize_name(host_name, "Host")
	_port = port
	_next_seat_seq = 1
	_lobby_players.clear()
	_peer_to_player_id.clear()
	_player_id_to_peer.clear()
	_disconnect_timers.clear()
	_pending_kicks.clear()

	_local_player_id = "p1"
	_local_name = _host_name
	_local_avatar_key = avatar_key if not avatar_key.is_empty() else "bard"
	_local_session_token = _generate_session_token(1)
	_next_seat_seq = 2

	_lobby_players.append({
		"id": _local_player_id,
		"name": _local_name,
		"avatar_key": _local_avatar_key,
		"seat_index": 0,
		"is_bot": false,
		"bot_personality": _CT.BotPersonality.ANALYTICAL,
		"connected": true,
		"peer_id": 1,
		"session_token": _local_session_token,
	})
	_peer_to_player_id[1] = _local_player_id
	_player_id_to_peer[_local_player_id] = 1

	_start_broadcaster()
	_broadcast_lobby()
	connected_to_room.emit(_local_player_id, _local_session_token)
	return OK


func join_room(host_ip: String, port: int, player_name: String, session_token: String = "", avatar_key: String = "bard") -> int:
	if not is_inside_tree():
		return ERR_UNCONFIGURED
	stop_network()

	var enet: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var target_ip: String = host_ip.strip_edges()
	if target_ip.is_empty():
		target_ip = "127.0.0.1"
	var err: int = enet.create_client(target_ip, port)
	if err != OK:
		connection_failed.emit(CoupLocale.t("err_connect_host", [target_ip, port]))
		return err

	_hook_multiplayer_signals()
	multiplayer.multiplayer_peer = enet

	_is_host = false
	_in_match = false
	_port = port
	_local_name = _sanitize_name(player_name, "Guest")
	_local_avatar_key = avatar_key if not avatar_key.is_empty() else "bard"
	_local_session_token = session_token
	_local_player_id = ""
	return OK


func start_discovery_listener(port: int = DISCOVERY_PORT) -> int:
	stop_discovery_listener()
	_udp_listener = PacketPeerUDP.new()
	var err: int = _udp_listener.bind(port)
	if err != OK:
		_udp_listener = null
		return err
	_listening = true
	return OK


func stop_discovery_listener() -> void:
	_listening = false
	if _udp_listener != null:
		_udp_listener.close()
		_udp_listener = null


func stop_network() -> void:
	_broadcasting = false
	_broadcast_timer = 0.0
	if _udp_broadcaster != null:
		_udp_broadcaster.close()
		_udp_broadcaster = null

	stop_discovery_listener()
	_disconnect_timers.clear()
	_pending_kicks.clear()
	_interrupt_window_key = ""
	_interrupt_elapsed = 0.0
	_turn_window_key = ""
	_turn_elapsed = 0.0

	if is_inside_tree() and multiplayer != null:
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer = null
		_unhook_multiplayer_signals()

	_is_host = false
	_in_match = false
	_engine = null
	_lobby_players.clear()
	_peer_to_player_id.clear()
	_player_id_to_peer.clear()
	_local_player_id = ""


func add_bot(personality: int = _CT.BotPersonality.ANALYTICAL, bot_name: String = "") -> Dictionary:
	if not _is_host or _in_match:
		return {}
	if _lobby_players.size() >= MAX_PLAYERS:
		return {}

	var seq: int = _next_seat_seq
	_next_seat_seq += 1
	var bot_id: String = "bot_%d" % seq
	var resolved_name: String = bot_name.strip_edges()
	if resolved_name.is_empty():
		resolved_name = "%s Bot %d" % [_CT.get_personality_name(personality), seq - 1]

	var entry: Dictionary = {
		"id": bot_id,
		"name": resolved_name,
		"avatar_key": "bard",
		"seat_index": _lobby_players.size(),
		"is_bot": true,
		"bot_personality": personality,
		"connected": true,
		"peer_id": -1,
		"session_token": "",
	}
	_lobby_players.append(entry)
	_broadcast_lobby()
	return entry.duplicate(true)


func remove_bot(bot_id: String) -> bool:
	if not _is_host or _in_match:
		return false
	for i: int in range(_lobby_players.size()):
		var p: Dictionary = _lobby_players[i]
		if str(p["id"]) == bot_id and bool(p["is_bot"]):
			_lobby_players.remove_at(i)
			_reindex_lobby_seats()
			_broadcast_lobby()
			return true
	return false


func start_match(rng: RandomNumberGenerator = null) -> Dictionary:
	if not _is_host:
		return {"ok": false, "error": "Only host can start match"}
	_disconnect_timers.clear()
	_pending_kicks.clear()
	var kept_players: Array[Dictionary] = []
	for p_chk: Dictionary in _lobby_players:
		if bool(p_chk.get("is_bot", false)) or bool(p_chk.get("connected", true)):
			kept_players.append(p_chk)
		else:
			var stale_id: String = str(p_chk.get("id", ""))
			_player_id_to_peer.erase(stale_id)
	if kept_players.size() != _lobby_players.size():
		_lobby_players = kept_players
		_reindex_lobby_seats()
		_broadcast_lobby()
	if _lobby_players.size() < _CT.MIN_PLAYERS or _lobby_players.size() > MAX_PLAYERS:
		return {"ok": false, "error": "Need 2 to 6 players to start"}

	_engine = _CE.new(rng)
	var specs: Array[Dictionary] = []
	for p: Dictionary in _lobby_players:
		specs.append({
			"id": str(p["id"]),
			"name": str(p["name"]),
			"avatar_key": str(p.get("avatar_key", "bard")),
			"is_bot": bool(p["is_bot"]),
			"bot_personality": int(p["bot_personality"]),
			"connected": bool(p["connected"]),
		})

	var res: Dictionary = _engine.start_game(specs)
	if not bool(res.get("ok", false)):
		return res

	_in_match = true
	_broadcasting = false
	_interrupt_window_key = ""
	_interrupt_elapsed = 0.0
	_turn_window_key = ""
	_turn_elapsed = 0.0
	if is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer != null:
		for p: Dictionary in _lobby_players:
			if not bool(p["is_bot"]) and bool(p["connected"]):
				var pid_peer: int = int(p.get("peer_id", -1))
				if pid_peer > 1:
					_rpc_game_started.rpc_id(pid_peer)
	game_started.emit()
	_broadcast_state()
	return res


func forfeit_disconnected_player(player_id: String) -> void:
	if not _is_host or _engine == null or not _in_match:
		return
	if _engine.get_phase() == _CT.Phase.GAME_OVER:
		return
	for p: Dictionary in _lobby_players:
		if str(p.get("id", "")) == player_id:
			p["session_token"] = ""
			p["connected"] = false
			p["peer_id"] = -1
			break
	var fres: Dictionary = _engine.forfeit_player(player_id)
	if bool(fres.get("ok", false)):
		_broadcast_state()


func step_bot_once(rng: RandomNumberGenerator = null) -> bool:
	if not _is_host or _engine == null or not _in_match:
		return false

	var phase: int = _engine.get_phase()
	if phase == _CT.Phase.GAME_OVER or phase == _CT.Phase.LOBBY:
		return false

	var bot_rng: RandomNumberGenerator = rng if rng != null else _engine.get_rng()

	if phase == _CT.Phase.ACTION:
		var curr_id: String = _engine.get_current_player_id()
		var bot_spec: Dictionary = _find_lobby_player(curr_id)
		if bot_spec.is_empty() or not bool(bot_spec.get("is_bot", false)):
			return false
		var state: Dictionary = _engine.sanitize_for(curr_id)
		var decision: Dictionary = _CB.decide_action(state, curr_id, int(bot_spec["bot_personality"]), bot_rng)
		var res: Dictionary = _engine.declare_action(curr_id, int(decision["action"]), str(decision["target_id"]))
		if bool(res.get("ok", false)):
			_broadcast_state()
		return bool(res.get("ok", false))

	if phase == _CT.Phase.LOSE_CARD:
		var lq: Array[String] = _engine.get_loss_queue()
		if lq.is_empty():
			return false
		var victim_id: String = lq[0]
		var bot_spec: Dictionary = _find_lobby_player(victim_id)
		if bot_spec.is_empty() or not bool(bot_spec.get("is_bot", false)):
			return false
		var state: Dictionary = _engine.sanitize_for(victim_id)
		var card_idx: int = _CB.decide_lose_card(state, victim_id, int(bot_spec["bot_personality"]), bot_rng)
		var res: Dictionary = _engine.choose_lose_card(victim_id, card_idx)
		if bool(res.get("ok", false)):
			_broadcast_state()
		return bool(res.get("ok", false))

	if phase == _CT.Phase.EXCHANGE:
		var actor_id: String = _engine.get_pending_actor_id()
		var bot_spec: Dictionary = _find_lobby_player(actor_id)
		if bot_spec.is_empty() or not bool(bot_spec.get("is_bot", false)):
			return false
		var state: Dictionary = _engine.sanitize_for(actor_id)
		var keep_indices: Array[int] = _CB.decide_exchange(state, actor_id, int(bot_spec["bot_personality"]), bot_rng)
		var res: Dictionary = _engine.choose_exchange(actor_id, keep_indices)
		if bool(res.get("ok", false)):
			_broadcast_state()
		return bool(res.get("ok", false))

	if phase == _CT.Phase.ACTION_CHALLENGE or phase == _CT.Phase.BLOCK or phase == _CT.Phase.BLOCK_CHALLENGE:
		var eligible: Array[String] = _engine.get_eligible_responders()
		var passed: Array[String] = _engine.get_pending_passed_ids()
		for resp_id: String in eligible:
			if resp_id in passed:
				continue
			var bot_spec: Dictionary = _find_lobby_player(resp_id)
			if bot_spec.is_empty() or not bool(bot_spec.get("is_bot", false)):
				continue
			var state: Dictionary = _engine.sanitize_for(resp_id)
			var react: Dictionary = _CB.decide_reaction(state, resp_id, int(bot_spec["bot_personality"]), bot_rng)
			var rtype: String = str(react.get("type", "pass"))
			var res: Dictionary
			if rtype == "challenge":
				res = _engine.challenge(resp_id)
			elif rtype == "block":
				res = _engine.block(resp_id, int(react.get("role", _CT.ROLE_HIDDEN)))
			else:
				res = _engine.pass_reaction(resp_id)
			if bool(res.get("ok", false)):
				_broadcast_state()
			return bool(res.get("ok", false))

	return false


func validate_rpc_sender(peer_id: int) -> String:
	return str(_peer_to_player_id.get(peer_id, ""))


func _has_active_server_connection() -> bool:
	return is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func send_declare_action(action: int, target_id: String = "") -> void:
	if _is_host:
		_handle_declare_action(_local_player_id, 1, action, target_id)
	elif _has_active_server_connection():
		_rpc_client_declare_action.rpc_id(1, action, target_id)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_pass_reaction() -> void:
	if _is_host:
		_handle_pass_reaction(_local_player_id, 1)
	elif _has_active_server_connection():
		_rpc_client_pass_reaction.rpc_id(1)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_challenge() -> void:
	if _is_host:
		_handle_challenge(_local_player_id, 1)
	elif _has_active_server_connection():
		_rpc_client_challenge.rpc_id(1)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_block(role: int) -> void:
	if _is_host:
		_handle_block(_local_player_id, 1, role)
	elif _has_active_server_connection():
		_rpc_client_block.rpc_id(1, role)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_choose_lose_card(card_index: int) -> void:
	if _is_host:
		_handle_choose_lose_card(_local_player_id, 1, card_index)
	elif _has_active_server_connection():
		_rpc_client_choose_lose_card.rpc_id(1, card_index)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_choose_exchange(keep_indices: Array[int]) -> void:
	if _is_host:
		_handle_choose_exchange(_local_player_id, 1, keep_indices)
	elif _has_active_server_connection():
		var wire_indices: Array = []
		for idx: int in keep_indices:
			wire_indices.append(idx)
		_rpc_client_choose_exchange.rpc_id(1, wire_indices)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_hello(player_name: String, session_token: String, avatar_key: String = "bard") -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var clean_name: String = _sanitize_name(player_name, "Player")
	var clean_avatar: String = avatar_key if not avatar_key.is_empty() else "bard"

	# Check sessionToken reconnect first (ignore host seat)
	if not session_token.is_empty():
		for p: Dictionary in _lobby_players:
			if str(p.get("session_token", "")) == session_token and not bool(p["is_bot"]) and str(p["id"]) != _local_player_id and int(p.get("peer_id", -1)) != 1:
				var existing_id: String = str(p["id"])
				var old_peer: int = int(p.get("peer_id", -1))
				if old_peer > 1 and old_peer != sender_peer:
					_peer_to_player_id.erase(old_peer)
					if is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
						(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(old_peer)
				p["peer_id"] = sender_peer
				p["connected"] = true
				p["avatar_key"] = clean_avatar
				_peer_to_player_id[sender_peer] = existing_id
				_player_id_to_peer[existing_id] = sender_peer
				_disconnect_timers.erase(existing_id)

				_rpc_welcome.rpc_id(sender_peer, existing_id, session_token)
				_broadcast_lobby()
				if _in_match and _engine != null:
					_engine.set_player_connected(existing_id, true)
					_rpc_game_started.rpc_id(sender_peer)
					_broadcast_state()
				return

	# Guard duplicate empty-token hellos from an already-welcomed peer
	if _peer_to_player_id.has(sender_peer):
		var dup_id: String = str(_peer_to_player_id[sender_peer])
		var existing_p: Dictionary = _find_lobby_player(dup_id)
		_rpc_welcome.rpc_id(sender_peer, dup_id, str(existing_p.get("session_token", "")))
		_broadcast_lobby()
		return

	if _in_match:
		_rpc_action_rejected.rpc_id(sender_peer, "k:err_match_in_progress")
		_pending_kicks.append({"peer_id": sender_peer, "timer": KICK_DELAY_SEC})
		return

	if _lobby_players.size() >= MAX_PLAYERS:
		_rpc_action_rejected.rpc_id(sender_peer, "k:err_room_full")
		_pending_kicks.append({"peer_id": sender_peer, "timer": KICK_DELAY_SEC})
		return

	var seq: int = _next_seat_seq
	_next_seat_seq += 1
	var new_id: String = "p%d" % seq
	var new_token: String = _generate_session_token(seq)

	_lobby_players.append({
		"id": new_id,
		"name": clean_name,
		"avatar_key": clean_avatar,
		"seat_index": _lobby_players.size(),
		"is_bot": false,
		"bot_personality": _CT.BotPersonality.ANALYTICAL,
		"connected": true,
		"peer_id": sender_peer,
		"session_token": new_token,
	})
	_peer_to_player_id[sender_peer] = new_id
	_player_id_to_peer[new_id] = sender_peer

	_rpc_welcome.rpc_id(sender_peer, new_id, new_token)
	_broadcast_lobby()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_declare_action(action: int, target_id: String) -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	_handle_declare_action(actor_id, sender_peer, action, target_id)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_pass_reaction() -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	_handle_pass_reaction(actor_id, sender_peer)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_challenge() -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	_handle_challenge(actor_id, sender_peer)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_block(role: int) -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	_handle_block(actor_id, sender_peer, role)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_choose_lose_card(card_index: int) -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	_handle_choose_lose_card(actor_id, sender_peer, card_index)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_choose_exchange(keep_indices: Array) -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	var typed_indices: Array[int] = []
	for idx_var: Variant in keep_indices:
		typed_indices.append(int(idx_var))
	_handle_choose_exchange(actor_id, sender_peer, typed_indices)


@rpc("authority", "call_remote", "reliable")
func _rpc_welcome(assigned_player_id: String, session_token: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_local_player_id = assigned_player_id
	_local_session_token = session_token
	connected_to_room.emit(_local_player_id, _local_session_token)


@rpc("authority", "call_remote", "reliable")
func _rpc_lobby_sync(players: Array) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	var typed_players: Array[Dictionary] = []
	for p_var: Variant in players:
		if p_var is Dictionary:
			typed_players.append(p_var as Dictionary)
	_lobby_players = typed_players
	lobby_updated.emit(typed_players)


@rpc("authority", "call_remote", "reliable")
func _rpc_game_started() -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_in_match = true
	game_started.emit()


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_state(sanitized_state: Dictionary) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_emit_banners_from_state(sanitized_state)
	state_received.emit(sanitized_state)


@rpc("authority", "call_remote", "reliable")
func _rpc_action_rejected(reason: String) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	action_rejected.emit(CoupLocale.localize_error(reason))


func send_chat_message(raw_text: String, is_emote: bool = false) -> void:
	var clean: String = raw_text.replace("\r", " ").replace("\n", " ").strip_edges()
	if clean.is_empty():
		return
	if clean.length() > 80:
		clean = clean.substr(0, 80)
	if _local_player_id.is_empty():
		return
	if _is_host or multiplayer == null or multiplayer.multiplayer_peer == null:
		_emit_and_broadcast_chat(_local_player_id, _local_name, clean, is_emote)
	elif _has_active_server_connection():
		_rpc_client_chat.rpc_id(1, clean, is_emote)
	else:
		action_rejected.emit(CoupLocale.t("disconnected_err"))


func send_bot_chat(bot_id: String, bot_name: String, text: String, is_emote: bool = true) -> void:
	if not _is_host:
		return
	var clean: String = text.replace("\r", " ").replace("\n", " ").strip_edges()
	if clean.is_empty():
		return
	if clean.length() > 80:
		clean = clean.substr(0, 80)
	_emit_and_broadcast_chat(bot_id, bot_name, clean, is_emote)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_client_chat(raw_text: String, is_emote: bool) -> void:
	if not _is_host:
		return
	var sender_peer: int = multiplayer.get_remote_sender_id()
	var actor_id: String = validate_rpc_sender(sender_peer)
	if actor_id.is_empty():
		return
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_chat_last_ms.get(actor_id, 0))
	if now_ms - prev_ms < 350:
		return
	_chat_last_ms[actor_id] = now_ms
	var clean: String = raw_text.replace("\r", " ").replace("\n", " ").strip_edges()
	if clean.is_empty():
		return
	if clean.length() > 80:
		clean = clean.substr(0, 80)
	var p: Dictionary = _find_lobby_player(actor_id)
	var sender_name: String = str(p.get("name", actor_id))
	_emit_and_broadcast_chat(actor_id, sender_name, clean, is_emote)


@rpc("authority", "call_remote", "reliable")
func _rpc_broadcast_chat(sender_id: String, sender_name: String, text: String, is_emote: bool) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	chat_message_received.emit(sender_id, sender_name, text, is_emote)


func _emit_and_broadcast_chat(sender_id: String, sender_name: String, text: String, is_emote: bool) -> void:
	chat_message_received.emit(sender_id, sender_name, text, is_emote)
	if is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer != null and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		_rpc_broadcast_chat.rpc(sender_id, sender_name, text, is_emote)


func _reject_peer(peer_id: int, reason: String) -> void:
	if peer_id == 1:
		action_rejected.emit(CoupLocale.localize_error(reason))
	elif is_inside_tree() and multiplayer != null:
		_rpc_action_rejected.rpc_id(peer_id, reason)


func _handle_declare_action(actor_id: String, sender_peer: int, action: int, target_id: String) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.declare_action(actor_id, action, target_id)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_action")))


func _handle_pass_reaction(actor_id: String, sender_peer: int) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.pass_reaction(actor_id)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_pass")))


func _handle_challenge(actor_id: String, sender_peer: int) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.challenge(actor_id)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_challenge")))


func _handle_block(actor_id: String, sender_peer: int, role: int) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.block(actor_id, role)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_block")))


func _handle_choose_lose_card(actor_id: String, sender_peer: int, card_index: int) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.choose_lose_card(actor_id, card_index)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_card")))


func _handle_choose_exchange(actor_id: String, sender_peer: int, keep_indices: Array[int]) -> void:
	if _engine == null or not _in_match:
		_reject_peer(sender_peer, "k:err_match_inactive")
		return
	var res: Dictionary = _engine.choose_exchange(actor_id, keep_indices)
	if bool(res.get("ok", false)):
		_broadcast_state()
	else:
		_reject_peer(sender_peer, str(res.get("error", "k:err_invalid_exchange")))


func _broadcast_lobby() -> void:
	if not _is_host:
		return
	var public_list: Array[Dictionary] = []
	for p: Dictionary in _lobby_players:
		public_list.append({
			"id": str(p["id"]),
			"name": str(p["name"]),
			"avatar_key": str(p.get("avatar_key", "bard")),
			"seat_index": int(p["seat_index"]),
			"is_bot": bool(p["is_bot"]),
			"bot_personality": int(p["bot_personality"]),
			"connected": bool(p["connected"]),
		})
	lobby_updated.emit(public_list)
	if is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer != null:
		var wire_arr: Array = []
		for item: Dictionary in public_list:
			wire_arr.append(item)
		_rpc_lobby_sync.rpc(wire_arr)


func _broadcast_state() -> void:
	if not _is_host or _engine == null:
		return

	var host_state: Dictionary = _engine.sanitize_for(_local_player_id)
	_emit_banners_from_state(host_state)
	state_received.emit(host_state)

	if not is_inside_tree() or multiplayer == null or multiplayer.multiplayer_peer == null:
		return

	for p: Dictionary in _lobby_players:
		if bool(p["is_bot"]) or not bool(p["connected"]):
			continue
		var peer_id: int = int(p.get("peer_id", -1))
		if peer_id > 1:
			var pid: String = str(p["id"])
			var sanitized: Dictionary = _engine.sanitize_for(pid)
			_rpc_sync_state.rpc_id(peer_id, sanitized)


func _emit_banners_from_state(state: Dictionary) -> void:
	var events: Array = state.get("events", []) as Array
	for ev_var: Variant in events:
		if ev_var is Dictionary:
			var ev: Dictionary = ev_var as Dictionary
			if str(ev.get("tag", "")) == "toast":
				event_banner.emit(str(ev.get("text", "")), str(ev.get("actor_id", "")))


func _start_broadcaster() -> void:
	_udp_broadcaster = PacketPeerUDP.new()
	_udp_broadcaster.set_broadcast_enabled(true)
	_cached_broadcast_targets = _build_broadcast_targets()
	_broadcasting = true
	_broadcast_timer = 0.0
	_send_discovery_broadcast()


func _send_discovery_broadcast() -> void:
	if _udp_broadcaster == null:
		return
	var payload: Dictionary = {
		"magic": DISCOVERY_MAGIC,
		"room_name": _room_name,
		"host_name": _host_name,
		"players": _lobby_players.size(),
		"max_players": MAX_PLAYERS,
		"port": _port,
	}
	var bytes: PackedByteArray = JSON.stringify(payload).to_utf8_buffer()
	for ip_addr: String in _cached_broadcast_targets:
		_udp_broadcaster.set_dest_address(ip_addr, DISCOVERY_PORT)
		_udp_broadcaster.put_packet(bytes)


func _build_broadcast_targets() -> PackedStringArray:
	var targets: PackedStringArray = PackedStringArray()
	targets.append("255.255.255.255")
	for ip_addr: String in get_local_ips():
		var parts: PackedStringArray = ip_addr.split(".")
		if parts.size() == 4:
			var subnet_bcast: String = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not (subnet_bcast in targets):
				targets.append(subnet_bcast)
	targets.append("127.0.0.1")
	return targets


func _hook_multiplayer_signals() -> void:
	if _signals_hooked or not is_inside_tree() or multiplayer == null:
		return
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	_signals_hooked = true


func _unhook_multiplayer_signals() -> void:
	if not _signals_hooked or multiplayer == null:
		return
	if multiplayer.peer_connected.is_connected(_on_peer_connected):
		multiplayer.peer_connected.disconnect(_on_peer_connected)
	if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
		multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
	if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
		multiplayer.connected_to_server.disconnect(_on_connected_to_server)
	if multiplayer.connection_failed.is_connected(_on_connection_failed):
		multiplayer.connection_failed.disconnect(_on_connection_failed)
	if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
		multiplayer.server_disconnected.disconnect(_on_server_disconnected)
	_signals_hooked = false


func _on_peer_connected(_peer_id: int) -> void:
	pass


func _on_peer_disconnected(peer_id: int) -> void:
	if not _is_host:
		return
	var player_id: String = validate_rpc_sender(peer_id)
	if player_id.is_empty():
		return

	_peer_to_player_id.erase(peer_id)
	var p: Dictionary = _find_lobby_player(player_id)
	if not p.is_empty():
		p["connected"] = false
		p["peer_id"] = -1

	if not _in_match:
		for i: int in range(_lobby_players.size()):
			if str(_lobby_players[i]["id"]) == player_id:
				_lobby_players.remove_at(i)
				break
		_player_id_to_peer.erase(player_id)
		_reindex_lobby_seats()
		_broadcast_lobby()
		return

	if _engine != null and _engine.get_phase() == _CT.Phase.GAME_OVER:
		return

	player_disconnected_game.emit(player_id, peer_id)
	if _grace_seconds <= 0.0:
		forfeit_disconnected_player(player_id)
	else:
		if _engine != null and _engine.set_player_connected(player_id, false):
			_broadcast_state()
		_disconnect_timers[player_id] = _grace_seconds


func _on_connected_to_server() -> void:
	if _is_host:
		return
	_rpc_client_hello.rpc_id(1, _local_name, _local_session_token, _local_avatar_key)


func _on_connection_failed() -> void:
	connection_failed.emit(CoupLocale.t("err_conn_timeout"))


func _on_server_disconnected() -> void:
	_in_match = false
	if is_inside_tree() and multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	host_disconnected.emit()


func _find_lobby_player(player_id: String) -> Dictionary:
	for p: Dictionary in _lobby_players:
		if str(p["id"]) == player_id:
			return p
	return {}


func _reindex_lobby_seats() -> void:
	for i: int in range(_lobby_players.size()):
		_lobby_players[i]["seat_index"] = i


func _generate_session_token(seq: int) -> String:
	return "coup_%d_%d_%s" % [seq, Time.get_ticks_usec(), _crypto.generate_random_bytes(8).hex_encode()]


func host_offline_solo(host_name: String, avatar_key: String = "bard") -> void:
	stop_network()
	_is_host = true
	_in_match = false
	_room_name = "Solo Match"
	_host_name = _sanitize_name(host_name, "Player")
	_port = DEFAULT_PORT
	_next_seat_seq = 2
	_lobby_players.clear()
	_peer_to_player_id.clear()
	_player_id_to_peer.clear()
	_disconnect_timers.clear()
	_pending_kicks.clear()
	_interrupt_window_key = ""
	_interrupt_elapsed = 0.0

	_local_player_id = "p1"
	_local_name = _host_name
	_local_avatar_key = avatar_key if not avatar_key.is_empty() else "bard"
	_local_session_token = _generate_session_token(1)
	_lobby_players.append({
		"id": _local_player_id,
		"name": _local_name,
		"avatar_key": _local_avatar_key,
		"seat_index": 0,
		"is_bot": false,
		"bot_personality": _CT.BotPersonality.ANALYTICAL,
		"connected": true,
		"peer_id": 1,
		"session_token": _local_session_token,
	})
	_peer_to_player_id[1] = _local_player_id
	_player_id_to_peer[_local_player_id] = 1
	connected_to_room.emit(_local_player_id, _local_session_token)


func update_local_profile(player_name: String, avatar_key: String) -> void:
	_local_name = _sanitize_name(player_name, _local_name if not _local_name.is_empty() else "Player")
	_local_avatar_key = avatar_key if not avatar_key.is_empty() else "bard"
	if _is_host:
		_host_name = _local_name
		for p: Dictionary in _lobby_players:
			if str(p.get("id", "")) == _local_player_id and not bool(p.get("is_bot", false)):
				p["name"] = _local_name
				p["avatar_key"] = _local_avatar_key
				break
		_broadcast_lobby()


static func _sanitize_name(raw_name: String, fallback: String) -> String:
	return CoupLocale.sanitize_display_name(raw_name, fallback, MAX_PLAYER_NAME_LEN)


func get_local_state() -> Dictionary:
	if _is_host and _engine != null:
		return _engine.sanitize_for(_local_player_id)
	return {}
