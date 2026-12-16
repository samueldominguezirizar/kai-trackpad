import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore

// MARK: - Ajustes

final class IconTile: NSView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 11
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(white: 1, alpha: 0.1).cgColor

        let image = NSImageView()
        image.image = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.fill", accessibilityDescription: "KAI Trackpad")?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 23, weight: .regular))
        image.contentTintColor = NSColor(white: 0.91, alpha: 1)
        image.translatesAutoresizingMaskIntoConstraints = false
        addSubview(image)
        NSLayoutConstraint.activate([
            image.centerXAnchor.constraint(equalTo: centerXAnchor),
            image.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) no está soportado") }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 11, yRadius: 11)
        let gradient = NSGradient(starting: NSColor(srgbRed: 0.239, green: 0.239, blue: 0.263, alpha: 1),
                                  ending: NSColor(srgbRed: 0.106, green: 0.106, blue: 0.118, alpha: 1))
        gradient?.draw(in: path, angle: -70)
    }
}

final class ZoneRow: NSView {
    let zone: Zone
    let popup = NSPopUpButton()
    let slider = NSSlider()
    let valueLabel = NSTextField(labelWithString: "")
    private let highlight = NSView()
    var showsSeparator = false { didSet { needsDisplay = true } }

    init(zone: Zone) {
        self.zone = zone
        super.init(frame: .zero)

        highlight.wantsLayer = true
        highlight.layer?.backgroundColor = Ink.accent.withAlphaComponent(0.12).cgColor
        highlight.layer?.cornerRadius = 7
        highlight.alphaValue = 0
        highlight.translatesAutoresizingMaskIntoConstraints = false
        addSubview(highlight)

        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: zone.symbol, accessibilityDescription: zone.rawValue)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: 13, weight: .regular))
        icon.contentTintColor = Ink.secondary
        icon.translatesAutoresizingMaskIntoConstraints = false
        addSubview(icon)

        let name = NSTextField(labelWithString: zone.rowName)
        name.font = .systemFont(ofSize: 13)
        name.textColor = Ink.primary
        name.lineBreakMode = .byTruncatingTail
        name.translatesAutoresizingMaskIntoConstraints = false
        addSubview(name)

        popup.addItems(withTitles: Action.allCases.map(\.displayName))
        popup.font = .systemFont(ofSize: 13)
        popup.controlSize = .regular
        popup.translatesAutoresizingMaskIntoConstraints = false
        addSubview(popup)

        slider.minValue = 0.5
        slider.maxValue = 3
        slider.controlSize = .small
        slider.translatesAutoresizingMaskIntoConstraints = false
        addSubview(slider)

        valueLabel.font = Ink.mono(11, .regular)
        valueLabel.textColor = Ink.secondary
        valueLabel.alignment = .right
        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(valueLabel)

        NSLayoutConstraint.activate([
            highlight.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            highlight.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -6),
            highlight.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            highlight.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),

            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 9),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 18),
            icon.heightAnchor.constraint(equalToConstant: 18),

            name.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 11),
            name.centerYAnchor.constraint(equalTo: centerYAnchor),
            name.widthAnchor.constraint(equalToConstant: 150),

            popup.leadingAnchor.constraint(equalTo: name.trailingAnchor, constant: 10),
            popup.centerYAnchor.constraint(equalTo: centerYAnchor),
            popup.widthAnchor.constraint(equalToConstant: 186),

            slider.leadingAnchor.constraint(equalTo: popup.trailingAnchor, constant: 14),
            slider.centerYAnchor.constraint(equalTo: centerYAnchor),

            valueLabel.leadingAnchor.constraint(equalTo: slider.trailingAnchor, constant: 10),
            valueLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            valueLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            valueLabel.widthAnchor.constraint(equalToConstant: 34),

            heightAnchor.constraint(equalToConstant: 40)
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) no está soportado") }

    func flash() {
        highlight.layer?.removeAllAnimations()
        highlight.alphaValue = 1
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.6
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            highlight.animator().alphaValue = 0
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        guard showsSeparator else { return }
        Ink.hairline.setFill()
        NSBezierPath(rect: NSRect(x: 9, y: 0, width: bounds.width - 18, height: 1)).fill()
    }
}

