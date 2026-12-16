class_name CoupLocale
extends RefCounted

## Persistent user settings (user://settings.cfg) and live English / Bahasa Indonesia localization.

const SETTINGS_PATH: String = "user://settings.cfg"

static var _loaded: bool = false
static var _locale: String = "en"
static var _player_name: String = "Player"
static var _avatar_key: String = "bard"
static var _bgm_muted: bool = false
static var _sfx_muted: bool = false
static var _listeners: Array[Callable] = []

const STRINGS: Dictionary = {
	"en": {
		"tagline": "Bluff  •  Deduce  •  Last Player Wins",
		"players": "Players",
		"ai_difficulty": "AI Difficulty",
		"diff_mixed": "Mixed",
		"diff_easy": "Easy",
		"diff_normal": "Normal",
		"diff_hard": "Hard",
		"diff_tricky": "Tricky",
		"diff_easy_ai": "Easy AI",
		"diff_normal_ai": "Normal AI",
		"diff_hard_ai": "Hard AI",
		"diff_tricky_ai": "Tricky AI",
		"play_solo": "Play Solo",
		"multiplayer_lan": "Multiplayer LAN",
		"rules": "Rules",
		"settings": "Settings",
		"edit": "Edit",
		"profile_edit": "Profile & Settings",
		"lang_badge_en": "English",
		"lang_badge_id": "Indonesia",
		"settings_title": "Settings",
		"settings_desc": "Customize language, player profile, and audio.",
		"language_lbl": "Language",
		"player_name_lbl": "Player Name",
		"player_name_ph": "Player",
		"avatar_lbl": "Avatar",
		"audio_lbl": "Audio",
		"music_on": "Music: On",
		"music_off": "Music: Off",
		"sound_on": "Sound: On",
		"sound_off": "Sound: Off",
		"done": "Done",
		"close": "Close",
		"mid_match_note": "Name & avatar changes apply next match.",
		"av_bard": "Bard",
		"av_knight": "Knight",
		"av_merchant": "Merchant",
		"av_alchemist": "Alchemist",
		"back": "Back",
		"remove": "Remove",
		"lan_title": "LAN Multiplayer",
		"create_room": "Create Room",
		"room_default": "My Game Room",
		"host_room": "Host Room",
		"join_room": "Join Room",
		"join_ip": "Join IP",
		"join": "Join",
		"avail_rooms": "Available LAN Rooms",
		"no_rooms": "No LAN rooms found yet. Create a room or join by IP.",
		"players_count": "Players  •  %d / 6",
		"seats_empty": "Host a room or join one on the left to fill seats.\nSupports 2–6 human players or AI bots.",
		"start_match": "Start Match",
		"leave": "Leave",
		"ready": "Ready.",
		"searching_lan": "Searching local network...",
		"scan_unavail": "Auto-scan unavailable — enter IP manually.",
		"room_open": "Room open. Add bots or wait for players.",
		"room_full": "Room is full — max 6 players.",
		"connected_wait": "Connected! Waiting for Host to start match...",
		"connecting_to": "Connecting to %s:%d...",
		"failed_connect": "Failed connecting to %s:%d",
		"host_port_fail": "Could not host on port %d.",
		"room_ip_fmt": "Room IP  •  %s:%d",
		"left_room": "Left table.",
		"host_left": "Host disconnected from LAN room.",
		"bot_add_easy": "+ Easy Bot",
		"bot_add_normal": "+ Normal Bot",
		"bot_add_hard": "+ Hard Bot",
		"bot_add_tricky": "+ Tricky Bot",
		"host_tag": "Host",
		"guest_tag": "Guest",
		"exit": "Exit",
		"history": "History",
		"emote": "Emote",
		"chat": "Chat",
		"chat_unread": "Chat (%d)",
		"turn_n": "Turn %d",
		"match_ready": "Match Ready",
		"match_started": "Match started",
		"treasury": "Treasury",
		"deck_n": "Deck %d",
		"your_hand": "Your Hand",
		"you": "You",
		"coins_n": "%d Coins",
		"cancel": "Cancel",
		"your_turn": "Your Turn — Pick an Action",
		"waiting_for": "Waiting for %s...",
		"decl_chal": "%s declared %s — Challenge?",
		"decl_blk": "%s declared %s — Block?",
		"claim_blk_chal": "%s claims a Block — Challenge?",
		"must_lose_card": "%s must lose 1 card",
		"exchanging": "%s is exchanging cards...",
		"wins_game": "%s wins the game!",
		"target_hint": "Tap an opponent above to target %s",
		"table_chat": "Table Chat",
		"chat_ph": "Message the table...",
		"send": "Send",
		"chat_intro": "Table ready. Use Emote or type below.",
		"claim_history": "Claim History",
		"dead_cards_prefix": "Dead Cards: ",
		"dead_none": "None yet",
		"dead_tag": "dead",
		"no_claims": "No claims logged yet.",
		"act_income": "Income (+1)",
		"act_foreign_aid": "Foreign Aid (+2)",
		"act_coup": "Coup (-7)",
		"act_tax": "Tax (+3)\nDuke",
		"act_assassinate": "Assassinate (-3)\nAssassin",
		"act_steal": "Steal (+2)\nCaptain",
		"act_exchange": "Exchange\nAmbassador",
		"allow": "Allow",
		"accept": "Accept",
		"challenge_btn": "Challenge!",
		"challenge_title": "Challenge?",
		"challenge_block_title": "Challenge Block?",
		"block_title": "Block?",
		"claims_role": "%s claims %s (%s)",
		"claims_with_target": "%s claims %s (%s → %s)",
		"blocks_with_role": "%s blocks with %s",
		"uses_on_you": "%s uses %s on YOU",
		"seeks_aid": "%s seeks Foreign Aid",
		"lose_title": "Lose 1 Card",
		"lose_desc": "Tap a card to reveal it.",
		"exchange_title": "Exchange Cards",
		"exchange_desc": "Choose %d card(s) to keep.",
		"selected_of": "Selected %d of %d",
		"confirm": "Confirm",
		"rules_title": "How to Play",
		"rules_desc": "Each player starts with 2 hidden cards and 2 coins. At 10 or more coins, Coup is mandatory.",
		"rules_sub": "Any character claim or block can be Challenged. Losing a challenge reveals 1 card; Assassin's 3 coins refund only if caught bluffing on challenge.",
		"rules_gen": "General Actions — Income gains 1 coin • Foreign Aid gains 2 coins, Duke blocks • Coup costs 7 coins, unblockable.",
		"you_win": "You Win!",
		"match_over": "Match Over",
		"won_in_turns": "%s won the match in %d turns.",
		"final_standings": "Final Standings",
		"play_again": "Play Again",
		"main_menu": "Main Menu",
		"loading_game": "Loading Game",
		"loading_match": "Loading Match",
		"loading_shuffle": "Shuffling deck and seating players...",
		"loading_tip": "Click the center card to preview another role",
		"role_tip_duke": "Take 3 coins with Tax and block anyone claiming Foreign Aid.",
		"role_tip_assassin": "Pay 3 coins to force an opponent to lose an influence card.",
		"role_tip_captain": "Steal up to 2 coins from an opponent and block Steal.",
		"role_tip_ambassador": "Draw 2 cards, keep the best hand, and block Steal.",
		"role_tip_contessa": "Block an Assassin targeting you. Bluff wisely at 1 card left.",
		"callout_income": "Income (+1)",
		"callout_aid": "Foreign Aid (+2)",
		"callout_tax": "Tax (+3)  •  Duke",
		"callout_steal": "Steal (+2)",
		"callout_exchange": "Exchange  •  Ambassador",
		"callout_coup": "Coup!",
		"bluff_caught_hdr": "BLUFF CAUGHT!",
		"claim_proven_hdr": "CLAIM PROVEN!",
		"spot_caught": "%s caught %s bluffing %s",
		"spot_proven": "%s reveals %s — challenge failed",
		"spot_lose_one": "%s loses 1 influence",
		"spot_block_holds": "%s loses 1 influence • Block holds",
		"spot_reshuffle": "%s loses 1 influence • %s reshuffles a new card",
		"badge_block": "Block! (%s)",
		"badge_assassin": "Assassin Claim!",
		"role_act_duke": "Take 3 coins",
		"role_act_assassin": "Pay 3 coins to burn an enemy card",
		"role_act_captain": "Steal 2 coins from an enemy",
		"role_act_ambassador": "Draw 2 cards and swap",
		"role_act_contessa": "No action on your turn",
		"role_blk_duke": "Blocks Foreign Aid",
		"role_blk_assassin": "Blocked by Contessa",
		"role_blk_captain": "Blocks Steal",
		"role_blk_ambassador": "Blocks Steal",
		"role_blk_contessa": "Blocks Assassination",
		"act_name_income": "Income",
		"act_name_foreign_aid": "Foreign Aid",
		"act_name_coup": "Coup",
		"act_name_tax": "Tax",
		"act_name_assassinate": "Assassinate",
		"act_name_steal": "Steal",
		"act_name_exchange": "Exchange",
		"player_label": "Player",
		"offline_label": "Offline",
		"act_fallback": "Action",
		"disconnected_err": "Disconnected from host.",
		"emote_bluff": "Bluff!",
		"emote_trust": "Trust?",
		"emote_nice": "Nice!",
		"emote_wait": "Wait",
		"emote_uhoh": "Uh oh",
		"emote_gg": "GG!",
		"exposed_hint": "Exposed: %s",
	},
	"id": {
		"tagline": "Gertak  •  Deduksi  •  Pemain Terakhir Menang",
		"players": "Jumlah Pemain",
		"ai_difficulty": "Kesulitan AI",
		"diff_mixed": "Campuran",
		"diff_easy": "Mudah",
		"diff_normal": "Normal",
		"diff_hard": "Sulit",
		"diff_tricky": "Licik",
		"diff_easy_ai": "AI Mudah",
		"diff_normal_ai": "AI Normal",
		"diff_hard_ai": "AI Sulit",
		"diff_tricky_ai": "AI Licik",
		"play_solo": "Main Solo",
		"multiplayer_lan": "Multiplayer LAN",
		"rules": "Aturan",
		"settings": "Pengaturan",
		"edit": "Ubah",
		"profile_edit": "Profil & Pengaturan",
		"lang_badge_en": "English",
		"lang_badge_id": "Indonesia",
		"settings_title": "Pengaturan",
		"settings_desc": "Atur bahasa, profil pemain, avatar, dan audio.",
		"language_lbl": "Bahasa",
		"player_name_lbl": "Nama Pemain",
		"player_name_ph": "Pemain",
		"avatar_lbl": "Avatar",
		"audio_lbl": "Audio",
		"music_on": "Musik: Nyala",
		"music_off": "Musik: Mati",
		"sound_on": "Suara: Nyala",
		"sound_off": "Suara: Mati",
		"done": "Selesai",
		"close": "Tutup",
		"mid_match_note": "Perubahan nama & avatar berlaku di match berikutnya.",
		"av_bard": "Penyair",
		"av_knight": "Ksatria",
		"av_merchant": "Saudagar",
		"av_alchemist": "Alkemis",
		"back": "Kembali",
		"remove": "Hapus",
		"lan_title": "Multiplayer LAN",
		"create_room": "Buat Room",
		"room_default": "Meja Permainanku",
		"host_room": "Buat Room",
		"join_room": "Gabung Room",
		"join_ip": "Gabung IP",
		"join": "Gabung",
		"avail_rooms": "Room LAN Tersedia",
		"no_rooms": "Belum ada room LAN ditemukan. Buat room atau masukkan IP.",
		"players_count": "Pemain  •  %d / 6",
		"seats_empty": "Buat room atau gabung dari sebelah kiri.\nMendukung 2–6 pemain manusia atau bot AI.",
		"start_match": "Mulai Main",
		"leave": "Keluar",
		"ready": "Siap.",
		"searching_lan": "Mencari jaringan lokal...",
		"scan_unavail": "Pindai otomatis gagal — masukkan IP manual.",
		"room_open": "Room terbuka. Tambah bot atau tunggu pemain.",
		"room_full": "Room penuh — maksimal 6 pemain.",
		"connected_wait": "Terhubung! Menunggu Host memulai match...",
		"connecting_to": "Menghubungkan ke %s:%d...",
		"failed_connect": "Gagal terhubung ke %s:%d",
		"host_port_fail": "Gagal membuat room di port %d.",
		"room_ip_fmt": "IP Room  •  %s:%d",
		"left_room": "Keluar dari meja.",
		"host_left": "Host terputus dari room LAN.",
		"bot_add_easy": "+ Bot Mudah",
		"bot_add_normal": "+ Bot Normal",
		"bot_add_hard": "+ Bot Sulit",
		"bot_add_tricky": "+ Bot Licik",
		"host_tag": "Host",
		"guest_tag": "Tamu",
		"exit": "Keluar",
		"history": "Riwayat",
		"emote": "Emote",
		"chat": "Obrolan",
		"chat_unread": "Obrolan (%d)",
		"turn_n": "Giliran %d",
		"match_ready": "Match Siap",
		"match_started": "Match dimulai",
		"treasury": "Kas",
		"deck_n": "Dek %d",
		"your_hand": "Kartu Kamu",
		"you": "Kamu",
		"coins_n": "%d Koin",
		"cancel": "Batal",
		"your_turn": "Giliranmu — Pilih Aksi",
		"waiting_for": "Menunggu %s...",
		"decl_chal": "%s klaim %s — Tantang?",
		"decl_blk": "%s klaim %s — Blok?",
		"claim_blk_chal": "%s klaim Blok — Tantang?",
		"must_lose_card": "%s harus buang 1 kartu",
		"exchanging": "%s sedang menukar kartu...",
		"wins_game": "%s memenangkan permainan!",
		"target_hint": "Tap lawan di atas untuk target %s",
		"table_chat": "Obrolan Meja",
		"chat_ph": "Ketik pesan ke meja...",
		"send": "Kirim",
		"chat_intro": "Meja siap. Gunakan Emote atau ketik di bawah.",
		"claim_history": "Riwayat Klaim",
		"dead_cards_prefix": "Kartu Mati: ",
		"dead_none": "Belum ada",
		"dead_tag": "mati",
		"no_claims": "Belum ada klaim tercatat.",
		"act_income": "Income (+1)",
		"act_foreign_aid": "Bantuan (+2)",
		"act_coup": "Kudeta (-7)",
		"act_tax": "Pajak (+3)\nDuke",
		"act_assassinate": "Bunuh (-3)\nAssassin",
		"act_steal": "Curi (+2)\nCaptain",
		"act_exchange": "Tukar\nAmbassador",
		"allow": "Izinkan",
		"accept": "Terima",
		"challenge_btn": "Tantang!",
		"challenge_title": "Tantang?",
		"challenge_block_title": "Tantang Blok?",
		"block_title": "Blok?",
		"claims_role": "%s klaim %s (%s)",
		"claims_with_target": "%s klaim %s (%s → %s)",
		"blocks_with_role": "%s blok pakai %s",
		"uses_on_you": "%s pakai %s ke KAMU",
		"seeks_aid": "%s minta Bantuan Asing",
		"lose_title": "Buang 1 Kartu",
		"lose_desc": "Tap satu kartu untuk dibuka.",
		"exchange_title": "Tukar Kartu",
		"exchange_desc": "Pilih %d kartu yang dipertahankan.",
		"selected_of": "Terpilih %d dari %d",
		"confirm": "Konfirmasi",
		"rules_title": "Cara Bermain",
		"rules_desc": "Setiap pemain mulai dengan 2 kartu tertutup dan 2 koin. Jika punya 10+ koin, Kudeta wajib.",
		"rules_sub": "Setiap klaim peran atau blok dapat Ditantang. Kalah tantangan membuka 1 kartu; biaya 3 koin Assassin kembali jika ketahuan menggertak.",
		"rules_gen": "Aksi Umum — Income +1 koin • Bantuan +2 koin (diblokir Duke) • Kudeta bayar 7 koin, tak bisa diblokir.",
		"you_win": "Kamu Menang!",
		"match_over": "Permainan Selesai",
		"won_in_turns": "%s menang dalam %d giliran.",
		"final_standings": "Peringkat Akhir",
		"play_again": "Main Lagi",
		"main_menu": "Menu Utama",
		"loading_game": "Memuat Permainan",
		"loading_match": "Memuat Match",
		"loading_shuffle": "Mengocok dek dan menyiapkan kursi...",
		"loading_tip": "Klik kartu tengah untuk lihat peran lain",
		"role_tip_duke": "Ambil 3 koin lewat Pajak dan blokir siapa pun yang minta Bantuan Asing.",
		"role_tip_assassin": "Bayar 3 koin untuk memaksa lawan membuka 1 kartu pengaruh.",
		"role_tip_captain": "Curi hingga 2 koin dari satu lawan dan blokir Pencurian.",
		"role_tip_ambassador": "Ambil 2 kartu, pertahankan yang terbaik, dan blokir Pencurian.",
		"role_tip_contessa": "Blokir Assassin yang menargetkanmu. Gertak bijak saat sisa 1 kartu.",
		"callout_income": "Income (+1)",
		"callout_aid": "Bantuan (+2)",
		"callout_tax": "Pajak (+3)  •  Duke",
		"callout_steal": "Curi (+2)",
		"callout_exchange": "Tukar  •  Ambassador",
		"callout_coup": "Kudeta!",
		"bluff_caught_hdr": "GERTAKAN KETAHUAN!",
		"claim_proven_hdr": "KLAIM TERBUKTI!",
		"spot_caught": "%s memergoki %s menggertak %s",
		"spot_proven": "%s membuka %s — tantangan gagal",
		"spot_lose_one": "%s kehilangan 1 kartu",
		"spot_block_holds": "%s kehilangan 1 kartu • Blok berhasil",
		"spot_reshuffle": "%s kehilangan 1 kartu • %s mengocok kartu baru",
		"badge_block": "Blok! (%s)",
		"badge_assassin": "Klaim Assassin!",
		"role_act_duke": "Ambil 3 koin",
		"role_act_assassin": "Bayar 3 koin untuk bunuh 1 kartu lawan",
		"role_act_captain": "Curi 2 koin dari satu lawan",
		"role_act_ambassador": "Ambil 2 kartu lalu tukar",
		"role_act_contessa": "Tidak ada aksi di giliran sendiri",
		"role_blk_duke": "Blokir Bantuan Asing",
		"role_blk_assassin": "Diblokir oleh Contessa",
		"role_blk_captain": "Blokir Pencurian",
		"role_blk_ambassador": "Blokir Pencurian",
		"role_blk_contessa": "Blokir Pembunuhan",
		"act_name_income": "Income",
		"act_name_foreign_aid": "Bantuan Asing",
		"act_name_coup": "Kudeta",
		"act_name_tax": "Pajak",
		"act_name_assassinate": "Pembunuhan",
		"act_name_steal": "Pencurian",
		"act_name_exchange": "Tukar Kartu",
		"player_label": "Pemain",
		"offline_label": "Offline",
		"act_fallback": "Aksi",
		"disconnected_err": "Terputus dari host.",
		"emote_bluff": "Gertak!",
		"emote_trust": "Yakin?",
		"emote_nice": "Mantap!",
		"emote_wait": "Tunggu",
		"emote_uhoh": "Gawat",
		"emote_gg": "GG!",
		"exposed_hint": "Terbuka: %s",
	},
}


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var loc: String = str(cfg.get_value("profile", "locale", "en"))
		_locale = loc if loc in ["en", "id"] else "en"
		var nm: String = str(cfg.get_value("profile", "player_name", "Player")).strip_edges()
		_player_name = nm if not nm.is_empty() else "Player"
		var av: String = str(cfg.get_value("profile", "avatar_key", "bard"))
		_avatar_key = av if av in MedievalTheme.HUMAN_AVATARS else "bard"
		_bgm_muted = bool(cfg.get_value("profile", "bgm_muted", false))
		_sfx_muted = bool(cfg.get_value("profile", "sfx_muted", false))


