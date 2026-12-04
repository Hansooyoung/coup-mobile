# 05. Review Aset & Rencana Produksi Lengkap — Coup Mobile

Dokumen ini merupakan hasil audit desain menyeluruh terhadap 7 aset awal VectorCraft di `assets/cards/` serta peta produksi seluruh kebutuhan visual, karakter, arena, logo, UI pendukung, avatar pemain, dan audio non-copyright untuk target build **Godot 4.7 Mobile**.

---

## 1. Review Kritis Aset Saat Ini (`assets/cards/`)

| Aset | Kondisi Saat Ini | Temuan Review & Perbaikan Wajib |
| :--- | :--- | :--- |
| **5 Kartu Karakter** (`duke`, `assassin`, `captain`, `ambassador`, `contessa`) | Hanya berisi emblem geometris di tengah; teks strip bawah berukuran 9–9.5 pt | 1. Belum ada **ilustrasi/portrait tokoh karakter**.<br>2. Belum ada **corner pip / badge kiri-atas** (penting saat 2 kartu pemain ditumpuk agak rapat di layar HP agar tetap terbaca sekilas).<br>3. Teks pill bawah perlu diperjelas kontras/ukurannya untuk layar HP kecil. |
| **Belakang Kartu** (`card_back`) | Memiliki teks kecil `"COUP"` & `"THE GILDED SYNDICATE"` | Mengacu temuan `8tp/Coup` (`asset-briefs`): saat kartu lawan diperkecil ke ukuran `40×56 px`, teks kecil menjadi buram. **Revisi:** hapus teks mikro, perbesar segel bintang 5 sudut + cincin emas di tengah (~45% lebar kartu) agar langsung terbaca sebagai kartu tertutup di semua ukuran. |
| **Koin** (`coin_token`) | Vektor 128×128 pt, sangat tajam | Sudah siap pakai; cukup tambah variasi tumpukan koin (*coin stack* 1 / 5 / 10) di elemen pendukung HUD. |

---

## 2. Rencana Produksi 7 Pilar Aset

### Pilar 1: Desain Karakter Kartu yang Konsisten (Referensi & Pipeline)
**Referensi Visual & Aturan Desain**:
- **Referensi Coup Terverifikasi**:
  - `8tp/Coup` (`ART-DIRECTION.md` & `docs/asset-briefs/2026-10-01-codex-imagegen.md`): gaya *screen-printed gouache & ink*, palet konsisten gelap + emas tua, **tanpa neon berlebihan atau 3D chrome murahan**, pemisahan tegas antara **warna peran** dan **warna status bahaya/target** agar tidak tabrakan.
  - `homeo26/coup-game` (`GAME.md` §7): diferensiasi siluet peran yang langsung terbaca: Duke (berjubah bangsawan/otoritatif), Assassin (berkerudung/bertopeng gelap), Captain (komandan pelabuhan dengan luka/tanda pangkat), Ambassador (diplomat hangat), Contessa (bangsawan wanita berpakaian merah/ungu elegan).
- **Pipeline Konsistensi Karakter (Hybrid `image-generator` + `photocraft` + `vectorcraft`)**:
  1. **Satu Style-Anchor Sheet terlebih dahulu**: Buat 1 karakter patokan (*Duke*) lewat `image-generator` dengan parameter terkunci (*semi-realistic Neo-Noir Art-Deco graphic novel portrait, heavy clean ink outlines, gouache shading, centered bust framing, dark obsidian `#0B0F17` background, directional rim-light*).
  2. **Referensi Berantai**: Keempat karakter lain (**Assassin**, **Captain**, **Ambassador**, **Contessa**) di-generate dengan **menyertakan gambar anchor** agar ketebalan garis tinta, proporsi wajah, dan tekstur cat tetap seragam.
  3. **Komposisi 2 Layer di Godot 4**:
     - *Layer Portrait*: PNG hasil `image-generator` (di-trim & optimasi lewat `photocraft-cli.exe`, max `512×512 px`).
     - *Layer Bingkai VectorCraft*: Frame berlubang tengah (*chamfered gold/role border*, corner pip kiri-atas, judul & action/block pill) dari **VectorCraft**—memungkinkan efek **shader kilau foil** dan transisi *burn/dissolve* yang mulus di Godot 4 tanpa merusak ketajaman teks.

