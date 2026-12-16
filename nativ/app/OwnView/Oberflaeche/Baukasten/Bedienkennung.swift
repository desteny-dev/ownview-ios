import Foundation

/// Alle Kennungen, unter denen die Vorführung (`OwnViewVorfuehrung/`) Knöpfe der App findet.
/// Die Kennungen stehen **nur hier**: Die App setzt sie mit `.accessibilityIdentifier(Bedienkennung.…)`, die Vorführung
/// sucht mit denselben Namen (die Datei gehört auch zum Ziel `OwnViewVorfuehrung`, siehe `nativ/app/project.yml`).
/// Nur Foundation, damit die Datei in beiden Zielen übersetzt.
enum Bedienkennung {
    /// Firmen-Pille im Kopf (sie ist das Menü).
    static let firmenPille = "firmen_pille"
    /// „+“ im Kopf.
    static let neu = "kopf_neu"
    /// Verlauf im Kopf.
    static let verlauf = "kopf_verlauf"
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

    /// Hauptbox einer Seite.
    static let hauptbox = "hauptbox"
    /// Pille „Zeitraum“ auf Geld.
    static let zeitraumPille = "zeitraum_pille"
    /// Pille „Monat“ auf Kalender.
    static let kalenderPille = "kalender_pille"
    /// Knopf „Start“ in der Kachel „Zeit erfassen“.
    static let zeitStart = "zeit_start"
    /// Kacheln der Start-Seite.
    static let kachelHauptziel = "kachel_hauptziel"
    static let kachelZeit = "kachel_zeit"
    static let kachelGeradeDa = "kachel_gerade_da"
    /// Karte „Heute machbar“.
    static let heuteMachbar = "heute_machbar"
}
