# Coup Mobile (`0.1.0-dev`)

> [!NOTE]
> **Active Development — Pre-Release (`0.1.0-dev`)**: This repository holds an unreleased prototype under active development. Rules simulation, desktop gameplay, LAN networking, and Android debug `.apk` packaging (`export_presets.cfg`) work in Godot 4.7 on Windows; on-device physical Android touch & multi-phone Wi-Fi LAN testing remain pending before a tagged release. No stable release or version tag has been published yet.

**Coup Mobile** is an offline-first and local-network digital adaptation of the hidden-role bluffing card game *Coup* for 2–6 players, built with Godot 4.7 and GDScript. Players can practice solo against heuristic AI opponents or host a local match over Wi-Fi/LAN without an internet server.

## Current Status & Limitations

- **Version Stage:** `0.1.0-dev` (prototype / pre-release; breaking UI and protocol changes may still happen).
- **Verified Platform:** Windows desktop via Godot `4.7.2-stable` (headless test suites + live desktop GUI verification) and signed debug `.apk` export (`arm64-v8a` + `armeabi-v7a`, API `24`–`36`).
- **Pending Work:** Installing and testing the `.apk` on physical Android devices (touch ergonomics and multi-phone Wi-Fi LAN matches) and configuring release signing before tagging `0.1.0`.
- **Test Cleanliness:** All headless GDScript suites (`test_coup_engine`, `test_runner`, `test_bug_hunt`) pass and exit cleanly with zero ObjectDB or resource leaks.

## Key Features

- **Authoritative Rules Engine:** Full 2–6 player finite-state machine (`ACTION`, `ACTION_CHALLENGE`, `BLOCK`, `BLOCK_CHALLENGE`, `LOSE_CARD`, `EXCHANGE`, `GAME_OVER`) enforcing the 15-card deck, hidden hands, Assassin coin refund on bluff catch, and server turn timers.
- **Offline Solo Mode with AI Bots:** Four bot profiles (`Easy`, `Normal`, `Hard`, `Tricky`) integrated into both Solo matches and LAN bot slot-filling.
- **LAN Multiplayer (No Internet Required):** Host or join rooms over a local network using ENet RPCs with UDP discovery (`7778`), manual IP join (`7777`), and reconnect session tokens.
- **Interactive Tabletop Arena & Social Layer:** 2–6 seat horseshoe board layout (`1280×720` landscape base), action callout animations, curved coin transfers, challenge card-reveal spotlights, plus separated top-bar **Emotes** and **Table Chat** with seat speech bubbles.

## Quick Start

### Prerequisites
- [Godot Engine 4.7.2-stable](https://godotengine.org/) (`godot` / `Godot_v4.7.2-stable_win64.exe`)

### Run Locally
```powershell
# Launch the playable desktop prototype
godot --path game
```

### Run Tests
```powershell
# Re-import resources on first checkout
godot --headless --path game --import --quit

# Engine rules & 250-match bot simulation suite (227 assertions)
godot --headless --path game --script res://tests/test_coup_engine.gd

# Scene, asset, chat & 2P-6P seat geometry layout suite (585 assertions)
godot --headless --path game --script res://tests/test_runner.gd

# 5-layer FSM, 120-match fuzzing, sanitization, locale parity & UI lifecycle suite (5643 assertions)
godot --headless --path game --script res://tests/test_bug_hunt.gd
```

### Build Android Debug APK
```powershell
# Export signed debug APK (requires Godot 4.7.2 export templates + Android SDK)
godot --headless --path game --export-debug "Android" "build/android/coup-mobile-0.1.0-dev.apk"
```

<details>
<summary><strong>Technical Details & Repository Structure</strong></summary>

```text
coup-mobile/
├── CHANGELOG.md
├── LICENSE
├── README.md
├── assets/         # Editable VectorCraft deck sources & exported starter cards
├── design/         # Card art specifications, asset plans & UI composition scripts
├── research/       # Engine evaluation, Coup rules FSM & bot/LAN blueprints
└── game/           # Godot 4.7 project root
    ├── project.godot
    ├── audio/      # BGM/SFX bus layout
    ├── assets/     # Runtime card art, monochrome UI icons, fonts & WAV audio
    ├── scenes/     # Main, MainMenu, LanLobby, GameTable & reusable UI components
    ├── scripts/    # core/ (engine, bot, types), net/ (ENet+UDP), audio/, ui/
    ├── shaders/    # Card dissolve & cloth banner shaders
    └── tests/      # Headless unit, simulation, and UI geometry checks
```

</details>

<details>
<summary><strong>Ringkasan Bahasa Indonesia (Opsional)</strong></summary>

Proyek ini masih berada di tahap **pengembangan aktif (`0.1.0-dev`, belum rilis stabil)** untuk game kartu *Coup* (2–6 pemain) berbasis Godot 4.7 & GDScript. Fitur yang sudah berjalan meliputi mesin aturan penuh, mode Solo lawan AI (`Easy`–`Tricky`), multiplayer LAN tanpa internet (`ENet` + `UDP`), animasi aksi meja, pengaturan & lokalisasi EN/ID, fitur `Emote` & `Chat` terpisah dari panel aksi, serta packaging debug `.apk` Android (`game/export_presets.cfg`). Uji coba langsung multi-perangkat di ponsel Android dijadwalkan pada tahap berikutnya sebelum rilis `0.1.0`.

</details>

## License

Released under the [MIT License](LICENSE).