### Pilar 2: Background Arena Meja (`720×1280` & `1080×1920` Portrait)
- **Konsep**: Meja dewan konsil *obsidian-teal* gelap (`#090D12` → `#121A24`) dengan ukiran cincin astrolab emas tipis (ink/brass inlay yang *menyatu* dengan meja, bukan garis mengambang).
- **Zona Fungsional**:
  - **Arena Tengah**: Lingkaran *Treasury Bank* (tempat koin Treasury & dek Court berpusat) serta slot notifikasi aksi/gertakan aktif.
  - **Lingkar Atas/Samping**: 1–5 slot kursi lawan melingkar sesuai jumlah pemain (2–6).
  - **Zona Ibu Jari Bawah (`bottom 32%`)**: 2 kartu pengaruh pemain lokal + tombol aksi utama (tetap aman dari *SafeArea* poni/gestur Android).
- **Produksi**: Ornamen garis geometri meja dibuat di **VectorCraft** (`SVG`/`PNG` transparan) di atas tekstur dasar meja gelap dari `image-generator` + shader *vignette* dinamis Godot 4.

### Pilar 3: Logo Aplikasi & Branding
- **App Icon (Android Adaptive Icon `512×512` / `1024×1024`)**:
  - Dibuat 100% di **VectorCraft** agar super tajam dari ikon `48 dp` sampai splash screen.
  - *Foreground Layer* (zona aman pusat `66%`): Monogram mahkota-bintang 5 sudut Syndicate + siluet belati vertikal berbalut emas tua (`#D9A441`) dan aksen crimson (`#D93848`).
  - *Background Layer*: Obsidian pekat `#0B0F17` dengan radial vignette tipis.
- **Title Wordmark**: Tipografi `COUP` tegas bergaya Art-Deco dengan subjudul `THE GILDED SYNDICATE` (transparan, untuk layar Home & Lobby).

### Pilar 4: Desain Elemen Pendukung (UI & HUD Kit)
Seluruh elemen vektor di bawah dibuat seragam di **VectorCraft** / **FigCraft**:
1. **7 Ikon Aksi + 2 Ikon Interupsi**: `Income` (1 koin), `Foreign Aid` (2 koin berhadapan), `Coup` (mahkota retak/pedang 7 koin), `Tax` (mahkota +3), `Assassinate` (belati -3), `Steal` (jangkar +2), `Exchange` (neraca/panah tukar), `Challenge` (palu/seru tajam), `Block` (perisai).
2. **Stempel Status Kartu Terbuka (*Exposed / Dead Overlay*)**: Lencana diagonal `EXPOSED` dengan efek gelap/desaturasi agar kartu yang sudah mati di meja langsung terlihat beda dari kartu hidup.
3. **Target Reticle & Turn Indicator**: Memakai warna **Signal Cyan `#22D3EE`** & **Bone White `#F8FAFC`** (sengaja dipisah dari merah Assassin `#D93848` agar tidak terjadi tabrakan semantik warna!).
4. **Komponen 9-Slice & Lobby LAN**:
   - Panel modal Challenge/Block + *Countdown Ring* beranimasi.
   - Ikon Host Crown, Wi-Fi LAN Radar, Bot AI Badge (*Analytical, Aggressive, Deceptive, Cautious*), dan tumpukan koin (`1`, `5`, `10`).

### Pilar 5: Audio Non-Copyright / Open Source (BGM & SFX)
Semua opsi di bawah terverifikasi lisensinya (utamakan **CC0 1.0 Public Domain** bebas royalti & tanpa syarat atribusi; atau **CC-BY 4.0** dengan cantuman di layar Credits):

