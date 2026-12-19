import SwiftUI

/// Die kompakte Zeile unter der Box (Auftrag D3S Punkt 5). Der wichtigste Filter steht als Pille oben rechts IN der Box
/// (`filter:` von `Hauptbox`, `LeereHauptbox`, `GeldKopfKarte`). Nur wenn eine Seite mehr Filter hat (Transaktionen: Zeitraum,
/// Buchungen, Abteilung; Kalender: blättern, Person, Liste), stehen die übrigen in genau EINER solchen Zeile direkt unter der
/// Box. Die Zeile ist überall gleich hoch (`Mass.filterZeile`); den Abstand zur Box und zum Inhalt setzt der `SeitenStapel`
/// (derselbe wie zwischen allen Boxen). Nie eine zweite Zeile: Passt sie nicht (kleines iPhone), lässt sie sich seitlich schieben.
/// `nativ/werkzeug/vor_push.mjs` Regel 17 prüft: höchstens eine `FilterZeile` je Seite und nur zusammen mit einem Filter in der
/// Box; Pillen und Schalter stehen nur in der Box (`filter:`) oder in dieser Zeile.
struct FilterZeile<Inhalt: View>: View {
    @ViewBuilder let inhalt: Inhalt

    var body: some View {
        ViewThatFits(in: .horizontal) {
            zeile
            ScrollView(.horizontal) {
                zeile
                    .fixedSize(horizontal: true, vertical: false)
            }
            .scrollIndicators(.hidden)
        }
        .frame(maxWidth: .infinity, minHeight: Mass.filterZeile, maxHeight: Mass.filterZeile, alignment: .leading)
    }

    private var zeile: some View {
        HStack(spacing: Abstand.s8) {
            inhalt
        }
    }
}

/// Ein Filter als Pille mit Apple-Menü (wie die Pille „Zeitraum“): das Menü zeigt die Wahl als Liste mit Haken, die Pille ein
/// kurzes Wort („Alle“, „Offen“, „Backstube“). Steht oben rechts in der Box oder in der `FilterZeile` darunter.
struct FilterMenuePille<Wahl: Hashable>: View {
    let titel: String
    @Binding var auswahl: Wahl
    let optionen: [Wahl]
    let name: (Wahl) -> String
    let kennung: String

    var body: some View {
        Menu {
            Picker(titel, selection: $auswahl) {
                ForEach(optionen, id: \.self) { wahl in
                    Text(name(wahl)).tag(wahl)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Pille(wort: name(auswahl))
        }
        .fixedSize()
        .accessibilityIdentifier(kennung)
        .accessibilityLabel("\(titel): \(name(auswahl))")
    }
}

/// Kleiner Pfeil in der Filterzeile (Kalender: Zeitraum zurück und vor): das Symbol klein und ohne Glas, die Tippfläche 44.
struct KleinerPfeil: View {
    let symbol: String
    let beschriftung: String
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            Image(systemName: symbol)
                .schrift(.kleinFett)
                .foregroundStyle(Farbe.text.wert)
                .frame(width: Mass.pfeilKlein, height: Mass.pfeilKlein)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(beschriftung)
    }
}
