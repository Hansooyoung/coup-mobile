# 09. Original Theme Spec — Editorial Gouache & Faceted Court (`Coup Mobile`)

Original theme specification calibrated directly against the visual DNA of the 3 editorial reference cards (`Duque`, `Capitão`, `Assassino`), built 100% originally for **Godot 4.7 Landscape Mobile (`1280×720`)** with **English titles** and strict **VectorCraft MCP sketch-first anatomy & perspective gates**.

---

## 1. Visual Language & Medium DNA (Strict Anti-Clipart Rules)

- **Monumental Edge-to-Edge Bust Framing (NO Tiny Puppets, NO Box Clutter)**:
  - Portraits fill **85–100% of card width** (`x: 8..292` on `300×420 pt` artboard) with large expressive heads (`R ≈ 38–44 pt`, `~30–38%` of card width) and broad draped shoulders bleeding cleanly off the bottom edge (`y: 414`) behind the mint banner.
  - All action symbols stay inside the lower Mint Brush Strip—do NOT shrink characters behind floating furniture/boxes.
- **Zero Heavy Cartoon Outlines**:
  - **NEVER** wrap coats, hats, collars, or outer silhouettes in thick `1.2–2 pt` comic black borders. Separation comes from **tonal contrast, painted brush edges, soft `blur.gaussian` chiaroscuro transitions inside clipping masks, and fine directional charcoal hatching (`0.35–0.8 pt`)**.
- **Warm Chiaroscuro & Painterly Hatching**:
  - Strong upper-left key light (`45°`) leaves lit facial planes near-paper-bright (`#FFFBF6`), transitioning through **saturated warm terminators** (crimson `#DC3644`, burnt terracotta `#C85A3D`, fiery amber `#F07240`) into deep cool-plum/slate core shadows.
  - Eyes are deep-set beneath strong expressive brow shadows (narrow calculating gaze with tiny light glints—never wide cartoonish sclera ovals).
- **Clean Paper Negative Space & Charcoal Halo**:
  - Upper card canvas stays clean off-white (`#FEFEFE` / `#F8F6F2`) with a crisp thin dark outer border (`2.0 pt`, `#141414`), soft blurred charcoal wash halo (`#A2A0A5`), and loose pen spiral lines behind the shoulder/head.
- **True Feathered Mint Wet-Brush Strip (`y: 334..392`)**:
  - Built from blurred watercolor under-wash + 30+ staggered horizontal dry-brush strokes (`#6AD5BC` / `#88EBD6` / `#49AE96` / `#B4F9E8`)—never a jagged saw-tooth polygon—topped with subtle corner flourishes and high-contrast dark silhouette icons + crimson-magenta `#D91B5C` block `X`.

---

## 2. Original 5-Role Cast (100% Original Poses & Angles)

| Role (English) | Title & Costume Accents | Original Monumental Bust Pose & Silhouette | Mint Banner Iconography |
| :--- | :--- | :--- | :--- |
| **Duke** | Magenta `#BB2258` + Royal Teal `#027BA1` / `#3B8E95` | **Commanding 3/4 turn right** (`yaw +24°, pitch -6°`): lean shrewd magistrate with asymmetric angular teal cap, sculptural open magenta stand-collar showing strong shadowed neck, silver-streaked hatched beard, dark plum coat with teal diagonal brush sweep | Hand + 3 Coins (`I`) `&` `X` over 2 Coins (`I`) |
| **Captain** | Vivid Azure `#00B0FF` + Navy `#233B57` / Teal `#11353F` | **Dynamic tilted 3/4 turn left** (`yaw -26°, pitch +4°`): sharp-jawed naval commander with asymmetric peaked officer beret, visible angled neck SCM tendon, diagonal brass-teal baldric across dark wool coat | Grabbing Hand + 2 Coins `&` `X` Grabbing Hand + 2 Coins |
| **Assassin** | Blood Crimson `#CE0D22` + Umber `#2B2523` & Amber `#F07240` | **Low-angle menacing tilt** (`yaw +20°, pitch +12°`): asymmetric faceted dark cowl draped cleanly around shadowed jawline & neck, deep hooded eyes peering under brow, amber-fiery facial hatching & warm gold chest glow | 3 Coins (`I`) `->` Skull |
| **Ambassador** | Emerald `#15803D` + Ochre Brass `#C27D2C` | **Poised slightly high-angle 3/4 left** (`yaw -22°, pitch +6°`): shrewd silver-templed diplomat with angular geometric half-rim spectacles, tall structured olive-ochre brocade coat lapel framing chin & neck | Two Swapping Cards (`<->`) `&` `X` Grabbing Hand + 2 Coins |
| **Contessa** | Royal Plum `#7E22CE` + Rose-Garnet `#E11D48` / `#D97706` | **Regal over-the-shoulder 3/4 turn** (shoulders turned right, head turning proudly back left `yaw -30°, pitch -4°`): sculpted geometric upswept coiffure + angular diadem, sweeping asymmetric evening collar framing slender neck & collarbone | Shield Ward `&` `X` over Dagger/Skull |

