import SwiftUI

/// Katalog: die Seite Geld mit ihren vier Unterseiten (Auftrag N10, D3G, Nachtrag D3R), je hell und dunkel, alles mit `gd_` am
/// Anfang. Die Seite zeigt die Box und darunter vier Kacheln im Raster 2 × 2 (oben Transaktionen und Dokumente als Knopf, unten
/// Fixkosten und Schulden mit Zahl), dazu Woche und Jahr. Die Unterseiten stehen voll, gefiltert und leer; dazu Transaktionen mit
/// Abteilungs-Filter (Kopf zeigt das Budget), mit Unternehmens-Filter (Holding) und eine geöffnete Person bei den Schulden.
/// Alles aus der erfundenen Beispiel-Welt Sonnenkorn (`geld__posten`, `geld__woche`, `geld__jahr`, `geld__leer`); der Zustand
/// `\.geldZustand` öffnet Unterseite, Filter und Detail schon beim Bau. Abteilung und Person sind jeweils die erste aus den
/// Beispieldaten, nicht ein fest eingetragener Name.
enum KatalogGeld {
    /// Stellt den Zustand der Seite ein (Filter, geöffnete Person), bevor sie gebaut wird; darf die erfundenen Daten ergänzen.
    typealias Einstellen = @MainActor (GeldZustand, inout GeldAnsicht) -> Void

