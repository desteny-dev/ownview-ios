import XCTest
@testable import OwnView

/// Auftrag N8: die Rechnung hinter der Seite Kalender (Raster ab Montag, Schaltjahr, Zeitraum-Wechsel, Blättern) und was ein
/// leerer Tag zeigt (nichts, nie „0:00“). Die Beispiel-Welt ist erfunden: heute ist der 10.12.2026, Person anna.
@MainActor
final class KalenderTests: XCTestCase {

    private func tag(_ text: String) throws -> Kalendertag {
        try XCTUnwrap(Kalendertag(text: text), "Kein Datum: \(text)")
    }

    // MARK: Raster beginnt am Montag

    /// Der 1. Dezember 2026 ist ein Dienstag: ein leeres Feld (der Montag) steht davor, danach folgen 31 Tage.
    func testRasterBeginntAmMontag() throws {
        let felder = KalenderRechnung.rasterFelder(monatsStart: try tag("2026-12-01"))
        XCTAssertEqual(KalenderRechnung.vorlauf(monatsStart: try tag("2026-12-01")), 1)
        XCTAssertNil(felder[0])
        XCTAssertEqual(felder[1], try tag("2026-12-01"))
        XCTAssertEqual(felder.compactMap { $0 }.count, 31)
        XCTAssertEqual(felder.count % 7, 0, "Das Raster muss aus ganzen Wochen bestehen")
    }

    /// Der 1. Juni 2026 ist ein Montag: kein leeres Feld davor. Der 1. November 2026 ist ein Sonntag: sechs leere Felder.
    func testRasterMontagUndSonntagAlsErster() throws {
        XCTAssertEqual(KalenderRechnung.vorlauf(monatsStart: try tag("2026-06-01")), 0)
        XCTAssertEqual(try tag("2026-06-01").wochentag, 0)
        XCTAssertEqual(KalenderRechnung.vorlauf(monatsStart: try tag("2026-11-01")), 6)
        let juni = KalenderRechnung.rasterFelder(monatsStart: try tag("2026-06-01"))
        XCTAssertEqual(juni.first!, try tag("2026-06-01"))
    }

    /// Jeder Monat von 2024 bis 2030 ergibt ganze Wochen, beginnt am richtigen Wochentag und zählt alle Tage.
    func testRasterAllerMonateIstVollstaendig() throws {
        for jahr in 2024...2030 {
            for monat in 1...12 {
                let erster = Kalendertag(jahr: jahr, monat: monat, tag: 1)
                let felder = KalenderRechnung.rasterFelder(monatsStart: erster)
                XCTAssertEqual(felder.count % 7, 0, "\(jahr)-\(monat)")
                XCTAssertEqual(felder.compactMap { $0 }.count, Kalendertag.tageImMonat(jahr: jahr, monat: monat), "\(jahr)-\(monat)")
                XCTAssertEqual(felder.firstIndex { $0 != nil }, erster.wochentag, "\(jahr)-\(monat)")
            }
        }
    }

    // MARK: Schaltjahr

    func testSchaltjahr() {
        XCTAssertTrue(Kalendertag.istSchaltjahr(2028))
        XCTAssertTrue(Kalendertag.istSchaltjahr(2000))
        XCTAssertFalse(Kalendertag.istSchaltjahr(2100))
        XCTAssertFalse(Kalendertag.istSchaltjahr(2026))
        XCTAssertEqual(Kalendertag.tageImMonat(jahr: 2028, monat: 2), 29)
        XCTAssertEqual(Kalendertag.tageImMonat(jahr: 2100, monat: 2), 28)
        XCTAssertEqual(Kalendertag.tageImMonat(jahr: 2026, monat: 2), 28)
        XCTAssertEqual(Kalendertag.tageImMonat(jahr: 2026, monat: 12), 31)
        XCTAssertEqual(Kalendertag.tageImMonat(jahr: 2026, monat: 11), 30)
    }

    func testSchalttagStehtImRasterUndFolgtAufDenZweitenFebruarTag() throws {
        let felder = KalenderRechnung.rasterFelder(monatsStart: try tag("2028-02-01")).compactMap { $0 }
        XCTAssertEqual(felder.count, 29)
        XCTAssertEqual(felder.last, try tag("2028-02-29"))
        XCTAssertEqual(try tag("2028-02-28").plusTage(1), try tag("2028-02-29"))
        XCTAssertEqual(try tag("2028-02-29").plusTage(1), try tag("2028-03-01"))
        XCTAssertEqual(try tag("2026-02-28").plusTage(1), try tag("2026-03-01"))
    }

    func testDatumTextWirdNurFuerEchteTageAngenommen() {
        XCTAssertNil(Kalendertag(text: "2026-02-30"))
        XCTAssertNil(Kalendertag(text: "2026-13-01"))
        XCTAssertNil(Kalendertag(text: "2026-12"))
        XCTAssertNil(Kalendertag(text: ""))
        XCTAssertEqual(Kalendertag(text: "2028-02-29")?.text, "2028-02-29")
    }

