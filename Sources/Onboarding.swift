import AppKit

// MARK: - Primer arranque

/// Ventana de bienvenida: explica el gesto y pide Accesibilidad una sola vez.
final class Onboarding {
    private let window: NSWindow
    private weak var app: TrackpadApp?
    private var finished = false

    init(app: TrackpadApp) {
        self.app = app
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 470, height: 404),
                          styleMask: [.titled, .closable, .fullSizeContentView],
                          backing: .buffered, defer: false)
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.backgroundColor = Ink.window
        window.isReleasedWhenClosed = false
        window.center()
        build()
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func symbol(_ name: String, size: CGFloat) -> NSImageView {
        let view = NSImageView()
        view.image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: size, weight: .regular))
        view.contentTintColor = Ink.accent
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    private func feature(_ icon: String, _ title: String, _ detail: String) -> NSView {
        let row = NSView()

        let tile = NSView()
        tile.wantsLayer = true
        tile.layer?.backgroundColor = Ink.card.cgColor
        tile.layer?.cornerRadius = 9
        tile.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(tile)

        let image = symbol(icon, size: 15)
        tile.addSubview(image)

        let heading = NSTextField(labelWithString: title)
        heading.font = .systemFont(ofSize: 12.5, weight: .semibold)
        heading.textColor = Ink.primary
        heading.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(heading)

        let body = NSTextField(wrappingLabelWithString: detail)
        body.font = .systemFont(ofSize: 11.5)
        body.textColor = Ink.secondary
        body.preferredMaxLayoutWidth = 340
        body.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(body)

        NSLayoutConstraint.activate([
            tile.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            tile.topAnchor.constraint(equalTo: row.topAnchor, constant: 1),
            tile.widthAnchor.constraint(equalToConstant: 30),
            tile.heightAnchor.constraint(equalToConstant: 30),
            image.centerXAnchor.constraint(equalTo: tile.centerXAnchor),
            image.centerYAnchor.constraint(equalTo: tile.centerYAnchor),

            heading.leadingAnchor.constraint(equalTo: tile.trailingAnchor, constant: 12),
            heading.topAnchor.constraint(equalTo: row.topAnchor),
            heading.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor),

            body.leadingAnchor.constraint(equalTo: heading.leadingAnchor),
            body.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 2),
            body.trailingAnchor.constraint(equalTo: row.trailingAnchor),
            body.bottomAnchor.constraint(equalTo: row.bottomAnchor)
        ])
        return row
    }

    private func build() {
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Ink.window.cgColor
        window.contentView = root

        let icon = NSImageView()
        icon.image = NSImage(named: "AppIcon") ?? NSApp.applicationIconImage
        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(icon)

        let title = NSTextField(labelWithString: tr("Bienvenido a KAI Trackpad"))
        title.font = .systemFont(ofSize: 24, weight: .semibold)
        title.textColor = Ink.primary
        title.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(title)

        let intro = NSTextField(wrappingLabelWithString: tr("Desliza un dedo por un borde del trackpad y ajusta brillo, volumen, pistas o escritorios sin soltar el teclado."))
        intro.font = .systemFont(ofSize: 12.5)
        intro.textColor = Ink.secondary
        intro.preferredMaxLayoutWidth = 370
        intro.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(intro)

        let first = feature("hand.draw", tr("Toca el borde y desliza"), tr("Desliza a la izquierda o a la derecha del borde superior."))
        let second = feature("lock.shield", tr("Dale Accesibilidad"), tr("Los gestos de medios y escritorios lo necesitan. Brillo y volumen funcionan sin permiso."))
        for view in [first, second] {
            view.translatesAutoresizingMaskIntoConstraints = false
            root.addSubview(view)
        }

        let allow = NSButton(title: tr("Permitir ahora"), target: self, action: #selector(grant))
        allow.isBordered = false
        allow.wantsLayer = true
        allow.layer?.backgroundColor = Ink.accent.cgColor
        allow.layer?.cornerRadius = 7
        allow.attributedTitle = NSAttributedString(string: tr("Permitir ahora"), attributes: [
            .font: NSFont.systemFont(ofSize: 12.5, weight: .semibold),
            .foregroundColor: NSColor.white
        ])
        allow.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(allow)

        let start = NSButton(title: tr("Empezar"), target: self, action: #selector(start))
        start.isBordered = false
        start.attributedTitle = NSAttributedString(string: tr("Empezar"), attributes: [
            .font: NSFont.systemFont(ofSize: 12.5, weight: .medium),
            .foregroundColor: Ink.secondary
        ])
        start.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(start)

        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 32),
            icon.topAnchor.constraint(equalTo: root.topAnchor, constant: 44),
            icon.widthAnchor.constraint(equalToConstant: 64),
            icon.heightAnchor.constraint(equalToConstant: 64),

            title.leadingAnchor.constraint(equalTo: icon.leadingAnchor),
            title.topAnchor.constraint(equalTo: icon.bottomAnchor, constant: 18),
            title.trailingAnchor.constraint(lessThanOrEqualTo: root.trailingAnchor, constant: -32),

            intro.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            intro.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -32),
            intro.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),

            first.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            first.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -32),
            first.topAnchor.constraint(equalTo: intro.bottomAnchor, constant: 24),

            second.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            second.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -32),
            second.topAnchor.constraint(equalTo: first.bottomAnchor, constant: 18),

            allow.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            allow.topAnchor.constraint(equalTo: second.bottomAnchor, constant: 30),
            allow.widthAnchor.constraint(equalToConstant: 128),
            allow.heightAnchor.constraint(equalToConstant: 30),

            start.leadingAnchor.constraint(equalTo: allow.trailingAnchor, constant: 6),
            start.centerYAnchor.constraint(equalTo: allow.centerYAnchor),
            start.widthAnchor.constraint(equalToConstant: 90),
            start.heightAnchor.constraint(equalToConstant: 30)
        ])
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        app?.defaults.set(true, forKey: "onboardingVisto")
        window.orderOut(nil)
        app?.openSettings()
    }

    @objc private func grant() {
        app?.requestAccess()
        finish()
    }

    @objc private func start() {
        finish()
    }
}
