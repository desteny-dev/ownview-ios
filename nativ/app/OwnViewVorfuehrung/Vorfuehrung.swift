import XCTest

/// Vorführung (AUFTRAG_N1): bedient die App mit den erfundenen Beispiel-Daten, damit `nativ/app/ci.sh video`
/// die Bewegungen aufnehmen kann: Start · nach oben scrollen und über das Ende ziehen · zurück nach oben und nach unten
/// ziehen · Tab Kalender · Ziele · Geld · Pille „Monat“, „Jahr“ wählen · Tab Start · Firmen-Pille, zweite Firma ·
/// Konto öffnen und schließen · „+“ öffnen und schließen. `nativ/app/ci.sh video` stoppt die Aufnahme spätestens nach 28 s.
///
/// Damit der Ablauf in die Zeit passt, sucht die Vorführung alle Stellen schon vor der Aufnahme (sie öffnet dafür einmal
/// beide Menüs und beide Blätter und schließt sie wieder) und tippt in der Aufnahme nur noch auf Punkte.
///
/// Nach der Aufnahme legt sie echte Bildschirm-Fotos in denselben Ordner: `echt_firmen_menue.png`, `echt_start.png`,
/// `echt_start_gescrollt.png`, `echt_geld_zeitraum_menue.png`, `echt_konto_blatt.png`, `echt_neu_blatt.png`.
///
/// Kein Prüf-Test: Fehlt ein Element, steht `OWNVIEW_VORFUEHRUNG fehlt: <kennung>` im Log und in `fehlt.txt`,
/// und der Ablauf geht weiter (über die Beschriftung oder einen Ersatz-Punkt, vermerkt in `ersatz.txt`).
/// Die Kennungen stehen nur in `Bedienkennung` (`nativ/app/OwnView/Oberflaeche/Baukasten/Bedienkennung.swift`).
/// Tabs und Menü-Einträge zeichnet Apple; sie werden über ihre Beschriftung gesucht.
///
/// Zusammenspiel mit `nativ/app/ci.sh video` über leere Dateien im Ordner `VIDEO_ORDNER`:
/// `start` (die App steht, bitte aufnehmen) → `aufnahme` (die Aufnahme läuft) → `ende` (bitte stoppen).
@MainActor
final class Vorfuehrung: XCTestCase {

    /// Die beiden Firmen aus `nativ/vertrag/beispiele/firmen.json` (Beschriftung im Firmen-Menü).
    private let ersteFirma = "Nordlicht Games"
    private let zweiteFirma = "Atelier Sonnwend"

