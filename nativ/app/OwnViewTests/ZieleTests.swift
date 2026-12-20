import XCTest
@testable import OwnView

/// Auftrag N9: die Rechenteile der Seite Ziele: Prozent erledigt, Filter nach Person und der leere Zustand
/// (ein Filter ohne Treffer zeigt den leeren Zustand, nie „0 %“). Die Daten sind die erfundenen Beispiele der Vertrags-Welt
/// (Bäckerei Sonnenkorn, Café am Markt); wo ein Test `meins` braucht, setzt er es selbst, die Beispiel-Dateien bleiben unberührt.
/// Die Tests brauchen nur Foundation und laufen deshalb auch am PC (`nativ/werkzeug/swift_ziele.mjs`).
final class ZieleTests: XCTestCase {

    /// Liest eine Beispiel-Datei aus `nativ/vertrag/beispiele` (der Pfad ergibt sich aus dem Ort dieser Datei).
    private func beispiel(_ name: String) throws -> ZieleAnsicht {
        let ordner = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("vertrag").appendingPathComponent("beispiele")
        let daten = try Data(contentsOf: ordner.appendingPathComponent(name + ".json"))
        return try JSONDecoder().decode(ZieleAnsicht.self, from: daten)
    }

    private func ziel(_ kennung: String, in daten: ZieleAnsicht) throws -> ZielKarte {
        try XCTUnwrap(daten.ziele.first { $0.kennung == kennung }, "Ziel fehlt: \(kennung)")
    }

    // MARK: Prozent erledigt

    /// Bäckerei Sonnenkorn: elf Schritte (Standort finden, Umbau, Kredit; Verkostung im Team, Preis festlegen, Rezept ausprobieren;
    /// Lieferdienst starten; Angebote vergleichen, Ofen einbauen; Kassen-Software wählen, Team einschulen), sechs erledigt: 55 %.
    /// Das ist genau der Text, den der Server schickt.
    func testProzentErledigtVollSechsVonElf() throws {
        let daten = try beispiel("ziele__voll")
        XCTAssertEqual(ZieleRechnung.schritte(daten.ziele).count, 11)
        XCTAssertEqual(ZieleRechnung.prozentErledigt(daten.ziele), 55)
        XCTAssertEqual(daten.hauptbox.erledigt.text, "55 %")
        XCTAssertEqual(ZieleRechnung.erledigt(daten, person: nil).text, "55 %")
        XCTAssertEqual(ZieleRechnung.offeneSchritte(daten.ziele), 5)
    }

    /// Café am Markt: „Sommerterrasse“ hat drei Schritte, einer ist erledigt: 33 % und der Stand „1 / 3“.
    func testProzentErledigtEinVonDreiUndStand() throws {
        let daten = try beispiel("ziele__ohne_geld")
        XCTAssertEqual(ZieleRechnung.prozentErledigt(daten.ziele), 33)
        let terrasse = try ziel("sommerterrasse", in: daten)
        XCTAssertEqual(terrasse.stand.text, "1 / 3")
        let schritte = ZieleRechnung.schritte(terrasse)
        XCTAssertEqual(schritte.map(\.titel), ["Möbel aussuchen", "Speisekarte Sommer", "Genehmigung holen"])
        XCTAssertEqual(schritte.map(\.zustand), [.offen, .offen, .erledigt])
    }

