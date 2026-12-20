import SwiftUI

/// Katalog: die Seite Ziele in allen Zuständen (Auftrag N9), je hell und dunkel: Liste, gefiltert (Filter ohne Treffer), leer
/// (keine Ziele), die Ziel-Seite (von rechts aus der Karte „Zweite Filiale eröffnen“) und die Kalender-Ansicht. Alles aus der erfundenen
/// Beispiel-Welt (Bäckerei Sonnenkorn, Personen aus `ziele__voll`); die Namen beginnen mit `zl_`, weil `ziele_…` schon vergeben ist.
/// Die Beispiele haben keine Ziele mit eingetragener Person: Darum ist „Mia“ im Filter leer und zeigt den leeren Zustand.
/// D3R: Ziel ohne Unterziele („Lieferdienst starten“), die Erledigt-Liste (Neuer Backofen, Kasse umstellen) und „alles
/// erledigt“ (eine Kopie der Beispiel-Ziele, in der alles abgehakt ist; die Beispiel-Dateien selbst bleiben eine Welt).
enum KatalogZiele {
    /// Bereich Ziele im Katalog (Auftrag L1): Namen `ziele…` (Tab hell, dunkel, leer) und `zl_`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Ziele", anfaenge: ["ziele", "zl_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("ziele", seite: "Ziele", zustand: "Werte", modus: .hell) { zustand in
                zustand.tab = .ziele
            },
            SeitenKatalog.eintrag("ziele_dunkel", seite: "Ziele", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .ziele
            },
            SeitenKatalog.eintrag("ziele_leer_a", seite: "Ziele", zustand: "leer, Hauptbox blass und flach", modus: .hell) { zustand in
                zustand.tab = .ziele
                zustand.ziele = BeispielDaten.ziele("ziele__leer")
            },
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
            SeitenKatalog.eintrag("zl_leer", seite: "Ziele", zustand: "keine Ziele: leere Hauptbox „+ Erstes Ziel“, darunter die Zusatz-Box", modus: .hell) { zustand in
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
            SeitenKatalog.eintrag("zl_ziel_ohne", seite: "Ziel", zustand: "Lieferdienst starten ohne Unterziele: 0 %, Wer, Fällig, „Als erledigt abhaken“, Notiz", modus: .hell) { zustand in
                zielOhne(zustand)
            },
            SeitenKatalog.eintrag("zl_ziel_ohne_dunkel", seite: "Ziel", zustand: "Ziel ohne Unterziele, dunkel", modus: .dunkel) { zustand in
                zielOhne(zustand)
            },
            SeitenKatalog.eintrag("zl_erledigt", seite: "Ziele", zustand: "Erledigt-Liste von rechts: Neuer Backofen, Kasse umstellen", modus: .hell) { zustand in
                erledigt(zustand)
            },
            SeitenKatalog.eintrag("zl_erledigt_dunkel", seite: "Ziele", zustand: "Erledigt-Liste, dunkel", modus: .dunkel) { zustand in
                erledigt(zustand)
            },
            SeitenKatalog.eintrag("zl_alles_erledigt", seite: "Ziele", zustand: "alles erledigt: „5 von 5“, 100 %, „Alles erledigt“, nur die Zeile „Erledigt“", modus: .hell) { zustand in
                zustand.tab = .ziele
                var daten = BeispielDaten.ziele("ziele__voll")
                daten.ziele = daten.ziele.map(abgehakt)
                zustand.ziele = daten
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
    private static func zielOhne(_ zustand: AppZustand) {
        zustand.tab = .ziele
        ZieleVorgabe.oeffne("lieferdienst", fuer: zustand)
    }

    @MainActor
    private static func erledigt(_ zustand: AppZustand) {
        zustand.tab = .ziele
        ZieleVorgabe.oeffne(ZieleVorgabe.erledigt, fuer: zustand)
    }

    /// Ein Ziel mit allen Unterzielen als erledigt.
    private static func abgehakt(_ karte: ZielKarte) -> ZielKarte {
        var karte = karte
        karte.zustand = "erledigt"
        karte.erledigt = true
        karte.wartetAuf = nil
        karte.kinder = karte.kinder.map(abgehakt)
        return karte
    }

    @MainActor
    private static func kalender(_ zustand: AppZustand) {
        zustand.tab = .ziele
        zustand.zieleKalender = true
    }
}