    func testAblauf() {
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments = ["-beispiel"]
        app.launch()

        let seite = app.descendants(matching: .any).matching(identifier: Bedienkennung.seiteStart).firstMatch
        if !seite.waitForExistence(timeout: 30) {
            melde("seite_start (Start der App)")
        }
        pause(1.0)
        fenster = app.windows.firstMatch.frame
        baum(app, "baum_start")

        // Alle Stellen vor der Aufnahme suchen.
        let tabStart = tab("Start", in: app, ersatz: CGVector(dx: 0.14, dy: 0.95))
        let tabKalender = tab("Kalender", in: app, ersatz: CGVector(dx: 0.38, dy: 0.95))
        let tabZiele = tab("Ziele", in: app, ersatz: CGVector(dx: 0.62, dy: 0.95))
        let tabGeld = tab("Geld", in: app, ersatz: CGVector(dx: 0.86, dy: 0.95))
        let firmenPille = stelle(Bedienkennung.firmenPille, in: app, ersatz: CGVector(dx: 0.25, dy: 0.08))
        let konto = stelle(Bedienkennung.konto, in: app, beschriftung: "Konto", ersatz: CGVector(dx: 0.92, dy: 0.08))
        let neu = stelle(Bedienkennung.neu, in: app, beschriftung: "Neu", ersatz: CGVector(dx: 0.62, dy: 0.08))

        // Firmen-Menü einmal öffnen: Wo stehen die Firmen? Dann wieder schließen (Tipp auf die Pille).
        tippe(firmenPille, in: app, danach: 0.8)
        baum(app, "baum_firmen_menue")
        let firmaZwei = eintrag(zweiteFirma, in: app, ersatz: CGVector(dx: 0.3, dy: 0.2))
        let firmaEins = eintrag(ersteFirma, in: app, ersatz: CGVector(dx: 0.3, dy: 0.15))
        tippe(firmenPille, in: app, danach: 0.8)

        // Geld: Wo steht die Pille, wo im Menü „Jahr“ und „Monat“?
        tippe(tabGeld, in: app, danach: 0.8)
        baum(app, "baum_geld")
        let zeitraum = stelle(Bedienkennung.zeitraumPille, in: app, ersatz: CGVector(dx: 0.15, dy: 0.62))
        tippe(zeitraum, in: app, danach: 0.8)
        baum(app, "baum_zeitraum_menue")
        let jahr = eintrag("Jahr", in: app, ersatz: CGVector(dx: 0.3, dy: 0.5))
        let monat = eintrag("Monat", in: app, ersatz: CGVector(dx: 0.3, dy: 0.45))
        tippe(zeitraum, in: app, danach: 0.6)

        // Blätter einmal öffnen: Wo steht das ✕?
        tippe(konto, in: app, danach: 1.0)
        baum(app, "baum_konto_blatt")
        let schliessen = stelle(Bedienkennung.blattSchliessen, in: app, beschriftung: "Schließen", ersatz: CGVector(dx: 0.9, dy: 0.53))
        tippe(schliessen, in: app, danach: 0.8)
        tippe(neu, in: app, danach: 1.0)
        baum(app, "baum_neu_blatt")
        let schliessenNeu = stelle(Bedienkennung.blattSchliessen, in: app, beschriftung: "Schließen", ersatz: CGVector(dx: 0.9, dy: 0.1))
        tippe(schliessenNeu, in: app, danach: 0.8)
        tippe(tabStart, in: app, danach: 0.8)

        marke("start")
        warteAufAufnahme()
        pause(0.2)

        // 1 · Start: nach oben scrollen und über das Ende ziehen, zurück nach oben und nach unten ziehen.
        app.swipeUp(velocity: .fast)
        app.swipeUp(velocity: .fast)
        pause(0.3)
        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        pause(0.3)

        // 2 · Die Tabs Kalender, Ziele, Geld.
        tippe(tabKalender, in: app, danach: 0.3)
        tippe(tabZiele, in: app, danach: 0.3)
        tippe(tabGeld, in: app, danach: 0.3)

        // 3 · Geld: Pille „Monat“ öffnet das Menü, „Jahr“ wählen.
        tippe(zeitraum, in: app, danach: 0.4)
        tippe(jahr, in: app, danach: 0.4)

        // 4 · Tab Start, Firmen-Pille, zweite Firma.
        tippe(tabStart, in: app, danach: 0.3)
        tippe(firmenPille, in: app, danach: 0.4)
        tippe(firmaZwei, in: app, danach: 0.4)

        // 5 · Konto öffnen und schließen, „+“ öffnen und schließen.
        tippe(konto, in: app, danach: 0.5)
        tippe(schliessen, in: app, danach: 0.3)
        tippe(neu, in: app, danach: 0.5)
        tippe(schliessenNeu, in: app, danach: 0.3)

        marke("ende")
        // `nativ/app/ci.sh video` stoppt die Aufnahme etwa 1 s nach „ende“; erst danach die Bildschirm-Fotos.
        pause(2.5)

        // Echte Bildschirm-Fotos. Zuerst zurück zur ersten Firma (über ihr Menü).
        tippe(firmenPille, in: app, danach: 1.0)
        foto("echt_firmen_menue")
        tippe(firmaEins, in: app, danach: 1.0)
        foto("echt_start")
        app.swipeUp(velocity: .slow)
        pause(1.0)
        foto("echt_start_gescrollt")
        app.swipeDown(velocity: .fast)
        app.swipeDown(velocity: .fast)
        tippe(tabGeld, in: app, danach: 1.0)
        tippe(zeitraum, in: app, danach: 1.0)
        foto("echt_geld_zeitraum_menue")
        tippe(monat, in: app, danach: 0.8)
        tippe(tabStart, in: app, danach: 0.8)
        tippe(konto, in: app, danach: 1.2)
        foto("echt_konto_blatt")
        tippe(schliessen, in: app, danach: 1.0)
        tippe(neu, in: app, danach: 1.2)
        foto("echt_neu_blatt")
        tippe(schliessenNeu, in: app, danach: 0.8)
    }

    /// Ein Tab der Tab-Leiste (Apple): über die Beschriftung.
    private func tab(_ name: String, in app: XCUIApplication, ersatz: CGVector) -> CGPoint? {
        let abfrage = app.tabBars.buttons.matching(NSPredicate(format: "label == %@", name))
        return stelle("tab_" + name, in: app, abfragen: [abfrage], beschriftung: name, ersatz: ersatz)
    }

