import SwiftUI

/// Hauptbox (VORGABE §7): volle Breite im Seitenrand, Verlauf des Bereichs. Oben Titel mit „›“, darunter der Inhalt
/// (die Zahl in der Stufe „riesig“ und bis zu 4 Felder, 2 je Zeile).
struct Hauptbox<Inhalt: View>: View {
    let verlauf: HauptboxVerlauf
    let titel: String
    let inhalt: Inhalt

    init(verlauf: HauptboxVerlauf, titel: String, @ViewBuilder inhalt: () -> Inhalt) {
        self.verlauf = verlauf
        self.titel = titel
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            HauptboxTitel(titel: titel, farbe: verlauf.schrift)
            inhalt
        }
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(verlauf.verlauf, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.hauptbox)
    }
}

/// Leere Hauptbox (VORGABE §12, V3, entschieden: blass und flach): zarte Farbe des Bereichs, halbe Höhe, ein „+“-Eingang.
struct HauptboxBlass: View {
    let bereich: BereichFarbe
    let titel: String
    let plusWort: String

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            HauptboxTitel(titel: titel, farbe: bereich.schrift)
            PlusEingang(wort: plusWort, farbe: bereich.schrift)
        }
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(bereich.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.hauptbox)
    }
}

/// Titel der Hauptbox mit „›“ (17 halbfett).
struct HauptboxTitel: View {
    let titel: String
    let farbe: UIColor

    var body: some View {
        HStack(spacing: Abstand.s4) {
            Text(titel)
                .schrift(.kopf)
            Image(systemName: "chevron.right")
                .schrift(.kleinFett)
                .accessibilityHidden(true)
        }
        .foregroundStyle(farbe.farbe)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Die eine große Zahl der Hauptbox. Leer: „+“ mit Wort. Unbekannt: grauer Platzhalter.
struct HauptboxZahl: View {
    let wert: Wert
    let verlauf: HauptboxVerlauf
    var plusWort = "Eintrag"

    var body: some View {
        switch wert.zustand {
        case .wert:
            Text(wert.text ?? "")
                .schrift(.riesig)
                .foregroundStyle(verlauf.schrift.farbe)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        case .leer:
            PlusEingang(wort: plusWort, farbe: verlauf.schrift)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterRiesig, farbe: verlauf.schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
        }
    }
}

/// Zwei Felder nebeneinander (Raster der Hauptbox).
struct FeldZeile<Links: View, Rechts: View>: View {
    let links: Links
    let rechts: Rechts

    init(@ViewBuilder links: () -> Links, @ViewBuilder rechts: () -> Rechts) {
        self.links = links()
        self.rechts = rechts()
    }

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.s12) {
            links
            rechts
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Feld in der Hauptbox (VORGABE §7): helle Fläche, Beschriftung (neben), Wert (zahl) in der Schrift-Farbe seines Bereichs.
/// Leer: „+“ mit Wort. Unbekannt: grauer Platzhalter.
struct Feld: View {
    let beschriftung: String
    let wert: Wert
    let farbe: UIColor
    let plusWort: String

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s4) {
            Text(beschriftung)
                .schrift(.neben)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(1)
            switch wert.zustand {
            case .wert:
                Text(wert.text ?? "")
                    .schrift(.zahl)
                    .foregroundStyle(farbe.farbe)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            case .leer:
                PlusEingang(wort: plusWort, farbe: farbe)
            case .unbekannt:
                Platzhalter(groesse: Mass.platzhalterZahl, farbe: BereichFarbe.grau.zart)
            }
        }
        .padding(Abstand.s12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
