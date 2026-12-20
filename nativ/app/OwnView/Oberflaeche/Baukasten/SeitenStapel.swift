import SwiftUI

/// Der eine Stapel jeder Seite (Auftrag D3S Punkt 1: ein einziges Abstandsmaß). Er setzt beide Abstände der Seiten-Ebene:
/// - zwischen allen Boxen derselbe Abstand (`Abstand.zwischenBoxen`), senkrecht hier und waagrecht in den Reihen
///   (Zeit/Geld auf Start, Kachel-Raster, Zusatz-Boxen nehmen dasselbe Maß);
/// - rundum derselbe Rand zum Bildschirm (`Abstand.seitenRand`).
/// Die Seite selbst setzt keinen Abstand zwischen ihren Boxen und keinen Rand; ihre Boxen stehen nur der Reihe nach hier drin.
/// `nativ/werkzeug/vor_push.mjs` Regel 21 lässt in Seiten keine eigene `ScrollView` für den Inhalt, keine Zahlen und keine
/// Rechnung mit `Abstand` in `padding`/`spacing` zu.
struct SeitenStapel<Inhalt: View>: View {
    let inhalt: Inhalt

    init(@ViewBuilder inhalt: () -> Inhalt) {
        self.inhalt = inhalt()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBoxen) {
                inhalt
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(Abstand.seitenRand)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
    }
}
