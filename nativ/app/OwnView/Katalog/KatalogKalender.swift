import SwiftUI

/// Katalog: die Seite Kalender in allen Ansichten (Auftrag N8), je hell und dunkel: Woche, Jahr, Liste, die Seite „Termin“ und ein
/// leerer Monat. Der Monat selbst steht schon in `KatalogTabs` („kalender“, „kalender_dunkel“). Alles aus der erfundenen
/// Beispiel-Welt (Bäckerei Sonnenkorn, anna, Mehl-Lieferung); der leere Monat ist der Jänner danach, in dem nichts eingetragen ist.
enum KatalogKalender {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("kal_woche", seite: "Kalender", zustand: "Woche, Pille auf Woche", modus: .hell) { zustand in
                woche(zustand)
            },
            SeitenKatalog.eintrag("kal_woche_dunkel", seite: "Kalender", zustand: "Woche, dunkel", modus: .dunkel) { zustand in
                woche(zustand)
            },
            SeitenKatalog.eintrag("kal_jahr", seite: "Kalender", zustand: "Jahr, Pille auf Jahr", modus: .hell) { zustand in
                jahr(zustand)
            },
            SeitenKatalog.eintrag("kal_jahr_dunkel", seite: "Kalender", zustand: "Jahr, dunkel", modus: .dunkel) { zustand in
                jahr(zustand)
            },
            SeitenKatalog.eintrag("kal_liste", seite: "Kalender", zustand: "Liste statt Raster", modus: .hell) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("kal_liste_dunkel", seite: "Kalender", zustand: "Liste, dunkel", modus: .dunkel) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("kal_termin", seite: "Termin", zustand: "Seite von rechts aus dem Termin Mehl-Lieferung", modus: .hell) { zustand in
                termin(zustand)
            },
            SeitenKatalog.eintrag("kal_termin_dunkel", seite: "Termin", zustand: "Termin, dunkel", modus: .dunkel) { zustand in
                termin(zustand)
            },
            SeitenKatalog.eintrag("kal_leer", seite: "Kalender", zustand: "leer: Hauptbox „+ Erster Termin“, Zusatz-Boxen Kalender abonnieren und Zeit nachtragen", modus: .hell) { zustand in
                leererMonat(zustand)
            },
            SeitenKatalog.eintrag("kal_leer_dunkel", seite: "Kalender", zustand: "leerer Monat, dunkel", modus: .dunkel) { zustand in
                leererMonat(zustand)
            },
        ]
    }

    @MainActor
    private static func woche(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderZeitraum = .woche
    }

    @MainActor
    private static func jahr(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderZeitraum = .jahr
    }

    @MainActor
    private static func liste(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderListe = true
    }

    @MainActor
    private static func termin(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.terminDatum = "2026-12-11"
        zustand.terminKennung = "mehl-lieferung"
        zustand.pfadKalender = [.termin]
    }

    @MainActor
    /// D3R: die Firma ohne Termine (Sonnenkorn Online, `kalender__leer`), damit die leere Hauptbox „+ Erster Termin“ steht.
    private static func leererMonat(_ zustand: AppZustand) {
        zustand.tab = .kalender
        if let firma = zustand.firmen.firmen.first(where: { $0.daten?.kalender == "kalender__leer" }) {
            zustand.firmaKennung = firma.kennung
        }
        zustand.ladeKalender()
    }
}
