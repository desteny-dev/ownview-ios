import SwiftUI

/// Der gemeinsame Kopf jeder geöffneten Seite (Nachtrag D3R Punkt 5 und 6): der Titel steht klein rechts neben dem runden
/// Zurück-Knopf, auf gleicher Höhe (inline), nie groß darunter. Jede Seite, die von rechts hereinkommt, setzt ihren Titel nur
/// hierüber; `nativ/werkzeug/vor_push.mjs` Regel 19 lässt `.navigationTitle` und `.navigationBarTitleDisplayMode` nur in dieser
/// Datei zu.
private struct DetailKopf: ViewModifier {
    let titel: String

    func body(content: Content) -> some View {
        content
            .navigationTitle(titel)
            .navigationBarTitleDisplayMode(.inline)
    }
}

extension View {
    /// Titel einer geöffneten Seite, inline neben dem Zurück-Knopf.
    func detailKopf(_ titel: String) -> some View {
        modifier(DetailKopf(titel: titel))
    }
}
