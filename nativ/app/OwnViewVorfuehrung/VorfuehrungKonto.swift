import XCTest

/// Vorführung Konto (Auftrag L1, aus N12): Profil-Kreis öffnet das Konto-Blatt, Zeile „Verlauf“ (Seite im Blatt), mit der
/// Zurück-Geste zurück, Blatt mit ✕ schließen.
/// Danach echte Fotos: `echt_konto_blatt.png`, `echt_konto_verlauf.png`. Die Fotos entstehen erst, wenn das Blatt wirklich offen
/// ist (Kennung `blatt_konto`), und das Blatt wird danach geschlossen, bis es weg ist.
final class VorfuehrungKonto: VorfuehrungBasis {

    func testKonto() {
        starte()
        let konto = knopf(Bedienkennung.konto)

        // Wo stehen das ✕ und die Zeile „Verlauf“? Einmal öffnen, zurück, zu.
        oeffneBlatt(konto, Bedienkennung.kontoBlatt)
        let schliessen = knopf(Bedienkennung.blattSchliessen)
        let kontoVerlauf = knopf(Bedienkennung.kontoVerlauf)
        tippe(kontoVerlauf, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteKontoVerlauf)
        zurueckWischen(danach: 0.8)
        schliesseBlatt(schliessen, Bedienkennung.kontoBlatt)
        // Das Konto-Blatt (mit eigener Navigation) braucht auf dem Runner länger zum Wegfahren.
        pause(1.2)

        aufnehmen {
            tippe(konto, danach: 0.6)
            tippe(kontoVerlauf, danach: 1.0)
            zurueckWischen(danach: 0.5)
            tippe(schliessen, danach: 0.8)
        }

        pause(1.2)
        oeffneBlatt(konto, Bedienkennung.kontoBlatt)
        foto("echt_konto_blatt")
        tippe(kontoVerlauf, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteKontoVerlauf)
        foto("echt_konto_verlauf")
        zurueckWischen(danach: 0.8)
        schliesseBlatt(schliessen, Bedienkennung.kontoBlatt)
    }
}
