import SwiftUI

/// Die Unterseiten von Geld (Auftrag N10). Sie liegen im Stapel des Tabs „Geld“ und werden von `GeldSeite` selbst geöffnet;
/// `Unterseite` und `AppZustand` bleiben unberührt.
enum GeldUnterseite: String, Hashable, Identifiable, CaseIterable, Sendable {
    case transaktionen, fixkosten, schulden, abteilungen

    var id: String { rawValue }

    /// Titel der Seite und der Kachel.
    var titel: String {
        switch self {
        case .transaktionen: return "Transaktionen"
        case .fixkosten: return "Fixkosten"
        case .schulden: return "Schulden"
        case .abteilungen: return "Abteilungen"
        }
    }

    /// Das Symbol im Kopf der Kachel.
    var symbol: String {
        switch self {
        case .transaktionen: return "arrow.left.arrow.right"
        case .fixkosten: return "repeat"
        case .schulden: return "creditcard"
        case .abteilungen: return "square.grid.2x2"
        }
    }
}

/// Der Zustand der Seite Geld, der nicht im Speicher (`AppZustand`) liegt: welche Unterseite offen ist, und die Antworten für Woche
/// und Jahr (heute aus den Beispiel-Dateien derselben Welt). Die Seite legt ihn selbst an; der Katalog setzt ihn von außen
/// über `\.geldZustand`, um eine Unterseite schon offen zu zeigen.
@MainActor
@Observable
final class GeldZustand {
    /// Die offene Unterseite; nil = die Seite selbst.
    var unterseite: GeldUnterseite?

    /// Beispiel-Dateien, zu denen es Woche und Jahr als eigene Dateien gibt (`geld__woche`, `geld__jahr`).
    static let mitZeitraeumen: Set<String> = ["geld__voll"]

    @ObservationIgnored private var gelesen: [String: GeldAnsicht] = [:]

    init(unterseite: GeldUnterseite? = nil) {
        self.unterseite = unterseite
    }

    /// Die Antwort für den gewählten Zeitraum. Passt die Antwort im Speicher schon (`basis.zeitraum`), gilt sie; sonst wird bei der
    /// Beispiel-Welt „voll“ die Datei des Zeitraums gelesen (so schickt später der Server die Antwort für `?zeitraum=`).
    func ansicht(zeitraum: Zeitraum, basis: GeldAnsicht, quelle: String?) -> GeldAnsicht {
        if basis.zeitraum == zeitraum.rawValue {
            return basis
        }
        guard let quelle, GeldZustand.mitZeitraeumen.contains(quelle) else {
            return basis
        }
        let name = "geld__\(zeitraum.rawValue)"
        if let vorhanden = gelesen[name] {
            return vorhanden
        }
        let neu = BeispielDaten.geld(name)
        gelesen[name] = neu
        return neu
    }
}

extension EnvironmentValues {
    /// Von außen gesetzter Zustand der Seite Geld (Katalog); ohne ihn legt die Seite einen eigenen an.
    @Entry var geldZustand: GeldZustand? = nil
}
