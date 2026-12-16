import SwiftUI

/// Katalog: Kalender, Ziele und Geld (Hauptbox und Filter-Zeile), mit den Varianten V3 (leere Hauptbox) und V4 (aktiver Tab).
enum KatalogTabs {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("kalender", seite: "Kalender", zustand: "Werte, aktiver Tab in Blau (Variante A)", modus: .hell) { zustand in
                zustand.tab = .kalender
            },
            SeitenKatalog.eintrag("kalender_tab_b", seite: "Kalender", zustand: "aktiver Tab immer Blau (Variante B)", modus: .hell) { zustand in
                zustand.tab = .kalender
                zustand.tabFarbe = .b
            },
            SeitenKatalog.eintrag("ziele", seite: "Ziele", zustand: "Werte", modus: .hell) { zustand in
                zustand.tab = .ziele
            },
            SeitenKatalog.eintrag("ziele_leer_a", seite: "Ziele", zustand: "leer, Hauptbox blass (Variante A)", modus: .hell) { zustand in
                zustand.tab = .ziele
                zustand.ziele = BeispielDaten.ziele("ziele__leer")
                zustand.leer = .a
            },
            SeitenKatalog.eintrag("ziele_leer_b", seite: "Ziele", zustand: "leer, Hauptbox kräftig (Variante B)", modus: .hell) { zustand in
                zustand.tab = .ziele
                zustand.ziele = BeispielDaten.ziele("ziele__leer")
                zustand.leer = .b
            },
            SeitenKatalog.eintrag("geld", seite: "Geld", zustand: "Werte, Zeitraum Monat", modus: .hell) { zustand in
                zustand.tab = .geld
            },
            SeitenKatalog.eintrag("geld_dunkel", seite: "Geld", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .geld
            },
        ]
    }
}
