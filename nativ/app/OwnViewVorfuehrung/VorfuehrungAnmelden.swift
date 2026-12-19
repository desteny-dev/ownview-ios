import XCTest

/// Vorführung Anmelden (Auftrag L1, Bereich aus N6): Konto-Blatt, „Abmelden“, in der Frage „Abmelden?“ den Knopf „Abmelden“; die
/// Anmelde-Seite erscheint, „Loslegen“ (Schritt E-Mail) und „‹“ zurück. Alles ohne Server: mit `-beispiel` ist die Sitzung
/// erfunden, Abmelden löscht nur sie (nichts geht ins Netz); ein Neustart der App meldet wieder an.
/// Vor der Aufnahme läuft der Weg einmal ganz (die Stellen auf der Anmelde-Seite gibt es erst nach dem Abmelden), dann startet
/// die App neu.
final class VorfuehrungAnmelden: VorfuehrungBasis {

    func testAnmelden() {
        starte()
        let konto = knopf(Bedienkennung.konto)

        // Den Weg einmal gehen: Wo stehen „Abmelden“, der Knopf der Frage, „Loslegen“ und „‹“?
        oeffneBlatt(konto, Bedienkennung.kontoBlatt)
        let abmelden = knopf(Bedienkennung.kontoAbmelden)
        tippe(abmelden, danach: 0.6)
        let jaAbmelden = frageKnopf("Abmelden")
        tippe(jaAbmelden, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteAnmelden)
        // Bleibt das Konto-Blatt über der Anmelde-Seite stehen, gingen die Tipps ins Blatt: dann über sein ✕ schließen
        // (und in der Aufnahme ebenso).
        let kontoOffen = app.descendants(matching: .any).matching(identifier: Bedienkennung.kontoBlatt).firstMatch
        var rest = 2.0
        while kontoOffen.exists && rest > 0 {
            pause(0.2)
            rest -= 0.2
        }
        let blattBleibt = kontoOffen.exists
        let schliessen = blattBleibt ? knopf(Bedienkennung.blattSchliessen) : nil
        if blattBleibt {
            print("OWNVIEW_VORFUEHRUNG Hinweis: anmelden: Konto-Blatt bleibt nach dem Abmelden offen, wird geschlossen")
            schliesseBlatt(schliessen, Bedienkennung.kontoBlatt)
        }
        let loslegen = knopf(Bedienkennung.anmeldenLoslegen)
        tippe(loslegen, danach: 0.8)
        let zurueck = knopf(Bedienkennung.anmeldenZurueck)
        tippe(zurueck, danach: 0.6)

        // Neu starten: wieder angemeldet, Seite Start.
        app.terminate()
        starte()

        aufnehmen {
            tippe(konto, danach: 0.8)
            tippe(abmelden, danach: 0.8)
            tippe(jaAbmelden, danach: 1.2)
            if blattBleibt { tippe(schliessen, danach: 0.8) }
            tippe(loslegen, danach: 1.0)
            tippe(zurueck, danach: 0.8)
        }
    }
}
