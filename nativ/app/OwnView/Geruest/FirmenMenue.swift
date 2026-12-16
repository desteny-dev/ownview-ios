import SwiftUI

/// Das Firmen-Menü (VORGABE §6): die Firmen (Logo, Name, Haken bei der aktiven) · „Alle Firmen“ · Trennlinie ·
/// „Team“ · „Firmen-Seite“ · Trennlinie · „Neue Firma“. Die Beschriftung ist die Firmen-Pille (Logo, Name, kleiner Pfeil).
struct FirmenMenue: View {
    @Bindable var zustand: AppZustand

    var body: some View {
        Menu {
            Picker("Firma", selection: $zustand.firmaKennung) {
                ForEach(zustand.firmen.firmen) { firma in
                    Label {
                        Text(firma.name)
                    } icon: {
                        FirmenLogo.bild(firma: firma, kante: Mass.logoMenue)
                    }
                    .tag(firma.kennung)
                }
            }
            .pickerStyle(.inline)
            Button("Alle Firmen", systemImage: "square.grid.2x2") {
                zustand.oeffne(.alleFirmen)
            }
            if zustand.kopf == .b {
                Button("Verlauf", systemImage: "clock.arrow.circlepath") {
                    zustand.oeffne(.verlauf)
                }
            }
            Divider()
            Button("Team", systemImage: "person.2") {
                zustand.oeffne(.team)
            }
            Button("Firmen-Seite", systemImage: "building.2") {
                zustand.oeffne(.firmenSeite)
            }
            Divider()
            Button("Neue Firma", systemImage: "plus") {
                zustand.oeffne(.neueFirma)
            }
        } label: {
            FirmenPille(firma: zustand.firma, nameMax: zustand.breite > Mass.schmalBis ? Mass.firmenNameMax : Mass.firmenNameSchmal)
        }
        .accessibilityIdentifier(Bedienkennung.firmenPille)
    }
}

/// Firmen-Pille: Logo, Name (lang: gekürzt), kleiner Pfeil nach unten.
struct FirmenPille: View {
    let firma: FirmaAnsicht?
    let nameMax: CGFloat

    var body: some View {
        HStack(spacing: Abstand.s8) {
            FirmenLogo(firma: firma, kante: Mass.logoKopf)
            Text(firma?.name ?? "")
                .schrift(.kopf)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: nameMax, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
            Image(systemName: "chevron.down")
                .schrift(.kleinFett)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Farbe.text.wert)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Firma: \(firma?.name ?? "keine")")
    }
}
