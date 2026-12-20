import SwiftUI

/// Geld (VORGABE §8, Daten aus N4 `geld.schema.json`): die Geld-Box mit der Pille Zeitraum (Woche, Monat, Jahr) oben rechts
/// (Auftrag D3S Punkt 5), darunter die vier Kacheln als Raster 2 × 2 (Nachtrag D3R: Transaktionen, Dokumente, Fixkosten,
/// Schulden). Ohne Kapital: die leere Hauptbox wie in jedem Tab (mit derselben Pille) und direkt darunter die Zusatz-Box
/// „Buchungen einlesen“; mit Inhalt steht sie ruhig ganz unten. Abstände aus dem `SeitenStapel`. Alle Beträge kommen fertig.
/// Seit Auftrag D3S ist die Box tiefes Gold mit weißer Schrift (dezenter Schatten, `farbFlaeche`) und klarer Rangfolge:
/// Kapital groß, darunter ein Glas-Feld für den Zeitraum (Ergebnis mit Vorzeichen, Balken weiß auf hellem Grund, Plus und
/// Minus), und nur bei Schulden ein zweites Glas-Feld über die ganze Breite. Alle Symbole kommen aus `GeldSymbol`.
struct GeldSeite: View {
    @Bindable var zustand: AppZustand
    /// Von außen gesetzter Zustand (der Katalog öffnet so eine Unterseite schon); sonst der eigene.
    @Environment(\.geldZustand) private var aussen
    @State private var eigener = GeldZustand()

    private var geldZustand: GeldZustand { aussen ?? eigener }

    /// Die Antwort für den gewählten Zeitraum (Woche, Monat, Jahr): Box, Kacheln und Unterseiten rechnen damit.
    private var ansicht: GeldAnsicht {
        geldZustand.ansicht(zeitraum: zustand.zeitraum, basis: zustand.geld, quelle: zustand.firma?.daten?.geld)
    }

    private var box: GeldHauptbox { ansicht.hauptbox }

    /// Die offene Unterseite als Ziel der Navigation (der Stapel des Tabs bleibt unberührt).
    private var offen: Binding<GeldUnterseite?> {
        Binding(get: { geldZustand.unterseite }, set: { geldZustand.unterseite = $0 })
    }

    var body: some View {
        SeitenStapel {
            hauptbox
            if leer {
                ZusatzBoxen(bereich: .gold, boxen: GeldSeite.zusatz)
            }
            GeldKachelRaster(ansicht: ansicht) { unterseite in
                geldZustand.unterseite = unterseite
            }
            if !leer {
                ZusatzBoxen(bereich: .gold, boxen: GeldSeite.zusatz)
            }
        }
        .navigationDestination(item: offen) { unterseite in
            GeldUnterseiteZiel(unterseite: unterseite, zustand: zustand, geld: geldZustand)
        }
        .accessibilityIdentifier(Bedienkennung.seiteGeld)
    }

    /// Ohne Kapital (die Antwort nennt einen Eingang): der Tab gilt als leer.
    private var leer: Bool { box.eingang != nil }

    /// Was nur die Web-App kann (Nachtrag D3R Punkt 2): Buchungen aus einer Datei einlesen. Die Box öffnet die Web-App, bis
    /// die App es selbst kann; die genaue Adresse steht als Wunsch in `SERVER_WUNSCH_D3.md`.
    static let zusatz = [ZusatzBox(symbol: "square.and.arrow.down", name: "Buchungen einlesen", ziel: .web("/"))]

    /// Ohne Kapital: die leere Hauptbox wie in jedem Tab (Auftrag D3R Punkt 4). Das Wort der Antwort (`eingang`) zeigt sie nicht,
    /// es ist ein altes Wort der Web-App; ein Tipp öffnet „Neu“ mit „Buchung“.
    @ViewBuilder
    private var hauptbox: some View {
        if box.eingang != nil {
            LeereHauptbox(verlauf: .geld, titel: "Kapital", wort: "Erste Buchung", aktion: { zustand.blatt = .neu }) {
                zeitraumPille
            }
        } else {
            GeldBox(ansicht: ansicht, schuldenAktion: { geldZustand.unterseite = .schulden }) {
                zeitraumPille
            }
        }
    }

    /// Der Filter des Tabs oben rechts in der Box (Auftrag D3S Punkt 5).
    private var zeitraumPille: some View {
        ZeitraumPille(auswahl: $zustand.zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.zeitraumPille)
            .fixedSize()
    }
}

