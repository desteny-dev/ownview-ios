import SwiftUI

/// Ziele (VORGABE §8), in N1 nur Hauptbox und Filter-Zeile: Hauptbox „Erledigt“ (Zahl in %, kleiner Ring,
/// Feld „Meine offenen“), darunter „Alle“ und die Personen als Pillen und der Umschalter Liste/Kalender.
/// Leer: Variante A blass, Variante B kräftig (VORGABE §12, V3).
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
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteZiele)
    }

    @ViewBuilder
    private var hauptbox: some View {
        if daten.erledigt.istLeer, zustand.leer == .a {
            HauptboxBlass(bereich: .violett, titel: "Erledigt", plusWort: "Ziel")
        } else {
            Hauptbox(verlauf: .ziele, titel: "Erledigt") {
                HStack(alignment: .center, spacing: Abstand.s12) {
                    HauptboxZahl(wert: daten.erledigt, verlauf: .ziele, plusWort: "Ziel")
                    Spacer(minLength: 0)
                    Ring(
                        wert: daten.erledigt,
                        farbe: HauptboxVerlauf.ziele.schrift,
                        zahlFarbe: HauptboxVerlauf.ziele.schrift,
                        groesse: Mass.ringKlein,
                        strich: Mass.ringKleinStrich,
                        zeigeZahl: false
                    )
                }
                FeldZeile {
                    Feld(beschriftung: "Meine offenen", wert: daten.meineOffenen, farbe: BereichFarbe.violett.schrift, plusWort: "Ziel")
                } rechts: {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private var filterZeile: some View {
        HStack(spacing: Abstand.s8) {
            ScrollView(.horizontal) {
                HStack(spacing: Abstand.s8) {
                    FilterPille(wort: "Alle", person: nil, gewaehlt: zustand.zielePerson == nil) {
                        zustand.zielePerson = nil
                    }
                    ForEach(daten.personen) { person in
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
