import Foundation

/// Kennungen des Bereichs Team: Team-Seite, Person, Firmen-Seite und Firmen-Blatt (Auftrag L1: nur diese Datei ändern, wenn
/// Team neue Kennungen braucht).
extension Bedienkennung {
    /// Team (Seite von rechts aus der Kachel Team).
    static let seiteTeam = "seite_team"

    // MARK: Team, Person, Firmen-Seite (Auftrag N11)

    /// Eine Person in der Liste der Team-Seite (öffnet ihre Seite).
    static let teamPerson = "team_person"
    /// Die Seite einer Person und die Seite einer Firma (von rechts).
    static let seitePerson = "seite_person"
    static let seiteFirma = "seite_firma"
    /// Die Ziele auf der Seite einer Person (Text oder Zeile).
    static let personZiele = "person_ziele"
    /// Box „Alle Firmen“ im Firmen-Blatt und „+ Firma hinzufügen“ ganz unten (D3R Punkt 6).
    static let firmenAlle = "firmen_alle"
    static let firmaHinzufuegen = "firma_hinzufuegen"
    /// „+ Person“ auf der Firmen-Seite einer Firma, in der man allein ist.
    static let firmenPersonNeu = "firmen_person_neu"
    /// Die Ansicht „Alle Firmen“ im Blatt und ihr Weg zurück.
    static let firmenAlleAnsicht = "firmen_alle_ansicht"
    static let firmenAlleZurueck = "firmen_alle_zurueck"

    // MARK: Einheitlicher Aufbau (Auftrag D3R)

    /// Firmen-Blatt: der Name einer Firma (wechselt sie) und ihr „›“ (öffnet die Firmen-Seite).
    static let firmenName = "firmen_name"
    static let firmenPfeil = "firmen_pfeil"
    /// Team-Grafik auf der Firmen-Seite und der Team-Seite.
    static let teamGrafik = "team_grafik"
}
