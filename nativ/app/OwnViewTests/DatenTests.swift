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

    /// Die Namen aus Auftrag D1 Punkt 6: jede Seite hell und dunkel (Start voll, ohne Geld-Recht, leer; Team, Kalender,
    /// Ziele, Geld), dazu lädt, Ziele leer und das Firmen-Menü. Auftrag N6: die Anmelde-Seite (leer, E-Mail, Code, Fehler) hell und dunkel.
    func testKatalogHatDieNamenAusDemAuftrag() {
        let erwartet = [
            "start", "start_dunkel", "start_ohne_geld", "start_ohne_geld_dunkel", "start_leer", "start_leer_dunkel", "start_laedt",
            // Auftrag N7: ohne Netz bleibt der letzte Stand, darüber ruhig „Keine Verbindung“.
            "start_keine_verbindung",
            "team", "team_dunkel", "kalender", "kalender_dunkel", "ziele", "ziele_dunkel", "ziele_leer_a", "geld", "geld_dunkel",
            "firmen_menue",
            "anmelden", "anmelden_dunkel", "anmelden_email", "anmelden_email_dunkel", "anmelden_code", "anmelden_code_dunkel",
            "anmelden_fehler", "anmelden_fehler_dunkel",
            // Auftrag N8: die Seite Kalender in allen Ansichten, dazu die Seite „Termin“ und der leere Monat.
            "kal_woche", "kal_woche_dunkel", "kal_jahr", "kal_jahr_dunkel", "kal_liste", "kal_liste_dunkel",
            "kal_termin", "kal_termin_dunkel", "kal_leer", "kal_leer_dunkel",
            // Auftrag N9: die Seite Ziele (Liste, gefiltert, leer, Ziel-Seite, Kalender-Ansicht).
            "zl_liste", "zl_liste_dunkel", "zl_gefiltert", "zl_gefiltert_dunkel", "zl_leer", "zl_leer_dunkel",
            "zl_ziel", "zl_ziel_dunkel",
            // Auftrag D3R Teil 7: Ziel ohne Unterziele, Erledigt-Liste, alles erledigt.
            "zl_ziel_ohne", "zl_ziel_ohne_dunkel", "zl_erledigt", "zl_erledigt_dunkel", "zl_alles_erledigt",
            "zl_kalender", "zl_kalender_dunkel",
            // Auftrag N10: Geld mit Unterseiten (Seite, Woche, Jahr, vier Unterseiten, leer), alles mit gd_ am Anfang.
            "gd_seite", "gd_seite_dunkel", "gd_woche", "gd_jahr",
            "gd_transaktionen", "gd_transaktionen_dunkel", "gd_fixkosten", "gd_fixkosten_dunkel",
            "gd_schulden", "gd_schulden_dunkel", "gd_abteilungen", "gd_abteilungen_dunkel",
            "gd_leer", "gd_leer_dunkel", "gd_transaktionen_leer", "gd_transaktionen_leer_dunkel",
            "gd_fixkosten_leer", "gd_fixkosten_leer_dunkel", "gd_schulden_leer", "gd_schulden_leer_dunkel",
            "gd_abteilungen_leer", "gd_abteilungen_leer_dunkel",
            // Auftrag D3G: jede Unterseite gefiltert, dazu Abteilung und Person geöffnet.
            "gd_transaktionen_ausgaben", "gd_transaktionen_ausgaben_dunkel", "gd_fixkosten_jaehrlich", "gd_fixkosten_jaehrlich_dunkel",
            "gd_schulden_erledigt", "gd_schulden_erledigt_dunkel", "gd_abteilungen_woche", "gd_abteilungen_woche_dunkel",
            "gd_abteilung_offen", "gd_abteilung_offen_dunkel", "gd_person_offen", "gd_person_offen_dunkel",
            // Auftrag N12: das Konto-Blatt mit Einstellungen, Verlauf (voll, leer) und Mein Beitrag, alles mit ko_ am Anfang.
            "ko_konto", "ko_konto_dunkel", "ko_einstellungen", "ko_einstellungen_dunkel",
            "ko_verlauf", "ko_verlauf_dunkel", "ko_verlauf_leer", "ko_verlauf_leer_dunkel",
            "ko_beitrag", "ko_beitrag_dunkel",
            // Auftrag N11: Firmen-Blatt mit „Alle Firmen“, Firmen-Seite, Team und Person, tm_ oder fs_ am Anfang.
            "tm_firmen_blatt", "tm_firmen_blatt_dunkel", "tm_firmen_alle", "tm_firmen_alle_dunkel",
            "fs_firma", "fs_firma_dunkel", "fs_holding", "fs_holding_dunkel", "fs_allein", "fs_allein_dunkel",
            "tm_team", "tm_team_dunkel", "tm_team_allein", "tm_team_allein_dunkel",
            "tm_person", "tm_person_dunkel", "tm_person_ich", "tm_person_ich_dunkel",
            "tm_person_ohne_rechte", "tm_person_ohne_rechte_dunkel",
            // Auftrag N14: die App handelt (Zeit läuft, Knopf arbeitet, Fehlersatz, Blatt „Neuer Termin“ leer und ausgefüllt).
            "ak_zeit_laeuft", "ak_zeit_laeuft_dunkel", "ak_knopf_arbeitet", "ak_knopf_arbeitet_dunkel",
            "ak_fehlersatz", "ak_fehlersatz_dunkel", "ak_termin_leer", "ak_termin_leer_dunkel",
            "ak_termin_ausgefuellt", "ak_termin_ausgefuellt_dunkel",
            // Auftrag D3R Teil 5: die Blätter „Ort“ und „Eingeladen“ über „Neuer Termin“.
            "ak_termin_ort", "ak_termin_ort_dunkel", "ak_termin_eingeladen", "ak_termin_eingeladen_dunkel",
            // Auftrag D4: die Seite Dokumente (voll, gefiltert, leer, ein Dokument geöffnet, Blatt „Neues Dokument“).
            "dk_voll", "dk_voll_dunkel", "dk_gefiltert", "dk_leer", "dk_offen", "dk_hochladen",
        ]
        XCTAssertEqual(SeitenKatalog.eintraege.map(\.name), erwartet)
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