static func save_settings() -> void:
	ensure_loaded()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("profile", "locale", _locale)
	cfg.set_value("profile", "player_name", _player_name)
	cfg.set_value("profile", "avatar_key", _avatar_key)
	cfg.set_value("profile", "bgm_muted", _bgm_muted)
	cfg.set_value("profile", "sfx_muted", _sfx_muted)
	cfg.save(SETTINGS_PATH)


static func register_listener(cb: Callable) -> void:
	if not cb.is_valid():
		return
	for existing: Callable in _listeners:
		if existing == cb:
			return
	_listeners.append(cb)


static func unregister_listener(cb: Callable) -> void:
	_listeners.erase(cb)


static func _notify_listeners() -> void:
	var alive: Array[Callable] = []
	for cb: Callable in _listeners:
		if cb.is_valid():
			alive.append(cb)
	_listeners = alive
	for cb: Callable in alive:
		cb.call()


static func get_locale() -> String:
	ensure_loaded()
	return _locale


static func set_locale(next_locale: String) -> void:
	ensure_loaded()
	var clean: String = next_locale if next_locale in ["en", "id"] else "en"
	if _locale == clean:
		return
	_locale = clean
	save_settings()
	_notify_listeners()


static func get_player_name() -> String:
	ensure_loaded()
	return _player_name


