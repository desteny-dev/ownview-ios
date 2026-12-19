import SwiftUI

/// Start Version 2 (`nativ/DESIGN_START_V2.md`, Auftrag D1): eine Übersicht über die Firma, jede Information genau einmal.
/// Von oben: Hauptbox „Hauptziel“ (kräftig violett, Glas-Feld „Als Nächstes“), Kacheln Zeit (einziger Ort für Stunden)
/// und Geld (einziger Ort für Euro, nur mit Geld-Recht), breite Kachel Team, Karte Heute. Der Beitrag steht nicht hier
/// (Konto-Blatt und Team-Seite). Zustände: Werte, leer („+“-Eingänge), lädt (Platzhalter).
struct StartSeite: View {
    let zustand: AppZustand

    private var daten: UebersichtAnsicht { zustand.start.uebersicht }
    /// Heute schon erfasste Sekunden vor „Start“ (N14), ab denen die laufende Uhr zählt; 0 = ab Start.
    private var zeitBasis: Double {
        guard let beginn = zustand.start.uhr?.beginn else { return 0 }
        return zustand.zeitBasisSekunden(beginn: beginn, jetzt: zustand.festeZeit ?? Date())
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                HauptzielBox(ziel: ZieleRechnung.start(daten.hauptziel, ziele: zustand.ziele)) {
                    zustand.tab = .ziele
                } neu: {
                    zustand.blatt = .neu
                }
                .padding(.bottom, Abstand.zwischenBereichen - Abstand.zwischenKacheln)
                HStack(alignment: .top, spacing: Abstand.zwischenKacheln) {
                    if daten.zeit.an {
                        ZeitKachel(zeit: daten.zeit, uhr: zustand.start.uhr, arbeitet: zustand.arbeitet.contains(Vorgang.zeit),
                                   festeZeit: zustand.festeZeit, basis: zeitBasis) {
                            zustand.tab = .kalender
                        } umschalten: {
                            Task { await zustand.zeitUmschalten() }
                        }
                    }
                    if daten.geld.an {
                        GeldKachel(geld: daten.geld) {
                            zustand.tab = .geld
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                if daten.team.an {
                    TeamKachel(team: daten.team) {
                        zustand.oeffne(.team)
                    }
                }
                HeuteKarte(heute: daten.heute)
                    .padding(.top, Abstand.zwischenBereichen - Abstand.zwischenKacheln)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteStart)
    }
}

/// Hauptbox „Hauptziel“ (Punkt 1): Name, „1 von 3 Unterzielen“, Ring weiß auf Weiß 25 %, darunter zwei Glas-Felder
/// „Als Nächstes“ (Name) und „Fällig“ (Datum) wie in der Ziele-Box (Auftrag D3R Punkt 9). Zahl und Zählung wie im Tab Ziele
/// (`ZieleRechnung.start`). Keine Stunden, keine Euro. Antippen öffnet den Tab Ziele. Ohne Ziel: die leere Hauptbox
/// „Erstes Ziel“ (Auftrag D3R Punkt 4), ein Tipp öffnet „Neu“.
private struct HauptzielBox: View {
    let ziel: UebersichtZiel
    let aktion: @MainActor () -> Void
    let neu: @MainActor () -> Void

    private var weiss: UIColor { HauptboxVerlauf.start.schrift }

    var body: some View {
        if ziel.titel.istLeer {
            LeereHauptbox(bereich: .violett, titel: "Hauptziel", wort: "Erstes Ziel", aktion: neu)
        } else {
            Hauptbox(verlauf: .start, titel: "Hauptziel") {
                HStack(alignment: .center, spacing: Abstand.s16) {
                    VStack(alignment: .leading, spacing: Abstand.s4) {
                        WeissOderPlatzhalter(wert: ziel.titel, schrift: .titel)
                        WeissOderPlatzhalter(wert: ziel.meilensteine, schrift: .neben)
                    }
                    Spacer(minLength: 0)
                    Ring(wert: ziel.fortschritt, farbe: weiss, zahlFarbe: weiss, spurDeckung: Deckung.ringSpurAufFarbe)
                }
                AlsNaechstes(ziel: ziel)
            }
            .contentShape(RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
            .onTapGesture(perform: aktion)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Öffnet Ziele")
        }
    }
}

/// Zwei Glas-Felder: links „Als Nächstes“ mit dem Namen, rechts „Fällig“ mit dem Datum. Ohne nächstes Unterziel fehlen beide,
/// ohne Datum bleibt rechts die Stelle leer.
private struct AlsNaechstes: View {
    let ziel: UebersichtZiel

    var body: some View {
        if !ziel.naechster.istLeer {
            FeldZeile {
                Feld(beschriftung: "Als Nächstes", wert: ziel.naechster, plusWort: "Ziel")
            } rechts: {
                if ziel.naechstesDatum.istLeer {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                } else {
                    Feld(beschriftung: "Fällig", wert: ziel.naechstesDatum, plusWort: "Ziel")
                }
            }
        }
    }
}

/// Text eines Werts in Weiß auf der Hauptbox; unbekannt: heller Platzhalter; leer: nichts.
private struct WeissOderPlatzhalter: View {
    let wert: Wert
    let schrift: Schrift

    var body: some View {
        switch wert.zustand {
        case .wert:
            Text(wert.text ?? "")
                .schrift(schrift, schrumpft: 0.8)
                .foregroundStyle(GlasTon.schrift.farbe)
                .lineLimit(2)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: GlasTon.platzhalter)
        case .leer:
            EmptyView()
        }
    }
}

/// Kachel Zeit (Blau wie der Kalender, Nachtrag D3R Punkt 3): heute erfasst, „heute · Woche 12:30“, Knopf „Start“. Läuft die
/// eigene Uhr (Auftrag N14, wie im Web): groß die laufende Zeit ab `uhr.seit`, darunter „seit 9:12“, Knopf „Stopp“; läuft sie
/// in einer anderen Firma: „Läuft in einer anderen Firma“ ohne Knopf. Bis die Antwort da ist, bleibt die Zahl stehen und der
/// Knopf zeigt ruhig ein Rad. Der einzige Ort für Stunden. Antippen (außerhalb des Knopfs) öffnet Kalender.
/// Die einzige Kachel mit Fuß (`Kachel(fuss:)`): Start/Stopp ist die Hauptaktion der App und bleibt mit einem Tipp erreichbar.
private struct ZeitKachel: View {
    let zeit: UebersichtZeit
    let uhr: UhrAnsicht?
    let arbeitet: Bool
    /// Katalog: feste Uhr (die Zeit steht still); nil = echte Uhr, jede Sekunde neu.
    let festeZeit: Date?
    /// Heute schon erfasste Sekunden vor dem Start: die Zahl zählt ab hier weiter (springt nach „Start“ nicht auf 0).
    let basis: Double
    let aktion: @MainActor () -> Void
    let umschalten: @MainActor () -> Void

    /// Zählt Tipps auf Start/Stopp für das Antippen-Gefühl (mittel, VORGABE Haptik).
    @State private var tipps = 0

    private var beginn: Date? { uhr?.beginn }
    private let verlauf = HauptboxVerlauf.kalender
    private var schrift: UIColor { verlauf.schrift }

    var body: some View {
        Kachel(titel: "Zeit", symbol: "clock", verlauf: verlauf, aktion: aktion) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                if let beginn {
                    laufend(beginn)
                } else {
                    TextOderPlatzhalter(wert: zeit.heute, schrift: .zahl, farbe: schrift)
                    zweiteZeile
                }
            }
            knopf
        }
        .accessibilityIdentifier(Bedienkennung.kachelZeit)
        .sensoryFeedback(.impact(weight: .medium), trigger: tipps)
    }

