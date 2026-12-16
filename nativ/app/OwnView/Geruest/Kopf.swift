import SwiftUI

/// Der Kopf (VORGABE §6): Apples Leiste, auf jedem Tab gleich, nur hier gebaut.
/// Links die Firmen-Pille, die das Menü ist. Rechts „+“ und Verlauf in einer Glas-Kapsel, daneben einzeln das Konto.
/// Variante B (V1): rechts nur „+“ und Konto, der Verlauf steht im Firmen-Menü.
struct Kopf: ViewModifier {
    let zustand: AppZustand

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    FirmenMenue(zustand: zustand)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        zustand.blatt = .neu
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Neu")
                    .accessibilityIdentifier(Bedienkennung.neu)
                    if zustand.kopf == .a {
                        Button {
                            zustand.oeffne(.verlauf)
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                        .accessibilityLabel("Verlauf")
                        .accessibilityIdentifier(Bedienkennung.verlauf)
                    }
                }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        zustand.blatt = .konto
                    } label: {
                        KontoKreis(kuerzel: zustand.firmen.nutzer.kuerzel)
                    }
                    .accessibilityLabel("Konto")
                    .accessibilityIdentifier(Bedienkennung.konto)
                }
            }
    }
}

extension View {
    /// Setzt den Kopf an eine Tab-Wurzel.
    func kopf(_ zustand: AppZustand) -> some View {
        modifier(Kopf(zustand: zustand))
    }
}