    /// Ein Ziel ohne Unterpunkte ist selbst ein Schritt; halbe Prozent werden nach oben gerundet (1 von 8 = 12,5 → 13).
    func testProzentRundetWieDerServer() {
        func blatt(_ nummer: Int, erledigt: Bool) -> ZielKarte {
            ZielKarte(
                kennung: "b\(nummer)", titel: "Schritt \(nummer)", tiefe: 0, zustand: erledigt ? "erledigt" : "moeglich", erledigt: erledigt,
                stand: .leer, zaehler: nil, frist: nil, fristZu: nil, wartetAuf: nil, unterziele: nil, fokus: nil, meins: nil, hauptziel: nil, kinder: []
            )
        }
        let acht = (1...8).map { blatt($0, erledigt: $0 == 1) }
        XCTAssertEqual(ZieleRechnung.prozentErledigt(acht), 13)
        XCTAssertEqual(ZieleRechnung.prozentErledigt([blatt(1, erledigt: true)]), 100)
        XCTAssertEqual(ZieleRechnung.prozentErledigt([blatt(1, erledigt: false)]), 0, "Ein echter Wert 0 % bleibt 0 %, wenn es Schritte gibt")
        XCTAssertNil(ZieleRechnung.prozentErledigt([]), "Ohne Schritt gibt es keine Prozent")
    }

    /// Ein wartender Schritt zählt als offen (grauer Kreis), nicht als erledigt.
    func testWartenderSchrittIstOffenNichtErledigt() throws {
        var daten = try beispiel("ziele__ohne_geld")
        daten.ziele[0].kinder[0].zustand = "wartet"
        let schritte = ZieleRechnung.schritte(daten.ziele)
        XCTAssertEqual(schritte.first?.zustand, .wartet)
        XCTAssertEqual(ZieleRechnung.prozentErledigt(daten.ziele), 33)
        XCTAssertEqual(ZieleRechnung.offeneSchritte(daten.ziele), 2)
    }

    /// Unterziele: Die Schritte unter „Standort finden“ gehören zur Gruppe „Standort finden“, die der Karte selbst zu keiner.
    /// Die Beispiel-Welt hat kein Unterziel mit eigenen Schritten; der Test hängt zwei Schritte selbst unter „Standort finden“.
    func testSchritteMerkenIhreGruppe() throws {
        let daten = try beispiel("ziele__voll")
        var filiale = try ziel("zweite-filiale", in: daten)
        XCTAssertEqual(ZieleRechnung.schritte(filiale).map(\.gruppe), [nil, nil, nil])
        var lage = filiale.kinder[0]
        lage.kennung = "lage"
        lage.titel = "Lage prüfen"
        lage.tiefe = 2
        var miete = lage
        miete.kennung = "miete"
        miete.titel = "Miete verhandeln"
        filiale.kinder[0].kinder = [lage, miete]
        let schritte = ZieleRechnung.schritte(filiale)
        XCTAssertEqual(schritte.map(\.titel), ["Lage prüfen", "Miete verhandeln", "Umbau", "Kredit"])
        XCTAssertEqual(schritte.map(\.gruppe), ["Standort finden", "Standort finden", nil, nil])
    }

    // MARK: Filter nach Person

    /// „Alle“ lässt alles übrig. Person „ich“ (anna) lässt die Ziele mit `meins`; die Beispiele haben keine, also nichts.
    /// Setzt der Test `meins` selbst, bleibt genau dieses Ziel.
    func testFilterNachPerson() throws {
        var daten = try beispiel("ziele__voll")
        let anna = try XCTUnwrap(ZieleRechnung.person("anna", in: daten))
        let mia = try XCTUnwrap(ZieleRechnung.person("mia", in: daten))
        XCTAssertTrue(anna.ich)
        XCTAssertFalse(mia.ich)
        XCTAssertNil(ZieleRechnung.person("gibtsnicht", in: daten))
        XCTAssertNil(ZieleRechnung.person(nil, in: daten))

        XCTAssertEqual(ZieleRechnung.filtern(daten.ziele, person: nil).count, 5)
        XCTAssertEqual(ZieleRechnung.filtern(daten.ziele, person: anna).count, 0, "In den Beispielen ist nichts „meins“")
        daten.ziele[1].meins = true
        XCTAssertEqual(ZieleRechnung.filtern(daten.ziele, person: anna).map(\.kennung), ["neue-torte"])
        XCTAssertEqual(ZieleRechnung.filtern(daten.ziele, person: mia).count, 0)
    }

