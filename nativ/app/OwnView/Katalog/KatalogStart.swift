import SwiftUI

/// Katalog: Start Version 2 in den Zuständen Werte, ohne Geld-Recht, leer und lädt, hell und dunkel (Auftrag D1 Punkt 6).
enum KatalogStart {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            SeitenKatalog.eintrag("start", seite: "Start", zustand: "Werte; Kopf: Firmen-Pille, „+“, Profil-Kreis; Hauptziel mit „Als Nächstes“ und „Fällig“", modus: .hell) { _ in },
            SeitenKatalog.eintrag("start_dunkel", seite: "Start", zustand: "Werte, dunkel", modus: .dunkel) { _ in },
            SeitenKatalog.eintrag("start_ohne_geld", seite: "Start", zustand: "ohne Geld-Recht: Zeit über die ganze Breite", modus: .hell) { zustand in
                waehle(zustand, start: "start__ohne_geld")
            },
            SeitenKatalog.eintrag("start_ohne_geld_dunkel", seite: "Start", zustand: "ohne Geld-Recht, dunkel", modus: .dunkel) { zustand in
                waehle(zustand, start: "start__ohne_geld")
            },
            SeitenKatalog.eintrag("start_leer", seite: "Start", zustand: "leer: Hauptziel-Box „+ Erstes Ziel“, ohne Kapital und Personen", modus: .hell) { zustand in
                waehle(zustand, start: "start__leer")
            },
            SeitenKatalog.eintrag("start_leer_dunkel", seite: "Start", zustand: "leer, dunkel", modus: .dunkel) { zustand in
                waehle(zustand, start: "start__leer")
            },
            SeitenKatalog.eintrag("start_laedt", seite: "Start", zustand: "lädt: graue Platzhalter", modus: .hell) { zustand in
                zustand.start = .laedt
            },
            SeitenKatalog.eintrag("start_keine_verbindung", seite: "Start", zustand: "ohne Netz: letzter Stand, ruhig „Keine Verbindung“ unter dem Kopf", modus: .hell) { zustand in
                zustand.keineVerbindung = true
            },
        ]
    }

    /// Wählt die erste Firma, deren Start-Daten aus der Datei `start` kommen.
    @MainActor
    private static func waehle(_ zustand: AppZustand, start: String) {
        if let firma = zustand.firmen.firmen.first(where: { $0.daten?.start == start }) {
            zustand.firmaKennung = firma.kennung
        }
    }
}
