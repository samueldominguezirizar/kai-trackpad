import Foundation

// MARK: - Idioma

/// La app se escribe en español y se traduce al inglés cuando el sistema no está en español.
/// Los textos en español también son las claves de UserDefaults, así que no se tocan.
enum Idioma {
    static let espanol = Locale.preferredLanguages.first?.hasPrefix("es") ?? false
}

private let ingles: [String: String] = [
    // Zonas
    "Borde izquierdo": "Left edge",
    "Borde derecho": "Right edge",
    "Borde superior": "Top edge",
    "Borde inferior": "Bottom edge",
    "Esquina inferior izquierda": "Bottom-left corner",
    "Esquina inferior derecha": "Bottom-right corner",
    "Esquina inferior izq.": "Bottom-left",
    "Esquina inferior der.": "Bottom-right",
    "Borde izq.": "Left",
    "Borde der.": "Right",
    "Borde sup.": "Top",
    "Borde inf.": "Bottom",
    "Esquina izq.": "Corner left",
    "Esquina der.": "Corner right",

    // Etiquetas del mapa
    "BRILLO": "BRIGHTNESS",
    "VOLUMEN": "VOLUME",
    "PISTAS": "TRACKS",
    "ESCRITORIOS": "SPACES",
    "ESCRITORIO": "DESKTOP",

    // Acciones
    "Brillo": "Brightness",
    "Volumen": "Volume",
    "Escritorios": "Spaces",
    "Reproducir / Pausar": "Play / Pause",
    "Siguiente pista": "Next track",
    "Pista anterior": "Previous track",
    "Pistas": "Tracks",
    "Mostrar escritorio": "Show desktop",
    "Sin acción": "No action",

    // Ayudas de sensibilidad
    "Cuánto ajusta el nivel por cada píxel de recorrido.": "How much the level moves per pixel of travel.",
    "Desliza a la izquierda o a la derecha del borde superior.": "Swipe left or right along the top edge.",
    "Desliza a la izquierda o a la derecha del borde inferior.": "Swipe left or right along the bottom edge.",
    "Distancia necesaria para activar la acción.": "How far you need to swipe to trigger it.",
    "La zona no hace nada.": "This zone does nothing.",

    // Ventana de ajustes
    "Gestos de un dedo en el trackpad": "One-finger trackpad gestures",
    "Gestos activos": "Gestures on",
    "Activar gestos": "Enable gestures",
    "MAPA DEL TRACKPAD": "TRACKPAD MAP",
    "la zona que se enciende es la que va a disparar": "the highlighted zone is the one that will fire",
    "GESTO Y SENSIBILIDAD": "GESTURE AND SENSITIVITY",
    "hacia la derecha = más sensible": "to the right = more sensitive",
    "Sensibilidad": "Sensitivity",
    "Abrir Ajustes del sistema": "Open System Settings",
    "Permitir control…": "Allow control…",
    "Accesibilidad concedida": "Accessibility granted",
    "Falta Accesibilidad": "Accessibility missing",
    " — los gestos de medios y escritorios funcionan": " — media and spaces gestures work",
    " — los gestos de medios y escritorios no funcionarán": " — media and spaces gestures will not work",
    "Restablecer valores": "Reset to defaults",
    "Toca el trackpad para ver la estela": "Touch the trackpad to see the trail",
    "Control inteligente de medios": "Smart media control",
    "Play, pausa y pistas van a la app que está sonando (Spotify, Música, YouTube…) y no abren otra. Si no hay nada, no se envía nada.":
        "Play, pause and tracks go to the app that is playing (Spotify, Music, YouTube…) and never open another one. If nothing is playing, nothing is sent.",

    // Actualizaciones
    "Actualizaciones": "Updates",
    "Avisarme cuando haya una versión nueva": "Tell me when a new version is available",
    "Actualización disponible": "Update available",
    "Buscar actualizaciones…": "Check for updates…",
    "Buscar ahora": "Check now",
    "Descargar": "Download",
    "Buscando actualizaciones…": "Checking for updates…",
    "Sin comprobar todavía": "Not checked yet",
    "Estás al día": "You are up to date",
    "Hay una versión nueva de KAI Trackpad. Pulsa para ver los cambios y descargarla.":
        "A new version of KAI Trackpad is available. Click to see the changes and download it.",

    // Menú y HUD
    "Acerca de KAI Trackpad": "About KAI Trackpad",
    "Configurar gestos…": "Configure gestures…",
    "Reanudar": "Resume",
    "Pausar": "Pause",
    "Abrir al iniciar sesión": "Open at login",
    "Permitir control de macOS…": "Allow macOS control…",
    "Salir": "Quit",
    "Ventana": "Window",
    "Minimizar": "Minimize",
    "Cerrar": "Close",
    "Ocultar KAI Trackpad": "Hide KAI Trackpad",
    "Ocultar otros": "Hide others",
    "Mostrar todo": "Show all",
    "Salir de KAI Trackpad": "Quit KAI Trackpad",
    "Trackpad no disponible": "Trackpad unavailable",
    "Gestos en pausa": "Gestures paused",
    "La salida de audio no admite ajuste": "This audio output cannot be adjusted",
    "Brillo no disponible": "Brightness unavailable",
    "Activa Accesibilidad para este gesto": "Enable Accessibility for this gesture",
    "Escritorio siguiente": "Next space",
    "Escritorio anterior": "Previous space",
    "Activa el atajo Mostrar escritorio": "Turn on the Show Desktop shortcut",
    "No se pudo cambiar el inicio": "Could not change the login setting",
    "Nada reproduciendo": "Nothing is playing",

    // Primer arranque
    "Bienvenido a KAI Trackpad": "Welcome to KAI Trackpad",
    "Desliza un dedo por un borde del trackpad y ajusta brillo, volumen, pistas o escritorios sin soltar el teclado.":
        "Swipe one finger along a trackpad edge to change brightness, volume, tracks or spaces without leaving the keyboard.",
    "Toca el borde y desliza": "Touch an edge and swipe",
    "Dale Accesibilidad": "Grant Accessibility",
    "Los gestos de medios y escritorios lo necesitan. Brillo y volumen funcionan sin permiso.":
        "Media and spaces gestures need it. Brightness and volume work without it.",
    "Empezar": "Get started",
    "Permitir ahora": "Allow now"
]

/// Traduce un texto de la interfaz. Si falta la traducción, deja el español.
func tr(_ texto: String) -> String {
    Idioma.espanol ? texto : (ingles[texto] ?? texto)
}
