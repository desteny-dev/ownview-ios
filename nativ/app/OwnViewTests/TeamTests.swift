import XCTest
@testable import OwnView

/// Auftrag N11: die Rechnung hinter Team, Person, Firmen-Seite und „Alle Firmen“. Gelesen werden die Beispiel-Dateien derselben
/// erfundenen Welt (Nordlicht: `firmen.json`, `team__*.json`, `ziele__voll.json`). Der Test braucht nur Foundation und läuft deshalb
/// auch am PC in WSL (`node nativ/werkzeug/swift_sitzung.mjs --team`); dort zeigt `BEISPIELE_ORDNER` auf die kopierten Dateien.
final class TeamTests: XCTestCase {

    // MARK: Hilfen

    private func ordner() -> URL {
        if let von = ProcessInfo.processInfo.environment["BEISPIELE_ORDNER"] {
            return URL(fileURLWithPath: von)
        }
        // …/nativ/app/OwnViewTests/TeamTests.swift → …/nativ/vertrag/beispiele
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("vertrag").appendingPathComponent("beispiele")
    }

    private func lade<T: Decodable>(_ typ: T.Type, _ name: String) throws -> T {
        let daten = try Data(contentsOf: ordner().appendingPathComponent(name + ".json"))
        return try JSONDecoder().decode(typ, from: daten)
    }

    private func firmen() throws -> [FirmaAnsicht] {
        try lade(FirmenDatei.self, "firmen").firmen
    }

    /// Die Antworten aller Firmen der Welt, so wie `AbrufBeispiele` sie je Firma holt (Datei aus `daten.team`).
    private func teams(_ firmen: [FirmaAnsicht]) throws -> [String: TeamAnsicht] {
        var alle: [String: TeamAnsicht] = [:]
        for firma in firmen {
            if let datei = firma.daten?.team {
                alle[firma.kennung] = try lade(TeamAnsicht.self, datei)
            }
        }
        return alle
    }

    private func firma(_ kennung: String, holding: String? = nil, nurLesen: Bool = false) -> FirmaAnsicht {
        FirmaAnsicht(kennung: kennung, name: "Firma \(kennung)", farbe: "#2c3e50", logo: "F", logoArt: "initiale",
                     logoSymbol: nil, logoSchrift: "weiss", nurLesen: nurLesen, holding: holding, daten: nil)
    }

    /// Der Schlüssel der Hauptbox in der JSON-Antwort (kein Bedienkennung; darum in zwei Teilen geschrieben).
    private let kopf = "haupt" + "box"

    private func team(da: Int, von: Int) -> TeamAnsicht {
        let json = """
        {"\(kopf)": {"titel": "Heute da", "da": {"zustand": "wert", "wert": \(da), "text": "\(da)"},
          "von": {"zustand": "wert", "wert": \(von), "text": "\(von)"}, "text": {"zustand": "wert", "text": "\(da) von \(von)"},
          "fehlt": {"zustand": "leer"}, "eingang": null}, "personen": [], "abteilungen": []}
        """
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(TeamAnsicht.self, from: Data(json.utf8))
    }

    /// Ohne Recht auf das Team: alle Werte unbekannt.
    private func teamOhneRecht() -> TeamAnsicht {
        let json = """
        {"\(kopf)": {"titel": "Heute da", "da": {"zustand": "unbekannt"}, "von": {"zustand": "unbekannt"},
          "text": {"zustand": "unbekannt"}, "fehlt": {"zustand": "unbekannt"}, "eingang": null}, "personen": [], "abteilungen": []}
        """
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(TeamAnsicht.self, from: Data(json.utf8))
    }

    private func person(_ kennung: String, in team: TeamAnsicht) throws -> TeamPerson {
        try XCTUnwrap(TeamRechnung.person(kennung, in: team), "Person \(kennung) fehlt im Beispiel")
    }

    // MARK: Alle Firmen

