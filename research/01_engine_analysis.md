# 01. Analisa Game Engine untuk Coup Mobile (Objektif: Pengembangan & Hasil Aplikasi)

Analisa ini menilai kandidat engine murni berdasarkan **kualitas pengalaman pengembangan (*development experience*)** dan **kualitas hasil aplikasi mobile (*runtime feel, performa, ukuran APK, dan keandalan LAN 1 jaringan*)**—tanpa bias terhadap SDK apa yang kebetulan sudah terpasang saat ini.

---

## 1. Kebutuhan Nyata Game Kartu Coup Mobile

Sebelum menilai engine, kebutuhan teknis Coup harus jadi tolok ukur objektif:

1. **Tahap Pengembangan (Dev Experience)**:
   - Tata letak UI kompleks tapi harus rapi di semua rasio layar HP (kursi 2–6 pemain melingkar, kipas kartu di tangan, popup *Challenge / Block* berbatas waktu, log riwayat, panel lobby LAN).
   - Animasi & *game feel*: *card dealing*, *3D flip*, *coin flight*, *shake/hit-stop* saat Coup/Assassinate, shader kartu tereliminasi, serta variasi audio SFX.
   - Integrasi mulus dengan aset orisinal **VectorCraft** (`.svg` dan `@2x` `.png`).
   - Kemudahan menulis **State Machine murni + Bot AI** dan mengetes ribuan simulasi game secara *headless* (tanpa harus membuka emulator setiap ubah logika).
   - Kemudahan membangun **LAN 1 jaringan (HP-ke-HP tanpa server internet)** dengan auto-discovery di Wi-Fi/Hotspot yang sama.

2. **Hasil Aplikasi Mobile (Final Product)**:
   - **60–120 FPS konsisten** tanpa *micro-stutter* / GC spike saat animasi kartu & dialog muncul mendadak.
   - **Ukuran APK rilis ramping** (~15–35 MB per arsitektur `arm64-v8a`) agar gampang dibagikan ke HP teman saat main bareng di 1 jaringan.
   - **Hemat baterai & stabil** saat salah satu HP menjadi Host server LAN selama 15–30 menit pertandingan.
   - **Tajam secara visual** di layar ber-DPI tinggi maupun HP kelas menengah/entry-level.

---

## 2. Matriks Perbandingan Engine (6 Kandidat Utama)

