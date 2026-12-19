import SwiftUI

/// Katalog: Team (Seite von rechts aus Start), Kalender, Ziele und Geld, je hell und dunkel; Ziele auch leer (blasse Hauptbox).
enum KatalogTabs {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("team", seite: "Team", zustand: "Werte, Seite von rechts aus der Kachel Team", modus: .hell) { zustand in
                zustand.pfadStart = [.team]
            },
            SeitenKatalog.eintrag("team_dunkel", seite: "Team", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.pfadStart = [.team]
            },
            SeitenKatalog.eintrag("kalender", seite: "Kalender", zustand: "Werte, aktiver Tab in Blau", modus: .hell) { zustand in
                zustand.tab = .kalender
            },
            SeitenKatalog.eintrag("kalender_dunkel", seite: "Kalender", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .kalender
            },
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
            SeitenKatalog.eintrag("geld", seite: "Geld", zustand: "Werte, Zeitraum Monat", modus: .hell) { zustand in
                zustand.tab = .geld
            },
            SeitenKatalog.eintrag("geld_dunkel", seite: "Geld", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .geld
            },
            KatalogEintrag(name: "firmen_menue", seite: "Firmen-Menü", zustand: "Blatt als Boxen: Holding mit eingerückten Töchtern, Einzelfirma, + Firma hinzufügen", modus: .hell) {
                AnyView(FirmenMenueBild(zustand: AppZustand()))
            },
        ]
    }
}
