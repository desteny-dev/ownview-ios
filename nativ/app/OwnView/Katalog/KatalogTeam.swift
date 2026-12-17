import SwiftUI

/// Katalog: Team, Person, Firmen-Seite und das Firmen-Blatt mit „Alle Firmen“ (Auftrag N11), je hell und dunkel, mit `tm_` oder
/// `fs_` am Anfang. Alles aus der erfundenen Beispiel-Welt (`firmen.json`, `team__voll`, `team__leer`, `team__ohne_geld`):
/// Nordlicht Games (2 von 6 da), Atelier Sonnwend (allein), Kollektiv Lichtung (ohne Geld-Recht), dazu die Holding Nordlicht.
/// Der Zustand `\.teamZustand` öffnet Person und „Alle Firmen“ schon beim Bau.
enum KatalogTeam {
    /// Was ein Eintrag zeigt.
    private enum Bild {
        /// Das Firmen-Blatt; `alle`: schon bei „Alle Firmen“.
        case blatt(alle: Bool)
        /// Eine Seite von rechts aus Start; `person`: die Person darauf schon offen.
        case seite(Unterseite, person: String?)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        alle += paar("tm_firmen_blatt", seite: "Firmen-Blatt", zustand: "Alle Firmen oben (Heute da 3 von 9), Firmen, Team und Firmen-Seite der aktiven Firma",
                     firma: "nordlicht", bild: .blatt(alle: false))
        alle += paar("tm_firmen_alle", seite: "Firmen-Blatt", zustand: "Alle Firmen geöffnet: Summe 3 von 9 über 4 Firmen, je Firma ihr Stand",
                     firma: "nordlicht", bild: .blatt(alle: true))
        alle += paar("fs_firma", seite: "Firmen-Seite", zustand: "Nordlicht Games: Logo-Farbe, Rolle, sechs Mitglieder, gehört zur Holding",
                     firma: "nordlicht", bild: .seite(.firmenSeite, person: nil))
        alle += paar("fs_holding", seite: "Firmen-Seite", zustand: "Holding Nordlicht: ihre drei Töchter zum Wählen",
                     firma: "nordlicht-holding", bild: .seite(.firmenSeite, person: nil))
        alle += paar("fs_allein", seite: "Firmen-Seite", zustand: "Atelier Sonnwend allein: nächster Schritt „+ Person“",
                     firma: "sonnwend", bild: .seite(.firmenSeite, person: nil))
        alle += paar("tm_team", seite: "Team", zustand: "Heute da 2 von 6, Personen antippbar mit „›“, Abteilungen, Mein Beitrag",
                     firma: "nordlicht", bild: .seite(.team, person: nil))
        alle += paar("tm_team_allein", seite: "Team", zustand: "Atelier Sonnwend allein: „+ Person“ und ein Satz mit dem nächsten Schritt",
                     firma: "sonnwend", bild: .seite(.team, person: nil))
        alle += paar("tm_person", seite: "Person", zustand: "Mia Hofer: da seit 9:14, Rolle, Ziele noch nicht geladen, kein Beitrag",
                     firma: "nordlicht", bild: .seite(.team, person: "mia"))
        alle += paar("tm_person_ich", seite: "Person", zustand: "Meine Seite: nicht da, Rolle Inhaber, Beitrag, meine Ziele",
                     firma: "nordlicht", bild: .seite(.team, person: "anna"))
        alle += paar("tm_person_ohne_rechte", seite: "Person", zustand: "Kollektiv Lichtung ohne Geld-Recht: Jakob Stein, kein Beitrag",
                     firma: "lichtung", bild: .seite(.team, person: "jakob"))
        return alle
    }

    /// Ein Eintrag hell und derselbe dunkel (`<name>` und `<name>_dunkel`).
    @MainActor
    private static func paar(_ name: String, seite: String, zustand: String, firma: String, bild: Bild) -> [KatalogEintrag] {
        [
            eintrag(name, seite: seite, zustand: zustand, modus: .hell, firma: firma, bild: bild),
            eintrag("\(name)_dunkel", seite: seite, zustand: "\(zustand), dunkel", modus: .dunkel, firma: firma, bild: bild),
        ]
    }

    @MainActor
    private static func eintrag(
        _ name: String,
        seite: String,
        zustand: String,
        modus: KatalogEintrag.Modus,
        firma: String,
        bild: Bild
    ) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: seite, zustand: zustand, modus: modus) {
            let appZustand = AppZustand()
            appZustand.firmaKennung = firma
            switch bild {
            case .blatt(let alle):
                return AnyView(FirmenMenueBild(zustand: appZustand).environment(\.teamZustand, TeamZustand(alleOffen: alle)))
            case .seite(let unterseite, let person):
                appZustand.pfadStart = [unterseite]
                return AnyView(Wurzel(zustand: appZustand).environment(\.teamZustand, TeamZustand(person: person)))
            }
        }
    }
}
