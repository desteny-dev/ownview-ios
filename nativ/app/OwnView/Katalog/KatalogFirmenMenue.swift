import SwiftUI

/// Abbild des Firmen-Menüs für das Katalog-Bild `firmen_menue` (ein offenes Apple-Menü lässt sich nicht als Bild bauen).
/// Es nimmt dieselben Gruppen aus `FirmenDatei.gruppen` wie das echte Menü, in derselben Reihenfolge.
/// Das echte, offene Menü zeigt die Vorführung noch nicht.
struct FirmenMenueBild: View {
    let zustand: AppZustand

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            FirmenPille(firma: zustand.firma, nameMax: Mass.firmenNameMax)
            VStack(spacing: 0) {
                ForEach(Array(zustand.firmen.gruppen.enumerated()), id: \.element.id) { index, gruppe in
                    if index > 0 {
                        Divider()
                    }
                    ForEach(gruppe.firmen) { firma in
                        zeile(firma)
                    }
                }
                Divider()
                HStack(spacing: Abstand.s12) {
                    Image(systemName: "plus")
                        .frame(width: Mass.logoMenue, height: Mass.logoMenue)
                    Text("Firma hinzufügen")
                        .schrift(.text)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(Farbe.text.wert)
                .padding(.horizontal, Abstand.s16)
                .frame(minHeight: Mass.zeile)
            }
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
            .frame(maxWidth: 320)
            Spacer(minLength: 0)
        }
        .padding(Abstand.seitenRand)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
    }

    private func zeile(_ firma: FirmaAnsicht) -> some View {
        HStack(spacing: Abstand.s12) {
            FirmenLogo(firma: firma, kante: Mass.logoMenue)
            Text(firma.name)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: 0)
            if firma.kennung == zustand.firma?.kennung {
                Image(systemName: "checkmark")
                    .foregroundStyle(Farbe.text.wert)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, Abstand.s16)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}
