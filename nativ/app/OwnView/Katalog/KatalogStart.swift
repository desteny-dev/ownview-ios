import SwiftUI

/// Katalog: Start in den Zuständen Werte, leer und lädt, dunkel und Kopf-Variante B (VORGABE §12, V1).
enum KatalogStart {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("start", seite: "Start", zustand: "Werte, Kopf A („+“, Verlauf, Konto)", modus: .hell) { _ in },
            SeitenKatalog.eintrag("start_dunkel", seite: "Start", zustand: "Werte, dunkel", modus: .dunkel) { _ in },
            SeitenKatalog.eintrag("start_leer", seite: "Start", zustand: "leer: zweite Firma ohne Hauptziel, Kontostand, Personen", modus: .hell) { zustand in
                if let zweite = zustand.firmen.firmen.dropFirst().first {
                    zustand.firmaKennung = zweite.kennung
                }
            },
            SeitenKatalog.eintrag("start_laedt", seite: "Start", zustand: "lädt: graue Platzhalter", modus: .hell) { zustand in
                zustand.start = .laedt
            },
            SeitenKatalog.eintrag("start_kopf_b", seite: "Start", zustand: "Kopf B: nur „+“ und Konto", modus: .hell) { zustand in
                zustand.kopf = .b
            },
        ]
    }
}
