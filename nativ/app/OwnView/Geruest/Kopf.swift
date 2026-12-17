import SwiftUI

/// Der Kopf (VORGABE §6): Apples Leiste, auf jedem Tab gleich, nur hier gebaut.
/// Links die Firmen-Pille, die das Menü ist. Rechts höchstens zwei Knöpfe: „+“ und das Konto (Kreis mit Initialen).
/// Der Verlauf steht im Konto-Blatt. Mehr Knöpfe rechts schiebt iOS in einen Überlauf-Knopf „•••“ (Lauf 1);
/// darum prüft `nativ/werkzeug/vor_push.mjs` (Regel 8), dass hier rechts nicht mehr als zwei Knöpfe stehen.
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
