import SwiftUI

/// Katalog: die Seite Ziele in allen Zuständen (Auftrag N9), je hell und dunkel: Liste, gefiltert (Filter ohne Treffer), leer
/// (keine Ziele), die Ziel-Seite (von rechts aus der Karte „Zweite Filiale eröffnen“) und die Kalender-Ansicht. Alles aus der erfundenen
/// Beispiel-Welt (Bäckerei Sonnenkorn, Personen aus `ziele__voll`); die Namen beginnen mit `zl_`, weil `ziele_…` schon vergeben ist.
/// Die Beispiele haben keine Ziele mit eingetragener Person: Darum ist „Mia“ im Filter leer und zeigt den leeren Zustand.
enum KatalogZiele {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("zl_liste", seite: "Ziele", zustand: "Liste: Hauptbox, Pille „Alle“, Karten mit Schritten", modus: .hell) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("zl_liste_dunkel", seite: "Ziele", zustand: "Liste, dunkel", modus: .dunkel) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("zl_gefiltert", seite: "Ziele", zustand: "gefiltert auf Mia: kein Treffer, Karte mit „Alle zeigen“ und „+ Ziel“", modus: .hell) { zustand in
                gefiltert(zustand)
            },
            SeitenKatalog.eintrag("zl_gefiltert_dunkel", seite: "Ziele", zustand: "gefiltert, dunkel", modus: .dunkel) { zustand in
                gefiltert(zustand)
            },
            SeitenKatalog.eintrag("zl_leer", seite: "Ziele", zustand: "keine Ziele: blasse Hauptbox, Karte mit „+ Ziel“", modus: .hell) { zustand in
                leer(zustand)
            },
            SeitenKatalog.eintrag("zl_leer_dunkel", seite: "Ziele", zustand: "keine Ziele, dunkel", modus: .dunkel) { zustand in
                leer(zustand)
            },
            SeitenKatalog.eintrag("zl_ziel", seite: "Ziel", zustand: "Seite von rechts aus der Karte Zweite Filiale eröffnen", modus: .hell) { zustand in
                ziel(zustand)
            },
            SeitenKatalog.eintrag("zl_ziel_dunkel", seite: "Ziel", zustand: "Ziel-Seite, dunkel", modus: .dunkel) { zustand in
                ziel(zustand)
            },
            SeitenKatalog.eintrag("zl_kalender", seite: "Ziele", zustand: "Kalender-Ansicht: Tage mit Fristen", modus: .hell) { zustand in
                kalender(zustand)
            },
            SeitenKatalog.eintrag("zl_kalender_dunkel", seite: "Ziele", zustand: "Kalender-Ansicht, dunkel", modus: .dunkel) { zustand in
                kalender(zustand)
            },
        ]
    }

    @MainActor
    private static func liste(_ zustand: AppZustand) {
        zustand.tab = .ziele
    }

    @MainActor
    private static func gefiltert(_ zustand: AppZustand) {
        zustand.tab = .ziele
        zustand.zielePerson = "mia"
    }

    @MainActor
    private static func leer(_ zustand: AppZustand) {
        zustand.tab = .ziele
        zustand.ziele = BeispielDaten.ziele("ziele__leer")
    }

    @MainActor
    private static func ziel(_ zustand: AppZustand) {
        zustand.tab = .ziele
        ZieleVorgabe.oeffne("zweite-filiale", fuer: zustand)
    }

    @MainActor
    private static func kalender(_ zustand: AppZustand) {
        zustand.tab = .ziele
        zustand.zieleKalender = true
    }
}
