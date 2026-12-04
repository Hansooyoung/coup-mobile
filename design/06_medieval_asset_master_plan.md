# 06. Audit & Master Plan Aset — Coup Mobile (Tema Medieval, Landscape)

Dasar keputusan (dari revisi Dani): tema **Medieval storybook** (tinta tebal + cel/watercolor hangat, siang cerah, mengacu referensi), **Landscape 1280×720**, kartu = bingkai kayu + plakat perkamen ringkas (Nama / Fungsi / Counter), semua teks kartu **Blackletter (UnifrakturCook / Maguntia, SIL OFL)**, pose tiap role beda tapi satu gaya.

---

## A. Audit Kondisi Saat Ini

| # | Temuan | Dampak | Tindakan |
| :-- | :--- | :--- | :--- |
| 1 | `game/project.godot` masih **Portrait 720×1280**. | Tidak cocok dengan keputusan Landscape 6 pemain. | Ubah viewport ke 1280×720, `canvas_items` + `expand`, orientasi `sensor_landscape`. |
| 2 | Seluruh aset Fase 1 di `game/assets/` bertema **Noir hitam-emas** (kartu emblem, portrait, frame, arena, avatar, ikon, app icon, wordmark, BGM noir). | Konflik gaya total dengan tema Medieval. | Tandai **deprecated**, pindah ke `assets/_archive_noir/` (butuh persetujuan Dani sebelum hapus/pindah massal). Yang masih bisa dipakai: SFX CC0 kartu/koin/UI, font OFL, struktur impor. |
| 3 | `tests/test_runner.gd` meng-assert nama file noir (79 assert). | Test patah begitu aset diganti. | Tulis ulang daftar assert sesuai inventaris baru di bawah. |
| 4 | Iterasi art ke-1 (`Assassin`, `Duke`, `Captain`, `Ambassador`) punya **pose berdiri sejajar & latar jalan kastil yang kembar**. | Siluet kurang unik antar kartu. | Revisi seluruh 5 role dengan **framing berbeda (seated / crouch / deck-stride / waist-up / sweeping spin) dan lokasi berbeda** per §C. |
| 5 | Kuota `image-generator` terkena **HTTP 429 `RESOURCE_EXHAUSTED`** pada uji revisi Duke pukul 18:19 WIB (reset ± **`3h51m` / ~22:11 WIB**). | 5 art karakter revisi tertahan sementara. | Jalankan ulang batch ilustrasi setelah reset (~22:11 WIB) lalu jalankan [compose_medieval_cards.py](file:///D:/Project/coup-mobile/design/compose_medieval_cards.py). |
| 6 | Font Blackletter sulit dibaca untuk angka & kalimat panjang, `1` mirip `l`, `/` tipis. | Keterbacaan HUD di HP. | Blackletter hanya: judul kartu, fungsi, counter, header panel. Angka koin/timer memakai **Almendra Bold** atau Alegreya Sans Bold; tulis `one` bila angka ambigu. Lisensi OFL tiap font wajib masuk `assets/fonts/`. |
| 7 | BGM saat ini noir synth gelap. | Tidak sesuai medieval. | Buat ulang: lute/harp/flute loop + varian tegang. |
| 8 | Aturan edge-case Coup (refund Assassin, double loss, reshuffle) belum punya umpan balik visual/animasi. | Pemain tidak paham kenapa koin hilang/kembali. | Tambah animasi + teks toast khusus (lihat §E). |
| 9 | Blokir Steal bisa oleh Captain **atau** Ambassador. | UI ambigu. | Dua tombol terpisah `Block as Captain` / `Block as Ambassador`. |
| 10 | Belum ada aset: menu utama, lobby LAN, layar menang/kalah, cheat sheet, modal Challenge/Block. | Alur layar tidak lengkap. | Masuk daftar §D. |

---

## B. Spesifikasi Teknis Baku

- Resolusi dasar **1280×720** (aset ilustrasi di-author 2×, UI 9-slice).
- Kartu final **600×840 px** (rasio 5:7), sudut membulat 34 px; ilustrasi 544×~728 di dalam jendela bingkai.
- Format: PNG (raster), SVG + `.vectorcraft` sumber (vektor), WAV/OGG (audio). Kompresi mobile ASTC/ETC2 di Godot.
- Palet: kayu `#835638` / tinta `#291811` / perkamen `#F4D396` / hijau zaitun, biru langit, terakota merah. Warna sinyal **target = cyan `#0EA5E9`** tetap terpisah dari warna role.
- Aksesibilitas: setiap role = **warna + bentuk medali + nama** (tidak hanya warna).

---

## C. Karakter & Kartu (Ilustrasi + Komposisi)

| ID | Aset | Pose Unik, Framing & Lokasi (Anti-Kloning) | Sumber | Status |
| :-- | :--- | :--- | :--- | :--- |
| C1 | Art **Duke** | Modular terpisah: `bg_duke` (halaman batu gerbang kastil, pohon ek, bukit zaitun, pagar batu) + `char_duke` (duduk menyamping santai di bangku dekat tong pajak koin, memicingkan mata menimbang 1 koin emas & memegang karung goni jahitan `X`) | VectorCraft (`components/backgrounds/bg_duke.vectorcraft` + `components/characters/char_duke.vectorcraft`) | **Selesai (tunggu ACC Dani)** |
| C2 | Art **Assassin** | Desain **ACC resmi Dani** (`media_1795693906129_5405a5bd.png`), dikunci di `components/references/assassin_approved_card.png` & `game/assets/cards/composed/assassin_card.png` | Approved Benchmark | **ACC Final** |
| C3 | Art **Captain** | **Heroic deck-action stride** miring di dermaga/dek kapal kayu pelabuhan; kaki bertumpu peti besi, cutlass + kantung koin | VectorCraft modular (`bg_captain` + `char_captain`) | Menunggu ACC Duke |
| C4 | Art **Ambassador** | **Waist-up schemer close-up** di koridor arsip/biara batu; kacamata pince-nez, menyibak mantel berisi gulungan bersegel | VectorCraft modular (`bg_ambassador` + `char_ambassador`) | Menunggu ACC Duke |
| C5 | Art **Contessa** | **Back-three-quarter sweeping cloak spin** di balkon mawar istana; mendorong perisai/ward emas berkilau | VectorCraft modular (`bg_contessa` + `char_contessa`) | Menunggu ACC Duke |
| C6 | Bingkai kartu kayu + plakat | 1 file modular `card_frame_medieval.png` untuk semua role | VectorCraft | Selesai |
| C7 | 5 medali role (kiri-atas) | 5 ikon medali terpisah (`medal_duke/assassin/captain/ambassador/contessa.png`) | VectorCraft | 5/5 Selesai |
| C8 | Pennant tag fungsi | `+3 Coins` / `-3 Coins` / `Steal 2` / `Swap 2` / `Guard` terkomposit | compose_medieval_cards.py | Pola baku |
| C9 | Teks plakat 3 baris | Nama / Fungsi eksplisit / Counter (`UnifrakturCook-Bold` terpusat bbox) | compose_medieval_cards.py | Siap |
| C10 | **Card back** | Kayu + segel kerajaan, terbaca di ukuran mini `36×52 px` | VectorCraft | Selesai |
| C11 | Overlay **Exposed/Dead** | Stempel merah `Slain` miring + shader desaturasi `card_dissolve.gdshader` | VectorCraft + shader | Selesai |
| C12 | Kartu komposit 5× + `card_back` | Hasil gabung art + frame + medali + teks (`cards/composed/`) | compose_medieval_cards.py | 4 v1 ada; tunggu art revisi |

**Teks baku kartu (C9):**

| Role | Fungsi | Counter |
| :-- | :--- | :--- |
| Duke | Take 3 coins | Blocks Foreign Aid |
| Assassin | Kill 1 enemy card (-3 coins) | Blocked by Contessa |
| Captain | Steal 2 coins from an enemy | Blocks Steal |
| Ambassador | Draw 2 cards and swap | Blocks Steal |
| Contessa | No action on your turn | Blocks Assassination |

---

## D. Elemen UI & HUD

**D-1 Panel & tombol (9-slice, VectorCraft)**
1. `panel_wood` (HUD dock), 2. `panel_parchment` (modal, banner), 3. `seat_plate` lawan (header perkamen + slot kartu + slot avatar), 4. `button_primary/secondary/danger/disabled/pressed` (5 varian), 5. `banner_scroll` (aksi aktif), 6. `toast_scroll` (log singkat), 7. `modal_challenge_block`, 8. `modal_cheatsheet`, 9. `timer_bar_bg/fill`, 10. `tooltip`.

**D-2 Koin & meja**
11. `coin_1` (sprite), 12. `coin_stack_1/5/10`, 13. `treasury_dish` (mangkuk kompas), 14. `deck_pile` (tumpukan card back), 15. `coin_pouch`.

**D-3 Avatar (8, 256×256, gaya karakter medieval seragam)**
16–19 Pemain: *Bard, Knight, Merchant, Alchemist*. 20–23 Bot: **Analytical** (cendekiawan berkacamata), **Aggressive** (prajurit bertopeng baja), **Deceptive** (jester bertopeng dua sisi), **Cautious** (biarawan berperisai). Sumber: image-generator (anchor sample), fallback VectorCraft.
24–27 `avatar_frame_normal/active_turn/target/eliminated`, 28 `host_crown_badge`.

**D-4 Ikon (96×96, VectorCraft, gaya sepia-tinta)**
29–35 aksi: Income, Foreign Aid, Coup, Tax, Assassinate, Steal, Exchange. 36 Challenge, 37 Block, 38 Pass, 39 LAN/Wi-Fi radar, 40 Help, 41 Settings, 42 Sound, 43 Music, 44 Exit, 45 Eliminated, 46 Bot-thinking dots, 47 Target reticle (cyan), 48–52 ikon 5 role kecil (untuk log & cheat sheet).

**D-5 Branding**
53 `app_icon` (+ adaptive foreground/background), 54 `wordmark` "COUP" Blackletter, 55 splash.

---

## E. Latar Belakang & Layar (Ilustrasi 1920×1080 → skala 1280×720)

| ID | Layar | Isi |
| :-- | :--- | :--- |
| B1 | **Arena meja 6 pemain** | Dari `sample_arena_clean` → versi produksi, tanpa slot tercetak; zona aman untuk 5 seat + 2 kartu + dock aksi |
| B2 | Menu utama | Panorama kastil + desa siang cerah, ruang kosong untuk wordmark & 4 tombol |
| B3 | Lobby LAN | Interior kedai kayu, papan meja kosong untuk daftar pemain/bot |
| B4 | Layar menang | Aula takhta, cahaya hangat, ruang untuk avatar pemenang + peringkat |
| B5 | Layar kalah/eliminasi | Versi muram hangat (hujan ringan di kastil), tetap gaya sama |
| B6 | Overlay vignette & awan (parallax opsional) | Layer PNG transparan, ringan |

---

## F. Animasi (Godot Tween / AnimationPlayer / GPUParticles2D / shader — tanpa sprite-sheet berat)

| ID | Animasi | Teknik | Durasi |
| :-- | :--- | :--- | :-- |
| N1 | Deal kartu dari dek ke seat | Tween posisi + rotasi, easing back-out | 0.35 s/kartu |
| N2 | Flip kartu (reveal/prove) | Tween scale.x 1→0→1 + ganti tekstur | 0.4 s |
| N3 | Lose influence (kartu pecah/terbakar) | Shader dissolve + partikel serpihan, lalu stempel `Slain` | 0.8 s |
| N4 | Exchange (Ambassador) | 2 kartu terbang dari dek, kipas, pilih, kembali ke dek + kocok | 1.2 s |
| N5 | Koin terbang (Income/Aid/Tax/Steal/Coup/refund) | Tween berlengkung + hitung angka naik | 0.5 s |
| N6 | Giliran aktif | Cincin avatar berdenyut, bobot kecil naik-turun | Loop |
| N7 | Timer Challenge/Block | Bar menyusut + denyut cepat di 3 detik terakhir | 6–10 s |
| N8 | Target reticle & garis bidik putus-putus | Tween dash offset + pulsa | Loop |
| N9 | Challenge clash | Dua pedang bersilang muncul + guncang layar ringan | 0.6 s |
| N10 | Block shield | Perisai muncul, retak kecil bila blokir gagal | 0.5 s |
| N11 | Assassinate | Belati melesat dari aktor ke kartu target | 0.5 s |
| N12 | Coup | Stempel besar jatuh + guncangan + serpihan | 0.9 s |
| N13 | Banner aksi (scroll unfurl) | Tween lebar dari tengah | 0.3 s |
| N14 | Toast edge-case | Teks "Refunded: challenge proven bluff", "Coins lost: blocked" | 1.5 s |
| N15 | Tombol press/hover/disabled | Scale 0.95 + tint | 0.1 s |
| N16 | Transisi layar | Tirai kain/perkamen turun-naik (<0.4 s) | 0.35 s |
| N17 | Bot thinking | Tiga titik melompat di seat bot (700–1600 ms acak) | Loop |
| N18 | Eliminasi pemain | Seat meredup + ikon eliminated jatuh | 0.6 s |
| N19 | Menang | Konfeti kertas + bendera naik + avatar membesar | 2 s |
| N20 | Ambient | Debu cahaya, bendera kastil berkibar (shader sinus), awan bergeser | Loop |

---

## G. Audio

| ID | Aset | Sumber | Status |
| :-- | :--- | :--- | :--- |
| S1 | BGM menu (lute + flute, ±30 s loop) | SoundCraft (orisinal) | Belum |
| S2 | BGM arena santai (harp + pluck) | SoundCraft | Belum |
| S3 | BGM arena tegang (saat Challenge/Coup, drum frame) | SoundCraft | Belum |
| S4 | Stinger menang / kalah | SoundCraft | Belum |
| S5 | SFX kartu & koin (22 WAV) | CC0 sudah ada | **Dipakai ulang** |
| S6 | SFX baru: dentang pedang, perisai, belati, gulungan terbuka, klik kayu, palu stempel | Kenney RPG/Impact CC0 atau SoundCraft | Belum |
| S7 | Bus Master / BGM / SFX + ducking −6 dB saat Challenge/Coup | Godot AudioBus | Belum |

---

## H. Urutan Produksi

| Fase | Isi | Butuh kuota gambar? |
| :-- | :--- | :-- |
| **1 Fondasi (sekarang)** | Landscape project, arsip aset noir, bingkai final, 5 medali, card back, exposed overlay, 9-slice UI, ikon (D-4), koin, branding vektor, finalisasi font | Tidak |
| **2 Engine** | Rules FSM, deck, 4 bot, LAN, tes headless (paralel dengan fase 1) | Tidak |
| **3 Audio** | S1–S4, S6, bus | Tidak |
| **4 Ilustrasi (setelah ± 22:11 WIB)** | C1–C5, 8 avatar, B1–B5 (± 17 gambar, batch kecil, anchor ke sample Assassin) | **Ya** |
| **5 Rakit** | Komposit kartu, scene UI, animasi N1–N20, tes visual + test_runner baru | Tidak |

**Total aset baru ± 55 elemen UI/ikon + 6 kartu + 8 avatar + 6 latar + 20 animasi + 12 audio.**

## I. Keputusan yang Dibutuhkan dari Dani
1. Setuju pindahkan aset noir ke arsip dan ubah project ke Landscape sekarang?
2. Blackletter hanya untuk judul/fungsi/counter, angka & timer pakai font baca (Almendra Bold)?
3. Nama avatar medieval (Bard, Knight, Merchant, Alchemist + 4 bot) sudah sesuai?
