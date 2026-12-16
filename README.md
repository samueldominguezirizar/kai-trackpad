<p align="center"><img src="docs/icon.webp" width="104" alt="KAI Trackpad icon"></p>

# KAI Trackpad

**One-finger edge gestures for the Mac trackpad.** Swipe along an edge and you get brightness, volume, track skipping, spaces, desktop or play/pause — without leaving the keyboard or reaching for a mouse.

It is free, MIT-licensed, and built to be read: no account, no telemetry, no dependencies, and about 1,500 lines split into six files. If something gets in your way, you can fix it and send it back.

<p align="center"><img src="docs/board.webp" width="760" alt="KAI Trackpad design board"></p>


<p align="center"><img src="docs/demo.gif" width="380" alt="The HUD showing volume, brightness and a track change"></p>

## Gestures

| Where you start | What you do | Result |
|---|---|---|
| Left edge | Swipe up or down | Screen brightness |
| Right edge | Swipe up or down | Output volume |
| Top edge | Swipe left or right | Previous / next track |
| Bottom edge | Swipe left or right | Previous / next desktop |
| Bottom-left corner | Swipe up | Show desktop |
| Bottom-right corner | Swipe up | Play / pause |

Every zone can be reassigned to any action (or to *None*) and has its own sensitivity. Zones never fight each other: the direction of the swipe decides which one wins.

### Smart media routing

Play/pause, next and previous go to whichever app actually owns the system's Now Playing session — Spotify, Music, YouTube in a browser, and so on — instead of pressing a blind media key. The HUD shows the app's icon and name so you can see where the command went, and when nothing is playing the gesture does nothing rather than opening Music by accident. Turn it off under **Smart media control** in the settings window to go back to plain system media keys.

### Update notices

Once a day the app reads the public GitHub release feed for this repository. When a newer version exists it shows **Update available** in the menu and in the settings window, with a button that opens the release, and posts one local notification per version. That version check is the app's only network request: no account, no identifiers, no telemetry. You can turn it off under **Updates** in the settings window, or run **Check for updates…** from the menu at any time. Downloads and installs stay manual.

## The interface

A small heads-up display appears where you are looking, over the Dock, and disappears as soon as you stop. It is a translucent system panel, so it picks up whatever is behind it.


The settings window shows a live map of the trackpad: touch it and you see the trail, with the zone that is about to fire highlighted. The row for that gesture flashes in blue at the same time, which makes tuning the sensitivity a two-second job instead of a guessing game.

<p align="center"><img src="docs/settings.webp" width="560" alt="Settings window"></p>

## Requirements

- macOS 13 or later, **Apple silicon or Intel**. Releases ship a universal binary.
- A built-in or Magic Trackpad. Gestures read raw multitouch data, so a mouse will not work.
- Accessibility permission for the media, spaces and desktop gestures.
- Xcode command line tools, only if you build it yourself (`xcode-select --install`).

The interface is in **English and Spanish** and follows the language of your Mac.

## Install

