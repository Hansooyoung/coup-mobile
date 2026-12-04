# 08 — SOP Perspektif Kepala, Anatomi Wajah & Desain Potret di VectorCraft

Disarikan dari riset repositori GitHub populer:
- [`arlinamid/draw-better-svg`](https://github.com/arlinamid/draw-better-svg) (`references/joints-and-faces.md`, `references/form-and-light.md`, `scripts/lib/anatomy.mjs`)
- [`lucasfabs/loomis-generator`](https://github.com/lucasfabs/loomis-generator) & [`Plonq/draw-tools`](https://github.com/Plonq/draw-tools) (konstruksi kepala Loomis 3D & Asaro planes)
- [`StephanRaab/Art_Curriculum`](https://github.com/StephanRaab/Art_Curriculum) & workflow layer SVG/Illustrator MCP (`krVatsal/illustrator-mcp`, `storytold/vectorcraft`)

---

## 1. Root Cause Mengapa Wajah Vector Terlihat Aneh/Datar

Berdasarkan audit langsung potret karakter sebelumnya (`audit_all_5_cards_final.png`), ditemukan 6 cacat struktural yang selalu membuat wajah terlihat seperti stiker 2D kaku:
1. **Tanpa Bidang Samping (*Side Plane*) & Garis Tengah 3D**: Cranium digambar sebagai oval datar dengan garis bayangan vertikal lurus di tengah wajah, bukan bola berpotongan bidang temporal (`|x| = 0.78 R`).
2. **Mata Stiker Datar**: Sclera putih sejajar tanpa cekungan *eye socket* di bawah *brow ridge*, kelopak atas tidak memotong bagian atas iris, tanpa ketebalan tepi kelopak, lipatan kelopak, *limbal ring*, maupun kilau hidup konsisten.
3. **Hidung Huruf `L` Polos**: Digambar hanya dua garis siku tipis; tidak memiliki *keystone* pangkal, punggung hidung (*bridge*), bidang miring sisi bayangan (*nose side plane*), dua cuping (*alar wings*), serta bayangan jatuh di *philtrum*.
4. **Mulut & Dagu Tanpa Volume**: Tidak ada lekukan *philtrum*; bibir atas tidak dibagi dua bidang miring (*cupid's bow*) lebih gelap dari bibir bawah; tidak ada bayangan cekungan tepat di bawah bibir bawah (*mentolabial sulcus*).
5. **Leher & Rahang Terpotong**: Rahang terlalu mengotak (*jaw wings*) dan tidak melempar bayangan jelas ke leher; leher kehilangan kemiringan anatomi dari dasar tengkorak + otot *sternocleidomastoid (SCM)*.
6. **Ketebalan Garis & Warna Seragam**: Ketebalan garis sama rata di area terang dan gelap; bayangan kulit memakai cokelat/abu-abu kusam tanpa *warm SSS transition* maupun *reflected bounce light*.

---

## 2. Matematika Proporsi Kepala Loomis 3D (`R = radius cranium`)

Dalam koordinat lokal kepala (`x`: kanan karakter / kiri di kamera pada pandangan depan, `y`: ke bawah, `z`: ke arah wajah), sebelum diputar sudut `(yaw, pitch, roll)`:

| Landmark | Koordinat / Rumus (`T = 0.68 R`) | Catatan Anatomi & Perspektif |
|---|---|---|
| Pusat Cranium | `(0, 0, 0)`, bola radius `R` | Diiris datar di pelipis kiri/kanan pada `|x| ≈ 0.78 R`. |
| Garis Alis (`Brow Line`) | `y = 0` | Membungkus melengkung permukaan bola (`y` bergeser oleh `pitch`). |
| Garis Rambut (`Hairline`) | `y = -T = -0.68 R` | Sepertiga atas wajah: `-0.68 R -> 0`. |
| Dasar Hidung (`Nose Base`) | `y = +T = +0.68 R` | Sepertiga tengah: `0 -> +0.68 R`. |
| Dagu (`Chin`) | `y = +2T = +1.36 R`, `z ≈ 0.60 R` | Sepertiga bawah: `+0.68 R -> +1.36 R`. Satu massa rahang menyempit mulus (*tanpa takik "sayap" rahang*). |
| Mata (`Eyes`) | `y ≈ +0.22 R`, `|x| = 0.34 R`, radius bola `0.13 R` | Jarak antarmata = `1` lebar mata. Sisi jauh terkompres horizontal pada sudut `yaw != 0` (*foreshortening*) & tepi pangkal hidung mulai tumpang-tindih di atas sudut dalam mata jauh saat `yaw >= 22°`. |
| Mulut (`Mouth`) | `y ≈ +0.92 R` (~1/3 dari hidung ke dagu) | Membungkus silinder rahang (`z = 0.95 - 0.12*a^2`). Sudut mulut diangkat tipis agar tidak terkesan murung pasif. |
| Telinga (`Ears`) | `|x| ≈ 0.80 R`, `y ∈ [0, +0.68 R]`, `z ≈ -0.12 R` | Menempel tepat pada *side plane* di belakang garis tengah samping, antara garis alis dan dasar hidung. Telinga sisi jauh **tersembunyi** saat `|yaw| > 15°`. |
| Leher (`Neck`) | Menghubung dari dasar tengkorak (`z ≈ -0.25 R`) turun miring ke depan bahu | Tulang rahang bawah melempar bayangan jatuh gelap langsung ke leher atas; beri indikasi garis miring otot *SCM* ke pangkal leher (*sternal notch*). |

---

## 3. Bidang Asaro (*Planes of the Head*) & Pencahayaan 5 Nilai

Kunci gaya potret **semi-realistis / boardgame ilustratif** adalah memetakan satu arah cahaya utama (misal `45°` dari atas-kiri-depan: `L = (-0.64, -0.62, 0.45)`) ke **5 Zona Nilai**:
1. **Light / Specular**: Dahi depan, *bridge* hidung, puncak tulang pipi (*zygomatic prominence*), bibir bawah bagian atas, dagu depan, dan titik kilau tajam (*highlight*) putih/krem pada iris mata.
2. **Halftone Midtone**: Area wajah yang berbelok menjauh dari sudut cahaya utama (`frontal cheeks`, `philtrum` sisi terang, pelipis terang).
3. **Warm SSS Terminator Band**: Pita sempit kemerahan/peach hangat tepat di perbatasan terang–gelap; membuat kulit terasa hidup (*subsurface scattering*), bukan abu-abu mati.
4. **Core Shadow (Cool/Saturated)**: Bidang samping kepala (*temple + side jaw*), sisi gelap *bridge* hidung & bawah ujung hidung, cekungan kelopak atas di bawah *brow ridge*, bibir atas yang menghadap ke bawah, serta cekungan bawah bibir bawah (*mentolabial sulcus*). Gunakan warna dalam berona hangat-plum/sepia (`#9c5e54` / `#7d474a`), **bukan hitam polos**; haluskan tepi bayangan pipi lebar dengan `blur.gaussian` ringan (`radius: 2.0–3.2 pt`) di dalam *clipping mask*.
5. **Reflected Bounce Light + Jaw Cast Shadow**: Tepi bawah rahang pada sisi gelap mendapat pantulan tipis hangat/sejuk tipis dari bahu, sementara tepat di bawah rahang terdapat **bayangan jatuh gelap (*occlusion*) ke atas leher**.

---

## 4. Arsitektur Layer & Teknik VectorCraft Lanjutan

Gunakan urutan layer dan fitur asli `vectorcraft-cli` agar setiap fitur wajah akurat dan bersih:
1. **`L01_Loomis_Rig` (Construction Guide, opsional toggle/audit)**: Bola cranium terpotong, elips *side plane*, *curved midline* + garis sepertiga wajah.
2. **`L02_Hair_Back & Neck`**: Siluet leher + otot miring + bahu/kerah + massa rambut belakang.
3. **`L03_Head_Silhouette & Planes` (`object.clippingMask.make`)**:
   - Base siluet kepala (`jaw + cranium mulus`),
   - Clip bayangan *side-plane* & tulang pipi (`blur.gaussian` `radius: 2.5`),
   - Clip *brow ridge socket shadows*, *nose wedge side shadow + underside shadow*, bayangan bawah bibir bawah,
   - Clip pita *SSS peach-coral* di sepanjang terminator dan highlight kening/tulang pipi/hidung.
4. **`L04_Eyes_Nose_Lips_Ears`**:
   - **Mata**: Sclera berbentuk *almond* menyudut (`#fef9f0`), bayangan kelopak atas di tepi atas sclera, iris bulat dengan *radial gradient* + pupil + *catchlight* searah sumber cahaya, tepi garis bulu mata atas **tebal meruncing** (`stroke.widthPoint.set` tebal di tengah-luar, tipis ke sudut hidung!), garis kelopak bawah sangat tipis, lipatan kelopak atas (*upper crease*), dan alis melengkung mengikuti kontur tulang alis.
   - **Hidung**: Jangan menggambar huruf `L` rata! Gabungkan bentuk bayangan sisi hidung, *philtrum dimple*, cuping hidung lembut, lubang hidung elips halus (*occlusion dark sepia*, bukan hitam pekat), dan kilau halus *bridge/tip*.
   - **Mulut**: *Upper lip* dua belahan miring bernada lebih gelap dari kulit, garis belah bibir bervariasi tebal di tengah & sudut (*cupid's bow* tegas), *lower lip* lebih cerah dengan *bounce highlight*, dan bayangan bawah bibir.
5. **`L05_Hair_Front & Variable Lineweight`**:
   - Massa rambut depan membungkus volume tengkorak (bukan helm kaku; ada *overlapping locks* mengikuti arah tumbuh + bayangan rambut di dahi) dan aksesoris/topi.
   - **Variable Line Weight (`stroke.set profile` + `stroke.widthPoint.set`)**: Sisi bayangan rahang & tumpang-tindih garis rambut/kerah memakai ketebalan lebih tinggi (`2.0–2.8 pt`), sisi terkena cahaya & batas hidung/bibir luar memakai garis halus (`0.7–1.2 pt`) atau tanpa outline keras.

---

## 5. Protokol Audit Mandiri ("Pandangan User Kritis")

Setiap ronde latihan wajib diaudit terhadap **5 Uji Persepsi**:
1. **Loomis Alignment Check**: Apakah mata terletak tepat pada garis horisontal `y ≈ +0.22 R`, kedua sudut mata mengikuti lengkung silinder kepala, hidung berakhir di `+0.68 R`, mulut di `+0.92 R`, dan telinga berada di zona `brow–nose`?
2. **Grayscale Value & Light Consistency Check**: Ketika gambar diubah ke hitam-putih (*desaturate*), apakah 3D form kepala (bola kening, cekungan mata, *wedge* hidung, *side plane*, dagu, leher) masih terbaca dengan **satu arah cahaya konsisten** tanpa bergantung pada garis luar?
3. **2-Tone Shadow Shape Check**: Pada ambang dua nada, apakah bentuk bayangan terbaca logis seperti wajah manusia bermassa 3D (bukan bercak datar atau penggaris membelah wajah)?
4. **Feature Craft Zoom (`200%`)**: Apakah mata terlihat hidup (bukan tempelan oval datar), hidung punya volume, dan bibir menyatu ke wajah tanpa seperti tempelan?
5. **Thumbnail Card Readability (`64×64` / `112×157`)**: Apakah ekspresi dan kepribadian karakter tetap terbaca kuat dari jarak jauh di layar HP?