static func set_player_name(raw_name: String) -> void:
	ensure_loaded()
	var clean: String = sanitize_display_name(raw_name, "Player", 16)
	if _player_name == clean:
		return
	_player_name = clean
	save_settings()
	_notify_listeners()


static func sanitize_display_name(raw_name: String, fallback: String = "Player", max_len: int = 16) -> String:
	var clean: String = raw_name.replace("\r", "").replace("\n", "").replace("\t", " ").strip_edges()
	if clean.is_empty():
		return fallback
	if clean.length() > max_len:
		return clean.substr(0, max_len)
	return clean


static func get_avatar_key() -> String:
	ensure_loaded()
	return _avatar_key


static func set_avatar_key(av_key: String) -> void:
	ensure_loaded()
	var clean: String = av_key if av_key in MedievalTheme.HUMAN_AVATARS else "bard"
	if _avatar_key == clean:
		return
	_avatar_key = clean
	save_settings()
	_notify_listeners()


static func is_bgm_muted() -> bool:
	ensure_loaded()
	return _bgm_muted


static func set_bgm_muted(muted: bool) -> void:
	ensure_loaded()
	_bgm_muted = muted
	save_settings()
	_notify_listeners()


static func is_sfx_muted() -> bool:
	ensure_loaded()
	return _sfx_muted