    /// Ein Eintrag in einem offenen Apple-Menü: über die Beschriftung.
    private func eintrag(_ name: String, in app: XCUIApplication, ersatz: CGVector) -> CGPoint? {
        let knoepfe = app.buttons.matching(NSPredicate(format: "label == %@", name))
        let alle = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name))
        return stelle("menue_" + name, in: app, abfragen: [knoepfe, alle], ersatz: ersatz)
    }

    // MARK: - Bedienen

    /// Fläche des Fensters (Punkte); für die Ersatz-Punkte.
    private var fenster = CGRect(x: 0, y: 0, width: 440, height: 956)

    private func mitte(_ flaeche: CGRect) -> CGPoint {
        CGPoint(x: flaeche.midX, y: flaeche.midY)
    }

    /// Sucht ein Element und liefert die Mitte seiner Fläche (Punkte auf dem Bildschirm). Nur der erste Treffer zählt.
    /// 1 · über die Kennung (`kennung`, auch als Name in `fehlt.txt`) oder die eigenen `abfragen`,
    /// 2 · fehlt sie nach der Wartezeit: Meldung in `fehlt.txt` und Suche über die Beschriftung eines Knopfs
    ///     (`beschriftung`, mit `enthaelt` als Teilwort),
    /// 3 · fehlt auch die: Ersatz-Punkt (Anteil der Fenstergröße), vermerkt in `ersatz.txt`.
    private func stelle(
        _ kennung: String,
        in app: XCUIApplication,
        abfragen: [XCUIElementQuery]? = nil,
        beschriftung: String? = nil,
        enthaelt: Bool = false,
        ersatz: CGVector? = nil,
        warten: TimeInterval = 1.5
    ) -> CGPoint? {
        let erste: [XCUIElement]
        if let abfragen {
            erste = abfragen.map { $0.firstMatch }
        } else {
            erste = [
                app.buttons.matching(identifier: kennung).firstMatch,
                app.descendants(matching: .any).matching(identifier: kennung).firstMatch,
            ]
        }
        var rest = warten
        while true {
            for element in erste where element.exists {
                return mitte(element.frame)
            }
            if rest <= 0 {
                break
            }
            pause(0.2)
            rest -= 0.2
        }
        melde(kennung)
        if let beschriftung {
            let muster = enthaelt ? "label CONTAINS %@" : "label == %@"
            let knopf = app.buttons.matching(NSPredicate(format: muster, beschriftung)).firstMatch
            if knopf.exists {
                vermerke("\(kennung): gefunden über die Beschriftung „\(beschriftung)“")
                return mitte(knopf.frame)
            }
        }
        if let ersatz {
            let punkt = CGPoint(x: fenster.minX + ersatz.dx * fenster.width, y: fenster.minY + ersatz.dy * fenster.height)
            vermerke("\(kennung): Ersatz-Punkt \(Int(punkt.x)),\(Int(punkt.y)) (\(ersatz.dx), \(ersatz.dy) des Fensters)")
            return punkt
        }
        return nil
    }

    /// Ein Punkt auf dem Bildschirm. Ein Tipp auf den Punkt braucht keine Suche und geht auch, wenn Glas über dem Element liegt.
    private func punkt(_ stelle: CGPoint, in app: XCUIApplication) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: stelle.x, dy: stelle.y))
    }

    private func tippe(_ stelle: CGPoint?, in app: XCUIApplication, danach: TimeInterval) {
        guard let stelle else { return }
        punkt(stelle, in: app).tap()
        pause(danach)
    }

    private func pause(_ sekunden: TimeInterval) {
        Thread.sleep(forTimeInterval: sekunden)
    }

    /// Legt den Baum der Elemente, wie der Bedien-Test ihn sieht, als `<name>.txt` in den Ordner (zur Ursachen-Suche,
    /// wenn die Vorführung etwas nicht findet).
    private func baum(_ app: XCUIApplication, _ name: String) {
        guard let ordner else { return }
        try? app.debugDescription.write(to: ordner.appendingPathComponent(name + ".txt"), atomically: true, encoding: .utf8)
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
    private func melde(_ kennung: String) {
        print("OWNVIEW_VORFUEHRUNG fehlt: \(kennung)")
        haengeAn(kennung, an: "fehlt.txt")
    }

    /// Die Vorführung hat sich anders geholfen (Beschriftung, Ersatz-Punkt): in `ersatz.txt`.
    private func vermerke(_ text: String) {
        print("OWNVIEW_VORFUEHRUNG ersatz: \(text)")
        haengeAn(text, an: "ersatz.txt")
    }

    private func haengeAn(_ zeile: String, an name: String) {
        guard let ordner else { return }
        let datei = ordner.appendingPathComponent(name)
        let bisher = (try? String(contentsOf: datei, encoding: .utf8)) ?? ""
        try? (bisher + zeile + "\n").write(to: datei, atomically: true, encoding: .utf8)
    }
}
