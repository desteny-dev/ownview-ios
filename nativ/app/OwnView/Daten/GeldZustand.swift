import SwiftUI

/// Der Zustand der Seite Geld, der nicht im Speicher (`AppZustand`) liegt: welche Unterseite offen ist, die Filter der Unterseiten
/// (seit Nachtrag D3R auch Abteilung und Unternehmen in Transaktionen), die geöffnete Person, die Antworten der Töchter einer
/// Holding und die Antworten für Woche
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
    /// Filter „Abteilung“ in Transaktionen (Name aus `abteilungen.liste`); nil = alle. Gewählt zeigt die Kopf-Box ihr Budget.
    var abteilung: String?
    /// Filter „Unternehmen“ in Transaktionen einer Holding (Kennung einer Tochter); nil = die Holding selbst.
    var unternehmen: String?
    /// Die geöffnete Person (Name) auf der Seite Schulden; nil = keine.
    var person: String?

    /// Beispiel-Dateien, zu denen es Woche und Jahr als eigene Dateien gibt (`geld__woche`, `geld__jahr`).
    static let mitZeitraeumen: Set<String> = ["geld__voll"]

    @ObservationIgnored private var gelesen: [String: GeldAnsicht] = [:]
    /// Geld-Antworten der Töchter, die das Netz gebracht hat (Beispiel-Welt: nicht gebraucht, dort liest `tochter` sofort).
    private(set) var netz: [String: GeldAnsicht] = [:]
    @ObservationIgnored private var toechterGelesen: [String: GeldAnsicht] = [:]

    init(
        unterseite: GeldUnterseite? = nil,
        richtung: GeldRichtung = .alle,
        rhythmus: GeldRhythmus = .alle,
        schuldStand: GeldSchuldStand = .offen,
        abteilung: String? = nil,
        unternehmen: String? = nil,
        person: String? = nil
    ) {
        self.unterseite = unterseite
        self.richtung = richtung
        self.rhythmus = rhythmus
        self.schuldStand = schuldStand
        self.abteilung = abteilung
        self.unternehmen = unternehmen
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

    /// Die Geld-Antwort einer Tochter (Filter „Unternehmen“). Vom Netz, oder in der Beispiel-Welt (Quelle liefert sofort) die
    /// Datei der Firma; nil, solange sie fehlt. Die Antwort gilt für den Monat (der Server kennt `?zeitraum=` je Firma noch nicht).
    func tochter(_ firma: String, zustand: AppZustand) -> GeldAnsicht? {
        if let vorhanden = netz[firma] ?? toechterGelesen[firma] {
            return vorhanden
        }
        guard zustand.quelle.liefertSofort,
              let geld = zustand.quelle.sofort(AbrufAnfrage(firma: firma, art: .geld))?.ansicht.alsGeld else {
            return nil
        }
        toechterGelesen[firma] = geld
        return geld
    }

    /// Holt die Geld-Antwort der gewählten Tochter, wenn sie fehlt (nur am Netz).
    func ladeTochter(zustand: AppZustand) async {
        guard let firma = unternehmen, !zustand.quelle.liefertSofort, tochter(firma, zustand: zustand) == nil else { return }
        if let geld = try? await zustand.quelle.hole(AbrufAnfrage(firma: firma, art: .geld)).ansicht.alsGeld {
            netz[firma] = geld
        }
    }
}

extension EnvironmentValues {
    /// Von außen gesetzter Zustand der Seite Geld (Katalog); ohne ihn legt die Seite einen eigenen an.
    @Entry var geldZustand: GeldZustand? = nil
}
