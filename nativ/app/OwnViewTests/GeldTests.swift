import XCTest
@testable import OwnView

/// Auftrag N10: die Rechnung hinter den Unterseiten von Geld. Gelesen werden die Beispiel-Dateien derselben erfundenen Welt
/// (`nativ/vertrag/beispiele/geld__*.json`). Der Test braucht nur Foundation und läuft deshalb auch am PC in WSL
/// (`node nativ/werkzeug/swift_sitzung.mjs --geld`); dort zeigt `BEISPIELE_ORDNER` auf die kopierten Dateien.
final class GeldTests: XCTestCase {

    // MARK: Hilfen

    private func lade(_ name: String) throws -> GeldAnsicht {
        let ordner: URL
        if let von = ProcessInfo.processInfo.environment["BEISPIELE_ORDNER"] {
            ordner = URL(fileURLWithPath: von)
        } else {
            // …/nativ/app/OwnViewTests/GeldTests.swift → …/nativ/vertrag/beispiele
            ordner = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("vertrag").appendingPathComponent("beispiele")
        }
        let daten = try Data(contentsOf: ordner.appendingPathComponent(name + ".json"))
        return try JSONDecoder().decode(GeldAnsicht.self, from: daten)
    }

    private func wert(_ cent: Double?, _ text: String?) -> Wert {
        Wert(zustand: .wert, wert: cent, text: text)
    }

    private func buchung(_ kennung: String, _ betrag: Wert, herkunft: String = "Von Hand") -> GeldBuchung {
        let json = """
        {"kennung": "\(kennung)", "titel": "Titel \(kennung)", "art": "Kunden", "richtung": "ein", "herkunft": "\(herkunft)",
         "betrag": {"zustand": "wert", "wert": \(betrag.wert ?? 0), "text": "\(betrag.text ?? "")"}}
        """
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(GeldBuchung.self, from: Data(json.utf8))
    }

    private func tag(_ datum: String, _ buchungen: [GeldBuchung]) -> GeldTag {
        GeldTag(tag: datum, titel: datum, buchungen: buchungen)
    }

    // MARK: Fixkosten

