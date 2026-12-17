import Foundation

/// Alle Kennungen, unter denen die Vorführung (`OwnViewVorfuehrung/`) Knöpfe der App findet.
/// Die Kennungen stehen **nur hier**: Die App setzt sie mit `.accessibilityIdentifier(Bedienkennung.…)`, die Vorführung
/// sucht mit denselben Namen (die Datei gehört auch zum Ziel `OwnViewVorfuehrung`, siehe `nativ/app/project.yml`).
/// Nur Foundation, damit die Datei in beiden Zielen übersetzt.
enum Bedienkennung {
    /// Firmen-Pille im Kopf (sie öffnet das Firmen-Blatt).
    static let firmenPille = "firmen_pille"
    /// Firmen-Menü als Blatt von unten (Auftrag D2, DESIGN_D2 Punkt 3).
    static let firmenBlatt = "blatt_firmen"
    /// „+“ im Kopf.
    static let neu = "kopf_neu"
    /// Konto-Kreis im Kopf.
    static let konto = "kopf_konto"
    /// ✕ im Kopf eines Blatts.
    static let blattSchliessen = "blatt_schliessen"
    /// Blatt „Konto“ und Blatt „Neu“ (die Fläche des Blatts).
    static let kontoBlatt = "blatt_konto"
    static let neuBlatt = "blatt_neu"

    /// Die Seite eines Bereichs (die Liste, die scrollt).
    static let seiteStart = "seite_start"
    static let seiteKalender = "seite_kalender"
    static let seiteZiele = "seite_ziele"
    static let seiteGeld = "seite_geld"
    /// Team (Seite von rechts aus der Kachel Team).
    static let seiteTeam = "seite_team"

    /// Ruhiger Hinweis unter dem Kopf, wenn der Server nicht erreichbar ist (Auftrag N7).
    static let keineVerbindung = "hinweis_keine_verbindung"

    /// Hauptbox einer Seite.
    static let hauptbox = "hauptbox"
    /// Pille „Zeitraum“ auf Geld.
    static let zeitraumPille = "zeitraum_pille"
    /// Pille „Monat“ auf Kalender.
    static let kalenderPille = "kalender_pille"
    /// Kalender: Pfeile am Zeitraum, Umschalter Liste/Raster, die drei Ansichten und ein Termin in einer Zeile.
    static let kalenderZurueck = "kalender_zurueck"
    static let kalenderVor = "kalender_vor"
    static let kalenderListeSchalter = "kalender_liste_schalter"
    static let kalenderMonat = "kalender_monat"
    static let kalenderWoche = "kalender_woche"
    static let kalenderJahr = "kalender_jahr"
    static let kalenderListe = "kalender_liste"
    static let kalenderTermin = "kalender_termin"
    /// Seite „Termin“ (von rechts aus dem Kalender).
    static let seiteTermin = "seite_termin"
    /// Ziele (Auftrag N9): die Pille mit dem Menü „Alle“ / Personen, der Umschalter Liste/Kalender, die beiden Ansichten,
    /// eine Ziel-Karte, die Seite eines Ziels (von rechts aus der Karte) und die Wege aus den leeren Zuständen.
    static let zielePille = "ziele_pille"
    static let zieleListeSchalter = "ziele_liste_schalter"
    static let zieleListe = "ziele_liste"
    static let zieleKalender = "ziele_kalender"
    static let zielKarte = "ziel_karte"
    static let seiteZiel = "seite_ziel"
    static let zieleNeu = "ziele_neu"
    static let zieleAlleZeigen = "ziele_alle_zeigen"
    /// Knopf „Start“ in der Kachel Zeit.
    static let zeitStart = "zeit_start"
    /// Kacheln der Start-Seite (Version 2).
    static let kachelZeit = "kachel_zeit"
    static let kachelGeld = "kachel_geld"
    static let kachelTeam = "kachel_team"
    /// Karte „Heute“ auf Start.
    static let heuteKarte = "heute_karte"
    /// Zeile „Mein Beitrag“ im Konto-Blatt.
    static let kontoBeitrag = "konto_beitrag"

    // MARK: Anmelden und Konto (Auftrag N6)

