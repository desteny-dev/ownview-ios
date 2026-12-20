import SwiftUI

/// Katalog: Start Version 2 in den Zuständen Werte, ohne Geld-Recht, leer und lädt, hell und dunkel (Auftrag D1 Punkt 6).
/// Dazu die App handelt auf Start (Auftrag N14, `ak_`): Zeit läuft, Knopf arbeitet, Fehlersatz unter dem Kopf. Die Uhr steht für die
/// Bilder still (`KatalogAktion.jetzt`). Nur erfundene Daten.
enum KatalogStart {
    /// Bereich Start im Katalog (Auftrag L1): Namen `start…` und die Aktionen auf Start.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Start", anfaenge: ["start", "ak_zeit_", "ak_knopf_", "ak_fehlersatz"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = [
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
        alle += paar("ak_zeit_laeuft", seite: "Start", zustand: "Zeit läuft: heute 1:30 vor dem Start plus 1:23 seit dem Start = 2:53, „seit …“, Knopf „Stopp“") { zustand in
            zustand.festeZeit = KatalogAktion.jetzt
            zustand.start.uhr = UhrAnsicht(zustand: .laeuft, seit: KatalogAktion.seit)
            if let firma = zustand.firma?.kennung, let beginn = zustand.start.uhr?.beginn {
                zustand.zeitBasis = ZeitBasis(firma: firma, gemerkt: beginn, sekunden: 5_400)
            }
        }
        alle += paar("ak_knopf_arbeitet", seite: "Start", zustand: "Knopf arbeitet: nach „Start“ dreht sich ruhig ein Rad, bis die Antwort da ist") { zustand in
            zustand.start.uhr = UhrAnsicht(zustand: .aus)
            zustand.arbeitet.insert(Vorgang.zeit)
        }
        alle += paar("ak_fehlersatz", seite: "Start", zustand: "Fehlersatz unter dem Kopf: „Das darfst du in dieser Firma nicht.“ mit ✕") { zustand in
            zustand.start.uhr = UhrAnsicht(zustand: .aus)
            zustand.meldung = "Das darfst du in dieser Firma nicht."
        }
        return alle
    }

    /// Ein Eintrag hell und derselbe dunkel (`<name>` und `<name>_dunkel`).
    @MainActor
    private static func paar(_ name: String, seite: String, zustand: String, einstellen: @escaping @MainActor (AppZustand) -> Void) -> [KatalogEintrag] {
        [
            SeitenKatalog.eintrag(name, seite: seite, zustand: zustand, modus: .hell, einstellen: einstellen),
            SeitenKatalog.eintrag("\(name)_dunkel", seite: seite, zustand: "\(zustand), dunkel", modus: .dunkel, einstellen: einstellen),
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