    func testAlleFirmenSummeDerBeispielWelt() throws {
        let liste = try firmen()
        let ergebnis = TeamRechnung.alle(firmen: liste, teams: try teams(liste))
        // Nordlicht Games 2 von 6, Atelier Sonnwend allein, Kollektiv Lichtung 1 von 3, Werkstatt Berger allein.
        XCTAssertEqual(ergebnis, .summe(TeamSumme(firmen: 4, da: 3, von: 9, ohneZugang: 0)))
        guard case .summe(let summe) = ergebnis else { return XCTFail("keine Summe") }
        XCTAssertEqual(summe.text, "3 von 9")
        XCTAssertEqual(summe.firmenText, "4 Firmen")
    }

    func testHoldingZaehltNichtDoppelt() throws {
        let liste = try firmen()
        let zaehlende = TeamRechnung.zaehlende(liste).map(\.kennung)
        XCTAssertFalse(zaehlende.contains("nordlicht-holding"), "die Holding fasst ihre Töchter zusammen und zählt nicht selbst")
        XCTAssertEqual(zaehlende, ["nordlicht", "sonnwend", "lichtung", "werkstatt"])
        // Gegenprobe: Würde die Holding mitzählen (sie hat in der Beispiel-Welt dieselbe Datei wie Nordlicht Games), stünde dort 5 von 15.
        var naivDa = 0
        var naivVon = 0
        for (_, antwort) in try teams(liste) {
            if case .zahl(let da, let von) = TeamRechnung.stand(antwort) {
                naivDa += da
                naivVon += von
            }
        }
        XCTAssertEqual("\(naivDa) von \(naivVon)", "5 von 15", "ohne die Regel würde die Holding doppelt zählen")
        guard case .summe(let summe) = TeamRechnung.alle(firmen: liste, teams: try teams(liste)) else { return XCTFail("keine Summe") }
        XCTAssertNotEqual(summe.text, "\(naivDa) von \(naivVon)")
    }

    func testEineHoldingOhneToechterZaehltSelbst() {
        let alleine = [firma("holding-ohne-toechter")]
        XCTAssertEqual(TeamRechnung.zaehlende(alleine).map(\.kennung), ["holding-ohne-toechter"])
        // Eine Tochter, deren Holding nicht in der Liste steht, zählt ebenfalls.
        let tochter = [firma("tochter", holding: "fehlt-in-der-liste")]
        XCTAssertEqual(TeamRechnung.zaehlende(tochter).map(\.kennung), ["tochter"])
    }

    func testFirmaNurUeberDieHoldingZaehltNie() {
        let liste = [firma("a"), firma("b", nurLesen: true)]
        XCTAssertEqual(TeamRechnung.zaehlende(liste).map(\.kennung), ["a"])
        let ergebnis = TeamRechnung.alle(firmen: liste, teams: ["a": team(da: 1, von: 2), "b": team(da: 5, von: 5)])
        XCTAssertEqual(ergebnis, .summe(TeamSumme(firmen: 1, da: 1, von: 2, ohneZugang: 0)))
    }

    func testFehltEineAntwortGibtEsKeineHalbeSumme() throws {
        let liste = try firmen()
        var alle = try teams(liste)
        alle["lichtung"] = nil
        XCTAssertEqual(TeamRechnung.alle(firmen: liste, teams: alle), .laedt)
        XCTAssertEqual(TeamRechnung.zeilen(firmen: liste, teams: alle).first { $0.id == "lichtung" }?.stand, .laedt)
        XCTAssertEqual(TeamRechnung.alle(firmen: liste, teams: [:]), .laedt)
        XCTAssertEqual(TeamRechnung.alle(firmen: [], teams: [:]), .laedt, "ohne Firma gibt es keine Summe")
    }

