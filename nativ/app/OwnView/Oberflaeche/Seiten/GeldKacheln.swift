import SwiftUI

// Die vier Kacheln unter der Geld-Box (Nachtrag D3R Punkt 2, Raster 2 × 2): oben Transaktionen und Dokumente als Knöpfe ohne
// Zahl, unten Fixkosten und Schulden mit genau einer Zahl (`GeldRechnung.kachelZahl`). Alle sind die gemeinsame `Kachel` im
// Gold der Geld-Box. Jede öffnet beim Tippen ihre eigene Seite (`GeldUnterseiten.swift`). Die Beträge kommen fertig aus der
// Antwort. Keine Schrift unter 13.

extension GeldTon {
    /// Farbe auf weißem oder dunklem Grund: Plus grün, Minus rot, sonst Textfarbe.
    var farbe: UIColor {
        switch self {
        case .plus: return BereichFarbe.gruen.schrift
        case .minus: return BereichFarbe.rot.schrift
        case .neutral: return Farbe.text.ui
        }
    }

    /// Farbe auf dem Gold-Verlauf der Geld-Box.
    func farbe(auf verlauf: HauptboxVerlauf) -> UIColor {
        switch self {
        case .plus: return verlauf.plus
        case .minus: return verlauf.minus
        case .neutral: return verlauf.schrift
        }
    }
}

/// Eine Buchung als Zeile (in einer Unterbox, D3G): links Name und darunter die Kategorie (bei Import mit „· Import“), rechts der Betrag in der Farbe des Vorzeichens.
struct GeldBuchungZeile: View {
    let buchung: GeldBuchung

    var body: some View {
        let ton = GeldRechnung.ton(buchung.betrag)
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(buchung.titel)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                    .truncationMode(.tail)
                let unterzeile = GeldRechnung.unterzeile(buchung)
                if !unterzeile.isEmpty {
                    Text(unterzeile)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: Abstand.s8)
            Text(buchung.betrag.gezeigt ?? "")
                .schrift(.kopf)
                .foregroundStyle(ton.farbe.farbe)
                .lineLimit(1)
                .layoutPriority(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(GeldBuchungZeile.beschreibung(buchung))
    }

    /// Für VoiceOver: „Büromiete Hafenstraße, Miete und Wohnen, Import, −950,00 €“.
    static func beschreibung(_ buchung: GeldBuchung) -> String {
        [buchung.titel, buchung.art, GeldRechnung.quelle(buchung) ?? "", buchung.betrag.gezeigt ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}


/// Die vier Kacheln unter der Geld-Box als Raster 2 × 2: immer alle vier, je Zeile gleich hoch.
struct GeldKachelRaster: View {
    let ansicht: GeldAnsicht
    let oeffnen: @MainActor (GeldUnterseite) -> Void

    var body: some View {
        VStack(spacing: Abstand.zwischenKacheln) {
            HStack(spacing: Abstand.zwischenKacheln) {
                kachel(.transaktionen, kennung: Bedienkennung.geldKachelTransaktionen)
                kachel(.dokumente, kennung: Bedienkennung.geldKachelDokumente)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Abstand.zwischenKacheln) {
                kachel(.fixkosten, kennung: Bedienkennung.geldKachelFixkosten)
                kachel(.schulden, kennung: Bedienkennung.geldKachelSchulden)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func kachel(_ unterseite: GeldUnterseite, kennung: String) -> some View {
        let art: Kachel<EmptyView>.Art = GeldRechnung.kachelZahl(unterseite, ansicht)
            .map { .zahl($0, plusWort: unterseite.plusWort) } ?? .knopf
        return Kachel(titel: unterseite.titel, symbol: unterseite.symbol, verlauf: .geld, art: art, aktion: { oeffnen(unterseite) })
            .accessibilityIdentifier(kennung)
    }
}
