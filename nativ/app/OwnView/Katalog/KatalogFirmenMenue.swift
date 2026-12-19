import SwiftUI

/// Abbild des Firmen-Blatts für die Katalog-Bilder `firmen_menue` und `tm_firmen_*` (ein offenes Blatt lässt sich nicht als
/// Bild der Seite bauen). Es zeigt dasselbe `FirmenBlatt` wie die App so, wie Apple es öffnet (Auftrag D3S Punkt 4): oben die
/// Seite mit der Firmen-Pille, abgedunkelt; von unten das Blatt in mittlerer Höhe mit runden oberen Ecken.
struct FirmenMenueBild: View {
    let zustand: AppZustand

    var body: some View {
        GeometryReader { flaeche in
            ZStack(alignment: .bottom) {
                FirmenPille(firma: zustand.firma, nameMax: Mass.firmenNameMax)
                    .padding(Abstand.seitenRand)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .background(Farbe.hintergrund.wert)
                rgb(FesteFarbe.schwarz).withAlphaComponent(Deckung.hinterBlatt).farbe
                    .accessibilityHidden(true)
                FirmenBlatt(zustand: zustand)
                    .frame(height: flaeche.size.height * Mass.blattMittel)
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: Ecke.blatt, topTrailingRadius: Ecke.blatt, style: .continuous))
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }
}
