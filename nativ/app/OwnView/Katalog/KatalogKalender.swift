import SwiftUI

/// Katalog: die Seite Kalender in allen Ansichten (Auftrag N8), je hell und dunkel: Monat, Woche, Jahr, Liste, die Seite „Termin“
/// und ein leerer Monat. Alles aus der erfundenen Beispiel-Welt (Bäckerei Sonnenkorn, anna, Mehl-Lieferung); der leere Monat ist
/// der Jänner danach, in dem nichts eingetragen ist. Dazu das Blatt „Neuer Termin“ (Auftrag N14 und D3R Teil 5, `ak_termin_`):
/// leer, ausgefüllt und mit den Blättern „Ort“ und „Eingeladen“ darüber.
enum KatalogKalender {
    /// Bereich Kalender im Katalog (Auftrag L1): Namen `kalender…`, `kal_` und das Blatt „Neuer Termin“.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Kalender", anfaenge: ["kalender", "kal_", "ak_termin_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = [
            SeitenKatalog.eintrag("kalender", seite: "Kalender", zustand: "Werte, aktiver Tab in Blau", modus: .hell) { zustand in
                zustand.tab = .kalender
            },
            SeitenKatalog.eintrag("kalender_dunkel", seite: "Kalender", zustand: "Werte, dunkel", modus: .dunkel) { zustand in
                zustand.tab = .kalender
            },
            SeitenKatalog.eintrag("kal_woche", seite: "Kalender", zustand: "Woche, Pille auf Woche", modus: .hell) { zustand in
                woche(zustand)
            },
            SeitenKatalog.eintrag("kal_woche_dunkel", seite: "Kalender", zustand: "Woche, dunkel", modus: .dunkel) { zustand in
                woche(zustand)
            },
            SeitenKatalog.eintrag("kal_jahr", seite: "Kalender", zustand: "Jahr, Pille auf Jahr", modus: .hell) { zustand in
                jahr(zustand)
            },
            SeitenKatalog.eintrag("kal_jahr_dunkel", seite: "Kalender", zustand: "Jahr, dunkel", modus: .dunkel) { zustand in
                jahr(zustand)
            },
            SeitenKatalog.eintrag("kal_liste", seite: "Kalender", zustand: "Liste statt Raster", modus: .hell) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("kal_liste_dunkel", seite: "Kalender", zustand: "Liste, dunkel", modus: .dunkel) { zustand in
                liste(zustand)
            },
            SeitenKatalog.eintrag("kal_termin", seite: "Termin", zustand: "Seite von rechts aus dem Termin Mehl-Lieferung", modus: .hell) { zustand in
                termin(zustand)
            },
            SeitenKatalog.eintrag("kal_termin_dunkel", seite: "Termin", zustand: "Termin, dunkel", modus: .dunkel) { zustand in
                termin(zustand)
            },
            SeitenKatalog.eintrag("kal_leer", seite: "Kalender", zustand: "leer: Hauptbox „+ Erster Termin“, Zusatz-Boxen Kalender abonnieren und Zeit nachtragen", modus: .hell) { zustand in
                leererMonat(zustand)
            },
            SeitenKatalog.eintrag("kal_leer_dunkel", seite: "Kalender", zustand: "leerer Monat, dunkel", modus: .dunkel) { zustand in
                leererMonat(zustand)
            },
        ]
        alle += blattPaar("ak_termin_leer", zustand: "Blatt „Neuer Termin“ leer: Titel, Tag, Von, Bis, Ort „Kein Ort“, Eingeladen „Niemand“; „Sichern“ gesperrt") { _ in
            TerminEingabe.neu(jetzt: KatalogAktion.jetzt)
        }
        alle += blattPaar("ak_termin_ausgefuellt", zustand: "Blatt „Neuer Termin“ ausgefüllt: Titel, 18.12. 9:00–10:30, Ort, Eingeladen als eine Zeile mit zwei Namen") { zustand in
            var eingabe = TerminEingabe.neu(jetzt: KatalogAktion.jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            let kalender = Calendar.current
            eingabe.tag = kalender.date(byAdding: .day, value: 1, to: KatalogAktion.jetzt) ?? KatalogAktion.jetzt
            eingabe.von = kalender.date(bySettingHour: 9, minute: 0, second: 0, of: eingabe.tag) ?? KatalogAktion.jetzt
            eingabe.bis = kalender.date(bySettingHour: 10, minute: 30, second: 0, of: eingabe.tag) ?? KatalogAktion.jetzt
            eingabe.teilnehmer = Set(zustand.team.personen.prefix(2).map(\.kennung))
            eingabe.ort = "Studio Linz"
            return eingabe
        }
        alle += blattPaar("ak_termin_ort", zustand: "Blatt „Ort“ über „Neuer Termin“: freies Feld, darunter die zuletzt benutzten Orte", wahl: .ort) { _ in
            var eingabe = TerminEingabe.neu(jetzt: KatalogAktion.jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            return eingabe
        }
        alle += blattPaar("ak_termin_eingeladen", zustand: "Blatt „Eingeladen“ über „Neuer Termin“: Personen zum An- und Abwählen", wahl: .eingeladen) { zustand in
            var eingabe = TerminEingabe.neu(jetzt: KatalogAktion.jetzt)
            eingabe.titel = "Abstimmung Spiel-Demo"
            eingabe.teilnehmer = Set(zustand.team.personen.prefix(1).map(\.kennung))
            return eingabe
        }
        return alle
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

    @MainActor
    private static func woche(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderZeitraum = .woche
    }

    @MainActor
    private static func jahr(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderZeitraum = .jahr
    }

    @MainActor
    private static func liste(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.kalenderListe = true
    }

    @MainActor
    private static func termin(_ zustand: AppZustand) {
        zustand.tab = .kalender
        zustand.terminDatum = "2026-12-11"
        zustand.terminKennung = "mehl-lieferung"
        zustand.pfadKalender = [.termin]
    }

    @MainActor
    /// D3R: die Firma ohne Termine (Sonnenkorn Online, `kalender__leer`), damit die leere Hauptbox „+ Erster Termin“ steht.
    private static func leererMonat(_ zustand: AppZustand) {
        zustand.tab = .kalender
        if let firma = zustand.firmen.firmen.first(where: { $0.daten?.kalender == "kalender__leer" }) {
            zustand.firmaKennung = firma.kennung
        }
        zustand.ladeKalender()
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