static func set_sfx_muted(muted: bool) -> void:
	ensure_loaded()
	_sfx_muted = muted
	save_settings()
	_notify_listeners()


static func t(key: String, args: Array = []) -> String:
	ensure_loaded()
	var dict: Dictionary = STRINGS.get(_locale, STRINGS["en"]) as Dictionary
	var raw: String = str(dict.get(key, (STRINGS["en"] as Dictionary).get(key, key)))
	if args.is_empty():
		return raw
	return raw % args


static func avatar_label(av_key: String) -> String:
	return t("av_" + av_key) if av_key in MedievalTheme.HUMAN_AVATARS else av_key.capitalize()


static func difficulty_label(personality: int) -> String:
	match personality:
		CoupTypes.BotPersonality.CAUTIOUS:
			return t("diff_easy_ai")
		CoupTypes.BotPersonality.ANALYTICAL:
			return t("diff_normal_ai")
		CoupTypes.BotPersonality.AGGRESSIVE:
			return t("diff_hard_ai")
		CoupTypes.BotPersonality.DECEPTIVE:
			return t("diff_tricky_ai")
		_:
			return t("diff_normal_ai")


static func action_name(act: int) -> String:
	match act:
		CoupTypes.ActionType.INCOME:
			return t("act_name_income")
		CoupTypes.ActionType.FOREIGN_AID:
			return t("act_name_foreign_aid")
		CoupTypes.ActionType.COUP:
			return t("act_name_coup")
		CoupTypes.ActionType.TAX:
			return t("act_name_tax")
		CoupTypes.ActionType.ASSASSINATE:
			return t("act_name_assassinate")
		CoupTypes.ActionType.STEAL:
			return t("act_name_steal")
		CoupTypes.ActionType.EXCHANGE:
			return t("act_name_exchange")
		_:
			return t("act_fallback")


