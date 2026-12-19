import SwiftUI

// Die vier Kacheln unter der Geld-Box (Auftrag N10, seit D3G als Raster 2 × 2): Transaktionen, Fixkosten, Schulden, Abteilungen.
// Alle gleich groß und gleich gebaut: Kopf mit Symbol und „›“, darunter genau eine Zahl (`GeldRechnung.kachel`). Jede öffnet beim
// Tippen ihre eigene Seite (`GeldUnterseiten.swift`). Die Beträge kommen fertig aus der Antwort. Keine Schrift unter 13.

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


/// Eine Kachel unter der Geld-Box (Auftrag D3G Punkt 2): weiß, oben links das Symbol-Feld, oben rechts genau eine Zahl,
/// darunter über die volle Breite der Titel mit „›“ (wie die Listen-Kacheln von Erinnerungen). So passt „Transaktionen“
/// auch auf dem kleinen iPhone ganz. Leer: „+ Wort“ in Gold; lädt: grauer Platzhalter. Alle vier gleich hoch.
struct GeldSeitenKachel: View {
    let unterseite: GeldUnterseite
    let inhalt: GeldKachelInhalt
    let kennung: String
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                HStack(alignment: .center, spacing: Abstand.s8) {
                    SymbolFeld(symbol: unterseite.symbol, bereich: .gold)
                    Spacer(minLength: 0)
                    wert
                }
                HStack(spacing: Abstand.s4) {
                    Text(unterseite.titel)
                        .schrift(.kopf, schrumpft: 0.8)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .schrift(.kleinFett)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .accessibilityHidden(true)
                }
            }
            .padding(Abstand.innenRand)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        }
        .buttonStyle(.plain)
        .frame(minHeight: Mass.tippMin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(unterseite.titel), \(beschreibung)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(kennung)
    }

    @ViewBuilder
    private var wert: some View {
        switch inhalt {
        case .laedt:
            Platzhalter(groesse: Mass.platzhalterZahl, farbe: BereichFarbe.grau.flaeche)
        case let .zahl(text, ton):
            zeile(text, farbe: ton.farbe)
        case let .ruhig(text):
            zeile(text, farbe: Farbe.nebentext.ui)
        case let .plus(wort):
            HStack(spacing: Abstand.s4) {
                Image(systemName: "plus")
                    .schrift(.kopf)
                    .accessibilityHidden(true)
                Text(wort)
                    .schrift(.blattTitel, schrumpft: 0.6)
                    .lineLimit(1)
            }
            .foregroundStyle(BereichFarbe.gold.schrift.farbe)
        }
    }

    private func zeile(_ text: String, farbe: UIColor) -> some View {
        Text(text)
            .schrift(.blattTitel, schrumpft: 0.6)
            .foregroundStyle(farbe.farbe)
            .lineLimit(1)
    }

    private var beschreibung: String {
        switch inhalt {
        case .laedt: return "lädt"
        case let .zahl(text, _):
            return unterseite == .transaktionen ? GeldRechnung.buchungenText(Int(text) ?? 0) : text
        case let .ruhig(text): return text
        case let .plus(wort): return "noch leer, tippen für \(wort)"
        }
    }
}

/// Die vier Kacheln unter der Geld-Box als Raster 2 × 2 (Auftrag D3G): immer alle vier, je Zeile gleich hoch.
struct GeldKachelRaster: View {
    let ansicht: GeldAnsicht
    let oeffnen: @MainActor (GeldUnterseite) -> Void

    var body: some View {
        VStack(spacing: Abstand.s12) {
            HStack(spacing: Abstand.s12) {
                kachel(.transaktionen, kennung: Bedienkennung.geldKachelTransaktionen)
                kachel(.fixkosten, kennung: Bedienkennung.geldKachelFixkosten)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Abstand.s12) {
                kachel(.schulden, kennung: Bedienkennung.geldKachelSchulden)
                kachel(.abteilungen, kennung: Bedienkennung.geldKachelAbteilungen)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func kachel(_ unterseite: GeldUnterseite, kennung: String) -> some View {
        GeldSeitenKachel(unterseite: unterseite, inhalt: GeldRechnung.kachel(unterseite, ansicht), kennung: kennung) {
            oeffnen(unterseite)
        }
    }
}
