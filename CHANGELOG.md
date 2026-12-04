# Changelog

All notable changes to this project are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Version `0.1.0-dev` indicates active pre-release development; no stable release (`1.0.0`) has been published yet.

## [Unreleased] (`0.1.0-dev`)

### Added
- Authoritative Coup rules state machine (`CoupEngine`) for 2–6 players covering all five roles (Duke, Assassin, Captain, Ambassador, Contessa), Challenges, Counter-Blocks, Exchange, 10-coin mandatory Coup, and turn/interrupt fallbacks.
- Heuristic AI opponent module (`CoupBot`) with four personality difficulty modes (`Easy`, `Normal`, `Hard`, `Tricky`).
- Local network multiplayer (`CoupNetwork`) using ENet RPCs, UDP LAN broadcast discovery (port `7778`), direct IP connect (port `7777`), session-token reconnect handling, and server-validated table chat.
- Landscape 2–6 player tabletop UI (`MainMenuScreen`, `LanLobbyScreen`, `GameTableScreen`, `LoadingOverlay`, `ModalsController`, `TableSurface`, `TableAnimator`) with action callouts, targeting beams, coin transfers, card burn dissolves, separated top-bar Emotes/Chat, and procedural/synthesized WAV audio cues.
- Headless verification suites (`tests/test_coup_engine.gd` and `tests/test_runner.gd`) covering rules assertions, 250-match bot simulations, asset/scene loading, and seat/overlay layout non-overlap checks.
- Original deck sources, UI design documents, and rules architecture specifications (`assets/`, `design/`, `research/`).
