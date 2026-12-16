import Observation
import SwiftUI

/// Die vier Bereiche der Tab-Leiste.
enum Bereich: String, CaseIterable, Hashable, Sendable {
    case start, kalender, ziele, geld

    var name: String {
        switch self {
        case .start: return "Start"
        case .kalender: return "Kalender"
        case .ziele: return "Ziele"
        case .geld: return "Geld"
        }
    }

    var symbol: String {
        switch self {
        case .start: return "house"
        case .kalender: return "calendar"
        case .ziele: return "flag"
        case .geld: return "wallet.bifold"
        }
    }

    /// Farbe des aktiven Tabs in Variante A (VORGABE §12, V4): Start in Textfarbe, sonst die Fläche des Bereichs.
    var tabFarbe: UIColor {
        switch self {
        case .start: return Farbe.text.ui
        case .kalender: return BereichFarbe.blau.flaeche
        case .ziele: return BereichFarbe.violett.flaeche
        case .geld: return BereichFarbe.gold.flaeche
        }
    }
}

/// Seiten, die von rechts hereinkommen (in N1 noch leer, nur mit Titel).
enum Unterseite: String, Hashable, Sendable {
    case verlauf, alleFirmen, team, firmenSeite, neueFirma

    var titel: String {
        switch self {
        case .verlauf: return "Verlauf"
        case .alleFirmen: return "Alle Firmen"
        case .team: return "Team"
        case .firmenSeite: return "Firmen-Seite"
        case .neueFirma: return "Neue Firma"
        }
    }
}

/// Blätter von unten.
enum Blatt: String, Identifiable, Sendable {
    case konto, neu

    var id: String { rawValue }
}

/// Varianten für Jonathan (VORGABE §12). Gebaut wird A; B gibt es nur im Seiten-Katalog.
enum KopfVariante: Sendable {
    /// „+“, Verlauf, Konto.
    case a
    /// Nur „+“ und Konto; der Verlauf steht im Firmen-Menü.
    case b
}

enum TabFarbVariante: Sendable {
    /// Aktiver Tab in der Farbe seines Bereichs.
    case a
    /// Aktiver Tab immer Blau.
    case b
}

enum LeerVariante: Sendable {
    /// Blass: zarte Farbe, halbe Höhe, ein „+“-Eingang.
    case a
    /// Kräftig: voller Verlauf, volle Höhe.
    case b
}

/// Alles, was die Oberfläche gerade zeigt. Der Seiten-Katalog baut sich je Eintrag einen eigenen Zustand.
@MainActor
@Observable
final class AppZustand {
    let firmen: FirmenDatei

    var tab: Bereich = .start
    /// Die aktive Firma. Ein Wechsel lädt ihre Daten.
    var firmaKennung: String {
        didSet {
            if firmaKennung != oldValue {
                ladeDaten()
            }
        }
    }

    var start: StartAnsicht = .laedt
    var kalender: KalenderAnsicht = .laedt
    var ziele: ZieleAnsicht = .laedt
    var geld: GeldAnsicht = .laedt

    /// Zeitraum der Pille auf Geld.
    var zeitraum: Zeitraum = .monat
    /// Pille auf Kalender (Woche oder Monat).
    var kalenderZeitraum: Zeitraum = .monat
    /// Kalender: Liste statt Raster.
    var kalenderListe = false
    /// Ziele: Kalender statt Liste.
    var zieleKalender = false
    /// Ziele: gewählter Personen-Filter (nil = „Alle“).
    var zielePerson: String?

    var kopf: KopfVariante = .a
    var tabFarbe: TabFarbVariante = .a
    var leer: LeerVariante = .a

    var blatt: Blatt?
    /// Breite des Fensters (für die Länge des Firmen-Namens im Kopf). 0 = noch nicht gemessen (gilt als schmal).
    var breite: CGFloat = 0

    var pfadStart: [Unterseite] = []
    var pfadKalender: [Unterseite] = []
    var pfadZiele: [Unterseite] = []
    var pfadGeld: [Unterseite] = []

    init(firmen: FirmenDatei = BeispielDaten.firmen()) {
        self.firmen = firmen
        firmaKennung = firmen.firmen.first?.kennung ?? ""
        ladeDaten()
    }

    /// Die aktive Firma (oder nil, wenn es keine gibt).
    var firma: FirmaAnsicht? {
        firmen.firmen.first { $0.kennung == firmaKennung } ?? firmen.firmen.first
    }

    /// Farbe des aktiven Tabs.
    var tabTint: Color {
        switch tabFarbe {
        case .a: return Color(uiColor: tab.tabFarbe)
        case .b: return Color(uiColor: BereichFarbe.blau.flaeche)
        }
    }

    /// Öffnet eine Seite von rechts im aktiven Tab.
    func oeffne(_ seite: Unterseite) {
        switch tab {
        case .start: pfadStart.append(seite)
        case .kalender: pfadKalender.append(seite)
        case .ziele: pfadZiele.append(seite)
        case .geld: pfadGeld.append(seite)
        }
    }

    /// Lädt die Beispiel-Daten der aktiven Firma.
    func ladeDaten() {
        guard let firma else {
            return
        }
        start = BeispielDaten.start(firma.daten.start)
        kalender = BeispielDaten.kalender(firma.daten.kalender)
        ziele = BeispielDaten.ziele(firma.daten.ziele)
        geld = BeispielDaten.geld(firma.daten.geld)
    }
}
