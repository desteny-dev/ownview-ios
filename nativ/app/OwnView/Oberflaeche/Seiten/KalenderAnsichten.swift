import SwiftUI

// Die Ansichten unter der Zeile der Seite Kalender (Auftrag N8): Monats-Raster, Woche, Jahr und Liste.
// Alle Texte und Zeiten kommen fertig aus der Antwort (`KalenderAnsicht`). Gerechnet wird nur, wo im Raster der Erste steht
// (`KalenderRechnung`). Tage mit erfasster Zeit sind zart in Blau markiert, „heute“ in der vollen Blau-Fläche. Ein Tag ohne
// Zeit zeigt nichts: nie „0:00“, nie eine Null; eine leere Karte hat den „+“-Eingang.

/// Der Teil unter der Zeile: je nach Umschalter die Liste, sonst je nach Pille Monat, Woche oder Jahr.
struct KalenderInhalt: View {
    let zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    var body: some View {
        if !daten.istGeladen {
            KalenderLaedt()
        } else if zustand.kalenderListe {
            KalenderListe(zustand: zustand)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(Bedienkennung.kalenderListe)
        } else {
            switch daten.zeitraum {
            case .monat:
                MonatsRaster(zustand: zustand)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(Bedienkennung.kalenderMonat)
            case .woche:
                WochenAnsicht(zustand: zustand)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(Bedienkennung.kalenderWoche)
            case .jahr:
                JahresAnsicht(zustand: zustand)
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier(Bedienkennung.kalenderJahr)
            }
        }
    }
}

// MARK: - Bausteine

/// Weiße Karte des Kalenders, auf Wunsch mit einem Titel oben.
struct KalenderKarte<Inhalt: View>: View {
    let titel: String?
    let inhalt: Inhalt

    init(titel: String? = nil, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let titel {
                Text(titel)
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .padding(.horizontal, Abstand.innenRand)
                    .padding(.top, Abstand.s8)
                    .padding(.bottom, Abstand.s4)
                    .accessibilityAddTraits(.isHeader)
            }
            inhalt
        }
        .padding(.vertical, Abstand.s8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }
}

/// Haarlinie zwischen zwei Zeilen.
struct KalenderTrenner: View {
    var body: some View {
        Rectangle()
            .fill(Farbe.trennlinie.wert)
            .frame(height: Mass.haarlinie)
            .accessibilityHidden(true)
    }
}

/// Eine Zeile unter einem Tag: ein Termin, eine Frist oder die erfasste Zeit des Tages.
enum TagesZeile: Identifiable, Equatable {
    case termin(KalenderTermin)
    case frist(KalenderFrist)
    case zeit(String)

    var id: String {
        switch self {
        case .termin(let termin): return "termin-" + termin.kennung
        case .frist(let frist): return "frist-" + frist.kennung
        case .zeit: return "zeit"
        }
    }

    /// Alles, was ein Tag zeigt. Ein Tag ohne Termin, Frist und erfasste Zeit gibt keine Zeile: Er zeigt nichts, nie „0:00“.
    static func zeilen(_ tag: KalenderTag) -> [TagesZeile] {
        var zeilen: [TagesZeile] = tag.termine.map { .termin($0) }
        zeilen.append(contentsOf: tag.fristen.map { .frist($0) })
        if let zeit = KalenderRechnung.zeitText(tag.zeit) {
            zeilen.append(.zeit(zeit))
        }
        return zeilen
    }
}

/// Die Zeilen eines Tages untereinander; ein Tipp auf einen Termin öffnet die Seite „Termin“.
struct TagesZeilenAnsicht: View {
    let zeilen: [TagesZeile]
    let datum: String
    let zustand: AppZustand

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(zeilen.enumerated()), id: \.element.id) { nummer, zeile in
                if nummer > 0 {
                    KalenderTrenner()
                }
                switch zeile {
                case .termin(let termin):
                    KalenderTerminZeile(termin: termin, datum: datum, zustand: zustand)
                case .frist(let frist):
                    FristZeile(frist: frist)
                case .zeit(let text):
                    ZeitZeile(text: text)
                }
            }
        }
    }
}

/// Ein Termin: blauer Strich, Titel, Zeit; „›“ zeigt, dass eine Seite aufgeht.
struct KalenderTerminZeile: View {
    let termin: KalenderTermin
    let datum: String
    let zustand: AppZustand

