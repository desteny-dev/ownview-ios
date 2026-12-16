import SwiftUI

/// Katalog: Kalender, Ziele und Geld (Hauptbox und Filter-Zeile); Ziele auch leer (blasse Hauptbox).
enum KatalogTabs {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("kalender", seite: "Kalender", zustand: "Werte, aktiver Tab in Blau", modus: .hell) { zustand in
                zustand.tab = .kalender
            },
            SeitenKatalog.eintrag("ziele", seite: "Ziele", zustand: "Werte", modus: .hell) { zustand in
                zustand.tab = .ziele
            },
            SeitenKatalog.eintrag("ziele_leer_a", seite: "Ziele", zustand: "leer, Hauptbox blass und flach", modus: .hell) { zustand in
                zustand.tab = .ziele
                zustand.ziele = BeispielDaten.ziele("ziele__leer")
            },
            SeitenKatalog.eintrag("geld", seite: "Geld", zustand: "Werte, Zeitraum Monat", modus: .hell) { zustand in
                zustand.tab = .geld
            },
            SeitenKatalog.eintrag("geld_dunkel", seite: "Geld", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .geld
            },
            KatalogEintrag(name: "firmen_menue", seite: "Firmen-Menü", zustand: "nach Holding gruppiert", modus: .hell) {
                AnyView(FirmenMenueBild(zustand: AppZustand()))
            },
        ]
    }
}
