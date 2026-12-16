import SwiftUI

/// Geld (VORGABE §8), in N1 nur Hauptbox und Filter-Zeile: Hauptbox „Kapital“ (Betrag, Felder Einnahmen, Ausgaben,
/// Differenz, Schulden), darunter die Pille Zeitraum (Woche, Monat, Jahr). Alle Beträge kommen fertig aus den Daten.
struct GeldSeite: View {
    @Bindable var zustand: AppZustand

    private var daten: GeldAnsicht { zustand.geld }
    private var zahlen: GeldZahlen { daten.zahlen(zustand.zeitraum) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                Hauptbox(verlauf: .geld, titel: "Kapital") {
                    GeldBetrag(wert: daten.kapital, verlauf: .geld)
                    FeldZeile {
                        Feld(beschriftung: "Einnahmen", wert: zahlen.einnahmen, farbe: BereichFarbe.gruen.schrift, plusWort: "Buchung")
                    } rechts: {
                        Feld(beschriftung: "Ausgaben", wert: zahlen.ausgaben, farbe: BereichFarbe.rot.schrift, plusWort: "Buchung")
                    }
                    FeldZeile {
                        Feld(beschriftung: "Differenz", wert: zahlen.differenz, farbe: differenzFarbe, plusWort: "Buchung")
                    } rechts: {
                        Feld(beschriftung: "Schulden", wert: daten.schulden, farbe: BereichFarbe.rot.schrift, plusWort: "Schulden")
                    }
                }
                HStack {
                    ZeitraumPille(auswahl: $zustand.zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.zeitraumPille)
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteGeld)
    }

    /// Differenz: grün, wenn der Server einen Wert ab 0 liefert, sonst rot (die App rechnet nichts, sie liest nur das Vorzeichen).
    private var differenzFarbe: UIColor {
        if let wert = zahlen.differenz.wert, wert < 0 {
            return BereichFarbe.rot.schrift
        }
        return BereichFarbe.gruen.schrift
    }
}

/// Betrag der Hauptbox: Euro groß, Cent (ab dem letzten Komma) kleiner (VORGABE §7 „Geld-Zahlen“).
struct GeldBetrag: View {
    let wert: Wert
    let verlauf: HauptboxVerlauf

    var body: some View {
        if let text = wert.gezeigt {
            let teile = GeldBetrag.teile(text)
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(teile.euro)
                    .schrift(.riesig)
                Text(teile.cent)
                    .schrift(.zahl)
            }
            .foregroundStyle(verlauf.schrift.farbe)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        } else {
            HauptboxZahl(wert: wert, verlauf: verlauf, plusWort: "Kontostand")
        }
    }

    /// Teilt „5.977,50 €“ in „5.977“ und „,50 €“. Ohne Komma bleibt alles groß.
    static func teile(_ text: String) -> (euro: String, cent: String) {
        guard let komma = text.lastIndex(of: ",") else {
            return (text, "")
        }
        return (String(text[..<komma]), String(text[komma...]))
    }
}
