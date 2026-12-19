import SwiftUI

/// Katalog: die Seite Geld mit ihren vier Unterseiten (Auftrag N10, D3G), je hell und dunkel, alles mit `gd_` am Anfang. Die Seite zeigt
/// die Box und darunter vier gleiche Kacheln (Monat „posten“: Buchungen mit Import, Fixkosten, Schulden, Abteilungen), dazu Woche
/// und Jahr. Die Unterseiten stehen voll, gefiltert und leer; dazu eine geöffnete Abteilung und eine geöffnete Person bei den Schulden.
/// Alles aus der erfundenen Beispiel-Welt Bäckerei Sonnenkorn (`geld__posten`, `geld__woche`, `geld__jahr`, `geld__leer`); der Zustand
/// `\.geldZustand` öffnet Unterseite, Filter und Detail schon beim Bau. Die geöffnete Abteilung und Person sind jeweils die erste aus
/// den Beispieldaten, nicht ein fest eingetragener Name.
enum KatalogGeld {
    /// Stellt den Zustand der Seite ein (Filter, geöffnete Abteilung oder Person), bevor sie gebaut wird.
    typealias Einstellen = @MainActor (GeldZustand, GeldAnsicht) -> Void

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        alle += paar("gd_seite", seite: "Geld", zustand: "Box, Zeitraum-Pille und vier Kacheln (Monat)", daten: "geld__posten", zeitraum: .monat, unterseite: nil)
        alle.append(eintrag("gd_woche", seite: "Geld", zustand: "Zeitraum Woche: Box und Kacheln rechnen für die Woche", modus: .hell, daten: "geld__woche", zeitraum: .woche, unterseite: nil))
        alle.append(eintrag("gd_jahr", seite: "Geld", zustand: "Zeitraum Jahr: Box und Kacheln rechnen für das Jahr", modus: .hell, daten: "geld__jahr", zeitraum: .jahr, unterseite: nil))
        alle += paar("gd_transaktionen", seite: "Transaktionen", zustand: "Jahr: eine Box pro Tag, jede Buchung ein Unterkasten, Quelle Import", daten: "geld__jahr", zeitraum: .jahr, unterseite: .transaktionen)
        alle += paar("gd_fixkosten", seite: "Fixkosten", zustand: "eine Box pro Rhythmus mit Unterkästen", daten: "geld__posten", zeitraum: .monat, unterseite: .fixkosten)
        alle += paar("gd_schulden", seite: "Schulden", zustand: "eine Box pro Person mit ihren offenen Posten", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden)
        alle += paar("gd_abteilungen", seite: "Abteilungen", zustand: "eine Box pro Abteilung mit Budget-Balken, eine über Budget", daten: "geld__posten", zeitraum: .monat, unterseite: .abteilungen)
        alle += paar("gd_leer", seite: "Geld", zustand: "leer: blasse Box, Kacheln mit „+“-Eingang", daten: "geld__leer", zeitraum: .monat, unterseite: nil)
        alle += paar("gd_transaktionen_leer", seite: "Transaktionen", zustand: "leer: Satz und „+ Buchung“", daten: "geld__leer", zeitraum: .monat, unterseite: .transaktionen)
        alle += paar("gd_fixkosten_leer", seite: "Fixkosten", zustand: "leer: Satz und „+ Fixkosten“", daten: "geld__leer", zeitraum: .monat, unterseite: .fixkosten)
        alle += paar("gd_schulden_leer", seite: "Schulden", zustand: "leer: Satz und „+ Schuld“", daten: "geld__leer", zeitraum: .monat, unterseite: .schulden)
        alle += paar("gd_abteilungen_leer", seite: "Abteilungen", zustand: "leer: Satz und „+ Abteilung“", daten: "geld__leer", zeitraum: .monat, unterseite: .abteilungen)
        // D3G: jede Unterseite gefiltert, dazu Abteilung und Person geöffnet.
        alle += paar("gd_transaktionen_ausgaben", seite: "Transaktionen", zustand: "Filter Ausgaben: nur Ausgaben, Kopf zeigt die Ausgaben", daten: "geld__posten", zeitraum: .monat, unterseite: .transaktionen) { geld, _ in
            geld.richtung = .ausgaben
        }
        alle += paar("gd_fixkosten_jaehrlich", seite: "Fixkosten", zustand: "Filter Jährlich: nur die jährlichen Fixkosten", daten: "geld__posten", zeitraum: .monat, unterseite: .fixkosten) { geld, _ in
            geld.rhythmus = .jahr
        }
        alle += paar("gd_schulden_erledigt", seite: "Schulden", zustand: "Filter Erledigt: noch nichts erledigt, ruhiger Satz", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden) { geld, _ in
            geld.schuldStand = .erledigt
        }
        alle += paar("gd_abteilungen_woche", seite: "Abteilungen", zustand: "Filter Woche: Antwort der Woche ohne Abteilungen", daten: "geld__woche", zeitraum: .woche, unterseite: .abteilungen)
        alle += paar("gd_abteilung_offen", seite: "Abteilung", zustand: "geöffnete Abteilung: Box mit Budget, Buchungen und Schulden", daten: "geld__posten", zeitraum: .monat, unterseite: .abteilungen) { geld, ansicht in
            geld.abteilung = ansicht.abteilungen?.liste.first?.name
        }
        alle += paar("gd_person_offen", seite: "Person", zustand: "geöffnete Person bei den Schulden: ihre offenen Posten", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden) { geld, ansicht in
            geld.person = ansicht.schulden?.personen.first?.name
        }
        return alle
    }

    /// Ein Eintrag hell und derselbe dunkel (`<name>` und `<name>_dunkel`).
    @MainActor
    private static func paar(
        _ name: String,
        seite: String,
        zustand: String,
        daten: String,
        zeitraum: Zeitraum,
        unterseite: GeldUnterseite?,
        einstellen: @escaping Einstellen = { _, _ in }
    ) -> [KatalogEintrag] {
        [
            eintrag(name, seite: seite, zustand: zustand, modus: .hell, daten: daten, zeitraum: zeitraum, unterseite: unterseite, einstellen: einstellen),
            eintrag("\(name)_dunkel", seite: seite, zustand: "\(zustand), dunkel", modus: .dunkel, daten: daten, zeitraum: zeitraum, unterseite: unterseite, einstellen: einstellen),
        ]
    }

    @MainActor
    private static func eintrag(
        _ name: String,
        seite: String,
        zustand: String,
        modus: KatalogEintrag.Modus,
        daten: String,
        zeitraum: Zeitraum,
        unterseite: GeldUnterseite?,
        einstellen: @escaping Einstellen = { _, _ in }
    ) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: seite, zustand: zustand, modus: modus) {
            let appZustand = AppZustand()
            appZustand.tab = .geld
            appZustand.geld = BeispielDaten.geld(daten)
            appZustand.zeitraum = zeitraum
            let geldZustand = GeldZustand(unterseite: unterseite)
            einstellen(geldZustand, appZustand.geld)
            return AnyView(Wurzel(zustand: appZustand).environment(\.geldZustand, geldZustand))
        }
    }
}
