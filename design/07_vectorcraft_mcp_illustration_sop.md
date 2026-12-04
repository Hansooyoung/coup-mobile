# 07 — VectorCraft MCP & Illustrator Illustration Pipeline SOP

Disarikan dari riset MCP VectorCraft/Illustrator populer (`storytold/vectorcraft`, `ie3jp/illustrator-mcp-server`, `krVatsal/illustrator-mcp`, `kahrcitect/illustrator-mcp`) serta audit langsung `vectorcraft-0.24.1` (`D:\Software\vectorcraft\`).

## 1. Akar Masalah Pipeline Sebelumnya (`v15`)
1. **Static SVG Import vs Native Engine**: Sebelumnya aset dibuat sebagai SVG poligon datar lewat Python lalu sekadar dibuka dan diekspor via VectorCraft. Fitur inti VectorCraft (variable-width ink, clipping cel-shading, live perspective grid, perceptual gradient, blend/mesh) tidak dipakai.
2. **Proporsi Sketsa Hilang Saat Redraw**:
   - Leher di [sketch_assassin.png](file:///D:/Project/coup-mobile/assets/medieval/components/sketches/sketch_assassin.png) tertelan tudung lebar sehingga proporsi turun menjadi kaku/chibi.
   - Torso 3/4 miring & *line of action* pada stickman diganti rompi kotak `4x4` simetris datar.
   - Lengan/kaki digambar sebagai pipa lebar seragam tanpa *taper* otot (*deltoid → forearm → wrist*; *quadriceps → knee → calf*).
   - Tangan tidak selalu terkunci ke arah bidang pergelangan/lengan bawah.
3. **Perspektif Manual**: Arsitektur latar tidak ditempelkan ke bidang perspektif terkalibrasi, sehingga kemiringan atap/kastil tidak konvergen seragam ke titik lenyap.

## 2. Prinsip Utama dari Ekosistem MCP Populer
- **Layered Template Lock** (standar Illustrator): Tempatkan `sketch_*.vectorcraft` sebagai lapisan terbawah berstatus `layer.template` (terkunci & redup 50%) di dalam dokumen VectorCraft sehingga anatomi, tinggi kepala, posisi bahu, dan sendi tetap presisi selama melukis.
- **Modular Named Layer Tree** (`krVatsal/illustrator-mcp`, `ie3jp/illustrator-mcp-server`): Pisahkan grup bernama jelas (`BG_Sky`, `BG_Architecture`, `Char_Silhouette`, `Char_ShadowClip`, `Char_RimLight`, `Char_InkLineart`, `Foreground_Parapet`).
- **Closed-Loop Render Audit** (`render_preview`): Audit setiap fase (`BG` -> `Base Silhouette` -> `Cel-Shading` -> `Variable Ink`) sebelum lanjut fase berikutnya; hindari menembak satu skrip besar tanpa inspeksi tengah.

## 3. Native VectorCraft MCP Workflow (`532×606` Card Window)

### Fase A — Kalibrasi Perspektif 2-Titik (`perspective.*`)
- **Penting (hasil uji `vc_pipeline_probe`)**: Preset `[2P-Low View]` menempatkan `vpLeft: 10.64` dan `vpRight: 521.36` di dalam kanvas `532pt`, membuat proyeksi `perspective.draw` terlalu ekstrem/distortif.
- Gunakan `perspective.grid.set` dengan **VP jauh di luar kanvas** (misalnya `vpLeft <= -250`, `vpRight >= 780`) dan sesuaikan `horizon` sesuai kamera kartu (`Low-Angle ~380–400`, `Eye/Desk ~250–290`) sebelum memakai `perspective.draw` / `perspective.attach` untuk bangunan, meja, peti, atau parapet.

### Fase B — Konstruksi Siluet & Anatomi Organik
- Gunakan `path.curvature` dan Bézier halus untuk kontur *S-curve* otot/jubah; hindari poligon sudut patah pada kain atau anggota tubuh.
- Jika posisi pose perlu penyesuaian halus pasca-pakaian tanpa merusak volume tungkai, gunakan `object.puppetWarp` (tetap menjaga panjang tulang stickman).

### Fase C — Clipped Cel-Shading & Gradient Perseptual (`object.clippingMask.make`)
1. Buat path dasar siluet dengan `paint.setFill` memakai gradient `method: "perceptual"` (OKLab) atau `radial` dengan `focal` terarah sesuai cahaya kunci.
2. Tambah bentuk bayangan keras (*cel-shadow*) dan tepi cahaya (*rim light*) dengan `transparency.set` (`blend: "Multiply"` / `"Screen"`).
3. Kunci ketiganya ke dalam Clipping Group lewat `object.clippingMask.make` (duplikat siluet sebagai objek teratas) agar bayangan terpotong persis di tepi anatomi tanpa bocor.

### Fase D — Variable-Width Hand-Inked Linework (`stroke.*` & `brush.*`)
- Ganti outline ketebalan seragam dengan kombinasi:
  - `stroke.set { profile: "lens" | "taperStart" | "taperEnd" | "teardrop" }` untuk tarikan garis dinamis.
  - `stroke.widthPoint.set { id, t, left, right }` untuk menebalkan sisi bayangan luar dan menipiskan tepi yang terkena cahaya/lipatan dalam.
  - Built-in brush/style bila relevan (`calligraphic-nibs` -> `Pressure Pen` / `Fine Nib`, `Tapered Stroke`, atau `Stitches` untuk jahitan kulit).

### Fase E — Atomic Batch & Render Audit
- Kemas per kelompok layer dalam `command_batch` (`atomic: true`, referensi antar-objek `$N.id`).
- Verifikasi visual via `render_preview` di setiap akhir fase, simpan master `.vectorcraft` (`save_file`), lalu ekspor `@2x` PNG (`scale: 2`).

## 4. Style Resmi Terkunci — Style 2 (Revisi Bersih): Indie Boardgame Hand-Inked Cel-Shaded Print
*(Disetujui Dani pasca uji empiris 4 kandidat pada [shootout_4styles_full.png](file:///C:/Users/Dani/.gemini/antigravity/brain/b06c6078-d7d0-4686-a068-1a5b961f8f56/scratch/style_shootout/shootout_4styles_full.png), lalu disempurnakan dengan penghapusan total bintik-bintik/halftone dots sesuai arahan visual final)*

- **Garis Tinta Organik (Anti-Clipart Steril)**: Warna tinta sepia hangat `#23140d`; tambahkan live effect vektor `distort.roughen` (`relative: false, points: "smooth"`, `size: 0.65 pt, detail: 14` untuk kain/karakter; `size: 0.85 pt, detail: 12` untuk batu/arsitektur) serta kontur lengan menerus (*continuous sleeve* dengan lipatan siku halus alih-alih poligon terputus kaku).
- **Bayangan Cel Gouache Bersih (Tanpa Halftone Dots)**: Seluruh bayangan cel di dalam *Clipping Mask* dan gradasi langit memakai sapuan warna padat/transparan bersih (`0% addon.color.halftone`) agar kulit, layar, peti kayu, dan kain tetap tajam, halus, dan tidak berbintik.
- **Keterbacaan Tabel HP (`112×157 px`)**: Selalu tempatkan *radial atmospheric halo* pucat lembut di belakang kepala/bahu karakter (`blend: "Screen"`) plus tipis *rim light* pada bahu & tudung agar siluet peran langsung terpisah kontras di meja hijau 1280×720.
- **Detail Penceritaan Lingkungan**: Tambahkan kisi kayu jendela `2×2`, papan peti bergaris, bayangan kontak objek meja/lantai, garis jahitan tepi jubah (`_ _ _`), dan properti peran khas tanpa mengorbankan proporsi rig stickman.
