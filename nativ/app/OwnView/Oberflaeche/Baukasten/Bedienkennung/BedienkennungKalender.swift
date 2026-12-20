import Foundation

/// Kennungen des Bereichs Kalender, mit Termin und Blatt „Neuer Termin“ (Auftrag L1: nur diese Datei ändern, wenn der Kalender
/// neue Kennungen braucht).
extension Bedienkennung {
    /// Die Seite Kalender (die Liste, die scrollt).
    static let seiteKalender = "seite_kalender"
    /// Pille „Monat“ auf Kalender.
    static let kalenderPille = "kalender_pille"
    static let kalenderZeitraumName = "kalender_zeitraum_name"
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

    // MARK: Handeln (Auftrag N14)

    /// Box „Termin“ im Blatt „Neu“ und das Blatt „Termin“ mit seinen Feldern.
    static let neuTermin = "neu_termin"
    static let terminBlatt = "blatt_termin"
    static let terminTitel = "termin_feld_titel"
    static let terminSichern = "termin_sichern"
    static let terminMeldung = "termin_meldung"

    // MARK: Einheitlicher Aufbau (Auftrag D3R)

    /// Blatt „Neuer Termin“: die Zeilen „Ort“ und „Eingeladen“ und ihre Blätter.
    static let terminOrt = "termin_ort"
    static let terminOrtBlatt = "blatt_termin_ort"
    static let terminEingeladen = "termin_eingeladen"
    static let terminEingeladenBlatt = "blatt_termin_eingeladen"
}
