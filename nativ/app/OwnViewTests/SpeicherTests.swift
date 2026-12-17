import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import OwnView

/// Auftrag N7: Netz und Speicher gegen einen nachgestellten Server (`NachgestellterServer` aus SitzungTests, kein echtes Konto,
/// nur die erfundenen Beispiel-Dateien aus `nativ/vertrag/beispiele`). Läuft am Mac im Ziel OwnViewTests und am PC unter
/// Linux-Swift (`nativ/werkzeug/swift_sitzung.mjs`, Gegenprobe `--gegenprobe-tab`).
@MainActor
final class SpeicherTests: XCTestCase {
    private let server = URL(string: "https://server.invalid")!
    private let arten = ["start", "kalender", "ziele", "geld", "team"]

    override func setUp() async throws {
        NachgestellterServer.zuruecksetzen()
        // Unter Linux gibt es kein App-Paket: die Beispiel-Dateien liegen neben den Tests (vom Skript kopiert) oder im Repo.
        if BeispielDaten.ort("firmen") == nil {
            BeispielDaten.ordnerFuerTests = Self.beispielOrdner()
        }
        XCTAssertNotNil(BeispielDaten.ort("firmen"), "Beispiel-Dateien nicht gefunden")
    }

    // MARK: - Hilfen

    private static func beispielOrdner() -> URL? {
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

    private func sitzung(token: String? = "test.token") -> SitzungsZustand {
        let dienst = AnmeldeDienst(basis: server, sitzung: AnmeldeDienst.neueSitzung(protokolle: [NachgestellterServer.self]))
        let speicher = SpeicherImSpeicher(token.map { GespeicherteSitzung(token: $0, email: "lena@beispiel.at") })
        return SitzungsZustand(dienst: dienst, speicher: speicher)
    }

    private func pfad(_ firma: String, _ art: String) -> String {
        "/api/app/v1/firmen/\(firma)/\(art)"
    }

    /// Der Server kennt Nordlicht Games (voll) und Sonnwend (leer), dieselbe erfundene Welt wie die Beispiel-Dateien.
    private func stelleWelt() throws {
        NachgestellterServer.setze("/api/app/v1/firmen", status: 200, inhalt: try text("firmen"))
        for art in arten {
            NachgestellterServer.setze(pfad("nordlicht", art), status: 200, inhalt: try text("\(art)__voll"))
            NachgestellterServer.setze(pfad("sonnwend", art), status: 200, inhalt: try text("\(art)__leer"))
        }
    }

    private func ohneNetz() {
        NachgestellterServer.zuruecksetzen()
        NachgestellterServer.setzeKeinNetz("/api/app/v1/firmen")
        NachgestellterServer.setzeKeinNetz("/api/app/v1/aktion")
        for firma in ["nordlicht", "sonnwend", "lichtung", "werkstatt", "nordlicht-holding"] {
            for art in arten {
                NachgestellterServer.setzeKeinNetz(pfad(firma, art))
            }
        }
    }

    /// Ein Zustand mit Server und Ablage, nach dem ersten Abruf.
    private func geladen(sitzung: SitzungsZustand? = nil, ablage: any SpeicherAblage = SpeicherFluechtig()) async throws -> AppZustand {
        try stelleWelt()
        let zustand = AppZustand(quelle: AbrufNetz(sitzung: sitzung ?? self.sitzung()), ablage: ablage)
        await zustand.aktualisieren()
        await zustand.abrufFertig()
        XCTAssertEqual(zustand.firmaKennung, "nordlicht")
        XCTAssertNotEqual(zustand.start, .laedt, "Start nach dem ersten Abruf noch leer")
        return zustand
    }

    private var abrufe: [NachgestellterServer.Gesehen] {
        NachgestellterServer.gesehen
    }

    /// Alle `Wert`e einer Ansicht (über Mirror, auch in Listen und Unter-Typen).
    private func werte(_ ding: Any) -> [Wert] {
        if let wert = ding as? Wert {
            return [wert]
        }
        // Auch Felder, die nur den Zustand tragen (z. B. „Heute machbar“).
        if let zustand = ding as? Wert.Zustand {
            return [Wert(zustand: zustand, wert: nil, text: nil)]
        }
        return Mirror(reflecting: ding).children.flatMap { werte($0.value) }
    }

    private func alleWerte(_ zustand: AppZustand) -> [Wert] {
        werte(zustand.start) + werte(zustand.kalender) + werte(zustand.ziele) + werte(zustand.geld) + werte(zustand.team)
    }

    private func tempOrdner() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ownview_n7_\(UUID().uuidString)", isDirectory: true)
    }

