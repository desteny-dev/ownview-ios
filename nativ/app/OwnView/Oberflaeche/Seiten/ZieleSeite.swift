import SwiftUI

/// Ziele (VORGABE §8, Auftrag N9): Hauptbox „Erledigt“ (Zahl in %, kleiner Ring, Feld „Meine offenen“ und Feld „Überfällig“ oder
/// „Nächste Frist“), darunter die Pille „Alle“ / Person mit Apple-Menü und der Umschalter Liste/Kalender, darunter die Ziel-Karten
/// mit ihren Schritten. Ein Tipp auf eine Karte öffnet die Ziel-Seite von rechts. Leer: Die Hauptbox ist blass und flach
/// (VORGABE §12, V3, entschieden), darunter steht eine Karte mit dem nächsten Schritt „+ Ziel“.
/// Alle Texte kommen fertig aus der Antwort des Servers (`ZieleAnsicht`); was der Filter übrig lässt und welche Prozent gelten,
/// entscheidet `ZieleRechnung` aus den Karten, nie die Hauptbox allein: Ohne Karten steht nie „0 %“.
struct ZieleSeite: View {
    @Bindable var zustand: AppZustand
    /// Kennung des geöffneten Ziels; die Seite selbst kommt über `navigationDestination(item:)` von rechts herein.
    @State private var geoeffnet: String?

    @MainActor
    init(zustand: AppZustand) {
        self.zustand = zustand
        _geoeffnet = State(initialValue: ZieleVorgabe.ziel(fuer: zustand))
    }

    private var daten: ZieleAnsicht { zustand.ziele }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                hauptbox
                filterZeile
                inhalt
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationDestination(item: $geoeffnet) { kennung in
            ZielDetailSeite(zustand: zustand, kennung: kennung)
        }
        .accessibilityIdentifier(Bedienkennung.seiteZiele)
    }

    // MARK: Hauptbox

    @ViewBuilder
    private var hauptbox: some View {
        let box = daten.hauptbox
        let erledigt = ZieleRechnung.erledigt(daten, person: zustand.zielePerson)
        if erledigt.istLeer {
            HauptboxBlass(bereich: .violett, titel: box.titel, plusWort: "Ziel")
        } else {
            Hauptbox(verlauf: .ziele, titel: box.titel) {
                HStack(alignment: .center, spacing: Abstand.s12) {
                    HauptboxZahl(wert: erledigt, verlauf: .ziele, plusWort: "Ziel")
                    Spacer(minLength: 0)
                    Ring(
                        wert: erledigt,
                        farbe: HauptboxVerlauf.ziele.schrift,
                        zahlFarbe: HauptboxVerlauf.ziele.schrift,
                        groesse: Mass.ringKlein,
                        strich: Mass.ringKleinStrich,
                        zeigeZahl: false,
                        spurDeckung: Deckung.ringSpurAufFarbe
                    )
                }
                FeldZeile {
                    Feld(beschriftung: "Meine offenen", wert: box.meineOffenen, plusWort: "Ziel")
                } rechts: {
                    fristFeld(box.frist)
                }
            }
        }
    }

    /// Zweites Feld: „Überfällig“ mit Anzahl oder „Nächste Frist“ mit Datum, sonst nichts. Ein Feld „Nächste Frist: keine“
    /// gibt es nicht (VORGABE §8): Ohne Frist bleibt die Stelle leer.
    @ViewBuilder
    private func fristFeld(_ frist: ZieleFrist) -> some View {
        switch frist {
        case .leer, .keine:
            Color.clear
                .frame(maxWidth: .infinity)
                .accessibilityHidden(true)
        case .ueberfaellig(let titel, let anzahl, _, _):
            Feld(beschriftung: titel, wert: anzahl, plusWort: "Ziel")
        case .naechsteFrist(let titel, _, let frist):
            Feld(beschriftung: titel, wert: .text(frist.datum), plusWort: "Ziel")
        }
    }

    // MARK: Filter

    /// Eine Zeile: links die Menü-Pille „Alle“ / Person (nur wenn es Personen gibt), rechts der Umschalter Liste/Kalender.
    private var filterZeile: some View {
        HStack(spacing: Abstand.s8) {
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
        switch ZieleRechnung.inhalt(daten, person: zustand.zielePerson) {
        case .laedt:
            ZielLaedtKarte()
        case .keineZiele:
            ZielLeerKarte(
                titel: "Noch keine Ziele",
                text: "Lege das erste Ziel an. Dann siehst du hier seine Schritte und wie weit ihr seid.",
                alleZeigen: nil,
                neu: neuesZiel
            )
        case .keinTreffer(let person):
            ZielLeerKarte(
                titel: "Keine Ziele für \(person)",
                text: "Mit diesem Filter ist nichts übrig. Zeig alle Ziele oder lege ein neues an.",
                alleZeigen: { zustand.zielePerson = nil },
                neu: neuesZiel
            )
        case .karten(let karten):
            if zustand.zieleKalender {
                ZielKalenderAnsicht(karten: karten) { kennung in
                    geoeffnet = kennung
                }
            } else {
                ZielKartenListe(karten: karten, zustand: zustand) { karte in
                    geoeffnet = karte.kennung
                }
            }
        }
    }

    /// „+ Ziel“ öffnet das Blatt „Neu“ (dort steht die Box „Ziel“), wie das „+“ im Kopf.
    private func neuesZiel() {
        zustand.blatt = .neu
    }
}