    /// Die laufende Uhr: groß die Zeit heute (Basis vor dem Start plus Zeit seit Start), darunter „seit 9:12“.
    @ViewBuilder
    private func laufend(_ beginn: Date) -> some View {
        Group {
            if let festeZeit {
                laufendeZahl(beginn, bis: festeZeit)
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { kontext in
                    laufendeZahl(beginn, bis: kontext.date)
                }
            }
        }
        Text("seit \(Self.uhrzeit(beginn))")
            .schrift(.klein, schrumpft: 0.8)
            .foregroundStyle(schrift.farbe)
            .lineLimit(1)
    }

    private func laufendeZahl(_ beginn: Date, bis jetzt: Date) -> some View {
        let gezeigt = UhrAnsicht.dauer(von: beginn.addingTimeInterval(-basis), bis: jetzt)
        return Text(gezeigt)
            .schrift(.zahl, schrumpft: 0.8)
            .foregroundStyle(schrift.farbe)
            .lineLimit(1)
            .monospacedDigit()
            .accessibilityLabel("Zeit läuft, heute \(gezeigt)")
    }

    @ViewBuilder
    private var zweiteZeile: some View {
        if uhr?.zustand == .anderswo {
            Text("Läuft in einer anderen Firma")
                .schrift(.klein, schrumpft: 0.8)
                .foregroundStyle(schrift.farbe)
                .lineLimit(2)
        } else {
            switch zeit.woche.zustand {
            case .unbekannt:
                Platzhalter(groesse: Mass.platzhalterText, farbe: schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
            case .wert, .leer:
                Text(wocheText)
                    .schrift(.klein, schrumpft: 0.8)
                    .foregroundStyle(schrift.farbe)
                    .lineLimit(1)
            }
        }
    }

    /// „Stopp“, wenn die eigene Uhr läuft; „Start“ sonst (gesperrt, solange nichts da ist); kein Knopf, wenn sie anderswo läuft.
    /// Auf dem blauen Verlauf: weiße Kapsel mit blauer Schrift.
    @ViewBuilder
    private var knopf: some View {
        switch uhr?.zustand {
        case .anderswo?:
            EmptyView()
        case .laeuft?:
            KapselKnopf(wort: "Stopp", grund: schrift, schrift: BereichFarbe.blau.knopf, arbeitet: arbeitet, aktion: tippe)
                .accessibilityIdentifier(Bedienkennung.zeitStopp)
                .accessibilityHint("Stoppt die Zeit")
        case .aus?, nil:
            KapselKnopf(wort: "Start", grund: schrift, schrift: BereichFarbe.blau.knopf, arbeitet: arbeitet, aktion: tippe)
                .disabled(uhr == nil)
                .accessibilityIdentifier(Bedienkennung.zeitStart)
                .accessibilityHint("Startet die Zeit")
        }
    }

    private func tippe() {
        tipps += 1
        umschalten()
    }

    private var wocheText: String {
        if let woche = zeit.woche.gezeigt {
            return "heute · Woche \(woche)"
        }
        return "heute"
    }

    /// „9:12“ in der Zone des Geräts.
    static func uhrzeit(_ zeitpunkt: Date) -> String {
        let format = DateFormatter()
        format.locale = Locale(identifier: "de_AT")
        format.dateFormat = "H:mm"
        return format.string(from: zeitpunkt)
    }
}

/// Kachel Geld (Gold wie der Tab Geld, Nachtrag D3R Punkt 3): das Kapital als die eine Zahl; leer „+ Kapital“. Der einzige Ort
/// für Euro auf Start (nur mit Geld-Recht). Die Veränderung steht im Tab Geld. Antippen öffnet den Tab Geld.
private struct GeldKachel: View {
    let geld: UebersichtGeld
    let aktion: @MainActor () -> Void