static func role_action(role_id: int) -> String:
	match role_id:
		CoupTypes.Role.DUKE:
			return t("role_act_duke")
		CoupTypes.Role.ASSASSIN:
			return t("role_act_assassin")
		CoupTypes.Role.CAPTAIN:
			return t("role_act_captain")
		CoupTypes.Role.AMBASSADOR:
			return t("role_act_ambassador")
		CoupTypes.Role.CONTESSA:
			return t("role_act_contessa")
		_:
			return ""


static func role_counter(role_id: int) -> String:
	match role_id:
		CoupTypes.Role.DUKE:
			return t("role_blk_duke")
		CoupTypes.Role.ASSASSIN:
			return t("role_blk_assassin")
		CoupTypes.Role.CAPTAIN:
			return t("role_blk_captain")
		CoupTypes.Role.AMBASSADOR:
			return t("role_blk_ambassador")
		CoupTypes.Role.CONTESSA:
			return t("role_blk_contessa")
		_:
			return ""


static func format_log_summary(entry: Dictionary, name_lookup: Dictionary) -> String:
	if get_locale() == "en":
		return str(entry.get("summary", entry.get("text", "")))
	var actor_id: String = str(entry.get("actor_id", ""))
	var target_id: String = str(entry.get("target_id", ""))
	var actor_n: String = str(name_lookup.get(actor_id, actor_id))
	var target_n: String = str(name_lookup.get(target_id, target_id))
	var etype: String = str(entry.get("type", "action"))
	match etype:
		"forfeit":
			return "%s menyerah" % actor_n
		"lose_card":
			var lost_r: int = int(entry.get("role", CoupTypes.ROLE_HIDDEN))
			return "%s kehilangan %s" % [actor_n, CoupTypes.get_role_name(lost_r)]
		"block":
			var blk_r: int = int(entry.get("claimed_role", CoupTypes.ROLE_HIDDEN))
			var act: int = int(entry.get("action", -1))
			if bool(entry.get("bluff_caught", false)):
				return "%s ketahuan menggertak blok %s" % [actor_n, CoupTypes.get_role_name(blk_r)]
			if bool(entry.get("challenged", false)) and bool(entry.get("challenge_failed", false)):
				return "%s membuktikan blok %s" % [actor_n, CoupTypes.get_role_name(blk_r)]
			return "%s blok %s pakai %s" % [actor_n, action_name(act), CoupTypes.get_role_name(blk_r)]
		_:
			var act: int = int(entry.get("action", -1))
			var role: int = int(entry.get("claimed_role", CoupTypes.ROLE_HIDDEN))
			if bool(entry.get("bluff_caught", false)):
				return "%s ketahuan menggertak %s" % [actor_n, CoupTypes.get_role_name(role)]
			if bool(entry.get("challenged", false)) and bool(entry.get("challenge_failed", false)):
				return "%s membuktikan %s" % [actor_n, CoupTypes.get_role_name(role)]
			if act == CoupTypes.ActionType.INCOME:
				return "%s ambil Income, +1 koin" % actor_n
			if act == CoupTypes.ActionType.FOREIGN_AID:
				return "%s minta Bantuan Asing" % actor_n
			if act == CoupTypes.ActionType.COUP:
				return "%s melancarkan Kudeta ke %s" % [actor_n, target_n]
			if role != CoupTypes.ROLE_HIDDEN:
				var line: String = "%s klaim %s untuk %s" % [actor_n, CoupTypes.get_role_name(role), action_name(act)]
				if not target_n.is_empty():
					line += " ke %s" % target_n
				return line
			return str(entry.get("summary", entry.get("text", "")))


