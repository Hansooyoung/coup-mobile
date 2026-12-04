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
