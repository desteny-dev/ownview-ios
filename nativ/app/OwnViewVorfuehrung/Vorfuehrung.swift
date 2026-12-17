import XCTest

/// Vorführung (AUFTRAG_N1, N1B): bedient die App mit den erfundenen Beispiel-Daten, damit `nativ/app/ci.sh video`
/// die Bewegungen aufnehmen kann: Start · nach oben scrollen und über das Ende ziehen · zurück nach oben und nach unten
/// ziehen · Tab Kalender (N8: Menü an der Pille, „Woche“ wählen, Termin antippen, von der Seite „Termin“ zurück, wieder
/// „Monat“) · Ziele (N9: Menü an der Pille „Alle“, erste Karte antippen, von der Ziel-Seite zurück) · Geld · Pille „Monat“, „Jahr“ wählen,
/// Feld „Schulden“ antippen und zurück (N10) · Tab Start · Firmen-Pille, zweite Firma ·
/// Konto öffnen, Verlauf, zurück, schließen · „+“ öffnen und schließen. N11: gleich nach Start Team in zwei Tipps (Firmen-Pille, „Team“),
/// eine Person, zurück; danach N12 Konto. `nativ/app/ci.sh video` stoppt die Aufnahme spätestens nach 28 s.
/// N14 (die App handelt): ganz am Anfang der Aufnahme „Start“ in der Zeit-Kachel (die Uhr läuft, der Knopf heißt dann „Stopp“),
/// dann „+“, Box „Termin“ (Blatt „Neuer Termin“) und dessen ✕. Am Runner kostet jeder Tipp etwa 2,5 s; nur was in den
/// ersten 28 s geschieht, steht im Video. Danach ein Foto `echt_termin_blatt.png`.
///
/// Damit der Ablauf in die Zeit passt, sucht die Vorführung alle Stellen schon vor der Aufnahme (sie öffnet dafür einmal
/// die Zeitraum-Menüs von Kalender und Geld, die Seite „Termin“ und die drei Blätter Firmen, Konto und Neu und schließt sie
/// wieder) und tippt in der Aufnahme nur noch auf Punkte. Seit D2 ist das Firmen-Menü ein Blatt (Kennung `blatt_firmen`); eine Firma wählen schließt es.
///
/// Nach der Aufnahme legt sie echte Bildschirm-Fotos in denselben Ordner: `echt_firmen_menue.png`, `echt_start.png`,
/// `echt_start_gescrollt.png`, `echt_geld_zeitraum_menue.png`, `echt_konto_blatt.png`, `echt_konto_verlauf.png` (N12), `echt_neu_blatt.png`.
/// Die beiden Blatt-Fotos entstehen erst, wenn das Blatt wirklich offen ist (Kennung `konto_blatt` / `neu_blatt`
/// gefunden), und das Blatt wird danach geschlossen, bis es weg ist.
///
/// Kein Prüf-Test. Jedes Element wird nur über seine Kennung aus `Bedienkennung` gefunden (Kopf und Blätter eingeschlossen),
/// nur Tabs und Menü-Einträge (die Apple zeichnet) über ihre Beschriftung. Es gibt keinen Ersatz-Punkt und keine Suche
/// über andere Wege: Fehlt ein Element, bricht die Suche nach höchstens 5 s ab, `OWNVIEW_VORFUEHRUNG fehlt: <name>`
/// steht im Log und in `fehlt.txt`, der Baum der Elemente liegt als `baum_fehlt_<name>.txt` daneben, und der Ablauf geht
/// ohne diesen Schritt weiter. Ein Element, das da ist, kostet keine Wartezeit.
/// Die Kennungen stehen nur in `Bedienkennung` (`nativ/app/OwnView/Oberflaeche/Baukasten/Bedienkennung.swift`).
///
/// Zusammenspiel mit `nativ/app/ci.sh video` über leere Dateien im Ordner `VIDEO_ORDNER`:
/// `start` (die App steht, bitte aufnehmen) → `aufnahme` (die Aufnahme läuft) → `ende` (bitte stoppen).
@MainActor
final class Vorfuehrung: XCTestCase {

