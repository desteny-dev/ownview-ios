import SwiftUI

/// Der Zustand von Team, Person, Firmen-Seite und „Alle Firmen“ (Auftrag N11), der nicht im Speicher (`AppZustand`) liegt:
/// welche Person offen ist, ob im Firmen-Blatt „Alle Firmen“ offen ist, die Team-Antworten der anderen Firmen (für die Summe)
/// und die Ziele anderer Personen. Die Seiten legen ihn selbst an; der Katalog setzt ihn von außen über `\.teamZustand`,
/// um eine Seite schon offen zu zeigen. `AppZustand` und `Unterseite` bleiben unberührt.
@MainActor
@Observable
final class TeamZustand {
    /// Die Kennung der offenen Person auf der Team-Seite; nil = die Team-Seite selbst.
    var person: String?
    /// Zeigt das Firmen-Blatt gerade „Alle Firmen“ (statt der Liste der Firmen)?
    var alleOffen: Bool

    /// Team-Antworten der Firmen, die das Netz gebracht hat (Beispiel-Welt: nicht gebraucht, dort liest `antwort` sofort).
    private(set) var netz: [String: TeamAnsicht] = [:]
    /// Ziele anderer Personen, vom Server auf `?person=` geholt: Person → Karten. Fehlt der Eintrag, ist die Antwort noch nicht da.
    private(set) var zieleAndere: [String: [ZielKarte]] = [:]

    @ObservationIgnored private var gelesen: [String: TeamAnsicht] = [:]

    init(person: String? = nil, alleOffen: Bool = false) {
        self.person = person
        self.alleOffen = alleOffen
    }

    /// Die Team-Antwort einer Firma für die Summe. Aktive Firma: die Antwort aus dem Speicher (sie ist die frischeste). Sonst die
    /// vom Netz, oder in der Beispiel-Welt (Quelle liefert sofort) die Datei der Firma; nil, solange sie fehlt.
    func antwort(firma: String, zustand: AppZustand) -> TeamAnsicht? {
        if firma == zustand.firmaKennung, zustand.team != .laedt {
            return zustand.team
        }
        if let vorhanden = netz[firma] ?? gelesen[firma] {
            return vorhanden
        }
        guard zustand.quelle.liefertSofort,
              let team = zustand.quelle.sofort(AbrufAnfrage(firma: firma, art: .team))?.ansicht.alsTeam,
              team != .laedt else {
            return nil
        }
        gelesen[firma] = team
        return team
    }

    /// Alle Antworten der zählenden Firmen als Wörterbuch (fehlende Firmen fehlen).
    func antworten(zustand: AppZustand) -> [String: TeamAnsicht] {
        var alle: [String: TeamAnsicht] = [:]
        for firma in TeamRechnung.zaehlende(zustand.firmen.firmen) {
            if let team = antwort(firma: firma.kennung, zustand: zustand) {
                alle[firma.kennung] = team
            }
        }
        return alle
    }

    /// Holt die Team-Antworten der Firmen, die noch fehlen (nur am Netz; die Beispiel-Welt braucht es nicht).
    func ladeAlle(zustand: AppZustand) async {
        guard !zustand.quelle.liefertSofort else { return }
        for firma in TeamRechnung.zaehlende(zustand.firmen.firmen) where antwort(firma: firma.kennung, zustand: zustand) == nil {
            let anfrage = AbrufAnfrage(firma: firma.kennung, art: .team)
            if let team = try? await zustand.quelle.hole(anfrage).ansicht.alsTeam {
                netz[firma.kennung] = team
            }
        }
    }

    /// Holt die Ziele einer anderen Person (`?person=`). Die Beispiel-Welt hat keine Antwort je Person (die Datei gilt für alle),
    /// dort bleibt es bei „noch nicht da“; die eigenen Ziele stehen schon in der Antwort von Ziele (`meins`).
    func ladeZiele(person: TeamPerson, zustand: AppZustand) async {
        guard !person.ich, !zustand.quelle.liefertSofort, zieleAndere[person.kennung] == nil else { return }
        let anfrage = AbrufAnfrage(firma: zustand.firmaKennung, art: .ziele, werte: ["person": person.kennung])
        if let ziele = try? await zustand.quelle.hole(anfrage).ansicht.alsZiele {
            zieleAndere[person.kennung] = ziele.ziele
        }
    }
}

extension EnvironmentValues {
    /// Von außen gesetzter Zustand von Team und Firmen-Blatt (Katalog); ohne ihn legt die Seite einen eigenen an.
    @Entry var teamZustand: TeamZustand? = nil
}
