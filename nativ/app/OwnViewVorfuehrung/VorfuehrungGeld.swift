import XCTest

/// Vorführung Geld (Auftrag L1, aus N1 und N10): Tab Geld, Pille „Monat“ öffnet das Menü, „Jahr“ wählen; Feld „Schulden“ antippen
/// (Seite Schulden von rechts) und mit der Zurück-Geste zurück.
/// Danach ein echtes Foto: `echt_geld_zeitraum_menue.png` (Menü offen), dann wieder „Monat“.
final class VorfuehrungGeld: VorfuehrungBasis {

    func testGeld() {
        starte()
        let tabStart = tab("Start")
        let tabGeld = tab("Geld")

        // Wo steht die Pille, wo im Menü „Jahr“ und „Monat“? Wo steht das Feld „Schulden“? Einmal öffnen, zurück.
        tippe(tabGeld, danach: 0.8)
        let zeitraum = knopf(Bedienkennung.zeitraumPille)
        tippe(zeitraum, danach: 0.8)
        let jahr = eintrag("Jahr")
        let monat = eintrag("Monat")
        tippe(zeitraum, danach: 0.6)
        let schulden = knopf(Bedienkennung.geldSchuldenFeld)
        tippe(schulden, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteGeldSchulden)
        zurueckWischen(danach: 0.8)
        tippe(tabStart, danach: 0.8)

        aufnehmen {
            tippe(tabGeld, danach: 0.4)
            tippe(zeitraum, danach: 0.4)
            tippe(jahr, danach: 0.6)
            tippe(schulden, danach: 1.0)
            zurueckWischen(danach: 0.6)
        }

        tippe(zeitraum, danach: 1.0)
        foto("echt_geld_zeitraum_menue")
        tippe(monat, danach: 0.8)
    }
}
