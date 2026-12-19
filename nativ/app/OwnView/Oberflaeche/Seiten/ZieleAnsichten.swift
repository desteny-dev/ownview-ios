import SwiftUI

// Die Bausteine unter der Hauptbox der Seite Ziele (Auftrag N9): Ziel-Karten mit Schritten, die Kalender-Ansicht, die leeren
// Zustände und die Menü-Pille. Alle Texte kommen fertig aus der Antwort (`ZieleAnsicht`); gezählt und ausgewählt wird in
// `ZieleRechnung`. Offener Schritt: oranger Kreis, wartender: grauer Kreis, erledigter: grüner Haken (VORGABE §8).

// MARK: - Kreis eines Schritts

/// Der Kreis vor einem Schritt: orange = jetzt möglich, grau = wartet, grün mit Haken = erledigt.
struct ZielKreis: View {
    let zustand: ZielZustandsart

    private let kante: CGFloat = 24

    var body: some View {
        ZStack {
            switch zustand {
            case .offen:
                Circle()
                    .strokeBorder(BereichFarbe.orange.flaeche.farbe, lineWidth: 2.5)
            case .wartet:
                Circle()
                    .strokeBorder(BereichFarbe.grau.flaeche.farbe, lineWidth: 2.5)
            case .erledigt:
                Circle()
                    .fill(BereichFarbe.gruen.symbolFeld.farbe)
                Image(systemName: "checkmark")
                    .schrift(.kleinFett)
                    .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            }
        }
        .frame(width: kante, height: kante)
        .accessibilityHidden(true)
    }

    /// Wort für die Vorlese-Hilfe.
    static func wort(_ zustand: ZielZustandsart) -> String {
        switch zustand {
        case .offen: return "offen"
        case .wartet: return "wartet"
        case .erledigt: return "erledigt"
        }
    }
}

/// Eine Zeile mit einem Schritt: Kreis, Titel, rechts die Frist. Erledigt: Titel in Nebentextfarbe.
/// Mit `zustand` (Auftrag N14) ist der Kreis ein Knopf: ein Tipp schickt `schritt-abhaken` (erledigt: wieder öffnen).
/// Bis die Antwort da ist, dreht sich im Kreis ruhig ein Rad; danach stehen Prozent und „1 / 4“ aus der Antwort.
struct ZielSchrittZeile: View {
    let schritt: ZielSchritt
    var zustand: AppZustand?

