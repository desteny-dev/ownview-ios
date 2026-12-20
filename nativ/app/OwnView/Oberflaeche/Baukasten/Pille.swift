import SwiftUI

/// Farbe der Pillen und runden Schalter (Auftrag D3S Punkt 5): überall dieselbe Form, die Farbe passt sich an. Auf der Seite
/// Textfarbe auf der Karte; in einer farbigen Box (`farbFlaeche` setzt `aufVerlauf`) weiß auf dem Glas der Box.
enum PilleTon {
    static func schrift(_ verlauf: HauptboxVerlauf?) -> Color { verlauf.map { $0.schrift.farbe } ?? Farbe.text.wert }
    static func grund(_ verlauf: HauptboxVerlauf?) -> Color { verlauf?.glas ?? Farbe.karte.wert }
}

/// Pille (VORGABE §7): Kapsel mit Wort und Pfeil, 36 hoch, Tippfläche 44. Farbe nach `PilleTon`.
struct Pille: View {
    let wort: String
    let pfeil: Bool
    /// Darf das Wort schrumpfen (nie unter 13 pt)? Lange Zeiträume wie „7.12.2026 – 13.12.2026“ (Kalender).
    let schrumpft: CGFloat
    @Environment(\.aufVerlauf) private var aufVerlauf

    init(wort: String, pfeil: Bool = true, schrumpft: CGFloat = 1) {
        self.wort = wort
        self.pfeil = pfeil
        self.schrumpft = schrumpft
    }

    var body: some View {
        HStack(spacing: Abstand.s4) {
            Text(wort)
                .schrift(.neben, schrumpft: schrumpft)
                .lineLimit(1)
            if pfeil {
                Image(systemName: "chevron.down")
                    .schrift(.kleinFett)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(PilleTon.schrift(aufVerlauf))
        .padding(.horizontal, Abstand.s16)
        .frame(height: Mass.pille)
        .background(PilleTon.grund(aufVerlauf), in: Capsule())
        .frame(minHeight: Mass.tippMin)
        .contentShape(Rectangle())
    }
}

/// Pille mit Auswahl (Zeitraum): öffnet ein Apple-Menü an der Pille, darin ein `Picker`.
struct ZeitraumPille: View {
    @Binding var auswahl: Zeitraum
    let optionen: [Zeitraum]
    let kennung: String

    var body: some View {
        Menu {
            Picker("Zeitraum", selection: $auswahl) {
                ForEach(optionen) { zeitraum in
                    Text(zeitraum.name).tag(zeitraum)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Pille(wort: auswahl.name)
        }
        .accessibilityIdentifier(kennung)
        .accessibilityLabel("Zeitraum: \(auswahl.name)")
    }
}

/// Runder Knopf (Umschalter Liste/Kalender): ein Symbol im Kreis, Tippfläche 44. Auf der Seite ein Glas-Knopf; oben rechts in
/// einer farbigen Box (`aufVerlauf`) ein Kreis so hoch wie die Pille, weiß auf dem Glas der Box (`PilleTon`).
struct RundSchalter: View {
    let symbol: String
    let beschriftung: String
    let aktion: @MainActor () -> Void
    @Environment(\.aufVerlauf) private var aufVerlauf

    var body: some View {
        if aufVerlauf != nil {
            Button(action: aktion) {
                Image(systemName: symbol)
                    .schrift(.kopf)
                    .foregroundStyle(PilleTon.schrift(aufVerlauf))
                    .frame(width: Mass.pille, height: Mass.pille)
                    .background(PilleTon.grund(aufVerlauf), in: Circle())
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(beschriftung)
        } else {
            Button(action: aktion) {
                Image(systemName: symbol)
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(beschriftung)
        }
    }
}

/// Kopf eines Blatts (VORGABE §9): Titel 22 fett, ✕ als Glas-Kreis rechts. Den Griff zeichnet Apple (`.presentationDragIndicator`).
struct BlattKopf: View {
    let titel: String
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Text(titel)
                .schrift(.blattTitel)
                .foregroundStyle(Farbe.text.wert)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            Button {
                schliessen()
            } label: {
                Image(systemName: "xmark")
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .frame(width: Mass.blattSchliessen, height: Mass.blattSchliessen)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Schließen")
            .accessibilityIdentifier(Bedienkennung.blattSchliessen)
        }
        .padding(.horizontal, Abstand.seitenRand)
        .padding(.top, Abstand.s24)
    }
}
