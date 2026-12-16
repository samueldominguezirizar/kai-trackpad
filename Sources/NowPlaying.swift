import AppKit

// MARK: - Medios

/// Enruta reproducir/pausar y las pistas a la app que tiene la sesión de medios
/// activa (Spotify, Música, YouTube en un navegador…) en vez de lanzar la tecla
/// de medios a ciegas. Si no hay ninguna sesión, no se envía nada: así no se
/// abre Música ni otra app por accidente.
final class MediaRouter {
    private unowned let app: TrackpadApp

    init(app: TrackpadApp) {
        self.app = app
    }

    /// Preferencia «Control inteligente de medios». Desactivada, vuelve al
    /// comportamiento clásico de las teclas de medios del sistema.
    var smart: Bool {
        get { app.defaults.object(forKey: "mediosInteligentes") as? Bool ?? true }
        set { app.defaults.set(newValue, forKey: "mediosInteligentes") }
    }

    func perform(_ action: Action, positive: Bool) {
        // El borde superior puede tener la acción compuesta «Pistas»: la
        // dirección decide si toca siguiente o anterior.
        let mediaAction = action.mediaTarget(positive: positive)
        let presentation = Self.presentation(for: mediaAction)
        guard smart, KAI_mediaRemoteAvailable() else {
            Self.postMediaKey(for: mediaAction)
            app.hud.showAction(symbol: presentation.symbols, text: presentation.text)
            return
        }
        guard let command = mediaAction.mediaCommand else { return }
        KAI_currentPlayer { [weak self] bundle, name, pid in
            guard let self else { return }
            guard let bundle, !bundle.isEmpty else {
                self.app.hud.showAction(symbol: ["play.slash.fill", "speaker.slash.fill"],
                                        text: tr("Nada reproduciendo"))
                return
            }
            let icon = NSRunningApplication(processIdentifier: pid)?.icon
            self.app.hud.showAction(symbol: presentation.symbols,
                                    text: presentation.text,
                                    source: name ?? bundle,
                                    icon: icon)
            KAI_sendMediaCommand(command) { _ in }
        }
    }

    private static func presentation(for action: Action) -> (symbols: [String], text: String) {
        switch action {
        case .next:
            return (["forward.end.fill", "forward.fill"], tr("Siguiente pista"))
        case .previous:
            return (["backward.end.fill", "backward.fill"], tr("Pista anterior"))
        default:
            return (["playpause.fill"], tr("Reproducir / Pausar"))
        }
    }

    /// Comportamiento anterior: tecla de medios del sistema. Solo se usa si
    /// MediaRemote no está disponible o si el control inteligente está apagado.
    private static func postMediaKey(for mediaAction: Action) {
        let mediaKey: Int = mediaAction == .next ? 17 : mediaAction == .previous ? 18 : 16
        for state in [0xA00, 0xB00] {
            NSEvent.otherEvent(with: .systemDefined, location: .zero,
                               modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state)),
                               timestamp: 0, windowNumber: 0, context: nil,
                               subtype: 8, data1: (mediaKey << 16) | state, data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }
}