    func testKeinZugangZaehltNichtMitAberWirdGemeldet() {
        let liste = [firma("a"), firma("b")]
        let ergebnis = TeamRechnung.alle(firmen: liste, teams: ["a": team(da: 2, von: 4), "b": teamOhneRecht()])
        XCTAssertEqual(ergebnis, .summe(TeamSumme(firmen: 2, da: 2, von: 4, ohneZugang: 1)))
        let zeilen = TeamRechnung.zeilen(firmen: liste, teams: ["a": team(da: 2, von: 4), "b": teamOhneRecht()])
        XCTAssertEqual(zeilen.map(\.text), ["2 von 4", "kein Zugang"])
    }

    func testFirmaAlleinHatKeineZahlUndZaehltNullStattEinsVonEins() throws {
        let leer = try lade(TeamAnsicht.self, "team__leer")
        XCTAssertEqual(TeamRechnung.stand(leer), .allein)
        let zeile = TeamAlleZeile(firma: firma("allein"), stand: TeamRechnung.stand(leer))
        XCTAssertEqual(zeile.text, "Nur du")
        XCTAssertEqual(TeamRechnung.alle(firmen: [firma("allein")], teams: ["allein": leer]),
                       .summe(TeamSumme(firmen: 1, da: 0, von: 0, ohneZugang: 0)))
    }

    func testFirmenTextEinzahl() {
        XCTAssertEqual(TeamSumme(firmen: 1, da: 0, von: 1, ohneZugang: 0).firmenText, "1 Firma")
    }

    // MARK: Firma

    func testToechterEinerHolding() throws {
        let liste = try firmen()
        let holding = try XCTUnwrap(liste.first { $0.kennung == "nordlicht-holding" })
        XCTAssertEqual(TeamRechnung.toechter(von: holding, in: liste).map(\.name),
                       ["Nordlicht Games", "Atelier Sonnwend", "Kollektiv Lichtung"])
        XCTAssertTrue(TeamRechnung.istHolding(holding, in: liste))
        let games = try XCTUnwrap(liste.first { $0.kennung == "nordlicht" })
        XCTAssertFalse(TeamRechnung.istHolding(games, in: liste))
        XCTAssertEqual(TeamRechnung.holding(von: games, in: liste)?.kennung, "nordlicht-holding")
        let werkstatt = try XCTUnwrap(liste.first { $0.kennung == "werkstatt" })
        XCTAssertNil(TeamRechnung.holding(von: werkstatt, in: liste))
        XCTAssertTrue(TeamRechnung.toechter(von: werkstatt, in: liste).isEmpty)
    }

    func testMeineRolleUndMitglieder() throws {
        let voll = try lade(TeamAnsicht.self, "team__voll")
        XCTAssertEqual(TeamRechnung.meineRolle(voll), "Inhaber")
        XCTAssertEqual(TeamRechnung.mitglieder(voll).count, 6)
        let ohneGeld = try lade(TeamAnsicht.self, "team__ohne_geld")
        XCTAssertEqual(TeamRechnung.meineRolle(ohneGeld), "Mitglied")
        // „Ich“ steht zuerst, auch wenn die Antwort sie an zweiter Stelle schickt (Jakob ist Inhaber, Anna Mitglied).
        XCTAssertEqual(TeamRechnung.mitglieder(ohneGeld).map(\.kennung), ["anna", "jakob", "nora"])
        XCTAssertNil(TeamRechnung.meineRolle(TeamAnsicht(
            hauptbox: voll.hauptbox, personen: voll.personen.filter { !$0.ich }, abteilungen: [])))
    }

    // MARK: Person

    func testPersonDaMitSeitWann() throws {
        let voll = try lade(TeamAnsicht.self, "team__voll")
        let mia = try person("mia", in: voll)
        XCTAssertEqual(TeamRechnung.anwesenheit(mia), .da)
        XCTAssertEqual(TeamRechnung.seit(mia), "seit 9:14 da")
        XCTAssertEqual(TeamRechnung.rolle(mia), "Mitarbeitende")
        XCTAssertTrue(TeamRechnung.zeitSichtbar(mia))
    }

