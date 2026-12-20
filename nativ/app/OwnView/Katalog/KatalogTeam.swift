import SwiftUI

/// Katalog: Team, Person, Firmen-Seite und das Firmen-Blatt mit „Alle Firmen“ (Auftrag N11), je hell und dunkel, mit `tm_` oder
/// `fs_` am Anfang. Alles aus der erfundenen Beispiel-Welt (`firmen.json`, `team__voll`, `team__leer`, `team__ohne_geld`):
/// Bäckerei Sonnenkorn (2 von 6 da), Sonnenkorn Online (allein), Café am Markt (ohne Geld-Recht), dazu die Sonnenkorn Gruppe.
/// Der Zustand `\.teamZustand` öffnet Person und „Alle Firmen“ schon beim Bau.
enum KatalogTeam {
    /// Was ein Eintrag zeigt.
    private enum Bild {
        /// Das Firmen-Blatt; `alle`: schon bei „Alle Firmen“.
        case blatt(alle: Bool)
        /// Eine Seite von rechts aus Start; `person`: die Person darauf schon offen.
        case seite(Unterseite, person: String?)
    }

    /// Bereich Team im Katalog (Auftrag L1): Namen `team…`, `firmen…` (Firmen-Menü), `tm_` und `fs_`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Team", anfaenge: ["team", "firmen", "tm_", "fs_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = [
            SeitenKatalog.eintrag("team", seite: "Team", zustand: "Werte, Seite von rechts aus der Kachel Team", modus: .hell) { zustand in
                zustand.pfadStart = [.team]
            },
            SeitenKatalog.eintrag("team_dunkel", seite: "Team", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.pfadStart = [.team]
            },
            KatalogEintrag(name: "firmen_menue", seite: "Firmen-Menü", zustand: "Blatt als Boxen: Holding mit eingerückten Töchtern, Einzelfirma, + Firma hinzufügen", modus: .hell) {
                AnyView(FirmenMenueBild(zustand: AppZustand()))
            },
        ]
        alle += paar("tm_firmen_blatt", seite: "Firmen-Blatt", zustand: "Knopf „Alle Firmen“, eine Box mit allen Firmen (Töchter eingerückt), Name wählt, „›“ öffnet die Firmen-Seite, + Firma hinzufügen",
                     firma: "baeckerei", bild: .blatt(alle: false))
        alle += paar("tm_firmen_alle", seite: "Firmen-Blatt", zustand: "Alle Firmen geöffnet: Summe 3 von 9 über 4 Firmen, je Firma ihr Stand",
                     firma: "baeckerei", bild: .blatt(alle: true))
        alle += paar("fs_firma", seite: "Firmen-Seite", zustand: "Bäckerei Sonnenkorn: Logo-Farbe, Rolle, Team als Bild (Kreise, Heute da), Mitglieder, gehört zur Holding, Zusatz-Boxen",
                     firma: "baeckerei", bild: .seite(.firmenSeite, person: nil))
        alle += paar("fs_holding", seite: "Firmen-Seite", zustand: "Sonnenkorn Gruppe: ihre drei Töchter zum Wählen",
                     firma: "sonnenkorn", bild: .seite(.firmenSeite, person: nil))
        alle += paar("fs_allein", seite: "Firmen-Seite", zustand: "Sonnenkorn Online allein: nächster Schritt „+ Person“",
                     firma: "online", bild: .seite(.firmenSeite, person: nil))
        alle += paar("tm_team", seite: "Team", zustand: "Heute da 2 von 6, Team als Bild, Personen antippbar mit „›“, Abteilungen, Mein Beitrag, Zusatz-Boxen",
                     firma: "baeckerei", bild: .seite(.team, person: nil))
        alle += paar("tm_team_allein", seite: "Team", zustand: "Sonnenkorn Online allein: „+ Person“ und ein Satz mit dem nächsten Schritt",
                     firma: "online", bild: .seite(.team, person: nil))
        alle += paar("tm_person", seite: "Person", zustand: "Mia Hofer: da seit 6:00, Rolle, Ziele noch nicht geladen, kein Beitrag",
                     firma: "baeckerei", bild: .seite(.team, person: "mia"))
        alle += paar("tm_person_ich", seite: "Person", zustand: "Meine Seite: nicht da, Rolle Inhaber, Beitrag, meine Ziele",
                     firma: "baeckerei", bild: .seite(.team, person: "anna"))
        alle += paar("tm_person_ohne_rechte", seite: "Person", zustand: "Café am Markt ohne Geld-Recht: Paul Winter, kein Beitrag",
                     firma: "cafe", bild: .seite(.team, person: "paul"))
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
