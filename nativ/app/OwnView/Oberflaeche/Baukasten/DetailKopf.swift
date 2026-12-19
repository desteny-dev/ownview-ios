import SwiftUI

/// Der gemeinsame Kopf jeder geöffneten Seite (Auftrag D3S Punkt 6): der Titel steht direkt rechts neben dem runden
/// Zurück-Knopf, links bündig, auf gleicher Höhe, nie mittig und nie groß darunter. Apple setzt den Titel einer Leiste mittig;
/// darum steht er hier als eigenes Element links (`.topBarLeading`, ohne eigenes Glas) und die Mitte bleibt leer. Der
/// `navigationTitle` bleibt für VoiceOver und das Menü des Zurück-Knopfs.
/// `nativ/werkzeug/vor_push.mjs` Regel 19 lässt `.navigationTitle` und `.navigationBarTitleDisplayMode` nur in dieser Datei zu
/// und verlangt hier den Titel links (`.topBarLeading` mit `.sharedBackgroundVisibility(.hidden)`).
private struct DetailKopf: ViewModifier {
    let titel: String

    func body(content: Content) -> some View {
        content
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
