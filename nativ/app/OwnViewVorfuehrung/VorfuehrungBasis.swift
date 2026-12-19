import XCTest

/// Grundlage der Vorführungen (Auftrag L1): je Bereich eine Klasse in einer eigenen Datei (`Vorfuehrung<Bereich>.swift`, erbt von
/// `VorfuehrungBasis`), jede mit genau einem Test, der die App neu startet, ihre Stellen vor der Aufnahme sucht und in der Aufnahme
/// (höchstens etwa 20 s) nur noch auf Punkte tippt. `nativ/app/ci.sh video` nimmt jede Vorführung als eigenes Video auf:
/// `nativ/_lauf/video/ablauf_<bereich>.mp4`, `<bereich>` ist der Klassen-Name ohne „Vorfuehrung“, klein geschrieben.
/// Eine neue Vorführung braucht nur eine neue Datei; `ci.sh` findet sie über `: VorfuehrungBasis`.
///
/// Herkunft: die eine Vorführung aus AUFTRAG_N1, N1B, N8 bis N14 (bis D4B), aufgeteilt nach Bereichen. Am Runner kostet
/// jeder Tipp etwa 2,5 s; darum stehen in einer Aufnahme höchstens etwa sieben Tipps.
///
/// Kein Prüf-Test. Jedes Element wird nur über seine Kennung aus `Bedienkennung` gefunden (Ordner
/// `nativ/app/OwnView/Oberflaeche/Baukasten/Bedienkennung/`, je Bereich eine Datei), nur Tabs, Menü-Einträge und Knöpfe einer
/// Frage (die Apple zeichnet) über ihre Beschriftung. Es gibt keinen Ersatz-Punkt und keine Suche über andere Wege: Fehlt ein
/// Element, bricht die Suche nach höchstens 5 s ab, `OWNVIEW_VORFUEHRUNG fehlt: <name>` steht im Log und in `fehlt.txt`, der
/// Baum der Elemente liegt als `baum_fehlt_<name>.txt` daneben, und der Ablauf geht ohne diesen Schritt weiter. Ein Element,
/// das da ist, kostet keine Wartezeit.
///
/// Zusammenspiel mit `nativ/app/ci.sh video` über leere Dateien im Ordner `VIDEO_ORDNER`, je Bereich mit eigenem Namen:
/// `start_<bereich>` (die App steht, bitte aufnehmen) → `aufnahme_<bereich>` (die Aufnahme läuft) → `ende_<bereich>` (bitte stoppen).
@MainActor
class VorfuehrungBasis: XCTestCase {

    /// Die beiden Firmen aus `nativ/vertrag/beispiele/firmen.json` (Beschriftung im Firmen-Menü).
    let ersteFirma = "Bäckerei Sonnenkorn"
    let zweiteFirma = "Sonnenkorn Online"

    /// Längste Wartezeit je Element.
    static let hoechstens: TimeInterval = 5

    let app = XCUIApplication()

    /// Name des Bereichs in den Datei-Namen: Klassen-Name ohne „Vorfuehrung“, klein (`VorfuehrungKonto` → `konto`).
    var bereich: String {
        String(describing: type(of: self)).replacingOccurrences(of: "Vorfuehrung", with: "").lowercased()
    }

    /// Startet die App mit den Beispiel-Daten (`-beispiel`, angemeldet ohne Server) und wartet auf die Seite Start.
    func starte() {
        continueAfterFailure = true
        app.launchArguments = ["-beispiel"]
        app.launch()
        let seite = app.descendants(matching: .any).matching(identifier: Bedienkennung.seiteStart).firstMatch
        if !seite.waitForExistence(timeout: 30) {
            melde("seite_start (Start der App)")
            baum("baum_fehlt_seite_start")
        }
        pause(1.0)
    }

    /// Die Aufnahme: `start_<bereich>` ablegen, warten, bis sie läuft, `ablauf` ausführen, `ende_<bereich>` ablegen. Danach
    /// kurz warten: `ci.sh video` stoppt etwa 1 s nach „ende“; erst danach die Bildschirm-Fotos.
    func aufnehmen(_ ablauf: () -> Void) {
        marke("start_" + bereich)
        warteAufAufnahme()
        pause(0.2)
        ablauf()
        marke("ende_" + bereich)
        pause(2.5)
    }

    // MARK: - Suchen (höchstens 5 s je Element, ein Treffer kostet nichts)

    /// Ein Knopf über seine Kennung (Kopf, Pillen, ✕ im Blatt). Bei einem Knopf, den SwiftUI nicht als Knopf meldet, zählt
    /// derselbe Name als beliebiges Element (ohne weitere Wartezeit).
    func knopf(_ kennung: String) -> CGPoint? {
        finde(
            kennung,
            app.buttons.matching(identifier: kennung).firstMatch,
            oder: app.descendants(matching: .any).matching(identifier: kennung).firstMatch
        )
    }

    /// Ein Tab der Tab-Leiste (Apple): über die Beschriftung.
    func tab(_ name: String) -> CGPoint? {
        finde("tab_" + name, app.tabBars.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch)
    }

