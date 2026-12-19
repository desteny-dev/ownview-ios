import SwiftUI

/// Katalog: das Konto-Blatt mit seinen Seiten (Auftrag N12), je hell und dunkel, alles mit `ko_` am Anfang: das Blatt selbst (Name,
/// Mein Beitrag, Verlauf, Firmen-Seite, Einstellungen, unten Abmelden und Konto löschen), die Seiten Einstellungen, Verlauf (voll und leer)
/// und Mein Beitrag. Ein offenes Blatt lässt sich nicht als Bild der Seite bauen; `KontoBlattBild` zeigt dasselbe `KontoBlatt` wie die App
/// über der abgedunkelten App. Der Verlauf ist der erfundene `VerlaufBeispiel` mit festem „Jetzt“, damit die Bilder immer gleich sind.
enum KontoKatalog {
    /// Bereich Konto im Katalog (Auftrag L1): Namen `ko_`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Konto", anfaenge: ["ko_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        alle += paar("ko_konto", zustand: "Blatt: Name, Mein Beitrag, Verlauf, Firmen-Seite, Einstellungen; unten Abmelden und Konto löschen", pfad: [], verlauf: .laedt)
        alle += paar("ko_einstellungen", zustand: "Seite Einstellungen im Blatt: Erscheinungsbild System, Hell, Dunkel", pfad: [.einstellungen], verlauf: .laedt)
        alle += paar("ko_verlauf", zustand: "Seite Verlauf im Blatt: nach Tagen, neuester zuerst", pfad: [.verlauf], verlauf: .da(VerlaufBeispiel.eintraege, weiter: nil))
        alle += paar("ko_verlauf_leer", zustand: "Seite Verlauf leer: ruhiger Hinweis", pfad: [.verlauf], verlauf: .da([], weiter: nil))
        alle += paar("ko_beitrag", zustand: "Seite Mein Beitrag im Blatt: Prozent und Erklärung", pfad: [.beitrag], verlauf: .laedt)
        return alle
    }

    /// Ein Eintrag hell und derselbe dunkel (`<name>` und `<name>_dunkel`).
    @MainActor
    private static func paar(_ name: String, zustand: String, pfad: [KontoSeite], verlauf: KontoVerlaufStand) -> [KatalogEintrag] {
        [
            eintrag(name, zustand: zustand, modus: .hell, pfad: pfad, verlauf: verlauf),
            eintrag("\(name)_dunkel", zustand: "\(zustand), dunkel", modus: .dunkel, pfad: pfad, verlauf: verlauf),
        ]
    }

    @MainActor
    private static func eintrag(_ name: String, zustand: String, modus: KatalogEintrag.Modus, pfad: [KontoSeite], verlauf: KontoVerlaufStand) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: "Konto", zustand: zustand, modus: modus) {
            let appZustand = AppZustand()
            let kontoZustand = KontoZustand(pfad: pfad, verlauf: verlauf, jetztFest: VerlaufBeispiel.jetzt, zone: VerlaufBeispiel.zone)
            return AnyView(
                KontoBlattBild(zustand: appZustand)
                    .environment(\.kontoZustand, kontoZustand)
                    .environment(SitzungsZustand.ohneServer(angemeldet: true))
            )
        }
    }
}

/// Abbild des Konto-Blatts für die Katalog-Bilder: die App abgedunkelt, darüber das Blatt in der großen Stufe (deckt Kopf und Tab-Leiste zu).
struct KontoBlattBild: View {
    let zustand: AppZustand

    var body: some View {
        ZStack(alignment: .bottom) {
            Wurzel(zustand: zustand)
                .allowsHitTesting(false)
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            KontoBlatt(zustand: zustand)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Ecke.hauptbox, topTrailingRadius: Ecke.hauptbox, style: .continuous))
                .padding(.top, Abstand.s24)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}
