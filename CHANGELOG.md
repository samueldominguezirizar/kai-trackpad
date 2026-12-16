# Changelog

## 1.3.1 — 2026-12-15

- **Update notices.** Once a day the app reads the public GitHub release feed and, when a newer version exists, shows it in the menu bar menu and in a new **Updates** card in Settings, with a button that opens the release. One local notification per version, clicking it opens the release too.
- That version check is the only network request; it can be turned off with the switch in the Updates card, and **Check for updates…** in the menu runs it on demand.
- `--comprobar-actualizaciones` prints the current version, the latest release found and whether an update is available.
- `Sources/Version.swift` compares versions (`v` prefix and suffixes handled); `Sources/Updates.swift` holds the check and the notification.
- 17 tests, including version comparison.

## 1.3.0 — 2026-12-15

- **Smart media routing.** Play/pause, next and previous now ask `MediaRemote` which app owns the system's Now Playing session — Spotify, Music, YouTube in a browser, Spotifast… — and send the command to that app instead of pressing a blind media key. When nothing is playing the gesture does nothing, so Music or another app is no longer launched by accident.
- The HUD shows the receiving app's icon and name above the action, so it is clear where the command went.
- New **Smart media control** switch in the settings window (on by default). Turning it off restores the old system media keys; if `MediaRemote` is unavailable the app falls back to those keys automatically.
- `Sources/Media.h` / `Sources/Media.m` load `MediaRemote` at runtime; `Sources/NowPlaying.swift` holds the routing. `--diagnostico` now reports whether media routing is available and which app is the current player.
- 16 tests, including the media command mapping and the Tracks direction.

## 1.2.2 — 2026-12-15

- English design board, redrawn from the original mockup and corrected against the shipped window (660 × 843).
- "About KAI Trackpad" now credits the author and links to the repository instead of showing AppKit's generic panel.
- README: a Hacking on it section that says where to touch the code for a new action, a new zone, a new language or the HUD, and a Credits section.
- The README is now English only; the app itself stays in English and Spanish.
- `build.sh` uses a local code-signing certificate when one is available, so the Accessibility permission survives rebuilds instead of being tied to a throwaway ad-hoc hash.
- `scripts/local-cert.sh` creates that certificate in one command.

## 1.2.1 — 2026-12-15

- Universal binary: the release runs on Apple silicon and Intel Macs.
- English interface, chosen automatically from the system language; Spanish is still the source language and the translations live in `Sources/Localization.swift`.
- First-launch welcome window with an example gesture and a button that asks for Accessibility.
- The demo flag and every HUD text now go through the same translation table.
- `build.sh` compiles from a clean bundle, so leftovers from earlier builds can no longer break the signature, and it fails loudly if signing is impossible.
- Demo animation and refreshed English screenshots in the README.

## 1.2.0 — 2026-12-15

- New design: glass HUD with system material, monospaced values and a capsule level bar; settings window with a live trackpad map and per-zone sensitivity.
- The app is now a regular application: it appears in the Dock, Launchpad and Spotlight, has its own icon and a menu bar menu.
- Opening it without arguments shows the settings window instead of doing nothing.
- "Pistas" and "Escritorios" replace the old action names so they no longer truncate; saved preferences migrate automatically.
- Audio output is cached during a gesture instead of being re-enumerated on every frame.
- The menu bar icon dims when gestures are paused.
- Optional "open at login" via `SMAppService`.
- Trackpad trail clears itself when the finger lifts.
- Unit tests for the detection geometry and a GitHub Actions build.

## 1.1

- Volume, brightness, tracks, spaces, desktop and play/pause gestures with sensitivity control.
- Pause switch and Accessibility status indicator.

## 1.0

- First version: edge gestures with a simple HUD.