    /// Die Summe der Fixkosten stimmt: Büromiete 950 + Software-Abo 49 monatlich, Haftpflicht 240 im Jahr (= 20 im Monat) = 1.019,00 €.
    func testFixkostenSummeStimmtMitProMonatUeberein() throws {
        let posten = try lade("geld__posten")
        let fixkosten = try XCTUnwrap(posten.fixkosten)
        XCTAssertEqual(GeldRechnung.fixkostenPosten(fixkosten.gruppen), 3)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat(fixkosten.gruppen), 101_900)
        XCTAssertEqual(Double(GeldRechnung.fixkostenProMonat(fixkosten.gruppen)), fixkosten.proMonat.wert)
        XCTAssertEqual(fixkosten.proMonat.text, "1.019,00\u{00A0}€")
    }

    /// Wöchentlich zählt 52 ÷ 12, vierteljährlich ÷ 3, jährlich ÷ 12; ohne Gruppen ist die Summe 0.
    func testFixkostenRechnetJederRhythmusAufDenMonat() throws {
        func gruppe(_ rhythmus: String, _ cent: Double) throws -> GeldFixGruppe {
            let json = """
            {"rhythmus": "\(rhythmus)", "name": "G", "eintraege": [
              {"name": "E", "art": "Sonstiges", "tag": "am 1.", "vielleichtBeendet": false,
               "betrag": {"zustand": "wert", "wert": \(cent), "text": "x"}}]}
            """
            return try JSONDecoder().decode(GeldFixGruppe.self, from: Data(json.utf8))
        }
        XCTAssertEqual(GeldRechnung.fixkostenProMonat([try gruppe("woche", 1000)]), 4333)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat([try gruppe("monat", 1000)]), 1000)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat([try gruppe("quartal", 3000)]), 1000)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat([try gruppe("jahr", 12000)]), 1000)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat([]), 0)
    }

    // MARK: Tage

    /// Die Tage stehen nach Datum, neuester oben; gleiche Tage werden zusammengelegt, Tage ohne Buchung entfallen.
    func testTageSindNachDatumGruppiert() throws {
        let a = buchung("a", wert(100, "+1,00 €"))
        let b = buchung("b", wert(200, "+2,00 €"))
        let c = buchung("c", wert(300, "+3,00 €"))
        let roh = [tag("2026-12-03", [a]), tag("2026-12-09", [b]), tag("2026-12-05", []), tag("2026-12-03", [c])]
        let tage = GeldRechnung.tage(roh)
        XCTAssertEqual(tage.map(\.tag), ["2026-12-09", "2026-12-03"])
        XCTAssertEqual(tage[1].buchungen.map(\.kennung), ["a", "c"])
        XCTAssertEqual(GeldRechnung.anzahl(tage), 3)
        XCTAssertEqual(GeldRechnung.neueste(roh, hoechstens: 2).map(\.kennung), ["b", "a"])
    }

    /// Die echten Beispiele: Dezember hat 6 Buchungen an Tagen in absteigender Reihenfolge; die Woche 3; das Jahr 11.
    func testTageDerBeispieleStimmenMitDerAnzahlUeberein() throws {
        for (name, erwartet) in [("geld__posten", 6), ("geld__woche", 3), ("geld__jahr", 11)] {
            let zeitraum = try XCTUnwrap(try lade(name).transaktionen)
            let tage = GeldRechnung.tage(zeitraum.tage)
            XCTAssertEqual(GeldRechnung.anzahl(tage), erwartet, name)
            XCTAssertEqual(tage.map(\.tag), tage.map(\.tag).sorted(by: >), "\(name): Tage nicht absteigend")
            XCTAssertEqual(Set(tage.map(\.tag)).count, tage.count, "\(name): ein Tag doppelt")
        }
        XCTAssertEqual(try lade("geld__woche").transaktionen?.name, "7.12.–13.12.2026")
        XCTAssertEqual(try lade("geld__jahr").transaktionen?.name, "2026")
    }

    // MARK: Vorzeichen und Farbe

    /// Plus grün, Minus rot: das Zeichen im Text gilt zuerst (der Server schickt Ausgaben als +Betrag und „−…“ im Text), sonst die Zahl.
    func testVorzeichenBestimmtDieFarbe() {
        XCTAssertEqual(GeldRechnung.ton(wert(150_000, "+1.500,00 €")), .plus)
        XCTAssertEqual(GeldRechnung.ton(wert(35_500, "\u{2212}355,00 €")), .minus)
        XCTAssertEqual(GeldRechnung.ton(wert(-950, "-9,50 €")), .minus)
        XCTAssertEqual(GeldRechnung.ton(wert(12_000, "120,00 €")), .plus)
        XCTAssertEqual(GeldRechnung.ton(wert(-4_900, "49,00 €")), .minus)
        XCTAssertEqual(GeldRechnung.ton(wert(0, "0,00 €")), .neutral)
        XCTAssertEqual(GeldRechnung.ton(.unbekannt), .neutral)
        XCTAssertEqual(GeldRechnung.ton(.leer), .neutral)
        XCTAssertEqual(GeldRechnung.vorzeichen(wert(150_000, "+1.500,00 €")), "+")
        XCTAssertEqual(GeldRechnung.vorzeichen(wert(35_500, "\u{2212}355,00 €")), "\u{2212}")
        XCTAssertEqual(GeldRechnung.vorzeichen(.leer), "")
    }

    /// Jede Buchung der Beispiele: Einnahme (richtung „ein“) ist grün, Ausgabe („aus“) rot, der Text trägt das Vorzeichen.
    func testBuchungenDerBeispieleHabenDasRichtigeVorzeichen() throws {
        for name in ["geld__posten", "geld__jahr"] {
            let tage = try XCTUnwrap(try lade(name).transaktionen).tage
            for buchung in tage.flatMap(\.buchungen) {
                let erwartet: GeldTon = buchung.richtung == "ein" ? .plus : .minus
                XCTAssertEqual(GeldRechnung.ton(buchung.betrag), erwartet, "\(name) \(buchung.titel) \(buchung.betrag.text ?? "")")
            }
        }
    }

    // MARK: Quelle

    /// Die Quelle: „Import“ erscheint in der zweiten Zeile, „Von Hand“ bleibt leer. Beispiel aus dem Auftrag: Miete und Wohnen, 950,00 €, Import.
    func testQuelleImportOderLeer() throws {
        let jahr = try lade("geld__jahr")
        let alle = try XCTUnwrap(jahr.transaktionen).tage.flatMap(\.buchungen)
        let miete = try XCTUnwrap(alle.first { $0.art == "Miete und Wohnen" })
        XCTAssertEqual(GeldRechnung.quelle(miete), "Import")
        XCTAssertEqual(GeldRechnung.unterzeile(miete), "Miete und Wohnen · Import")
        XCTAssertEqual(miete.betrag.text, "\u{2212}950,00\u{00A0}€")
        let vonHand = try XCTUnwrap(alle.first { $0.herkunft == "Von Hand" })
        XCTAssertNil(GeldRechnung.quelle(vonHand))
        XCTAssertEqual(GeldRechnung.unterzeile(vonHand), vonHand.art)
    }

    // MARK: Leere Zustände

    /// Eine leere Liste zeigt den leeren Zustand (mit „+“-Eingang), nicht geladen zeigt Platzhalter, mit Buchungen die Werte.
    func testLeereListeZeigtDenLeerenZustand() throws {
        XCTAssertEqual(GeldRechnung.inhalt(tage: [], geladen: true), .leer)
        XCTAssertEqual(GeldRechnung.inhalt(tage: [tag("2026-12-01", [])], geladen: true), .leer)
        XCTAssertEqual(GeldRechnung.inhalt(tage: [], geladen: false), .laedt)
        XCTAssertEqual(GeldRechnung.inhalt(tage: [tag("2026-12-01", [buchung("a", wert(1, "+0,01 €"))])], geladen: true), .werte)

        let leer = try lade("geld__leer")
        XCTAssertTrue(leer.istGeladen)
        XCTAssertEqual(GeldRechnung.inhalt(tage: leer.transaktionen?.tage ?? [], geladen: leer.istGeladen), .leer)
        XCTAssertEqual(GeldRechnung.fixkostenPosten(leer.fixkosten?.gruppen ?? []), 0)
        XCTAssertFalse(GeldRechnung.hatSchulden(leer))
        XCTAssertFalse(GeldRechnung.hatAbteilungen(leer))

        let posten = try lade("geld__posten")
        XCTAssertEqual(GeldRechnung.inhalt(tage: posten.transaktionen?.tage ?? [], geladen: posten.istGeladen), .werte)
    }

    /// Schulden und Abteilungen: die Kachel Abteilungen gibt es nur, wenn die Firma welche hat; Schulden nur über 0.
    func testSchuldenUndAbteilungenNurMitInhalt() throws {
        let posten = try lade("geld__posten")
        XCTAssertTrue(GeldRechnung.hatSchulden(posten))
        XCTAssertTrue(GeldRechnung.hatAbteilungen(posten))
        XCTAssertEqual(posten.abteilungen?.liste.map(\.name), ["Entwicklung", "Marketing"])
        XCTAssertEqual(posten.abteilungen?.liste.map(\.ueber), [false, true])
        XCTAssertEqual(GeldRechnung.personenText(1), "1 Person")
        XCTAssertEqual(GeldRechnung.personenText(3), "3 Personen")
        let voll = try lade("geld__voll")
        XCTAssertFalse(GeldRechnung.hatAbteilungen(voll))
        XCTAssertEqual(voll.schulden?.personen.first?.name, "Mia Hofer")
        XCTAssertEqual(voll.schulden?.personen.first?.ausgaben.count, 1)
    }

    /// Die Zeiträume rechnen für sich: Woche, Monat und Jahr haben dieselben Kapital- und Schuldenzahlen, aber eigene Ergebnisse.
    func testZeitraeumeHabenEigeneErgebnisse() throws {
        let woche = try lade("geld__woche")
        let monat = try lade("geld__posten")
        let jahr = try lade("geld__jahr")
        XCTAssertEqual([woche.zeitraum, monat.zeitraum, jahr.zeitraum], ["woche", "monat", "jahr"])
        XCTAssertEqual(woche.hauptbox.zahl.text, monat.hauptbox.zahl.text)
        XCTAssertEqual(woche.hauptbox.differenz.text, "\u{2212}220,00\u{00A0}€")
        XCTAssertEqual(monat.hauptbox.differenz.text, "+1.145,00\u{00A0}€")
        XCTAssertEqual(jahr.hauptbox.differenz.text, "+1.547,00\u{00A0}€")
    }
}