    /// Die beiden Firmen aus `nativ/vertrag/beispiele/firmen.json` (Beschriftung im Firmen-Menü).
    private let ersteFirma = "Nordlicht Games"
    private let zweiteFirma = "Atelier Sonnwend"

    /// Längste Wartezeit je Element.
    private static let hoechstens: TimeInterval = 5

    private let app = XCUIApplication()

    func testAblauf() {
        continueAfterFailure = true
        app.launchArguments = ["-beispiel"]
        app.launch()

        let seite = app.descendants(matching: .any).matching(identifier: Bedienkennung.seiteStart).firstMatch
        if !seite.waitForExistence(timeout: 30) {
            melde("seite_start (Start der App)")
            baum("baum_fehlt_seite_start")
        }
        pause(1.0)

        // Alle Stellen vor der Aufnahme suchen.
        let tabStart = tab("Start")
        let tabKalender = tab("Kalender")
        let tabZiele = tab("Ziele")
        let tabGeld = tab("Geld")
        let firmenPille = knopf(Bedienkennung.firmenPille)
        let konto = knopf(Bedienkennung.konto)
        let neu = knopf(Bedienkennung.neu)

        // Firmen-Blatt (D2) einmal öffnen: Wo stehen die Firmen? Dann über sein ✕ wieder schließen.
        oeffneBlatt(firmenPille, Bedienkennung.firmenBlatt)
        let firmaZwei = eintrag(zweiteFirma)
        let firmaEins = eintrag(ersteFirma)
        let schliessenFirmen = knopf(Bedienkennung.blattSchliessen)
        schliesseBlatt(schliessenFirmen, Bedienkennung.firmenBlatt)

        // Team (N11): Firmen-Pille, Zeile „Team“ im Blatt (schließt es), eine Person antippen, mit der Zurück-Geste zweimal zurück.
        oeffneBlatt(firmenPille, Bedienkennung.firmenBlatt)
        let firmenTeam = knopf(Bedienkennung.firmenTeam)
        tippe(firmenTeam, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteTeam)
        let teamPerson = knopf(Bedienkennung.teamPerson)
        tippe(teamPerson, danach: 0.2)
        warteAufSeite(Bedienkennung.seitePerson)
        zurueckWischen(danach: 0.8)
        zurueckWischen(danach: 0.8)

        // Kalender (N8): Wo stehen die Pille, im Menü „Woche“ und „Monat“, und der Termin? Der Termin Playtest Wool Moon
        // steht erst in der Woche (7. bis 13.12.) in der Liste; Tipp darauf öffnet die Seite „Termin“, ein Wisch vom linken
        // Rand bringt zurück. Am Ende steht der Kalender wieder auf „Monat“. Die Zeile über dem Raster ändert mit dem Zeitraum
        // ihre Breite („Dezember“ gegen „7.12.2026 – 13.12.2026“), die Pille kann dabei in eine andere Zeile rutschen: Darum
        // wird sie in der Woche (und das Menü „Monat“ darunter) ein zweites Mal gesucht.
        tippe(tabKalender, danach: 0.8)
        let kalenderZeitraum = knopf(Bedienkennung.kalenderPille)
        tippe(kalenderZeitraum, danach: 0.8)
        let woche = eintrag("Woche")
        tippe(woche, danach: 0.8)
        let termin = knopf(Bedienkennung.kalenderTermin)
        tippe(termin, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteTermin)
        zurueckWischen(danach: 0.8)
        let kalenderZeitraumWoche = knopf(Bedienkennung.kalenderPille)
        tippe(kalenderZeitraumWoche, danach: 0.8)
        let monatKalender = eintrag("Monat")
        tippe(monatKalender, danach: 0.6)

        // Ziele (N9): Wo stehen die Pille, im Menü „Alle“ und die erste Karte? Ein Tipp auf die Karte öffnet die Ziel-Seite,
        // ein Wisch vom linken Rand bringt zurück.
        tippe(tabZiele, danach: 0.8)
        let zielePille = knopf(Bedienkennung.zielePille)
        tippe(zielePille, danach: 0.8)
        let alleZiele = eintrag("Alle")
        tippe(alleZiele, danach: 0.6)
        let zielKarte = knopf(Bedienkennung.zielKarte)
        tippe(zielKarte, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteZiel)
        zurueckWischen(danach: 0.8)

        // Geld: Wo steht die Pille, wo im Menü „Jahr“ und „Monat“?
        tippe(tabGeld, danach: 0.8)
        let zeitraum = knopf(Bedienkennung.zeitraumPille)
        tippe(zeitraum, danach: 0.8)
        let jahr = eintrag("Jahr")
        let monat = eintrag("Monat")
        tippe(zeitraum, danach: 0.6)
        // N10: Wo steht das Feld „Schulden“ in der Box? Einmal öffnen (die Seite Schulden muss da sein), dann mit der Zurück-Geste zurück.
        let schulden = knopf(Bedienkennung.geldSchuldenFeld)
        tippe(schulden, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteGeldSchulden)
        zurueckWischen(danach: 0.8)

        // Blätter einmal öffnen: Wo steht das ✕? Dann wieder zu.
        oeffneBlatt(konto, Bedienkennung.kontoBlatt)
        let schliessen = knopf(Bedienkennung.blattSchliessen)
        // N12: Wo steht die Zeile „Verlauf“ im Konto-Blatt? Einmal öffnen (Seite im Blatt), mit der Zurück-Geste zurück.
        let kontoVerlauf = knopf(Bedienkennung.kontoVerlauf)
        tippe(kontoVerlauf, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteKontoVerlauf)
        zurueckWischen(danach: 0.8)
        schliesseBlatt(schliessen, Bedienkennung.kontoBlatt)
        // Das Konto-Blatt (mit eigener Navigation) braucht auf dem Runner länger zum Wegfahren; ein Tipp auf „+“ währenddessen ginge ins Leere.
        pause(1.2)
        oeffneBlatt(neu, Bedienkennung.neuBlatt)
        let schliessenNeu = knopf(Bedienkennung.blattSchliessen)
        // N14: Wo steht die Box „Termin“ im Blatt „Neu“? Ein Tipp darauf öffnet das Blatt „Neuer Termin“; wo steht dessen ✕?
        let neuTermin = knopf(Bedienkennung.neuTermin)
        tippe(neuTermin, danach: 0.2)
        let terminOffen = app.descendants(matching: .any).matching(identifier: Bedienkennung.terminBlatt).firstMatch
        if terminOffen.waitForExistence(timeout: Self.hoechstens) {
            pause(0.8)
        } else {
            melde(Bedienkennung.terminBlatt)
            baum("baum_fehlt_" + Bedienkennung.terminBlatt)
        }
        let schliessenTermin = knopf(Bedienkennung.blattSchliessen)
        schliesseBlatt(schliessenTermin, Bedienkennung.terminBlatt)
        pause(0.6)
        tippe(tabStart, danach: 0.8)
        // N14: Wo steht „Start“ in der Zeit-Kachel? Nur suchen, nicht tippen (die Uhr startet erst in der Aufnahme).
        let zeitStart = knopf(Bedienkennung.zeitStart)

        marke("start")
        warteAufAufnahme()
        pause(0.2)

        // 0 · N14: „Start“ in der Zeit-Kachel (Rad im Knopf, dann blau die laufende Zeit und „Stopp“); „+“, Box „Termin“,
        // Blatt „Neuer Termin“ ansehen, mit ✕ schließen.
        tippe(zeitStart, danach: 1.0)
        tippe(neu, danach: 0.4)
        tippe(neuTermin, danach: 1.0)
        tippe(schliessenTermin, danach: 0.5)

        // 1 · Start: nach oben scrollen und über das Ende ziehen, zurück nach oben und nach unten ziehen.
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        pause(0.3)
        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        pause(0.3)

        // 1b · Team (N11) in zwei Tipps: Firmen-Pille, „Team“; eine Person antippen; mit der Zurück-Geste zweimal zurück.
        // Gleich nach Start, weil `ci.sh video` die Aufnahme nach 28 s beendet und ein Schritt am Ende nie ins Video käme.
        tippe(firmenPille, danach: 0.4)
        tippe(firmenTeam, danach: 0.4)
        tippe(teamPerson, danach: 0.5)
        zurueckWischen(danach: 0.2)
        zurueckWischen(danach: 0.3)

        // 1c · Konto (N12, früh, weil die Aufnahme nach 28 s endet): öffnen, „Verlauf“ (Seite im Blatt), zurück, schließen.
        tippe(konto, danach: 0.4)
        tippe(kontoVerlauf, danach: 0.5)
        zurueckWischen(danach: 0.3)
        tippe(schliessen, danach: 0.7)

        // 2 · Kalender: Menü an der Pille, „Woche“, Termin antippen, zurück, wieder „Monat“. Dann die Tabs Ziele, Geld.
        tippe(tabKalender, danach: 0.3)
        tippe(kalenderZeitraum, danach: 0.4)
        tippe(woche, danach: 0.4)
        tippe(termin, danach: 0.8)
        zurueckWischen(danach: 0.5)
        tippe(kalenderZeitraumWoche, danach: 0.3)
        tippe(monatKalender, danach: 0.3)
        tippe(tabZiele, danach: 0.3)
        tippe(zielePille, danach: 0.3)
        tippe(alleZiele, danach: 0.3)
        tippe(zielKarte, danach: 0.7)
        zurueckWischen(danach: 0.4)
        tippe(tabGeld, danach: 0.3)

        // 3 · Geld: Pille „Monat“ öffnet das Menü, „Jahr“ wählen.
        tippe(zeitraum, danach: 0.4)
        tippe(jahr, danach: 0.4)
        // N10: Geld, Zeitraum-Menü, Feld „Schulden“ antippen (Seite Schulden von rechts), mit der Zurück-Geste zurück.
        tippe(schulden, danach: 0.7)
        zurueckWischen(danach: 0.5)

        // 4 · Tab Start, Firmen-Pille, zweite Firma.
        tippe(tabStart, danach: 0.3)
        tippe(firmenPille, danach: 0.4)
        tippe(firmaZwei, danach: 0.4)

        // 5 · „+“ öffnen und schließen (Konto steht schon bei 1b).
        tippe(neu, danach: 0.4)
        tippe(schliessenNeu, danach: 0.3)

        marke("ende")
        // `nativ/app/ci.sh video` stoppt die Aufnahme etwa 1 s nach „ende“; erst danach die Bildschirm-Fotos.
        pause(2.5)

        // Echte Bildschirm-Fotos. Zuerst zurück zur ersten Firma (über ihr Menü).
        tippe(firmenPille, danach: 1.0)
        foto("echt_firmen_menue")
        tippe(firmaEins, danach: 1.0)
        foto("echt_start")
        app.swipeUp(velocity: .slow)
        pause(1.0)
        foto("echt_start_gescrollt")
        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        tippe(tabGeld, danach: 1.0)
        tippe(zeitraum, danach: 1.0)
        foto("echt_geld_zeitraum_menue")
        tippe(monat, danach: 0.8)
        tippe(tabStart, danach: 0.8)

        // Die Blätter: erst fotografieren, wenn sie offen sind, danach schließen, bis sie weg sind.
        oeffneBlatt(konto, Bedienkennung.kontoBlatt)
        foto("echt_konto_blatt")
        tippe(kontoVerlauf, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteKontoVerlauf)
        foto("echt_konto_verlauf")
        zurueckWischen(danach: 0.8)
        schliesseBlatt(schliessen, Bedienkennung.kontoBlatt)
        oeffneBlatt(neu, Bedienkennung.neuBlatt)
        foto("echt_neu_blatt")
        // N14: das Blatt „Neuer Termin“ (aus der Box „Termin“) als echtes Foto, dann mit ✕ zu.
        tippe(neuTermin, danach: 0.2)
        if terminOffen.waitForExistence(timeout: Self.hoechstens) {
            pause(1.0)
            foto("echt_termin_blatt")
        } else {
            melde(Bedienkennung.terminBlatt + " (Foto)")
        }
        schliesseBlatt(schliessenTermin, Bedienkennung.terminBlatt)
    }

