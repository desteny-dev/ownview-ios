import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Die Stelle, an der jede Anfrage an den Server entsteht (N6: Anmelden und Sitzung, N7: Daten).
/// Jede Anfrage der App trägt den Kopf `X-Zeitzone`: der Server rechnet Tage, Wochen und Fristen in dieser Zone.
/// Nur Foundation: dieselbe Datei läuft in den Linux-Tests am PC (`nativ/werkzeug/swift_sitzung.mjs`).
enum Netz {
    /// Name des Kopfs (so steht er in `nativ/vertrag/`).
    static let kopfZeitzone = "X-Zeitzone"

    /// Adresse des Servers (dieselbe wie in `vite.huelle.config.ts`).
    static let server = URL(string: "https://business-app.at-nathan-dev.workers.dev")!

    /// Die Zeitzone des Geräts (IANA, z. B. „Europe/Vienna“).
    static var zeitzone: String { TimeZone.current.identifier }

    /// Jede Anfrage an den Server entsteht hier, damit der Kopf nie fehlt.
    static func anfrage(_ adresse: URL) -> URLRequest {
        var anfrage = URLRequest(url: adresse)
        anfrage.setValue(zeitzone, forHTTPHeaderField: kopfZeitzone)
        return anfrage
    }
}
