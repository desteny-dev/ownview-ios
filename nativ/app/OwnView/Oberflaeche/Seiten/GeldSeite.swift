import SwiftUI

/// Geld (VORGABE §8, Daten aus N4 `geld.schema.json`): Hauptbox mit Titel und Betrag (oder dem Eingang „Kontostand“),
/// Glas-Felder Einnahmen, Ausgaben, Differenz, Schulden; darunter die Pille Zeitraum (Woche, Monat, Jahr).
/// Alle Beträge kommen fertig aus den Daten. Auf der kräftigen Hauptbox ist alles weiß; das Vorzeichen steht im Text
/// (Grün oder Rot hielte dort keine 4,5 : 1, Bericht D1).
struct GeldSeite: View {
    @Bindable var zustand: AppZustand

    private var box: GeldHauptbox { zustand.geld.hauptbox }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                hauptbox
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

    /// Ohne Kontostand (Eingang „Kontostand“): blasse Hauptbox wie bei Ziele und Kalender (VORGABE §12, V3).
    @ViewBuilder
    private var hauptbox: some View {
        if let eingang = box.eingang {
            HauptboxBlass(bereich: .gold, titel: box.titel.gezeigt ?? "Kapital", plusWort: eingang)
        } else {
            Hauptbox(verlauf: .geld, titel: box.titel.gezeigt ?? "Kapital") {
                GeldBetrag(wert: box.zahl, verlauf: .geld)
                FeldZeile {
                    Feld(beschriftung: "Einnahmen", wert: box.einnahmen, plusWort: "Buchung")
                } rechts: {
                    Feld(beschriftung: "Ausgaben", wert: box.ausgaben, plusWort: "Buchung")
                }
                FeldZeile {
                    Feld(beschriftung: "Differenz", wert: box.differenz, plusWort: "Buchung")
                } rechts: {
                    Feld(beschriftung: "Schulden", wert: box.schulden, plusWort: "Schulden")
                }
            }
        }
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