    // MARK: - Suchen (höchstens 5 s je Element, ein Treffer kostet nichts)

    /// Ein Knopf über seine Kennung (Kopf, Pillen, ✕ im Blatt). Bei einem Knopf, den SwiftUI nicht als Knopf meldet, zählt
    /// derselbe Name als beliebiges Element (ohne weitere Wartezeit).
    private func knopf(_ kennung: String) -> CGPoint? {
        finde(
            kennung,
            app.buttons.matching(identifier: kennung).firstMatch,
            oder: app.descendants(matching: .any).matching(identifier: kennung).firstMatch
        )
    }

    /// Ein Tab der Tab-Leiste (Apple): über die Beschriftung.
    private func tab(_ name: String) -> CGPoint? {
        finde("tab_" + name, app.tabBars.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch)
    }

    /// Ein Eintrag in einem offenen Apple-Menü: über die Beschriftung.
    private func eintrag(_ name: String) -> CGPoint? {
        finde(
            "menue_" + name,
            app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch,
            oder: app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
        )
    }

    /// Wartet höchstens 5 s auf `erste`; liefert die Mitte seiner Fläche (Punkte auf dem Bildschirm). Fehlt es,
    /// gilt `zweite`, wenn sie sofort da ist. Sonst: Meldung, Baum der Elemente, `nil`.
    private func finde(_ name: String, _ erste: XCUIElement, oder zweite: XCUIElement? = nil) -> CGPoint? {
        if erste.waitForExistence(timeout: Self.hoechstens) {
            return mitte(erste.frame)
        }
        if let zweite, zweite.exists {
            return mitte(zweite.frame)
        }
        melde(name)
        baum("baum_fehlt_" + name)
        return nil
    }

