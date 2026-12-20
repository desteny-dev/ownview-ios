import SwiftUI

/// Hauptbox (VORGABE §7): volle Breite im Seitenrand, Verlauf des Bereichs. Oben der `BoxKopf` (Titel mit „›“, rechts der
/// Filter der Seite, Auftrag D3S Punkt 5), darunter der Inhalt (die Zahl in der Stufe „riesig“ und bis zu 4 Felder, 2 je Zeile).
struct Hauptbox<Inhalt: View, Filter: View>: View {
    let verlauf: HauptboxVerlauf
    let titel: String
    let inhalt: Inhalt
    let filter: Filter

    init(verlauf: HauptboxVerlauf, titel: String, @ViewBuilder inhalt: () -> Inhalt, @ViewBuilder filter: () -> Filter) {
        self.verlauf = verlauf
        self.titel = titel
        self.inhalt = inhalt()
        self.filter = filter()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            BoxKopf(titel: titel) {
                filter
            }
            inhalt
        }
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .farbFlaeche(verlauf, ecke: Ecke.hauptbox)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.hauptbox)
    }
}

extension Hauptbox where Filter == EmptyView {
    init(verlauf: HauptboxVerlauf, titel: String, @ViewBuilder inhalt: () -> Inhalt) {
        self.init(verlauf: verlauf, titel: titel, inhalt: inhalt) { EmptyView() }
    }
}

/// Kopf jeder farbigen Hauptbox (Auftrag D3S Punkt 5): links der Titel mit „›“, rechts oben der wichtigste Filter der Seite
/// (`ZeitraumPille`, `FilterMenuePille`, `RundSchalter`). Die Pillen lesen `aufVerlauf` und nehmen in der Box dieselbe Form
/// mit Glas-Grund und weißer Schrift. `nativ/werkzeug/vor_push.mjs` Regel 17 lässt Pillen nur hier (im `filter:` einer Box)
/// und in der einen kompakten `FilterZeile` darunter zu.
struct BoxKopf<Filter: View>: View {
    let titel: String
    let filter: Filter

    init(titel: String, @ViewBuilder filter: () -> Filter) {
        self.titel = titel
        self.filter = filter()
    }

    var body: some View {
        HStack(alignment: .center, spacing: Abstand.s8) {
            HauptboxTitel(titel: titel, farbe: rgb(FesteFarbe.aufTinte))
                .layoutPriority(1)
            Spacer(minLength: 0)
            filter
        }
    }
}

extension EnvironmentValues {
    /// Der Verlauf der farbigen Fläche, auf der ein Baustein gerade steht (`nil`: auf dem Seiten-Grund). Pillen und Schalter
    /// richten danach ihre Farbe (Auftrag D3S Punkt 5: gleiche Form, die Farbe passt sich der Box an).
    @Entry var aufVerlauf: HauptboxVerlauf? = nil
}

extension View {
    /// Die eine Machart jeder farbigen Fläche (Hauptbox, Kachel, Kopf-Karte, leere Hauptbox; Auftrag D3S Punkt 2):
    /// Schrift weiß, auf den hellen Verläufen (`HauptboxVerlauf.mitSchatten`, Gold und Grün) mit dezentem Schatten darunter
    /// (`Deckung.schriftSchatten`, `Mass.schattenRadius`); `nativ/werkzeug/kontrast.mjs` rechnet den Schatten mit.
    /// Dahinter der Verlauf. Setzt `aufVerlauf`, damit Pillen und Balken darin ihre Farbe kennen.
    /// `nativ/werkzeug/vor_push.mjs` Regel 22 lässt einen Verlauf als Hintergrund nur hierüber zu.
    func farbFlaeche(_ verlauf: HauptboxVerlauf, ecke: CGFloat) -> some View {
        self
            .foregroundStyle(verlauf.schrift.farbe)
            .shadow(
                color: rgb(FesteFarbe.schwarz).withAlphaComponent(verlauf.schattenDeckung).farbe,
                radius: Mass.schattenRadius, x: 0, y: Mass.schattenVersatz
            )
            .environment(\.aufVerlauf, verlauf)
            .background(verlauf.verlauf, in: RoundedRectangle(cornerRadius: ecke, style: .continuous))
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
                .schrift(.riesig, schrumpft: 0.6)
                .foregroundStyle(verlauf.schrift.farbe)
                .lineLimit(1)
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
                        .schrift(.zahl, schrumpft: 0.5)
                        .lineLimit(1)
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
