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
            if let team = quellen.team {
                _ = try BeispielDaten.lies(TeamAnsicht.self, team)
            }
        }
    }

    /// Jede Beispiel-Datei lässt sich mit den Swift-Typen lesen (N2/N3, Geld und Team aus N4, Start V2 aus D1, eine Welt aus D2,
    /// „allein“ aus W1).
    func testAlleBeispieleLesenMitDenTypenDesVertrags() throws {
        _ = try BeispielDaten.lies(FirmenDatei.self, "firmen")
        for fall in ["voll", "leer", "ohne_geld", "allein"] {
            _ = try BeispielDaten.lies(StartAnsicht.self, "start__" + fall)
            _ = try BeispielDaten.lies(KalenderAnsicht.self, "kalender__" + fall)
            _ = try BeispielDaten.lies(ZieleAnsicht.self, "ziele__" + fall)
            _ = try BeispielDaten.lies(GeldAnsicht.self, "geld__" + fall)
            _ = try BeispielDaten.lies(TeamAnsicht.self, "team__" + fall)
        }
    }

    /// D2 Punkt 5: Start und Team sagen dasselbe („2 von 6 da“), Start und Geld dasselbe Kapital. Die volle Prüfung über alle
    /// Dateien macht nativ/werkzeug/beispiele_vergleichen.mjs; hier nur der sichtbarste Teil, damit die App-Prüfung es auch merkt.
    func testBeispieleSindEineWelt() throws {
        let start = try BeispielDaten.lies(StartAnsicht.self, "start__voll").uebersicht
        let team = try BeispielDaten.lies(TeamAnsicht.self, "team__voll").hauptbox
        let geld = try BeispielDaten.lies(GeldAnsicht.self, "geld__voll").hauptbox
        XCTAssertEqual(start.team.da.wert, team.da.wert)
        XCTAssertEqual(start.team.gesamt.wert, team.von.wert)
        XCTAssertEqual(start.geld.verfuegbar.gezeigt, geld.zahl.gezeigt)
        XCTAssertEqual(start.geld.veraenderung.wert, geld.differenz.wert)
        let ohneGeld = try BeispielDaten.lies(GeldAnsicht.self, "geld__ohne_geld")
        XCTAssertNotEqual(ohneGeld.zugang, "voll")
        XCTAssertTrue(ohneGeld.hauptbox.zahl.istUnbekannt)
    }

    /// Start V2 (D1): voll mit Geld-Kachel, ohne Geld-Recht ohne, leer mit blasser Hauptbox; der Beitrag bleibt im Modell.
    func testStartUebersichtAusDenBeispielen() throws {
        let voll = try BeispielDaten.lies(StartAnsicht.self, "start__voll").uebersicht
        XCTAssertEqual(voll.hauptziel.titel.zustand, .wert)
        XCTAssertEqual(voll.hauptziel.meilensteine.zustand, .wert)
        XCTAssertTrue(voll.geld.an)
        XCTAssertEqual(voll.zeit.woche.zustand, .wert)
        XCTAssertEqual(voll.heute.zustand, .wert)
        let ohneGeld = try BeispielDaten.lies(StartAnsicht.self, "start__ohne_geld").uebersicht
        XCTAssertFalse(ohneGeld.geld.an)
        XCTAssertTrue(ohneGeld.zeit.an)
        let leer = try BeispielDaten.lies(StartAnsicht.self, "start__leer").uebersicht
        XCTAssertTrue(leer.hauptziel.titel.istLeer)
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

    /// Auftrag L1: Regeln statt einer Namensliste von Hand. Jeder Name passt zum Muster seines Bereichs (z. B. `gd_` bei Geld)
    /// und zu keinem anderen Bereich; kein Name doppelt; jeder Bereich hat Einträge. Eine neue Seite braucht hier keine Änderung.
    /// Im Log steht je Bereich die Zahl der Einträge (`OWNVIEW_KATALOG …`).
    func testKatalogNamenFolgenIhremBereich() {
        let bereiche = SeitenKatalog.bereiche
        XCTAssertEqual(Set(bereiche.map(\.name)).count, bereiche.count, "Bereich doppelt: \(bereiche.map(\.name))")
        var namen: [String] = []
        for bereich in bereiche {
            XCTAssertFalse(bereich.eintraege.isEmpty, "Bereich \(bereich.name) ohne Eintrag")
            XCTAssertFalse(bereich.anfaenge.isEmpty, "Bereich \(bereich.name) ohne Namens-Anfang")
            for eintrag in bereich.eintraege {
                namen.append(eintrag.name)
                XCTAssertTrue(bereich.passt(eintrag.name),
                              "\(eintrag.name) passt nicht zum Bereich \(bereich.name) (Anfänge \(bereich.anfaenge))")
                let andere = bereiche.filter { $0.name != bereich.name && $0.passt(eintrag.name) }.map(\.name)
                XCTAssertTrue(andere.isEmpty, "\(eintrag.name) (Bereich \(bereich.name)) passt auch zu \(andere)")
            }
        }
        let doppelt = Dictionary(grouping: namen, by: { $0 }).filter { $0.value.count > 1 }.keys.sorted()
        XCTAssertTrue(doppelt.isEmpty, "Namen im Katalog doppelt: \(doppelt)")
        XCTAssertEqual(namen, SeitenKatalog.eintraege.map(\.name), "Der Katalog ist genau die Summe seiner Bereiche")
        let zahlen = bereiche.map { "\($0.name)=\($0.eintraege.count)" }.joined(separator: " ")
        print("OWNVIEW_KATALOG \(zahlen) gesamt=\(namen.count) hoechstens=\(SeitenKatalog.hoechstens)")
    }

    /// Auftrag L1: Jeder Katalog-Eintrag findet seine Beispiel-Daten. Der Bau eines Eintrags liest dieselben Dateien wie die
    /// Seite; ließe sich eine nicht lesen, bliebe die Seite auf „lädt“ und das Bild zeigte nicht, was der Eintrag beschreibt.
    /// (Was erst beim Zeichnen gelesen wird, prüft `BilderTests` genauso.)
    func testJederKatalogEintragFindetSeineBeispielDaten() {
        var fehlt: [String] = []
        for eintrag in SeitenKatalog.eintraege {
            BeispielDaten.nichtGelesen = []
            _ = eintrag.baue()
            fehlt += BeispielDaten.nichtGelesen.map { "\(eintrag.name): \($0)" }
        }
        BeispielDaten.nichtGelesen = []
        XCTAssertTrue(fehlt.isEmpty, "Beispiel-Daten nicht gelesen:\n" + fehlt.joined(separator: "\n"))
    }

    /// Nachtrag N1B: das Menü zeigt die Holding mit ihren Töchtern in einem Abschnitt, die Einzelfirma in einem eigenen.
    func testFirmenMenueGruppiertNachHolding() {
        let gruppen = BeispielDaten.firmen().gruppen
        XCTAssertEqual(gruppen.map(\.id), ["sonnenkorn", "ohne-holding"])
        XCTAssertEqual(gruppen[0].firmen.map(\.kennung), ["sonnenkorn", "baeckerei", "online", "cafe"])
        XCTAssertEqual(gruppen[1].firmen.map(\.kennung), ["lena"])
        // D2 Punkt 3: Abschnitt „Holding“ nur für die Holding-Gruppe; unter der Holding die Zahl ihrer Töchter.
        XCTAssertEqual(gruppen.map(\.istHolding), [true, false])
        XCTAssertEqual(FirmenBlatt.anzahl(gruppen[0].firmen.count - 1), "3 Firmen")
        XCTAssertEqual(FirmenBlatt.anzahl(1), "1 Firma")
    }

    /// Kapital: Euro groß, Cent klein (die App teilt nur den fertigen Text).
    func testGeldBetragTeilen() {
        let teile = GeldBetrag.teile("13.924,50 €")
        XCTAssertEqual(teile.euro, "13.924")
        XCTAssertEqual(teile.cent, ",50 €")
        let ohneKomma = GeldBetrag.teile("12 €")
        XCTAssertEqual(ohneKomma.euro, "12 €")
        XCTAssertEqual(ohneKomma.cent, "")
    }

    /// D2 Punkt 2: Plus und Minus zeigen das Symbol, der Betrag steht ohne Vorzeichen daneben.
    func testGeldBetragOhneVorzeichen() {
        XCTAssertEqual(GeldBetrag.ohneVorzeichen("+3.720,00 €"), "3.720,00 €")
        XCTAssertEqual(GeldBetrag.ohneVorzeichen("\u{2212}1.879,00 €"), "1.879,00 €")
        XCTAssertEqual(GeldBetrag.ohneVorzeichen("63,00 €"), "63,00 €")
    }

    /// D2 Punkt 2: die Geld-Box liest den Namen des Zeitraums und die Schulden; ohne Schulden kein Schulden-Feld.
    func testGeldBoxLiestZeitraumUndSchulden() throws {
        let voll = try BeispielDaten.lies(GeldAnsicht.self, "geld__voll")
        XCTAssertFalse(try XCTUnwrap(voll.transaktionen).name.isEmpty)
        let schulden = try XCTUnwrap(voll.schulden)
        XCTAssertGreaterThan(schulden.summe.wert ?? 0, 0)
        XCTAssertFalse(schulden.personen.isEmpty)
        let leer = try BeispielDaten.lies(GeldAnsicht.self, "geld__leer")
        XCTAssertEqual(leer.schulden?.summe.wert ?? 0, 0)
    }
}