    func testTageSeit1970UndWochentag() throws {
        let anfang = Kalendertag(jahr: 1970, monat: 1, tag: 1)
        XCTAssertEqual(anfang.tageSeit1970, 0)
        XCTAssertEqual(anfang.wochentag, 3, "Der 1.1.1970 war ein Donnerstag")
        XCTAssertEqual(try tag("2026-12-10").wochentag, 3, "Der 10.12.2026 ist ein Donnerstag (heute in der Beispiel-Welt)")
        for zahl in stride(from: -800, through: 30_000, by: 97) {
            XCTAssertEqual(Kalendertag(tageSeit1970: zahl).tageSeit1970, zahl)
        }
    }

    // MARK: Zeitraum-Wechsel

    /// Monat Dezember (heute liegt darin) → Woche: die Woche um heute ab Montag 7.12. → Jahr: 1.1.2026.
    func testZeitraumWechselUmHeute() throws {
        let heute = try tag("2026-12-10")
        let woche = KalenderRechnung.wechsle(von: .monat, start: try tag("2026-12-01"), heute: heute, zu: .woche)
        XCTAssertEqual(woche, try tag("2026-12-07"))
        XCTAssertEqual(woche.wochentag, 0, "Eine Woche beginnt am Montag")
        let jahr = KalenderRechnung.wechsle(von: .woche, start: woche, heute: heute, zu: .jahr)
        XCTAssertEqual(jahr, try tag("2026-01-01"))
        let monat = KalenderRechnung.wechsle(von: .jahr, start: jahr, heute: heute, zu: .monat)
        XCTAssertEqual(monat, try tag("2026-12-01"))
    }

    /// Liegt heute nicht im gezeigten Zeitraum, gilt der gezeigte: Jänner 2027 → Woche ab Montag 28.12.2026.
    func testZeitraumWechselOhneHeuteBleibtImGezeigtenZeitraum() throws {
        let heute = try tag("2026-12-10")
        let woche = KalenderRechnung.wechsle(von: .monat, start: try tag("2027-01-01"), heute: heute, zu: .woche)
        XCTAssertEqual(woche, try tag("2026-12-28"))
        let jahr = KalenderRechnung.wechsle(von: .monat, start: try tag("2027-03-01"), heute: heute, zu: .jahr)
        XCTAssertEqual(jahr, try tag("2027-01-01"))
    }

    func testZeitraumStartUndEnde() throws {
        XCTAssertEqual(KalenderRechnung.start(.woche, enthaelt: try tag("2026-12-13")), try tag("2026-12-07"), "Sonntag gehört zur Woche davor")
        XCTAssertEqual(KalenderRechnung.ende(.woche, start: try tag("2026-12-07")), try tag("2026-12-13"))
        XCTAssertEqual(KalenderRechnung.ende(.monat, start: try tag("2028-02-01")), try tag("2028-02-29"))
        XCTAssertEqual(KalenderRechnung.ende(.jahr, start: try tag("2026-01-01")), try tag("2026-12-31"))
    }

    // MARK: Blättern

