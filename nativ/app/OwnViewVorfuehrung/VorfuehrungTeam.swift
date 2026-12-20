import XCTest

/// Vorführung Team (Auftrag L1, aus N11; Weg seit D3R über die Team-Kachel auf Start): Kachel antippen (Seite Team), eine Person
/// antippen, mit der Zurück-Geste zweimal zurück.
final class VorfuehrungTeam: VorfuehrungBasis {

    func testTeam() {
        starte()

        // Wo stehen die Kachel und eine Person? Einmal öffnen, zweimal zurück.
        let kachelTeam = knopf(Bedienkennung.kachelTeam)
        tippe(kachelTeam, danach: 0.2)
        warteAufSeite(Bedienkennung.seiteTeam)
        let teamPerson = knopf(Bedienkennung.teamPerson)
        tippe(teamPerson, danach: 0.2)
        warteAufSeite(Bedienkennung.seitePerson)
        zurueckWischen(danach: 0.8)
        zurueckWischen(danach: 0.8)

        aufnehmen {
            tippe(kachelTeam, danach: 0.8)
            tippe(teamPerson, danach: 1.0)
            zurueckWischen(danach: 0.5)
            zurueckWischen(danach: 0.6)
        }
    }
}
