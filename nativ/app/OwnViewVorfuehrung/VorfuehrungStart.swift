import XCTest

/// Vorführung Start (Auftrag L1, aus N1, N1B, N14 und D2): „Start“ in der Zeit-Kachel (die Uhr läuft, der Knopf heißt dann
/// „Stopp“), nach oben scrollen, zurück nach oben, Firmen-Pille und die zweite Firma.
/// Seit D2 ist das Firmen-Menü ein Blatt (Kennung `blatt_firmen`); eine Firma wählen schließt es.
/// Danach echte Fotos: `echt_firmen_menue.png`, `echt_start.png` (wieder die erste Firma), `echt_start_gescrollt.png`.
final class VorfuehrungStart: VorfuehrungBasis {

    func testStart() {
        starte()

        // Firmen-Blatt einmal öffnen: Wo stehen die Firmen? Dann über sein ✕ wieder schließen.
        let firmenPille = knopf(Bedienkennung.firmenPille)
        oeffneBlatt(firmenPille, Bedienkennung.firmenBlatt)
        let firmaZwei = eintrag(zweiteFirma)
        let firmaEins = eintrag(ersteFirma)
        let schliessenFirmen = knopf(Bedienkennung.blattSchliessen)
        schliesseBlatt(schliessenFirmen, Bedienkennung.firmenBlatt)
        // Wo steht „Start“ in der Zeit-Kachel? Nur suchen, nicht tippen (die Uhr startet erst in der Aufnahme).
        let zeitStart = knopf(Bedienkennung.zeitStart)

        aufnehmen {
            tippe(zeitStart, danach: 1.0)
            app.swipeUp(velocity: .fast)
            pause(0.3)
            app.swipeDown(velocity: .fast)
            pause(0.3)
            tippe(firmenPille, danach: 0.4)
            tippe(firmaZwei, danach: 0.6)
        }

        // Echte Bildschirm-Fotos: zurück zur ersten Firma (über ihr Menü).
        tippe(firmenPille, danach: 1.0)
        foto("echt_firmen_menue")
        tippe(firmaEins, danach: 1.0)
        foto("echt_start")
        app.swipeUp(velocity: .slow)
        pause(1.0)
        foto("echt_start_gescrollt")
    }
}