/// Die Geld-Box (DESIGN_D2 Punkt 1 und 2). Rangfolge der Größen: Kapital (riesig) > Ergebnis des Zeitraums (blattTitel)
/// > Plus, Minus und Schulden (kopf, etwa gleich). Seit Auftrag D3G kompakt: engere Abstände, Zeitraum-Name und Ergebnis
/// in einer Zeile, das Schulden-Feld nur so hoch wie die Mindestgröße zum Tippen (44). Oben rechts der Filter (Auftrag D3S).
struct GeldBox<Filter: View>: View {
    let ansicht: GeldAnsicht
    /// Was das Feld „Schulden“ beim Antippen tut (öffnet die Seite Schulden); ohne Aktion tut es nichts.
    let schuldenAktion: (@MainActor () -> Void)?
    let filter: Filter

    init(ansicht: GeldAnsicht, schuldenAktion: (@MainActor () -> Void)? = nil, @ViewBuilder filter: () -> Filter) {
        self.ansicht = ansicht
        self.schuldenAktion = schuldenAktion
        self.filter = filter()
    }

    private var verlauf: HauptboxVerlauf { .geld }
    private var box: GeldHauptbox { ansicht.hauptbox }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            HStack(spacing: Abstand.s8) {
                HStack(spacing: Abstand.s4) {
                    Text(box.titel.gezeigt ?? "Kapital")
                        .schrift(.kopf)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    GeldSymbol(name: "chevron.right", farbe: verlauf.schrift)
                }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                filter
            }
            GeldBetrag(wert: box.zahl, verlauf: verlauf)
            GeldZeitraumFeld(name: ansicht.transaktionen?.name, box: box, verlauf: verlauf)
            if let schulden = ansicht.schulden, schulden.summe.zustand == .wert, (schulden.summe.wert ?? 0) > 0 {
                GeldSchuldenFeld(schulden: schulden, verlauf: verlauf, aktion: schuldenAktion)
            }
        }
        .padding(Abstand.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .farbFlaeche(verlauf, ecke: Ecke.hauptbox)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.hauptbox)
    }
}

extension GeldBox where Filter == EmptyView {
    init(ansicht: GeldAnsicht, schuldenAktion: (@MainActor () -> Void)? = nil) {
        self.init(ansicht: ansicht, schuldenAktion: schuldenAktion) { EmptyView() }
    }
}

/// Glas in der Geld-Box (Weiß mit `Deckung.glas` wie in jeder Hauptbox), gleich für das Zeitraum- und das Schulden-Feld.
/// `senkrecht`: Innenabstand oben und unten (das Schulden-Feld ist knapper, seine Zeile hält schon 44).
struct GeldGlas<Inhalt: View>: View {
    let verlauf: HauptboxVerlauf
    var senkrecht: CGFloat = Abstand.s12
    let inhalt: Inhalt

    init(verlauf: HauptboxVerlauf, senkrecht: CGFloat = Abstand.s12, @ViewBuilder inhalt: () -> Inhalt) {
        self.verlauf = verlauf
        self.senkrecht = senkrecht
        self.inhalt = inhalt()
    }

    var body: some View {
        inhalt
            .foregroundStyle(verlauf.schrift.farbe)
            .padding(.horizontal, Abstand.s12)
            .padding(.vertical, senkrecht)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(verlauf.glas, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
    }
}

/// Zeitraum-Feld: Name („Dezember 2026“), Ergebnis mit Vorzeichen, Balken (Anteil der Einnahmen weiß auf hellem Grund,
/// `HauptboxVerlauf.balkenSpur`, nie schwarz), Legende Plus und Minus. Schrift weiß (Auftrag D3S Punkt 2); Plus und Minus als
/// grüne und rote Marke (`GeldVorzeichenBetrag`, Auftrag D3U).
/// Zurückhaltender als das Kapital: Ergebnis in `blattTitel`, Plus und Minus in `kopf`. Seit D3G stehen Name und Ergebnis
/// in einer Zeile (Name links, Ergebnis rechts), das spart eine Zeile.
struct GeldZeitraumFeld: View {
    let name: String?
    let box: GeldHauptbox
    let verlauf: HauptboxVerlauf