    var body: some View {
        Button {
            zustand.oeffneTermin(datum: datum, kennung: termin.kennung)
        } label: {
            HStack(spacing: Abstand.s12) {
                Capsule()
                    .fill(BereichFarbe.blau.flaeche.farbe)
                    .frame(width: Abstand.s4, height: Abstand.s32)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(termin.titel)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(2)
                    Text(termin.zeit)
                        .schrift(.klein)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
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
        .accessibilityIdentifier(Bedienkennung.kalenderTermin)
    }
}

/// Eine Frist mit ihrem Wort („knapp“, „zu spät“).
struct FristZeile: View {
    let frist: KalenderFrist

    private var wortFarbe: Color {
        (frist.wort == "zu spät" ? BereichFarbe.rot : BereichFarbe.orange).schrift.farbe
    }

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Image(systemName: "flag")
                .schrift(.kleinFett)
                .foregroundStyle(Farbe.nebentext.wert)
                .frame(width: Abstand.s16)
                .accessibilityHidden(true)
            Text(frist.titel)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(2)
            Spacer(minLength: Abstand.s8)
            if let wort = frist.wort {
                Text(wort)
                    .schrift(.kleinFett)
                    .foregroundStyle(wortFarbe)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Die erfasste Zeit eines Tages als Chip auf dem zarten Blau.
struct ZeitZeile: View {
    let text: String

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Text("Zeit")
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: Abstand.s8)
            ZeitChip(text: text, bereich: .blau)
        }
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Zustand „lädt“: graue Platzhalter in der Form der Karte, nie eine Null.
struct KalenderLaedt: View {
    var body: some View {
        KalenderKarte {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: Abstand.s12) {
                    Circle()
                        .fill(BereichFarbe.grau.zart.farbe)
                        .frame(width: Mass.pille, height: Mass.pille)
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Abstand.innenRand)
                .frame(minHeight: Mass.zeile)
            }
        }
    }
}

/// Leere Karte: ein „+“-Eingang statt einer Null.
struct KalenderLeerZeile: View {
    var text: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let text {
                Text(text)
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.innenRand)
                    .padding(.vertical, Abstand.s8)
            }
            PlusEingang(wort: "Termin", farbe: BereichFarbe.blau.schrift)
                .padding(.horizontal, Abstand.innenRand)
                .frame(minHeight: Mass.zeile)
        }
    }
}

// MARK: - Monat

/// Das Monats-Raster: Wochentage, darunter die Wochen ab Montag. Darunter die Karte des gewählten Tages.
struct MonatsRaster: View {
    let zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    private var tageNachDatum: [String: KalenderTag] {
        Dictionary((daten.tage ?? []).map { ($0.datum, $0) }, uniquingKeysWith: { erster, _ in erster })
    }

    /// Die Wochen: je 7 Felder, leer vor dem Ersten und nach dem Letzten.
    private var wochen: [[Kalendertag?]] {
        guard let start = Kalendertag(text: daten.start) else {
            return []
        }
        let felder = KalenderRechnung.rasterFelder(monatsStart: start)
        return stride(from: 0, to: felder.count, by: 7).map { Array(felder[$0..<($0 + 7)]) }
    }

    /// Der gewählte Tag; ohne Wahl heute, sonst der Erste.
    private var gewaehlt: KalenderTag? {
        let liste = daten.tage ?? []
        return liste.first { $0.datum == zustand.kalenderTag } ?? liste.first { $0.heute } ?? liste.first
    }

    var body: some View {
        VStack(spacing: Abstand.zwischenKacheln) {
            // Tippfläche (Auftrag F1, VORGABE §5): Die Zellen stoßen ohne Abstand aneinander und tragen den sichtbaren Abstand
            // innen (`RasterZelle`, je `Abstand.s2`). So ist jede Zelle auf 375 pt (375 − 2 × 20 − 2 × 8) / 7 = 45,6 pt breit
            // statt 41; der sichtbare Abstand bleibt 4. `vor_push.mjs` Regel 15 rechnet das nach.
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    ForEach(KalenderRechnung.wochentageKurz, id: \.self) { kurz in
                        Text(kurz)
                            .schrift(.kleinFett)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, Abstand.s2)
                .accessibilityHidden(true)
                ForEach(wochen.indices, id: \.self) { zeile in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { spalte in
                            feld(wochen[zeile][spalte])
                        }
                    }
                }
            }
            .padding(.horizontal, Abstand.s8)
            .padding(.vertical, Abstand.s12)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
            if let gewaehlt {
                TagesKarte(tag: gewaehlt, zustand: zustand)
            }
        }
    }

    @ViewBuilder
    private func feld(_ tag: Kalendertag?) -> some View {
        if let tag {
            RasterZelle(feld: tag, tag: tageNachDatum[tag.text], gewaehlt: gewaehlt?.datum == tag.text) {
                zustand.kalenderTag = tag.text
            }
        } else {
            Color.clear
                .frame(maxWidth: .infinity, minHeight: Mass.tippMin)
                .padding(Abstand.s2)
                .accessibilityHidden(true)
        }
    }
}

