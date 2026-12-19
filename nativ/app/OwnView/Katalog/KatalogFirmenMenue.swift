import SwiftUI

/// Abbild des Firmen-Blatts für das Katalog-Bild `firmen_menue` (ein offenes Blatt lässt sich nicht als Bild der Seite bauen).
/// Es zeigt dasselbe `FirmenBlatt` wie die App, nur ohne Bewegung von unten: oben die Firmen-Pille, darunter das Blatt.
struct FirmenMenueBild: View {
    let zustand: AppZustand

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            FirmenPille(firma: zustand.firma, nameMax: Mass.firmenNameMax)
                .padding(.horizontal, Abstand.seitenRand)
            FirmenBlatt(zustand: zustand)
                .clipShape(RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        }
        .padding(.top, Abstand.seitenRand)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
    }
}
