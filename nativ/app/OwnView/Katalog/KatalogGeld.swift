import SwiftUI

/// Katalog: die Seite Geld mit ihren vier Unterseiten (Auftrag N10), je hell und dunkel, alles mit `gd_` am Anfang. Die Seite zeigt
/// Kacheln unter der Box (Monat „posten“: Buchungen, Fixkosten, Schulden, drei Abteilungen), dazu Woche und Jahr. Die
/// Unterseiten stehen voll und leer. Alles aus der erfundenen Beispiel-Welt Bäckerei Sonnenkorn (`geld__posten`, `geld__woche`, `geld__jahr`,
/// `geld__leer`); der Zustand `\.geldZustand` öffnet die Unterseite schon beim Bau.
enum KatalogGeld {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        alle += paar("gd_seite", seite: "Geld", zustand: "Box, Zeitraum-Pille und vier Kacheln (Monat)", daten: "geld__posten", zeitraum: .monat, unterseite: nil)
        alle.append(eintrag("gd_woche", seite: "Geld", zustand: "Zeitraum Woche: Box und Kacheln rechnen für die Woche", modus: .hell, daten: "geld__woche", zeitraum: .woche, unterseite: nil))
        alle.append(eintrag("gd_jahr", seite: "Geld", zustand: "Zeitraum Jahr: Box und Kacheln rechnen für das Jahr", modus: .hell, daten: "geld__jahr", zeitraum: .jahr, unterseite: nil))
        alle += paar("gd_transaktionen", seite: "Transaktionen", zustand: "Jahr nach Tagen, + grün, − rot, Quelle Import (eingelesen im November)", daten: "geld__jahr", zeitraum: .jahr, unterseite: .transaktionen)
        alle += paar("gd_fixkosten", seite: "Fixkosten", zustand: "Monatlich und Jährlich mit Summe pro Monat", daten: "geld__posten", zeitraum: .monat, unterseite: .fixkosten)
        alle += paar("gd_schulden", seite: "Schulden", zustand: "wer wem wie viel, mit den Ausgaben dahinter", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden)
        alle += paar("gd_abteilungen", seite: "Abteilungen", zustand: "drei Abteilungen, eine über Budget", daten: "geld__posten", zeitraum: .monat, unterseite: .abteilungen)
        alle += paar("gd_leer", seite: "Geld", zustand: "leer: blasse Box, Kacheln mit „+“-Eingang", daten: "geld__leer", zeitraum: .monat, unterseite: nil)
        alle += paar("gd_transaktionen_leer", seite: "Transaktionen", zustand: "leer: Satz und „+ Buchung“", daten: "geld__leer", zeitraum: .monat, unterseite: .transaktionen)
        alle += paar("gd_fixkosten_leer", seite: "Fixkosten", zustand: "leer: Satz und „+ Fixkosten“", daten: "geld__leer", zeitraum: .monat, unterseite: .fixkosten)
        alle += paar("gd_schulden_leer", seite: "Schulden", zustand: "leer: Satz und „+ Schuld“", daten: "geld__leer", zeitraum: .monat, unterseite: .schulden)
        alle += paar("gd_abteilungen_leer", seite: "Abteilungen", zustand: "leer: Satz und „+ Abteilung“", daten: "geld__leer", zeitraum: .monat, unterseite: .abteilungen)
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
        unterseite: GeldUnterseite?
    ) -> [KatalogEintrag] {
        [
            eintrag(name, seite: seite, zustand: zustand, modus: .hell, daten: daten, zeitraum: zeitraum, unterseite: unterseite),
            eintrag("\(name)_dunkel", seite: seite, zustand: "\(zustand), dunkel", modus: .dunkel, daten: daten, zeitraum: zeitraum, unterseite: unterseite),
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
        unterseite: GeldUnterseite?
    ) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: seite, zustand: zustand, modus: modus) {
            let appZustand = AppZustand()
            appZustand.tab = .geld
            appZustand.geld = BeispielDaten.geld(daten)
            appZustand.zeitraum = zeitraum
            let geldZustand = GeldZustand(unterseite: unterseite)
            return AnyView(Wurzel(zustand: appZustand).environment(\.geldZustand, geldZustand))
        }
    }
}
