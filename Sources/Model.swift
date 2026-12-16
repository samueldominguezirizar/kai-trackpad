import AppKit
import CoreAudio
import ApplicationServices
import QuartzCore


// MARK: - Paleta

enum Ink {
    static let window = NSColor(srgbRed: 0.102, green: 0.102, blue: 0.110, alpha: 1)
    static let card = NSColor(srgbRed: 0.149, green: 0.149, blue: 0.165, alpha: 1)
    static let pad = NSColor(srgbRed: 0.078, green: 0.078, blue: 0.086, alpha: 1)
    static let primary = NSColor(srgbRed: 0.914, green: 0.914, blue: 0.933, alpha: 1)
    static let secondary = NSColor(srgbRed: 0.557, green: 0.557, blue: 0.588, alpha: 1)
    static let tertiary = NSColor(srgbRed: 0.420, green: 0.420, blue: 0.447, alpha: 1)
    static let hairline = NSColor(white: 1, alpha: 0.06)
    static let accent = NSColor.systemBlue

    static func mono(_ size: CGFloat, _ weight: NSFont.Weight) -> NSFont {
        NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
    }
}

// MARK: - Modelo

enum Zone: String, CaseIterable {
    case left = "Borde izquierdo"
    case right = "Borde derecho"
    case top = "Borde superior"
    case bottom = "Borde inferior"
    case desktopCorner = "Esquina inferior izquierda"
    case corner = "Esquina inferior derecha"

    static let sideWidth: CGFloat = 0.04
    static let horizontalHeight: CGFloat = 0.07
    static let cornerWidth: CGFloat = 0.07

    static func at(_ x: Float, _ y: Float, dx: Float, dy: Float, threshold: (Zone) -> Float) -> Zone? {
        // Resolve overlapping zones by direction, once the finger has moved.
        if y > 1 - Float(horizontalHeight) && abs(dx) >= threshold(.top) && abs(dx) > abs(dy) * 1.35 { return .top }
        if y < Float(horizontalHeight) && abs(dx) >= threshold(.bottom) && abs(dx) > abs(dy) * 1.35 { return .bottom }
        if x < Float(cornerWidth) && y < Float(horizontalHeight) && dy >= threshold(.desktopCorner) && dy >= abs(dx) * 0.85 { return .desktopCorner }
        if x > 1 - Float(cornerWidth) && y < Float(horizontalHeight) && dy >= threshold(.corner) && dy >= abs(dx) * 0.85 { return .corner }
        guard abs(dy) > abs(dx) * 1.5 else { return nil }
        if x < Float(sideWidth) && abs(dy) >= threshold(.left) { return .left }
        if x > 1 - Float(sideWidth) && y >= Float(horizontalHeight) && abs(dy) >= threshold(.right) { return .right }
        return nil
    }

    var horizontal: Bool { self == .top || self == .bottom }

    /// Nombre visible. El rawValue sigue siendo la clave de UserDefaults.
    var displayName: String { tr(rawValue) }

    var threshold: Float { self == .left || self == .right ? 0.065 : 0.060 }

    var isCorner: Bool { self == .desktopCorner || self == .corner }

    var symbol: String {
        switch self {
        case .left: return "sun.max"
        case .right: return "speaker.wave.2"
        case .top: return "music.note"
        case .bottom: return "rectangle.on.rectangle"
        case .desktopCorner: return "rectangle.dashed"
        case .corner: return "playpause"
        }
    }

    var caption: String {
        switch self {
        case .left: return tr("BRILLO")
        case .right: return tr("VOLUMEN")
        case .top: return tr("PISTAS")
        case .bottom: return tr("ESCRITORIOS")
        case .desktopCorner: return tr("ESCRITORIO")
        case .corner: return tr("PLAY")
        }
    }

    var rowName: String {
        switch self {
        case .desktopCorner: return tr("Esquina inferior izq.")
        case .corner: return tr("Esquina inferior der.")
        default: return displayName
        }
    }

    var shortName: String {
        switch self {
        case .left: return tr("Borde izq.")
        case .right: return tr("Borde der.")
        case .top: return tr("Borde sup.")
        case .bottom: return tr("Borde inf.")
        case .desktopCorner: return tr("Esquina izq.")
        case .corner: return tr("Esquina der.")
        }
    }

