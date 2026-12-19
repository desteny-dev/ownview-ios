import SwiftUI

/// Pille (VORGABE §7): Kapsel mit Wort und Pfeil, 36 hoch, Tippfläche 44.
struct Pille: View {
    let wort: String
    let pfeil: Bool
    /// Darf das Wort schrumpfen (nie unter 13 pt)? Lange Zeiträume wie „7.12.2026 – 13.12.2026“ (Kalender).
    let schrumpft: CGFloat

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
        .foregroundStyle(Farbe.text.wert)
        .padding(.horizontal, Abstand.s16)
        .frame(height: Mass.pille)
        .background(Farbe.karte.wert, in: Capsule())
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

/// Filter-Pille ohne Menü (Personen-Filter auf Ziele): gewählt mit Textfarbe als Grund.
struct FilterPille: View {
    let wort: String
    let person: PersonAnsicht?
    let gewaehlt: Bool
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s8) {
                if let person {
                    PersonenKreis(person: person, groesse: Mass.pille - Abstand.s8)
                }
                Text(wort)
                    .schrift(.neben)
                    .lineLimit(1)
            }
            .foregroundStyle(gewaehlt ? Farbe.karte.wert : Farbe.text.wert)
            .padding(.leading, person == nil ? Abstand.s16 : Abstand.s4)
            .padding(.trailing, Abstand.s16)
            .frame(height: Mass.pille)
            .background(gewaehlt ? Farbe.text.wert : Farbe.karte.wert, in: Capsule())
            .frame(minHeight: Mass.tippMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(gewaehlt ? .isSelected : [])
    }
}

/// Runder Knopf im Inhalt (Umschalter Liste/Kalender): Kreis 44 auf der Karte, ein Symbol.
struct RundSchalter: View {
    let symbol: String
    let beschriftung: String
    let aktion: @MainActor () -> Void

    var body: some View {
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
