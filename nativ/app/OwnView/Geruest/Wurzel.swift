import SwiftUI

/// Das Gerüst (VORGABE §6): Apples Tab-Leiste mit 4 Tabs, je Tab ein eigener `NavigationStack` mit dem Kopf.
/// Konto und „+“ öffnen ein Blatt von unten; es liegt über Kopf und Tab-Leiste.
struct Wurzel: View {
    @Bindable var zustand: AppZustand

    var body: some View {
        TabView(selection: $zustand.tab) {
            Tab(Bereich.start.name, systemImage: Bereich.start.symbol, value: Bereich.start) {
                TabStapel(pfad: $zustand.pfadStart, zustand: zustand) {
                    StartSeite(zustand: zustand)
                }
            }
            Tab(Bereich.kalender.name, systemImage: Bereich.kalender.symbol, value: Bereich.kalender) {
                TabStapel(pfad: $zustand.pfadKalender, zustand: zustand) {
                    KalenderSeite(zustand: zustand)
                }
            }
            Tab(Bereich.ziele.name, systemImage: Bereich.ziele.symbol, value: Bereich.ziele) {
                TabStapel(pfad: $zustand.pfadZiele, zustand: zustand) {
                    ZieleSeite(zustand: zustand)
                }
            }
            Tab(Bereich.geld.name, systemImage: Bereich.geld.symbol, value: Bereich.geld) {
                TabStapel(pfad: $zustand.pfadGeld, zustand: zustand) {
                    GeldSeite(zustand: zustand)
                }
            }
        }
        .tint(zustand.tabTint)
        .sheet(item: $zustand.blatt) { blatt in
            switch blatt {
            case .konto:
                KontoBlatt(zustand: zustand)
            case .neu:
                NeuBlatt()
            case .firmen:
                FirmenBlatt(zustand: zustand)
            }
        }
        .onGeometryChange(for: CGFloat.self) { geometrie in
            geometrie.size.width
        } action: { breite in
            zustand.breite = breite
        }
    }
}

/// Ein Tab: eigener `NavigationStack`, Kopf an der Wurzel, tiefere Seiten von rechts.
struct TabStapel<Inhalt: View>: View {
    @Binding var pfad: [Unterseite]
    let zustand: AppZustand
    let inhalt: Inhalt

    init(pfad: Binding<[Unterseite]>, zustand: AppZustand, @ViewBuilder inhalt: () -> Inhalt) {
        _pfad = pfad
        self.zustand = zustand
        self.inhalt = inhalt()
    }

    var body: some View {
        NavigationStack(path: $pfad) {
            inhalt
                .safeAreaInset(edge: .top, spacing: 0) {
                    AbrufHinweis(zustand: zustand)
                }
                .kopf(zustand)
                .navigationDestination(for: Unterseite.self) { seite in
                    switch seite {
                    case .team:
                        TeamSeite(zustand: zustand)
                    case .termin:
                        TerminSeite(zustand: zustand)
                    case .firmenSeite:
                        FirmenSeite(zustand: zustand)
                    case .verlauf, .neueFirma:
                        LeereSeite(titel: seite.titel)
                    }
                }
        }
        // Knöpfe im Kopf und im Inhalt in Textfarbe; die Farbe des aktiven Tabs setzt die TabView.
        .tint(Farbe.text.wert)
    }
}

/// Ohne Netz (Auftrag N7, VORGABE: Fehler): der letzte Stand bleibt stehen, darüber eine ruhige Zeile unter dem Kopf.
struct AbrufHinweis: View {
    let zustand: AppZustand

    var body: some View {
        if zustand.keineVerbindung {
            Text("Keine Verbindung")
                .schrift(.klein)
                .foregroundStyle(Farbe.nebentext.wert)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Abstand.s4)
                .background(Farbe.hintergrund.wert)
                .accessibilityIdentifier(Bedienkennung.keineVerbindung)
        }
    }
}
