# 03. Blueprint Aturan Coup, State Machine, Bot AI & LAN 1-Jaringan

Dokumen ini menjadi kontrak teknis implementasi modul `coup_engine`, `coup_bot`, dan `coup_lan` untuk proyek Coup Mobile.

---

## 1. Spesifikasi Aturan Resmi & Edge Cases (2–6 Pemain)

### Komponen & Setup
- **Dek Court**: 15 kartu (3× Duke, 3× Assassin, 3× Captain, 3× Ambassador, 3× Contessa).
- **Deal awal**: Setiap pemain menerima **2 kartu pengaruh tertutup** (*face-down*). Sisa kartu diacak ke dek Court.
- **Koin awal**: Setiap pemain mulai dengan **2 koin** (khusus mode **2 pemain**, pemain pertama di kursi 0 hanya mendapat **1 koin** sesuai aturan resmi).

### Matriks Aksi, Biaya, Klaim & Kontra-Aksi

| Aksi | Kategori | Biaya | Target | Klaim Karakter | Bisa Ditantang? | Bisa Diblokir Oleh |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Income** | Umum | 0 | Tidak | — | Tidak | Tidak |
| **Foreign Aid** | Umum | 0 | Tidak | — | Tidak | **Duke** (siapa saja yang masih hidup) |
| **Coup** | Umum *(wajib jika koin ≥ 10)* | 7 | Ya | — | Tidak | Tidak |
| **Tax** | Karakter | 0 | Tidak | **Duke** | Ya (semua non-aktor) | Tidak |
| **Assassinate** | Karakter | 3 | Ya | **Assassin** | Ya (semua non-aktor) | **Contessa** (hanya target) |
| **Steal** | Karakter | 0 | Ya *(target punya ≥1 koin)* | **Captain** | Ya (semua non-aktor) | **Captain** / **Ambassador** (hanya target) |
| **Exchange** | Karakter | 0 | Tidak | **Ambassador** | Ya (semua non-aktor) | Tidak |

### Aturan Edge-Case Wajib (Sering Salah di Implementasi Amatir)
1. **Pengembalian Biaya vs Biaya Hangus pada Assassin**:
   - Jika aksi **Assassinate** *ditantang* dan terbukti bluff → aksi batal, **3 koin dikembalikan (refund)** ke pelaku, pelaku kehilangan 1 pengaruh.
   - Jika aksi **Assassinate** *tidak ditantang* (atau tantangannya gagal) lalu **diblokir Contessa** dan blok berhasil → aksi gagal, tetapi **3 koin tetap hangus**.
2. **Bukti Tantangan Jujur (Prove & Reshuffle)**:
   - Pemain yang ditantang dan **benar-benar memiliki** kartu yang diklaim: memperlihatkan kartu itu ke semua pemain, penantang kehilangan 1 pengaruh, lalu kartu bukti tersebut **dikembalikan ke dek Court, dikocok ulang, dan diganti 1 kartu baru acak** agar informasi tangan tidak bocor permanen.
3. **Double Loss pada Assassinate**:
   - Jika target **Assassinate** menantang pelaku dan **kalah** (pelaku benar memegang Assassin): target kehilangan 1 kartu akibat kalah tantangan, **lalu** jika masih punya kartu ke-2 (dan tidak memblokir), target langsung kehilangan kartu ke-2 akibat Assassinate dalam giliran yang sama.
4. **Auto-Loss saat Tersisa 1 Kartu**:
   - Jika pemain hanya memiliki 1 kartu tertutup saat terkena `lose_card`, kartu tersebut otomatis terbuka tanpa perlu prompt pemilihan.
5. **Forfeit / Putus Koneksi Permanen**:
   - Pemain yang keluar di tengah game langsung membuka seluruh kartunya, masuk urutan eliminasi, dan jendela respon (`passed`) yang sedang menunggunya dievaluasi ulang agar meja tidak macet.

---

## 2. Arsitektur State Machine (`GameEngine`)

Mengadopsi pola **Pure Reducer / Hierarchical FSM** yang terpisah total dari layer UI dan transport jaringan (kompatibel baik untuk **GDScript (`RefCounted`)** di Godot 4 maupun **Dart (`sealed class`)** di Flutter):

```text
Phase Enum:
  lobby -> action -> action_challenge -> block -> block_challenge -> lose_card -> exchange -> game_over
```

### Struktur State Inti (Serializable JSON)
- `players`: `[{ id, name, seatIndex, isBot, botPersonality, coins, cards: [{ role, revealed }], connected }]`
- `deck`: `List<Role>` *(HANYA disimpan di Host/Engine, tidak pernah diserialisasi ke client)*
- `turnIndex`: indeks pemain aktif saat ini
- `phase`: fase FSM aktif
- `pending`: `{ action, actorId, targetId?, claimedRole?, block?: { blockerId, role }, passedIds: Set<String>, drawnCards?: List<Role>, resumePhase? }`
- `lossQueue`: `List<String>` *(menangani urutan korban `lose_card`, termasuk kasus double loss)*
- `eliminatedOrder`: `List<String>` *(mencatat urutan gugur untuk peringkat akhir 1..N)*
- `turnDeadlineMs`: batas waktu respon (0 jika timer dimatikan untuk mode santai)
- `stats` & `actionLog`: statistik per pemain & riwayat aksi (untuk HUD ticker dan Bot Card Counting)

