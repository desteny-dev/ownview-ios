import SwiftUI

/// Der Zustand der Seite Geld, der nicht im Speicher (`AppZustand`) liegt: welche Unterseite offen ist, die Filter der Unterseiten,
/// die geöffnete Abteilung oder Person, und die Antworten für Woche
/// und Jahr (heute aus den Beispiel-Dateien derselben Welt). Die Seite legt ihn selbst an; der Katalog setzt ihn von außen
/// über `\.geldZustand`, um eine Unterseite schon offen zu zeigen.
@MainActor
@Observable
final class GeldZustand {
    /// Die offene Unterseite; nil = die Seite selbst.
    var unterseite: GeldUnterseite?
    /// Auftrag D3G: die Filter der Unterseiten (je eine Zeile unter der Kopf-Box). Der Zeitraum liegt im `AppZustand`.
    var richtung: GeldRichtung
    var rhythmus: GeldRhythmus
    var schuldStand: GeldSchuldStand
    /// Die geöffnete Abteilung (Name) auf der Seite Abteilungen; nil = keine.
    var abteilung: String?
    /// Die geöffnete Person (Name) auf der Seite Schulden; nil = keine.
    var person: String?

    /// Beispiel-Dateien, zu denen es Woche und Jahr als eigene Dateien gibt (`geld__woche`, `geld__jahr`).
    static let mitZeitraeumen: Set<String> = ["geld__voll"]

    @ObservationIgnored private var gelesen: [String: GeldAnsicht] = [:]

    init(
        unterseite: GeldUnterseite? = nil,
        richtung: GeldRichtung = .alle,
        rhythmus: GeldRhythmus = .alle,
        schuldStand: GeldSchuldStand = .offen,
        abteilung: String? = nil,
        person: String? = nil
    ) {
        self.unterseite = unterseite
        self.richtung = richtung
        self.rhythmus = rhythmus
        self.schuldStand = schuldStand
        self.abteilung = abteilung
        self.person = person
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