    private func mitte(_ flaeche: CGRect) -> CGPoint {
        CGPoint(x: flaeche.midX, y: flaeche.midY)
    }

    // MARK: - Bedienen

    /// Ein Tipp auf einen Punkt auf dem Bildschirm. Er braucht keine Suche und geht auch, wenn Glas über dem Element liegt.
    private func tippe(_ stelle: CGPoint?, danach: TimeInterval) {
        guard let stelle else { return }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: stelle.x, dy: stelle.y))
            .tap()
        pause(danach)
    }

    /// Öffnet ein Blatt über seinen Knopf und wartet höchstens 5 s, bis es da ist (Kennung `blatt`). Danach kurz warten,
    /// bis die Bewegung zur Ruhe kommt (für das Foto).
    private func oeffneBlatt(_ stelle: CGPoint?, _ blatt: String) {
        tippe(stelle, danach: 0.2)
        let offen = app.descendants(matching: .any).matching(identifier: blatt).firstMatch
        if offen.waitForExistence(timeout: Self.hoechstens) {
            pause(0.8)
        } else {
            melde(blatt)
            baum("baum_fehlt_" + blatt)
        }
    }

    /// Schließt ein Blatt über sein ✕ und wartet höchstens 5 s, bis es weg ist.
    private func schliesseBlatt(_ schliessen: CGPoint?, _ blatt: String) {
        tippe(schliessen, danach: 0.2)
        let offen = app.descendants(matching: .any).matching(identifier: blatt).firstMatch
        var rest = Self.hoechstens
        while offen.exists && rest > 0 {
            pause(0.2)
            rest -= 0.2
        }
        if offen.exists {
            melde(blatt + " (geht nicht zu)")
            baum("baum_fehlt_" + blatt + "_zu")
        } else {
            pause(0.4)
        }
    }

    /// Wartet höchstens 5 s, bis eine Seite da ist (ihre Kennung), und danach kurz, bis die Bewegung zur Ruhe kommt.
    private func warteAufSeite(_ kennung: String) {
        let seite = app.descendants(matching: .any).matching(identifier: kennung).firstMatch
        if seite.waitForExistence(timeout: Self.hoechstens) {
            pause(0.6)
        } else {
            melde(kennung)
            baum("baum_fehlt_" + kennung)
        }
    }

    /// Zurück von einer Seite, die von rechts kam: Wisch vom linken Rand nach rechts (Apples Zurück-Geste).
    private func zurueckWischen(danach: TimeInterval) {
        let rand = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        let ziel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        rand.press(forDuration: 0.05, thenDragTo: ziel)
        pause(danach)
    }

    private func pause(_ sekunden: TimeInterval) {
        Thread.sleep(forTimeInterval: sekunden)
    }

    // MARK: - Zusammenspiel mit nativ/app/ci.sh video

    private var ordner: URL? {
        guard let pfad = ProcessInfo.processInfo.environment["VIDEO_ORDNER"], !pfad.isEmpty else { return nil }
        return URL(fileURLWithPath: pfad, isDirectory: true)
    }

    /// Legt eine leere Datei als Zeichen für `nativ/app/ci.sh video` ab.
    private func marke(_ name: String) {
        guard let ordner else { return }
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        try? Data().write(to: ordner.appendingPathComponent(name))
    }

    /// Legt ein Foto des ganzen Bildschirms (mit Statusbereich) als `<name>.png` in den Ordner.
    private func foto(_ name: String) {
        guard let ordner else { return }
        let daten = XCUIScreen.main.screenshot().pngRepresentation
        try? daten.write(to: ordner.appendingPathComponent(name + ".png"))
    }

    /// Wartet höchstens 20 s, bis `nativ/app/ci.sh video` meldet, dass die Aufnahme läuft. Ohne `VIDEO_ORDNER` (in Xcode) gar nicht.
    private func warteAufAufnahme() {
        guard let ordner else { return }
        let datei = ordner.appendingPathComponent("aufnahme").path
        for _ in 0..<200 {
            if FileManager.default.fileExists(atPath: datei) { return }
            pause(0.1)
        }
    }

    /// Ein Element fehlt: ins Log und in `fehlt.txt` schreiben, weitermachen.
    private func melde(_ name: String) {
        print("OWNVIEW_VORFUEHRUNG fehlt: \(name)")
        haengeAn(name, an: "fehlt.txt")
    }

    /// Legt den Baum der Elemente, wie der Bedien-Test ihn sieht, als `<name>.txt` in den Ordner (zur Ursachen-Suche, nur
    /// wenn etwas fehlt).
    private func baum(_ name: String) {
        guard let ordner else { return }
        try? app.debugDescription.write(to: ordner.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
    }

    private func haengeAn(_ zeile: String, an name: String) {
        guard let ordner else { return }
        let datei = ordner.appendingPathComponent(name)
        let bisher = (try? String(contentsOf: datei, encoding: .utf8)) ?? ""
        try? (bisher + zeile + "\n").write(to: datei, atomically: true, encoding: .utf8)
    }
}
