import Foundation

/// Die Stelle, an der die Netz-Schicht entstehen wird (N2/N3 liefern den Server, die App liest heute noch Beispiel-Dateien).
/// Jede Anfrage der App trägt den Kopf `X-Zeitzone`: der Server rechnet Tage, Wochen und Fristen in dieser Zone.
enum Netz {
    /// Name des Kopfs (so steht er in `nativ/vertrag/`).
    static let kopfZeitzone = "X-Zeitzone"

    /// Die Zeitzone des Geräts (IANA, z. B. „Europe/Vienna“).
    static var zeitzone: String { TimeZone.current.identifier }

    /// Jede Anfrage an den Server entsteht hier, damit der Kopf nie fehlt.
    static func anfrage(_ adresse: URL) -> URLRequest {
        var anfrage = URLRequest(url: adresse)
        anfrage.setValue(zeitzone, forHTTPHeaderField: kopfZeitzone)
        return anfrage
    }
}
