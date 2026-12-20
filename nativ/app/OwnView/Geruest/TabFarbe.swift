import SwiftUI

// Die Farben der Tab-Leiste. Eigene Datei, damit `Daten/AppZustand.swift` nur Foundation braucht (Linux-Tests, Auftrag N7).

extension Bereich {
    /// Farbe des aktiven Tabs (VORGABE §12, V4): Start in Textfarbe, sonst die Fläche des Bereichs.
    var tabFarbe: UIColor {
        switch self {
        case .start: return Farbe.text.ui
        case .kalender: return BereichFarbe.blau.flaeche
        case .ziele: return BereichFarbe.violett.flaeche
        case .geld: return BereichFarbe.gold.flaeche
        }
    }
}

extension AppZustand {
    /// Farbe des aktiven Tabs: die Farbe seines Bereichs.
    var tabTint: Color {
        Color(uiColor: tab.tabFarbe)
    }
}
