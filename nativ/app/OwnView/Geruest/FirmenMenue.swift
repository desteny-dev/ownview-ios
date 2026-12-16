import SwiftUI

/// Eine Gruppe im Firmen-Menü: eine Holding mit ihren Töchtern (die Holding selbst zuerst) oder die Firmen ohne Holding.
struct FirmenGruppe: Identifiable, Equatable {
    let id: String
    let firmen: [FirmaAnsicht]
}

extension FirmenDatei {
    /// Die Firmen fürs Menü: ein Abschnitt je Holding (sie selbst, darunter ihre Töchter), danach ein Abschnitt für alle
    /// Firmen ohne Holding. Eine Tochter, deren Holding nicht in der Liste steht, zählt zu den Firmen ohne Holding.
    var gruppen: [FirmenGruppe] {
        let kennungen = Set(firmen.map(\.kennung))
        var gruppen: [FirmenGruppe] = []
        var einzeln: [FirmaAnsicht] = []
        for firma in firmen {
            if let holding = firma.holding {
                if !kennungen.contains(holding) {
                    einzeln.append(firma)
                }
                continue
            }
            let toechter = firmen.filter { $0.holding == firma.kennung }
            if toechter.isEmpty {
                einzeln.append(firma)
            } else {
                gruppen.append(FirmenGruppe(id: firma.kennung, firmen: [firma] + toechter))
            }
        }
        if !einzeln.isEmpty {
            gruppen.append(FirmenGruppe(id: "ohne-holding", firmen: einzeln))
        }
        return gruppen
    }
}

/// Das Firmen-Menü (Nachtrag N1B): nur die Firmen, gruppiert nach Holding (Haken bei der aktiven), dann „Firma hinzufügen“.
/// Die Beschriftung ist die Firmen-Pille (Logo, Name, kleiner Pfeil). Team, Firmen-Seite und Verlauf stehen nicht hier:
/// Team öffnet die Kachel „Gerade da“, Firmen-Seite und Verlauf stehen im Konto-Blatt.
struct FirmenMenue: View {
    @Bindable var zustand: AppZustand

    var body: some View {
        Menu {
            ForEach(zustand.firmen.gruppen) { gruppe in
                Section {
                    Picker("Firma", selection: $zustand.firmaKennung) {
                        ForEach(gruppe.firmen) { firma in
                            Label {
                                Text(firma.name)
                            } icon: {
                                FirmenLogo.bild(firma: firma, kante: Mass.logoMenue)
                            }
                            .tag(firma.kennung)
                        }
                    }
                    .pickerStyle(.inline)
                }
            }
            Divider()
            Button("Firma hinzufügen", systemImage: "plus") {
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