    /// Die Anmelde-Seite (alle drei Schritte).
    static let seiteAnmelden = "seite_anmelden"
    /// „Mit Apple fortfahren“.
    static let anmeldenApple = "anmelden_apple"
    /// „Loslegen“.
    static let anmeldenLoslegen = "anmelden_loslegen"
    /// „‹“ oben links (eine Stufe zurück).
    static let anmeldenZurueck = "anmelden_zurueck"
    /// Feld „E-Mail“.
    static let anmeldenEmail = "anmelden_feld_email"
    /// „Code senden“.
    static let anmeldenCodeSenden = "anmelden_code_senden"
    /// Feld „Code“ (oder „Zugangscode“).
    static let anmeldenCode = "anmelden_feld_code"
    /// „Weiter“ (oder „Anmelden“) nach dem Code.
    static let anmeldenWeiter = "anmelden_weiter"
    /// „Code neu senden“.
    static let anmeldenNeuSenden = "anmelden_neu_senden"
    /// Die Meldung („Der Code stimmt nicht.“ …).
    static let anmeldenFehler = "anmelden_meldung"
    /// Zeile „Abmelden“ im Konto-Blatt.
    static let kontoAbmelden = "konto_abmelden"
    /// Zeile „Konto löschen“ im Konto-Blatt.
    static let kontoLoeschen = "konto_loeschen"
    /// Blatt „Konto löschen“.
    static let kontoLoeschenBlatt = "blatt_konto_loeschen"
    /// Hauptknopf im Blatt „Konto löschen“ („Weiter“, zuletzt „Konto endgültig löschen“).
    static let kontoLoeschenHaupt = "konto_loeschen_haupt"
    /// Feld „Tippe „löschen““.
    static let kontoLoeschenWort = "konto_loeschen_wort"

    // MARK: Geld (Auftrag N10)

    /// Das Feld „Schulden“ in der Geld-Box (öffnet die Seite Schulden).
    static let geldSchuldenFeld = "geld_schulden_feld"
    /// Die vier Kacheln unter der Geld-Box.
    static let geldKachelTransaktionen = "geld_kachel_transaktionen"
    static let geldKachelFixkosten = "geld_kachel_fixkosten"
    static let geldKachelSchulden = "geld_kachel_schulden"
    static let geldKachelAbteilungen = "geld_kachel_abteilungen"
    /// Die vier Unterseiten (von rechts aus der Seite Geld).
    static let seiteGeldTransaktionen = "seite_geld_transaktionen"
    static let seiteGeldFixkosten = "seite_geld_fixkosten"
    static let seiteGeldSchulden = "seite_geld_schulden"
    static let seiteGeldAbteilungen = "seite_geld_abteilungen"
    /// Auftrag D3G: die Filter unter der Kopf-Box der Unterseiten (Zeitraum, Einnahmen/Ausgaben, Rhythmus, Offen/Erledigt).
    static let geldFilterZeitraum = "geld_filter_zeitraum"
    static let geldFilterRichtung = "geld_filter_richtung"
    static let geldFilterRhythmus = "geld_filter_rhythmus"
    static let geldFilterStand = "geld_filter_stand"
    /// Die Box einer Person (Schulden) und einer Abteilung (Abteilungen); beide öffnen ihre Seite.
    static let geldPersonBox = "geld_person_box"
    static let geldAbteilungBox = "geld_abteilung_box"
    /// Die Seiten einer Person und einer Abteilung.
    static let seiteGeldPerson = "seite_geld_person"
    static let seiteGeldAbteilung = "seite_geld_abteilung"

    // MARK: Konto, Einstellungen, Verlauf (Auftrag N12)

    /// Die Zeilen im Konto-Blatt (die Zeile „Mein Beitrag“ heißt `kontoBeitrag`).
    static let kontoVerlauf = "konto_verlauf"
    static let kontoFirmenSeite = "konto_firmen_seite"
    static let kontoEinstellungen = "konto_einstellungen"
    /// Die Seiten im Konto-Blatt (von rechts).
    static let seiteKontoBeitrag = "seite_konto_beitrag"
    static let seiteKontoVerlauf = "seite_konto_verlauf"
    static let seiteKontoEinstellungen = "seite_konto_einstellungen"
    /// Der Hinweis im leeren Verlauf.
    static let verlaufLeer = "verlauf_leer"
    /// „Ältere laden“ am Ende des Verlaufs.
    static let verlaufAeltere = "verlauf_aeltere"

    // MARK: Team, Person, Firmen-Seite (Auftrag N11)

    /// Eine Person in der Liste der Team-Seite (öffnet ihre Seite).
    static let teamPerson = "team_person"
    /// Die Seite einer Person und die Seite einer Firma (von rechts).
    static let seitePerson = "seite_person"
    static let seiteFirma = "seite_firma"
    /// Die Ziele auf der Seite einer Person (Text oder Zeile).
    static let personZiele = "person_ziele"
    /// Zeilen im Firmen-Blatt: „Alle Firmen“, „Team“ und „Firmen-Seite“ der gewählten Firma.
    static let firmenAlle = "firmen_alle"
    static let firmenTeam = "firmen_team"
    static let firmenSeiteZeile = "firmen_seite"
    /// „+ Person“ auf der Firmen-Seite einer Firma, in der man allein ist.
    static let firmenPersonNeu = "firmen_person_neu"
    /// Die Ansicht „Alle Firmen“ im Blatt und ihr Weg zurück.
    static let firmenAlleAnsicht = "firmen_alle_ansicht"
    static let firmenAlleZurueck = "firmen_alle_zurueck"
}