static func format_toast_event(ev: Dictionary, name_lookup: Dictionary) -> String:
	if get_locale() == "en":
		return str(ev.get("text", ""))
	var reason: String = str(ev.get("reason", ""))
	var actor_id: String = str(ev.get("actor_id", ""))
	var target_id: String = str(ev.get("target_id", ""))
	var actor_n: String = str(name_lookup.get(actor_id, actor_id))
	var target_n: String = str(name_lookup.get(target_id, target_id))
	match reason:
		"game_start":
			return t("match_started")
		"income":
			return "%s ambil Income, +1 koin" % actor_n
		"foreign_aid_declared":
			return "%s minta Bantuan Asing" % actor_n
		"foreign_aid":
			return "%s dapat Bantuan Asing, +2 koin" % actor_n
		"tax":
			return "%s ambil Pajak, +3 koin" % actor_n
		"coup":
			return "%s lancarkan Kudeta ke %s!" % [actor_n, target_n]
		"claim_declared":
			return "%s klaim peran ke %s" % [actor_n, target_n] if not target_n.is_empty() else "%s klaim peran!" % actor_n
		"block_declared":
			return "%s menyatakan Blok!" % actor_n
		"block_proven":
			return "%s buktikan kartu! Blok berhasil" % actor_n
		"coins_lost_blocked":
			return "Pembunuhan diblok oleh %s — 3 koin hangus" % target_n
		"action_blocked":
			return "Aksi diblok oleh %s" % actor_n
		"challenge_failed":
			return "%s buktikan kartu! %s buang 1 kartu" % [actor_n, target_n]
		"assassinate_refund":
			return "%s ketahuan menggertak Assassin — 3 koin dikembalikan" % actor_n
		"bluff_caught":
			return "%s memergoki gertakan %s!" % [actor_n, target_n]
		"block_bluff_caught":
			return "%s memergoki gertakan blok %s!" % [actor_n, target_n]
		"exchange_done":
			return "%s selesai menukar kartu" % actor_n
		"steal":
			return "%s mencuri koin dari %s" % [actor_n, target_n]
		"double_loss":
			return "%s tereliminasi ganda oleh Assassin!" % actor_n
		"eliminated":
			return "%s tereliminasi!" % actor_n
		"forfeit":
			return "%s terputus dan dinyatakan kalah!" % actor_n
		"game_over":
			return "%s memenangkan meja!" % actor_n
		_:
			return str(ev.get("text", ""))