    func testPersonNichtDaUndAbwesendHabenKeinSeit() throws {
        let voll = try lade(TeamAnsicht.self, "team__voll")
        let anna = try person("anna", in: voll)
        XCTAssertEqual(TeamRechnung.anwesenheit(anna), .nichtDa)
        XCTAssertNil(TeamRechnung.seit(anna))
        let jana = try person("jana", in: voll)
        XCTAssertEqual(TeamRechnung.anwesenheit(jana), .abwesend)
        XCTAssertNil(TeamRechnung.seit(jana))
    }

    func testPersonOhneRechtZeigtNichtsVonDerZeit() throws {
        let voll = try lade(TeamAnsicht.self, "team__voll")
        var mia = try person("mia", in: voll)
        mia.anwesenheit = .unbekannt
        mia.zeit = .unbekannt
        XCTAssertEqual(TeamRechnung.anwesenheit(mia), .unbekannt)
        XCTAssertFalse(TeamRechnung.zeitSichtbar(mia))
        XCTAssertNil(TeamRechnung.seit(mia), "ohne Recht steht kein „seit“ da, auch wenn der Rest der Person bekannt ist")
        XCTAssertEqual(TeamRechnung.rolle(mia), "Mitarbeitende", "Name und Rolle bleiben sichtbar")
    }

    func testRolleMitAbteilung() {
        let json = """
        {"kennung": "x", "name": "Test Person", "kurzName": "Test P.", "position": "Mitarbeitende",
         "orte": [{"abteilung": "Design", "rolle": "Mitarbeitende"}, {"abteilung": null, "rolle": "Leitung"}],
         "anwesenheit": {"zustand": "wert", "text": "da"}, "zeit": {"zustand": "leer"}, "eingeladen": false, "ich": false}
        """
        // swiftlint:disable:next force_try
        var person = try! JSONDecoder().decode(TeamPerson.self, from: Data(json.utf8))
        XCTAssertEqual(TeamRechnung.rolle(person), "Mitarbeitende · Design, Leitung")
        person.orte = []
        XCTAssertEqual(TeamRechnung.rolle(person), "Mitarbeitende", "ohne Orte gilt die Position")
    }

    func testBeitragNurAufMeinerSeiteUndNurMitWert() throws {
        let voll = try lade(TeamAnsicht.self, "team__voll")
        let meiner = Wert(zustand: .wert, wert: 45, text: "45 %")
        XCTAssertEqual(TeamRechnung.beitrag(try person("anna", in: voll), meiner: meiner), "45 %")
        XCTAssertNil(TeamRechnung.beitrag(try person("mia", in: voll), meiner: meiner), "Beitrag anderer Personen schickt der Vertrag nicht")
        XCTAssertNil(TeamRechnung.beitrag(try person("anna", in: voll), meiner: .unbekannt))
        XCTAssertNil(TeamRechnung.beitrag(try person("anna", in: voll), meiner: .leer), "kein Beitrag für Mitglieder ohne Recht: nichts zeigen")
    }

    func testZieleDerPerson() throws {
        let ziele = try lade(ZieleAnsicht.self, "ziele__voll")
        let voll = try lade(TeamAnsicht.self, "team__voll")
        let anna = try person("anna", in: voll)
        let mia = try person("mia", in: voll)
        // Ich: nur die Ziele mit `meins`; die Beispiel-Welt hat auf den obersten Karten keines, darum bleibt die Liste leer.
        XCTAssertEqual(TeamRechnung.ziele(anna, karten: ziele.ziele), ziele.ziele.filter { $0.meins == true })
        // Andere Personen: nichts, solange es keinen Abruf mit `?person=` gab.
        XCTAssertTrue(TeamRechnung.ziele(mia, karten: ziele.ziele).isEmpty)
        XCTAssertEqual(TeamRechnung.ziele(mia, karten: ziele.ziele, fuerAndere: ziele.ziele).count, ziele.ziele.count)
    }
}
