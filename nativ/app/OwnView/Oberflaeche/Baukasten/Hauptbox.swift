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
/// Schrift in Textfarbe (Version 2): Blau-Schrift dunkel (#6AA8FF) hielte auf dem zarten Grund keine 4,5 : 1.
struct HauptboxBlass: View {
    let bereich: BereichFarbe
    let titel: String
    let plusWort: String

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            HauptboxTitel(titel: titel, farbe: Farbe.text.ui)
            PlusEingang(wort: plusWort, farbe: Farbe.text.ui)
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

/// Feld in der Hauptbox (VORGABE V2 §7): Glas (Weiß mit `Deckung.glas`), Beschriftung und Wert weiß.
/// Leer: „+“ mit Wort. Unbekannt: heller Platzhalter.
struct Feld: View {
    let beschriftung: String
    let wert: Wert
    let plusWort: String

    var body: some View {
        GlasFeld {
            VStack(alignment: .leading, spacing: Abstand.s4) {
                Text(beschriftung)
                    .schrift(.neben)
                    .lineLimit(1)
                switch wert.zustand {
                case .wert:
                    Text(wert.text ?? "")
                        .schrift(.zahl)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                case .leer:
                    PlusEingang(wort: plusWort, farbe: GlasTon.schrift)
                case .unbekannt:
                    Platzhalter(groesse: Mass.platzhalterZahl, farbe: GlasTon.platzhalter)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Farben auf Glas und auf der kräftigen Hauptbox. Eigener, nicht generischer Typ:
/// statische Werte eines generischen Typs (`GlasFeld<Inhalt>`) lassen sich ohne Typ-Argument nicht ansprechen.
enum GlasTon {
    /// Schrift auf Glas: Weiß (Paar „schrift auf … glas“ in `Werte.textPaare`).
    static var schrift: UIColor { rgb(FesteFarbe.aufTinte) }
    /// Platzhalter auf Glas.
    static var platzhalter: UIColor { schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf) }
}

/// Glas-Feld in einer farbigen Fläche (VORGABE V2 §3): Weiß mit `Deckung.glas`, keine weiße Unterbox; Schrift weiß.
struct GlasFeld<Inhalt: View>: View {
    let inhalt: Inhalt

    init(@ViewBuilder inhalt: () -> Inhalt) {
        self.inhalt = inhalt()
    }

    var body: some View {
        inhalt
            .foregroundStyle(GlasTon.schrift.farbe)
            .padding(Abstand.s12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                rgb(FesteFarbe.weiss).withAlphaComponent(Deckung.glas).farbe,
                in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous)
            )
    }
}