    /// Mit Filter wird die Zahl der Hauptbox aus den gefilterten Karten gerechnet: „Lieferdienst starten“ ist ein offener Schritt, 0 %.
    /// Kommt „Neue Torte ins Sortiment“ (drei Schritte, einer erledigt) dazu: 1 von 4 = 25 %.
    func testZahlDerHauptboxFolgtDemFilter() throws {
        var daten = try beispiel("ziele__voll")
        daten.ziele[2].meins = true
        let wert = ZieleRechnung.erledigt(daten, person: "anna")
        XCTAssertEqual(wert.zustand, .wert)
        XCTAssertEqual(wert.text, "0 %", "Ein offener Schritt ist echte 0 %, kein leerer Zustand")
        daten.ziele[1].meins = true
        XCTAssertEqual(ZieleRechnung.erledigt(daten, person: "anna").text, "25 %")
    }

    // MARK: Leerer Filter zeigt den leeren Zustand

    /// Ein Filter ohne Treffer ist der leere Zustand mit dem Namen der Person, auch wenn die Hauptbox der Antwort „0 %“ sagt.
    /// Die Hauptbox wird dann „leer“ (blass, „+ Ziel“), nie „0 %“.
    func testLeererFilterZeigtLeerenZustandNieNullProzent() throws {
        var daten = try beispiel("ziele__voll")
        daten.hauptbox.erledigt = Wert(zustand: .wert, wert: 0, text: "0 %")
        XCTAssertEqual(ZieleRechnung.inhalt(daten, person: "mia"), .keinTreffer(person: "Mia Hofer"))
        XCTAssertEqual(ZieleRechnung.inhalt(daten, person: "anna"), .keinTreffer(person: "Anna Berger"))
        XCTAssertTrue(ZieleRechnung.erledigt(daten, person: "mia").istLeer)
        XCTAssertNotEqual(ZieleRechnung.erledigt(daten, person: "mia").text, "0 %")
    }

    /// Keine Ziele (Firma ohne Ziele): leerer Zustand „keine Ziele“, die Hauptbox ist leer, nicht „0 %“.
    func testKeineZieleZeigenLeerenZustand() throws {
        let daten = try beispiel("ziele__leer")
        XCTAssertEqual(ZieleRechnung.inhalt(daten, person: nil), .keineZiele)
        XCTAssertTrue(ZieleRechnung.erledigt(daten, person: nil).istLeer)
        // Auch wenn ein Server „0 %“ schickt, entscheiden die Karten.
        var mitNull = daten
        mitNull.hauptbox.erledigt = Wert(zustand: .wert, wert: 0, text: "0 %")
        XCTAssertEqual(ZieleRechnung.inhalt(mitNull, person: nil), .keineZiele)
        XCTAssertTrue(ZieleRechnung.erledigt(mitNull, person: nil).istLeer)
    }

    /// Solange nichts geladen ist: weder Karten noch leerer Zustand, die Zahl ist unbekannt (grauer Platzhalter).
    func testSolangeNichtsGeladenIstDieZahlUnbekannt() {
        XCTAssertEqual(ZieleRechnung.inhalt(.laedt, person: nil), .laedt)
        XCTAssertTrue(ZieleRechnung.erledigt(.laedt, person: nil).istUnbekannt)
    }

    /// Mit Karten und ohne Filter: die Karten in der Reihenfolge der Antwort.
    func testKartenOhneFilter() throws {
        let daten = try beispiel("ziele__voll")
        guard case .karten(let karten) = ZieleRechnung.inhalt(daten, person: nil) else {
            return XCTFail("Karten erwartet")
        }
        XCTAssertEqual(karten.map(\.kennung), ["zweite-filiale", "neue-torte", "lieferdienst", "backofen", "kasse"])
    }

    // MARK: Kalender-Ansicht