final class SettingsController: NSObject, NSWindowDelegate {
    private unowned let app: TrackpadApp
    let window: NSWindow
    let map = TrackpadMap()
    private var rows: [Zone: ZoneRow] = [:]
    private var legendFields: [Zone: NSTextField] = [:]
    private var enabledSwitch: NSSwitch?
    private var mediaSwitch: NSSwitch?
    private var updatesSwitch: NSSwitch?
    private var updatesLabel: NSTextField?
    private var updatesButton: NSButton?
    private var accessDot: NSView?
    private var accessLabel: NSTextField?
    private var accessButton: NSButton?
    private var refreshTimer: Timer?

    init(app: TrackpadApp) {
        self.app = app
        self.window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 660, height: 820),
                               styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        super.init()
        window.title = "KAI Trackpad"
        window.isReleasedWhenClosed = false
        window.backgroundColor = Ink.window
        window.delegate = self
        build()
        fit()
        window.center()
    }

    // MARK: construcción

    private func build() {
        let root = NSView()
        root.wantsLayer = true
        root.layer?.backgroundColor = Ink.window.cgColor
        window.contentView = root

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 18),
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 23),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -23),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -16)
        ])

        for view in [header(), mapCard(), gesturesCard(), mediaCard(), updatesCard(), accessCard(), footerRow()] {
            stack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
    }

    private func fit() {
        guard let content = window.contentView else { return }
        content.layoutSubtreeIfNeeded()
        var height = content.fittingSize.height
        if height < 200 { height = 820 }
        let limit = (NSScreen.main?.visibleFrame.height ?? 900) - 40
        window.setContentSize(NSSize(width: 660, height: min(height, limit)))
        content.layoutSubtreeIfNeeded()
    }

    private func header() -> NSView {
        let view = NSView()

        let tile = IconTile()
        tile.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tile)

        let title = NSTextField(labelWithString: "KAI Trackpad")
        title.font = .systemFont(ofSize: 21, weight: .semibold)
        title.textColor = Ink.primary
        title.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(title)

        let subtitle = NSTextField(labelWithString: tr("Gestos de un dedo en el trackpad"))
        subtitle.font = .systemFont(ofSize: 12)
        subtitle.textColor = Ink.secondary
        subtitle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(subtitle)

        let stateLabel = NSTextField(labelWithString: tr("Gestos activos"))
        stateLabel.font = .systemFont(ofSize: 12)
        stateLabel.textColor = Ink.secondary
        stateLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stateLabel)

        let toggle = NSSwitch()
        toggle.state = app.paused ? .off : .on
        toggle.target = self
        toggle.action = #selector(changeEnabled(_:))
        toggle.setAccessibilityLabel(tr("Activar gestos"))
        toggle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(toggle)
        enabledSwitch = toggle

        NSLayoutConstraint.activate([
            tile.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tile.topAnchor.constraint(equalTo: view.topAnchor),
            tile.widthAnchor.constraint(equalToConstant: 46),
            tile.heightAnchor.constraint(equalToConstant: 46),
            view.bottomAnchor.constraint(equalTo: tile.bottomAnchor),

            title.leadingAnchor.constraint(equalTo: tile.trailingAnchor, constant: 13),
            title.topAnchor.constraint(equalTo: tile.topAnchor, constant: 1),
            subtitle.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            subtitle.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 1),

            toggle.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            toggle.centerYAnchor.constraint(equalTo: tile.centerYAnchor),
            stateLabel.trailingAnchor.constraint(equalTo: toggle.leadingAnchor, constant: -9),
            stateLabel.centerYAnchor.constraint(equalTo: toggle.centerYAnchor)
        ])
        return view
    }

    private func heading(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.attributedStringValue = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: 11, weight: .semibold),
            .foregroundColor: Ink.secondary,
            .kern: 0.7
        ])
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }

    private func hint(_ text: String) -> NSTextField {
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 11)
        label.textColor = Ink.tertiary
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }

    private func mapCard() -> NSView {
        let card = CardView()
        let title = heading(tr("MAPA DEL TRACKPAD"))
        let note = hint(tr("la zona que se enciende es la que va a disparar"))
        card.addSubview(title)
        card.addSubview(note)

        map.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(map)

        let legend = legendView()
        legend.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(legend)

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 13),
            note.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            note.firstBaselineAnchor.constraint(equalTo: title.firstBaselineAnchor),
            note.leadingAnchor.constraint(greaterThanOrEqualTo: title.trailingAnchor, constant: 12),

            map.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            map.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            map.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 11),
            map.heightAnchor.constraint(equalToConstant: 240),

            legend.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            legend.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            legend.topAnchor.constraint(equalTo: map.bottomAnchor, constant: 13),
            legend.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12)
        ])
        return card
    }

    private func legendView() -> NSView {
        let container = NSStackView()
        container.orientation = .vertical
        container.spacing = 8
        container.alignment = .leading
        let order: [Zone] = [.left, .right, .top, .bottom, .desktopCorner, .corner]
        var index = 0
        while index < order.count {
            let row = NSStackView()
            row.orientation = .horizontal
            row.distribution = .fillEqually
            row.spacing = 10
            for zone in order[index..<min(index + 3, order.count)] {
                row.addArrangedSubview(legendItem(zone))
            }
            container.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: container.widthAnchor).isActive = true
            index += 3
        }
        return container
    }

    private func legendItem(_ zone: Zone) -> NSView {
        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 7

        let swatch = NSView()
        swatch.wantsLayer = true
        swatch.layer?.cornerRadius = 2
        swatch.layer?.backgroundColor = Ink.accent.withAlphaComponent(zone.isCorner ? 0.7 : 0.5).cgColor
        swatch.layer?.borderWidth = 1
        swatch.layer?.borderColor = Ink.accent.withAlphaComponent(0.7).cgColor
        swatch.translatesAutoresizingMaskIntoConstraints = false
        swatch.widthAnchor.constraint(equalToConstant: 8).isActive = true
        swatch.heightAnchor.constraint(equalToConstant: 8).isActive = true

        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        legendFields[zone] = label

        row.addArrangedSubview(swatch)
        row.addArrangedSubview(label)
        return row
    }

    private func gesturesCard() -> NSView {
        let card = CardView()
        let title = heading(tr("GESTO Y SENSIBILIDAD"))
        let note = hint(tr("hacia la derecha = más sensible"))
        card.addSubview(title)
        card.addSubview(note)

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.spacing = 0
        stack.alignment = .leading
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        for (index, zone) in Zone.allCases.enumerated() {
            let row = ZoneRow(zone: zone)
            row.popup.tag = index
            row.popup.target = self
            row.popup.action = #selector(changeAction(_:))
            row.slider.tag = index
            row.slider.target = self
            row.slider.action = #selector(changeSensitivity(_:))
            row.slider.setAccessibilityLabel(tr("Sensibilidad") + ": " + zone.displayName)
            row.showsSeparator = index < Zone.allCases.count - 1
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
            rows[zone] = row
        }

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 13),
            note.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            note.firstBaselineAnchor.constraint(equalTo: title.firstBaselineAnchor),
            note.leadingAnchor.constraint(greaterThanOrEqualTo: title.trailingAnchor, constant: 12),

            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 7),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -6)
        ])
        return card
    }

    private func mediaCard() -> NSView {
        let card = CardView()

        let toggle = NSSwitch()
        toggle.target = self
        toggle.action = #selector(toggleMedia(_:))
        toggle.setAccessibilityLabel(tr("Control inteligente de medios"))
        toggle.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(toggle)
        mediaSwitch = toggle

        let title = NSTextField(labelWithString: tr("Control inteligente de medios"))
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.textColor = Ink.primary
        title.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(title)

        let note = NSTextField(wrappingLabelWithString: tr("Play, pausa y pistas van a la app que está sonando (Spotify, Música, YouTube…) y no abren otra. Si no hay nada, no se envía nada."))
        note.font = .systemFont(ofSize: 11.5)
        note.textColor = Ink.secondary
        note.preferredMaxLayoutWidth = 540
        note.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(note)

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            title.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -12),
            toggle.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            toggle.centerYAnchor.constraint(equalTo: title.centerYAnchor),
            note.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            note.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 5),
            card.bottomAnchor.constraint(equalTo: note.bottomAnchor, constant: 12)
        ])
        return card
    }

    private func updatesCard() -> NSView {
        let card = CardView()

        let toggle = NSSwitch()
        toggle.target = self
        toggle.action = #selector(toggleUpdates(_:))
        toggle.setAccessibilityLabel(tr("Avisarme cuando haya una versión nueva"))
        toggle.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(toggle)
        updatesSwitch = toggle

        let title = NSTextField(labelWithString: tr("Actualizaciones"))
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.textColor = Ink.primary
        title.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(title)

        let status = NSTextField(labelWithString: "")
        status.font = .systemFont(ofSize: 11.5)
        status.textColor = Ink.secondary
        status.lineBreakMode = .byTruncatingTail
        status.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(status)
        updatesLabel = status

        let button = NSButton(title: tr("Buscar ahora"), target: self, action: #selector(checkUpdates(_:)))
        button.bezelStyle = .rounded
        button.controlSize = .small
        button.font = .systemFont(ofSize: 12)
        button.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(button)
        updatesButton = button

        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            title.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            title.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -12),
            toggle.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -14),
            toggle.centerYAnchor.constraint(equalTo: title.centerYAnchor),

            status.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            status.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 8),
            status.trailingAnchor.constraint(lessThanOrEqualTo: button.leadingAnchor, constant: -12),

            button.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            button.centerYAnchor.constraint(equalTo: status.centerYAnchor),
            card.bottomAnchor.constraint(equalTo: status.bottomAnchor, constant: 12),
            card.bottomAnchor.constraint(greaterThanOrEqualTo: button.bottomAnchor, constant: 8)
        ])
        return card
    }

    private func accessCard() -> NSView {
        let card = CardView()

        let dot = NSView()
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false
        dot.widthAnchor.constraint(equalToConstant: 8).isActive = true
        dot.heightAnchor.constraint(equalToConstant: 8).isActive = true
        dot.layer?.backgroundColor = NSColor.systemOrange.cgColor
        card.addSubview(dot)
        accessDot = dot

        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(label)
        accessLabel = label

        let button = NSButton(title: tr("Abrir Ajustes del sistema"), target: self, action: #selector(openAccessibility))
        button.bezelStyle = .rounded
        button.controlSize = .small
        button.font = .systemFont(ofSize: 12)
        button.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(button)
        accessButton = button

        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 14),
            dot.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            label.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 10),
            label.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: button.leadingAnchor, constant: -12),
            button.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -12),
            button.topAnchor.constraint(equalTo: card.topAnchor, constant: 9),
            card.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: 9)
        ])
        return card
    }

    private func footerRow() -> NSView {
        let view = NSView()

        let reset = NSButton(title: tr("Restablecer valores"), target: self, action: #selector(resetDefaults))
        reset.isBordered = false
        reset.attributedTitle = NSAttributedString(string: tr("Restablecer valores"), attributes: [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: Ink.tertiary
        ])
        reset.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(reset)

        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.2.0"
        let version = NSTextField(labelWithString: "v" + short)
        version.font = Ink.mono(11, .regular)
        version.textColor = NSColor(srgbRed: 0.34, green: 0.34, blue: 0.37, alpha: 1)
        version.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(version)

        NSLayoutConstraint.activate([
            reset.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 2),
            reset.topAnchor.constraint(equalTo: view.topAnchor),
            view.bottomAnchor.constraint(equalTo: reset.bottomAnchor),
            version.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -2),
            version.centerYAnchor.constraint(equalTo: reset.centerYAnchor)
        ])
        return view
    }

    // MARK: estado

    func refresh() {
        reloadControls()
        refreshAccess()
        refreshUpdates()
        map.needsDisplay = true
        startTimer()
    }

    func reloadControls() {
        enabledSwitch?.state = app.paused ? .off : .on
        mediaSwitch?.state = app.media.smart ? .on : .off
        for zone in Zone.allCases {
            let action = app.action(for: zone)
            rows[zone]?.popup.selectItem(at: Action.allCases.firstIndex(of: action) ?? 0)
            rows[zone]?.slider.doubleValue = app.sensitivity(for: zone)
            rows[zone]?.slider.toolTip = action.hint
            rows[zone]?.valueLabel.stringValue = String(format: "%.1f×", app.sensitivity(for: zone))
            if let field = legendFields[zone] {
                let text = NSMutableAttributedString(string: zone.shortName, attributes: [
                    .font: NSFont.systemFont(ofSize: 11.5, weight: .semibold),
                    .foregroundColor: Ink.primary
                ])
                text.append(NSAttributedString(string: "  · " + action.displayName, attributes: [
                    .font: NSFont.systemFont(ofSize: 11.5),
                    .foregroundColor: Ink.secondary
                ]))
                field.attributedStringValue = text
            }
        }
    }

    func refreshAccess() {
        let granted = AXIsProcessTrusted()
        accessDot?.layer?.backgroundColor = (granted ? NSColor.systemGreen : NSColor.systemOrange).cgColor
        let text = NSMutableAttributedString(
            string: granted ? tr("Accesibilidad concedida") : tr("Falta Accesibilidad"),
            attributes: [
                .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: granted ? NSColor.systemGreen : NSColor.systemOrange
            ])
        text.append(NSAttributedString(
            string: granted ? tr(" — los gestos de medios y escritorios funcionan")
                            : tr(" — los gestos de medios y escritorios no funcionarán"),
            attributes: [
                .font: NSFont.systemFont(ofSize: 12),
                .foregroundColor: Ink.secondary
            ]))
        accessLabel?.attributedStringValue = text
        accessButton?.title = granted ? tr("Abrir Ajustes del sistema") : tr("Permitir control…")
    }

    func refreshUpdates() {
        updatesSwitch?.state = app.updates.enabled ? .on : .off
        updatesButton?.isEnabled = true
        if let update = app.updates.available {
            updatesLabel?.stringValue = tr("Actualización disponible") + ": " + update.version
            updatesLabel?.textColor = Ink.accent
            updatesButton?.title = tr("Descargar")
        } else if app.defaults.object(forKey: "ultimaComprobacion") as? Date == nil {
            updatesLabel?.stringValue = tr("Sin comprobar todavía")
            updatesLabel?.textColor = Ink.secondary
            updatesButton?.title = tr("Buscar ahora")
        } else {
            updatesLabel?.stringValue = tr("Estás al día") + " · v" + app.updates.currentVersion
            updatesLabel?.textColor = Ink.secondary
            updatesButton?.title = tr("Buscar ahora")
        }
    }

    func setEnabled(_ enabled: Bool) {
        enabledSwitch?.state = enabled ? .on : .off
    }

    func flash(_ zone: Zone) {
        rows[zone]?.flash()
    }

    func updateMap(count: Int32, x: Float, y: Float) {
        map.update(count: count, x: x, y: y)
    }

    private func startTimer() {
        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            guard let self, self.window.isVisible else { return }
            self.refreshAccess()
        }
    }

    // MARK: acciones

    @objc private func changeEnabled(_ sender: NSSwitch) {
        app.setPaused(sender.state != .on)
    }

    @objc private func toggleMedia(_ sender: NSSwitch) {
        app.media.smart = sender.state == .on
    }

    @objc private func toggleUpdates(_ sender: NSSwitch) {
        app.updates.enabled = sender.state == .on
        if app.updates.enabled { app.updates.check(force: false, notify: true) }
    }

    @objc private func checkUpdates(_ sender: NSButton) {
        if let update = app.updates.available {
            app.updates.open(update)
            return
        }
        updatesLabel?.stringValue = tr("Buscando actualizaciones…")
        updatesLabel?.textColor = Ink.secondary
        updatesButton?.isEnabled = false
        app.updates.check(force: true) { [weak self] _ in self?.refreshUpdates() }
    }

    @objc private func changeAction(_ sender: NSPopUpButton) {
        let zone = Zone.allCases[sender.tag]
        let action = Action.allCases[max(0, min(sender.indexOfSelectedItem, Action.allCases.count - 1))]
        app.defaults.set(action.rawValue, forKey: zone.rawValue)
        reloadControls()
        map.needsDisplay = true
    }

    @objc private func changeSensitivity(_ sender: NSSlider) {
        let zone = Zone.allCases[sender.tag]
        app.defaults.set(sender.doubleValue, forKey: "sensitivity." + zone.rawValue)
        rows[zone]?.valueLabel.stringValue = String(format: "%.1f×", sender.doubleValue)
    }

    @objc private func resetDefaults() {
        for zone in Zone.allCases {
            app.defaults.removeObject(forKey: zone.rawValue)
            app.defaults.removeObject(forKey: "sensitivity." + zone.rawValue)
        }
        app.defaults.removeObject(forKey: "sensitivity")
        reloadControls()
        map.needsDisplay = true
    }

    @objc private func openAccessibility() {
        app.requestAccess()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in self?.refreshAccess() }
    }

    // MARK: ventana

    func windowWillClose(_ notification: Notification) {
        refreshTimer?.invalidate()
        refreshTimer = nil
        map.clear()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        refresh()
    }
}
