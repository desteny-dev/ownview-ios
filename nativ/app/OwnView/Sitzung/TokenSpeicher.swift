import Foundation

/// Was nach dem Anmelden auf dem Gerät bleibt: das Token und die Adresse (sie steht beim nächsten Anmelden schon im Feld).
struct GespeicherteSitzung: Codable, Equatable, Sendable {
    var token: String
    var email: String?
}

/// Ort für die Sitzung. In der App der Schlüsselbund (`SchluesselbundSpeicher`), in Tests, Katalog und Vorführung
/// `SpeicherImSpeicher`.
@MainActor
protocol TokenSpeicher: AnyObject {
    func lesen() -> GespeicherteSitzung?
    /// `false`: konnte nicht speichern.
    @discardableResult
    func schreiben(_ sitzung: GespeicherteSitzung) -> Bool
    func loeschen()
}

/// Sitzung nur im Arbeitsspeicher (Tests, Katalog, Vorführung). Nichts bleibt nach dem Beenden.
@MainActor
final class SpeicherImSpeicher: TokenSpeicher {
    private var sitzung: GespeicherteSitzung?

    init(_ sitzung: GespeicherteSitzung? = nil) {
        self.sitzung = sitzung
    }

    func lesen() -> GespeicherteSitzung? { sitzung }

    func schreiben(_ sitzung: GespeicherteSitzung) -> Bool {
        self.sitzung = sitzung
        return true
    }

    func loeschen() { sitzung = nil }
}
