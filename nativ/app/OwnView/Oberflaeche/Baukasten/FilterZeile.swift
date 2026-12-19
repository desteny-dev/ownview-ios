import SwiftUI

/// Die eine Filterzeile jeder Seite (Auftrag D3R Punkt 2, Nachtrag D3R Punkt 4). Jede Seite hat dasselbe Gerüst: Kopf,
/// Hauptbox, genau EINE Filterzeile direkt darunter, Inhalt. Die Zeile ist überall gleich hoch (`Mass.filterZeile`) und hat oben
/// und unten denselben kleinen Abstand (`Abstand.umFilterZeile`); die Seite selbst setzt keinen Abstand um sie (ihr Stapel hat
/// dort `spacing: 0`). Inhalt: links die Auswahl (Pillen, Zeitraum), `Spacer`, rechts die Schalter. Nie eine zweite Zeile: Passt
/// sie nicht (kleines iPhone, vier Pillen), lässt sie sich seitlich schieben.
/// `nativ/werkzeug/vor_push.mjs` Regel 17 prüft, dass eine Seite höchstens eine `FilterZeile` baut und Pillen und Schalter nur
/// darin stehen.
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
        .padding(.vertical, Abstand.umFilterZeile)
    }

    private var zeile: some View {
        HStack(spacing: Abstand.s8) {
            inhalt
        }
    }
}

/// Ein Filter als Pille mit Apple-Menü (wie die Pille „Zeitraum“): das Menü zeigt die Wahl als Liste mit Haken, die Pille ein
/// kurzes Wort („Alle“, „Offen“, „Backstube“). Steht nur in einer `FilterZeile`.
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

/// Pille mit dem Namen des Zeitraums („Dezember“, „7.12.2026 – 13.12.2026“), die selbst das Menü ist: ein Tipp öffnet Woche,
/// Monat, Jahr (Auftrag D3R Punkt 2, Kalender). Lädt der Name noch, steht das Wort der Auswahl („Monat“).
struct ZeitraumNamePille: View {
    let name: Wert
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
            Pille(wort: wort, schrumpft: 0.8)
        }
        .accessibilityIdentifier(kennung)
        .accessibilityLabel("Zeitraum: \(wort), \(auswahl.name)")
    }

    private var wort: String {
        name.zustand == .wert ? (name.text ?? auswahl.name) : auswahl.name
    }
}