    var body: some View {
        GeldGlas(verlauf: verlauf) {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
                    if let name, !name.isEmpty {
                        Text(name)
                            .schrift(.neben)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    Spacer(minLength: 0)
                    ergebnis
                        .layoutPriority(1)
                }
                if let einnahmen = box.einnahmen.gezeigt, let ausgaben = box.ausgaben.gezeigt {
                    balken
                    HStack(spacing: Abstand.s16) {
                        GeldVorzeichenBetrag(text: "+" + GeldBetrag.ohneVorzeichen(einnahmen), stil: .kopf)
                        GeldVorzeichenBetrag(text: String(GeldRechnung.minusZeichen) + GeldBetrag.ohneVorzeichen(ausgaben), stil: .kopf)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var ergebnis: some View {
        switch box.differenz.zustand {
        case .wert:
            GeldVorzeichenBetrag(text: box.differenz.text ?? "", stil: .blattTitel)
        case .leer:
            GeldPosten(symbol: "plus", farbe: verlauf.schrift, betrag: "Buchung")
                .frame(minHeight: Mass.tippMin)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterZahl, farbe: verlauf.schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
        }
    }

    /// Anteil der Einnahmen an Einnahmen und Ausgaben (die Ausgaben kommen als positiver Wert).
    private var anteil: CGFloat? {
        let rein = max(box.einnahmen.wert ?? 0, 0)
        let raus = abs(box.ausgaben.wert ?? 0)
        guard rein + raus > 0 else { return nil }
        return CGFloat(rein / (rein + raus))
    }

    @ViewBuilder
    private var balken: some View {
        if let anteil {
            Capsule()
                .fill(verlauf.balkenSpur)
                .frame(height: Mass.balken)
                .overlay(alignment: .leading) {
                    GeometryReader { flaeche in
                        Capsule()
                            .fill(verlauf.schrift.farbe)
                            .frame(width: flaeche.size.width * anteil)
                    }
                }
                .accessibilityHidden(true)
        }
    }
}

/// Symbol mit Wort in der Geld-Box (leerer Zeitraum: „+ Buchung“), weiß wie die Schrift. Der Text kürzt sich, das Symbol nie.
/// Beträge mit Vorzeichen nehmen `GeldVorzeichenBetrag` (Auftrag D3U).
struct GeldPosten: View {
    let symbol: String
    let farbe: UIColor
    let betrag: String

    var body: some View {
        HStack(spacing: Abstand.s4) {
            GeldSymbol(name: symbol, farbe: farbe)
            Text(betrag)
                .schrift(.kopf)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }
}

/// Schulden (nur wenn es welche gibt): Glas über die ganze Breite, Symbol, „Schulden“, Betrag fett,
/// rechts die Zahl der Personen mit „›“. Antippen öffnet die Seite Schulden (Auftrag N10).
struct GeldSchuldenFeld: View {
    let schulden: GeldSchulden
    let verlauf: HauptboxVerlauf
    var aktion: (@MainActor () -> Void)?

    private var personen: String {
        schulden.personen.count == 1 ? "1 Person" : "\(schulden.personen.count) Personen"
    }

    var body: some View {
        Button {
            aktion?()
        } label: {
            GeldGlas(verlauf: verlauf, senkrecht: Abstand.s4) {
                // Ist die Zeile zu schmal (kleines iPhone), fällt „1 Person“ weg, statt dass „Schulden“ gekürzt wird.
                ViewThatFits(in: .horizontal) {
                    zeile(mitPersonen: true)
                    zeile(mitPersonen: false)
                }
                .frame(minHeight: Mass.tippMin)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Schulden \(schulden.summe.text ?? ""), \(personen)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(Bedienkennung.geldSchuldenFeld)
    }

    private func zeile(mitPersonen: Bool) -> some View {
        HStack(spacing: Abstand.s8) {
            GeldSymbol(name: "creditcard", farbe: verlauf.schrift)
            Text("Schulden")
                .schrift(.text)
                .lineLimit(1)
                .fixedSize()
            Text(schulden.summe.text ?? "")
                .fontWeight(.bold)
                .schrift(.kopf, schrumpft: 0.8)
                .lineLimit(1)
                .layoutPriority(1)
            Spacer(minLength: Abstand.s8)
            if mitPersonen {
                Text(personen)
                    .schrift(.neben)
                    .lineLimit(1)
                    .fixedSize()
            }
            GeldSymbol(name: "chevron.right", farbe: verlauf.schrift)
        }
    }
}

/// Jedes Symbol der Geld-Box (DESIGN_D2 Punkt 2): ohne Kreis, Strich fett, feste Größe in einem festen Feld, nie gestaucht.
/// Wird eine Zeile zu eng, kürzt sich der Text daneben. `nativ/werkzeug/vor_push.mjs` Regel 13 prüft das.
struct GeldSymbol: View {
    let name: String
    let farbe: UIColor
    var symbolGroesse: CGFloat = Mass.geldSymbol
    var feld: CGFloat = Mass.geldSymbolFeld

    var body: some View {
        Image(systemName: name)
            .font(.system(size: symbolGroesse, weight: .bold))
            .foregroundStyle(farbe.farbe)
            .frame(width: feld, height: feld)
            .fixedSize()
            .layoutPriority(2)
            .accessibilityHidden(true)
    }
}

/// Plus und Minus auf einer farbigen Box (Auftrag D3U): eine kleine weiße Marke mit dem Zeichen in Grün (Plus) oder Rot (Minus),
/// daneben der Betrag weiß wie alle Schrift der Box. Grün und Rot direkt auf Gold hätten nur etwa 1,3 : 1 Kontrast; auf der
/// weißen Marke stehen sie in der Stufe `schriftHell` (dasselbe Paar wie „weiss auf … knopf“, über 6 : 1). Die Zahl selbst
/// bekommt keine Pille (VORGABE §14 Regel 10). Überall gleich: Kapital-Box (Ergebnis und Legende), Kopf der Unterseiten.
struct GeldVorzeichen: View {
    let ton: GeldTon
    var gross = false

    private var zeichen: String { ton == .minus ? "minus" : "plus" }

    private var feld: CGFloat { gross ? Mass.vorzeichenGross : Mass.vorzeichen }

    var body: some View {
        Group {
            if gross {
                GeldSymbol(name: zeichen, farbe: ton.zeichenFarbe, symbolGroesse: Mass.vorzeichenZeichenGross, feld: Mass.vorzeichenGross)
            } else {
                GeldSymbol(name: zeichen, farbe: ton.zeichenFarbe, symbolGroesse: Mass.vorzeichenZeichen, feld: Mass.vorzeichen)
            }
        }
        .background(rgb(FesteFarbe.weiss).farbe, in: RoundedRectangle(cornerRadius: feld * Ecke.vorzeichenAnteil, style: .continuous))
    }
}

/// Ein Betrag mit Vorzeichen auf einer farbigen Box: Marke (`GeldVorzeichen`) und der Betrag ohne Zeichen, weiß. Ohne Vorzeichen
/// im Text („0,00 €“) steht nur der Text. VoiceOver liest den Betrag mit Zeichen.
struct GeldVorzeichenBetrag: View {
    let text: String
    let stil: Schrift
    var gross = false
    var schrumpft: CGFloat = 1

    var body: some View {
        if let ton = GeldRechnung.ton(text: text) {
            HStack(alignment: .center, spacing: gross ? Abstand.s8 : Abstand.s4) {
                GeldVorzeichen(ton: ton, gross: gross)
                Text(GeldBetrag.ohneVorzeichen(text))
                    .schrift(stil, schrumpft: schrumpft)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        } else {
            Text(text)
                .schrift(stil, schrumpft: schrumpft)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }
}

/// Betrag der Hauptbox: Euro groß, Cent (ab dem letzten Komma) kleiner (VORGABE §7 „Geld-Zahlen“).
struct GeldBetrag: View {
    let wert: Wert
    let verlauf: HauptboxVerlauf

    var body: some View {
        if let text = wert.gezeigt {
            let teile = GeldBetrag.teile(text)
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(teile.euro)
                    .schrift(.riesig, schrumpft: 0.6)
                Text(teile.cent)
                    .schrift(.zahl, schrumpft: 0.6)
            }
            .foregroundStyle(verlauf.schrift.farbe)
            .lineLimit(1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        } else {
            HauptboxZahl(wert: wert, verlauf: verlauf, plusWort: "Kapital")
        }
    }

    /// Teilt „5.977,50 €“ in „5.977“ und „,50 €“. Ohne Komma bleibt alles groß.
    static func teile(_ text: String) -> (euro: String, cent: String) {
        guard let komma = text.lastIndex(of: ",") else {
            return (text, "")
        }
        return (String(text[..<komma]), String(text[komma...]))
    }

    /// „+1.500,00 €“ oder „−355,00 €“ ohne das Vorzeichen vorn (das zeigt das Symbol Plus oder Minus davor).
    static func ohneVorzeichen(_ text: String) -> String {
        let vorzeichen: Set<Character> = ["+", "-", "\u{2212}"]
        guard let erstes = text.first, vorzeichen.contains(erstes) else {
            return text
        }
        return String(text.dropFirst()).trimmingCharacters(in: .whitespaces)
    }
}