    func testBlaetternUeberDieJahresgrenze() throws {
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-01-01"), zeitraum: .monat, um: -1), try tag("2025-12-01"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-12-01"), zeitraum: .monat, um: 1), try tag("2027-01-01"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-12-01"), zeitraum: .monat, um: 14), try tag("2028-02-01"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-12-01"), zeitraum: .monat, um: -12), try tag("2025-12-01"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-12-28"), zeitraum: .woche, um: 1), try tag("2027-01-04"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-12-07"), zeitraum: .woche, um: -1), try tag("2026-11-30"))
        XCTAssertEqual(KalenderRechnung.verschiebe(try tag("2026-01-01"), zeitraum: .jahr, um: -1), try tag("2025-01-01"))
    }

    // MARK: Leerer Tag zeigt nichts

    /// Ein Tag ohne erfasste Zeit gibt keinen Text; vor allem nie „0:00“.
    func testLeereZeitGibtKeinenText() {
        XCTAssertNil(KalenderRechnung.zeitText(.leer))
        XCTAssertNil(KalenderRechnung.zeitText(.unbekannt))
        XCTAssertNil(KalenderRechnung.zeitText(Wert(zustand: .wert, wert: 0, text: "0:00")))
        XCTAssertNil(KalenderRechnung.zeitText(Wert(zustand: .wert, wert: nil, text: "")))
        XCTAssertEqual(KalenderRechnung.zeitText(Wert(zustand: .wert, wert: 5400, text: "1:30")), "1:30")
    }

    /// In der Beispiel-Welt: Die Tage mit Zeit (4., 8., 9., 10.12.) haben eine Zeile; ein leerer Tag (1.12.) hat keine.
    func testLeererTagHatKeineZeile() throws {
        let monat = BeispielDaten.kalender("kalender__voll")
        let tage = try XCTUnwrap(monat.tage)
        XCTAssertEqual(tage.count, 31)
        let leer = try XCTUnwrap(tage.first { $0.datum == "2026-12-01" })
        XCTAssertTrue(TagesZeile.zeilen(leer).isEmpty)
        let mitZeit = try XCTUnwrap(tage.first { $0.datum == "2026-12-10" })
        XCTAssertEqual(TagesZeile.zeilen(mitZeit), [.zeit("1:30")])
        let termin = try XCTUnwrap(tage.first { $0.datum == "2026-12-11" })
        XCTAssertEqual(TagesZeile.zeilen(termin).count, 1)
        let frist = try XCTUnwrap(tage.first { $0.datum == "2026-12-15" })
        XCTAssertEqual(TagesZeile.zeilen(frist).count, 1)
        let mitInhalt = tage.filter { !TagesZeile.zeilen($0).isEmpty }.map(\.datum)
        XCTAssertEqual(mitInhalt, ["2026-12-04", "2026-12-08", "2026-12-09", "2026-12-10", "2026-12-11", "2026-12-13", "2026-12-14", "2026-12-15"])
    }

    /// Ein Zeitraum ohne Beispiel-Datei ist leer, hat aber die richtigen Tage und nirgends Zeit, Termin oder Frist.
    func testLeererMonatZeigtNichts() throws {
        let ansicht = BeispielDaten.kalender("kalender__voll", zeitraum: .monat, start: try tag("2027-01-01"))
        XCTAssertTrue(ansicht.istGeladen)
        XCTAssertEqual(ansicht.start, "2027-01-01")
        XCTAssertEqual(ansicht.zeitraumText, "Jänner 2027")
        let tage = try XCTUnwrap(ansicht.tage)
        XCTAssertEqual(tage.count, 31)
        XCTAssertTrue(tage.allSatisfy { TagesZeile.zeilen($0).isEmpty })
        XCTAssertTrue(tage.allSatisfy { KalenderRechnung.zeitText($0.zeit) == nil })
        XCTAssertFalse(tage.contains { $0.heute })
    }

    func testLeeresJahrHatZwoelfMonateOhneZeit() throws {
        let ansicht = BeispielDaten.kalender("kalender__voll", zeitraum: .jahr, start: try tag("2027-01-01"))
        let monate = try XCTUnwrap(ansicht.monate)
        XCTAssertEqual(monate.count, 12)
        XCTAssertNil(ansicht.tage)
        XCTAssertTrue(monate.allSatisfy { KalenderRechnung.zeitText($0.zeit) == nil })
        XCTAssertEqual(ansicht.zeitraumText, "2027")
    }

    // MARK: Zustand

    /// Die Pille wechselt den Zeitraum und lädt ihn: Woche ab 7.12., Jahr ab 1.1., zurück auf den Monat.
    func testPilleLaedtDenZeitraum() {
        let zustand = AppZustand()
        XCTAssertEqual(zustand.kalender.zeitraum, .monat)
        zustand.kalenderZeitraum = .woche
        XCTAssertEqual(zustand.kalender.zeitraum, .woche)
        XCTAssertEqual(zustand.kalender.start, "2026-12-07")
        XCTAssertEqual(zustand.kalender.tage?.count, 7)
        zustand.kalenderZeitraum = .jahr
        XCTAssertEqual(zustand.kalender.start, "2026-01-01")
        XCTAssertEqual(zustand.kalender.monate?.count, 12)
        zustand.kalenderZeitraum = .monat
        XCTAssertEqual(zustand.kalender.start, "2026-12-01")
        XCTAssertEqual(zustand.kalender.tage?.count, 31)
    }

    func testPfeileBlaettern() {
        let zustand = AppZustand()
        zustand.kalenderBlaettere(1)
        XCTAssertEqual(zustand.kalender.start, "2027-01-01")
        XCTAssertEqual(zustand.kalender.zeitraumText, "Jänner 2027")
        zustand.kalenderBlaettere(-2)
        XCTAssertEqual(zustand.kalender.start, "2026-11-01")
        XCTAssertEqual(zustand.kalender.zeitraumText, "November")
    }

    /// Ein Tipp auf eine Monats-Kachel im Jahr öffnet den Monat.
    func testJahrKachelOeffnetDenMonat() throws {
        let zustand = AppZustand()
        zustand.kalenderZeitraum = .jahr
        zustand.kalenderZeige(.monat, start: Kalendertag(jahr: 2026, monat: 12, tag: 1))
        XCTAssertEqual(zustand.kalenderZeitraum, .monat)
        XCTAssertEqual(zustand.kalender.start, "2026-12-01")
    }

    /// Ein Tipp auf einen Termin öffnet die Seite „Termin“ im Pfad des Kalender-Tabs.
    func testTerminOeffnetDieSeite() {
        let zustand = AppZustand()
        zustand.tab = .kalender
        zustand.oeffneTermin(datum: "2026-12-11", kennung: "mehl-lieferung")
        XCTAssertEqual(zustand.pfadKalender, [.termin])
        XCTAssertEqual(zustand.terminDatum, "2026-12-11")
    }

    func testTerminWirdInDerAntwortGefunden() throws {
        let zustand = AppZustand()
        let tage = try XCTUnwrap(zustand.kalender.tage)
        let gefunden = tage.first { $0.datum == "2026-12-11" }?.termine.first
        XCTAssertEqual(gefunden?.titel, "Mehl-Lieferung")
    }
}
