# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Version `0.1.0-dev` indicates active pre-release development; no stable release (`1.0.0`) has been published yet.

## [Unreleased] (`0.1.0-dev`)

### Added
- Authoritative Coup rules state machine (`CoupEngine`) for 2–6 players covering all five roles (Duke, Assassin, Captain, Ambassador, Contessa), Challenges, Counter-Blocks, Exchange, 10-coin mandatory Coup, and turn/interrupt fallbacks.
- Heuristic AI opponent module (`CoupBot`) with four personality difficulty modes (`Easy`, `Normal`, `Hard`, `Tricky`).
- Local network multiplayer (`CoupNetwork`) using ENet RPCs, UDP LAN broadcast discovery (port `7778`), direct IP connect (port `7777`), session-token reconnect handling, and server-validated table chat.
- Landscape 2–6 player tabletop UI (`MainMenuScreen`, `LanLobbyScreen`, `GameTableScreen`, `LoadingOverlay`, `ModalsController`, `TableSurface`, `TableAnimator`) with action callouts, targeting beams, coin transfers, card burn dissolves, separated top-bar Emotes/Chat, and procedural/synthesized WAV audio cues.
- Headless verification suites (`tests/test_coup_engine.gd`, `tests/test_runner.gd`, and adversarial 5-layer `tests/test_bug_hunt.gd`) covering rules assertions, 250-match bot simulations, 120-match card-conservation/privacy fuzzing, orphan leak checks, and multi-resolution UI geometry verification across 16:9, 20:9, and 4:3 viewports.
- Mobile-responsive HUD architecture (`UiLayoutHelper`) with dynamic `DisplayServer.get_display_safe_area()` margins, adaptive 2–6P opponent seat sizing, 48dp minimum touch targets across menus/lobby/tabletop, a public **Claim History** ledger (`LedgerDrawer`) with exposed dead-card counters, a `1x`/`2x` bot pacing toggle, and handheld haptic cues.
- Unified Settings & localization system (`CoupLocale`, `ModalsController.show_settings_modal`) with persistent `user://settings.cfg` config, English default + live Bahasa Indonesia toggle across menus/lobby/tabletop/modals, player name and 4-crest avatar picker (`Bard`, `Knight`, `Merchant`, `Alchemist`), Music/Sound toggles, compact `MainMenu` profile card, and consolidated `GameTable` top-bar Settings button.
- Original deck sources, UI design documents, and rules architecture specifications (`assets/`, `design/`, `research/`).
- Android export preset (`game/export_presets.cfg`) targeting `arm64-v8a` & `armeabi-v7a` (minSdk `24`, targetSdk `36`, immersive sensor landscape, LAN `INTERNET` + Wi-Fi multicast permissions) with headless debug `.apk` build verification (`game/build/android/coup-mobile-0.1.0-dev.apk`).

### Fixed
- Synced `GameTableScreen` interrupt countdown (`_interrupt_started_ver`) across consecutive interrupt phases (`BLOCK` → `BLOCK_CHALLENGE`) so timers match the modal deadline instead of prematurely auto-passing.
- Prevented non-urgent turn updates from forcibly closing the mid-match `Settings` modal, freed dynamic modal rows immediately (`remove_child` + `queue_free`), updated `_dialog_panel` pivot on resize, and restored keyboard focus on `Lose Card` / `Exchange` cards.
- Eliminated `TestRunner` teardown leak (`2 ObjectDB instances` / `AudioStreamWAV` still in use) by fixing early `_live_stage == 2` exit frame timing and disconnecting `Viewport.size_changed` closures on exit in `UiLayoutHelper`.
- Fixed 120-match adversarial fuzzer in `test_bug_hunt.gd` (`decide_reaction` `"type"` key) so Challenge and Block reactions execute in fuzz runs, plus added regression assertions for sanitization, locale parity, interrupt timer reset, and `48dp` lobby bot removal targets.
- Relocated `TargetHintLabel` cleanly below Treasury/Deck, anchored `SeatPlate` `TargetReticle` around player portraits instead of overlapping coin numbers, widened top-bar `SettingsButton` (`146px`) so `"Pengaturan"` never crushes its gear icon, enlarged LAN Lobby bot removal buttons to `48dp`, localized Chronicle/Ledger/Toast/Spotlight/Callouts/LAN Lobby statuses, and synced LAN Host profile changes on `Play Again`.
- Eliminated the remaining `2 ObjectDB instances` / `1 resource` dummy-audio teardown warning in `tests/test_bug_hunt.gd` so all headless suites exit cleanly with zero leaks.
