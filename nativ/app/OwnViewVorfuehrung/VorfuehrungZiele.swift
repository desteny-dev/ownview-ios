import XCTest

/// Vorführung Ziele (Auftrag L1, aus N9): Tab Ziele, Menü an der Pille „Alle“, die erste Karte antippen (Ziel-Seite von rechts)
/// und mit der Zurück-Geste zurück.
final class VorfuehrungZiele: VorfuehrungBasis {

    func testZiele() {
        starte()
        let tabStart = tab("Start")
        let tabZiele = tab("Ziele")

        // Wo stehen die Pille, im Menü „Alle“ und die erste Karte? Einmal öffnen, zurück.
        tippe(tabZiele, danach: 0.8)
        let zielePille = knopf(Bedienkennung.zielePille)
        tippe(zielePille, danach: 0.8)
        let alleZiele = eintrag("Alle")
        tippe(alleZiele, danach: 0.6)
        let zielKarte = knopf(Bedienkennung.zielKarte)
        tippe(zielKarte, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteZiel)
        zurueckWischen(danach: 0.8)
        tippe(tabStart, danach: 0.8)

        aufnehmen {
            tippe(tabZiele, danach: 0.4)
            tippe(zielePille, danach: 0.4)
            tippe(alleZiele, danach: 0.4)
            tippe(zielKarte, danach: 1.0)
            zurueckWischen(danach: 0.6)
        }
    }
}
