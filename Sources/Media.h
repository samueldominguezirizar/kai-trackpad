#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>

/// Puente con MediaRemote, el marco privado que usan las teclas de medios del
/// sistema. Sirve para saber qué app tiene la sesión de reproducción activa y
/// mandarle el comando a ella en vez de pulsar la tecla de medios a ciegas.

typedef void (^MediaNowPlayingBlock)(NSString * _Nullable bundleIdentifier,
                                     NSString * _Nullable name,
                                     int32_t pid);
typedef void (^MediaCommandBlock)(BOOL ok);

/// Sí cuando MediaRemote se cargó y expone la API que necesita la app. Si no,
/// la app vuelve a las teclas de medios del sistema.
BOOL KAI_mediaRemoteAvailable(void);

/// Pregunta al sistema qué app es la reproductora activa (Spotify, Música,
/// YouTube en un navegador…). Llama al bloque en la cola principal con nils
/// cuando no hay ninguna sesión.
void KAI_currentPlayer(MediaNowPlayingBlock _Nonnull completion);

/// Manda un comando de MediaRemote (0 reproducir, 1 pausar, 2 alternar,
/// 4 siguiente, 5 anterior) a la app que tiene la sesión activa.
void KAI_sendMediaCommand(int32_t command, MediaCommandBlock _Nonnull completion);
