import SwiftUI

/// Der eine Grund für Listen-Zeilen und Kästen auf den Seiten (Nachtrag D4B): weiß wie in Transaktionen, Ziele und Kalender
/// (`Farbe.karte`, dunkel die Karten-Farbe), mit runden Ecken der Karte. Seiten geben Zeilen und Kästen keine eigene Farbe
/// (keine zarte Bereichsfarbe); `nativ/werkzeug/vor_push.mjs` Regel 23 prüft das.
extension View {
    func weisseKarte(ecke: CGFloat = Ecke.karte) -> some View {
        background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: ecke, style: .continuous))
    }
}
