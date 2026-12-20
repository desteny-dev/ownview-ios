import SwiftUI

/// Katalog-Einträge der Anmelde-Seite (Auftrag N6), je hell und dunkel: leer (Willkommen mit Apple und „Loslegen“),
/// E-Mail, Code, Fehler („Der Code stimmt nicht.“). Ohne Server: die Sitzung ist erfunden, nichts geht ins Netz.
enum KatalogAnmelden {
    /// Bereich Anmelden im Katalog (Auftrag L1): Namen `anmelden…`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Anmelden", anfaenge: ["anmelden"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        let varianten: [(name: String, zustand: String, schritt: SitzungsZustand.Schritt, fehler: AnmeldeFehler?)] = [
            ("anmelden", "leer: OwnView-Logo, Willkommen, Mit Apple fortfahren, Loslegen", .start, nil),
            ("anmelden_email", "Deine E-Mail", .email, nil),
            ("anmelden_code", "Code eingeben", .code, nil),
            ("anmelden_fehler", "Code eingeben mit Meldung „Der Code stimmt nicht.“", .code, .codeFalsch),
        ]
        for variante in varianten {
            for modus in [KatalogEintrag.Modus.hell, .dunkel] {
                let name = modus == .dunkel ? "\(variante.name)_dunkel" : variante.name
                alle.append(KatalogEintrag(name: name, seite: "Anmelden", zustand: variante.zustand, modus: modus) {
                    let sitzung = SitzungsZustand.ohneServer(angemeldet: false)
                    sitzung.appleFenster = { _ in throw AppleAbgebrochen() }
                    let email = variante.schritt == .start ? "" : "lena@beispiel.at"
                    sitzung.zeige(schritt: variante.schritt, email: email, fehler: variante.fehler,
                                  arten: AnmeldeArten(arten: ["email", "apple-app"], offen: false))
                    return AnyView(AnmeldeSeite(sitzung: sitzung, autoFokus: false))
                })
            }
        }
        return alle
    }
}
