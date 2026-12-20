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

    private func buchung(
        _ kennung: String, _ betrag: Wert, herkunft: String = "Von Hand", richtung: String = "ein", abteilung: String? = nil
    ) -> GeldBuchung {
        let feld = abteilung.map { ", \"abteilung\": \"\($0)\"" } ?? ""
        let json = """
        {"kennung": "\(kennung)", "titel": "Titel \(kennung)", "art": "Kunden", "richtung": "\(richtung)", "herkunft": "\(herkunft)"\(feld),
         "betrag": {"zustand": "wert", "wert": \(betrag.wert ?? 0), "text": "\(betrag.text ?? "")"}}
        """
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(GeldBuchung.self, from: Data(json.utf8))
    }

    private func tag(_ datum: String, _ buchungen: [GeldBuchung]) -> GeldTag {
        GeldTag(tag: datum, titel: datum, buchungen: buchungen)
    }

    // MARK: Fixkosten

    /// Die Summe der Fixkosten stimmt: Miete Backstube 1.200 + Kassen-Software 29 monatlich, Versicherung 480 im Jahr (= 40 im Monat)
    /// = 1.269,00 €.
    func testFixkostenSummeStimmtMitProMonatUeberein() throws {
        let posten = try lade("geld__posten")
        let fixkosten = try XCTUnwrap(posten.fixkosten)
        XCTAssertEqual(GeldRechnung.fixkostenPosten(fixkosten.gruppen), 3)
        XCTAssertEqual(GeldRechnung.fixkostenProMonat(fixkosten.gruppen), 126_900)
        XCTAssertEqual(Double(GeldRechnung.fixkostenProMonat(fixkosten.gruppen)), fixkosten.proMonat.wert)
        XCTAssertEqual(fixkosten.proMonat.text, "1.269,00\u{00A0}€")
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

    /// Die echten Beispiele: Dezember hat 11 Buchungen an Tagen in absteigender Reihenfolge; die Woche 5; das Jahr 14 (dazu der
    /// eingelesene November und die Versicherung im März).
    func testTageDerBeispieleStimmenMitDerAnzahlUeberein() throws {
        for (name, erwartet) in [("geld__posten", 11), ("geld__woche", 5), ("geld__jahr", 14)] {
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

    /// Auftrag D4B: die Zahl der Dokumente je Buchung kommt mit; „Mehl“ (a:e-8) hat eines, die Büroklammer steht nur dort.
    func testBuchungTraegtDieZahlDerDokumente() throws {
        for name in ["geld__posten", "geld__jahr"] {
            let buchungen = try XCTUnwrap(try lade(name).transaktionen).tage.flatMap(\.buchungen)
            XCTAssertEqual(buchungen.first { $0.kennung == "a:e-8" }?.dokumente, 1, name)
            XCTAssertEqual(buchungen.filter { ($0.dokumente ?? 0) > 0 }.map(\.kennung), ["a:e-8"], name)
        }
        XCTAssertNil(buchung("x", .unbekannt).dokumente, "ohne Feld: keine Büroklammer")
    }

    // MARK: Quelle

    /// Die Quelle: „Import“ erscheint in der zweiten Zeile, „Von Hand“ bleibt leer. Beispiel: der eingelesene Ladenverkauf im November
    /// (Kunden, 1.580,00 €, Import).
    func testQuelleImportOderLeer() throws {
        let jahr = try lade("geld__jahr")
        let alle = try XCTUnwrap(jahr.transaktionen).tage.flatMap(\.buchungen)
        let laden = try XCTUnwrap(alle.first { $0.herkunft == "Import" })
        XCTAssertEqual(laden.titel, "Verkauf Laden")
        XCTAssertEqual(GeldRechnung.quelle(laden), "Import")
        XCTAssertEqual(GeldRechnung.unterzeile(laden), "Kunden · Import")
        XCTAssertEqual(laden.betrag.text, "+1.580,00\u{00A0}€")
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

    /// Schulden und Abteilungen: den Filter Abteilung gibt es nur, wenn die Firma welche hat; Schulden nur über 0.
    func testSchuldenUndAbteilungenNurMitInhalt() throws {
        let posten = try lade("geld__posten")
        XCTAssertTrue(GeldRechnung.hatSchulden(posten))
        XCTAssertTrue(GeldRechnung.hatAbteilungen(posten))
        XCTAssertEqual(posten.abteilungen?.liste.map(\.name), ["Backstube", "Verkauf", "Lieferung"])
        XCTAssertEqual(posten.abteilungen?.liste.map(\.ueber), [false, false, true])
        XCTAssertEqual(GeldRechnung.personenText(1), "1 Person")
        XCTAssertEqual(GeldRechnung.personenText(3), "3 Personen")
        XCTAssertEqual(posten.schulden?.personen.map(\.name), ["Mia Hofer", "Leon Gruber"])
        XCTAssertEqual(posten.schulden?.personen.first?.ausgaben.count, 1)
        // Lena Fotografie (allein, ohne Abteilungen, ohne Schulden): kein Filter Abteilung, Schulden „Keine“.
        let allein = try lade("geld__allein")
        XCTAssertFalse(GeldRechnung.hatAbteilungen(allein))
        XCTAssertFalse(GeldRechnung.hatSchulden(allein))
    }

    /// Die Zeiträume rechnen für sich: Woche, Monat und Jahr haben dieselben Kapital- und Schuldenzahlen, aber eigene Ergebnisse.
    func testZeitraeumeHabenEigeneErgebnisse() throws {
        let woche = try lade("geld__woche")
        let monat = try lade("geld__posten")
        let jahr = try lade("geld__jahr")
        XCTAssertEqual([woche.zeitraum, monat.zeitraum, jahr.zeitraum], ["woche", "monat", "jahr"])
        XCTAssertEqual(woche.hauptbox.zahl.text, monat.hauptbox.zahl.text)
        XCTAssertEqual(woche.hauptbox.differenz.text, "+1.745,00\u{00A0}€")
        XCTAssertEqual(monat.hauptbox.differenz.text, "+1.841,00\u{00A0}€")
        XCTAssertEqual(jahr.hauptbox.differenz.text, "+4.651,00\u{00A0}€")
    }

    // MARK: Auftrag D3G: Filter und Gruppen

    private func gruppe(_ rhythmus: String, posten: Int) throws -> GeldFixGruppe {
        let eintraege = (0..<posten).map { nummer in
            """
            {"name": "E\(nummer)", "art": "Sonstiges", "tag": "am 1.", "vielleichtBeendet": false,
             "betrag": {"zustand": "wert", "wert": 100, "text": "1,00 €"}}
            """
        }
        let json = "{\"rhythmus\": \"\(rhythmus)\", \"name\": \"\(rhythmus)\", \"eintraege\": [\(eintraege.joined(separator: ","))]}"
        return try JSONDecoder().decode(GeldFixGruppe.self, from: Data(json.utf8))
    }

    private func abteilung(ausgaben: Double, budget: Double?) throws -> GeldAbteilung {
        let budgetJson = budget.map { "{\"zustand\": \"wert\", \"wert\": \($0), \"text\": \"B\"}" } ?? "{\"zustand\": \"leer\"}"
        let json = """
        {"name": "A", "ausgaben": {"zustand": "wert", "wert": \(ausgaben), "text": "x"}, "budget": \(budgetJson),
         "uebrig": {"zustand": "wert", "wert": 0, "text": "y"}, "ueber": false}
        """
        return try JSONDecoder().decode(GeldAbteilung.self, from: Data(json.utf8))
    }

    private func person(_ name: String, cent: Double, ausgaben: [(String, String?)]) throws -> GeldSchuldPerson {
        let liste = ausgaben.map { titel, abteilung in
            let feld = abteilung.map { ", \"abteilung\": \"\($0)\"" } ?? ""
            return "{\"titel\": \"\(titel)\", \"datum\": \"1. Dez.\", \"betrag\": {\"zustand\": \"wert\", \"wert\": 1, \"text\": \"z\"}\(feld)}"
        }
        let json = """
        {"name": "\(name)", "betrag": {"zustand": "wert", "wert": \(cent), "text": "z"}, "ausgaben": [\(liste.joined(separator: ","))]}
        """
        return try JSONDecoder().decode(GeldSchuldPerson.self, from: Data(json.utf8))
    }

    /// Filter Einnahmen/Ausgaben: nur Buchungen der Richtung bleiben, Tage ohne passende Buchung entfallen, die Reihenfolge bleibt.
    func testRichtungFiltertBuchungenUndLeereTageEntfallen() {
        let a = buchung("a", wert(100, "+1,00 €"), richtung: "ein")
        let b = buchung("b", wert(200, "\u{2212}2,00 €"), richtung: "aus")
        let c = buchung("c", wert(300, "+3,00 €"), richtung: "ein")
        let roh = [tag("2026-12-03", [a, b]), tag("2026-12-09", [c]), tag("2026-12-01", [b])]
        XCTAssertEqual(GeldRechnung.tage(roh, richtung: .alle), GeldRechnung.tage(roh))
        let ein = GeldRechnung.tage(roh, richtung: .einnahmen)
        XCTAssertEqual(ein.map(\.tag), ["2026-12-09", "2026-12-03"])
        XCTAssertEqual(ein.flatMap(\.buchungen).map(\.kennung), ["c", "a"])
        let aus = GeldRechnung.tage(roh, richtung: .ausgaben)
        XCTAssertEqual(aus.map(\.tag), ["2026-12-03", "2026-12-01"])
        XCTAssertEqual(aus.flatMap(\.buchungen).map(\.kennung), ["b", "b"])
        XCTAssertEqual(GeldRechnung.tage([tag("2026-12-03", [a])], richtung: .ausgaben), [])
    }

    /// In den Beispielen teilen Einnahmen und Ausgaben alle Buchungen ohne Rest; jede gefilterte Buchung hat die Richtung des Filters.
    func testRichtungTeiltDieBeispieleOhneRest() throws {
        for name in ["geld__posten", "geld__woche", "geld__jahr", "geld__leer"] {
            let roh = try lade(name).transaktionen?.tage ?? []
            let ein = GeldRechnung.tage(roh, richtung: .einnahmen)
            let aus = GeldRechnung.tage(roh, richtung: .ausgaben)
            XCTAssertEqual(GeldRechnung.anzahl(ein) + GeldRechnung.anzahl(aus), GeldRechnung.anzahl(GeldRechnung.tage(roh)), name)
            XCTAssertTrue(ein.flatMap(\.buchungen).allSatisfy { $0.richtung == "ein" }, name)
            XCTAssertTrue(aus.flatMap(\.buchungen).allSatisfy { $0.richtung == "aus" }, name)
            XCTAssertTrue((ein + aus).allSatisfy { !$0.buchungen.isEmpty }, name)
        }
    }

    /// Fixkosten je Rhythmus: Woche, Monat, Quartal, Jahr in fester Reihenfolge, leere Gruppen entfallen, ein Filter lässt nur seinen Rhythmus.
    func testFixkostenGruppenNachRhythmus() throws {
        let gruppen = [
            try gruppe("jahr", posten: 1), try gruppe("monat", posten: 2), try gruppe("woche", posten: 0), try gruppe("quartal", posten: 1),
        ]
        XCTAssertEqual(GeldRechnung.fixGruppen(gruppen, rhythmus: .alle).map(\.rhythmus), ["monat", "quartal", "jahr"])
        XCTAssertEqual(GeldRechnung.fixGruppen(gruppen, rhythmus: .monat).map(\.rhythmus), ["monat"])
        XCTAssertEqual(GeldRechnung.fixGruppen(gruppen, rhythmus: .jahr).flatMap(\.eintraege).count, 1)
        XCTAssertEqual(GeldRechnung.fixGruppen(gruppen, rhythmus: .woche), [])
        XCTAssertEqual(GeldRhythmus.allCases.map(\.rawValue), ["alle", "woche", "monat", "quartal", "jahr"])

        let posten = try XCTUnwrap(try lade("geld__posten").fixkosten)
        let alle = GeldRechnung.fixGruppen(posten.gruppen, rhythmus: .alle)
        XCTAssertEqual(GeldRechnung.fixkostenPosten(alle), GeldRechnung.fixkostenPosten(posten.gruppen))
        let einzeln = GeldRhythmus.allCases.dropFirst().map {
            GeldRechnung.fixkostenPosten(GeldRechnung.fixGruppen(posten.gruppen, rhythmus: $0))
        }
        XCTAssertEqual(einzeln.reduce(0, +), GeldRechnung.fixkostenPosten(posten.gruppen))
    }

    /// Schulden: „Offen“ zeigt jede Person, die noch etwas bekommt; „Erledigt“ ist leer (die Antwort schickt nur offene Posten).
    func testSchuldenNachStand() throws {
        let posten = try lade("geld__posten")
        let personen = try XCTUnwrap(posten.schulden).personen
        XCTAssertFalse(personen.isEmpty)
        XCTAssertEqual(GeldRechnung.schuldenPersonen(personen, stand: .offen), personen)
        XCTAssertEqual(GeldRechnung.schuldenPersonen(personen, stand: .erledigt), [])
        let null = try person("Null", cent: 0, ausgaben: [])
        let eins = try person("Eins", cent: 100, ausgaben: [("T", nil)])
        XCTAssertEqual(GeldRechnung.schuldenPersonen([null, eins], stand: .offen).map(\.name), ["Eins"])
        XCTAssertNil(GeldRechnung.person("Eins", in: try lade("geld__leer")))
        let erste = try XCTUnwrap(personen.first)
        XCTAssertEqual(GeldRechnung.person(erste.name, in: posten), erste)
    }

    /// Budget-Balken: Anteil der Ausgaben am Budget, über dem Budget voll, ohne Budget kein Balken.
    func testBudgetAnteil() throws {
        XCTAssertEqual(try XCTUnwrap(GeldRechnung.budgetAnteil(try abteilung(ausgaben: 13_500, budget: 50_000))), 0.27, accuracy: 0.0001)
        XCTAssertEqual(GeldRechnung.budgetAnteil(try abteilung(ausgaben: 6_000, budget: 5_000)), 1)
        XCTAssertEqual(GeldRechnung.budgetAnteil(try abteilung(ausgaben: -2_500, budget: 10_000)), 0.25)
        XCTAssertNil(GeldRechnung.budgetAnteil(try abteilung(ausgaben: 100, budget: nil)))
        XCTAssertNil(GeldRechnung.budgetAnteil(try abteilung(ausgaben: 100, budget: 0)))
        for eine in try lade("geld__posten").abteilungen?.liste ?? [] where eine.ueber {
            XCTAssertEqual(GeldRechnung.budgetAnteil(eine), 1, eine.name)
        }
    }

    /// Eine Abteilung zeigt nur Buchungen und Schulden, die sie nennen. Die Beispiele nennen noch keine Abteilung (nicht im Vertrag).
    func testAbteilungZeigtNurIhreBuchungenUndSchulden() throws {
        let a = buchung("a", wert(100, "+1,00 €"), abteilung: "Nord")
        let b = buchung("b", wert(200, "+2,00 €"), abteilung: "Süd")
        let c = buchung("c", wert(300, "+3,00 €"))
        let roh = [tag("2026-12-03", [a, c]), tag("2026-12-04", [b])]
        XCTAssertEqual(GeldRechnung.buchungen(roh, abteilung: "Nord").flatMap(\.buchungen).map(\.kennung), ["a"])
        XCTAssertEqual(GeldRechnung.buchungen(roh, abteilung: "Süd").map(\.tag), ["2026-12-04"])
        XCTAssertEqual(GeldRechnung.buchungen(roh, abteilung: "West"), [])

        let eine = try person("P", cent: 300, ausgaben: [("X", "Nord"), ("Y", nil), ("Z", "Nord")])
        let andere = try person("Q", cent: 100, ausgaben: [("W", "Süd")])
        let nord = GeldRechnung.schulden([eine, andere], abteilung: "Nord")
        XCTAssertEqual(nord.map(\.name), ["P"])
        XCTAssertEqual(nord.first?.ausgaben.map(\.titel), ["X", "Z"])

        let posten = try lade("geld__posten")
        let erste = try XCTUnwrap(posten.abteilungen?.liste.first)
        XCTAssertEqual(GeldRechnung.abteilung(erste.name, in: posten), erste)
        XCTAssertNil(GeldRechnung.abteilung(erste.name + "?", in: posten))
        XCTAssertEqual(GeldRechnung.buchungen(posten.transaktionen?.tage ?? [], abteilung: erste.name), [])
    }

    /// Nachtrag D3R Punkt 2: oben Transaktionen und Dokumente als Knöpfe ohne Zahl, unten Fixkosten pro Monat und Schulden mit
    /// genau einer Zahl; leer Fixkosten „+“, Schulden ruhig „Keine“; lädt: unbekannt. Kurze Wörter in den Filtern.
    func testKachelZeigtGenauEineZahl() throws {
        XCTAssertEqual(GeldUnterseite.allCases, [.transaktionen, .dokumente, .fixkosten, .schulden])
        XCTAssertEqual(GeldUnterseite.allCases.filter(\.mitZahl), [.fixkosten, .schulden])
        let posten = try lade("geld__posten")
        XCTAssertNil(GeldRechnung.kachelZahl(.transaktionen, posten))
        XCTAssertNil(GeldRechnung.kachelZahl(.dokumente, posten))
        XCTAssertEqual(GeldRechnung.kachelZahl(.fixkosten, posten), Wert.text(try XCTUnwrap(posten.knoepfe.fixkosten.gezeigt)))
        XCTAssertEqual(GeldRechnung.kachelZahl(.schulden, posten), Wert.text(try XCTUnwrap(posten.schulden?.summe.gezeigt)))

        let leer = try lade("geld__leer")
        XCTAssertNil(GeldRechnung.kachelZahl(.transaktionen, leer))
        XCTAssertEqual(GeldRechnung.kachelZahl(.fixkosten, leer), Wert.leer)
        XCTAssertEqual(GeldRechnung.kachelZahl(.schulden, leer), Wert.text("Keine"))
        XCTAssertEqual(GeldRichtung.alle.name, "Alle")
        XCTAssertEqual(GeldRhythmus.alle.name, "Alle")
        XCTAssertEqual(GeldRechnung.buchungenText(1), "1 Buchung")
        XCTAssertEqual(GeldRechnung.buchungenText(6), "6 Buchungen")
    }

    /// Bilder Runde 2 (D3R): leere Unterseiten zeigen im Kopf „0,00 €“ statt des grauen Lade-Platzhalters.
    func testKopfZeigtLeerAlsNull() throws {
        let leer = try lade("geld__leer")
        XCTAssertEqual(GeldRechnung.kopfText(try XCTUnwrap(leer.fixkosten?.proMonat)), "0,00\u{00A0}€")
        XCTAssertEqual(GeldRechnung.kopfText(leer.hauptbox.differenz), "0,00\u{00A0}€")
        XCTAssertNil(GeldRechnung.kopfText(Wert.unbekannt))
        let posten = try lade("geld__posten")
        let monat = try XCTUnwrap(posten.fixkosten?.proMonat)
        XCTAssertEqual(GeldRechnung.kopfText(monat), monat.gezeigt)
    }

    /// D3R: die Geld-Kachel auf Start zeigt ganze Euro, damit die Zahl auf dem kleinen iPhone ganz zu sehen ist.
    func testKachelZeigtGanzeEuro() {
        XCTAssertEqual(GeldRechnung.ohneCent("13.924,00 €"), "13.924 €")
        XCTAssertEqual(GeldRechnung.ohneCent("13.924,56\u{00A0}€"), "13.925\u{00A0}€")
        XCTAssertEqual(GeldRechnung.ohneCent("999,50 €"), "1.000 €")
        XCTAssertEqual(GeldRechnung.ohneCent("−1.234,49 €"), "−1.234 €")
        XCTAssertEqual(GeldRechnung.ohneCent("0,00 €"), "0 €")
        XCTAssertEqual(GeldRechnung.ohneCent("unbekannt"), "unbekannt")
        XCTAssertEqual(GeldRechnung.ohneCent("1,5 €"), "1,5 €")
        let wert = GeldRechnung.ohneCent(Wert(zustand: .wert, wert: 1_392_400, text: "13.924,00 €"))
        XCTAssertEqual(wert.text, "13.924 €")
        XCTAssertEqual(wert.wert, 1_392_400)
        XCTAssertEqual(GeldRechnung.ohneCent(Wert.leer), Wert.leer)
    }
}