    /// Die Tage stehen nach Frist, der früheste zuerst; Erledigtes fehlt. Ein Ziel ohne jede Frist steht unter „Ohne Frist“.
    func testKalenderAnsichtOrdnetNachFrist() throws {
        let daten = try beispiel("ziele__voll")
        let tage = ZieleRechnung.tage(daten.ziele)
        let fristen = tage.compactMap { $0.frist?.wert }
        XCTAssertEqual(fristen, fristen.sorted())
        XCTAssertFalse(tage.isEmpty)
        let alle = tage.flatMap(\.eintraege).map(\.kennung)
        XCTAssertFalse(alle.contains("m-5"), "Der erledigte Ofen-Einbau gehört nicht in den Kalender")
        XCTAssertFalse(alle.contains("backofen"), "Das erledigte Ziel gehört nicht in den Kalender")
        XCTAssertTrue(alle.contains("zweite-filiale"))

        var ohne = daten
        ohne.ziele[1].frist = nil
        ohne.ziele[1].fristZu = nil
        ohne.ziele[1].kinder = []
        let mitLuecke = ZieleRechnung.tage(ohne.ziele)
        XCTAssertNil(mitLuecke.last?.frist)
        XCTAssertEqual(mitLuecke.last?.eintraege.map(\.kennung), ["neue-torte"])
    }

    // MARK: Fortschritt nach direkten Unterzielen (Auftrag D3R Punkt 5)

    private func karte(_ kennung: String, erledigt: Bool = false, zustand: String? = nil, unterziele: Int? = nil,
                       frist: FristAngabe? = nil, kinder: [ZielKarte] = []) -> ZielKarte {
        ZielKarte(
            kennung: kennung, titel: "Ziel \(kennung)", tiefe: 0, zustand: zustand ?? (erledigt ? "erledigt" : "moeglich"), erledigt: erledigt,
            stand: .leer, zaehler: nil, frist: frist, fristZu: nil, wartetAuf: nil, unterziele: unterziele, fokus: nil, meins: nil,
            hauptziel: nil, kinder: kinder
        )
    }

    private func frist(_ wert: String, _ datum: String) -> FristAngabe {
        FristAngabe(wert: wert, datum: datum, noch: "", ton: "neutral")
    }

    /// Zweite Filiale: direkte Unterziele Standort finden (offen), Umbau (wartet), Kredit (erledigt): 1 / 3 und genau 33 %.
    func testZweiteFilialeZaehltDirekteUnterziele() throws {
        let daten = try beispiel("ziele__voll")
        let teile = try XCTUnwrap(ZieleRechnung.teile(try ziel("zweite-filiale", in: daten)))
        XCTAssertEqual(teile, ZielTeile(erledigt: 1, gesamt: 3, prozent: 33))
        XCTAssertEqual(teile.stand, "1 / 3")
        XCTAssertEqual(teile.prozentText, "33 %")
        XCTAssertEqual(teile.wert.text, "33 %")
        let backofen = try XCTUnwrap(ZieleRechnung.teile(try ziel("backofen", in: daten)))
        XCTAssertEqual(backofen.stand, "2 / 2")
        XCTAssertEqual(backofen.prozent, 100)
        let lieferdienst = try XCTUnwrap(ZieleRechnung.teile(try ziel("lieferdienst", in: daten)))
        XCTAssertNil(lieferdienst.stand, "Lieferdienst hat keine Unterziele: kein „0 / 0“")
        XCTAssertEqual(lieferdienst.prozent, 0)
    }

