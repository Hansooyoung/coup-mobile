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
static var _bgm_volume: float = 1.0
static var _sfx_volume: float = 1.0
static var _haptics_enabled: bool = true
static var _games_played: int = 0
static var _games_won: int = 0
static var _listeners: Array[Callable] = []

const STRINGS: Dictionary = {
	"en": {
		"tagline": "Bluff, Steal, Survive",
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
		"play": "Play",
		"choose_mode": "Choose Mode",
		"solo_setup": "Solo Match",
		"solo_mode_btn": "Solo vs AI\nPlay with Bots",
		"lan_mode_btn": "Multiplayer\nLocal Wi-Fi",
		"play_solo": "Play Solo",
		"multiplayer_lan": "Multiplayer LAN",
		"rules": "Rules",
		"settings": "Settings",
		"edit": "Edit",
		"profile_edit": "Profile & Settings",
		"lang_badge_en": "English",
		"lang_badge_id": "Indonesia",
		"settings_title": "Settings",
		"settings_desc": "",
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
		"mid_match_note": "Applies next match.",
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
		"avail_rooms": "Available Rooms",
		"no_rooms": "No LAN rooms found.",
		"players_count": "Players (%d/6)",
		"seats_empty": "No players yet (2 to 6 players).\nCreate or join a room on the left.",
		"start_match": "Start Match",
		"leave": "Leave",
		"ready": "Ready",
		"searching_lan": "Scanning LAN rooms...",
		"scan_unavail": "Auto-scan unavailable. Enter IP manually.",
		"room_open": "Room open. Add bots or wait for players.",
		"room_full": "Room is full (max 6).",
		"connected_wait": "Connected. Waiting for host.",
		"connecting_to": "Connecting to %s:%d",
		"failed_connect": "Failed to reach %s:%d",
		"host_port_fail": "Port %d unavailable.",
		"room_ip_fmt": "IP %s:%d",
		"left_room": "Left room.",
		"host_left": "Host closed the room.",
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
		"match_ready": "Ready",
		"match_started": "Match started",
		"treasury": "Treasury",
		"deck_n": "Deck %d",
		"your_hand": "Your Hand",
		"you": "You",
		"coins_n": "%d Coins",
		"cancel": "Cancel",
		"your_turn": "Your Turn",
		"waiting_for": "Waiting for %s",
		"decl_chal": "%s claims %s. Challenge?",
		"decl_blk": "%s uses %s. Block?",
		"claim_blk_chal": "%s claims Block. Challenge?",
		"must_lose_card": "%s loses 1 card",
		"exchanging": "%s is swapping cards",
		"wins_game": "%s wins the match!",
		"target_hint": "Select Target (%s)",
		"table_chat": "Table Chat",
		"chat_ph": "Type a message",
		"send": "Send",
		"chat_intro": "Chat ready. Send an emote or message.",
		"claim_history": "Claim History",
		"dead_cards_prefix": "Exposed: ",
		"dead_none": "None",
		"dead_tag": "dead",
		"no_claims": "No claims yet.",
		"act_income": "Income (+1)",
		"act_foreign_aid": "Foreign Aid (+2)",
		"act_coup": "Coup (-7)",
		"act_tax": "Tax (+3)\nDuke",
		"act_assassinate": "Assassinate (-3)\nAssassin",
		"act_steal": "Steal (+2)\nCaptain",
		"act_exchange": "Exchange\nAmbassador",
		"allow": "Allow",
		"accept": "Accept",
		"challenge_btn": "Challenge",
		"challenge_title": "Challenge?",
		"challenge_block_title": "Challenge Block?",
		"block_title": "Block?",
		"claims_role": "%s claims %s (%s)",
		"claims_with_target": "%s claims %s (%s on %s)",
		"blocks_with_role": "%s blocks with %s",
		"uses_on_you": "%s targets you with %s",
		"seeks_aid": "%s requests Foreign Aid",
		"lose_title": "Lose 1 Card",
		"lose_desc": "Tap a card to reveal it.",
		"exchange_title": "Exchange Cards",
		"exchange_desc": "Choose %d card(s) to keep.",
		"selected_of": "Selected %d of %d",
		"confirm": "Confirm",
		"rules_title": "How to Play",
		"rules_desc": "2 hidden cards, 2 coins. Coup is mandatory at 10+ coins.",
		"rules_sub": "Any claim or block can be challenged. Losing costs 1 card.",
		"rules_gen": "Income (+1), Foreign Aid (+2, blocked by Duke), Coup (-7, unblockable)",
		"you_win": "You Win!",
		"match_over": "Match Over",
		"won_in_turns": "%s wins in %d turns",
		"final_standings": "Final Standings",
		"play_again": "Play Again",
		"main_menu": "Main Menu",
		"loading_game": "Loading Game",
		"loading_match": "Starting Match",
		"loading_shuffle": "Shuffling cards...",
		"loading_tip": "Tap the center card to view role info",
		"role_tip_duke": "Take 3 coins with Tax. Blocks Foreign Aid.",
		"role_tip_assassin": "Pay 3 coins to remove an opponent card.",
		"role_tip_captain": "Steal 2 coins. Blocks Steal.",
		"role_tip_ambassador": "Draw and swap 2 cards. Blocks Steal.",
		"role_tip_contessa": "Blocks Assassinate.",
		"callout_income": "Income (+1)",
		"callout_aid": "Foreign Aid (+2)",
		"callout_tax": "Duke: Tax (+3)",
		"callout_steal": "Steal (+2)",
		"callout_exchange": "Ambassador: Exchange",
		"callout_coup": "Coup",
		"callout_target_fmt": "%s on %s",
		"role_summary_fmt": "%s: %s, %s",
		"bluff_caught_hdr": "BLUFF CAUGHT",
		"claim_proven_hdr": "CLAIM PROVEN",
		"spot_caught": "%s caught %s bluffing %s",
		"spot_proven": "%s shows %s. Challenge failed.",
		"spot_lose_one": "%s loses 1 card",
		"spot_block_holds": "%s loses 1 card. Block holds.",
		"spot_reshuffle": "%s loses 1 card. %s swaps deck.",
		"badge_block": "Block (%s)",
		"badge_assassin": "Assassin",
		"role_act_duke": "Tax (+3 coins)",
		"role_act_assassin": "Assassinate (-3 coins)",
		"role_act_captain": "Steal (+2 coins)",
		"role_act_ambassador": "Swap 2 cards",
		"role_act_contessa": "Defense only",
		"role_blk_duke": "Blocks Foreign Aid",
		"role_blk_assassin": "Blocked by Contessa",
		"role_blk_captain": "Blocks Steal",
		"role_blk_ambassador": "Blocks Steal",
		"role_blk_contessa": "Blocks Assassinate",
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
		"your_cards_hint": "Your Hand: %s",
		"spectating_hand": "Eliminated - Spectating",
		"your_turn_forced_coup": "Your Turn (10+ coins: Coup required)",
		"career_record_fmt": "Record: %dW / %d Games (%d%%)",
		"career_record_none": "Record: No matches finished yet",
		"haptics_lbl": "Vibration",
		"haptics_on": "Haptics: On",
		"haptics_off": "Haptics: Off",
		"host_left_title": "Host Disconnected",
		"host_left_desc": "The match host left or closed the room.",
		"guide_tab_roles": "Role Sheet",
		"guide_tab_tour": "Quick Guide",
		"guide_step_fmt": "Step %d of %d",
		"guide_prev": "Back",
		"guide_next": "Next",
		"guide_s1_title": "Hidden Cards & Bluffing",
		"guide_s1_body": "Start with 2 hidden cards and 2 coins.\nYou can claim any role action, even without holding that card.",
		"guide_s2_title": "Challenge & Block",
		"guide_s2_body": "Doubt a claim? Tap Challenge. Whoever is wrong loses 1 card.\nDuke, Captain, Ambassador, and Contessa can Block incoming moves.",
		"guide_s3_title": "Coup & Victory",
		"guide_s3_body": "Pay 7 coins for Coup to eliminate 1 card directly (unblockable).\nWith 10+ coins, Coup is mandatory. Last survivor wins.",
		"err_port_unavailable": "Port %d is unavailable right now.",
		"err_connect_host": "Could not connect to %s:%d.",
		"err_conn_timeout": "Connection to host timed out or failed.",
		"err_match_in_progress": "Match already in progress.",
		"err_room_full": "Room is full.",
		"err_match_inactive": "Match is not active.",
		"err_invalid_action": "Invalid action.",
		"err_invalid_pass": "Cannot pass right now.",
		"err_invalid_challenge": "Cannot challenge right now.",
		"err_invalid_block": "Cannot block right now.",
		"err_invalid_card": "Invalid card selection.",
		"err_invalid_exchange": "Invalid exchange selection.",
	},
	"id": {
		"tagline": "Gertak, Curi, Bertahan",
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
		"play": "Main",
		"choose_mode": "Pilih Mode",
		"solo_setup": "Main Solo",
		"solo_mode_btn": "Solo vs AI\nLawan Bot",
		"lan_mode_btn": "Multiplayer\nWi-Fi Lokal",
		"play_solo": "Main Solo",
		"multiplayer_lan": "Multiplayer LAN",
		"rules": "Aturan",
		"settings": "Pengaturan",
		"edit": "Ubah",
		"profile_edit": "Profil & Pengaturan",
		"lang_badge_en": "English",
		"lang_badge_id": "Indonesia",
		"settings_title": "Pengaturan",
		"settings_desc": "",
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
		"mid_match_note": "Berlaku pada permainan berikutnya.",
		"av_bard": "Penyair",
		"av_knight": "Ksatria",
		"av_merchant": "Saudagar",
		"av_alchemist": "Alkemis",
		"back": "Kembali",
		"remove": "Hapus",
		"lan_title": "Multiplayer LAN",
		"create_room": "Buat Room",
		"room_default": "Room Permainan",
		"host_room": "Buat Room",
		"join_room": "Gabung Room",
		"join_ip": "Gabung IP",
		"join": "Gabung",
		"avail_rooms": "Daftar Room",
		"no_rooms": "Belum ada room ditemukan.",
		"players_count": "Pemain (%d/6)",
		"seats_empty": "Belum ada pemain (2 sampai 6 pemain).\nBuat atau gabung room di kiri.",
		"start_match": "Mulai Main",
		"leave": "Keluar",
		"ready": "Siap",
		"searching_lan": "Mencari room LAN...",
		"scan_unavail": "Pindai otomatis gagal. Ketik IP manual.",
		"room_open": "Room siap. Tambah bot atau tunggu pemain.",
		"room_full": "Room penuh (maks 6).",
		"connected_wait": "Terhubung. Menunggu host.",
		"connecting_to": "Menghubungkan ke %s:%d",
		"failed_connect": "Gagal ke %s:%d",
		"host_port_fail": "Port %d tidak tersedia.",
		"room_ip_fmt": "IP %s:%d",
		"left_room": "Keluar dari room.",
		"host_left": "Host menutup room.",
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
		"match_ready": "Siap Bermain",
		"match_started": "Permainan dimulai",
		"treasury": "Kas",
		"deck_n": "Dek %d",
		"your_hand": "Kartu Kamu",
		"you": "Kamu",
		"coins_n": "%d Koin",
		"cancel": "Batal",
		"your_turn": "Giliranmu",
		"waiting_for": "Giliran %s",
		"decl_chal": "%s klaim %s. Tantang?",
		"decl_blk": "%s pakai %s. Blokir?",
		"claim_blk_chal": "%s klaim Blokir. Tantang?",
		"must_lose_card": "%s buang 1 kartu",
		"exchanging": "%s menukar kartu",
		"wins_game": "%s menang!",
		"target_hint": "Pilih Target (%s)",
		"table_chat": "Obrolan Meja",
		"chat_ph": "Ketik pesan",
		"send": "Kirim",
		"chat_intro": "Obrolan siap. Kirim emote atau pesan.",
		"claim_history": "Riwayat Klaim",
		"dead_cards_prefix": "Terbuka: ",
		"dead_none": "Belum ada",
		"dead_tag": "mati",
		"no_claims": "Belum ada klaim.",
		"act_income": "Pendapatan (+1)",
		"act_foreign_aid": "Bantuan (+2)",
		"act_coup": "Kudeta (-7)",
		"act_tax": "Pajak (+3)\nDuke",
		"act_assassinate": "Bunuh (-3)\nAssassin",
		"act_steal": "Curi (+2)\nCaptain",
		"act_exchange": "Tukar\nAmbassador",
		"allow": "Izinkan",
		"accept": "Terima",
		"challenge_btn": "Tantang",
		"challenge_title": "Tantang?",
		"challenge_block_title": "Tantang Blokir?",
		"block_title": "Blokir?",
		"claims_role": "%s klaim %s (%s)",
		"claims_with_target": "%s klaim %s (%s ke %s)",
		"blocks_with_role": "%s blokir pakai %s",
		"uses_on_you": "%s menargetkan kamu dengan %s",
		"seeks_aid": "%s meminta Bantuan",
		"lose_title": "Buang 1 Kartu",
		"lose_desc": "Ketuk satu kartu untuk dibuka.",
		"exchange_title": "Tukar Kartu",
		"exchange_desc": "Pilih %d kartu yang dipertahankan.",
		"selected_of": "Terpilih %d dari %d",
		"confirm": "Konfirmasi",
		"rules_title": "Cara Bermain",
		"rules_desc": "2 kartu tertutup, 2 koin awal. Wajib Kudeta jika punya 10+ koin.",
		"rules_sub": "Klaim atau blokir bisa ditantang. Yang kalah kehilangan 1 kartu.",
		"rules_gen": "Pendapatan (+1), Bantuan (+2, blokir Duke), Kudeta (-7, tak bisa diblokir)",
		"you_win": "Kamu Menang!",
		"match_over": "Permainan Selesai",
		"won_in_turns": "%s menang dalam %d giliran",
		"final_standings": "Peringkat Akhir",
		"play_again": "Main Lagi",
		"main_menu": "Menu Utama",
		"loading_game": "Memuat Permainan",
		"loading_match": "Memulai Permainan",
		"loading_shuffle": "Mengocok kartu...",
		"loading_tip": "Ketuk kartu tengah untuk melihat info peran",
		"role_tip_duke": "Ambil 3 koin lewat Pajak. Blokir Bantuan.",
		"role_tip_assassin": "Bayar 3 koin untuk buang 1 kartu lawan.",
		"role_tip_captain": "Curi 2 koin. Blokir Pencurian.",
		"role_tip_ambassador": "Ambil dan tukar 2 kartu. Blokir Pencurian.",
		"role_tip_contessa": "Blokir Pembunuhan.",
		"callout_income": "Pendapatan (+1)",
		"callout_aid": "Bantuan (+2)",
		"callout_tax": "Duke: Pajak (+3)",
		"callout_steal": "Curi (+2)",
		"callout_exchange": "Ambassador: Tukar",
		"callout_coup": "Kudeta",
		"callout_target_fmt": "%s ke %s",
		"role_summary_fmt": "%s: %s, %s",
		"bluff_caught_hdr": "GERTAKAN KETAHUAN",
		"claim_proven_hdr": "KLAIM TERBUKTI",
		"spot_caught": "%s memergoki gertakan %s (%s)",
		"spot_proven": "%s membuktikan %s. Tantangan gagal.",
		"spot_lose_one": "%s buang 1 kartu",
		"spot_block_holds": "%s buang 1 kartu. Blokir sah.",
		"spot_reshuffle": "%s buang 1 kartu. %s tukar kartu.",
		"badge_block": "Blokir (%s)",
		"badge_assassin": "Assassin",
		"role_act_duke": "Pajak (+3 koin)",
		"role_act_assassin": "Bunuh (-3 koin)",
		"role_act_captain": "Curi (+2 koin)",
		"role_act_ambassador": "Tukar 2 kartu",
		"role_act_contessa": "Hanya bertahan",
		"role_blk_duke": "Blokir Bantuan",
		"role_blk_assassin": "Diblokir Contessa",
		"role_blk_captain": "Blokir Pencurian",
		"role_blk_ambassador": "Blokir Pencurian",
		"role_blk_contessa": "Blokir Pembunuhan",
		"act_name_income": "Pendapatan",
		"act_name_foreign_aid": "Bantuan",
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
		"your_cards_hint": "Kartumu: %s",
		"spectating_hand": "Gugur - Menonton",
		"your_turn_forced_coup": "Giliranmu (10+ koin: Wajib Kudeta)",
		"career_record_fmt": "Rekor: %d Menang / %d Main (%d%%)",
		"career_record_none": "Rekor: Belum ada permainan selesai",
		"haptics_lbl": "Getaran",
		"haptics_on": "Getar: Nyala",
		"haptics_off": "Getar: Mati",
		"host_left_title": "Host Terputus",
		"host_left_desc": "Host keluar dari permainan atau menutup room.",
		"guide_tab_roles": "Daftar Peran",
		"guide_tab_tour": "Panduan Cepat",
		"guide_step_fmt": "Langkah %d dari %d",
		"guide_prev": "Sebelumnya",
		"guide_next": "Lanjut",
		"guide_s1_title": "Kartu Rahasia & Gertakan",
		"guide_s1_body": "Kamu mulai dengan 2 kartu tertutup dan 2 koin.\nKamu bebas mengklaim aksi peran apa pun, meski tidak punya kartunya.",
		"guide_s2_title": "Tantang & Blokir",
		"guide_s2_body": "Ragu sama klaim lawan? Ketuk Tantang. Pihak yang salah kehilangan 1 kartu.\nDuke, Captain, Ambassador, dan Contessa bisa dipakai untuk Blokir.",
		"guide_s3_title": "Kudeta & Kemenangan",
		"guide_s3_body": "Bayar 7 koin untuk Kudeta dan buang 1 kartu lawan (tak bisa diblokir).\nJika punya 10+ koin, Kudeta wajib dipilih. Pemain terakhir yang bertahan menang.",
		"err_port_unavailable": "Port %d sedang tidak tersedia.",
		"err_connect_host": "Gagal terhubung ke %s:%d.",
		"err_conn_timeout": "Koneksi ke host habis waktu atau gagal.",
		"err_match_in_progress": "Permainan sedang berlangsung.",
		"err_room_full": "Room sudah penuh.",
		"err_match_inactive": "Permainan sedang tidak aktif.",
		"err_invalid_action": "Aksi tidak valid.",
		"err_invalid_pass": "Tidak bisa lewat saat ini.",
		"err_invalid_challenge": "Tidak bisa menantang saat ini.",
		"err_invalid_block": "Tidak bisa memblokir saat ini.",
		"err_invalid_card": "Pilihan kartu tidak valid.",
		"err_invalid_exchange": "Pilihan tukar kartu tidak valid.",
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
		_bgm_volume = clampf(float(cfg.get_value("profile", "bgm_volume", 1.0)), 0.0, 1.0)
		_sfx_volume = clampf(float(cfg.get_value("profile", "sfx_volume", 1.0)), 0.0, 1.0)
		_haptics_enabled = bool(cfg.get_value("profile", "haptics_enabled", true))
		_games_played = maxi(0, int(cfg.get_value("stats", "games_played", 0)))
		_games_won = clampi(int(cfg.get_value("stats", "games_won", 0)), 0, _games_played)


static func save_settings() -> void:
	ensure_loaded()
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("profile", "locale", _locale)
	cfg.set_value("profile", "player_name", _player_name)
	cfg.set_value("profile", "avatar_key", _avatar_key)
	cfg.set_value("profile", "bgm_muted", _bgm_muted)
	cfg.set_value("profile", "sfx_muted", _sfx_muted)
	cfg.set_value("profile", "bgm_volume", _bgm_volume)
	cfg.set_value("profile", "sfx_volume", _sfx_volume)
	cfg.set_value("profile", "haptics_enabled", _haptics_enabled)
	cfg.set_value("stats", "games_played", _games_played)
	cfg.set_value("stats", "games_won", _games_won)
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


static func get_bgm_volume() -> float:
	ensure_loaded()
	return _bgm_volume


static func set_bgm_volume(vol: float, persist: bool = true) -> void:
	ensure_loaded()
	_bgm_volume = clampf(vol, 0.0, 1.0)
	if persist:
		save_settings()
		_notify_listeners()


static func get_sfx_volume() -> float:
	ensure_loaded()
	return _sfx_volume


static func set_sfx_volume(vol: float, persist: bool = true) -> void:
	ensure_loaded()
	_sfx_volume = clampf(vol, 0.0, 1.0)
	if persist:
		save_settings()
		_notify_listeners()


static func is_haptics_enabled() -> bool:
	ensure_loaded()
	return _haptics_enabled


static func set_haptics_enabled(enabled: bool) -> void:
	ensure_loaded()
	_haptics_enabled = enabled
	save_settings()
	_notify_listeners()


static func record_match_result(did_win: bool) -> void:
	ensure_loaded()
	_games_played += 1
	if did_win:
		_games_won += 1
	save_settings()


static func get_games_played() -> int:
	ensure_loaded()
	return _games_played


static func get_games_won() -> int:
	ensure_loaded()
	return _games_won


static func format_career_record() -> String:
	ensure_loaded()
	if _games_played <= 0:
		return t("career_record_none")
	var pct: int = roundi((float(_games_won) / float(_games_played)) * 100.0)
	return t("career_record_fmt", [_games_won, _games_played, pct])


static func localize_error(raw: String) -> String:
	ensure_loaded()
	var clean: String = raw.strip_edges()
	if clean.is_empty():
		return ""
	if clean.begins_with("k:"):
		var key: String = clean.substr(2)
		return t(key)
	var direct_map: Dictionary = {
		"Match already in progress": "err_match_in_progress",
		"Match already in progress.": "err_match_in_progress",
		"Room is full": "err_room_full",
		"Room is full.": "err_room_full",
		"Match is not active": "err_match_inactive",
		"Invalid action": "err_invalid_action",
		"Invalid pass": "err_invalid_pass",
		"Invalid challenge": "err_invalid_challenge",
		"Invalid block": "err_invalid_block",
		"Invalid card selection": "err_invalid_card",
		"Invalid exchange": "err_invalid_exchange",
		"Cannot pass right now": "err_invalid_pass",
		"Connection to host timed out or failed": "err_conn_timeout",
	}
	if direct_map.has(clean):
		return t(str(direct_map[clean]))
	if _locale == "en":
		return clean
	var id_exact: Dictionary = {
		"Wait for your turn": "Tunggu giliranmu.",
		"Eliminated player cannot act": "Pemain yang sudah gugur tidak bisa beraksi.",
		"Player is no longer at the table": "Pemain sudah tidak ada di meja.",
		"Invalid action selected": "Aksi yang dipilih tidak valid.",
		"You must Coup when holding 10 or more coins": "Wajib Kudeta saat punya 10 koin atau lebih.",
		"Selected opponent is already eliminated": "Lawan yang dipilih sudah gugur.",
		"Target has no coins to steal": "Target tidak punya koin untuk dicuri.",
		"You cannot respond right now": "Kamu tidak bisa merespons saat ini.",
		"Already responded": "Sudah merespons.",
		"Nothing to challenge right now": "Tidak ada klaim untuk ditantang saat ini.",
		"You cannot challenge right now": "Kamu tidak bisa menantang saat ini.",
		"Cannot block right now": "Tidak bisa memblokir saat ini.",
		"You cannot block this action": "Kamu tidak bisa memblokir aksi ini.",
		"Not choosing a card to lose right now": "Sedang tidak dalam tahap membuang kartu.",
		"Wait for the other player to choose": "Tunggu pemain lain memilih.",
		"Player not found": "Pemain tidak ditemukan.",
		"Invalid card selected": "Kartu yang dipilih tidak valid.",
		"That card is already revealed": "Kartu itu sudah terbuka.",
		"Not exchanging cards right now": "Sedang tidak dalam tahap tukar kartu.",
		"Only the active player can confirm Exchange": "Hanya pemain aktif yang bisa mengonfirmasi Tukar Kartu.",
		"Player is unavailable": "Pemain tidak tersedia.",
		"Selected card is unavailable": "Kartu yang dipilih tidak tersedia.",
		"Select distinct cards": "Pilih kartu yang berbeda.",
		"Player is already eliminated": "Pemain sudah tereliminasi.",
		"Every player must have a non-empty id": "Setiap pemain harus memiliki ID yang valid.",
	}
	if id_exact.has(clean):
		return str(id_exact[clean])
	if clean.begins_with("Not enough coins for "):
		return "Koin tidak cukup untuk %s." % clean.substr(21)
	if clean.begins_with("Choose a valid opponent for "):
		return "Pilih lawan yang valid untuk %s." % clean.substr(28)
	if clean.begins_with("Wait for the current step ("):
		return "Tunggu langkah saat ini selesai."
	if clean.begins_with("Select ") and clean.ends_with(" to keep"):
		var count_str: String = clean.substr(7, 1)
		return "Pilih %s kartu untuk dipertahankan." % count_str
	if clean.contains(" cannot block "):
		return "Peran tersebut tidak dapat memblokir aksi ini."
	return clean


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
				return "%s ketahuan gertak blokir %s" % [actor_n, CoupTypes.get_role_name(blk_r)]
			if bool(entry.get("challenged", false)) and bool(entry.get("challenge_failed", false)):
				return "%s membuktikan blokir %s" % [actor_n, CoupTypes.get_role_name(blk_r)]
			return "%s blokir %s pakai %s" % [actor_n, action_name(act), CoupTypes.get_role_name(blk_r)]
		_:
			var act: int = int(entry.get("action", -1))
			var role: int = int(entry.get("claimed_role", CoupTypes.ROLE_HIDDEN))
			if bool(entry.get("bluff_caught", false)):
				return "%s ketahuan menggertak %s" % [actor_n, CoupTypes.get_role_name(role)]
			if bool(entry.get("challenged", false)) and bool(entry.get("challenge_failed", false)):
				return "%s membuktikan %s" % [actor_n, CoupTypes.get_role_name(role)]
			if act == CoupTypes.ActionType.INCOME:
				return "%s ambil Pendapatan (+1 koin)" % actor_n
			if act == CoupTypes.ActionType.FOREIGN_AID:
				return "%s meminta Bantuan" % actor_n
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
			return "%s ambil Pendapatan (+1 koin)" % actor_n
		"foreign_aid_declared":
			return "%s meminta Bantuan" % actor_n
		"foreign_aid":
			return "%s dapat Bantuan (+2 koin)" % actor_n
		"tax":
			return "%s ambil Pajak (+3 koin)" % actor_n
		"coup":
			return "%s lancarkan Kudeta ke %s" % [actor_n, target_n]
		"claim_declared":
			return "%s klaim peran ke %s" % [actor_n, target_n] if not target_n.is_empty() else "%s klaim peran" % actor_n
		"block_declared":
			return "%s menyatakan Blokir" % actor_n
		"block_proven":
			return "%s buktikan kartu, blokir sah" % actor_n
		"coins_lost_blocked":
			return "Pembunuhan diblokir %s, 3 koin hangus" % target_n
		"action_blocked":
			return "Aksi diblokir oleh %s" % actor_n
		"challenge_failed":
			return "%s buktikan kartu, %s buang 1 kartu" % [actor_n, target_n]
		"assassinate_refund":
			return "%s ketahuan gertak Assassin, 3 koin kembali" % actor_n
		"bluff_caught":
			return "%s bongkar gertakan %s" % [actor_n, target_n]
		"block_bluff_caught":
			return "%s bongkar blokir palsu %s" % [actor_n, target_n]
		"exchange_done":
			return "%s selesai menukar kartu" % actor_n
		"steal":
			return "%s mencuri koin dari %s" % [actor_n, target_n]
		"double_loss":
			return "%s langsung kalah oleh Assassin!" % actor_n
		"eliminated":
			return "%s tereliminasi" % actor_n
		"forfeit":
			return "%s terputus dan kalah" % actor_n
		"game_over":
			return "%s menang!" % actor_n
		_:
			return str(ev.get("text", ""))
