import SwiftUI

/// Katalog: die App handelt (Auftrag N14), je hell und dunkel, alles mit `ak_` am Anfang: Zeit läuft (Kachel blau mit „Stopp“),
/// der Knopf arbeitet (Rad statt Wort, bis die Antwort da ist), das Blatt „Neuer Termin“ leer und ausgefüllt, und der Fehlersatz
/// unter dem Kopf. Die Uhr steht für die Bilder still (`festeZeit`), damit sie immer gleich aussehen. Nur erfundene Daten.
enum KatalogAktion {
    /// 17.12.2026, 13:35 UTC (14:35 in Wien); die Zeit läuft seit 12:12 UTC, also 1:23 (dazu 1:30 von heute davor).
    static let jetzt = Date(timeIntervalSince1970: 1_797_514_500)
    static let seit = "2026-12-17T12:12:00Z"

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = []
        alle += paar("ak_zeit_laeuft", seite: "Start", zustand: "Zeit läuft: heute 1:30 vor dem Start plus 1:23 seit dem Start = 2:53, „seit …“, Knopf „Stopp“") { zustand in
            zustand.festeZeit = jetzt
            zustand.start.uhr = UhrAnsicht(zustand: .laeuft, seit: seit)
            if let firma = zustand.firma?.kennung, let beginn = zustand.start.uhr?.beginn {
                zustand.zeitBasis = ZeitBasis(firma: firma, gemerkt: beginn, sekunden: 5_400)
            }
        }
        alle += paar("ak_knopf_arbeitet", seite: "Start", zustand: "Knopf arbeitet: nach „Start“ dreht sich ruhig ein Rad, bis die Antwort da ist") { zustand in
            zustand.start.uhr = UhrAnsicht(zustand: .aus)
            zustand.arbeitet.insert(Vorgang.zeit)
        }
        alle += paar("ak_fehlersatz", seite: "Start", zustand: "Fehlersatz unter dem Kopf: „Das darfst du in dieser Firma nicht.“ mit ✕") { zustand in
            zustand.start.uhr = UhrAnsicht(zustand: .aus)
            zustand.meldung = "Das darfst du in dieser Firma nicht."
        }
        alle += blattPaar("ak_termin_leer", zustand: "Blatt „Neuer Termin“ leer: Titel, Tag, Von, Bis, Ort „Kein Ort“, Eingeladen „Niemand“; „Sichern“ gesperrt") { _ in
            TerminEingabe.neu(jetzt: jetzt)
        }
        alle += blattPaar("ak_termin_ausgefuellt", zustand: "Blatt „Neuer Termin“ ausgefüllt: Titel, 18.12. 9:00–10:30, Ort, Eingeladen als eine Zeile mit zwei Namen") { zustand in
            var eingabe = TerminEingabe.neu(jetzt: jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            let kalender = Calendar.current
            eingabe.tag = kalender.date(byAdding: .day, value: 1, to: jetzt) ?? jetzt
            eingabe.von = kalender.date(bySettingHour: 9, minute: 0, second: 0, of: eingabe.tag) ?? jetzt
            eingabe.bis = kalender.date(bySettingHour: 10, minute: 30, second: 0, of: eingabe.tag) ?? jetzt
            eingabe.teilnehmer = Set(zustand.team.personen.prefix(2).map(\.kennung))
            eingabe.ort = "Studio Linz"
            return eingabe
        }
        alle += blattPaar("ak_termin_ort", zustand: "Blatt „Ort“ über „Neuer Termin“: freies Feld, darunter die zuletzt benutzten Orte", wahl: .ort) { _ in
            var eingabe = TerminEingabe.neu(jetzt: jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            return eingabe
        }
        alle += blattPaar("ak_termin_eingeladen", zustand: "Blatt „Eingeladen“ über „Neuer Termin“: Personen zum An- und Abwählen", wahl: .eingeladen) { zustand in
            var eingabe = TerminEingabe.neu(jetzt: jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            eingabe.teilnehmer = Set(zustand.team.personen.prefix(1).map(\.kennung))
            return eingabe
        }
        return alle
    }

    /// Ein Eintrag hell und derselbe dunkel (`<name>` und `<name>_dunkel`).
    @MainActor
    private static func paar(_ name: String, seite: String, zustand: String, einstellen: @escaping @MainActor (AppZustand) -> Void) -> [KatalogEintrag] {
        [
            SeitenKatalog.eintrag(name, seite: seite, zustand: zustand, modus: .hell, einstellen: einstellen),
            SeitenKatalog.eintrag("\(name)_dunkel", seite: seite, zustand: "\(zustand), dunkel", modus: .dunkel, einstellen: einstellen),
        ]
    }

    @MainActor
    private static func blattPaar(_ name: String, zustand: String, wahl: TerminWahl? = nil,
                                  eingabe: @escaping @MainActor (AppZustand) -> TerminEingabe) -> [KatalogEintrag] {
        [KatalogEintrag.Modus.hell, .dunkel].map { modus in
            KatalogEintrag(name: modus == .hell ? name : "\(name)_dunkel", seite: "Termin",
                           zustand: modus == .hell ? zustand : "\(zustand), dunkel", modus: modus) {
                let appZustand = AppZustand()
                return AnyView(NeuTerminBlattBild(zustand: appZustand, eingabe: eingabe(appZustand), wahl: wahl))
            }
        }
    }
}

/// Abbild des Blatts „Neuer Termin“ für die Katalog-Bilder (wie `KontoBlattBild`): die App abgedunkelt, darüber das Blatt.
struct NeuTerminBlattBild: View {
    let zustand: AppZustand
    let eingabe: TerminEingabe
    /// Darüber das kleine Blatt „Ort“ oder „Eingeladen“ (halbe Höhe), wie nach einem Tipp auf die Zeile.
    var wahl: TerminWahl?

    /// Erfundene Orte für die Bilder (auf dem Gerät merkt sich die App die eigenen).
    static let orte = ["Studio Linz", "Büro Wien", "Messe Graz"]

    var body: some View {
        ZStack(alignment: .bottom) {
            Wurzel(zustand: zustand)
                .allowsHitTesting(false)
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            NeuTerminBlatt(zustand: zustand, eingabe: eingabe, zuletzt: Self.orte)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Ecke.hauptbox, topTrailingRadius: Ecke.hauptbox, style: .continuous))
                .padding(.top, Abstand.s24)
                .ignoresSafeArea(edges: .bottom)
            if let wahl {
                Color.black.opacity(0.25)
                    .ignoresSafeArea()
                GeometryReader { flaeche in
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        klein(wahl)
                            .frame(height: flaeche.size.height * 0.55)
                            .clipShape(UnevenRoundedRectangle(topLeadingRadius: Ecke.hauptbox, topTrailingRadius: Ecke.hauptbox,
                                                              style: .continuous))
                    }
                }
                .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    @ViewBuilder
    private func klein(_ wahl: TerminWahl) -> some View {
        switch wahl {
        case .ort:
            TerminOrtBlatt(ort: .constant(""), zuletzt: Self.orte)
        case .eingeladen:
            TerminEingeladenBlatt(gewaehlt: .constant(eingabe.teilnehmer), personen: zustand.team.personen)
        }
    }
}