Download `KAI-Trackpad-1.3.1.zip` from the [latest release](https://github.com/samueldominguezirizar/kai-trackpad/releases/latest), unzip it and drag `KAI Trackpad.app` into `/Applications`.

The app is signed locally, not with a Developer ID, so the first launch is blocked: right-click the app in Finder and choose **Open**, or run

```sh
xattr -dr com.apple.quarantine "/Applications/KAI Trackpad.app"
```

To build it yourself instead:

```sh
git clone https://github.com/samueldominguezirizar/kai-trackpad.git
cd kai-trackpad
./build.sh          # builds, signs locally and installs to /Applications
```

Either way it opens a short welcome window the first time: an example gesture and the Accessibility request. After that it lives in the menu bar and opens its settings window when you launch it.

If macOS refuses to open it, because the app is signed locally rather than with a Developer ID, right-click it in Finder and choose **Open** once, or run:

```sh
xattr -dr com.apple.quarantine "/Applications/KAI Trackpad.app"
```

### Permissions

Open **System Settings → Privacy & Security → Accessibility** and enable **KAI Trackpad**. Brightness and volume work without it; tracks, spaces, show desktop and play/pause do not.

> Rebuilding the app with `./build.sh` while it is signed ad-hoc produces a new identity, and macOS drops the old permission: remove the entry from the list and add it again. The settings window and the welcome window tell you which state you are in with a green or orange dot.

### If you rebuild often

A local code-signing certificate keeps the identity stable, so the permission survives every rebuild. Create one once (no Apple Developer account needed) and `build.sh` will use it automatically:

```sh
./scripts/local-cert.sh
./build.sh
```

The certificate is self-signed and only valid on this Mac, which is all a personal build needs.

Brightness and volume work with no permission at all, so you can try the app before deciding.

### Uninstall

Quit from the menu bar, then delete `/Applications/KAI Trackpad.app` and remove it from the Accessibility list. Preferences live in `~/Library/Preferences/local.kai.trackpad.plist`.

## Menu bar

- **Configurar gestos…** — settings window (⌘,).
- **Pausar / Reanudar** — stops every gesture; the icon dims so you know.
- **Abrir al iniciar sesión** — registers the app as a login item and stops opening the window on boot.
- **Permitir control de macOS…** — opens the Accessibility pane.
- **Salir** (⌘Q).

## How it works

A single Swift/AppKit app (with a small Objective-C bridge for the private frameworks) and no dependencies:

- `Sources/Device.c` reads raw contact frames from `MultitouchSupport` and drives the built-in display through `DisplayServices`; volume goes through CoreAudio.
- `Sources/Media.m` and `Sources/Media.h` bridge to `MediaRemote` at runtime: they ask which app owns Now Playing and send commands straight to it. `Sources/NowPlaying.swift` holds that routing and the system-media-key fallback.
- `Sources/Version.swift` compares semantic versions; `Sources/Updates.swift` checks the GitHub release feed and shows the notices.
- `Sources/Localization.swift` holds the English strings; Spanish is the source language and the keys are the same literals the app stores in preferences, so nothing else had to change.
- `Sources/Model.swift` holds the zone geometry and the pure detection function `Zone.at(x, y, dx, dy, threshold)`, plus the media command mapping.
- `Sources/HUD.swift`, `Sources/Map.swift` and `Sources/Settings.swift` are the interface.
- `Sources/App.swift` wires gestures to actions, permissions, updates and the menu bar.

The detection bands are percentages of the trackpad, not pixels: 4 % on the sides, 7 % on the top and bottom edges, and 7 % per axis in the bottom corners. A gesture fires once the finger has travelled about 6 % of the surface in the expected direction.

## Tests

```sh
./test.sh
```

Seventeen checks over the detection geometry, the thresholds, the action table, the media command mapping, the direction of the Tracks zone and version comparison. They need no trackpad and no permissions, and they run on every push in GitHub Actions.

## Limitations, stated plainly

- It uses three **private frameworks** (`MultitouchSupport`, `DisplayServices` and `MediaRemote`). That is why it cannot be sandboxed, cannot be distributed on the App Store, and may break with a macOS update. If `MediaRemote` ever stops working, the media gestures fall back to the system media keys.
- Brightness only controls the **built-in display**.
- The interface exists in **English and Spanish only**; adding a language is one file (`Sources/Localization.swift`).
- The app is signed ad-hoc. There is no notarized binary: you build it, or you trust the release zip and open it once by hand.

## Roadmap

- Configurable band widths and per-zone on/off switches.
- Optional preset that ignores gestures during presentations.
- Haptic feedback when a discrete action fires.
- Multi-display brightness.

## Hacking on it

The app has no dependencies and no build system beyond `build.sh`. Everything you might want to change lives in one obvious place:

- **A new action** — one case in `Action` (`Sources/Model.swift`), one branch in `perform` (`Sources/App.swift`), one line in `Sources/Localization.swift`. The picker and the map pick it up on their own.
- **Zone geometry** — `Zone.rect` returns fractions of the trackpad, and `Zone.at(x, y, dx, dy, threshold)` is a pure function, so the tests cover it without hardware.
- **A new language** — copy `Sources/Localization.swift` and add the dictionary. The Spanish literals are the keys, which is why preferences survived the translation.
- **The HUD** — `Sources/HUD.swift` is one panel, one label and one bar.

Issues and pull requests are welcome: no CLA, no committee. Keep the style of the surrounding files, run `./test.sh` before opening one, and say which macOS version you tested on — this project touches private APIs, so the version matters.

## Credits

Built and maintained by **Samuel Domínguez Irizar** — [@samueldominguezirizar](https://github.com/samueldominguezirizar). It started as a tool for his own Mac and is published in case it is useful on yours.

No company, no funding, no telemetry. If it saves you a keyboard shortcut, the best thanks is a bug report or a pull request.

## License

MIT. See [LICENSE](LICENSE).
