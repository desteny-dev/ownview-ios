import SwiftUI

/// Ziele (VORGABE §8), in N1 nur Hauptbox und Filter-Zeile: Hauptbox „Erledigt“ (Zahl in %, kleiner Ring,
/// Feld „Meine offenen“ und Feld „Überfällig“ oder „Nächste Frist“), darunter „Alle“ und die Personen als Pillen und
/// der Umschalter Liste/Kalender. Leer: die Hauptbox ist blass und flach (VORGABE §12, V3, entschieden).
/// Alle Texte kommen fertig aus der Antwort des Servers (`ZieleAnsicht`); die Seite rechnet nichts.
struct ZieleSeite: View {
    @Bindable var zustand: AppZustand

    private var daten: ZieleAnsicht { zustand.ziele }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                hauptbox
                filterZeile
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteZiele)
    }

    @ViewBuilder
    private var hauptbox: some View {
        let box = daten.hauptbox
        if box.erledigt.istLeer {
            HauptboxBlass(bereich: .violett, titel: box.titel, plusWort: "Ziel")
        } else {
            Hauptbox(verlauf: .ziele, titel: box.titel) {
                HStack(alignment: .center, spacing: Abstand.s12) {
                    HauptboxZahl(wert: box.erledigt, verlauf: .ziele, plusWort: "Ziel")
                    Spacer(minLength: 0)
                    Ring(
                        wert: box.erledigt,
                        farbe: HauptboxVerlauf.ziele.schrift,
                        zahlFarbe: HauptboxVerlauf.ziele.schrift,
                        groesse: Mass.ringKlein,
                        strich: Mass.ringKleinStrich,
                        zeigeZahl: false
                    )
                }
                FeldZeile {
                    Feld(beschriftung: "Meine offenen", wert: box.meineOffenen, farbe: BereichFarbe.violett.schrift, plusWort: "Ziel")
                } rechts: {
                    fristFeld(box.frist)
                }
            }
        }
    }

    /// Zweites Feld: „Überfällig“ mit Anzahl, „Nächste Frist“ mit Datum oder „keine“, sonst nichts.
    @ViewBuilder
    private func fristFeld(_ frist: ZieleFrist) -> some View {
        switch frist {
        case .leer:
            Color.clear
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        case .ueberfaellig(let titel, let anzahl, _, _):
            Feld(beschriftung: titel, wert: anzahl, farbe: BereichFarbe.rot.schrift, plusWort: "Ziel")
        case .naechsteFrist(let titel, _, let frist):
            Feld(beschriftung: titel, wert: .text(frist.datum), farbe: BereichFarbe.violett.schrift, plusWort: "Ziel")
        case .keine(let titel, let text):
            Feld(beschriftung: titel, wert: .text(text), farbe: BereichFarbe.violett.schrift, plusWort: "Ziel")
        }
    }

    private var filterZeile: some View {
        HStack(spacing: Abstand.s8) {
            ScrollView(.horizontal) {
                HStack(spacing: Abstand.s8) {
                    FilterPille(wort: "Alle", person: nil, gewaehlt: zustand.zielePerson == nil) {
                        zustand.zielePerson = nil
                    }
                    ForEach(daten.filter.personen) { eintrag in
                        let person = eintrag.ansicht
                        FilterPille(wort: person.vorname, person: person, gewaehlt: zustand.zielePerson == person.kennung) {
                            zustand.zielePerson = person.kennung
                        }
                    }
                }
            }
            .scrollIndicators(.hidden)
            RundSchalter(
                symbol: zustand.zieleKalender ? "list.bullet" : "calendar",
                beschriftung: zustand.zieleKalender ? "Als Liste" : "Als Kalender"
            ) {
                zustand.zieleKalender.toggle()
            }
        }
    }
}