### Sanitasi State untuk Anti-Cheat (`sanitizeFor(viewerId)`)
Setiap pengiriman state melalui LAN atau ke Bot AI wajib melewati fungsi proyeksi:
- Untuk kartu `revealed == true`: `role` dikirim terbuka ke semua pemain.
- Untuk kartu `revealed == false`:
  - Jika pemiliknya == `viewerId`: `role` dikirim asli.
  - Jika pemiliknya != `viewerId`: `role` diganti `null` / `Role.hidden`!
- `deck` hanya dikirim sebagai integer `deckCount`.

---

## 3. Arsitektur Bot AI (Treason-Calibrated Heuristic Engine)

Mengadopsi arsitektur `BotInterface` (`dominikwilkowski/coup`) + tuning berbasis 689.542 game dari `8tp/Coup`:

1. **Card Counting Deterministik**:
   - Menghitung total kemunculan tiap karakter (`max 3`) dari: `kartu di tangan bot` + `semua kartu revealed di meja`.
   - Jika total kartu karakter `X` yang terlihat bot sudah **= 3**, peluang klaim `X` oleh lawan adalah **0%** → Bot menantang dengan probabilitas **100%**.
2. **Bluff Persistence Memory**:
   - Bot memindai `actionLog` untuk mencatat:
     - `establishedBluffRole`: peran yang pernah digertak bot dan lolos tanpa ditantang → diberi bobot **~3.5×** untuk dipakai ulang agar perilaku bot terasa konsisten seperti manusia.
     - `burntRoles`: peran yang pernah tertangkap basah saat bot menggertak → diblokir (`weight = 0`) agar tidak mengulang gertakan yang sudah terbaca meja.
3. **Kalibrasi Kepribadian Bot** (disediakan minimal 4 preset):
   - **Analytical (Balanced/Optimal)**: bluff jarang (~12–15%), challenge selektif berbasis hitungan kartu (~5–8% base, naik tajam jika memegang 1–2 salinan kartu klaim), jujur saat blokir Contessa (~75–85% hanya jika pegang kartu), fokus Steal/Tax di 1v1.
   - **Aggressive**: suka mengincar pemimpin koin dengan Assassinate/Coup, challenge rate lebih tinggi.
   - **Deceptive**: frekuensi bluff lebih tinggi dengan persistensi karakter kuat, jarang menantang lawan.
   - **Cautious**: bermain aman lewat Income/Tax/Exchange, hanya menantang jika bukti kartu sangat kuat.
4. **Natural Pacing**:
   - Bot memakai delay acak singkat (`700 ms – 1600 ms`) pada mode visual UI agar terasa manusiawi, tetapi memiliki mode **headless sync (`delay = 0`)** untuk menjalankan **10.000 simulasi tes otomatis** secara headless (`--headless` di Godot atau `dart test` di Flutter).

---

## 4. Arsitektur Multiplayer 1 Jaringan (Zero-Internet LAN)

Dirancang agar pemain cukup menyambungkan HP ke **Wi-Fi yang sama** atau **Hotspot dari salah satu HP** tanpa kuota internet:

```text
[HP Host]                                    [HP Client 1..5]
  ├── CoupGameEngine (Authoritative)           ├── UI State Mirror (Sanitized)
  ├── LAN Server (Godot ENet / Dart WebSocket) ├── LAN Client (ENetPeer / WebSocket)
  ├── UDP Discovery Responder          <-----> ├── UDP Broadcast Listener
  └── Opsional: Slot Bot AI pengisi kursi      └── Fallback: Input Kode/IP atau Scan QR
```

### Mapping Implementasi per Engine
- **Jalur Godot 4**: Host memanggil `ENetMultiplayerPeer.create_server(port, 6)` + `PacketPeerUDP` broadcast ping, mengirim state ter-sanitasi per peer via `rpc_id(peer_id, sanitized_dict)`. Wajib mengaktifkan izin `INTERNET`, `ACCESS_NETWORK_STATE`, dan `CHANGE_WIFI_MULTICAST_STATE` di preset export Android.
- **Jalur Flutter**: Host mengikat `HttpServer.bind(InternetAddress.anyIPv4, 8765)` (`WebSocketTransformer`) + `RawDatagramSocket` UDP port `8766` (atau `bonsoir` mDNS).

### Alur Koneksi Tahan Banting
1. **Host Room**:
   - HP Host membuka server lokal dan responder UDP broadcast yang membalas paket `COUP_DISCOVER` dengan payload JSON: `{ roomName, hostName, playersCount, maxPlayers, port, roomPin }`.
   - Host juga menampilkan **IP Lokal + Port + QR Code** di layar lobby sebagai fallback instan apabila router/hotspot mengaktifkan *AP Isolation* atau memblokir multicast/broadcast UDP.
2. **Protokol Pesan (JSON / Dictionary)**:
   - Client → Host: `HELLO { name, sessionToken }`, `INTENT_DECLARE { action, targetId }`, `INTENT_PASS`, `INTENT_CHALLENGE`, `INTENT_BLOCK { role }`, `INTENT_LOSE_CARD { cardIndex }`, `INTENT_EXCHANGE { keepIndices }`.
   - Host → Client (ter-sanitasi per penerima): `STATE_SYNC { state, stateVersion }`, `EVENT_BANNER { text, actorId }`, `ERROR { reason }`.
3. **Reconnect & Stability**:
   - Setiap client mendapat `sessionToken` saat bergabung pertama kali. Jika layar client sempat terkunci atau koneksi Wi-Fi berkedip, client menyambung ulang dengan `sessionToken` yang sama dan langsung menerima `STATE_SYNC` terbaru tanpa kehilangan giliran.
   - Di Android, Host menggunakan *Wakelock* / *Foreground Notification* ringan agar OS tidak mematikan socket server saat match berlangsung.
