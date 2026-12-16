import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore

// MARK: - HUD

final class LevelBar: NSView {
    private let fill = CALayer()
    private var level: CGFloat = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 2
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor(white: 1, alpha: 0.16).cgColor
        fill.backgroundColor = NSColor(white: 1, alpha: 0.92).cgColor
        fill.cornerRadius = 2
        layer?.addSublayer(fill)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) no está soportado") }

    func set(level value: CGFloat, animated: Bool) {
        level = min(1, max(0, value))
        apply(animated: animated)
    }

    private func apply(animated: Bool) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(!animated)
        CATransaction.setAnimationDuration(0.14)
        fill.frame = CGRect(x: 0, y: 0, width: bounds.width * level, height: bounds.height)
        CATransaction.commit()
    }

    override func layout() {
        super.layout()
        apply(animated: false)
    }
}

final class HUD {
    private let inset: CGFloat = 18
    private let panel: NSPanel
    private let wrapper = NSView()
    private let effect = NSVisualEffectView()
    private let content = FlippedView()
    private let icon = NSImageView()
    private let caption = NSTextField(labelWithString: "")
    private let value = NSTextField(labelWithString: "")
    private let action = NSTextField(labelWithString: "")
    private let bar = LevelBar()
    private var hideItem: DispatchWorkItem?
    private var visible = false

    init() {
        let start = NSSize(width: 268, height: 76)
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: start.width + 36, height: start.height + 36),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .statusBar
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.ignoresMouseEvents = true
        panel.alphaValue = 0

        wrapper.frame = NSRect(origin: .zero, size: panel.frame.size)
        wrapper.autoresizingMask = [.width, .height]
        wrapper.wantsLayer = true
        wrapper.layer?.shadowColor = NSColor.black.cgColor
        wrapper.layer?.shadowOpacity = 0.45
        wrapper.layer?.shadowRadius = 20
        wrapper.layer?.shadowOffset = CGSize(width: 0, height: -6)
        panel.contentView?.addSubview(wrapper)

        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 18
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor(white: 1, alpha: 0.1).cgColor
        wrapper.addSubview(effect)

        content.autoresizingMask = [.width, .height]
        effect.addSubview(content)

        icon.imageScaling = .scaleProportionallyUpOrDown
        icon.contentTintColor = NSColor(white: 1, alpha: 0.95)
        action.lineBreakMode = .byTruncatingTail

        content.addSubview(icon)
        content.addSubview(caption)
        content.addSubview(value)
        content.addSubview(action)
        content.addSubview(bar)

        apply(size: start)
    }

    private func apply(size contentSize: NSSize) {
        let total = NSSize(width: contentSize.width + inset * 2, height: contentSize.height + inset * 2)
        var frame = panel.frame
        frame.size = total
        panel.setFrame(frame, display: false)
        wrapper.frame = NSRect(origin: .zero, size: total)
        effect.frame = NSRect(x: inset, y: inset, width: contentSize.width, height: contentSize.height)
        content.frame = NSRect(origin: .zero, size: contentSize)
        wrapper.layer?.shadowPath = CGPath(
            roundedRect: CGRect(x: inset, y: inset, width: contentSize.width, height: contentSize.height),
            cornerWidth: 18, cornerHeight: 18, transform: nil)
    }

    func showLevel(symbol candidates: [String], title: String, percent: Int, level: CGFloat) {
        apply(size: NSSize(width: 268, height: 76))
        bar.isHidden = false
        caption.isHidden = false
        value.isHidden = false
        action.isHidden = true

        icon.image = Self.symbol(candidates, pointSize: 21)
        icon.contentTintColor = NSColor(white: 1, alpha: 0.95)
        icon.frame = NSRect(x: 16, y: 12, width: 34, height: 34)

        caption.attributedStringValue = NSAttributedString(string: title.uppercased(), attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: NSColor(white: 1, alpha: 0.5),
            .kern: 0.85
        ])
        caption.frame = NSRect(x: 58, y: 10, width: 200, height: 13)

        let number = NSMutableAttributedString(string: "\(percent)", attributes: [
            .font: Ink.mono(24, .semibold),
            .foregroundColor: NSColor.white,
            .kern: -0.6
        ])
        number.append(NSAttributedString(string: " %", attributes: [
            .font: Ink.mono(13, .medium),
            .foregroundColor: NSColor(white: 1, alpha: 0.55)
        ]))
        value.attributedStringValue = number
        value.frame = NSRect(x: 56, y: 22, width: 200, height: 31)

        bar.frame = NSRect(x: 16, y: 60, width: 236, height: 4)
        bar.set(level: level, animated: true)

        reveal()
        scheduleHide(0.9)
    }

    /// Acción discreta. Con `source` e `icon` se muestra también la app que va a
    /// recibir el comando (Spotify, Música, YouTube…), para que se entienda a
    /// quién va dirigido el gesto.
    func showAction(symbol candidates: [String], text: String, source: String? = nil, icon appIcon: NSImage? = nil) {
        let hasSource = !(source ?? "").isEmpty
        apply(size: NSSize(width: hasSource ? 244 : 214, height: hasSource ? 64 : 52))
        bar.isHidden = true
        value.isHidden = true
        action.isHidden = false
        caption.isHidden = !hasSource

        icon.imageScaling = .scaleProportionallyUpOrDown
        if let appIcon {
            icon.image = appIcon
            icon.contentTintColor = nil
        } else {
            icon.image = Self.symbol(candidates, pointSize: hasSource ? 18 : 20)
            icon.contentTintColor = NSColor(white: 1, alpha: 0.95)
        }

        action.font = .systemFont(ofSize: 15.5, weight: .semibold)
        action.textColor = .white
        action.stringValue = text

        if hasSource {
            icon.frame = NSRect(x: 16, y: 17, width: 30, height: 30)
            caption.attributedStringValue = NSAttributedString(string: source!.uppercased(), attributes: [
                .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: NSColor(white: 1, alpha: 0.5),
                .kern: 0.85
            ])
            caption.frame = NSRect(x: 58, y: 12, width: 170, height: 12)
            action.frame = NSRect(x: 56, y: 28, width: 174, height: 20)
        } else {
            icon.frame = NSRect(x: 14, y: 9, width: 34, height: 34)
            action.frame = NSRect(x: 56, y: 16, width: 148, height: 20)
        }

        reveal()
        scheduleHide(0.9)
    }

    private static func symbol(_ candidates: [String], pointSize: CGFloat) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
        for name in candidates {
            if let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
                .withSymbolConfiguration(configuration) { return image }
        }
        return nil
    }

    private func place() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let size = panel.frame.size
        panel.setFrameOrigin(NSPoint(x: area.midX - size.width / 2, y: area.minY + 62 - inset))
    }

    private func reveal() {
        hideItem?.cancel()
        place()
        if !visible {
            visible = true
            panel.alphaValue = 0
            let pop = CABasicAnimation(keyPath: "transform.scale")
            pop.fromValue = 0.96
            pop.toValue = 1
            pop.duration = 0.16
            pop.timingFunction = CAMediaTimingFunction(name: .easeOut)
            effect.layer?.add(pop, forKey: "pop")
            panel.orderFrontRegardless()
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.12
            panel.animator().alphaValue = 1
        }
    }

    private func scheduleHide(_ delay: TimeInterval) {
        hideItem?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.dismiss() }
        hideItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    private func dismiss() {
        guard visible else { return }
        visible = false
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.22
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, !self.visible else { return }
            self.panel.orderOut(nil)
            self.panel.alphaValue = 0
        })
    }
}

