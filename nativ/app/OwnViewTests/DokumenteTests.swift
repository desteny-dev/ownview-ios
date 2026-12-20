import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import OwnView

/// Auftrag D4: die Seite Dokumente. Lesen der Beispiel-Dateien (Vertrag `dokumente.schema.json`), Filter und Größen wie beim
/// Server, die Beispiel-Welt (Hochladen, Umbenennen, Art ändern, Buchung, Löschen mit Rückgängig) und die Anfragen an einen
/// nachgestellten Server (`NachgestellterServer` aus SitzungTests: Bearer, X-Zeitzone, multipart mit `kennung`).
/// Läuft am PC unter Linux-Swift: `node nativ/werkzeug/swift_sitzung.mjs --dokumente`. Jede Test-Funktion ist async.
@MainActor
final class DokumenteTests: XCTestCase {
    private let server = URL(string: "https://server.invalid")!
    private let weg = "/api/app/v1/firmen/baeckerei/dokumente"

    override func setUp() async throws {
        NachgestellterServer.zuruecksetzen()
        if BeispielDaten.ort("firmen") == nil {
            BeispielDaten.ordnerFuerTests = Self.beispielOrdner()
        }
        XCTAssertNotNil(BeispielDaten.ort("dokumente__voll"), "Beispiel-Dateien nicht gefunden")
    }

    // MARK: - Hilfen

    private static func beispielOrdner() -> URL? {
        if let von = ProcessInfo.processInfo.environment["BEISPIELE_ORDNER"] { return URL(fileURLWithPath: von) }
        var ort = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        for _ in 0..<6 {
            for teil in ["vertrag/beispiele", "nativ/vertrag/beispiele"] {
                let kandidat = ort.appendingPathComponent(teil)
                if FileManager.default.fileExists(atPath: kandidat.appendingPathComponent("firmen.json").path) {
                    return kandidat
                }
            }
            ort = ort.deletingLastPathComponent()
        }
        return nil
    }

    private func text(_ name: String) throws -> String {
        let ort = try XCTUnwrap(BeispielDaten.ort(name), "Beispiel-Datei fehlt: \(name)")
        return String(decoding: try Data(contentsOf: ort), as: UTF8.self)
    }

    private func ansicht(_ name: String) throws -> DokumenteAnsicht {
        try JSONDecoder().decode(DokumenteAnsicht.self, from: Data(text(name).utf8))
    }

    private func sitzung() -> SitzungsZustand {
        let dienst = AnmeldeDienst(basis: server, sitzung: AnmeldeDienst.neueSitzung(protokolle: [NachgestellterServer.self]))
        let speicher = SpeicherImSpeicher(GespeicherteSitzung(token: "test.token", email: "lena@beispiel.at"))
        return SitzungsZustand(dienst: dienst, speicher: speicher)
    }