| Kandidat Engine | Tahap Pengembangan: UI & Animasi Kartu | Tahap Pengembangan: Logika, Bot & Testing | LAN 1 Jaringan (HP-ke-HP Tanpa PC) | Hasil Aplikasi: Game Feel, Shader & Audio | Hasil Aplikasi: Performa & Ukuran APK (`arm64`) |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Godot 4.x (GDScript / C#)** | **Sangat kuat** — Sistem `Control` node (`HBox`, `Grid`, `Anchor`, `Theme`) + Scene Visual Editor + `Tween` & Shader Editor live | **Sangat bagus** — `RefCounted`/Resource murni + headless test (`--headless`) bisa simulasi cepat tanpa editor | **Terbaik (Native Game Netcode)** — `ENetMultiplayerPeer` + `@rpc` server-authoritative + `PacketPeerUDP` broadcast bawaan | **Terbaik untuk rasa game** — Shader `canvas_item` (foil/dissolve), particle GPU 2D, audio bus + pitch variation bawaan | **Sangat baik** — 60–120 FPS halus, nol GC stall (GDScript ref-counted), APK `arm64-v8a` ~20–35 MB (SVG di-rasterize saat import) |
| **Flutter + Dart 3** *(+ `Flame` opsional)* | **Terbaik untuk UI/Layout** — Flex/Stack/SafeArea bawaan, Hot Reload sub-detik; animasi kartu via `AnimationController` (atau `Flame` untuk partikel kanvas) | **Terbaik untuk test murni** — Pure Dart engine + `dart test` jalan <2 detik untuk 10.000 simulasi bot | **Sangat kuat (`dart:io`)** — `HttpServer` + `WebSocketTransformer` + `RawDatagramSocket` UDP / `bonsoir` mDNS bawaan/matang | **Bagus (gaya tabletop modern)** — Tajam & snappy, tapi efek partikel/shader/audio mixer lebih manual dibanding engine game murni | **Sangat efisien** — **SVG true-vector runtime** (`flutter_svg`), boot cepat, hemat baterai (render on-demand), APK split ~18–25 MB |
| **Defold (Lua)** | **Cukup** — Punya GUI Scene Editor & `.atlas` packer, tapi container layout responsif multi-rasio harus ditulis manual di Lua | **Bagus** — Lua cepat dan ringan, tapi tooling ekosistem & test suite lebih minim dibanding Godot/Dart | **Manual** — Memakai `LuaSocket` UDP/TCP mentah; tidak ada RPC/state replication tingkat tinggi bawaan | **Bagus** — Ringan untuk 2D particle & flipbook, audio sederhana | **Juara ukuran & efisiensi** — APK **~5–10 MB**, boot instan, sangat mulus di HP spek rendah |
| **React Native / Expo (TS)** *(dipakai `homeo26/coup-game`)* | **Bagus** — Flexbox + `react-native-reanimated` + `react-native-svg`, akrab dengan dev web | **Sangat dekat ke referensi** — Mudah adaptasi logika TypeScript dari `8tp/Coup` / `treason` | **Kurang ideal** — Butuh native module pihak ketiga untuk menjalankan socket server LAN offline di HP Host | **Cukup** — UI modern, tetapi bukan engine game (audio mixing & partikel berat kurang natural) | **Menengah** — APK ~25–40 MB, rentan bridge/JSI overhead saat animasi berat |
| **Unity 6 LTS (C#)** | **Berlebih & lambat iterasi** — Setup uGUI / UI Toolkit untuk banyak popup & auto-layout mobile lebih verbose | **Bagus secara bahasa (C#)**, tapi *domain reload* dan build test lebih lambat | **Overkill** — NGO/Mirror dirancang untuk transform sync real-time, terlalu berat untuk turn-based JSON/RPC | **Sangat tinggi**, tapi tidak sebanding dengan beban resource untuk kartu 2D | **Paling berat** — APK `arm64` ~40–55+ MB, konsumsi RAM/baterai tertinggi |
| **Phaser 4 / HTML5 + Capacitor** | **Bagus di web**, tapi wrapper mobile butuh penyesuaian touch & safe-area | **Cepat** (`vitest` / Node) | **Lemah untuk HP-ke-HP** — Browser/WebView tidak bisa jadi server WebSocket/UDP lokal tanpa PC/Termux | **Bagus di 2D kanvas**, tapi bergantung WebView GPU di Android | **Menengah** — Overhead WebView + risiko *throttling* audio/socket saat layar mati |

---

## 3. Penilaian Mendalam: Mana yang Terbaik untuk Coup Mobile?

Jika membuang semua pertimbangan "apa yang sudah terpasang" dan murni memilih yang terbaik bagi **proses pembuatan + hasil akhir aplikasi**, persaingan mengerucut pada **dua pemenang jelas dengan keunggulan berbeda**:

### Opsi Terbaik A (Game-First Engine): **Godot 4.x (GDScript)**
**Cocok jika target hasil akhirnya terasa seperti video game kartu utuh yang hidup, ekspresif, dan *juicy*.**
- **Keunggulan di Tahap Pengembangan**:
  1. **UI Engine Terbaik di Kelas Game Engine**: `Control` nodes, `MarginContainer`, `AspectRatioContainer`, dan `Theme` membuat layout meja Coup adaptif terhadap berbagai rasio HP tanpa menulis CSS/flexbox dari nol.
  2. **Visual Editor & Game Feel Instan**: Animasi kartu melayang saat dibagi, *shake* saat Assassinate berhasil, shader *foil* kilau emas pada kartu Duke, hingga efek *burn/dissolve* saat kartu kehilangan pengaruh bisa dilihat langsung di editor sebelum build ke HP.
  3. **LAN 1 Jaringan Bawaan Mesin**: `ENetMultiplayerPeer` + `PacketPeerUDP` + `@rpc` sudah siap pakai di inti engine; protokol server-authoritative untuk 2–6 pemain bisa ditulis ringkas tanpa library jaringan eksternal.
  4. **Arsitektur Game Murni & Ringan di Laptop**: Editor Godot sangat ringan (~300–500 MB RAM) dan mendukung eksekusi headless untuk simulasi bot otomatis.
- **Catatan di Hasil Aplikasi**:
  - Godot 4 mengekspor `.svg` dengan cara me-rasterize saat build/import (`Scale` perlu diset tepat, atau pakai ekspor PNG `@2x` dari VectorCraft agar tajam dan hemat memori VRAM).
  - Ukuran APK rilis perlu dikonfigurasi hanya target `arm64-v8a` (atau `.aab`) agar berkisar ~20–35 MB; template default multi-ABI bisa membengkak 45+ MB.

### Opsi Terbaik B (App/Tabletop-First Framework): **Flutter + Dart 3** *(dengan `flutter_svg` & `dart:io`)*
**Cocok jika target hasil akhirnya terasa seperti game meja digital premium yang super tajam, minimalis-elegan, responsif di segala ukuran layar, dan hemat baterai.**
- **Keunggulan di Tahap Pengembangan**:
  1. **Kecepatan Iterasi UI & State**: Hot Reload < 1 detik membuat penyempurnaan tata letak tombol aksi, indikator koin, dan modal interupsi *Challenge/Block* jauh lebih cepat daripada engine game biasa.
  2. **True Vector Pipeline dari VectorCraft**: File `.svg` hasil VectorCraft dirender langsung sebagai vektor murni (`flutter_svg` / `vector_graphics`), sehingga teks dan ornamen kartu tetap setajam silet di layar 720p maupun 1440p tanpa menyisipkan bitmap besar.
  3. **Pengujian Bot & Aturan Ekstrem Cepat**: Mesin aturan dalam Pure Dart bisa disimulasikan ribuan kali lewat `dart test` dalam hitungan detik.
  4. **LAN 1 Jaringan Stabil di Android**: `dart:io` menyediakan `HttpServer` (WebSocket) + `RawDatagramSocket` (UDP discovery) secara native di standar library tanpa setup plugin C++ eksternal.
- **Catatan di Hasil Aplikasi**:
  - Untuk animasi 3D flip kartu dan transisi koin udah sangat mulus (60–120 FPS via Impeller), namun **tidak punya visual shader/particle editor bawaan**—kalau nanti mau efek partikel berat atau lighting meja kompleks, kamu harus menambah engine **Flame** atau menulis `FragmentShader` GLSL manual.

---

## 4. Kesimpulan & Rekomendasi Keputusan

| Jika prioritas utamamu adalah... | Pilih Engine Ini |
| :--- | :--- |
| **Kualitas game feel maksimal** (efek shader *dissolve*/foil kartu, partikel koin, mixing audio SFX dinamis, visual editor game utuh, dan LAN RPC bawaan engine) | **Godot 4.x (GDScript)** |
| **Kualitas UI & ketajaman vektor maksimal** (render SVG VectorCraft murni, responsivitas layar kompleks paling cepat dibangun, startup instan, baterai sangat irit, testing bot super cepat) | **Flutter 3 (Dart 3 + `dart:io` LAN)** *(atau tambah `Flame` hanya jika butuh partikel kanvas)* |
| **Ukuran APK sekecil mungkin (<10 MB)** untuk HP spek sangat rendah dan siap menulis layout UI manual | **Defold (Lua)** |

**Rekomendasi Utama Secara Objektif untuk Game Kartu Coup Mobile:**
1. **Godot 4.x** jika kamu ingin proyek ini sekaligus menjadi **fondasi game studio 2D sejati** dengan kontrol penuh atas shader, partikel, audio bus, dan netcode game (`ENet`).
2. **Flutter 3** jika kamu memprioritaskan **eksekusi cepat, UI deduksi sosial yang super bersih/tajam dari SVG VectorCraft, dan kestabilan server WebSocket LAN** di Android.

Keduanya jauh lebih unggul daripada Unity (terlalu berat), React Native (lemah di server LAN lokal), dan Phaser (butuh PC server di jaringan LAN).

---

## 5. Analisa Potensi Maksimal Integrasi Antigravity (Skills, MCP, Hooks & Subagents)

Jika dinilai dari seberapa dalam **ekosistem Antigravity** (skill domain, jembatan MCP ke editor/perangkat, *lifecycle hooks*, *asset pipeline*, dan *studio subagents*) dapat tersambung untuk membangun, menguji, dan mem-build proyek game secara otomatis:

| Engine | Kekuatan Integrasi Antigravity (Terverifikasi Lokal & Marketplace) | Batasan Nyata |
| :--- | :--- | :--- |
| **Godot 4.x (GDScript)** *(Sweet Spot #1)* | • **16 skill khusus Godot 4.7** di plugin terpasang `gamedev-pro-skills` (`godot-ui-control`, `godot-resources`, `godot-shaders`, `godot-audio`, `godot-animation`, `godot-multiplayer`, `godot-gdscript-headless-testing`, `godot-export`, dll.).<br>• **MCP Bridge (`godot-mcp`)**: snippet siap pakai di `mobile-game-scaffold` agar Antigravity bisa membaca/mengedit scene, menjalankan game, dan menangkap log editor.<br>• **Guardrail & Headless Loop**: `rules-godot-scripts.md` + `hooks-godot.json` (proteksi `.uid`), plus uji LAN 2 instance tanpa GUI (`--headless --host` & `--join`).<br>• **Asset & Device Pipeline Penuh**: Storytold Craft (`vectorcraft`, `photocraft`, `anicraft`, `soundcraft`, `effectcraft`) + 5 studio subagents + **`mobile-adb` MCP** untuk deploy/test/profiling langsung di HP Android. | Perlu menaruh blok `godot-mcp` dari `mcp-engines-snippets.json` ke konfigurasi MCP dan mengunduh binary Godot + Android Export Template. |
| **Unity 6 LTS** *(Integrasi Vendor Terdalam, Tapi Berat)* | • **Plugin resmi `unity`** (`antigravity-plugins-partners/plugin/unity`, sudah terpasang) berisi **33 skill resmi**, termasuk `unity-cli` & `unity-pipeline` (kontrol Editor aktif, compile C#, method-reload, Play Mode, screenshot).<br>• **9 skill Unity tambahan** di `gamedev-pro-skills` + hook proteksi `.meta` di `mobile-game-scaffold`. | Berat di editor & build Android pada laptop 8 GB RAM serta boros ukuran APK untuk game kartu 2D sederhana. |
| **Flutter 3 (+ Flame opsional)** *(Terkuat untuk App/UI + Dart MCP)* | • **Plugin resmi `Dart and Flutter` (`antigravity-plugins-official/plugin/flutter`, sudah terpasang)**: membawa **24 skill Flutter/Dart** (`flutter-apply-architecture-best-practices`, `flutter-build-responsive-layout`, `flutter-add-widget-test`, `dart-add-unit-test`, `dart-fix-runtime-errors`, dll.), `rules/`, `agents/`, serta **`flutter_dart-mcp-server`** aktif (`hot_reload`, `hot_restart`, `widget_inspector`, `get_runtime_errors`, `analyze_files`, `lsp`, `dtd`).<br>• Ditambah skill `flutter-mobile-app` & `flutter-expert`, hook otomatis `dart analyze` (`hooks-flutter.json`), **`vectorcraft` SVG true-vector**, dan **`mobile-adb` MCP**. | Bukan engine game murni, sehingga 16 skill spesialis game-craft (`godot-shaders`, `godot-audio`, `godot-multiplayer` ENet, dsb.) tidak terpakai penuh. |
| **Defold / Phaser 4** | Hanya tercakup oleh 1–2 skill dasar (`defold-core` / `phaser-core`), meskipun snippet `defold-mcp` tersedia di `mobile-game-scaffold`. | Cakupan workflow otomatis & netcode game jauh lebih tipis daripada Godot atau Unity. |

### Kesimpulan Khusus Integrasi Antigravity
Untuk memeras **potensi Antigravity secara maksimal** tanpa mengorbankan kelancaran di game kartu 2D mobile: **Godot 4.x** unggul untuk craft game murni (**16 skill Godot + `godot-mcp` + `mobile-adb` MCP + 5 studio subagents + headless LAN testing**), sedangkan **Flutter 3** sekarang juga sudah terhubung penuh di jalur UI/aplikasi lewat **24 skill resmi `flutter` + `flutter_dart-mcp-server` (`hot_reload`, `widget_inspector`, `analyze_files`) + true SVG VectorCraft + `mobile-adb`**.
