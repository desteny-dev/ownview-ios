import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import OwnView

/// Auftrag N14: die App handelt (Zeit starten/stoppen, Schritt abhaken, Termin anlegen) gegen einen nachgestellten Server
/// (`NachgestellterServer` aus SitzungTests, nur die erfundenen Beispiel-Dateien). Läuft am PC unter Linux-Swift:
/// `node nativ/werkzeug/swift_sitzung.mjs --aktion`. Jede Test-Funktion ist async (unter Linux sonst kein MainActor).
@MainActor
final class AktionTests: XCTestCase {
    private let server = URL(string: "https://server.invalid")!
    private let arten = ["start", "kalender", "ziele", "geld", "team"]
    private let aktionPfad = "/api/app/v1/aktion"

    override func setUp() async throws {
        NachgestellterServer.zuruecksetzen()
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

    private func objekt(_ name: String) throws -> [String: Any] {
        try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(text(name).utf8)) as? [String: Any])
    }

    private func json(_ objekt: Any) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: objekt), as: UTF8.self)
    }

    private func sitzung() -> SitzungsZustand {
        let dienst = AnmeldeDienst(basis: server, sitzung: AnmeldeDienst.neueSitzung(protokolle: [NachgestellterServer.self]))
        let speicher = SpeicherImSpeicher(GespeicherteSitzung(token: "test.token", email: "lena@beispiel.at"))
        return SitzungsZustand(dienst: dienst, speicher: speicher)
    }

    private func pfad(_ firma: String, _ art: String) -> String {
        "/api/app/v1/firmen/\(firma)/\(art)"
    }

    /// Start der Bäckerei mit gestellter Uhr (die Beispiel-Datei hat „aus“).
    private func start(uhr: [String: Any]) throws -> [String: Any] {
        var start = try objekt("start__voll")
        start["uhr"] = uhr
        return start
    }

    /// Bäckerei Sonnenkorn (voll) und Sonnenkorn Online (leer); die Uhr der Bäckerei wie angegeben.
    private func stelleWelt(uhr: [String: Any] = ["zustand": "aus"]) throws {
        NachgestellterServer.setze("/api/app/v1/firmen", status: 200, inhalt: try text("firmen"))
        for art in arten {
            NachgestellterServer.setze(pfad("baeckerei", art), status: 200, inhalt: try text("\(art)__voll"))
            NachgestellterServer.setze(pfad("online", art), status: 200, inhalt: try text("\(art)__leer"))
        }
        NachgestellterServer.setze(pfad("baeckerei", "start"), status: 200, inhalt: try json(start(uhr: uhr)))
    }

    private func geladen(sitzung: SitzungsZustand? = nil, uhr: [String: Any] = ["zustand": "aus"]) async throws -> AppZustand {
        try stelleWelt(uhr: uhr)
        let zustand = AppZustand(quelle: AbrufNetz(sitzung: sitzung ?? self.sitzung()), ablage: SpeicherFluechtig())
        await zustand.aktualisieren()
        await zustand.abrufFertig()
        XCTAssertEqual(zustand.firmaKennung, "baeckerei")
        XCTAssertNotEqual(zustand.start, .laedt)
        return zustand
    }

    /// Antwort des Servers auf eine Aktion (Form aus aktion.schema.json).
    private func antwort(_ aktion: String, kennung: String?, geaendert: [String], art: String, daten: [String: Any]) throws -> String {
        try json([
            "aktion": aktion, "firma": "baeckerei", "kennung": kennung ?? NSNull(), "geaendert": geaendert,
            "ansicht": ["art": art, "daten": daten],
        ] as [String: Any])
    }

    private var posts: [NachgestellterServer.Gesehen] {
        NachgestellterServer.gesehen.filter { $0.methode == "POST" && $0.pfad == aktionPfad }
    }

    private func koerper(_ gesehen: NachgestellterServer.Gesehen?) throws -> [String: Any] {
        let gesehen = try XCTUnwrap(gesehen, "keine Aktion geschickt")
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: gesehen.inhalt) as? [String: Any])
    }

    private func daten(_ gesehen: NachgestellterServer.Gesehen?) throws -> [String: Any] {
        try XCTUnwrap(try koerper(gesehen)["daten"] as? [String: Any], "daten fehlt")
    }

    /// GET-Pfade seit `vorher` Anfragen.
    private func geholt(seit vorher: Int) -> [String] {
        NachgestellterServer.gesehen.dropFirst(vorher).filter { $0.methode == "GET" }.map(\.pfad).sorted()
    }

    private func pruefeKoepfe(_ gesehen: NachgestellterServer.Gesehen?, datei: StaticString = #filePath, zeile: UInt = #line) {
        XCTAssertEqual(gesehen?.kopf("X-Zeitzone"), TimeZone.current.identifier, "X-Zeitzone fehlt oder falsch", file: datei, line: zeile)
        XCTAssertEqual(gesehen?.kopf("Authorization"), "Bearer test.token", file: datei, line: zeile)
        XCTAssertEqual(gesehen?.kopf("Content-Type"), "application/json", file: datei, line: zeile)
    }

    private static let uuidMuster = #"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$"#

    private func wien() -> Calendar {
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = TimeZone(identifier: "Europe/Vienna")!
        return kalender
    }

    /// Ein ausgefülltes Blatt: 18.12.2026, 9:00 bis 10:30 in Wien, Lena eingeladen (erfunden).
    private func eingabe(titel: String = "Abnahme Level 3") -> TerminEingabe {
        let kalender = wien()
        let neun = kalender.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 9, minute: 0))!
        let halbElf = kalender.date(from: DateComponents(year: 2026, month: 12, day: 18, hour: 10, minute: 30))!
        return TerminEingabe(titel: titel, tag: neun, von: neun, bis: halbElf, teilnehmer: ["p-lena"])
    }

    // MARK: - Zeit

    /// Start: `zeit-starten` mit leeren `daten` (ohne Kennung, der Server kennt sie bei Zeit nicht), Kopf `X-Zeitzone`;
    /// danach gilt die mitgelieferte Start-Ansicht (Uhr läuft), geholt werden nur Kalender und Team aus `geaendert`.
    func testZeitStartenSchicktFormUndHoltNurGeaendert() async throws {
        let zustand = try await geladen()
        XCTAssertEqual(zustand.start.uhr?.zustand, .aus)
        let laeuft = try start(uhr: ["zustand": "laeuft", "seit": "2026-12-17T08:12:00.000Z"])
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("zeit-starten", kennung: nil, geaendert: ["start", "kalender", "team"], art: "start", daten: laeuft))
        let vorher = NachgestellterServer.gesehen.count

        let satz = await zustand.zeitUmschalten()
        await zustand.abrufFertig()

        XCTAssertNil(satz)
        XCTAssertEqual(posts.count, 1)
        pruefeKoepfe(posts.first)
        let inhalt = try koerper(posts.first)
        XCTAssertEqual(inhalt["firma"] as? String, "baeckerei")
        XCTAssertEqual(inhalt["aktion"] as? String, "zeit-starten")
        XCTAssertEqual(try daten(posts.first).count, 0, "zeit-starten schickt keine Felder (auch keine Kennung)")
        XCTAssertEqual(geholt(seit: vorher), [pfad("baeckerei", "kalender"), pfad("baeckerei", "team")])
        XCTAssertEqual(zustand.start.uhr, UhrAnsicht(zustand: .laeuft, seit: "2026-12-17T08:12:00.000Z"))
        XCTAssertTrue(zustand.arbeitet.isEmpty)
        XCTAssertNil(zustand.meldung)
    }

    /// Nach „Start“ springt die Zahl nicht auf 0: die Kachel zählt ab der heute schon erfassten Zeit (1:30) weiter.
    /// Lief die Uhr schon (z. B. im Web gestartet), gibt es keine Basis; nach „Stopp“ ist sie weg.
    func testZeitZaehltAbHeuteWeiter() async throws {
        let zustand = try await geladen()
        XCTAssertEqual(zustand.start.uebersicht.zeit.heute.gezeigt, "1:30")
        let gedrueckt = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-17T08:12:00Z"))
        let laeuft = try start(uhr: ["zustand": "laeuft", "seit": "2026-12-17T08:12:01.000Z"])
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("zeit-starten", kennung: nil, geaendert: ["start"], art: "start", daten: laeuft))
        await zustand.zeitUmschalten(jetzt: gedrueckt)
        await zustand.abrufFertig()

        let beginn = try XCTUnwrap(zustand.start.uhr?.beginn)
        let spaeter = beginn.addingTimeInterval(65)
        let basis = zustand.zeitBasisSekunden(beginn: beginn, jetzt: spaeter)
        XCTAssertEqual(basis, 5_400)
        XCTAssertEqual(UhrAnsicht.dauer(von: beginn.addingTimeInterval(-basis), bis: spaeter), "1:31")
        // Eine Uhr, die lange vor dem Tipp lief, gehört nicht zu dieser Basis.
        XCTAssertEqual(zustand.zeitBasisSekunden(beginn: gedrueckt.addingTimeInterval(-3_600), jetzt: spaeter), 0)

        let aus = try objekt("start__voll")
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("zeit-stoppen", kennung: nil, geaendert: ["start"], art: "start", daten: aus))
        await zustand.zeitUmschalten()
        await zustand.abrufFertig()
        XCTAssertNil(zustand.zeitBasis)
    }

    /// Lehnt der Server den Start ab, bleibt keine Basis stehen.
    func testZeitBasisNachAblehnungWeg() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 403, inhalt: #"{"error":"Keine Berechtigung."}"#)
        await zustand.zeitUmschalten()
        XCTAssertNil(zustand.zeitBasis)
    }

    /// Stopp: läuft die Uhr, schickt die Kachel `zeit-stoppen`; danach steht die Zahl aus der Antwort (nie „lädt“).
    func testZeitStoppenWennSieLaeuft() async throws {
        let zustand = try await geladen(uhr: ["zustand": "laeuft", "seit": "2026-12-17T08:12:00.000Z"])
        XCTAssertEqual(zustand.start.uhr?.zustand, .laeuft)
        let aus = try objekt("start__voll")
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("zeit-stoppen", kennung: "e-1", geaendert: ["start", "kalender", "team"], art: "start", daten: aus))
        let vorher = NachgestellterServer.gesehen.count

        await zustand.zeitUmschalten()
        await zustand.abrufFertig()

        XCTAssertEqual(try koerper(posts.first)["aktion"] as? String, "zeit-stoppen")
        pruefeKoepfe(posts.first)
        XCTAssertEqual(geholt(seit: vorher), [pfad("baeckerei", "kalender"), pfad("baeckerei", "team")])
        XCTAssertEqual(zustand.start.uhr?.zustand, .aus)
        XCTAssertEqual(zustand.start.uebersicht.zeit.heute.gezeigt, "1:30")
    }

    /// Läuft die Uhr in einer anderen Firma, schickt die Kachel nichts (der Server würde 409 antworten).
    func testZeitAnderswoSchicktNichts() async throws {
        let zustand = try await geladen(uhr: ["zustand": "anderswo"])
        await zustand.zeitUmschalten()
        XCTAssertTrue(posts.isEmpty)
    }

    /// Zwei Tipps hintereinander, bevor die Antwort da ist: nur eine Aktion geht hinaus.
    func testZweiterTippWaehrendDerArbeitTutNichts() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("zeit-starten", kennung: nil, geaendert: ["start"], art: "start",
                                                       daten: start(uhr: ["zustand": "laeuft", "seit": "2026-12-17T08:12:00.000Z"])))
        async let erster = zustand.zeitUmschalten()
        async let zweiter = zustand.zeitUmschalten()
        _ = await (erster, zweiter)
        XCTAssertEqual(posts.count, 1, "Ein zweiter Tipp während der Arbeit darf nichts schicken")
    }

    // MARK: - Ziele

    /// Kreis eines Schritts: `schritt-abhaken {schritt, erledigt}`; die Ziele kommen mit, geholt werden nur Start und Kalender.
    func testSchrittAbhakenSchicktFormUndHoltNurGeaendert() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("schritt-abhaken", kennung: "s-7", geaendert: ["ziele", "start", "kalender"], art: "ziele",
                                                       daten: objekt("ziele__voll")))
        let vorher = NachgestellterServer.gesehen.count

        let satz = await zustand.schrittAbhaken("s-7")
        await zustand.abrufFertig()

        XCTAssertNil(satz)
        pruefeKoepfe(posts.first)
        let inhalt = try koerper(posts.first)
        XCTAssertEqual(inhalt["aktion"] as? String, "schritt-abhaken")
        let daten = try daten(posts.first)
        XCTAssertEqual(daten["schritt"] as? String, "s-7")
        XCTAssertEqual(daten["erledigt"] as? Bool, true)
        XCTAssertNil(daten["kennung"], "schritt-abhaken schickt keine Kennung (unbekanntes Feld beim Server)")
        XCTAssertEqual(geholt(seit: vorher), [pfad("baeckerei", "kalender"), pfad("baeckerei", "start")])
    }

    // MARK: - Termin

    /// „Sichern“: `termin-anlegen` mit Titel, Beginn und Ende mit Versatz, Eingeladenen und der Kennung des Vorgangs (UUID)
    /// in `daten.kennung`. Der Kalender kommt mit (Woche des Termins) und wird darum mit der gezeigten Einstellung geholt.
    func testTerminAnlegenSchicktFormMitKennung() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("termin-anlegen", kennung: "t-1", geaendert: ["kalender", "start", "ziele"], art: "kalender",
                                                       daten: objekt("kalender__woche")))
        let vorher = NachgestellterServer.gesehen.count

        let satz = await zustand.terminAnlegen(eingabe(), kalender: wien())
        await zustand.abrufFertig()

        XCTAssertNil(satz)
        XCTAssertEqual(posts.count, 1)
        pruefeKoepfe(posts.first)
        XCTAssertEqual(try koerper(posts.first)["aktion"] as? String, "termin-anlegen")
        let daten = try daten(posts.first)
        XCTAssertEqual(daten["titel"] as? String, "Abnahme Level 3")
        XCTAssertEqual(daten["beginn"] as? String, "2026-12-18T09:00:00+01:00")
        XCTAssertEqual(daten["ende"] as? String, "2026-12-18T10:30:00+01:00")
        XCTAssertEqual(daten["teilnehmer"] as? [String], ["p-lena"])
        let kennung = try XCTUnwrap(daten["kennung"] as? String, "daten.kennung fehlt")
        XCTAssertNotNil(kennung.range(of: Self.uuidMuster, options: .regularExpression), "Kennung ist keine UUID: \(kennung)")
        XCTAssertEqual(geholt(seit: vorher), [pfad("baeckerei", "kalender"), pfad("baeckerei", "start"), pfad("baeckerei", "ziele")])
        XCTAssertNil(zustand.offeneKennung(Vorgang.termin), "Nach der Antwort ist der Vorgang vorbei")
    }

    /// Kein Netz, dann noch einmal „Sichern“: dieselbe Kennung (der Server legt nichts doppelt an). Ein neuer Termin danach
    /// bekommt eine neue Kennung. Gegenprobe: erzeugt die App bei der Wiederholung eine neue Kennung, wird dieser Test rot.
    func testWiederholungNachNetzfehlerSchicktDieselbeKennung() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setzeKeinNetz(aktionPfad)

        let ersterSatz = await zustand.terminAnlegen(eingabe(), kalender: wien())
        XCTAssertEqual(ersterSatz, "Keine Verbindung. Nichts gesichert, bitte noch einmal tippen.")
        XCTAssertNotNil(zustand.offeneKennung(Vorgang.termin), "Ohne Antwort bleibt der Vorgang offen")

        NachgestellterServer.setze(aktionPfad, status: 200,
                                   inhalt: try antwort("termin-anlegen", kennung: "t-1", geaendert: ["kalender"], art: "kalender",
                                                       daten: objekt("kalender__woche")))
        let zweiterSatz = await zustand.terminAnlegen(eingabe(), kalender: wien())
        await zustand.abrufFertig()
        XCTAssertNil(zweiterSatz)

        XCTAssertEqual(posts.count, 2, "Beide Versuche gehen zum Server")
        let erste = try daten(posts.first)["kennung"] as? String
        let zweite = try daten(posts.last)["kennung"] as? String
        XCTAssertNotNil(erste)
        XCTAssertEqual(erste, zweite, "Wiederholung nach Netzfehler mit neuer Kennung")

        // Ein neuer Termin ist ein neuer Vorgang.
        _ = await zustand.terminAnlegen(eingabe(titel: "Sprint-Planung"), kalender: wien())
        let dritte = try daten(posts.last)["kennung"] as? String
        XCTAssertEqual(posts.count, 3)
        XCTAssertNotEqual(dritte, zweite, "Ein neuer Termin braucht eine neue Kennung")
    }

    /// Zeit nach einem Netzfehler: der Vorgang bleibt offen und behält seine Kennung, bis eine Antwort kommt.
    func testZeitBehaeltKennungBisZurAntwort() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setzeKeinNetz(aktionPfad)
        await zustand.zeitUmschalten()
        let erste = try XCTUnwrap(zustand.offeneKennung(Vorgang.zeit))
        await zustand.zeitUmschalten()
        XCTAssertEqual(zustand.offeneKennung(Vorgang.zeit), erste)
        XCTAssertEqual(posts.count, 2, "Nichts wird still verworfen: jeder Tipp geht hinaus")
    }

    // MARK: - Fehler

    /// 401: die Anmelde-Seite liegt über der App, kein Satz, der Stand bleibt.
    func test401FuehrtZurAnmeldeSeite() async throws {
        let sitzung = sitzung()
        let zustand = try await geladen(sitzung: sitzung)
        let vorher = zustand.start
        NachgestellterServer.setze(aktionPfad, status: 401, inhalt: #"{"error":"Nicht angemeldet."}"#)

        let satz = await zustand.zeitUmschalten()

        XCTAssertNil(satz)
        XCTAssertNil(zustand.meldung)
        XCTAssertEqual(sitzung.phase, .anmelden)
        XCTAssertEqual(zustand.start, vorher)
    }

    /// 403: „Das darfst du in dieser Firma nicht.“ unter dem Kopf, der Stand bleibt, nichts wird geholt.
    func test403ZeigtDenSatz() async throws {
        let zustand = try await geladen()
        let vorher = zustand.start
        NachgestellterServer.setze(aktionPfad, status: 403, inhalt: #"{"error":"Keine Berechtigung."}"#)
        let anzahl = NachgestellterServer.gesehen.count

        let satz = await zustand.schrittAbhaken("s-7")

        XCTAssertEqual(satz, "Das darfst du in dieser Firma nicht.")
        XCTAssertEqual(zustand.meldung, "Das darfst du in dieser Firma nicht.")
        XCTAssertEqual(zustand.start, vorher)
        XCTAssertTrue(geholt(seit: anzahl).isEmpty)
        XCTAssertNil(zustand.offeneKennung(Vorgang.schritt("s-7")), "Nach einer Ablehnung ist der Vorgang vorbei")
    }

    /// Kein Netz: ein klarer Satz, „Keine Verbindung“, der Stand bleibt; der Vorgang bleibt offen (nichts still verworfen).
    func testOhneNetzKlarerSatz() async throws {
        let zustand = try await geladen()
        let vorher = zustand.start
        NachgestellterServer.setzeKeinNetz(aktionPfad)

        let satz = await zustand.zeitUmschalten()

        XCTAssertEqual(satz, "Keine Verbindung. Nichts gesichert, bitte noch einmal tippen.")
        XCTAssertEqual(zustand.meldung, satz)
        XCTAssertTrue(zustand.keineVerbindung)
        XCTAssertEqual(zustand.start, vorher)
        XCTAssertNotNil(zustand.offeneKennung(Vorgang.zeit))
        XCTAssertTrue(zustand.arbeitet.isEmpty, "Der Knopf arbeitet danach nicht mehr")
    }

    /// 409 „laeuft“: der gezeigte Stand ist alt; der Satz kommt, und Start wird neu geholt.
    func test409HoltStartNeu() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 409, inhalt: #"{"error":"Die Zeit läuft hier schon.","grund":"laeuft"}"#)
        let vorher = NachgestellterServer.gesehen.count

        let satz = await zustand.zeitUmschalten()

        XCTAssertEqual(satz, "Die Zeit läuft schon.")
        XCTAssertEqual(geholt(seit: vorher), [pfad("baeckerei", "start")])
    }

    /// Das Termin-Blatt zeigt den Satz selbst: unter dem Kopf steht dann nichts.
    func testTerminFehlerNurImBlatt() async throws {
        let zustand = try await geladen()
        NachgestellterServer.setze(aktionPfad, status: 403, inhalt: #"{"error":"Keine Berechtigung."}"#)
        let satz = await zustand.terminAnlegen(eingabe(), kalender: wien())
        XCTAssertEqual(satz, "Das darfst du in dieser Firma nicht.")
        XCTAssertNil(zustand.meldung)
    }

    // MARK: - Bausteine

    /// Nur anlegende Aktionen schicken die Kennung (Vertrag N13B: `daten.kennung`).
    func testNurAnlegendeAktionenSchickenKennung() async throws {
        let kennung = UUID()
        XCTAssertNil(Vorgang(kennung: kennung, aktion: "zeit-starten", daten: [:]).gesendet["kennung"])
        XCTAssertNil(Vorgang(kennung: kennung, aktion: "zeit-stoppen", daten: [:]).gesendet["kennung"])
        XCTAssertNil(Vorgang(kennung: kennung, aktion: "schritt-abhaken", daten: ["schritt": .text("s")]).gesendet["kennung"])
        XCTAssertEqual(Vorgang(kennung: kennung, aktion: "termin-anlegen", daten: [:]).gesendet["kennung"],
                       .text(kennung.uuidString.lowercased()))
    }

    /// Das Blatt: ohne Titel oder mit „Bis“ vor „Von“ geht „Sichern“ nicht.
    func testTerminEingabePrueft() async throws {
        var leer = eingabe(titel: "  ")
        XCTAssertEqual(leer.fehlt(kalender: wien()), "Bitte einen Titel eingeben.")
        leer.titel = "Abnahme"
        XCTAssertNil(leer.fehlt(kalender: wien()))
        leer.bis = leer.von
        XCTAssertEqual(leer.fehlt(kalender: wien()), "„Bis“ muss nach „Von“ liegen.")
        let neu = TerminEingabe.neu(jetzt: eingabe().von, kalender: wien())
        XCTAssertEqual(TerminEingabe.iso(neu.zeitpunkt(neu.von, kalender: wien()), zone: wien().timeZone), "2026-12-18T10:00:00+01:00")
    }

    /// D3R Punkt 11: Der Ort geht als `ort` mit, gekürzt; ein leerer Ort (auch nur Leerzeichen) geht gar nicht mit.
    func testTerminOrtGehtMitWennGesetzt() async throws {
        var mitOrt = eingabe()
        mitOrt.ort = "  Büro Linz "
        XCTAssertEqual(mitOrt.daten(kalender: wien())["ort"], .text("Büro Linz"))
        var ohneOrt = eingabe()
        ohneOrt.ort = "   "
        XCTAssertNil(ohneOrt.daten(kalender: wien())["ort"])
        XCTAssertNil(eingabe().daten(kalender: wien())["ort"])
    }

    /// D3R Punkt 10: Die Zeile „Eingeladen“ zeigt zwei Vornamen und den Rest als Zahl, in der Reihenfolge des Teams.
    func testEingeladenZeigtZweiNamenUndRest() async throws {
        let personen = ["Anna Berg", "Mia Kern", "Lena Hof", "Tom Rau"].enumerated().map { nummer, name in
            TeamPerson(kennung: "p-\(nummer)", name: name, kurzName: String(name.split(separator: " ")[0]), position: "", orte: [],
                       anwesenheit: .leer, zeit: .leer, eingeladen: false, ich: false)
        }
        XCTAssertEqual(TerminEingabe.eingeladenText([], personen: personen), "Niemand")
        XCTAssertEqual(TerminEingabe.eingeladenText(["p-1"], personen: personen), "Mia")
        XCTAssertEqual(TerminEingabe.eingeladenText(["p-2", "p-0"], personen: personen), "Anna, Lena")
        XCTAssertEqual(TerminEingabe.eingeladenText(["p-0", "p-1", "p-3"], personen: personen), "Anna, Mia +1")
    }

    /// D3R Punkt 11: Zuletzt benutzte Orte, neuester zuerst, ohne Doppelte, höchstens fünf, nur auf dem Gerät.
    func testZuletztBenutzteOrte() async throws {
        let name = "test.orte.\(UUID().uuidString)"
        let ablage = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { ablage.removePersistentDomain(forName: name) }
        let orte = TerminOrte(ablage: ablage)
        XCTAssertEqual(orte.liste, [])
        orte.merke("  ")
        XCTAssertEqual(orte.liste, [])
        for ort in ["Studio", "Büro Linz", "Messe Wien", "Café", "Halle 3", "Lager"] {
            orte.merke(ort)
        }
        XCTAssertEqual(orte.liste, ["Lager", "Halle 3", "Café", "Messe Wien", "Büro Linz"])
        orte.merke("messe wien")
        XCTAssertEqual(orte.liste, ["messe wien", "Lager", "Halle 3", "Café", "Büro Linz"])
    }

    /// Die Beispiel-Quelle (Vorführung, Katalog) dreht die Uhr wirklich: Start, dann Stopp.
    func testBeispielQuelleDrehtDieUhr() async throws {
        let quelle = AbrufBeispiele()
        quelle.jetzt = { Date(timeIntervalSince1970: 1_797_500_000) }
        let zustand = AppZustand(quelle: quelle)
        XCTAssertEqual(zustand.start.uhr?.zustand, .aus)
        let gestartet = await zustand.zeitUmschalten()
        XCTAssertNil(gestartet)
        XCTAssertEqual(zustand.start.uhr?.zustand, .laeuft)
        XCTAssertNotNil(zustand.start.uhr?.beginn)
        let gestoppt = await zustand.zeitUmschalten()
        XCTAssertNil(gestoppt)
        XCTAssertEqual(zustand.start.uhr?.zustand, .aus)
    }

    /// Die laufende Zeit zählt ab `seit` in vollen Minuten (wie `dauer()` im Web).
    func testLaufendeDauer() async throws {
        let uhr = UhrAnsicht(zustand: .laeuft, seit: "2026-12-17T08:12:00.000Z")
        let beginn = try XCTUnwrap(uhr.beginn)
        XCTAssertEqual(UhrAnsicht.dauer(von: beginn, bis: beginn.addingTimeInterval(59)), "0:00")
        XCTAssertEqual(UhrAnsicht.dauer(von: beginn, bis: beginn.addingTimeInterval(3_725)), "1:02")
        XCTAssertNil(UhrAnsicht(zustand: .aus).beginn)
    }
}
