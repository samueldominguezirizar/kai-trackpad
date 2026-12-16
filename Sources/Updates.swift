import AppKit
import UserNotifications

// MARK: - Actualizaciones

/// Consulta la última release pública de GitHub una vez al día y avisa en el
/// menú, en Ajustes y con una notificación local. No hay servidor propio,
/// cuentas ni telemetría: es una petición HTTPS a la API pública del repo.
final class UpdateChecker: NSObject, UNUserNotificationCenterDelegate {
    struct Update {
        let version: String
        let url: URL
        let notes: String
    }

    private unowned let app: TrackpadApp
    private let endpoint = URL(string: "https://api.github.com/repos/samueldominguezirizar/kai-trackpad/releases/latest")!
    private(set) var available: Update?
    private(set) var latestVersion: String?
    private var checking = false

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// Preferencia «Avisarme cuando haya una versión nueva».
    var enabled: Bool {
        get { app.defaults.object(forKey: "comprobarActualizaciones") as? Bool ?? true }
        set { app.defaults.set(newValue, forKey: "comprobarActualizaciones") }
    }

    init(app: TrackpadApp) {
        self.app = app
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    /// Comprobación automática al arrancar, con un margen para no retrasar la
    /// interfaz. El límite de una vez al día se guarda en preferencias.
    func start() {
        guard enabled else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
            self?.check(force: false, notify: true)
        }
    }

    func check(force: Bool, notify: Bool = false, completion: ((Update?) -> Void)? = nil) {
        guard enabled || force else { completion?(nil); return }
        guard !checking else { completion?(available); return }
        if !force, let last = app.defaults.object(forKey: "ultimaComprobacion") as? Date,
           Date().timeIntervalSince(last) < 86_400 {
            completion?(available)
            return
        }

        checking = true
        var request = URLRequest(url: endpoint)
        request.setValue("KAI-Trackpad/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            var update: Update?
            var latest: String?
            if let data, error == nil,
               (response as? HTTPURLResponse)?.statusCode == 200,
               let release = try? JSONDecoder().decode(Release.self, from: data) {
                latest = release.tag_name
                if Version(release.tag_name) > Version(self.currentVersion),
                   let url = URL(string: release.html_url) {
                    update = Update(version: release.tag_name, url: url, notes: release.body ?? "")
                }
            }
            DispatchQueue.main.async {
                self.checking = false
                self.latestVersion = latest
                let changed = update?.version != self.available?.version
                self.available = update
                if latest != nil { self.app.defaults.set(Date(), forKey: "ultimaComprobacion") }
                if changed { self.app.updateMenu() }
                self.app.settings?.refreshUpdates()
                if let update, notify { self.notify(update) }
                completion?(update)
            }
        }.resume()
    }

    func open(_ update: Update) {
        NSWorkspace.shared.open(update.url)
    }

    private struct Release: Decodable {
        let tag_name: String
        let html_url: String
        let body: String?
    }

    // MARK: notificación local

    private func notify(_ update: Update) {
        guard app.defaults.string(forKey: "ultimaVersionAvisada") != update.version else { return }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            guard granted, let self else { return }
            let content = UNMutableNotificationContent()
            content.title = tr("Actualización disponible") + " · " + update.version
            content.body = tr("Hay una versión nueva de KAI Trackpad. Pulsa para ver los cambios y descargarla.")
            content.sound = .default
            content.userInfo = ["url": update.url.absoluteString]
            center.add(UNNotificationRequest(identifier: "kai.update." + update.version,
                                             content: content, trigger: nil))
            DispatchQueue.main.async {
                self.app.defaults.set(update.version, forKey: "ultimaVersionAvisada")
            }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if let text = response.notification.request.content.userInfo["url"] as? String,
           let url = URL(string: text) {
            NSWorkspace.shared.open(url)
        }
        completionHandler()
    }
}