    func rect(in size: NSSize) -> NSRect {
        let w = size.width, h = size.height
        let sw = w * Zone.sideWidth
        let hh = h * Zone.horizontalHeight
        let cw = w * Zone.cornerWidth
        switch self {
        case .left: return NSRect(x: 0, y: 0, width: sw, height: h)
        case .right: return NSRect(x: w - sw, y: 0, width: sw, height: h)
        case .top: return NSRect(x: 0, y: h - hh, width: w, height: hh)
        case .bottom: return NSRect(x: 0, y: 0, width: w, height: hh)
        case .desktopCorner: return NSRect(x: 0, y: 0, width: cw, height: hh)
        case .corner: return NSRect(x: w - cw, y: 0, width: cw, height: hh)
        }
    }
}

enum Action: String, CaseIterable {
    case brightness = "Brillo"
    case volume = "Volumen"
    case spaces = "Escritorios"
    case play = "Reproducir / Pausar"
    case next = "Siguiente pista"
    case previous = "Pista anterior"
    case tracks = "Pistas"
    case desktop = "Mostrar escritorio"
    case none = "Sin acción"

    var continuous: Bool { self == .volume || self == .brightness }

    /// Resuelve las acciones compuestas antes de elegir comando: el borde
    /// superior («Pistas») dispara siguiente o anterior según la dirección.
    func mediaTarget(positive: Bool) -> Action {
        self == .tracks ? (positive ? .next : .previous) : self
    }

    /// Comando de MediaRemote para las acciones de reproducción (0 reproducir,
    /// 1 pausar, 2 alternar, 4 siguiente, 5 anterior).
    var mediaCommand: Int32? {
        switch self {
        case .play: return 2
        case .next: return 4
        case .previous: return 5
        default: return nil
        }
    }

    /// Nombre visible. El rawValue sigue siendo la clave de UserDefaults.
    var displayName: String { tr(rawValue) }

    var hint: String {
        switch self {
        case .brightness, .volume: return tr("Cuánto ajusta el nivel por cada píxel de recorrido.")
        case .tracks: return tr("Desliza a la izquierda o a la derecha del borde superior.")
        case .spaces: return tr("Desliza a la izquierda o a la derecha del borde inferior.")
        case .desktop, .play: return tr("Distancia necesaria para activar la acción.")
        case .next, .previous: return tr("Distancia necesaria para activar la acción.")
        case .none: return tr("La zona no hace nada.")
        }
    }
}

struct Swipe {
    let identifier: Int32
    let x: Float
    let y: Float
    var zone: Zone?
    var action: Action?
    var last: Float
    var fired = false
}

struct AudioOutput {
    let device: AudioDeviceID
    let elements: [AudioObjectPropertyElement]

    init?() {
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        guard AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device) == noErr,
              device != kAudioObjectUnknown else { return nil }
        self.device = device
        var supported = [AudioObjectPropertyElement]()
        for element: AudioObjectPropertyElement in [0, 1, 2] {
            var property = Self.property(element)
            var writable: DarwinBoolean = false
            if AudioObjectHasProperty(device, &property),
               AudioObjectIsPropertySettable(device, &property, &writable) == noErr,
               writable.boolValue {
                if element == 0 {
                    supported = [0]
                    break
                }
                supported.append(element)
            }
        }
        guard !supported.isEmpty else { return nil }
        elements = supported
    }

    static func property(_ element: AudioObjectPropertyElement) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyVolumeScalar,
                                   mScope: kAudioDevicePropertyScopeOutput, mElement: element)
    }

    func level(_ element: AudioObjectPropertyElement) -> Float? {
        var address = Self.property(element)
        var value: Float = 0
        var size = UInt32(MemoryLayout<Float>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value) == noErr else { return nil }
        return value
    }

    func adjust(_ delta: Float) -> Float? {
        let values = elements.compactMap { element -> Float? in
            guard let current = level(element) else { return nil }
            var value = min(1, max(0, current + delta))
            var address = Self.property(element)
            let ok = AudioObjectSetPropertyData(device, &address, 0, nil,
                                                UInt32(MemoryLayout<Float>.size), &value) == noErr
            return ok ? value : nil
        }
        return values.isEmpty ? nil : values.reduce(0, +) / Float(values.count)
    }
}

// MARK: - Piezas compartidas

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class CardView: NSView {
    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = Ink.card.cgColor
        layer?.cornerRadius = 11
        layer?.borderWidth = 1
        layer?.borderColor = Ink.hairline.cgColor
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) no está soportado") }
}
