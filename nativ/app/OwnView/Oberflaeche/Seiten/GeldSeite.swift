import SwiftUI

/// Geld (VORGABE §8, Daten aus N4 `geld.schema.json`): die Geld-Box, darunter die eine Filterzeile (Pille Zeitraum: Woche,
/// Monat, Jahr) und die vier Kacheln als Raster 2 × 2 (Nachtrag D3R: Transaktionen, Dokumente, Fixkosten, Schulden). Ohne
/// Kapital: die leere Hauptbox wie in jedem Tab und direkt darunter die Zusatz-Box „Buchungen einlesen“; mit Inhalt steht sie
/// ruhig ganz unten. Kompakt (Abstände 12 wie im Raster), damit der Tab ohne Scrollen passt. Alle Beträge kommen fertig.
/// Seit Auftrag D2 (DESIGN_D2 Punkt 1 und 2) ist die Box helles Gold mit dunkler Schrift und klarer Rangfolge: Kapital groß,
/// darunter ein helles Glas-Feld für den Zeitraum (Ergebnis grün oder rot, Balken, Plus und Minus), und nur bei Schulden
/// ein zweites Glas-Feld über die ganze Breite. Alle Symbole kommen aus `GeldSymbol` (ohne Kreis, fett, feste Größe).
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
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                hauptbox
                if leer {
                    ZusatzBoxen(bereich: .gold, boxen: GeldSeite.zusatz)
                }
                FilterZeile {
                    ZeitraumPille(auswahl: $zustand.zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.zeitraumPille)
                        .fixedSize()
                    Spacer(minLength: 0)
                }
                GeldKachelRaster(ansicht: ansicht) { unterseite in
                    geldZustand.unterseite = unterseite
                }
                if !leer {
                    ZusatzBoxen(bereich: .gold, boxen: GeldSeite.zusatz, amEnde: true)
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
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
            LeereHauptbox(bereich: .gold, titel: "Kapital", wort: "Erste Buchung") {
                zustand.blatt = .neu
            }
        } else {
            GeldBox(ansicht: ansicht) {
                geldZustand.unterseite = .schulden
            }
        }
    }
}

/// Die Geld-Box (DESIGN_D2 Punkt 1 und 2). Rangfolge der Größen: Kapital (riesig) > Ergebnis des Zeitraums (blattTitel)
/// > Plus, Minus und Schulden (kopf, etwa gleich). Seit Auftrag D3G kompakt: engere Abstände, Zeitraum-Name und Ergebnis
/// in einer Zeile, das Schulden-Feld nur so hoch wie die Mindestgröße zum Tippen (44).
struct GeldBox: View {
    let ansicht: GeldAnsicht
    /// Was das Feld „Schulden“ beim Antippen tut (öffnet die Seite Schulden); ohne Aktion tut es nichts.
    var schuldenAktion: (@MainActor () -> Void)?

    private var verlauf: HauptboxVerlauf { .geld }
    private var box: GeldHauptbox { ansicht.hauptbox }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            HStack(spacing: Abstand.s4) {
                Text(box.titel.gezeigt ?? "Kapital")
                    .schrift(.kopf)
                    .lineLimit(1)
                    .truncationMode(.tail)
                GeldSymbol(name: "chevron.right", farbe: verlauf.schrift)
            }
            .foregroundStyle(verlauf.schrift.farbe)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            GeldBetrag(wert: box.zahl, verlauf: verlauf)
            GeldZeitraumFeld(name: ansicht.transaktionen?.name, box: box, verlauf: verlauf)
            if let schulden = ansicht.schulden, schulden.summe.zustand == .wert, (schulden.summe.wert ?? 0) > 0 {
                GeldSchuldenFeld(schulden: schulden, verlauf: verlauf, aktion: schuldenAktion)
            }
        }
        .padding(Abstand.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(verlauf.verlauf, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.hauptbox)
    }
}

/// Helles Glas in der Geld-Box (Weiß mit `Deckung.glasHell`), gleich für das Zeitraum- und das Schulden-Feld.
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

/// Zeitraum-Feld: Name („Dezember 2026“), Ergebnis grün (ab 0) oder rot, Balken grün/rot, Legende Plus und Minus.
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
                        GeldPosten(symbol: "plus", farbe: verlauf.plus, betrag: GeldBetrag.ohneVorzeichen(einnahmen))
                        GeldPosten(symbol: "minus", farbe: verlauf.minus, betrag: GeldBetrag.ohneVorzeichen(ausgaben))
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
            Text(box.differenz.text ?? "")
                .schrift(.blattTitel)
                .foregroundStyle(((box.differenz.wert ?? 0) >= 0 ? verlauf.plus : verlauf.minus).farbe)
                .lineLimit(1)
                .truncationMode(.tail)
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
                .fill(verlauf.minus.farbe)
                .frame(height: Mass.balken)
                .overlay(alignment: .leading) {
                    GeometryReader { flaeche in
                        Capsule()
                            .fill(verlauf.plus.farbe)
                            .frame(width: flaeche.size.width * anteil)
                    }
                }
                .accessibilityHidden(true)
        }
    }
}

/// Plus oder Minus mit Betrag (halbfett). Der Text kürzt sich, das Symbol nie.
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

/// Schulden (nur wenn es welche gibt): helles Glas über die ganze Breite, rotes Symbol, „Schulden“, Betrag fett,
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
            GeldSymbol(name: "creditcard", farbe: verlauf.minus)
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

    var body: some View {
        Image(systemName: name)
            .font(.system(size: Mass.geldSymbol, weight: .bold))
            .foregroundStyle(farbe.farbe)
            .frame(width: Mass.geldSymbolFeld, height: Mass.geldSymbolFeld)
            .fixedSize()
            .layoutPriority(2)
            .accessibilityHidden(true)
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