/// Ein Tag im Raster: die Zahl; mit Zeit zart blau, „heute“ in der Blau-Fläche; Punkte für Termin und Frist.
struct RasterZelle: View {
    let feld: Kalendertag
    let tag: KalenderTag?
    let gewaehlt: Bool
    let aktion: @MainActor () -> Void

    private var istHeute: Bool { tag?.heute ?? false }
    private var zeit: String? { tag.flatMap { KalenderRechnung.zeitText($0.zeit) } }
    private var punkt: CGFloat { Abstand.s4 + Abstand.s2 }

    private var grund: Color {
        if istHeute {
            return BereichFarbe.blau.knopf.farbe
        }
        return zeit == nil ? Color.clear : BereichFarbe.blau.zart.farbe
    }

    /// Auf der Blau-Fläche von „heute“ weiß (Paar „weiss auf blau knopf“), sonst Textfarbe.
    private var zahlFarbe: Color {
        istHeute ? rgb(FesteFarbe.weiss).farbe : Farbe.text.wert
    }

    private var beschriftung: String {
        var teile = [tag?.datumText ?? KalenderRechnung.datumText(feld)]
        if istHeute {
            teile.append("heute")
        }
        if let zeit {
            teile.append("\(zeit) erfasst")
        }
        teile.append(contentsOf: (tag?.termine ?? []).map(\.titel))
        teile.append(contentsOf: (tag?.fristen ?? []).map(\.titel))
        return teile.joined(separator: ", ")
    }

    var body: some View {
        Button(action: aktion) {
            VStack(spacing: Abstand.s2) {
                Text("\(feld.tag)")
                    .schrift(istHeute ? .kopf : .text)
                    .foregroundStyle(zahlFarbe)
                HStack(spacing: Abstand.s2) {
                    if let tag, !tag.termine.isEmpty {
                        marke(BereichFarbe.blau)
                    }
                    if let tag, !tag.fristen.isEmpty {
                        marke(BereichFarbe.orange)
                    }
                }
                .frame(height: punkt)
            }
            .frame(maxWidth: .infinity, minHeight: Mass.tippMin)
            .background(grund, in: RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
            .overlay {
                if gewaehlt && !istHeute {
                    RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous)
                        .strokeBorder(Farbe.text.wert, lineWidth: Mass.personRand)
                }
            }
            // Der sichtbare Abstand liegt innen; getippt wird auf der ganzen Zelle (mindestens 44 × 48, Auftrag F1).
            .padding(Abstand.s2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(beschriftung)
        .accessibilityAddTraits(gewaehlt ? .isSelected : [])
    }

    private func marke(_ bereich: BereichFarbe) -> some View {
        Circle()
            .fill(istHeute ? rgb(FesteFarbe.weiss).farbe : bereich.flaeche.farbe)
            .frame(width: punkt, height: punkt)
            .accessibilityHidden(true)
    }
}

/// Die Karte des gewählten Tages: Datum, darunter Termine, Fristen und Zeit; ohne etwas der „+“-Eingang.
struct TagesKarte: View {
    let tag: KalenderTag
    let zustand: AppZustand

    var body: some View {
        KalenderKarte(titel: tag.datumText) {
            let zeilen = TagesZeile.zeilen(tag)
            if zeilen.isEmpty {
                KalenderLeerZeile()
            } else {
                TagesZeilenAnsicht(zeilen: zeilen, datum: tag.datum, zustand: zustand)
                    .padding(.horizontal, Abstand.innenRand)
            }
        }
    }
}

// MARK: - Woche

/// Die Woche: sieben Tage untereinander in einer Karte, links Wochentag und Zahl, rechts was an dem Tag ist.
struct WochenAnsicht: View {
    let zustand: AppZustand

    var body: some View {
        KalenderKarte {
            ForEach(Array((zustand.kalender.tage ?? []).enumerated()), id: \.element.id) { nummer, tag in
                if nummer > 0 {
                    KalenderTrenner()
                        .padding(.leading, Abstand.innenRand)
                }
                WochenTag(tag: tag, zustand: zustand)
            }
        }
    }
}

private struct WochenTag: View {
    let tag: KalenderTag
    let zustand: AppZustand

    private var hatZeit: Bool { KalenderRechnung.zeitText(tag.zeit) != nil }

    /// „heute“ in der Blau-Fläche mit weißer Zahl, ein Tag mit Zeit zart blau.
    private var zahlGrund: Color {
        if tag.heute {
            return BereichFarbe.blau.knopf.farbe
        }
        return hatZeit ? BereichFarbe.blau.zart.farbe : Color.clear
    }

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.s12) {
            VStack(spacing: Abstand.s2) {
                Text(tag.wochentag)
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                Text("\(tag.tag)")
                    .schrift(.kopf)
                    .foregroundStyle(tag.heute ? rgb(FesteFarbe.weiss).farbe : Farbe.text.wert)
                    .frame(width: Mass.pille, height: Mass.pille)
                    .background(zahlGrund, in: Circle())
            }
            .frame(width: Mass.tippMin)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(tag.heute ? "\(tag.datumText), heute" : tag.datumText)
            TagesZeilenAnsicht(zeilen: TagesZeile.zeilen(tag), datum: tag.datum, zustand: zustand)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s4)
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .topLeading)
    }
}