    var body: some View {
        Kachel(titel: "Geld", symbol: "wallet.bifold", verlauf: .geld,
               art: .zahl(GeldRechnung.ohneCent(geld.verfuegbar), plusWort: "Kapital"), aktion: aktion)
            .accessibilityIdentifier(Bedienkennung.kachelGeld)
    }
}

/// Breite Kachel Team (Grün wie der Tab Team, Nachtrag D3R Punkt 3): „2 von 6 da“ als die eine Zahl; leer „+ Person“. Wer da
/// ist, zeigt die Team-Seite mit Kreisen. Antippen öffnet Team als Seite von rechts.
private struct TeamKachel: View {
    let team: UebersichtTeam
    let aktion: @MainActor () -> Void

    var body: some View {
        Kachel(titel: "Team", symbol: "person.2", verlauf: .team,
               art: .zahl(team.text, plusWort: "Person"), aktion: aktion)
            .accessibilityHint("Öffnet Team")
            .accessibilityIdentifier(Bedienkennung.kachelTeam)
    }
}

/// Karte Heute (Punkt 4): der nächste Termin (Datums-Symbol, Zeit-Chip) und die Aufgaben von heute (farbiges Symbol,
/// Zeit-Chip). Eine Zeile je Eintrag, kein zweiter Textblock. Leer: „+ Ziel“.
private struct HeuteKarte: View {
    let heute: UebersichtHeute

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            KartenKopf(titel: "Heute", bereich: .orange, symbol: "sun.max")
                .padding(.horizontal, Abstand.innenRand)
                .padding(.top, Abstand.innenRand)
                .padding(.bottom, Abstand.s8)
            switch heute.zustand {
            case .leer:
                PlusEingang(wort: "Ziel", farbe: Farbe.text.ui)
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
            case .unbekannt:
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: Abstand.s12) {
                        RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous)
                            .fill(BereichFarbe.grau.zart.farbe)
                            .frame(width: Mass.symbolFeld, height: Mass.symbolFeld)
                        Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Lädt")
            case .wert:
                if let termin = heute.termin {
                    TerminZeile(termin: termin)
                }
                ForEach(Array(heute.aufgaben.enumerated()), id: \.element.id) { nummer, aufgabe in
                    if nummer > 0 || heute.termin != nil {
                        Trennlinie()
                    }
                    AufgabeZeile(aufgabe: aufgabe)
                }
            }
        }
        .padding(.bottom, Abstand.s8)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.heuteKarte)
    }
}

