# 04. Spesifikasi Desain Kartu Orisinal — "The Gilded Syndicate"

Seluruh aset kartu dan token dibuat **100% orisinal** menggunakan **VectorCraft MCP** (headless vector engine) dan diekspor ke format **`.vectorcraft`** (master editable), **`.svg`** (`outlineText: true` agar tipografi identik di semua perangkat tanpa ketergantungan font sistem), dan **`.png`** (`scale: 2`, resolusi `600×840 px` untuk kartu dan `256×256 px` untuk koin).

---

## 1. Arah Visual & Dimensi Standar

- **Konsep Tema**: *The Gilded Syndicate* — gaya *Geometric Neo-Noir Art-Deco Court*. Permukaan kartu obsidian gelap berbingkai garis geometris *chamfered* dengan emblem heraldik berlapis gradien metalik/permata yang langsung terbaca jelas di layar ponsel.
- **Dimensi Artboard Kartu**: `300 × 420 pt` (rasio standar `5:7`, sudut membulat `radius: 20 pt`).
- **Dimensi Artboard Koin**: `128 × 128 pt`.
- **Tipografi**:
  - Judul Peran: `Georgia` (`23–28 pt`, warna gading `#F5ECD8`).
  - Header & Badge Aksi/Blokir: `Segoe UI` (`8.5–9.5 pt`, uppercase tracking bersih).
  - Saat ekspor `.svg`, opsi `outlineText: true` diaktifkan sehingga seluruh teks dikonversi ke kurva vektor murni.

---

## 2. Identitas & Simbolisme Tiap Aset Orisinal

| Aset | Nomor / Kode | Palet Utama | Simbol Geometris Orisinal | Strip Aksi & Kontra-Aksi pada Kartu |
| :--- | :---: | :--- | :--- | :--- |
| **`duke`** | `SYNDICATE • I` | Royal Amber Gold (`#D9A441` / `#FCE494`) | Mahkota tiga menara *Art-Deco* di atas perisai belah ketupat + pancaran sinar surya 8 arah + berlian mahkota | **ACTION**: `TAX (+3 COINS)`<br>**COUNTER**: `BLOCKS FOREIGN AID` |
| **`assassin`** | `SYNDICATE • II` | Crimson Obsidian (`#D93848` / `#F87171`) | Gerhana bulan sabit merah tua ditembus dua belati silang bergradien baja & permata poros rubi | **ACTION**: `ASSASSINATE (-3 COINS)`<br>**COUNTER**: `NO BLOCK ABILITY` *(dimmed)* |
| **`captain`** | `SYNDICATE • III` | Cobalt Steel (`#3B82F6` / `#93C5FD`) | Jangkar pelabuhan geometris di atas bintang kompas 4 arah & chevron maritim bawah | **ACTION**: `STEAL (+2 COINS)`<br>**COUNTER**: `BLOCKS STEAL` |
| **`ambassador`** | `SYNDICATE • IV` | Emerald Jade (`#22C55E` / `#86EFAC`) | Neraca keseimbangan diplomatik dengan dua segel permata zamrud simetris | **ACTION**: `EXCHANGE (DRAW 2)`<br>**COUNTER**: `BLOCKS STEAL` |
| **`contessa`** | `SYNDICATE • V` | Velvet Amethyst (`#C950D1` / `#E879F9`) | Perisai gotik berlapis dengan sayap pelindung kembar & inti permata ametis | **ACTION**: `NO TURN ACTION` *(dimmed)*<br>**COUNTER**: `BLOCKS ASSASSIN` |
| **`card_back`** | `COUP` | Obsidian & Antique Gold (`#0B0F17` / `#D9A441`) | Segel konsil simetris: kisi heksagonal tipis, astrolab lingkar, bintang 5 sudut (melambangkan 5 peran) | *Digunakan untuk kartu tertutup & dek Court* |
| **`coin_token`** | `Treasury` | Brushed Gold (`#FCE494` / `#85520C`) | Koin metalik bertepi gerigi (*milled ring*) dengan ceruk obsidian & bintang Syndicate 5 sudut | *Token ekonomi koin per pemain & Treasury* |

---

## 3. Catatan Integrasi ke Mobile Engine

1. **Jalur Godot 4**: Gunakan file `.png` resolusi `@2x` (`600×840 px`) dari `assets/cards/png/` dengan kompresi **VRAM Compressed (`ETC2`/`ASTC`)** atau import `.svg` dengan `Scale` terkunci ke target resolusi UI agar VRAM tetap hemat dan tidak membesar di APK.
2. **Jalur Flutter**: Gunakan SVG di `assets/cards/svg/*.svg` yang sudah di-outline (`outlineText: true`) melalui `flutter_svg` (`SvgPicture.asset`) dengan pre-caching agar flip 3D kartu berjalan mulus 60–120 FPS tanpa ketergantungan font sistem.
3. **Edit Ulang Desain**: Bila ingin mengubah warna, teks, atau menambah kartu ekspansi (*Inquisitor*), buka langsung file sumber di `assets/cards/source/*.vectorcraft`.
