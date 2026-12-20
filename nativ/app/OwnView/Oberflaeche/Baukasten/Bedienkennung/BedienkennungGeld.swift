import Foundation

/// Kennungen des Bereichs Geld mit seinen Unterseiten (Auftrag L1: nur diese Datei ändern, wenn Geld neue Kennungen braucht).
extension Bedienkennung {
    /// Die Seite Geld (die Liste, die scrollt).
    static let seiteGeld = "seite_geld"
    /// Pille „Zeitraum“ auf Geld.
    static let zeitraumPille = "zeitraum_pille"

    // MARK: Geld (Auftrag N10)

    /// Das Feld „Schulden“ in der Geld-Box (öffnet die Seite Schulden).
    static let geldSchuldenFeld = "geld_schulden_feld"
    /// Die vier Kacheln unter der Geld-Box (Nachtrag D3R: Transaktionen, Dokumente, Fixkosten, Schulden).
    static let geldKachelTransaktionen = "geld_kachel_transaktionen"
    static let geldKachelDokumente = "geld_kachel_dokumente"
    static let geldKachelFixkosten = "geld_kachel_fixkosten"
    static let geldKachelSchulden = "geld_kachel_schulden"
    /// Die vier Unterseiten (von rechts aus der Seite Geld).
    static let seiteGeldTransaktionen = "seite_geld_transaktionen"
    static let seiteGeldFixkosten = "seite_geld_fixkosten"
    static let seiteGeldSchulden = "seite_geld_schulden"
    /// Auftrag D3G: die Filter unter der Kopf-Box der Unterseiten (Zeitraum, Einnahmen/Ausgaben, Rhythmus, Offen/Erledigt).
    static let geldFilterZeitraum = "geld_filter_zeitraum"
    static let geldFilterRichtung = "geld_filter_richtung"
    static let geldFilterRhythmus = "geld_filter_rhythmus"
    static let geldFilterStand = "geld_filter_stand"
    /// Nachtrag D3R: Filter „Abteilung“ und (nur Holding) „Unternehmen“ in Transaktionen.
    static let geldFilterAbteilung = "geld_filter_abteilung"
    static let geldFilterUnternehmen = "geld_filter_unternehmen"
    /// Die Box einer Person (Schulden); sie öffnet ihre Seite.
    static let geldPersonBox = "geld_person_box"
    /// Die Seite einer Person.
    static let seiteGeldPerson = "seite_geld_person"
    /// Auftrag D4B: die Büroklammer an einer Buchung in Transaktionen (öffnet das angehängte Dokument).
    static let geldBuchungDokument = "geld_buchung_dokument"
}
