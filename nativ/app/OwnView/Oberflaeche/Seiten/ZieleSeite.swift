import SwiftUI

/// Ziele (VORGABE §8, Auftrag N9, neu gedacht in D3R Punkt 5): Hauptbox „x von y Hauptziele erledigt“ mit der Prozentzahl
/// darunter (genau x/y) und den Feldern „Als Nächstes“ und „Fällig“; darunter die eine Filterzeile (Pille „Alle“ / Person,
/// Umschalter Liste/Kalender), darunter die offenen Hauptziele. Erledigte Hauptziele stehen nicht in der Liste, sondern hinter
/// der Zeile „Erledigt · n Ziele ›“ am Ende. Ganz unten ruhig die Zusatz-Boxen. Ein Tipp auf eine Karte öffnet die Ziel-Seite.
/// Leer: die leere Hauptbox „Erstes Ziel“ und direkt darunter die Zusatz-Boxen, kein zweiter Hinweis mit derselben Aktion.
/// Gezählt wird in `ZieleRechnung` (direkte Unterziele, überall gleich), nie aus der Hauptbox der Antwort allein.
struct ZieleSeite: View {
    @Bindable var zustand: AppZustand
    /// Kennung des geöffneten Ziels; die Seite selbst kommt über `navigationDestination(item:)` von rechts herein.
    @State private var geoeffnet: String?
    /// Die Liste der erledigten Ziele ist offen.
    @State private var zeigeErledigt: Bool

    @MainActor
    init(zustand: AppZustand) {
        self.zustand = zustand
        let vorgabe = ZieleVorgabe.ziel(fuer: zustand)
        _geoeffnet = State(initialValue: vorgabe == ZieleVorgabe.erledigt ? nil : vorgabe)
        _zeigeErledigt = State(initialValue: vorgabe == ZieleVorgabe.erledigt)
    }

    private var daten: ZieleAnsicht { zustand.ziele }
    private var lage: ZieleInhalt { ZieleRechnung.inhalt(daten, person: zustand.zielePerson) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hauptbox
                if lage == .keineZiele {
                    ZusatzBoxen(bereich: .violett, boxen: zusatz)
                } else {
                    filterZeile
                    inhalt
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationDestination(item: $geoeffnet) { kennung in
            ZielDetailSeite(zustand: zustand, kennung: kennung)
        }
        .navigationDestination(isPresented: $zeigeErledigt) {
            ZieleErledigtSeite(zustand: zustand)
        }
        .accessibilityIdentifier(Bedienkennung.seiteZiele)
    }

    // MARK: Hauptbox

    @ViewBuilder
    private var hauptbox: some View {
        switch lage {
        case .laedt:
            ZieleKopfbox(teile: nil, naechstes: nil, laedt: true)
        case .keineZiele:
            LeereHauptbox(bereich: .violett, titel: "Ziele", wort: "Erstes Ziel", aktion: neuesZiel)
        case .keinTreffer:
            LeereHauptbox(bereich: .violett, titel: "Ziele", wort: "Neues Ziel", aktion: neuesZiel)
        case .karten(let karten):
            ZieleKopfbox(teile: ZieleRechnung.hauptziele(karten), naechstes: ZieleRechnung.alsNaechstes(karten), laedt: false)
        }
    }

    /// Zusatz-Boxen der Ziele: nur, was die Web-App schon kann. Personen zuweisen („Verantwortlich“) gibt es in der App noch
    /// nicht, die Box öffnet die Web-App.
    private var zusatz: [ZusatzBox] {
        [ZusatzBox(symbol: "person.badge.plus", name: "Person zuweisen", ziel: .web("/"))]
    }

    // MARK: Filter

    /// Die eine Filterzeile (Auftrag D3R Punkt 2): links die Menü-Pille „Alle“ / Person (nur wenn es Personen gibt), rechts der
    /// Umschalter Liste/Kalender.
    private var filterZeile: some View {
        FilterZeile {
            if !daten.filter.personen.isEmpty {
                ZielePersonPille(auswahl: $zustand.zielePerson, personen: daten.filter.personen)
                    .fixedSize()
            }
            Spacer(minLength: 0)
            RundSchalter(
                symbol: zustand.zieleKalender ? "list.bullet" : "calendar",
                beschriftung: zustand.zieleKalender ? "Als Liste" : "Als Kalender"
            ) {
                zustand.zieleKalender.toggle()
            }
            .accessibilityIdentifier(Bedienkennung.zieleListeSchalter)
        }
    }

    // MARK: Inhalt

    @ViewBuilder
    private var inhalt: some View {
        switch lage {
        case .laedt:
            ZielLaedtKarte()
        case .keineZiele:
            EmptyView()
        case .keinTreffer(let person):
            ZielKeinTrefferKarte(person: person) {
                zustand.zielePerson = nil
            }
            ZusatzBoxen(bereich: .violett, boxen: zusatz, amEnde: true)
        case .karten(let karten):
            let offen = ZieleRechnung.offeneZiele(karten)
            let erledigt = ZieleRechnung.erledigteZiele(karten)
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                if zustand.zieleKalender {
                    ZielKalenderAnsicht(karten: offen) { kennung in
                        geoeffnet = kennung
                    }
                } else if !offen.isEmpty {
                    ZielKartenListe(karten: offen, zustand: zustand) { karte in
                        geoeffnet = karte.kennung
                    }
                }
                if !erledigt.isEmpty {
                    ZieleErledigtZeile(anzahl: erledigt.count) {
                        zeigeErledigt = true
                    }
                }
            }
            ZusatzBoxen(bereich: .violett, boxen: zusatz, amEnde: true)
        }
    }

    /// Die leere Hauptbox öffnet das Blatt „Neu“ (dort steht die Box „Ziel“), wie das „+“ im Kopf.
    private func neuesZiel() {
        zustand.blatt = .neu
    }
}
