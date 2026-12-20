import XCTest

/// Vorführung Dokumente (Auftrag L1, Bereich aus D4): Tab Geld, Kachel „Dokumente“ (Seite Dokumente von rechts), die erste Zeile
/// antippen (das Dokument groß), mit der Zurück-Geste zweimal zurück. Die Kachel steht ohne Scrollen unter der Geld-Box.
final class VorfuehrungDokumente: VorfuehrungBasis {

    func testDokumente() {
        starte()
        let tabStart = tab("Start")
        let tabGeld = tab("Geld")

        // Wo stehen die Kachel und die erste Zeile? Einmal öffnen, zweimal zurück.
        tippe(tabGeld, danach: 0.8)
        let kachel = knopf(Bedienkennung.geldKachelDokumente)
        tippe(kachel, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteDokumente)
        let zeile = knopf(Bedienkennung.dokumentZeile)
        tippe(zeile, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteDokument)
        zurueckWischen(danach: 0.8)
        zurueckWischen(danach: 0.8)
        tippe(tabStart, danach: 0.8)

        aufnehmen {
            tippe(tabGeld, danach: 0.4)
            tippe(kachel, danach: 0.8)
            tippe(zeile, danach: 1.0)
            zurueckWischen(danach: 0.5)
            zurueckWischen(danach: 0.6)
        }
    }
}
