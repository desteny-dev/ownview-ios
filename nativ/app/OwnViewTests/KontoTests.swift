import XCTest
@testable import OwnView

/// Auftrag N12: die Rechenteile des Verlaufs im Konto-Blatt (Tage, Reihenfolge, Uhrzeit, Seiten). Sie brauchen nur Foundation und
/// laufen deshalb auch am PC in WSL (`node nativ/werkzeug/swift_sitzung.mjs --konto`). Alle Zeiten sind erfunden.
final class KontoTests: XCTestCase {
    private let berlin = TimeZone(identifier: "Europe/Berlin")!
    private let utc = TimeZone(identifier: "UTC")!

    private func eintrag(_ id: Int, _ zeit: Double, wer: String = "Anna Berger", text: String = "Schritt abgehakt", bereich: String = "ziele") -> VerlaufEintrag {
        VerlaufEintrag(id: id, zeit: zeit, wer: wer, werArt: "person", text: text, bereich: bereich)
    }

    private func zeit(_ tageZurueck: Int, _ stunde: Int, _ minute: Int) -> Double {
        VerlaufBeispiel.zeit(tageZurueck: tageZurueck, stunde: stunde, minute: minute)
    }

    // MARK: Reihenfolge

    func testNeuesteZuerstUeberMehrereTage() {
        let wirr = [eintrag(1, zeit(4, 10, 0)), eintrag(2, zeit(0, 9, 30)), eintrag(3, zeit(1, 18, 2)), eintrag(4, zeit(0, 15, 12))]
        XCTAssertEqual(VerlaufRechnung.neuesteZuerst(wirr).map(\.id), [4, 2, 3, 1])
    }

    func testGleicheZeitSortiertNachNummerAbsteigend() {
        let gleich = [eintrag(5, zeit(0, 9, 0)), eintrag(7, zeit(0, 9, 0)), eintrag(6, zeit(0, 9, 0))]
        XCTAssertEqual(VerlaufRechnung.neuesteZuerst(gleich).map(\.id), [7, 6, 5])
    }

    func testLeererVerlaufGibtKeineTage() {
        XCTAssertEqual(VerlaufRechnung.gruppiere([], jetzt: VerlaufBeispiel.jetzt, zone: berlin), [])
    }

    // MARK: Gruppierung nach Tagen

    func testBeispielVerlaufHatDreiTageHeuteGesternUndEinenAelteren() {
        let tage = VerlaufRechnung.gruppiere(VerlaufBeispiel.eintraege.shuffled(), jetzt: VerlaufBeispiel.jetzt, zone: VerlaufBeispiel.zone)
        XCTAssertEqual(tage.map(\.titel), ["Heute", "Gestern", "So., 6. Dez."])
        XCTAssertEqual(tage.map(\.id), ["2026-12-10", "2026-12-09", "2026-12-06"])
        XCTAssertEqual(tage.map { $0.zeilen.map(\.id) }, [[17, 16, 15], [14, 13, 12], [11, 10]])
        XCTAssertEqual(tage[0].zeilen.map(\.wann), ["15:12", "11:05", "09:30"])
    }

    func testTageSindNeuesterZuerstAuchBeiFalscherEingabe() {
        let tage = VerlaufRechnung.gruppiere(VerlaufBeispiel.eintraege.reversed(), jetzt: VerlaufBeispiel.jetzt, zone: VerlaufBeispiel.zone)
        XCTAssertEqual(tage.map(\.id), tage.map(\.id).sorted(by: >))
        XCTAssertEqual(tage.flatMap { $0.zeilen.map(\.id) }, [17, 16, 15, 14, 13, 12, 11, 10])
    }

    /// 23:30 Berlin ist 22:30 UTC; ein Eintrag um 00:30 Berlin liegt in UTC noch am Vortag. Der Tag zählt in der Zone des Geräts.
    func testTagsgrenzeZaehltInDerZoneDesGeraets() {
        let spaet = zeit(0, 23, 30)
        let nachMitternacht = spaet + 60 * 60 * 1000
        let liste = [eintrag(1, spaet), eintrag(2, nachMitternacht)]
        let jetzt = nachMitternacht + 5 * 60 * 1000
        let inBerlin = VerlaufRechnung.gruppiere(liste, jetzt: jetzt, zone: berlin)
        XCTAssertEqual(inBerlin.map(\.titel), ["Heute", "Gestern"])
        XCTAssertEqual(inBerlin.map { $0.zeilen.map(\.id) }, [[2], [1]])
        let inUTC = VerlaufRechnung.gruppiere(liste, jetzt: jetzt, zone: utc)
        XCTAssertEqual(inUTC.map(\.titel), ["Heute"])
        XCTAssertEqual(inUTC.map { $0.zeilen.map(\.id) }, [[2, 1]])
    }