| Kebutuhan Audio | Sumber Terverifikasi | Lisensi | Catatan Penggunaan |
| :--- | :--- | :--- | :--- |
| **SFX Kartu & Koin** | **[Kenney Casino Audio](https://kenney.nl/assets/casino-audio)** *(Godot port: [asset/1784](https://godotengine.org/asset-library/asset/1784))* | **CC0 1.0** | `cardSlide`, `cardPlace`, `cardFan`, `chipsStack`, `chipLay` — cocok 100% untuk deal kartu & transfer koin |
| **SFX UI & Tombol** | **[Calinou/kenney-ui-audio](https://github.com/Calinou/kenney-ui-audio)** & **[Calinou/kenney-interface-sounds](https://github.com/Calinou/kenney-interface-sounds)** | **CC0 1.0** | 150 SFX UI siap pakai & teroptimasi untuk Godot |
| **BGM Opsi A (100% CC0)** | **OpenGameArt (`License: CC0`)** *(cari `dark ambient loop`, `tension loop`, `noir`; cek kontributor seperti SubspaceAudio / Cynicmusic)* atau repo GitHub CC0 seperti **[Joejibobo/audioscape-music](https://github.com/Joejibobo/audioscape-music)** | **CC0 1.0** | Wajib verifikasi badge **CC0** per track sebelum dimasukkan ke repositori |
| **BGM Opsi B (Produksi Lokal)** | **`D:\Software\soundcraft` (`soundcraft-cli.exe`)** | **100% Orisinal Milik Sendiri** | Bisa merender loop noir/suspense (upright bass + pad + rimshot) sekaligus menormalisasi loudness seluruh SFX/BGM |
| **BGM Opsi C (Gratis dgn Kredit)** | **Incompetech (Kevin MacLeod)**: *"Spy Glass"*, *"Covert Affair"*, *"Comfortable Mystery"* | **CC-BY 4.0** | Sangat pas suasana *noir/espionage*; wajib mencantumkan teks kredit standar di menu *About/Credits* |

*(Catatan: Situs `FreePD.com` sudah tutup permanen, jadi jangan dijadikan sumber unduhan).*

### Pilar 6: Desain Karakter Player (Avatar Meja 2–6 Pemain)
- **8 Avatar Orisinal** (ukuran `256×256 px` lingkaran/oktagonal dengan gaya *screen-print neo-noir* yang sama dengan kartu):
  - **4 Avatar Pemain Manusia**: Siluet agen/bangsawan beragam (*The Broker, The Envoy, The Operative, The Aristocrat*) yang bisa dipilih di Lobby.
  - **4 Avatar Bot AI**: Desain topeng/konstruk emas-obsidian berkode kepribadian (**Analytical** = monokel lensa biru, **Aggressive** = topeng tajam crimson, **Deceptive** = topeng dua sisi zamrud-emas, **Cautious** = visor baja berlapis).
- **Bingkai Avatar Dinamis (VectorCraft)**: Ring status *Active Turn* (cyan/emas berdenyut), status *Connected/Host*, dan status *Eliminated* (redup + ikon tengkorak).

### Pilar 7: Audit Tambahan — Komponen Desain yang Masih Diperlukan
1. **Quick-Reference Cheat Sheet (`?`)**: Modal 1 ketukan di pojok meja berisi tabel ringkas 5 karakter + 3 aksi umum + siapa memblokir siapa—sangat krusial untuk pemain baru saat timer Challenge/Block berjalan cepat.
2. **Font Open Source Berlisensi SIL OFL**: Unduh dan bundel font **`Cinzel`** (judul serif elegan) dan **`Inter` / `Plus Jakarta Sans`** (angka koin `tabular-nums` & UI log terbaca jelas di HP) ke `game/assets/fonts/` karena font sistem Windows (`Georgia`/`Segoe UI`) tidak terbawa ke APK Android.
3. **Aksesibilitas Buta Warna**: Setiap peran selalu berpasangan antara **Warna + Bentuk Emblem + Inisial/Nama**, tidak pernah mengandalkan warna saja.
4. **Audio Bus & Haptics Map**: Pisahkan bus audio Godot (`Master`, `BGM`, `SFX`) dengan auto-ducking BGM `-6 dB` saat alarm `CHALLENGE!` / `COUP!` berbunyi, dipadukan `Input.vibrate_handheld()` ringan.
5. **Splash & Transition Curtain**: Tirai transisi cepat (< 0.4s, tanpa fake loading delay) antara Home → Lobby LAN → Meja Utama.

---

## 3. Inventaris Produksi Fase 1 (Terverifikasi di `game/assets/`)

Seluruh aset Fase 1 telah diproduksi, diinspeksi visual, dan disinkronkan ke proyek Godot `game/assets/`:

| Kategori | Folder di `game/assets/` | Jumlah & Rincian | Lisensi / Sumber |
| :--- | :--- | :--- | :--- |
| **Kartu Emblem & Koin** | `cards/png/`, `cards/svg/` | 7 aset (`duke`, `assassin`, `captain`, `ambassador`, `contessa`, `card_back` v2 tanpa teks mikro, `coin_token`) | 100% Orisinal (VectorCraft) |
| **Portrait Karakter Konsisten** | `portraits/` | 5 portrait `597×800` dari anchor konsisten (`duke`–`contessa`); master `896×1200` di `assets/portraits/` | 100% Orisinal (`image-generator` anchor-locked) |
| **Bingkai Kartu 2-Layer & Komposisi** | `frames/`, `cards/composed/` | 5 bingkai berlubang tengah (`frame_*.png`) dengan corner pip `I`–`V` + 5 kartu komposit `600×840` (`*_card.png`) | 100% Orisinal (VectorCraft + Python Pillow) |
| **Arena Meja** | `arena/` | `table_bg.png` (`768×1376`) + `arena_inlay.{png,svg}` (astrolab konsil transparan) | 100% Orisinal (`image-generator` + VectorCraft) |
| **Branding & App Icon** | `branding/` | `app_icon.{png,svg}` (`512×512`), `app_icon_fg.{png,svg}` (adaptive safe-zone 66%), `wordmark.{png,svg}` (`600×180`) | 100% Orisinal (VectorCraft) |
| **Avatar Pemain & Bot (8/8)** | `avatars/` | 4 avatar manusia (`avatar_broker`, `avatar_envoy`, `avatar_operative`, `avatar_aristocrat`) + 4 avatar Bot AI (`avatar_bot_analytical`, `avatar_bot_aggressive`, `avatar_bot_deceptive`, `avatar_bot_cautious`) | 100% Orisinal (`image-generator` + VectorCraft) |
| **UI & Ikon HUD Pendukung** | `ui/` | `exposed_stamp.png`, `target_reticle.png`, `icon_challenge`, `icon_block`, `icon_lan`, `icon_crown`, `icon_coin_stack`, `icon_help`, `icon_eliminated`, serta 7 ikon aksi (`income`, `foreign_aid`, `coup`, `tax`, `assassinate`, `steal`, `exchange`) dalam `.png` & `.svg` | 100% Orisinal (VectorCraft) |
| **Font Mobile** | `fonts/` | `Cinzel-Bold.ttf`, `Inter-Variable.ttf` + berkas lisensi `OFL_Cinzel.txt`, `OFL_Inter.txt` | SIL OFL 1.1 |
| **SFX Kartu, Koin & UI** | `audio/sfx/` | 22 `.wav` (11 SFX kasino/kartu dari `drwhut/tabletop-club` + 11 SFX UI dari `Calinou/kenney-ui-audio` & `kenney-interface-sounds`) | CC0 1.0 / MIT-Kenney CC0 |
| **BGM Arena Loop** | `audio/bgm/` | `syndicate_noir_loop.wav` (24.0s, 8 bar 80 BPM D-minor, stereo 48 kHz 16-bit, `loop_mode=Forward`, proyek sumber `assets/audio_sources/syndicate_noir_loop.scraft`) | 100% Orisinal (`soundcraft-cli`) |