    var body: some View {
        HStack(spacing: Abstand.s12) {
            if let zustand {
                ZielKreisKnopf(schritt: schritt, zustand: zustand)
            } else {
                ZielKreis(zustand: schritt.zustand)
            }
            Text(schritt.titel)
                .schrift(.text)
                .foregroundStyle(schritt.zustand == .erledigt ? Farbe.nebentext.wert : Farbe.text.wert)
                .lineLimit(2)
            Spacer(minLength: Abstand.s8)
            if let frist = schritt.frist, schritt.zustand != .erledigt {
                Text(frist.datum)
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
        .accessibilityElement(children: zustand == nil ? .combine : .contain)
        .accessibilityLabel("\(schritt.titel), \(ZielKreis.wort(schritt.zustand))")
    }
}

/// Der Kreis als Knopf (44 × 44 Tippfläche um den 24er-Kreis). Erfolg: Haptik „geschafft“ (VORGABE Haptik).
struct ZielKreisKnopf: View {
    let schritt: ZielSchritt
    let zustand: AppZustand

    @State private var geschafft = 0

    private var arbeitet: Bool { zustand.arbeitet.contains(Vorgang.schritt(schritt.kennung)) }

    var body: some View {
        Button {
            guard !arbeitet else { return }
            Task {
                let satz = await zustand.schrittAbhaken(schritt.kennung, erledigt: schritt.zustand != .erledigt)
                if satz == nil {
                    geschafft += 1
                }
            }
        } label: {
            ZStack {
                ZielKreis(zustand: schritt.zustand)
                    .opacity(arbeitet ? 0 : 1)
                if arbeitet {
                    ProgressView()
                        .tint(BereichFarbe.orange.flaeche.farbe)
                }
            }
            .frame(width: Mass.tippMin, height: Mass.tippMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, -(Mass.tippMin - 24) / 2)
        .sensoryFeedback(.success, trigger: geschafft)
        .accessibilityLabel(schritt.zustand == .erledigt ? "Wieder öffnen" : "Abhaken")
        .accessibilityValue(arbeitet ? "wird gesichert" : ZielKreis.wort(schritt.zustand))
        .accessibilityIdentifier(Bedienkennung.zielSchrittKreis)
    }
}

// MARK: - Karte eines Ziels

/// Eine Ziel-Karte: Kopf mit Titel und „1 / 3“ (direkte Unterziele), darunter die Schritte (die ersten fünf, dann „und n weitere“). Ein Tipp öffnet die Seite des Ziels.
struct ZielKarteAnsicht: View {
    let karte: ZielKarte
    var zustand: AppZustand?
    let aktion: @MainActor () -> Void

    private let gezeigt = 5

    var body: some View {
        Button(action: aktion) {
            VStack(alignment: .leading, spacing: 0) {
                kopf
                ForEach(schritte.prefix(gezeigt)) { schritt in
                    KalenderTrenner()
                    ZielSchrittZeile(schritt: schritt, zustand: zustand)
                        .padding(.horizontal, Abstand.innenRand)
                }
                if schritte.count > gezeigt {
                    KalenderTrenner()
                    Text("und \(schritte.count - gezeigt) weitere")
                        .schrift(.klein)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .padding(.horizontal, Abstand.innenRand)
                        .frame(minHeight: Mass.tippMin, alignment: .leading)
                }
            }
            .padding(.vertical, Abstand.s8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(Bedienkennung.zielKarte)
    }

    private var schritte: [ZielSchritt] {
        ZieleRechnung.schritte(karte)
    }

    private var kopf: some View {
        HStack(spacing: Abstand.s8) {
            SymbolFeld(symbol: "flag.fill", bereich: .violett)
            Text(karte.titel)
                .schrift(.kopf)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(2)
            Spacer(minLength: Abstand.s8)
            // „x / y“ der direkten Unterziele, wie überall (Auftrag D3R Punkt 5); ohne Unterziele kein Chip, nie „0 / 0“.
            if let stand = ZieleRechnung.teile(karte)?.stand {
                ZeitChip(text: stand, bereich: .violett)
            }
            Image(systemName: "chevron.right")
                .schrift(.kleinFett)
                .foregroundStyle(Farbe.nebentext.wert)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Die Liste der Ziel-Karten untereinander.
struct ZielKartenListe: View {
    let karten: [ZielKarte]
    var zustand: AppZustand?
    let oeffne: @MainActor (ZielKarte) -> Void

    var body: some View {
        VStack(spacing: Abstand.zwischenKacheln) {
            ForEach(karten) { karte in
                ZielKarteAnsicht(karte: karte, zustand: zustand) {
                    oeffne(karte)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.zieleListe)
    }
}

// MARK: - Kalender-Ansicht

/// Die Kalender-Ansicht der Ziele: ein Tag je Karte mit allem, was an ihm fällig ist, der früheste zuerst, zuletzt „Ohne Frist“.
struct ZielKalenderAnsicht: View {
    let karten: [ZielKarte]
    let oeffne: @MainActor (String) -> Void

    var body: some View {
        VStack(spacing: Abstand.zwischenKacheln) {
            ForEach(ZieleRechnung.tage(karten)) { tag in
                KalenderKarte(titel: titel(tag)) {
                    VStack(spacing: 0) {
                        ForEach(Array(tag.eintraege.enumerated()), id: \.element.id) { nummer, eintrag in
                            if nummer > 0 {
                                KalenderTrenner()
                            }
                            zeile(eintrag)
                        }
                    }
                    .padding(.horizontal, Abstand.innenRand)
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.zieleKalender)
    }

    private func titel(_ tag: ZielTag) -> String {
        guard let frist = tag.frist else { return "Ohne Frist" }
        return "\(frist.datum) · \(frist.noch)"
    }

    private func zeile(_ eintrag: ZielTagesEintrag) -> some View {
        Button {
            oeffne(eintrag.zielKennung)
        } label: {
            HStack(spacing: Abstand.s12) {
                ZielKreis(zustand: eintrag.zustand)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(eintrag.titel)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(2)
                    if !eintrag.istZiel {
                        Text(eintrag.zielTitel)
                            .schrift(.klein)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: Abstand.s8)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Leere Zustände und Laden

/// Ein Filter ohne Treffer: ein ruhiger Satz und der Weg zurück („Alle zeigen“). „Neues Ziel“ steht schon in der leeren
/// Hauptbox darüber, darum hier nicht noch einmal (Auftrag D3R Punkt 4: kein zweiter Hinweis mit derselben Aktion).
struct ZielKeinTrefferKarte: View {
    let person: String
    let alleZeigen: @MainActor () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            Text("Keine Ziele für \(person)")
                .schrift(.kopf)
                .foregroundStyle(Farbe.text.wert)
                .accessibilityAddTraits(.isHeader)
            Text("Mit diesem Filter ist nichts übrig.")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
            KapselKnopf(wort: "Alle zeigen", grund: BereichFarbe.violett.knopf, aktion: alleZeigen)
                .accessibilityIdentifier(Bedienkennung.zieleAlleZeigen)
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Hauptbox und Erledigt (Auftrag D3R Punkt 5)

/// Hauptbox des Tabs Ziele: groß „x von y Hauptziele erledigt“, darunter die Prozentzahl (genau x/y) mit kleinem Ring,
/// links das Feld „Als Nächstes“ (das nächste offene Unterziel des Hauptziels mit der frühesten Frist), rechts „Fällig“.
/// Lädt: graue Platzhalter, nie „0 %“.
struct ZieleKopfbox: View {
    let teile: ZielTeile?
    let naechstes: ZielNaechstes?
    let laedt: Bool

    private var schrift: UIColor { HauptboxVerlauf.ziele.schrift }

    var body: some View {
        Hauptbox(verlauf: .ziele, titel: "Ziele") {
            HStack(alignment: .center, spacing: Abstand.s12) {
                VStack(alignment: .leading, spacing: Abstand.s4) {
                    HauptboxText(wert: satz, schrift: .blattTitel, farbe: schrift)
                    HauptboxZahl(wert: prozent, verlauf: .ziele, plusWort: "Ziel")
                }
                Spacer(minLength: 0)
                Ring(
                    wert: prozent,
                    farbe: schrift,
                    zahlFarbe: schrift,
                    groesse: Mass.ringKlein,
                    strich: Mass.ringKleinStrich,
                    zeigeZahl: false,
                    spurDeckung: Deckung.ringSpurAufFarbe
                )
            }
            FeldZeile {
                Feld(beschriftung: "Als Nächstes", wert: naechster, plusWort: "Ziel")
            } rechts: {
                if laedt {
                    Feld(beschriftung: "Fällig", wert: .unbekannt, plusWort: "Ziel")
                } else if let frist = naechstes?.frist {
                    Feld(beschriftung: "Fällig", wert: .text(frist.datum), plusWort: "Ziel")
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private var satz: Wert {
        if laedt { return .unbekannt }
        guard let teile else { return .leer }
        return .text("\(teile.erledigt) von \(teile.gesamt) \(teile.gesamt == 1 ? "Hauptziel" : "Hauptziele") erledigt")
    }

    private var prozent: Wert {
        if laedt { return .unbekannt }
        return teile?.wert ?? .leer
    }

    private var naechster: Wert {
        if laedt { return .unbekannt }
        return naechstes.map { .text($0.titel) } ?? .leer
    }
}

/// Zeile „Erledigt · n Ziele ›“ am Ende der Liste: öffnet die erledigten Hauptziele.
struct ZieleErledigtZeile: View {
    let anzahl: Int
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s8) {
                ZielKreis(zustand: .erledigt)
                Text("Erledigt · \(anzahl) \(anzahl == 1 ? "Ziel" : "Ziele")")
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                Spacer(minLength: Abstand.s8)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Abstand.innenRand)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(Bedienkennung.zieleErledigtZeile)
    }
}

/// Die erledigten Hauptziele (von rechts aus der Zeile „Erledigt“), Titel klein neben dem Zurück-Knopf (Auftrag D3R Punkt 3).
/// Ein Tipp auf eine Karte öffnet die Ziel-Seite.
struct ZieleErledigtSeite: View {
    let zustand: AppZustand
    @State private var geoeffnet: String?

    var body: some View {
        let erledigt = ZieleRechnung.erledigteZiele(ZieleRechnung.filtern(zustand.ziele.ziele, person: ZieleRechnung.person(zustand.zielePerson, in: zustand.ziele)))
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                if erledigt.isEmpty {
                    Text("Noch kein Hauptziel erledigt.")
                        .schrift(.text)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                } else {
                    ZielKartenListe(karten: erledigt, zustand: zustand) { karte in
                        geoeffnet = karte.kennung
                    }
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationTitle("Erledigt")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $geoeffnet) { kennung in
            ZielDetailSeite(zustand: zustand, kennung: kennung)
        }
        .accessibilityIdentifier(Bedienkennung.seiteZieleErledigt)
    }
}

/// Solange die Antwort fehlt: graue Platzhalter in der Form einer Karte, nie „0 %“ und nie „+“.
struct ZielLaedtKarte: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            Platzhalter(groesse: Mass.platzhalterText, farbe: Farbe.trennlinie.ui)
            Platzhalter(groesse: CGSize(width: 200, height: 14), farbe: Farbe.trennlinie.ui)
            Platzhalter(groesse: CGSize(width: 160, height: 14), farbe: Farbe.trennlinie.ui)
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }
}

// MARK: - Menü-Pille

/// Pille „Alle“ / Person mit Apple-Menü (wie die Zeitraum-Pille in Geld und Kalender), kein Blatt: Ein Tipp öffnet ein Menü mit
/// „Alle“ und den Personen. Wer gewählt ist, steht in der Pille.
struct ZielePersonPille: View {
    @Binding var auswahl: String?
    let personen: [ZielePerson]

    var body: some View {
        Menu {
            Picker("Person", selection: $auswahl) {
                Text("Alle").tag(String?.none)
                ForEach(personen) { person in
                    Text(person.ich ? "\(person.name) (ich)" : person.name).tag(String?.some(person.kennung))
                }
            }
            .pickerStyle(.inline)
        } label: {
            Pille(wort: wort)
        }
        .accessibilityIdentifier(Bedienkennung.zielePille)
        .accessibilityLabel("Person: \(wort)")
    }

    private var wort: String {
        guard let auswahl, let person = personen.first(where: { $0.kennung == auswahl }) else { return "Alle" }
        return person.ansicht.vorname
    }
}
