import SwiftUI

/// Die Seite „Termin“ (Auftrag N8): kommt per Tipp auf einen Termin im Kalender von rechts herein, mit Apples Navigation (Zurück-Pfeil
/// und Titel klein daneben, D3R Punkt 3). Oben die Hauptbox mit dem Kalenderblatt („DO 11“), dem Titel und der Zeit; darunter die Karte „Einzelheiten“
/// mit nur dem, was die Hauptbox nicht zeigt (Firma, Person).
/// Welcher Termin gezeigt wird, steht in `terminDatum` und `terminKennung` des Zustands; gesucht wird er in der Kalender-Antwort.
/// Fehlt er dort (Zeitraum wurde gewechselt), steht ein ruhiger Hinweis statt einer Null.
struct TerminSeite: View {
    let zustand: AppZustand

    /// Der Tag und der Termin aus der Kalender-Antwort.
    private var fund: (tag: KalenderTag, termin: KalenderTermin)? {
        for tag in zustand.kalender.tage ?? [] where tag.datum == zustand.terminDatum {
            if let termin = tag.termine.first(where: { $0.kennung == zustand.terminKennung }) {
                return (tag, termin)
            }
        }
        return nil
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                if let fund {
                    hauptbox(tag: fund.tag, termin: fund.termin)
                    einzelheiten(tag: fund.tag, termin: fund.termin)
                } else {
                    fehlt
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationTitle(Unterseite.termin.titel)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(Bedienkennung.seiteTermin)
    }

    private func hauptbox(tag: KalenderTag, termin: KalenderTermin) -> some View {
        Hauptbox(verlauf: .kalender, titel: "Termin") {
            HStack(alignment: .center, spacing: Abstand.s16) {
                KalenderBlatt(oben: .text(tag.wochentag.uppercased()), tag: .text("\(tag.tag)"))
                VStack(alignment: .leading, spacing: Abstand.s4) {
                    HauptboxText(wert: .text(termin.titel), schrift: .kopf, farbe: HauptboxVerlauf.kalender.schrift)
                    HauptboxText(wert: .text(termin.zeit), schrift: .klein, farbe: HauptboxVerlauf.kalender.nebenschrift)
                }
            }
        }
    }

    /// Jede Angabe genau einmal (Auftrag F1, Punkt 1): Tag und Zeit stehen schon in der Hauptbox, hier nur Firma und Person.
    /// Eine Notiz nennt die Kalender-Antwort nicht. Fehlt beides, fehlt die Karte.
    @ViewBuilder
    private func einzelheiten(tag: KalenderTag, termin: KalenderTermin) -> some View {
        let firma = zustand.firma?.name ?? ""
        let person = zustand.firmen.nutzer.name
        if !firma.isEmpty || !person.isEmpty {
            KalenderKarte(titel: "Einzelheiten") {
                VStack(spacing: 0) {
                    if !firma.isEmpty {
                        EinzelheitZeile(name: "Firma", wert: firma)
                    }
                    if !person.isEmpty {
                        if !firma.isEmpty {
                            KalenderTrenner()
                        }
                        EinzelheitZeile(name: "Person", wert: person)
                    }
                }
                .padding(.horizontal, Abstand.innenRand)
            }
        }
    }

    private var fehlt: some View {
        KalenderKarte {
            KalenderLeerZeile(text: "Dieser Termin ist in diesem Zeitraum nicht mehr zu sehen.")
        }
    }
}

/// Eine Zeile der Karte „Einzelheiten“: links der Name, rechts der Wert.
private struct EinzelheitZeile: View {
    let name: String
    let wert: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s12) {
            Text(name)
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
            Spacer(minLength: Abstand.s8)
            Text(wert)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