    func testAnderesJahrSchreibtDasJahr() {
        let alt = VerlaufBeispiel.zeit(tageZurueck: 0, stunde: 12, minute: 0) - 400 * 24 * 60 * 60 * 1000
        let tage = VerlaufRechnung.gruppiere([eintrag(1, alt)], jetzt: VerlaufBeispiel.jetzt, zone: berlin)
        XCTAssertEqual(tage.count, 1)
        XCTAssertTrue(tage[0].titel.hasSuffix(" 2025"), tage[0].titel)
    }

    func testGesternUeberDenMonatswechsel() {
        // Jetzt: 1.12.2026 08:00 Berlin. Der Eintrag vom 1.12. früh ist „Heute“, der vom 30.11. abends „Gestern“, der vom 29.11. ein Sonntag.
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = berlin
        func ms(_ monat: Int, _ tag: Int, _ stunde: Int) -> Double {
            (kalender.date(from: DateComponents(year: 2026, month: monat, day: tag, hour: stunde, minute: 0)) ?? Date(timeIntervalSince1970: 0)).timeIntervalSince1970 * 1000
        }
        let tage = VerlaufRechnung.gruppiere([eintrag(1, ms(12, 1, 6)), eintrag(2, ms(11, 30, 23)), eintrag(3, ms(11, 29, 12))], jetzt: ms(12, 1, 8), zone: berlin)
        XCTAssertEqual(tage.map(\.titel), ["Heute", "Gestern", "So., 29. Nov."])
    }

    // MARK: Uhrzeit

    func testGeradeEbenNurInDerErstenMinute() {
        let jetzt = zeit(0, 15, 40)
        XCTAssertEqual(VerlaufRechnung.wann(jetzt - 30_000, jetzt: jetzt, zone: berlin), "gerade eben")
        XCTAssertEqual(VerlaufRechnung.wann(jetzt - 59_999, jetzt: jetzt, zone: berlin), "gerade eben")
        XCTAssertEqual(VerlaufRechnung.wann(jetzt - 60_000, jetzt: jetzt, zone: berlin), "15:39")
        XCTAssertEqual(VerlaufRechnung.wann(zeit(0, 9, 5), jetzt: jetzt, zone: berlin), "09:05")
    }

    func testUhrzeitMitFuehrenderNull() {
        XCTAssertEqual(VerlaufRechnung.uhrzeit(zeit(0, 0, 7), zone: berlin), "00:07")
        XCTAssertEqual(VerlaufRechnung.uhrzeit(zeit(0, 23, 59), zone: berlin), "23:59")
        XCTAssertEqual(VerlaufRechnung.uhrzeit(zeit(0, 12, 0), zone: utc), "11:00")
    }

    // MARK: Seiten, Pfad, Antwort

    func testZusammenHaengtAelteresAnUndLaesstDoppelteWeg() {
        let alt = [eintrag(3, 300), eintrag(2, 200)]
        let neu = [eintrag(2, 200), eintrag(1, 100)]
        XCTAssertEqual(VerlaufRechnung.zusammen(alt, neu).map(\.id), [3, 2, 1])
    }

    func testPfadWieInDerWebApp() {
        XCTAssertEqual(VerlaufRechnung.pfad(firma: "nordlicht"), "/api/firmen/nordlicht?bereich=verlauf&anzahl=30")
        XCTAssertEqual(VerlaufRechnung.pfad(firma: "nordlicht", vor: 1_765_000_000_000), "/api/firmen/nordlicht?bereich=verlauf&anzahl=30&vor=1765000000000")
        XCTAssertEqual(VerlaufRechnung.pfad(firma: "a b/c"), "/api/firmen/a%20b%2Fc?bereich=verlauf&anzahl=30")
    }

    func testAntwortDesServersWirdGelesen() throws {
        let json = """
        {"eintraege":[{"id":9,"zeit":1765000000000,"wer":"Mia Hofer","werArt":"person","werId":"p1","text":"Termin angelegt","bereich":"kalender"}],"weiter":1764999000000}
        """
        let antwort = try VerlaufRechnung.lies(Data(json.utf8))
        XCTAssertEqual(antwort.eintraege.count, 1)
        XCTAssertEqual(antwort.eintraege[0].wer, "Mia Hofer")
        XCTAssertEqual(antwort.weiter, 1_764_999_000_000)
        let ende = try VerlaufRechnung.lies(Data("{\"eintraege\":[],\"weiter\":null}".utf8))
        XCTAssertEqual(ende.eintraege, [])
        XCTAssertNil(ende.weiter)
    }

    func testSymbolJeBereichUndUnbekannt() {
        XCTAssertEqual(VerlaufRechnung.symbol("ziele"), "flag")
        XCTAssertEqual(VerlaufRechnung.symbol("zeit"), "clock")
        XCTAssertEqual(VerlaufRechnung.symbol("etwas_neues"), "pencil")
    }
}