    /// Bereich Geld im Katalog (Auftrag L1): Namen `geld…` (Tab hell und dunkel) und `gd_`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Geld", anfaenge: ["geld", "gd_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = [
            SeitenKatalog.eintrag("geld", seite: "Geld", zustand: "Werte, Zeitraum Monat", modus: .hell) { zustand in
                zustand.tab = .geld
            },
            SeitenKatalog.eintrag("geld_dunkel", seite: "Geld", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .geld
            },
        ]
        alle += paar("gd_seite", seite: "Geld", zustand: "Box, Zeitraum-Pille, Kacheln 2 × 2 in Gold (Monat)", daten: "geld__posten", zeitraum: .monat, unterseite: nil)
        alle.append(eintrag("gd_woche", seite: "Geld", zustand: "Zeitraum Woche: Box und Kacheln rechnen für die Woche", modus: .hell, daten: "geld__woche", zeitraum: .woche, unterseite: nil))
        alle.append(eintrag("gd_jahr", seite: "Geld", zustand: "Zeitraum Jahr: Box und Kacheln rechnen für das Jahr", modus: .hell, daten: "geld__jahr", zeitraum: .jahr, unterseite: nil))
        alle += paar("gd_transaktionen", seite: "Transaktionen", zustand: "Jahr: eine Box pro Tag, jede Buchung ein Unterkasten, Quelle Import", daten: "geld__jahr", zeitraum: .jahr, unterseite: .transaktionen)
        alle += paar("gd_fixkosten", seite: "Fixkosten", zustand: "eine Box pro Rhythmus mit Unterkästen", daten: "geld__posten", zeitraum: .monat, unterseite: .fixkosten)
        alle += paar("gd_schulden", seite: "Schulden", zustand: "eine Box pro Person mit ihren offenen Posten", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden)
        alle += paar("gd_leer", seite: "Geld", zustand: "leer: leere Hauptbox, Zusatz-Box „Buchungen einlesen“, Kacheln", daten: "geld__leer", zeitraum: .monat, unterseite: nil)
        alle += hell("gd_transaktionen_leer", seite: "Transaktionen", zustand: "leer: Satz und „+ Buchung“", daten: "geld__leer", zeitraum: .monat, unterseite: .transaktionen)
        alle += hell("gd_fixkosten_leer", seite: "Fixkosten", zustand: "leer: Satz und „+ Fixkosten“", daten: "geld__leer", zeitraum: .monat, unterseite: .fixkosten)
        alle += hell("gd_schulden_leer", seite: "Schulden", zustand: "leer: Satz und „+ Schuld“", daten: "geld__leer", zeitraum: .monat, unterseite: .schulden)
        // D3G: jede Unterseite gefiltert, dazu die Person geöffnet.
        alle += hell("gd_transaktionen_ausgaben", seite: "Transaktionen", zustand: "Filter Ausgaben: nur Ausgaben, Kopf zeigt die Ausgaben", daten: "geld__posten", zeitraum: .monat, unterseite: .transaktionen) { geld, _ in
            geld.richtung = .ausgaben
        }
        alle += hell("gd_fixkosten_jaehrlich", seite: "Fixkosten", zustand: "Filter Jährlich: nur die jährlichen Fixkosten", daten: "geld__posten", zeitraum: .monat, unterseite: .fixkosten) { geld, _ in
            geld.rhythmus = .jahr
        }
        alle += hell("gd_schulden_erledigt", seite: "Schulden", zustand: "Filter Erledigt: noch nichts erledigt, ruhiger Satz", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden) { geld, _ in
            geld.schuldStand = .erledigt
        }
        // Nachtrag D3R: die Abteilung ist ein Filter der Transaktionen; gewählt zeigt der Kopf ihr Budget. Die Beispiel-Buchungen
        // tragen noch keine Abteilung (Server-Wunsch D3 Punkt 5), darum bekommen die Ausgaben hier eine erfundene.
        alle += paar("gd_transaktionen_abteilung", seite: "Transaktionen", zustand: "Transaktionen mit Abteilungs-Filter: Kopf mit Budget, nur ihre Buchungen", daten: "geld__posten", zeitraum: .monat, unterseite: .transaktionen) { geld, ansicht in
            guard let name = ansicht.abteilungen?.liste.first?.name else { return }
            geld.abteilung = name
            KatalogGeld.ausgabenZuordnen(name, in: &ansicht)
        }
        alle += hell("gd_transaktionen_unternehmen", seite: "Transaktionen", zustand: "Holding mit Unternehmens-Filter: Tochter Bäckerei gewählt, ihre Buchungen", daten: "geld__posten", zeitraum: .monat, unterseite: .transaktionen) { geld, _ in
            geld.unternehmen = "baeckerei"
        }
        // Auftrag D4B: die Büroklammer an Buchungen mit Dokument. Damit sie im Bild oben steht, zeigt dieser Eintrag nur die
        // Tage mit einer solchen Buchung (Mehl, Rechnung aus der Beispiel-Welt); die Seite Dokumente hat eigene Einträge (dk_).
        alle += hell("gd_transaktionen_bueroklammer", seite: "Transaktionen", zustand: "Buchung mit Dokument: Büroklammer rechts neben dem Betrag", daten: "geld__posten", zeitraum: .monat, unterseite: .transaktionen) { _, ansicht in
            KatalogGeld.nurMitDokument(in: &ansicht)
        }
        alle += hell("gd_person_offen", seite: "Person", zustand: "geöffnete Person bei den Schulden: ihre offenen Posten", daten: "geld__posten", zeitraum: .monat, unterseite: .schulden) { geld, ansicht in
            geld.person = ansicht.schulden?.personen.first?.name
        }
        return alle
    }

    /// Gibt jeder Ausgabe die Abteilung `name` (nur erfundene Katalog-Daten).
    static func ausgabenZuordnen(_ name: String, in ansicht: inout GeldAnsicht) {
        guard var zeitraum = ansicht.transaktionen else { return }
        for t in zeitraum.tage.indices {
            for b in zeitraum.tage[t].buchungen.indices where zeitraum.tage[t].buchungen[b].richtung == "aus" {
                zeitraum.tage[t].buchungen[b].abteilung = name
            }
        }
        ansicht.transaktionen = zeitraum
    }

    /// Lässt nur die Tage mit einer Buchung, an der ein Dokument hängt (nur für das Katalog-Bild der Büroklammer).
    static func nurMitDokument(in ansicht: inout GeldAnsicht) {
        guard var zeitraum = ansicht.transaktionen else { return }
        zeitraum.tage = zeitraum.tage.filter { tag in tag.buchungen.contains { ($0.dokumente ?? 0) > 0 } }
        ansicht.transaktionen = zeitraum
    }

    /// Nur hell (Nachtrag D3R): kleinere Filter- und Leer-Zustände, damit der Katalog unter `SeitenKatalog.hoechstens` bleibt;
    /// das Dunkle derselben Seite zeigt schon ihr Haupt-Eintrag.
    @MainActor
    private static func hell(
        _ name: String,
        seite: String,
        zustand: String,
        daten: String,
        zeitraum: Zeitraum,
        unterseite: GeldUnterseite?,
        einstellen: @escaping Einstellen = { _, _ in }
    ) -> [KatalogEintrag] {
        [eintrag(name, seite: seite, zustand: zustand, modus: .hell, daten: daten, zeitraum: zeitraum, unterseite: unterseite, einstellen: einstellen)]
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
            var ansicht = BeispielDaten.geld(daten)
            appZustand.zeitraum = zeitraum
            let geldZustand = GeldZustand(unterseite: unterseite)
            einstellen(geldZustand, &ansicht)
            appZustand.geld = ansicht
            return AnyView(Wurzel(zustand: appZustand).environment(\.geldZustand, geldZustand))
        }
    }
}
