import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore

// MARK: - Mapa

final class TrackpadMap: NSView {
    private var trail: [NSPoint] = []
    private var active: Zone?
    private var clearItem: DispatchWorkItem?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(white: 1, alpha: 0.07).cgColor
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) no está soportado") }

    override var isFlipped: Bool { false }

    func update(count: Int32, x: Float, y: Float) {
        if count == 1 && x.isFinite && y.isFinite {
            trail.append(NSPoint(x: CGFloat(min(1, max(0, x))), y: CGFloat(min(1, max(0, y)))))
            if trail.count > 10 { trail.removeFirst() }
            armClear()
        } else {
            trail.removeAll(keepingCapacity: true)
            active = nil
        }
        needsDisplay = true
    }

    func highlight(_ zone: Zone?) {
        active = zone
        armClear()
        needsDisplay = true
    }

    func clear() {
        clearItem?.cancel()
        trail.removeAll(keepingCapacity: true)
        active = nil
        needsDisplay = true
    }

    private func armClear() {
        clearItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.trail.removeAll(keepingCapacity: true)
            self.active = nil
            self.needsDisplay = true
        }
        clearItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: item)
    }

    override func draw(_ dirtyRect: NSRect) {
        let size = bounds.size
        Ink.pad.setFill()
        NSBezierPath(rect: bounds).fill()

        for zone in Zone.allCases {
            let rect = zone.rect(in: size)
            let on = active == zone
            let alpha: CGFloat = zone.isCorner ? (on ? 0.40 : 0.26) : (on ? 0.24 : 0.11)
            Ink.accent.withAlphaComponent(alpha).setFill()
            NSBezierPath(rect: rect).fill()

            let border = NSBezierPath(rect: rect.insetBy(dx: 0.5, dy: 0.5))
            border.lineWidth = 1
            let pattern: [CGFloat] = [3, 3]
            border.setLineDash(pattern, count: 2, phase: 0)
            Ink.accent.withAlphaComponent(on ? 0.9 : 0.4).setStroke()
            border.stroke()
        }

        drawLabels(in: size)

        if trail.isEmpty {
            let hint = NSAttributedString(string: tr("Toca el trackpad para ver la estela"), attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor(white: 1, alpha: 0.13)
            ])
            let hintSize = hint.size()
            hint.draw(at: NSPoint(x: (size.width - hintSize.width) / 2, y: (size.height - hintSize.height) / 2))
        }

        drawTrail(in: size)
    }

    private func drawLabels(in size: NSSize) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 8.5, weight: .semibold),
            .foregroundColor: Ink.accent.withAlphaComponent(0.78),
            .kern: 0.9
        ]
        for zone in [Zone.top, .bottom] {
            let text = NSAttributedString(string: zone.caption, attributes: attributes)
            let textSize = text.size()
            let rect = zone.rect(in: size)
            text.draw(at: NSPoint(x: rect.midX - textSize.width / 2, y: rect.midY - textSize.height / 2))
        }
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        for zone in [Zone.left, .right] {
            let text = NSAttributedString(string: zone.caption, attributes: attributes)
            let textSize = text.size()
            let rect = zone.rect(in: size)
            context.saveGState()
            context.translateBy(x: rect.midX, y: rect.midY)
            context.rotate(by: -.pi / 2)
            text.draw(at: NSPoint(x: -textSize.width / 2, y: -textSize.height / 2))
            context.restoreGState()
        }
    }

    private func drawTrail(in size: NSSize) {
        guard !trail.isEmpty else { return }
        for (index, point) in trail.enumerated() {
            let progress = CGFloat(index + 1) / CGFloat(trail.count)
            let radius = 2.5 + 3.5 * progress
            let x = point.x * size.width
            let y = point.y * size.height
            Ink.accent.withAlphaComponent(progress * progress).setFill()
            NSBezierPath(ovalIn: NSRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)).fill()
        }
        if let last = trail.last {
            let x = last.x * size.width
            let y = last.y * size.height
            let ring = NSBezierPath(ovalIn: NSRect(x: x - 9, y: y - 9, width: 18, height: 18))
            ring.lineWidth = 1
            Ink.accent.withAlphaComponent(0.18).setStroke()
            ring.stroke()
        }
    }
}
