import SwiftUI

/// Katalog: Start in den Zuständen Werte, leer und lädt, hell und dunkel.
enum KatalogStart {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("start", seite: "Start", zustand: "Werte; Kopf: Firmen-Pille, „+“, Konto", modus: .hell) { _ in },
            SeitenKatalog.eintrag("start_dunkel", seite: "Start", zustand: "Werte, dunkel", modus: .dunkel) { _ in },
            SeitenKatalog.eintrag("start_leer", seite: "Start", zustand: "leer: zweite Firma ohne Hauptziel, Kontostand, Personen", modus: .hell) { zustand in
                if let leer = zustand.firmen.firmen.first(where: { $0.daten?.start == "start__leer" }) {
                    zustand.firmaKennung = leer.kennung
                }
            },
            SeitenKatalog.eintrag("start_laedt", seite: "Start", zustand: "lädt: graue Platzhalter", modus: .hell) { zustand in
                zustand.start = .laedt
            },
        ]
    }
}