    // MARK: - Tab-Wechsel

    /// Ein Speicher je Firma für alle Tabs: ein Tab-Wechsel ruft nichts ab und ändert nichts.
    func testTabWechselRuftNichtsAb() async throws {
        let zustand = try await geladen()
        let vorher = abrufe.count
        let start = zustand.start
        let kalender = zustand.kalender
        for tab in [Bereich.kalender, .ziele, .geld, .start, .geld, .kalender, .start] {
            zustand.tab = tab
            await Task.yield()
        }
        await zustand.abrufFertig()
        try await Task.sleep(nanoseconds: 300_000_000)
        let danach = abrufe.dropFirst(vorher).map { "\($0.methode) \($0.pfad)" }
        XCTAssertEqual(danach, [], "Tab-Wechsel hat abgerufen: \(danach)")
        XCTAssertEqual(zustand.start, start)
        XCTAssertEqual(zustand.kalender, kalender)
    }

    // MARK: - Aktion

    /// Nach `zeit-stoppen` kommen genau die Ansichten aus `geaendert`: Start kommt mit der Antwort, Kalender und Team werden
    /// geholt; Ziele, Geld und die Firmen-Liste nicht.
    func testNachZeitStoppenNurDieAnsichtenAusGeaendert() async throws {
        let zustand = try await geladen()
        zustand.firmaKennung = "sonnwend"
        await zustand.abrufFertig()
        let antwort = try text("aktion__zeit_stoppen")
        NachgestellterServer.setze("/api/app/v1/aktion", status: 200, inhalt: antwort)
        let vorher = abrufe.count

        let ergebnis = try await zustand.aktion("zeit-stoppen")
        await zustand.abrufFertig()

        let neu = Array(abrufe.dropFirst(vorher))
        let posts = neu.filter { $0.methode == "POST" }
        XCTAssertEqual(posts.map(\.pfad), ["/api/app/v1/aktion"])
        let inhalt = try XCTUnwrap(posts.first.flatMap { try? JSONSerialization.jsonObject(with: $0.inhalt) as? [String: Any] })
        XCTAssertEqual(inhalt["firma"] as? String, "sonnwend")
        XCTAssertEqual(inhalt["aktion"] as? String, "zeit-stoppen")

        let geholt = Set(neu.filter { $0.methode == "GET" }.map(\.pfad))
        XCTAssertEqual(geholt, [pfad("sonnwend", "kalender"), pfad("sonnwend", "team")],
                       "Nach zeit-stoppen nur Kalender und Team holen (Start kam mit)")
        XCTAssertEqual(neu.filter { $0.methode == "GET" }.count, 2, "Jede Ansicht genau einmal")
        XCTAssertEqual(ergebnis.geaendert, [.start, .kalender, .team])

        // Die mitgelieferte Start-Ansicht gilt.
        let objekt = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(antwort.utf8)) as? [String: Any])
        let ansicht = try XCTUnwrap(objekt["ansicht"] as? [String: Any])
        let mitgeliefert = try JSONDecoder().decode(StartAnsicht.self, from: JSONSerialization.data(withJSONObject: ansicht["daten"]!))
        XCTAssertEqual(zustand.start, mitgeliefert)
    }

    /// Eine Pille holt genau ihre Ansicht mit ihrer Einstellung (und nichts anderes).
    func testPilleHoltNurIhreAnsicht() async throws {
        let zustand = try await geladen()
        let vorher = abrufe.count
        zustand.zeitraum = .jahr
        await zustand.abrufFertig()
        let neu = Array(abrufe.dropFirst(vorher))
        XCTAssertEqual(neu.map(\.pfad), [pfad("nordlicht", "geld")])
        XCTAssertEqual(neu.first?.abfrage, "zeitraum=jahr")
    }

    /// Der Personen-Filter auf Ziele holt die Ziele der Person; bis sie da sind, sind die Werte unbekannt, die Pillen bleiben.
    func testPersonenFilterHoltDieZieleDerPerson() async throws {
        let zustand = try await geladen()
        let pillen = zustand.ziele.filter
        let person = try XCTUnwrap(pillen.personen.first?.ansicht.kennung)
        let vorher = abrufe.count
        zustand.zielePerson = person
        XCTAssertEqual(zustand.ziele.hauptbox, ZieleAnsicht.laedt.hauptbox)
        XCTAssertEqual(zustand.ziele.filter, pillen, "Die Personen-Pillen sind verschwunden")
        await zustand.abrufFertig()
        let neu = Array(abrufe.dropFirst(vorher))
        XCTAssertEqual(neu.map(\.pfad), [pfad("nordlicht", "ziele")])
        XCTAssertEqual(neu.first?.abfrage, "person=\(person)")
    }

    // MARK: - Drei Zustände

    /// Vor der ersten Antwort ist alles unbekannt (graue Platzhalter), nie leer; ohne Netz bleibt es unbekannt; was der Server
    /// als unbekannt schickt, bleibt unbekannt.
    func testUnbekanntWirdNieAlsLeerGezeigt() async throws {
        ohneNetz()
        let zustand = AppZustand(quelle: AbrufNetz(sitzung: sitzung()), ablage: SpeicherFluechtig())
        XCTAssertEqual(zustand.start, .laedt)
        XCTAssertEqual(zustand.ziele, .laedt)
        XCTAssertFalse(alleWerte(zustand).isEmpty)
        XCTAssertTrue(alleWerte(zustand).allSatisfy(\.istUnbekannt), "Vor der ersten Antwort ist nicht alles unbekannt")

        await zustand.aktualisieren()
        await zustand.abrufFertig()
        XCTAssertTrue(zustand.keineVerbindung)
        XCTAssertTrue(alleWerte(zustand).allSatisfy(\.istUnbekannt), "Ohne Netz wurde aus unbekannt etwas anderes")

        // Der Server schickt Start mit lauter unbekannten Werten: die App macht daraus nicht leer.
        try stelleWelt()
        let roh = try JSONSerialization.jsonObject(with: Data(try text("start__voll").utf8))
        let unbekannt = try JSONSerialization.data(withJSONObject: Self.allesUnbekannt(roh))
        NachgestellterServer.setze(pfad("nordlicht", "start"), status: 200, inhalt: String(decoding: unbekannt, as: UTF8.self))
        await zustand.aktualisieren()
        await zustand.abrufFertig()
        XCTAssertFalse(zustand.keineVerbindung)
        XCTAssertNotEqual(zustand.start, .laedt, "Start mit unbekannten Werten wurde nicht übernommen")
        XCTAssertEqual(zustand.start.uebersicht, try JSONDecoder().decode(StartAnsicht.self, from: unbekannt).uebersicht)
        let start = werte(zustand.start)
        XCTAssertFalse(start.isEmpty)
        XCTAssertTrue(start.allSatisfy(\.istUnbekannt), "Unbekannt vom Server wurde als etwas anderes gezeigt")
        XCTAssertFalse(start.contains(where: \.istLeer))
        // Die anderen Ansichten haben jetzt Werte.
        XCTAssertNotEqual(zustand.geld, .laedt)
    }

    /// Setzt in jedem Objekt mit „zustand“ den Zustand auf „unbekannt“ (Zahl und Text bleiben stehen: die App darf sie
    /// trotzdem nicht zeigen).
    nonisolated private static func allesUnbekannt(_ ding: Any) -> Any {
        if let objekt = ding as? [String: Any] {
            var neu = objekt.mapValues { allesUnbekannt($0) }
            if objekt["zustand"] is String {
                neu["zustand"] = "unbekannt"
            }
            return neu
        }
        if let liste = ding as? [Any] {
            return liste.map { allesUnbekannt($0) }
        }
        return ding
    }

    // MARK: - Letzter Stand auf dem Gerät

    /// Nach einem Neustart ohne Netz ist der letzte Stand sofort da (auch der anderer Firmen), dazu ruhig „Keine Verbindung“.
    func testNachNeustartOhneNetzIstDerLetzteStandDa() async throws {
        let ordner = tempOrdner()
        defer { try? FileManager.default.removeItem(at: ordner) }
        let erster = try await geladen(ablage: SpeicherDateiAblage(ordner: ordner))
        erster.firmaKennung = "sonnwend"
        await erster.abrufFertig()
        let sonnwendStart = erster.start
        erster.firmaKennung = "nordlicht"
        await erster.abrufFertig()

        ohneNetz()
        let zweiter = AppZustand(quelle: AbrufNetz(sitzung: sitzung()), ablage: SpeicherDateiAblage(ordner: ordner))
        // Sofort, vor jedem Abruf:
        XCTAssertEqual(zweiter.firmen, erster.firmen)
        XCTAssertEqual(zweiter.firmaKennung, "nordlicht")
        XCTAssertEqual(zweiter.start, erster.start)
        XCTAssertEqual(zweiter.kalender, erster.kalender)
        XCTAssertEqual(zweiter.ziele, erster.ziele)
        XCTAssertEqual(zweiter.geld, erster.geld)
        XCTAssertEqual(zweiter.team, erster.team)
        XCTAssertFalse(zweiter.keineVerbindung)

        await zweiter.aktualisieren()
        await zweiter.abrufFertig()
        XCTAssertTrue(zweiter.keineVerbindung, "Ohne Netz fehlt der Hinweis")
        XCTAssertEqual(zweiter.start, erster.start, "Ohne Netz ist der letzte Stand weg")
        XCTAssertEqual(zweiter.team, erster.team)

        zweiter.firmaKennung = "sonnwend"
        XCTAssertEqual(zweiter.start, sonnwendStart, "Firmenwechsel zeigt den gespeicherten Stand nicht sofort")
        await zweiter.abrufFertig()
        XCTAssertEqual(zweiter.start, sonnwendStart)
    }

    /// Firmenwechsel im Firmen-Blatt: der gespeicherte Stand der Firma steht sofort da; ohne Stand graue Platzhalter.
    func testFirmenwechselZeigtGespeichertenStandSofort() async throws {
        let zustand = try await geladen()
        let nordlicht = zustand.start
        zustand.firmaKennung = "sonnwend"
        await zustand.abrufFertig()
        let sonnwend = zustand.start
        XCTAssertNotEqual(sonnwend, nordlicht)

        ohneNetz()
        zustand.firmaKennung = "nordlicht"
        XCTAssertEqual(zustand.start, nordlicht, "Nicht sofort der gespeicherte Stand")
        zustand.firmaKennung = "lichtung"
        XCTAssertEqual(zustand.start, .laedt, "Ohne gespeicherten Stand: lädt (unbekannt)")
        XCTAssertTrue(alleWerte(zustand).allSatisfy(\.istUnbekannt))
        await zustand.abrufFertig()
        XCTAssertEqual(zustand.start, .laedt)
    }

    // MARK: - Sitzung

    /// 401 beim Abruf: die Anmelde-Seite liegt über der App, das Token ist weg, die Daten bleiben stehen.
    func test401FuehrtZurAnmeldeSeite() async throws {
        let sitzung = sitzung()
        let zustand = try await geladen(sitzung: sitzung)
        let start = zustand.start
        XCTAssertEqual(sitzung.phase, .angemeldet)

        NachgestellterServer.setze("/api/app/v1/firmen", status: 401, inhalt: #"{"error":"Nicht angemeldet."}"#)
        await zustand.aktualisieren()
        await zustand.abrufFertig()
        XCTAssertEqual(sitzung.phase, .anmelden)
        XCTAssertNil(sitzung.token)
        XCTAssertTrue(sitzung.appDa, "Die App bleibt unter der Anmelde-Seite stehen")
        XCTAssertEqual(zustand.start, start)
        XCTAssertFalse(zustand.keineVerbindung)
    }

    /// 401 bei einer Ansicht (Firmen-Liste noch gültig) führt ebenso zur Anmelde-Seite.
    func test401BeiEinerAnsicht() async throws {
        let sitzung = sitzung()
        let zustand = try await geladen(sitzung: sitzung)
        zustand.zeitraum = .woche
        NachgestellterServer.setze(pfad("nordlicht", "geld"), status: 401, inhalt: "{}")
        await zustand.abrufFertig()
        XCTAssertEqual(sitzung.phase, .anmelden)
    }

    /// Abmelden, Konto gelöscht, anderes Konto: der gespeicherte Stand ist weg, der neue Zustand beginnt mit „lädt“.
    func testFrischerZustandLeertDenSpeicher() async throws {
        let ordner = tempOrdner()
        defer { try? FileManager.default.removeItem(at: ordner) }
        let ablage = SpeicherDateiAblage(ordner: ordner)
        let alt = try await geladen(ablage: ablage)
        XCTAssertNotNil(ablage.lies(SpeicherName.firmen))
        XCTAssertNotNil(ablage.lies(SpeicherName.ansicht(firma: "nordlicht", art: .start)))

        let neu = alt.frisch()
        XCTAssertNil(ablage.lies(SpeicherName.firmen))
        XCTAssertNil(ablage.lies(SpeicherName.ansicht(firma: "nordlicht", art: .start)))
        XCTAssertTrue(neu.firmen.firmen.isEmpty)
        XCTAssertEqual(neu.start, .laedt)

        // Der alte Zustand schreibt nichts mehr hinein.
        await alt.aktualisieren()
        await alt.abrufFertig()
        XCTAssertNil(ablage.lies(SpeicherName.firmen))
    }

    // MARK: - Takt

    /// Abruf sofort und dann alle 15 Sekunden.
    func testTaktHoltAlle15Sekunden() async throws {
        try stelleWelt()
        let zustand = AppZustand(quelle: AbrufNetz(sitzung: sitzung()), ablage: SpeicherFluechtig())
        let protokoll = AbrufSchlafProtokoll()
        zustand.schlafen = { sekunden in
            if protokoll.merke(sekunden) >= 3 {
                throw CancellationError()
            }
        }
        await zustand.abrufTakt()
        XCTAssertEqual(protokoll.sekunden, [15, 15, 15])
        XCTAssertEqual(abrufe.filter { $0.pfad == "/api/app/v1/firmen" }.count, 3)
        XCTAssertEqual(abrufe.filter { $0.pfad == pfad("nordlicht", "start") }.count, 3)
    }

    // MARK: - Beispiel-Dateien

    /// Ohne Sitzung (Vorführung, Katalog, Tests) läuft alles durch denselben Speicher, nur mit den Dateien als Quelle:
    /// sofort da, kein Netz, kein Takt.
    func testBeispieleLaufenDurchDenselbenSpeicher() async throws {
        let zustand = AppZustand()
        XCTAssertTrue(zustand.quelle is AbrufBeispiele)
        XCTAssertEqual(zustand.firmaKennung, "nordlicht")
        XCTAssertEqual(zustand.start, BeispielDaten.start("start__voll"))
        XCTAssertEqual(zustand.team, BeispielDaten.team("team__voll"))
        zustand.firmaKennung = "sonnwend"
        XCTAssertEqual(zustand.start, BeispielDaten.start("start__leer"))
        zustand.tab = .geld
        await zustand.abrufTakt()
        await zustand.aktualisieren()
        XCTAssertEqual(zustand.geld, BeispielDaten.geld("geld__leer"))
        XCTAssertTrue(abrufe.isEmpty, "Beispiel-Quelle hat das Netz gefragt")
    }

    /// Pfade beim Server: Einstellungen sortiert und sicher kodiert.
    func testAnfragePfad() async {
        XCTAssertEqual(AbrufAnfrage(firma: "nordlicht", art: .start).pfad, "/api/app/v1/firmen/nordlicht/start")
        XCTAssertEqual(AbrufAnfrage(firma: "nordlicht", art: .kalender, werte: ["zeitraum": "woche", "start": "2026-12-07"]).pfad,
                       "/api/app/v1/firmen/nordlicht/kalender?start=2026-12-07&zeitraum=woche")
        XCTAssertEqual(AbrufAnfrage(firma: "a/b", art: .ziele, werte: ["person": "x y"]).pfad,
                       "/api/app/v1/firmen/a%2Fb/ziele?person=x%20y")
        XCTAssertEqual(SpeicherName.ansicht(firma: "../x", art: .geld), "firma__2e_2e_2fx_geld")
    }
}

/// Merkt sich, wie lange der Takt warten wollte.
final class AbrufSchlafProtokoll: @unchecked Sendable {
    private let schloss = NSLock()
    private var liste: [Double] = []

    var sekunden: [Double] {
        schloss.lock()
        defer { schloss.unlock() }
        return liste
    }

    /// Gibt die Anzahl danach zurück.
    func merke(_ sekunden: Double) -> Int {
        schloss.lock()
        defer { schloss.unlock() }
        liste.append(sekunden)
        return liste.count
    }
}
