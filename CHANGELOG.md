# Changelog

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
