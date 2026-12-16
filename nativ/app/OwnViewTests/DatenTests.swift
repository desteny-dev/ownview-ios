import XCTest
@testable import OwnView

/// Die Beispiel-Dateien liegen im App-Paket und lassen sich lesen; der Seiten-Katalog ist gültig.
@MainActor
final class DatenTests: XCTestCase {

    func testAlleBeispielDateienLadenOhneFehler() throws {
        for name in BeispielDaten.dateien {
            XCTAssertNotNil(BeispielDaten.ort(name), "Datei fehlt im App-Paket: \(name).json")
        }
        let firmen = try BeispielDaten.lies(FirmenDatei.self, "firmen")
        XCTAssertFalse(firmen.firmen.isEmpty, "Keine Firma in firmen.json")
        for firma in firmen.firmen {
            _ = try BeispielDaten.lies(StartAnsicht.self, firma.daten.start)
            _ = try BeispielDaten.lies(KalenderAnsicht.self, firma.daten.kalender)
            _ = try BeispielDaten.lies(ZieleAnsicht.self, firma.daten.ziele)
            _ = try BeispielDaten.lies(GeldAnsicht.self, firma.daten.geld)
        }
    }

    /// Die erste Firma zeigt Werte (sonst wären die Bilder nur Platzhalter).
    func testErsteFirmaHatWerte() throws {
        let firmen = try BeispielDaten.lies(FirmenDatei.self, "firmen")
        let erste = try XCTUnwrap(firmen.firmen.first)
        let start = try BeispielDaten.lies(StartAnsicht.self, erste.daten.start)
        XCTAssertEqual(start.beitrag.zustand, .wert)
        XCTAssertEqual(start.hauptziel.fortschritt.zustand, .wert)
    }

    /// Fehlt der Zustand oder ist er unbekannt, gilt ein Wert als unbekannt.
    func testWertOhneZustandIstUnbekannt() throws {
        let ohne = try JSONDecoder().decode(Wert.self, from: Data("{\"text\": \"x\"}".utf8))
        XCTAssertEqual(ohne.zustand, .unbekannt)
        let falsch = try JSONDecoder().decode(Wert.self, from: Data("{\"zustand\": \"quatsch\"}".utf8))
        XCTAssertEqual(falsch.zustand, .unbekannt)
        let leer = try JSONDecoder().decode(Wert.self, from: Data("{\"zustand\": \"leer\"}".utf8))
        XCTAssertTrue(leer.istLeer)
    }

    func testKatalogIstGueltig() {
        let eintraege = SeitenKatalog.eintraege
        XCTAssertEqual(eintraege.first?.name, "start", "Erster Eintrag muss start sein")
        XCTAssertLessThanOrEqual(eintraege.count, SeitenKatalog.hoechstens, "Katalog über der Obergrenze")
        let namen = eintraege.map(\.name)
        XCTAssertEqual(Set(namen).count, namen.count, "Namen im Katalog doppelt: \(namen)")
        for name in namen {
            XCTAssertNotNil(name.range(of: "^[a-z0-9_]+$", options: .regularExpression), "Name nicht erlaubt: \(name)")
        }
    }

    /// Die 12 Namen aus AUFTRAG_N1.
    func testKatalogHatDieNamenAusDemAuftrag() {
        let erwartet = [
            "start", "start_dunkel", "start_leer", "start_laedt", "start_kopf_b",
            "kalender", "kalender_tab_b", "ziele", "ziele_leer_a", "ziele_leer_b", "geld", "geld_dunkel",
        ]
        XCTAssertEqual(SeitenKatalog.eintraege.map(\.name), erwartet)
    }

    /// Kapital: Euro groß, Cent klein (die App teilt nur den fertigen Text).
    func testGeldBetragTeilen() {
        let teile = GeldBetrag.teile("5.977,50 €")
        XCTAssertEqual(teile.euro, "5.977")
        XCTAssertEqual(teile.cent, ",50 €")
        let ohneKomma = GeldBetrag.teile("12 €")
        XCTAssertEqual(ohneKomma.euro, "12 €")
        XCTAssertEqual(ohneKomma.cent, "")
    }
}
