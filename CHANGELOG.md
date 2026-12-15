# Changelog

## Unreleased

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
