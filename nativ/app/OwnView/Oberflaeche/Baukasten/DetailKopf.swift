import SwiftUI

/// Der gemeinsame Kopf jeder geöffneten Seite (Auftrag D3S Punkt 6): der Titel steht direkt rechts neben dem runden
/// Zurück-Knopf, links bündig, auf gleicher Höhe, nie mittig und nie groß darunter. Apple setzt den Titel einer Leiste mittig;
/// darum steht er hier als eigenes Element links (`.topBarLeading`, ohne eigenes Glas) und die Mitte bleibt leer. Der
/// `navigationTitle` bleibt für VoiceOver und das Menü des Zurück-Knopfs.
/// `nativ/werkzeug/vor_push.mjs` Regel 19 lässt `.navigationTitle` und `.navigationBarTitleDisplayMode` nur in dieser Datei zu
/// und verlangt hier den Titel links (`.topBarLeading` mit `.sharedBackgroundVisibility(.hidden)` und fester Breite).
///
/// Feste Breite (Lauf 50510655815): Die Leiste gibt einem Element links nur wenig Platz; ohne eigene Breite kürzte iOS den
/// Titel auf „Tr…“. Darum misst ein unsichtbarer Text die volle Breite des Titels in einer Zeile, und das Element bekommt
/// genau diese Breite, höchstens aber die Seite ohne Zurück-Knopf, Ränder und Platz für einen Knopf rechts
/// (`Mass.kopfReserve`). Erst ein Titel, der auch dann nicht passt, wird am Ende gekürzt.
private struct DetailKopf: ViewModifier {
    let titel: String
    @State private var titelBreite: CGFloat = 0
    @State private var seitenBreite: CGFloat = 0

    /// Breite des Titels: so breit wie der Text, höchstens der freie Platz neben dem Zurück-Knopf.
    private var titelPlatz: CGFloat {
        min(titelBreite.rounded(.up) + 1, max(0, seitenBreite - Mass.kopfReserve))
    }

    func body(content: Content) -> some View {
        content
            .background(alignment: .topLeading) {
                Text(titel)
                    .schrift(.kopf)
                    .lineLimit(1)
                    .fixedSize()
                    .hidden()
                    .accessibilityHidden(true)
                    .onGeometryChange(for: CGFloat.self) { geometrie in
                        geometrie.size.width
                    } action: { breite in
                        titelBreite = breite
                    }
            }
            .onGeometryChange(for: CGFloat.self) { geometrie in
                geometrie.size.width
            } action: { breite in
                seitenBreite = breite
            }
            .navigationTitle(titel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear
                        .frame(width: 1, height: 1)
                        .accessibilityHidden(true)
                }
                ToolbarItem(placement: .topBarLeading) {
                    Text(titel)
                        .schrift(.kopf)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(width: titelPlatz, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                }
                .sharedBackgroundVisibility(.hidden)
            }
    }
}

extension View {
    /// Titel einer geöffneten Seite, links bündig direkt neben dem Zurück-Knopf.
    func detailKopf(_ titel: String) -> some View {
        modifier(DetailKopf(titel: titel))
    }
}