---

## 3. Card Back, Arena Table & UI Alignment

- **Card Back (`300 × 420 pt`)**: Dark charcoal-gouache ground (`#1B141B`) with crisp off-white geometric seal + subtle mint dry-brush ring (`#7CDDC6`).
- **Arena Table (`1280 × 720`)**: Deep textured slate-charcoal (`#171D26` -> `#0E131A`) so crisp white `#FEFEFE` cards stand out immediately (`>10:1` contrast).


## 5. Approved Cut-Paper Printmaking & Graphic Crayon Standard (Contessa Anchor)
Locked to `contessa_printmaking_shaded_card.png` (pure indie printmaking, zero smooth 3D semi-realism):

1. **Flat Cut-Paper / Stencil Shape Language**: Chest-to-waist framing (head ~24% of card height) with bold flat geometric/polygonal garments, collars, headwear, and expressive silhouettes — zero realistic 3D fabric draping and zero slick black comic outlines.
2. **Stark Paper-White Split by Saturated Graphic Crayon Blocks**: Lit face plane remains crisp unshaded off-white matte paper (`#FAF8F4`), sharply split by raw grainy **cerulean-cyan** & **fiery vermilion-orange** wax-crayon color blocks (bold risograph/printmaking contrast, never smooth airbrushed 3D shading).
3. **Minimal Indie Picture-Book Facial Features**: Simplified graphic eyes, angular nose wedge, flat lip block — zero photorealistic irises, eyelashes, or beauty-model shading.
4. **Monolithic Scraped Oil-Pastel Garments & Gold-Foil Flecks**: Deep dark obsidian/plum/navy/olive monolithic silhouettes enriched with scraped monoprint grain, flaky antique gold-ochre flecks, and 2–3 thin sketchy gold-chalk seam lines.
5. **Breathing Room & Background Doodles**: Clean matte white upper background with a soft cool-grey dry wash halo + loose delicate graphite pencil swirls behind the shoulder, keeping the top-right corner clear for vertical calligraphy.


## 6. 5-Card Unique Pose & Hand-Anatomy Lock (Anti-Clone Spec)
Rule: NEVER pass a full-body card as an uncropped style reference when generating another role — pass ONLY a cropped **texture & face-style swatch** (`scratch/printmaking_style_swatch.png`) so poses never bleed across characters. Every visible hand must be zoom-audited for exact 5-finger anatomy.

| Role | Locked Pose & Signature Gesture | Status |
|---|---|---|
| **Captain** | Broad squared trapezoidal naval shoulders, Napoleonic hand tucked into diagonal gold-flecked teal sash, scar notch on brow | **FINAL LOCKED** |
| **Assassin** | Dead-on frontal hunched faceted hood, masked lower face, centered fist gripping vertical crimson-gold dagger | **FINAL LOCKED** |
| **Contessa** | 3/4 left aristocratic poise; rework to ensure clear right arm/shoulder contour + anatomically correct **5-finger** gloved left hand | **QUEUED (1 call post-reset ~01:32 WIB)** |
| **Duke** | 3/4 right chin-up authoritative magistrate; broad heavy shoulders + flaky gold-foil lapels, **gloved hand planted firmly atop a vertical antique-gold scepter/cane pommel** (zero Contessa hand clone) | **QUEUED (1 call post-reset ~01:32 WIB)** |
| **Ambassador (Female)** | 3/4 left relaxed intellectual poise; braided olive-gold crown updo + round brass spectacles, **holding a rolled ivory treaty scroll with crimson wax seal** (5 fingers verified) | **QUEUED (1 call post-reset ~01:32 WIB)** |