// MARK: - Jahr

/// Das Jahr: zwölf Monats-Kacheln mit der erfassten Zeit; ein Tipp öffnet den Monat.
struct JahresAnsicht: View {
    let zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    private var spalten: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Abstand.zwischenKacheln), count: 3)
    }

    var body: some View {
        LazyVGrid(columns: spalten, spacing: Abstand.zwischenKacheln) {
            ForEach(daten.monate ?? []) { monat in
                MonatsKachel(monat: monat, zustand: zustand)
            }
        }
    }
}

private struct MonatsKachel: View {
    let monat: KalenderMonat
    let zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }
    private var start: Kalendertag? { Kalendertag(text: daten.start) }
    private var zeit: String? { KalenderRechnung.zeitText(monat.zeit) }

    private var istHeute: Bool {
        guard let start, let heute = Kalendertag(text: daten.heute) else {
            return false
        }
        return heute.jahr == start.jahr && heute.monat == monat.monat
    }

    var body: some View {
        Button {
            if let start {
                zustand.kalenderZeige(.monat, start: Kalendertag(jahr: start.jahr, monat: monat.monat, tag: 1))
            }
        } label: {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                Text(monat.name)
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                if let zeit {
                    ZeitChip(text: zeit, bereich: .blau)
                }
                Spacer(minLength: 0)
            }
            .padding(Abstand.s12)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile + Abstand.s24, alignment: .topLeading)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
            .overlay {
                if istHeute {
                    RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous)
                        .strokeBorder(BereichFarbe.blau.knopf.farbe, lineWidth: Mass.personRand)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(zeit.map { "\(monat.nameLang), \($0) erfasst" } ?? monat.nameLang)
    }
}

// MARK: - Liste

/// Die Liste: nur die Tage, an denen etwas ist (Termin, Frist oder erfasste Zeit), je eine Karte mit dem Datum.
/// Im Jahr die Monate mit erfasster Zeit. Ist nichts da: „Nichts in diesem Zeitraum.“ mit dem „+“-Eingang.
struct KalenderListe: View {
    let zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    private var tageMitInhalt: [KalenderTag] {
        (daten.tage ?? []).filter { !TagesZeile.zeilen($0).isEmpty }
    }

    private var monateMitZeit: [KalenderMonat] {
        (daten.monate ?? []).filter { KalenderRechnung.zeitText($0.zeit) != nil }
    }

    var body: some View {
        VStack(spacing: Abstand.zwischenKacheln) {
            if daten.zeitraum == .jahr {
                if monateMitZeit.isEmpty {
                    leer
                } else {
                    KalenderKarte {
                        ForEach(Array(monateMitZeit.enumerated()), id: \.element.id) { nummer, monat in
                            if nummer > 0 {
                                KalenderTrenner()
                                    .padding(.leading, Abstand.innenRand)
                            }
                            HStack(spacing: Abstand.s12) {
                                Text(monat.nameLang)
                                    .schrift(.text)
                                    .foregroundStyle(Farbe.text.wert)
                                Spacer(minLength: Abstand.s8)
                                if let zeit = KalenderRechnung.zeitText(monat.zeit) {
                                    ZeitChip(text: zeit, bereich: .blau)
                                }
                            }
                            .padding(.horizontal, Abstand.innenRand)
                            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            } else if tageMitInhalt.isEmpty {
                leer
            } else {
                ForEach(tageMitInhalt) { tag in
                    KalenderKarte(titel: tag.datumText) {
                        TagesZeilenAnsicht(zeilen: TagesZeile.zeilen(tag), datum: tag.datum, zustand: zustand)
                            .padding(.horizontal, Abstand.innenRand)
                    }
                }
            }
        }
    }

    private var leer: some View {
        KalenderKarte {
            KalenderLeerZeile(text: "Nichts in diesem Zeitraum.")
        }
    }
}