    /// Ein Eintrag in einem offenen Apple-Menü: über die Beschriftung.
    func eintrag(_ name: String) -> CGPoint? {
        finde(
            "menue_" + name,
            app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch,
            oder: app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
        )
    }

    /// Ein Knopf in einer offenen Frage (Apple-Alert, etwa „Abmelden?“): über die Beschriftung.
    func frageKnopf(_ name: String) -> CGPoint? {
        finde("frage_" + name, app.alerts.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch)
    }

    /// Wartet höchstens 5 s auf `erste`; liefert die Mitte seiner Fläche (Punkte auf dem Bildschirm). Fehlt es,
    /// gilt `zweite`, wenn sie sofort da ist. Sonst: Meldung, Baum der Elemente, `nil`.
    func finde(_ name: String, _ erste: XCUIElement, oder zweite: XCUIElement? = nil) -> CGPoint? {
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

    func mitte(_ flaeche: CGRect) -> CGPoint {
        CGPoint(x: flaeche.midX, y: flaeche.midY)
    }

    // MARK: - Bedienen

    /// Ein Tipp auf einen Punkt auf dem Bildschirm. Er braucht keine Suche und geht auch, wenn Glas über dem Element liegt.
    func tippe(_ stelle: CGPoint?, danach: TimeInterval) {
        guard let stelle else { return }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: stelle.x, dy: stelle.y))
            .tap()
        pause(danach)
    }

    /// Öffnet ein Blatt über seinen Knopf und wartet höchstens 5 s, bis es da ist (Kennung `blatt`). Danach kurz warten,
    /// bis die Bewegung zur Ruhe kommt (für das Foto).
    func oeffneBlatt(_ stelle: CGPoint?, _ blatt: String) {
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
    func schliesseBlatt(_ schliessen: CGPoint?, _ blatt: String) {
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
    func warteAufSeite(_ kennung: String) {
        let seite = app.descendants(matching: .any).matching(identifier: kennung).firstMatch
        if seite.waitForExistence(timeout: Self.hoechstens) {
            pause(0.6)
        } else {
            melde(kennung)
            baum("baum_fehlt_" + kennung)
        }
    }

    /// Zurück von einer Seite, die von rechts kam: Wisch vom linken Rand nach rechts (Apples Zurück-Geste).
    func zurueckWischen(danach: TimeInterval) {
        let rand = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        let ziel = app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        rand.press(forDuration: 0.05, thenDragTo: ziel)
        pause(danach)
    }

    func pause(_ sekunden: TimeInterval) {
        Thread.sleep(forTimeInterval: sekunden)
    }

    // MARK: - Zusammenspiel mit nativ/app/ci.sh video

    var ordner: URL? {
        guard let pfad = ProcessInfo.processInfo.environment["VIDEO_ORDNER"], !pfad.isEmpty else { return nil }
        return URL(fileURLWithPath: pfad, isDirectory: true)
    }

    /// Legt eine leere Datei als Zeichen für `nativ/app/ci.sh video` ab.
    func marke(_ name: String) {
        guard let ordner else { return }
        try? FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        try? Data().write(to: ordner.appendingPathComponent(name))
    }

    /// Legt ein Foto des ganzen Bildschirms (mit Statusbereich) als `<name>.png` in den Ordner.
    func foto(_ name: String) {
        guard let ordner else { return }
        let daten = XCUIScreen.main.screenshot().pngRepresentation
        try? daten.write(to: ordner.appendingPathComponent(name + ".png"))
    }

    /// Wartet höchstens 20 s, bis `nativ/app/ci.sh video` meldet, dass die Aufnahme dieses Bereichs läuft. Ohne `VIDEO_ORDNER`
    /// (in Xcode) gar nicht.
    func warteAufAufnahme() {
        guard let ordner else { return }
        let datei = ordner.appendingPathComponent("aufnahme_" + bereich).path
        for _ in 0..<200 {
            if FileManager.default.fileExists(atPath: datei) { return }
            pause(0.1)
        }
        melde("aufnahme_" + bereich + " (ci.sh hat die Aufnahme nicht gemeldet)")
    }

    /// Ein Element fehlt: ins Log und in `fehlt.txt` schreiben (mit dem Bereich davor), weitermachen.
    func melde(_ name: String) {
        print("OWNVIEW_VORFUEHRUNG fehlt: \(bereich): \(name)")
        haengeAn("\(bereich): \(name)", an: "fehlt.txt")
    }

    /// Legt den Baum der Elemente, wie der Bedien-Test ihn sieht, als `<name>_<bereich>.txt` in den Ordner (zur Ursachen-Suche,
    /// nur wenn etwas fehlt).
    func baum(_ name: String) {
        guard let ordner else { return }
        try? app.debugDescription.write(to: ordner.appendingPathComponent(name + "_" + bereich + ".txt"), atomically: true, encoding: .utf8)
    }

    func haengeAn(_ zeile: String, an name: String) {
        guard let ordner else { return }
        let datei = ordner.appendingPathComponent(name)
        let bisher = (try? String(contentsOf: datei, encoding: .utf8)) ?? ""
        try? (bisher + zeile + "\n").write(to: datei, atomically: true, encoding: .utf8)
    }
}