private struct Trennlinie: View {
    var body: some View {
        Rectangle()
            .fill(Farbe.trennlinie.wert)
            .frame(height: Mass.haarlinie)
            .padding(.leading, Abstand.innenRand + Mass.symbolFeld + Abstand.s12)
    }
}

/// Termin: Datums-Symbol (Wochentag oben, Tag groß; weiß auf dem Blau des Knopfs), Titel, Zeit-Chip.
private struct TerminZeile: View {
    let termin: TerminBlatt

    var body: some View {
        HStack(spacing: Abstand.s12) {
            VStack(spacing: 0) {
                Text(termin.blattOben)
                    .schrift(.klein)
                Text(termin.blattTag.gezeigt ?? "")
                    .schrift(.kleinFett)
            }
            .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            .frame(width: Mass.datumSymbol, height: Mass.datumSymbol)
            .background(BereichFarbe.blau.symbolFeld.farbe, in: RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
            .accessibilityHidden(true)
            Text(termin.titel)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(2)
            Spacer(minLength: Abstand.s8)
            ZeitChip(text: termin.unter, bereich: .blau)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// Aufgabe: violettes Symbol-Feld (sie gehört zu einem Ziel), Titel, Zeit-Chip mit der Dauer.
private struct AufgabeZeile: View {
    let aufgabe: UebersichtAufgabe

    var body: some View {
        HStack(spacing: Abstand.s12) {
            SymbolFeld(symbol: "flag", bereich: .violett)
            Text(aufgabe.titel)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(2)
            Spacer(minLength: Abstand.s8)
            if let dauer = aufgabe.dauer.gezeigt {
                ZeitChip(text: dauer, bereich: .violett)
            }
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// Text eines Werts; unbekannt: grauer Platzhalter; leer: nichts.
struct TextOderPlatzhalter: View {
    let wert: Wert
    let schrift: Schrift
    let farbe: UIColor
    var zeilen = 2

    var body: some View {
        switch wert.zustand {
        case .wert:
            Text(wert.text ?? "")
                .schrift(schrift, schrumpft: 0.8)
                .foregroundStyle(farbe.farbe)
                .lineLimit(zeilen)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
        case .leer:
            EmptyView()
        }
    }
}