    /// Prozent ist genau x/y: 1/3 = 33, 2/3 = 67, 3/3 = 100, 0/3 = 0; Text und Zahl passen immer zusammen.
    func testProzentIstGenauXvonY() {
        for (fertig, erwartet) in [(0, 0), (1, 33), (2, 67), (3, 100)] {
            let kinder = (0..<3).map { karte("k\($0)", erledigt: $0 < fertig) }
            let teile = ZieleRechnung.teile(karte("z", kinder: kinder))
            XCTAssertEqual(teile?.prozent, erwartet, "\(fertig) / 3")
            XCTAssertEqual(teile?.stand, "\(fertig) / 3")
            XCTAssertEqual(teile?.prozentText, "\(erwartet) %")
        }
        XCTAssertEqual(ZieleRechnung.teile(karte("z", kinder: [karte("a", erledigt: true), karte("b")]))?.prozent, 50)
    }

    /// Ein Ziel ohne Unterziele hat 0 Teile: 0 % oder 100 %, nie „0 / 0“.
    func testZielOhneUnterzieleNullOderHundert() {
        let offen = ZieleRechnung.teile(karte("z"))
        XCTAssertEqual(offen, ZielTeile(erledigt: 0, gesamt: 0, prozent: 0))
        XCTAssertNil(offen?.stand, "Kein „0 / 0“")
        XCTAssertEqual(ZieleRechnung.teile(karte("z", erledigt: true))?.prozent, 100)
        XCTAssertEqual(ZieleRechnung.teile(karte("z", zustand: "wartet"))?.prozent, 0)
        XCTAssertNil(ZieleRechnung.naechstes(karte("z")), "Ohne Unterziel gibt es kein „Als Nächstes“")
    }

    /// Nennt die Antwort die Unterziele nur als Zahl (dritte Ebene), ist der Fortschritt unbekannt, nie erfunden.
    func testNurGezaehlteUnterzieleSindUnbekannt() {
        XCTAssertNil(ZieleRechnung.teile(karte("z", unterziele: 3)))
        XCTAssertEqual(ZieleRechnung.teile(karte("z", unterziele: 0))?.prozent, 0)
    }

    /// Café am Markt: Sommerterrasse 1 / 3 = 33 %, wie der Server-Stand dort.
    func testSommerterrasseDirekteUnterziele() throws {
        let daten = try beispiel("ziele__ohne_geld")
        let terrasse = try ziel("sommerterrasse", in: daten)
        XCTAssertEqual(ZieleRechnung.teile(terrasse)?.stand, terrasse.stand.text)
        XCTAssertEqual(ZieleRechnung.teile(terrasse)?.prozent, 33)
    }

    // MARK: Als Nächstes

    /// Zweite Filiale: als Nächstes das erste offene Unterziel „Standort finden“ mit seiner Frist 9. Jan. 2027.
    func testAlsNaechstesAufDerZielSeite() throws {
        let daten = try beispiel("ziele__voll")
        let naechstes = try XCTUnwrap(ZieleRechnung.naechstes(try ziel("zweite-filiale", in: daten)))
        XCTAssertEqual(naechstes.titel, "Standort finden")
        XCTAssertEqual(naechstes.kennung, "standort")
        XCTAssertEqual(naechstes.frist?.datum, "9. Jan. 2027")
    }

    /// Jetzt Mögliches geht vor Wartendem, Erledigtes zählt nie; ohne eigene Frist gilt die des Ziels.
    func testAlsNaechstesUeberspringtErledigtesUndWartendes() {
        let z = karte("z", frist: frist("2027-05-01", "1. Mai 2027"), kinder: [
            karte("a", erledigt: true), karte("b", zustand: "wartet"), karte("c"),
        ])
        let naechstes = ZieleRechnung.naechstes(z)
        XCTAssertEqual(naechstes?.kennung, "c")
        XCTAssertEqual(naechstes?.frist?.datum, "1. Mai 2027")
        XCTAssertEqual(ZieleRechnung.naechstes(karte("z", kinder: [karte("a", erledigt: true), karte("b", zustand: "wartet")]))?.kennung, "b")
        XCTAssertNil(ZieleRechnung.naechstes(karte("z", kinder: [karte("a", erledigt: true)])))
    }

