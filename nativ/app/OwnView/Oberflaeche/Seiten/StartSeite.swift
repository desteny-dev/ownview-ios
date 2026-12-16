import SwiftUI

/// Start Version 2 (`nativ/DESIGN_START_V2.md`, Auftrag D1): eine Übersicht über die Firma, jede Information genau einmal.
/// Von oben: Hauptbox „Hauptziel“ (kräftig violett, Glas-Feld „Als Nächstes“), Kacheln Zeit (einziger Ort für Stunden)
/// und Geld (einziger Ort für Euro, nur mit Geld-Recht), breite Kachel Team, Karte Heute. Der Beitrag steht nicht hier
/// (Konto-Blatt und Team-Seite). Zustände: Werte, leer („+“-Eingänge), lädt (Platzhalter).
struct StartSeite: View {
    let zustand: AppZustand

    private var daten: UebersichtAnsicht { zustand.start.uebersicht }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                HauptzielBox(ziel: daten.hauptziel) {
                    zustand.tab = .ziele
                }
                .padding(.bottom, Abstand.zwischenBereichen - Abstand.zwischenKacheln)
                HStack(alignment: .top, spacing: Abstand.zwischenKacheln) {
                    if daten.zeit.an {
                        ZeitKachel(zeit: daten.zeit) {
                            zustand.tab = .kalender
                        }
                    }
                    if daten.geld.an {
                        GeldKachel(geld: daten.geld)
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

/// Hauptbox „Hauptziel“ (Punkt 1): Name, Meilensteine, Ring weiß auf Weiß 25 %, darunter das Glas-Feld „Als Nächstes“.
/// Keine Stunden, keine Euro. Antippen öffnet den Tab Ziele. Ohne Ziel: blasse Hauptbox mit „+ Ziel“.
private struct HauptzielBox: View {
    let ziel: UebersichtZiel
    let aktion: @MainActor () -> Void

    private var weiss: UIColor { HauptboxVerlauf.start.schrift }

    var body: some View {
        inhalt
            .contentShape(RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
            .onTapGesture(perform: aktion)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Öffnet Ziele")
    }

    @ViewBuilder
    private var inhalt: some View {
        if ziel.titel.istLeer {
            HauptboxBlass(bereich: .violett, titel: "Hauptziel", plusWort: "Ziel")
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
        }
    }
}

/// Glas-Feld „Als Nächstes: <Meilenstein> · <Datum> · in <Zeit>“. Ohne nächsten Meilenstein fehlt das Feld.
private struct AlsNaechstes: View {
    let ziel: UebersichtZiel

    var body: some View {
        switch ziel.naechster.zustand {
        case .leer:
            EmptyView()
        case .unbekannt:
            GlasFeld {
                Platzhalter(groesse: Mass.platzhalterText, farbe: GlasTon.platzhalter)
            }
        case .wert:
            GlasFeld {
                Text("Als Nächstes: \(zeile)")
                    .schrift(.neben)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var zeile: String {
        [ziel.naechster.gezeigt, ziel.naechstesDatum.gezeigt, ziel.naechsterAbstand.gezeigt]
            .compactMap { $0 }
            .joined(separator: " · ")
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
                .schrift(schrift)
                .foregroundStyle(GlasTon.schrift.farbe)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: GlasTon.platzhalter)
        case .leer:
            EmptyView()
        }
    }
}

/// Kachel Zeit (Blau, Punkt 2): laufende Uhr oder 0:00, „heute · Woche 12:30“, blauer Knopf „Start“.
/// Der einzige Ort für Stunden. Antippen öffnet Kalender.
private struct ZeitKachel: View {
    let zeit: UebersichtZeit
    let aktion: @MainActor () -> Void

    var body: some View {
        Kachel(titel: "Zeit", bereich: .blau, symbol: "clock", pfeil: true) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                TextOderPlatzhalter(wert: zeit.heute, schrift: .zahl, farbe: BereichFarbe.blau.schrift)
                switch zeit.woche.zustand {
                case .unbekannt:
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                case .wert, .leer:
                    Text(wocheText)
                        .schrift(.klein)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 0)
            KapselKnopf(wort: "Start", grund: BereichFarbe.blau.knopf) {}
                .accessibilityIdentifier(Bedienkennung.zeitStart)
                .accessibilityHint("Startet die Zeit")
        }
        .onTapGesture(perform: aktion)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(Bedienkennung.kachelZeit)
    }

    private var wocheText: String {
        if let woche = zeit.woche.gezeigt {
            return "heute · Woche \(woche)"
        }
        return "heute"
    }
}

/// Kachel Geld (Gold, Punkt 2): „verfügbar“ in Textfarbe und die Veränderung grün oder rot. Der einzige Ort für Euro.
private struct GeldKachel: View {
    let geld: UebersichtGeld

    var body: some View {
        Kachel(titel: "Geld", bereich: .gold, symbol: "wallet.bifold") {
            switch geld.verfuegbar.zustand {
            case .leer:
                Spacer(minLength: 0)
                PlusEingang(wort: "Kontostand", farbe: Farbe.text.ui)
            case .unbekannt, .wert:
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    TextOderPlatzhalter(wert: geld.verfuegbar, schrift: .zahl, farbe: Farbe.text.ui)
                    Text("verfügbar")
                        .schrift(.klein)
                        .foregroundStyle(Farbe.nebentext.wert)
                }
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    TextOderPlatzhalter(wert: geld.veraenderung, schrift: .kleinFett, farbe: veraenderungFarbe)
                    if geld.veraenderung.zustand == .wert {
                        Text(geld.zeitraum)
                            .schrift(.klein)
                            .foregroundStyle(Farbe.nebentext.wert)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .accessibilityIdentifier(Bedienkennung.kachelGeld)
    }

    /// Grün bei Plus oder null, Rot bei Minus (nie Braun oder Gold für Beträge).
    private var veraenderungFarbe: UIColor {
        (geld.veraenderung.wert ?? 0) < 0 ? BereichFarbe.rot.schrift : BereichFarbe.gruen.schrift
    }
}

/// Breite Kachel Team (Smaragd, DESIGN_D2 Punkt 4; vorher Grün): „2 von 6 da“, wer da ist mit „seit 9:12 da“ und Live-Punkt.
/// Antippen öffnet Team als Seite von rechts.
private struct TeamKachel: View {
    let team: UebersichtTeam
    let aktion: @MainActor () -> Void

    var body: some View {
        Kachel(titel: "Team", bereich: .smaragd, symbol: "person.2", pfeil: true) {
            switch team.text.zustand {
            case .leer:
                PlusEingang(wort: "Person", farbe: Farbe.text.ui)
            case .unbekannt:
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: Abstand.s12) {
                        Circle()
                            .fill(BereichFarbe.grau.flaeche.farbe)
                            .frame(width: Mass.personKreis, height: Mass.personKreis)
                        Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Lädt")
            case .wert:
                Text(team.text.text ?? "")
                    .schrift(.kleinFett)
                    .foregroundStyle(BereichFarbe.smaragd.schrift.farbe)
                ForEach(team.personen.prefix(3)) { person in
                    HStack(spacing: Abstand.s12) {
                        LiveKreis(person: person.ansicht)
                        VStack(alignment: .leading, spacing: Abstand.s2) {
                            Text(person.vorname)
                                .schrift(.text)
                                .foregroundStyle(Farbe.text.wert)
                                .lineLimit(1)
                            TextOderPlatzhalter(wert: person.seit, schrift: .klein, farbe: Farbe.nebentext.ui)
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .onTapGesture(perform: aktion)
        .accessibilityAddTraits(.isButton)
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

    var body: some View {
        switch wert.zustand {
        case .wert:
            Text(wert.text ?? "")
                .schrift(schrift)
                .foregroundStyle(farbe.farbe)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
        case .leer:
            EmptyView()
        }
    }
}
