# 02. Pengumpulan Data & Referensi Open-Source GitHub (Coup)

Seluruh repositori di bawah ini diverifikasi langsung melalui GitHub API (`gh`) pada **2026-11-26**, termasuk struktur file, arsitektur state machine, strategi bot, dan model jaringannya.

---

## 1. Ringkasan Repositori Referensi Utama

| Repositori | Stars | Stack Utama | Fokus & Nilai Referensi Utama |
| :--- | :---: | :--- | :--- |
| **[octachrome/treason](https://github.com/octachrome/treason)** | 141 | Node.js | Implementasi Coup kanonik tertua; menyimpan database publik **689.542 pertandingan manusia** dalam format event-sourced biner untuk riset win-rate & bluffing |
| **[dominikwilkowski/coup](https://github.com/dominikwilkowski/coup)** | 22 | Rust | Engine aturan Coup + arsitektur trait **`BotInterface`** (`src/bot.rs`) untuk membuat dan mengadu berbagai bot (`HonestBot`, `RandomBot`, `StaticBot`) dalam simulasi massal |
| **[8tp/Coup](https://github.com/8tp/Coup)** | 7 | TypeScript, Next.js, Socket.IO | Referensi paling lengkap secara dokumentasi & engineering: `PRD.md`, `BOT-STRATEGY.md` (kalibrasi 689k game Treason), `ART-DIRECTION.md`, 7 kepribadian bot, engine server-authoritative |
| **[mattwells19/Cooped-Up](https://github.com/mattwells19/Cooped-Up)** | 7 | TypeScript, React, Express, Socket.IO | Pemisahan bersih `server/src/rooms.ts`, `socket.ts`, `types.ts` untuk room lobby & sinkronisasi real-time |
| **[mirzakhalov/coup-ai](https://github.com/mirzakhalov/coup-ai)** | 6 | Python | Pemodelan ruang aksi & observasi Coup sebagai lingkungan Reinforcement Learning / imperfect-information game |
| **[abhaybd/Influence](https://github.com/abhaybd/Influence)** | 4 | Java + ReactJS | Contoh kloning Coup dengan backend Java berorientasi objek + frontend React |
| **[JoaoVictor-C/Coup-Online](https://github.com/JoaoVictor-C/Coup-Online)** | 2 | C# ASP.NET Core SignalR + React TS | Lobby room dengan pengisian slot kosong otomatis memakai **AI bot terintegrasi server** |
| **[quietmint/bga-coupcitystate](https://github.com/quietmint/bga-coupcitystate)** | 2 | PHP / JS (Board Game Arena) | Formalisasi FSM ala BGA (`states.inc.php`) dengan pemisahan state `activeplayer`, `multipleactiveplayer`, dan `game` |
| **[hangyulkimmy/coup-online](https://github.com/hangyulkimmy/coup-online)** | 0 | JavaScript (Node + Socket.IO) | Contoh paling ringkas & mudah dibaca: seluruh mesin status Coup berada di 1 file murni `game.js` tanpa ketergantungan framework jaringan |
| **[homeo26/coup-game](https://github.com/homeo26/coup-game)** | 0 | TypeScript, React Native (Expo), Firestore | Referensi **mobile-first** (Android/iOS): dokumentasi spesifikasi lengkap `GAME.md`, mode offline vs bot, room code 4 huruf, tracking statistik pasca-match |

---

## 2. Pelajaran Teknis Kritis dari Kode Referensi

### A. Pemisahan Mesin Status Murni dari Jaringan (`hangyulkimmy/coup-online`, `8tp/Coup`, `homeo26/coup-game`)
Semua implementasi yang stabil memisahkan **Engine State Machine** menjadi modul murni tanpa dependency UI atau Socket/HTTP:
- `hangyulkimmy/coup-online` (`game.js`) mendefinisikan deklarasi aturan secara data-driven lewat tabel `ACTIONS`:
  - `income`: `targeted: false, challengeable: false, blockable: false`
  - `foreign_aid`: `targeted: false, challengeable: false, blockable: true, blockedBy: ['Duke']`
  - `coup`: `targeted: true, challengeable: false, blockable: false, cost: 7`
  - `tax`: `targeted: false, challengeable: true, blockable: false, character: 'Duke'`
  - `assassinate`: `targeted: true, challengeable: true, blockable: true, character: 'Assassin', blockedBy: ['Contessa'], cost: 3`
  - `steal`: `targeted: true, challengeable: true, blockable: true, character: 'Captain', blockedBy: ['Captain', 'Ambassador']`
  - `exchange`: `targeted: false, challengeable: true, blockable: false, character: 'Ambassador'`
- `homeo26/coup-game` (`GAME.md`) merumuskan struktur state serializable yang sangat bersih untuk mobile:
  - Phase enum eksplisit: `action | action_challenge | block | block_challenge | lose_card | exchange | game_over`
  - `lossQueue`: antrean pemain yang wajib membuang kartu pengaruh (menangani kasus *double loss* ketika target Assassin menantang lalu kalah!).
  - `stats` per pemain diakumulasi langsung oleh reducer (bukan dihitung dari log yang di-cap), agar ringkasan akhir pertandingan akurat.

### B. Kontrak Interface Bot (`dominikwilkowski/coup` & `8tp/Coup`)
Di `dominikwilkowski/coup` (`src/bot.rs`), bot hanya menerima `Context` yang telah disanitasi (kartu diri sendiri, koin semua pemain, jumlah kartu hidup lawan, `discard_pile`, dan `history`) dan hanya mengeksekusi 4 keputusan utama:
1. Memilih aksi giliran (`on_turn`, atau wajib Coup jika koin >= 10)
2. Keputusan menantang klaim (`challenge`)
3. Keputusan memblokir aksi (`block`)
4. Memilih kartu yang dikorbankan saat kehilangan pengaruh atau saat `Exchange`

Di `8tp/Coup`, bot menggunakan **API `GameEngine` yang persis sama dengan pemain manusia**, sehingga tidak pernah "curang" mengintip kartu tersembunyi lawan.

### C. Temuan Empiris Strategi Bot dari 689.542 Game Nyata (`8tp/Coup/docs/BOT-STRATEGY.md` × `octachrome/treason`)
Riset kuantitatif `8tp/Coup` membongkar kesalahpahaman klasik saat membuat AI Coup:
1. **Bot naif terlalu sering menggertak (bluff)**:
   - Bot awal menggertak ~35% dari total aksi, padahal pemenang di dataset Treason hanya menggertak **~12%** (Tax bluff 15%, Steal bluff 9%, Assassinate bluff 13%).
2. **Mitos blokir Contessa**:
   - Banyak developer memprogram bot agar selalu menggertak Contessa saat di-Assassinate ("toh tidak ada ruginya"). Faktanya di Treason, saat pemenang memblokir Assassinate dengan Contessa, **~96% mereka benar-benar memegang kartu Contessa** (hanya ~20% kasus yang diblokir secara keseluruhan jika dihitung dengan yang tidak memegang).
3. **Menantang secara selektif (Card Counting)**:
   - Pemenang hanya menantang pada **~5–8%** klaim, namun akurasi suksesnya mencapai **~76%** karena menghitung kartu yang sudah terbuka (*revealed*) + kartu di tangan sendiri.
4. **Bluff Persistence & Burnt Characters**:
   - Jika bot berhasil menggertak suatu peran tanpa ditantang (mis. Duke), pemenang di Treason mempertahankan identitas gertakan tersebut pada giliran berikutnya (**~52% persistensi Duke**), bukan berganti-ganti peran secara acak. Sebaliknya, karakter yang pernah tertangkap basah menggertak (*burnt*) tidak akan digertak lagi.
5. **Dominasi Endgame 1v1 & 3P1L**:
   - Di fase 1v1, **Captain (Steal)** sangat kuat karena selisih ayunan 4 koin (+2 sendiri, -2 lawan), sementara `Contessa` nilainya turun karena tidak memberi aksi ofensif.
   - Pada situasi **3-Player-1-Life (3P1L)**, pemain dengan koin terbanyak menjadi target utama, sehingga pemain lain sering bermain lebih hati-hati (termasuk Foreign Aid ~18.9% bagi non-leader).
