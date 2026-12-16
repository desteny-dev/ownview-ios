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
            let quellen = try XCTUnwrap(firma.daten, "Beispiel-Firma ohne daten: \(firma.kennung)")
            _ = try BeispielDaten.lies(StartAnsicht.self, quellen.start)
            _ = try BeispielDaten.lies(KalenderAnsicht.self, quellen.kalender)
            _ = try BeispielDaten.lies(ZieleAnsicht.self, quellen.ziele)
            _ = try BeispielDaten.lies(GeldAnsicht.self, quellen.geld)
        }
    }

    /// Jede Beispiel-Datei (außer Geld, dafür gibt es noch kein Schema) lässt sich mit den Swift-Typen lesen (N2/N3).
    func testAlleBeispieleLesenMitDenTypenDesVertrags() throws {
        _ = try BeispielDaten.lies(FirmenDatei.self, "firmen")
        _ = try BeispielDaten.lies(StartAnsicht.self, "start__voll")
        _ = try BeispielDaten.lies(StartAnsicht.self, "start__leer")
        _ = try BeispielDaten.lies(KalenderAnsicht.self, "kalender__voll")
        _ = try BeispielDaten.lies(ZieleAnsicht.self, "ziele__voll")
        _ = try BeispielDaten.lies(ZieleAnsicht.self, "ziele__leer")
    }

    /// Firmen: `daten` schickt der Server nicht, `gewaehlt` ist die zuletzt gewählte Firma.
    func testFirmenOhneDatenSindLesbar() throws {
        let json = """
        {"nutzer": {"name": "Lena Probe", "kuerzel": "LP"}, "gewaehlt": null,
         "firmen": [{"kennung": "f1", "name": "Probe GmbH", "farbe": "#112233", "logo": "P", "logoArt": "initiale",
                     "logoSchrift": "weiss", "nurLesen": false}]}
        """
        let datei = try JSONDecoder().decode(FirmenDatei.self, from: Data(json.utf8))
        XCTAssertNil(datei.gewaehlt)
        XCTAssertNil(datei.firmen.first?.daten)
    }

    /// Kalender: die Seite liest Texte, sie rechnet nicht.
    func testKalenderLiestDieTexteDerAntwort() throws {
        let kalender = try BeispielDaten.lies(KalenderAnsicht.self, "kalender__voll")
        XCTAssertFalse(kalender.zeitzone.isEmpty)
        XCTAssertFalse(kalender.zeitraumText.isEmpty)
        XCTAssertEqual(kalender.hauptbox.schnittTitel, "Ø Woche")
        if kalender.zeitraum == .jahr {
            XCTAssertEqual(kalender.monate?.count, 12)
        } else {
            XCTAssertNotNil(kalender.tage)
        }
        if let termin = kalender.hauptbox.naechsterTermin.termin {
            XCTAssertFalse(termin.unter.isEmpty)
            XCTAssertFalse(termin.blattOben.isEmpty)
        }
    }

    /// Ziele: erst die vollen, dann die leeren Beispiele.
    func testZieleLiestDieTexteDerAntwort() throws {
        let voll = try BeispielDaten.lies(ZieleAnsicht.self, "ziele__voll")
        XCTAssertEqual(voll.hauptbox.titel, "Erledigt")
        XCTAssertEqual(voll.hauptbox.erledigt.zustand, .wert)
        XCTAssertFalse(voll.ziele.isEmpty)
        let leer = try BeispielDaten.lies(ZieleAnsicht.self, "ziele__leer")
        XCTAssertTrue(leer.hauptbox.erledigt.istLeer)
        XCTAssertEqual(leer.hauptbox.frist, .leer)
        XCTAssertTrue(leer.ziele.isEmpty)
    }

    /// Jede Anfrage trägt X-Zeitzone mit der Zeitzone des Geräts.
    func testAnfrageTraegtDenKopfZeitzone() throws {
        let anfrage = Netz.anfrage(try XCTUnwrap(URL(string: "https://beispiel.invalid/api/app/v1/firmen")))
        XCTAssertEqual(anfrage.value(forHTTPHeaderField: "X-Zeitzone"), TimeZone.current.identifier)
        XCTAssertEqual(Netz.kopfZeitzone, "X-Zeitzone")
    }

    /// Die erste Firma zeigt Werte (sonst wären die Bilder nur Platzhalter).
    func testErsteFirmaHatWerte() throws {
        let firmen = try BeispielDaten.lies(FirmenDatei.self, "firmen")
        let erste = try XCTUnwrap(firmen.firmen.first)
        let quellen = try XCTUnwrap(erste.daten)
        let start = try BeispielDaten.lies(StartAnsicht.self, quellen.start)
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

    /// Die Namen aus AUFTRAG_N1 ohne die Varianten, die N1B gelöscht hat (Kopf B, Tab-Farbe B, leere Hauptbox B).
    func testKatalogHatDieNamenAusDemAuftrag() {
        let erwartet = [
            "start", "start_dunkel", "start_leer", "start_laedt",
            "kalender", "ziele", "ziele_leer_a", "geld", "geld_dunkel",
            "firmen_menue",
        ]
        XCTAssertEqual(SeitenKatalog.eintraege.map(\.name), erwartet)
    }

    /// Nachtrag N1B: das Menü zeigt die Holding mit ihren Töchtern in einem Abschnitt, die Einzelfirma in einem eigenen.
    func testFirmenMenueGruppiertNachHolding() {
        let gruppen = BeispielDaten.firmen().gruppen
        XCTAssertEqual(gruppen.map(\.id), ["nordlicht-holding", "ohne-holding"])
        XCTAssertEqual(gruppen[0].firmen.map(\.kennung), ["nordlicht-holding", "nordlicht", "sonnwend"])
        XCTAssertEqual(gruppen[1].firmen.map(\.kennung), ["werkstatt"])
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