    /// Ein kleines PDF (nur der Anfang zählt für die Art).
    private let pdf = Data("%PDF-1.4\n% erfunden\n%%EOF\n".utf8)
    private let png = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 0x0D])

    // MARK: - Vertrag

    func testBeispieleLesenSichNachVertrag() async throws {
        let voll = try ansicht("dokumente__voll")
        XCTAssertFalse(voll.leer)
        XCTAssertEqual(voll.dokumente.map(\.name), ["Rechnung Mehl", "Beleg Bürobedarf", "Mietvertrag Filiale"])
        XCTAssertEqual(voll.hauptbox.unter.gezeigt, "3 Dokumente · 469 KB")
        let mehl = try XCTUnwrap(voll.dokumente.first)
        XCTAssertEqual(mehl.buchung?.titel, "Mehl")
        XCTAssertEqual(mehl.buchung?.zeile, "Mehl · 4. Dez. · " + (mehl.buchung?.betrag.gezeigt ?? "-"))
        XCTAssertEqual(mehl.buchung?.kurz, "Mehl · " + (mehl.buchung?.betrag.gezeigt ?? "-"))
        XCTAssertTrue(mehl.buchung?.betrag.gezeigt?.hasPrefix("−310,00") == true)
        XCTAssertEqual(mehl.unterzeile, "Rechnung · 10. Dez. · 86 KB")
        XCTAssertNil(voll.dokumente[1].buchung, "der Beleg hängt an keiner Buchung")
        XCTAssertEqual(voll.dokumente[2].dokumentArt, .vertrag)

        let gefiltert = try ansicht("dokumente__gefiltert")
        XCTAssertEqual(gefiltert.art, "rechnung")
        XCTAssertEqual(gefiltert.dokumente.count, 1)
        XCTAssertEqual(gefiltert.hauptbox.unter.gezeigt, "1 Dokument · 86 KB")

        let leer = try ansicht("dokumente__leer")
        XCTAssertTrue(leer.leer)
        XCTAssertTrue(leer.dokumente.isEmpty)
        XCTAssertTrue(leer.hauptbox.zahl.istLeer)
    }

    /// Die Beispiel-Welt rechnet wie der Server: aus „voll“ wird mit Filter Rechnungen genau „gefiltert“.
    func testRechnungWieDerServer() async throws {
        let voll = try ansicht("dokumente__voll")
        XCTAssertEqual(DokumenteRechnung.ansicht(voll, art: .alle, zeitraum: .alle), voll)
        let gefiltert = DokumenteRechnung.ansicht(voll, art: .rechnung, zeitraum: .alle)
        let erwartet = try ansicht("dokumente__gefiltert")
        XCTAssertEqual(gefiltert.dokumente, erwartet.dokumente)
        XCTAssertEqual(gefiltert.hauptbox, erwartet.hauptbox)
        XCTAssertEqual(gefiltert.filter, erwartet.filter)
        XCTAssertEqual(gefiltert.name, erwartet.name)

        let woche = DokumenteRechnung.ansicht(voll, art: .alle, zeitraum: .woche)
        XCTAssertEqual(woche.von, "2026-12-07")
        XCTAssertEqual(woche.bis, "2026-12-13")
        XCTAssertEqual(woche.name, "Woche 50")
        XCTAssertEqual(woche.dokumente.count, 3)
        let monat = DokumenteRechnung.ansicht(voll, art: .vertrag, zeitraum: .monat)
        XCTAssertEqual(monat.name, "Dezember 2026")
        XCTAssertEqual(monat.dokumente.map(\.kennung), ["mietvertrag"])
        XCTAssertEqual(DokumenteRechnung.grenzen(.jahr, um: "2026-12-10")?.von, "2026-01-01")
        XCTAssertEqual(DokumenteRechnung.tagText("2026-03-05"), "5. März")
    }

    func testFilterWahlOhneLeeresSonstiges() async throws {
        let voll = try ansicht("dokumente__voll")
        XCTAssertEqual(DokumentFilterArt.angeboten(voll, gewaehlt: .alle).map(\.name), ["Alle", "Rechnungen", "Belege", "Verträge"])
        XCTAssertEqual(DokumentFilterArt.angeboten(voll, gewaehlt: .sonstiges).last, .sonstiges)
        XCTAssertEqual(DokumentZeitraum.allCases.map(\.name), ["Immer", "Woche", "Monat", "Jahr"])
    }

    func testGroessenUndArten() async throws {
        XCTAssertEqual(DokumenteRegel.groesseText(193), "193 Byte")
        XCTAssertEqual(DokumenteRegel.groesseText(999), "999 Byte")
        XCTAssertEqual(DokumenteRegel.groesseText(1000), "1 KB")
        XCTAssertEqual(DokumenteRegel.groesseText(340_400), "340 KB")
        XCTAssertEqual(DokumenteRegel.groesseText(1_234_567), "1,2 MB")
        XCTAssertEqual(DokumenteRegel.groesseText(20_000_000), "20 MB")
        XCTAssertEqual(DokumenteRegel.anzahlText(1), "1 Dokument")
        XCTAssertEqual(DokumenteRegel.anzahlText(2), "2 Dokumente")

        XCTAssertEqual(DokumenteRegel.typ(pdf), "pdf")
        XCTAssertEqual(DokumenteRegel.typ(png), "png")
        XCTAssertEqual(DokumenteRegel.typ(Data([0xFF, 0xD8, 0xFF, 0xE0])), "jpeg")
        XCTAssertEqual(DokumenteRegel.typ(Data([0, 0, 0, 0x18] + Array("ftypheic".utf8))), "heic")
        XCTAssertNil(DokumenteRegel.typ(Data("hallo".utf8)))
        XCTAssertNotNil(DokumenteRegel.pruefe(Data("hallo".utf8)), "falsche Art")
        XCTAssertNotNil(DokumenteRegel.pruefe(Data()), "leer")
        XCTAssertEqual(DokumenteRegel.pruefe(pdf + Data(count: DokumenteRegel.hoechstBytes)),
                       "Die Datei ist zu groß. Erlaubt sind höchstens 20 MB.")
        XCTAssertNil(DokumenteRegel.pruefe(pdf))

        XCTAssertEqual(DokumenteRegel.name(ausDatei: "Rechnung Mühle.pdf"), "Rechnung Mühle")
        XCTAssertEqual(DokumenteRegel.name(ausDatei: "  .pdf"), "Dokument")
        XCTAssertEqual(DokumenteRegel.bereinigt("  a \n b  "), "a b")
        XCTAssertEqual(DokumenteRegel.bereinigt(String(repeating: "x", count: 200)).count, 120)
    }

    func testWege() async throws {
        XCTAssertEqual(DokumenteWeg.liste(firma: "baeckerei", art: .alle, zeitraum: .alle), weg)
        XCTAssertEqual(DokumenteWeg.liste(firma: "baeckerei", art: .rechnung, zeitraum: .monat), weg + "?art=rechnung&zeitraum=monat")
        XCTAssertEqual(DokumenteWeg.datei(firma: "baeckerei", kennung: "mehl-rechnung"), weg + "/mehl-rechnung")
        XCTAssertEqual(DokumenteWeg.vorschau(firma: "baeckerei", kennung: "mehl-rechnung"), weg + "/mehl-rechnung/vorschau")
        XCTAssertEqual(DokumenteWeg.basis("a b"), "/api/app/v1/firmen/a%20b/dokumente")
    }

    func testInhaltBeimHochladen() async throws {
        let kennung = DokumentHochladen.neueKennung()
        XCTAssertNotNil(kennung.range(of: "^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", options: .regularExpression),
                        "kennung ist eine UUID wie der Server sie verlangt")
        let hochladen = DokumentHochladen(datei: pdf, dateiName: "Rechnung \"Mühle\".pdf", art: .rechnung, buchung: "a:e-8",
                                          kennung: kennung)
        XCTAssertEqual(hochladen.name, "Rechnung \"Mühle\"")
        let text = String(decoding: hochladen.koerper(grenze: "GRENZE"), as: UTF8.self)
        XCTAssertTrue(text.contains("Content-Disposition: form-data; name=\"datei\"; filename=\"Rechnung _M_hle_.pdf\"\r\nContent-Type: application/pdf\r\n\r\n%PDF-1.4"))
        XCTAssertTrue(text.contains("name=\"art\"\r\n\r\nrechnung\r\n"))
        XCTAssertTrue(text.contains("name=\"buchung\"\r\n\r\na:e-8\r\n"))
        XCTAssertTrue(text.contains("name=\"kennung\"\r\n\r\n\(kennung)\r\n"))
        XCTAssertTrue(text.hasSuffix("--GRENZE--\r\n"))
        XCTAssertFalse(text.contains("name=\"vorschau\""), "ohne Vorschaubild kein Feld")

        let mitVorschau = DokumentHochladen(datei: pdf, dateiName: "x.pdf", vorschau: png, art: .beleg)
        let zwei = String(decoding: mitVorschau.koerper(grenze: "G"), as: UTF8.self)
        XCTAssertTrue(zwei.contains("name=\"vorschau\"; filename=\"vorschau.png\"\r\nContent-Type: image/png"))
        XCTAssertFalse(zwei.contains("name=\"buchung\""))
        XCTAssertEqual(DokumentHochladen.inhaltsArt(grenze: "G"), "multipart/form-data; boundary=G")
    }

    func testAenderungAlsJSON() async throws {
        let schreiber = JSONEncoder()
        schreiber.outputFormatting = [.sortedKeys]
        func json(_ a: DokumentAenderung) throws -> String { String(decoding: try schreiber.encode(a), as: UTF8.self) }
        XCTAssertEqual(try json(.name(" Neu ")), #"{"aktion":"aendern","name":"Neu"}"#)
        XCTAssertEqual(try json(.art(.vertrag)), #"{"aktion":"aendern","art":"vertrag"}"#)
        XCTAssertEqual(try json(.buchung("a:e-8")), #"{"aktion":"aendern","buchung":"a:e-8"}"#)
        XCTAssertEqual(try json(.buchung(nil)), #"{"aktion":"aendern","buchung":null}"#, "null löst von der Buchung")
        XCTAssertEqual(try json(.loeschen), #"{"aktion":"loeschen"}"#)
        XCTAssertEqual(try json(.wiederherstellen), #"{"aktion":"wiederherstellen"}"#)
    }

    // MARK: - Beispiel-Welt

    func testBeispielWeltJeFirma() async throws {
        let quelle = DokumenteBeispiel()
        let baeckerei = DokumenteZustand(firma: "baeckerei", quelle: quelle)
        XCTAssertTrue(baeckerei.ansicht.istGeladen, "sofort da, ohne Warten")
        XCTAssertFalse(baeckerei.istLeer)
        XCTAssertEqual(baeckerei.ansicht.dokumente.count, 3)
        let online = DokumenteZustand(firma: "online", quelle: quelle)
        XCTAssertTrue(online.istLeer, "leere Firma: leere Hauptbox")
        let cafe = DokumenteZustand(firma: "cafe", quelle: quelle)
        XCTAssertEqual(cafe.gesperrt, DokumenteBeispiel.gesperrtSatz, "ohne Geld-Recht keine Dokumente")
        XCTAssertNotNil(try quelle.sofortDatei(firma: "baeckerei", kennung: "mehl-rechnung"))
        XCTAssertEqual(DokumenteRegel.typ(try quelle.sofortDatei(firma: "baeckerei", kennung: "mietvertrag")), "pdf")
        XCTAssertEqual(DokumenteRegel.typ(try quelle.sofortDatei(firma: "baeckerei", kennung: "beleg-buero")), "jpeg")
    }

    /// Auftrag D4B: die Büroklammer an der Buchung „Mehl“ (a:e-8) findet die Rechnung Mehl; eine Buchung ohne Dokument findet nichts.
    func testDokumentZurBuchung() async throws {
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteBeispiel())
        XCTAssertEqual(zustand.dokumente(zuBuchung: "a:e-8").map(\.kennung), ["mehl-rechnung"])
        XCTAssertTrue(zustand.dokumente(zuBuchung: "a:keine").isEmpty)
    }

    func testBeispielFilterHochladenAendernLoeschen() async throws {
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteBeispiel())
        await zustand.waehle(art: .rechnung)
        XCTAssertEqual(zustand.ansicht.dokumente.map(\.kennung), ["mehl-rechnung"])
        await zustand.waehle(art: .alle)

        // Hochladen aus der Buchung „Fahrtkosten“: die Buchung ist vorgewählt.
        let neu = DokumentHochladen(datei: pdf, dateiName: "Tankbeleg.pdf", art: .beleg, buchung: "a:e-1")
        let ergebnis1 = await zustand.hochladen(neu)
        let eintrag = try XCTUnwrap(ergebnis1)
        XCTAssertEqual(eintrag.name, "Tankbeleg")
        XCTAssertEqual(eintrag.buchung?.titel, "Fahrtkosten")
        XCTAssertEqual(zustand.ansicht.dokumente.first?.kennung, eintrag.kennung, "neu oben")
        XCTAssertEqual(zustand.ansicht.hauptbox.zahl.gezeigt, "4")
        // Dieselbe Kennung noch einmal: nichts doppelt.
        _ = await zustand.hochladen(neu)
        XCTAssertEqual(zustand.ansicht.dokumente.count, 4)

        // Falsche Art: ruhiger Satz, nichts hochgeladen.
        let ergebnis2 = await zustand.hochladen(DokumentHochladen(datei: Data("text".utf8), dateiName: "a.txt", art: .beleg))
        XCTAssertNil(ergebnis2)
        XCTAssertEqual(zustand.hinweis, "Diese Datei geht nicht. Erlaubt sind PDF, JPG, PNG und HEIC.")

        let ergebnis3 = await zustand.aendern(eintrag, .name("Tankbeleg Dezember"))
        let umbenannt = try XCTUnwrap(ergebnis3)
        XCTAssertEqual(umbenannt.name, "Tankbeleg Dezember")
        let ergebnis4 = await zustand.aendern(umbenannt, .art(.rechnung))
        let neueArt = try XCTUnwrap(ergebnis4)
        XCTAssertEqual(neueArt.artName, "Rechnung")
        let ergebnis5 = await zustand.aendern(neueArt, .buchung(nil))
        let geloest = try XCTUnwrap(ergebnis5)
        XCTAssertNil(geloest.buchung)
        let ergebnis6 = await zustand.aendern(geloest, .buchung("a:gibt-es-nicht"))
        XCTAssertNil(ergebnis6)

        // Löschen: weg, 5 s Rückgängig.
        let ergebnis7 = await zustand.loeschen(geloest)
        XCTAssertTrue(ergebnis7)
        XCTAssertFalse(zustand.ansicht.dokumente.contains { $0.kennung == geloest.kennung })
        XCTAssertNotNil(zustand.geloescht)
        await zustand.rueckgaengig()
        XCTAssertTrue(zustand.ansicht.dokumente.contains { $0.kennung == geloest.kennung }, "zurückgeholt")
        XCTAssertNil(zustand.geloescht)

        // Nach den 5 s: zu spät.
        let ergebnis8 = await zustand.loeschen(geloest)
        XCTAssertTrue(ergebnis8)
        zustand.uhr = { Date().addingTimeInterval(6) }
        zustand.rueckgaengigVorbei()
        XCTAssertNil(zustand.geloescht, "Rückgängig ist vorbei")
    }

    func testBeispielHoldingNurLesen() async throws {
        var firmen = BeispielDaten.firmen()
        let stelle = try XCTUnwrap(firmen.firmen.firstIndex { $0.kennung == "baeckerei" })
        firmen.firmen[stelle].nurLesen = true
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteBeispiel(firmen: firmen))
        XCTAssertEqual(zustand.ansicht.dokumente.count, 3, "lesen geht")
        let ergebnis9 = await zustand.hochladen(DokumentHochladen(datei: pdf, dateiName: "a.pdf", art: .beleg))
        XCTAssertNil(ergebnis9)
        XCTAssertEqual(zustand.hinweis, DokumenteBeispiel.nurLesenSatz)
    }

    // MARK: - Server (nachgestellt)

    func testNetzLaedtMitBearerUndFilter() async throws {
        NachgestellterServer.setze(weg, status: 200, inhalt: try text("dokumente__gefiltert"))
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung()))
        XCTAssertFalse(zustand.ansicht.istGeladen, "erst nach dem Laden")
        await zustand.waehle(art: .rechnung)
        XCTAssertEqual(zustand.ansicht.dokumente.count, 1)
        let anfrage = try XCTUnwrap(NachgestellterServer.gesehen.last)
        XCTAssertEqual(anfrage.methode, "GET")
        XCTAssertEqual(anfrage.abfrage, "art=rechnung")
        XCTAssertEqual(anfrage.kopf("authorization"), "Bearer test.token")
        XCTAssertNotNil(anfrage.kopf("x-zeitzone"))
        XCTAssertNil(anfrage.kopf("cookie"))
    }

    func testNetzHochladenMitKennung() async throws {
        let antwort = """
        {"kennung":"11111111-2222-4333-8444-555555555555","dokument":{"kennung":"neu-1","name":"Tankbeleg","art":"beleg","artName":"Beleg","typ":"pdf","datum":"2026-12-10","datumText":"10. Dez.","groesse":"27 Byte","bytes":27,"vorschau":false,"buchung":null},"ansicht":{}}
        """
        NachgestellterServer.setze(weg, status: 200, inhalt: antwort)
        let netz = DokumenteNetz(sitzung: sitzung())
        let hochladen = DokumentHochladen(datei: pdf, dateiName: "Tankbeleg.pdf", art: .beleg,
                                          kennung: "11111111-2222-4333-8444-555555555555")
        let eintrag = try await netz.hochladen(firma: "baeckerei", hochladen)
        XCTAssertEqual(eintrag.kennung, "neu-1")
        let anfrage = try XCTUnwrap(NachgestellterServer.gesehen.first { $0.methode == "POST" })
        XCTAssertEqual(anfrage.pfad, weg)
        XCTAssertTrue(anfrage.kopf("content-type")?.hasPrefix("multipart/form-data; boundary=ownview-") == true)
        XCTAssertEqual(anfrage.kopf("authorization"), "Bearer test.token")
        let inhalt = String(decoding: anfrage.inhalt, as: UTF8.self)
        XCTAssertTrue(inhalt.contains("name=\"kennung\"\r\n\r\n11111111-2222-4333-8444-555555555555\r\n"))
        XCTAssertTrue(inhalt.contains("%PDF-1.4"))
    }

    func testNetzAendernUndLoeschen() async throws {
        let pfad = weg + "/mehl-rechnung"
        let voll = try ansicht("dokumente__voll")
        let dokument = try XCTUnwrap(voll.dokumente.first)
        let eintragJSON = try text("dokumente__voll")
        let objekt = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(eintragJSON.utf8)) as? [String: Any])
        let erstes = try XCTUnwrap((objekt["dokumente"] as? [[String: Any]])?.first)
        let antwort = String(decoding: try JSONSerialization.data(withJSONObject: [
            "dokument": erstes, "aktion": "loeschen", "rueckgaengigBis": (Date().timeIntervalSince1970 + 5) * 1000,
        ]), as: UTF8.self)
        NachgestellterServer.setze(pfad, status: 200, inhalt: antwort)
        NachgestellterServer.setze(weg, status: 200, inhalt: eintragJSON)
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung()))
        await zustand.laden()
        let ergebnis10 = await zustand.loeschen(dokument)
        XCTAssertTrue(ergebnis10)
        XCTAssertNotNil(zustand.geloescht)
        let post = try XCTUnwrap(NachgestellterServer.gesehen.first { $0.methode == "POST" })
        XCTAssertEqual(post.pfad, pfad)
        XCTAssertEqual(String(decoding: post.inhalt, as: UTF8.self), #"{"aktion":"loeschen"}"#)
        XCTAssertEqual(post.kopf("content-type"), "application/json")
        await zustand.rueckgaengig()
        let letzte = NachgestellterServer.gesehen.filter { $0.methode == "POST" }.last
        XCTAssertEqual(letzte.map { String(decoding: $0.inhalt, as: UTF8.self) }, #"{"aktion":"wiederherstellen"}"#)
    }

    func testNetzGesperrtUndKeinNetz() async throws {
        NachgestellterServer.setze(weg, status: 403,
                                   inhalt: #"{"error":"Dokumente gibt es nur mit dem Recht auf Geld in dieser Firma.","grund":"kein-geld-recht"}"#)
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung()))
        await zustand.laden()
        XCTAssertEqual(zustand.gesperrt, "Dokumente gibt es nur mit dem Recht auf Geld in dieser Firma.")

        NachgestellterServer.zuruecksetzen()
        NachgestellterServer.setzeKeinNetz(weg)
        let ohne = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung()))
        await ohne.laden()
        XCTAssertEqual(ohne.hinweis, DokumenteFehler.keinNetz.text)
        XCTAssertNil(ohne.gesperrt)

        NachgestellterServer.zuruecksetzen()
        NachgestellterServer.setze(weg, status: 413, inhalt: #"{"error":"Die Datei ist zu groß. Erlaubt sind höchstens 20 MB.","grund":"zu-gross"}"#)
        let gross = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung()))
        let ergebnis11 = await gross.hochladen(DokumentHochladen(datei: pdf, dateiName: "a.pdf", art: .beleg))
        XCTAssertNil(ergebnis11)
        XCTAssertEqual(gross.hinweis, "Die Datei ist zu groß. Erlaubt sind höchstens 20 MB.")
    }

    func testNetzVorschauFehltIstStill() async throws {
        NachgestellterServer.setze(weg + "/beleg-buero/vorschau", status: 404,
                                   inhalt: #"{"error":"Zu diesem Dokument gibt es kein Vorschaubild.","grund":"keine-vorschau"}"#)
        let netz = DokumenteNetz(sitzung: sitzung())
        let vorschau = try await netz.vorschau(firma: "baeckerei", kennung: "beleg-buero")
        XCTAssertNil(vorschau)
    }

    func testNetzAbgelaufenFuehrtZurAnmeldung() async throws {
        NachgestellterServer.setze(weg, status: 401, inhalt: #"{"error":"Nicht angemeldet."}"#)
        let sitzung = sitzung()
        let zustand = DokumenteZustand(firma: "baeckerei", quelle: DokumenteNetz(sitzung: sitzung))
        await zustand.laden()
        XCTAssertNil(zustand.hinweis, "kein Satz: die Anmelde-Seite übernimmt")
        XCTAssertEqual(sitzung.phase, .anmelden)
    }
}
