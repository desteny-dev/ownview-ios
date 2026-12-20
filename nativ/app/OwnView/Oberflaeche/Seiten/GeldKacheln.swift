import SwiftUI

// Die vier Kacheln unter der Geld-Box (Nachtrag D3R Punkt 2, Raster 2 × 2): oben Transaktionen und Dokumente als Knöpfe ohne
// Zahl, unten Fixkosten und Schulden mit genau einer Zahl (`GeldRechnung.kachelZahl`). Alle sind die gemeinsame `Kachel` im
// Gold der Geld-Box. Jede öffnet beim Tippen ihre eigene Seite (`GeldUnterseiten.swift`). Die Beträge kommen fertig aus der
// Antwort. Keine Schrift unter 13.

extension GeldTon {
    /// Farbe auf weißem oder dunklem Grund: Plus grün, Minus rot, sonst Textfarbe.
    var farbe: UIColor {
        switch self {
        case .plus: return BereichFarbe.smaragd.schrift
        case .minus: return BereichFarbe.rot.schrift
        case .neutral: return Farbe.text.ui
        }
    }

    /// Farbe des Zeichens auf der weißen Marke (`GeldVorzeichen`, Auftrag D3U): in hell und dunkel die kräftige Stufe, weil die
    /// Marke immer weiß ist.
    var zeichenFarbe: UIColor {
        switch self {
        case .plus: return rgb(BereichFarbe.smaragd.schriftHell)
        case .minus: return rgb(BereichFarbe.rot.schriftHell)
        case .neutral: return rgb(BereichFarbe.grau.schriftHell)
        }
    }
}

/// Eine Buchung als Zeile (in einer Unterbox, D3G): links Name und darunter die Kategorie (bei Import mit „· Import“), rechts der Betrag in der Farbe des Vorzeichens.
struct GeldBuchungZeile: View {
    let buchung: GeldBuchung
    /// Tipp auf die Büroklammer (Auftrag D4B): öffnet das angehängte Dokument. Die Büroklammer steht nur, wenn an der Buchung
    /// mindestens ein Dokument hängt (`dokumente` aus der Antwort) und eine Aktion da ist.
    var bueroklammer: (@MainActor () -> Void)?

    var body: some View {
        HStack(alignment: .center, spacing: Abstand.s8) {
            zeile
            if let bueroklammer, (buchung.dokumente ?? 0) > 0 {
                Button(action: bueroklammer) {
                    Image(systemName: "paperclip")
                        .schrift(.kopf)
                        .foregroundStyle(Farbe.text.wert)
                        .frame(width: Mass.tippMin, height: Mass.tippMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dokument zu \(buchung.titel) öffnen")
                .accessibilityIdentifier(Bedienkennung.geldBuchungDokument)
            }
        }
    }

    private var zeile: some View {
        let ton = GeldRechnung.ton(buchung.betrag)
        return HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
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
        VStack(spacing: Abstand.zwischenBoxen) {
            HStack(spacing: Abstand.zwischenBoxen) {
                kachel(.transaktionen, kennung: Bedienkennung.geldKachelTransaktionen)
                kachel(.dokumente, kennung: Bedienkennung.geldKachelDokumente)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Abstand.zwischenBoxen) {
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