    /// Tab Ziele: „2 von 5 Hauptziele erledigt“ (Backofen, Kasse) = 40 %; als Nächstes „Verkostung im Team“ aus der
    /// Neuen Torte (früheste Frist 15. Dez.; das Unterziel hat keine eigene, also gilt die des Ziels).
    func testHauptboxDesTabsZiele() throws {
        let daten = try beispiel("ziele__voll")
        XCTAssertEqual(ZieleRechnung.hauptziele(daten.ziele), ZielTeile(erledigt: 2, gesamt: 5, prozent: 40))
        XCTAssertEqual(ZieleRechnung.erledigteZiele(daten.ziele).map(\.kennung), ["backofen", "kasse"])
        let naechstes = try XCTUnwrap(ZieleRechnung.alsNaechstes(daten.ziele))
        XCTAssertEqual(naechstes.titel, "Verkostung im Team")
        XCTAssertEqual(naechstes.frist?.datum, "15. Dez.")
        XCTAssertNil(ZieleRechnung.hauptziele([]))
        XCTAssertNil(ZieleRechnung.alsNaechstes([]))
    }

    /// Erledigte Hauptziele verschwinden aus der Liste und stehen unter „Erledigt“; die Hauptbox zählt sie mit (1 von 3 = 33 %).
    func testErledigteHauptzieleGetrennt() {
        let karten = [karte("a"), karte("b", erledigt: true), karte("c", zustand: "wartet")]
        XCTAssertEqual(ZieleRechnung.offeneZiele(karten).map(\.kennung), ["a", "c"])
        XCTAssertEqual(ZieleRechnung.erledigteZiele(karten).map(\.kennung), ["b"])
        XCTAssertEqual(ZieleRechnung.hauptziele(karten)?.prozent, 33)
        XCTAssertEqual(ZieleRechnung.alsNaechstes(karten)?.kennung, "a", "Ohne Frist und ohne Unterziel: das erste offene Hauptziel")
    }

    // MARK: Start (Auftrag D3R Punkt 5 und 9)

    /// Start zählt wie der Tab Ziele: „1 von 3 Unterzielen“ und 33 %; „Als Nächstes“ und „Fällig“ wie auf der Ziel-Seite
    /// (das Unterziel mit seiner eigenen Frist).
    func testStartZaehltWieDerTabZiele() throws {
        let ziele = try beispiel("ziele__voll")
        let ordner = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("vertrag").appendingPathComponent("beispiele")
        let start = try JSONDecoder().decode(StartDatei.self, from: Data(contentsOf: ordner.appendingPathComponent("start__voll.json")))
        let server = start.uebersicht.hauptziel
        XCTAssertEqual(server.fortschritt.text, "33 %", "Die Start-Antwort der Sonnenkorn-Welt zählt schon wie die App")
        let box = ZieleRechnung.start(server, ziele: ziele)
        XCTAssertEqual(box.fortschritt.text, "33 %")
        XCTAssertEqual(box.fortschritt.wert, 33)
        XCTAssertEqual(box.meilensteine.text, "1 von 3 Unterzielen")
        XCTAssertEqual(box.naechster.text, "Standort finden")
        XCTAssertEqual(box.naechstesDatum.text, "9. Jan. 2027")
        XCTAssertEqual(box.titel, server.titel)
        let seite = try XCTUnwrap(ZieleRechnung.teile(try ziel("zweite-filiale", in: ziele)))
        XCTAssertEqual(box.fortschritt.text, seite.prozentText, "Start und Ziel-Seite zeigen dieselbe Zahl")

        // Ohne Antwort der Seite Ziele bleibt die Start-Antwort stehen, nie eine erfundene Zahl.
        let ohne = ZieleRechnung.start(server, ziele: try beispiel("ziele__leer"))
        XCTAssertEqual(ohne, server)
    }

    private struct StartDatei: Decodable {
        struct Uebersicht: Decodable { var hauptziel: UebersichtZiel }
        var uebersicht: Uebersicht
    }
}
