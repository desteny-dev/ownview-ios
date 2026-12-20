import Foundation

/// Kennungen des Bereichs Konto: Konto-Blatt, Einstellungen, Verlauf, Mein Beitrag, Abmelden und Konto löschen (Auftrag L1: nur
/// diese Datei ändern, wenn Konto neue Kennungen braucht).
extension Bedienkennung {
    /// Blatt „Konto“ (die Fläche des Blatts).
    static let kontoBlatt = "blatt_konto"
    /// Zeile „Mein Beitrag“ im Konto-Blatt.
    static let kontoBeitrag = "konto_beitrag"

    // MARK: Konto (Auftrag N6)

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
}
