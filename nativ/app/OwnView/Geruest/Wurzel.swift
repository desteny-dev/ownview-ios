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
                NeuBlatt(zustand: zustand)
            case .termin:
                NeuTerminBlatt(zustand: zustand)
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
/// Auftrag N14: hat ein Vorgang (Zeit, Schritt) nicht geklappt, steht hier zuerst sein Satz, mit ✕ zum Schließen.
struct AbrufHinweis: View {
    let zustand: AppZustand

    var body: some View {
        if let meldung = zustand.meldung {
            AktionMeldung(satz: meldung) { zustand.meldung = nil }
        } else if zustand.keineVerbindung {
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

/// Der Satz eines Vorgangs, der nicht geklappt hat (403, ohne Netz, 409 …). Nichts wird still verworfen: der Satz bleibt
/// stehen, bis man ✕ tippt oder der nächste Vorgang beginnt.
struct AktionMeldung: View {
    let satz: String
    let schliessen: @MainActor () -> Void

    var body: some View {
        HStack(spacing: Abstand.s8) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(Farbe.nebentext.wert)
                .accessibilityHidden(true)
            Text(satz)
                .schrift(.klein)
                .foregroundStyle(Farbe.text.wert)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: schliessen) {
                Image(systemName: "xmark")
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Hinweis schließen")
        }
        .padding(.leading, Abstand.innenRand)
        .frame(maxWidth: .infinity)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.aktionMeldung)
    }
}
