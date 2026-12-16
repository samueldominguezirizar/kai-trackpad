import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore
import ServiceManagement

// MARK: - App

final class TrackpadApp: NSObject, NSApplicationDelegate {
    let defaults = UserDefaults.standard
    var item: NSStatusItem?
    var swipe: Swipe?
    var blocked = false
    var ready = false
    var settings: SettingsController?
    var onboarding: Onboarding?
    let hud = HUD()
    var touchFrames = 0
    var inputMonitor: Any?
    var paused: Bool {
        get { defaults.bool(forKey: "paused") }
        set { defaults.set(newValue, forKey: "paused") }
    }
    private var audio: AudioOutput?
    lazy var media = MediaRouter(app: self)
    lazy var updates = UpdateChecker(app: self)

    /// Reutiliza la salida de audio; solo la reconstruye si el dispositivo cambió.
    private func adjustAudio(_ delta: Float) -> Float? {
        if let audio, let level = audio.adjust(delta) { return level }
        audio = AudioOutput()
        return audio?.adjust(delta)
    }

    func action(for zone: Zone) -> Action {
        if let name = defaults.string(forKey: zone.rawValue),
           let action = Action(rawValue: name) { return action }
        switch zone {
        case .left: return .brightness
        case .right: return .volume
        case .top: return .tracks
        case .bottom: return .spaces
        case .desktopCorner: return .desktop
        case .corner: return .play
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        migrate()
        NSApp.setActivationPolicy(.regular)
        buildMainMenu()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item?.button?.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.fill", accessibilityDescription: "KAI Trackpad")
        start()
        updates.start()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(sleeping), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(woke), name: NSWorkspace.didWakeNotification, object: nil)
        inputMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.blocked = true
            self?.swipe = nil
        }
        if CommandLine.arguments.contains("--demo") {
            for (delay, step) in [(1.2, 0), (2.6, 1), (4.0, 2)] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    switch step {
                    case 0: self.hud.showLevel(symbol: ["speaker.wave.2.fill"], title: tr("Volumen"), percent: 42, level: 0.42)
                    case 1: self.hud.showLevel(symbol: ["sun.max.fill"], title: tr("Brillo"), percent: 78, level: 0.78)
                    default: self.hud.showAction(symbol: ["forward.end.fill"], text: tr("Siguiente pista"))
                    }
                }
            }
        }
        if CommandLine.arguments.contains("--diagnostico") {
            let brightness = screenBrightness()
            let audio = AudioOutput().flatMap { $0.level($0.elements[0]) }
            print("Trackpad=\(ready) Brillo=\(brightness) Volumen=\(audio.map { String($0) } ?? "no disponible") Accesibilidad=\(AXIsProcessTrusted()) Medios=\(KAI_mediaRemoteAvailable() ? "disponible" : "no disponible")")
            fflush(stdout)
            KAI_currentPlayer { bundle, name, pid in
                let client = bundle.map { "\(name ?? $0) (\($0)) pid=\(pid)" } ?? "ninguno"
                print("Reproductor=\(client)")
                fflush(stdout)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                print("Cuadros con contacto=\(self.touchFrames)")
                NSApp.terminate(nil)
            }
        } else if CommandLine.arguments.contains("--probar-medios") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.media.perform(.play, positive: true)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { NSApp.terminate(nil) }
        } else if CommandLine.arguments.contains("--comprobar-actualizaciones") {
            updates.check(force: true, notify: false) { update in
                let latest = self.updates.latestVersion ?? "desconocida"
                if let update {
                    print("Actualización=\(update.version) (actual \(self.updates.currentVersion), última \(latest)) \(update.url.absoluteString)")
                } else {
                    print("Actualización=ninguna (actual \(self.updates.currentVersion), última \(latest))")
                }
                fflush(stdout)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { NSApp.terminate(nil) }
        } else if CommandLine.arguments.contains("--ajustes") {
            openSettings()
        } else if !CommandLine.arguments.contains("--demo") {
            if !defaults.bool(forKey: "onboardingVisto") {
                showOnboarding()
            } else if defaults.object(forKey: "abrirAjustesAlIniciar") as? Bool ?? true {
                // Abrir desde Launchpad, Spotlight o el Dock debe mostrar algo.
                openSettings()
            }
        }
    }

    func migrate() {
        let renames: [(String, String)] = [
            ("Pista anterior / siguiente", Action.tracks.rawValue),
            ("Cambiar de escritorio", Action.spaces.rawValue)
        ]
        for zone in Zone.allCases {
            guard let value = defaults.string(forKey: zone.rawValue) else { continue }
            for (old, new) in renames where value == old {
                defaults.set(new, forKey: zone.rawValue)
            }
        }
    }

    func start() {
        ready = startTrackpad { count, identifier, x, y in
            (NSApp.delegate as? TrackpadApp)?.receive(count, identifier, x, y)
        }
        updateMenu()
    }

    @objc func sleeping() {
        stopTrackpad()
        swipe = nil
        blocked = false
    }

    @objc func woke() { start() }

    func applicationWillTerminate(_ notification: Notification) {
        if let inputMonitor { NSEvent.removeMonitor(inputMonitor) }
        stopTrackpad()
    }

    func updateMenu() {
        let menu = NSMenu()
        let title = !ready ? tr("Trackpad no disponible") : paused ? tr("Gestos en pausa") : tr("Gestos activos")
        let state = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        state.isEnabled = false
        menu.addItem(state)
        menu.addItem(.separator())
        for (label, selector) in [
            (tr("Configurar gestos…"), #selector(openSettings)),
            (paused ? tr("Reanudar") : tr("Pausar"), #selector(togglePause))
        ] {
            let entry = NSMenuItem(title: label, action: selector, keyEquivalent: "")
            entry.target = self
            menu.addItem(entry)
        }

        let login = NSMenuItem(title: tr("Abrir al iniciar sesión"), action: #selector(toggleLoginItem), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        if let update = updates.available {
            let entry = NSMenuItem(title: tr("Actualización disponible") + ": " + update.version,
                                   action: #selector(openUpdate), keyEquivalent: "")
            entry.target = self
            menu.addItem(entry)
        }
        let checkUpdates = NSMenuItem(title: tr("Buscar actualizaciones…"),
                                      action: #selector(checkForUpdates), keyEquivalent: "")
        checkUpdates.target = self
        menu.addItem(checkUpdates)
        menu.addItem(.separator())

        for (label, selector) in [
            (tr("Permitir control de macOS…"), #selector(requestAccess)),
            (tr("Salir"), #selector(quit))
        ] {
            let entry = NSMenuItem(title: label, action: selector, keyEquivalent: "")
            entry.target = self
            menu.addItem(entry)
        }

        item?.menu = menu
        item?.button?.appearsDisabled = paused
        item?.button?.toolTip = title
    }

    @objc func toggleLoginItem() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
                defaults.set(true, forKey: "abrirAjustesAlIniciar")
            } else {
                try SMAppService.mainApp.register()
                // Al arrancar con el sistema no hace falta abrir la ventana.
                defaults.set(false, forKey: "abrirAjustesAlIniciar")
            }
        } catch {
            hud.showAction(symbol: ["exclamationmark.triangle.fill"], text: tr("No se pudo cambiar el inicio"))
        }
        updateMenu()
    }

    @objc func checkForUpdates() {
        updates.check(force: true) { [weak self] _ in self?.settings?.refreshUpdates() }
    }

    @objc func openUpdate() {
        if let update = updates.available { updates.open(update) }
    }

    @objc func togglePause() {
        setPaused(!paused)
    }

    func setPaused(_ value: Bool) {
        paused = value
        settings?.setEnabled(!value)
        blocked = true
        swipe = nil
        updateMenu()
    }

    @objc func requestAccess() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        if !AXIsProcessTrustedWithOptions([key: true] as CFDictionary) {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    @objc func quit() { NSApp.terminate(nil) }

    func receive(_ count: Int32, _ identifier: Int32, _ x: Float, _ y: Float) {
        if let settings, settings.window.isVisible, !settings.window.isMiniaturized {
            settings.updateMap(count: count, x: x, y: y)
        }
        if count == 0 {
            swipe = nil
            blocked = false
            return
        }
        touchFrames += 1
        guard count == 1, !paused else {
            blocked = true
            swipe = nil
            return
        }
        guard !blocked, x.isFinite, y.isFinite else { return }
        guard var current = swipe else {
            swipe = Swipe(identifier: identifier, x: x, y: y, zone: nil, last: 0)
            return
        }
        guard identifier == current.identifier else {
            blocked = true
            swipe = nil
            return
        }
        guard !current.fired else { return }
        let dx = x - current.x
        let dy = y - current.y
        guard let zone = current.zone ?? Zone.at(current.x, current.y, dx: dx, dy: dy, threshold: activationThreshold) else { return }
        let delta = zone.horizontal ? dx : dy
        if current.action == nil {
            current.zone = zone
            current.action = action(for: zone)
            current.last = delta.sign == .minus ? -zone.threshold : zone.threshold
            settings?.map.highlight(zone)
            settings?.flash(zone)
        }
        guard let action = current.action, action != .none else {
            blocked = true
            return
        }
        if action.continuous {
            let movement = delta - current.last
            guard abs(movement) >= 0.016 else {
                swipe = current
                return
            }
            adjust(action, by: movement * Float(sensitivity(for: zone)))
            current.last = delta
        } else {
            perform(action, positive: delta > 0)
            current.fired = true
        }
        swipe = current
    }

    func adjust(_ action: Action, by delta: Float) {
        if action == .volume {
            guard let level = adjustAudio(delta) else {
                hud.showAction(symbol: ["exclamationmark.triangle.fill"], text: tr("La salida de audio no admite ajuste"))
                return
            }
            let percent = Int((level * 100).rounded())
            let symbol: [String]
            switch percent {
            case 0: symbol = ["speaker.slash.fill"]
            case 1..<34: symbol = ["speaker.wave.1.fill"]
            case 34..<67: symbol = ["speaker.wave.2.fill"]
            default: symbol = ["speaker.wave.3.fill"]
            }
            hud.showLevel(symbol: symbol, title: tr("Volumen"), percent: percent, level: CGFloat(level))
            return
        }
        let current = screenBrightness()
        let value = min(1, max(0.02, current + delta))
        guard current >= 0, setScreenBrightness(value) else {
            hud.showAction(symbol: ["exclamationmark.triangle.fill"], text: tr("Brillo no disponible"))
            return
        }
        let percent = Int((value * 100).rounded())
        hud.showLevel(symbol: value < 0.35 ? ["sun.min.fill"] : ["sun.max.fill"],
                      title: tr("Brillo"), percent: percent, level: CGFloat(value))
    }

    func perform(_ action: Action, positive: Bool) {
        guard AXIsProcessTrusted() else {
            hud.showAction(symbol: ["lock.fill"], text: tr("Activa Accesibilidad para este gesto"))
            return
        }
        if action == .spaces {
            let key: CGKeyCode = positive ? 124 : 123
            postShortcut(key, flags: .maskControl)
            hud.showAction(symbol: ["rectangle.on.rectangle"], text: positive ? tr("Escritorio siguiente") : tr("Escritorio anterior"))
            return
        }
        if action == .desktop {
            let domain = defaults.persistentDomain(forName: "com.apple.symbolichotkeys")
            let hotkeys = domain?["AppleSymbolicHotKeys"] as? [String: [String: Any]]
            let shortcut = hotkeys?["36"]
            guard shortcut?["enabled"] as? Bool != false else {
                hud.showAction(symbol: ["exclamationmark.triangle.fill"], text: tr("Activa el atajo Mostrar escritorio"))
                return
            }
            let value = shortcut?["value"] as? [String: Any]
            let keys = value?["parameters"] as? [Int]
            let key = keys.flatMap { $0.count == 3 ? CGKeyCode(exactly: $0[1]) : nil } ?? 103
            let flags = keys.flatMap { $0.count == 3 ? UInt64(exactly: $0[2]) : nil } ?? 0
            postShortcut(key, flags: CGEventFlags(rawValue: flags))
            hud.showAction(symbol: ["rectangle.dashed"], text: tr("Mostrar escritorio"))
            return
        }
        if action == .play || action == .next || action == .previous || action == .tracks {
            media.perform(action, positive: positive)
            return
        }
    }

    func postShortcut(_ key: CGKeyCode, flags: CGEventFlags) {
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: down)
            event?.flags = flags
            event?.post(tap: .cghidEventTap)
        }
    }

    // MARK: menú principal

    private func buildMainMenu() {
        let main = NSMenu()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: tr("Acerca de KAI Trackpad"),
                        action: #selector(showAbout), keyEquivalent: "")
        appMenu.addItem(.separator())
        let configure = NSMenuItem(title: tr("Configurar gestos…"), action: #selector(openSettings), keyEquivalent: ",")
        configure.target = self
        appMenu.addItem(configure)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: tr("Ocultar KAI Trackpad"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = NSMenuItem(title: tr("Ocultar otros"), action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(hideOthers)
        appMenu.addItem(withTitle: tr("Mostrar todo"), action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: tr("Salir de KAI Trackpad"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        main.addItem(appItem)

        let windowMenu = NSMenu(title: tr("Ventana"))
        windowMenu.addItem(withTitle: tr("Minimizar"), action: #selector(NSWindow.miniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: tr("Cerrar"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let windowItem = NSMenuItem(title: tr("Ventana"), action: nil, keyEquivalent: "")
        windowItem.submenu = windowMenu
        main.addItem(windowItem)

        NSApp.mainMenu = main
        NSApp.windowsMenu = windowMenu
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return true
    }

    func showOnboarding() {
        if let onboarding {
            onboarding.show()
            return
        }
        let controller = Onboarding(app: self)
        onboarding = controller
        controller.show()
    }

    /// Panel «Acerca de» con el autor y el repo, en vez del genérico de AppKit.
    @objc func showAbout() {
        let name = NSMutableAttributedString(string: "Samuel Domínguez Irizar\n", attributes: [
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: NSColor.labelColor
        ])
        name.append(NSAttributedString(string: "github.com/samueldominguezirizar\n", attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
            .link: URL(string: "https://github.com/samueldominguezirizar")!
        ]))
        name.append(NSAttributedString(string: "MIT · sin cuenta, sin telemetría", attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.tertiaryLabelColor
        ]))
        NSApp.orderFrontStandardAboutPanel(options: [.credits: name])
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc func openSettings() {
        if let settings {
            NSApp.activate(ignoringOtherApps: true)
            settings.window.makeKeyAndOrderFront(nil)
            settings.refresh()
            return
        }
        let controller = SettingsController(app: self)
        settings = controller
        NSApp.activate(ignoringOtherApps: true)
        controller.window.makeKeyAndOrderFront(nil)
        controller.refresh()
    }

    func sensitivity(for zone: Zone) -> Double {
        if let value = defaults.object(forKey: "sensitivity." + zone.rawValue) as? Double {
            return value
        }
        let previous = defaults.double(forKey: "sensitivity")
        return action(for: zone).continuous && previous > 0 ? previous : 1.5
    }

    func activationThreshold(for zone: Zone) -> Float {
        guard !action(for: zone).continuous else { return zone.threshold }
        return zone.threshold * 1.5 / Float(sensitivity(for: zone))
    }
}

