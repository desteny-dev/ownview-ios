import XCTest

/// Vorführung Kalender (Auftrag L1, aus N8 und N14): Tab Kalender, Menü an der Pille, „Woche“, den Termin antippen (Seite
/// „Termin“) und mit der Zurück-Geste zurück. Das Blatt „Neuer Termin“ (aus „+“, Box „Termin“) steht nur in den Fotos: mit ihm
/// wären es acht Schritte, zu viele für 20 s.
/// Der Termin Mehl-Lieferung steht erst in der Woche (7. bis 13.12.) in der Liste. Die Zeile über dem Raster ändert mit dem
/// Zeitraum ihre Breite („Dezember“ gegen „7.12.2026 – 13.12.2026“), die Pille kann dabei in eine andere Zeile rutschen: Darum
/// wird sie in der Woche (und das Menü „Monat“ darunter) ein zweites Mal gesucht.
/// Danach echte Fotos: `echt_neu_blatt.png`, `echt_termin_blatt.png`.
final class VorfuehrungKalender: VorfuehrungBasis {

    func testKalender() {
        starte()
        let tabStart = tab("Start")
        let tabKalender = tab("Kalender")
        let neu = knopf(Bedienkennung.neu)

        // Blatt „Neu“: Wo steht die Box „Termin“? Ein Tipp darauf öffnet das Blatt „Neuer Termin“ (statt „Neu“); wo steht dessen ✕?
        oeffneBlatt(neu, Bedienkennung.neuBlatt)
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

        // Kalender: Pille, im Menü „Woche“ und „Monat“, der Termin.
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
        tippe(tabStart, danach: 0.8)

        aufnehmen {
            tippe(tabKalender, danach: 0.4)
            tippe(kalenderZeitraum, danach: 0.4)
            tippe(woche, danach: 0.4)
            tippe(termin, danach: 0.8)
            zurueckWischen(danach: 0.5)
        }

        // Kalender wieder auf „Monat“, dann die Blätter: erst fotografieren, wenn sie offen sind, danach schließen.
        tippe(kalenderZeitraumWoche, danach: 0.6)
        tippe(monatKalender, danach: 0.6)
        tippe(tabStart, danach: 0.8)
        oeffneBlatt(neu, Bedienkennung.neuBlatt)
        foto("echt_neu_blatt")
        tippe(neuTermin, danach: 0.2)
        if terminOffen.waitForExistence(timeout: Self.hoechstens) {
            pause(1.0)
            foto("echt_termin_blatt")
        } else {
            melde(Bedienkennung.terminBlatt + " (Foto)")
        }
        schliesseBlatt(schliessenTermin, Bedienkennung.terminBlatt)
    }
}
