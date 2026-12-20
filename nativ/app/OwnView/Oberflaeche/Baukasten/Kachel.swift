import SwiftUI

/// Die eine Kachel der App (Nachtrag D3R Punkt 3). Sie trägt die Farbe ihres Bereichs in derselben Machart wie die Hauptbox
/// (derselbe Verlauf über `farbFlaeche`, dieselbe Schrift: Weiß, auf Gold und Grün mit dezentem Schatten) und kennt genau zwei Arten:
/// - `.knopf`: Symbol, Name und „›“, ohne Zahl (z. B. „Transaktionen“, „Dokumente“);
/// - `.zahl(wert, plusWort:)`: dazu oben rechts genau eine Zahl (z. B. „1.269 €/Mon“). Leer: „+ Wort“; lädt: Platzhalter.
/// Oben links das Symbol auf Glas, darunter über die volle Breite der Name mit „›“ (so passt „Transaktionen“ auch auf dem kleinen
/// iPhone ganz). Beide Arten sind gleich hoch. Ein Tipp öffnet die Seite dahinter.
/// `fuss`: nur die Kachel Zeit auf Start hat darunter ihren Knopf Start/Stopp (die Hauptaktion der App, Ausnahme im Bericht D3R).
/// `nativ/werkzeug/vor_push.mjs` Regel 20 lässt Kacheln nur über diesen Typ zu.
struct Kachel<Fuss: View>: View {
    enum Art: Equatable {
        case knopf
        case zahl(Wert, plusWort: String)
    }

    let titel: String
    let symbol: String
    let verlauf: HauptboxVerlauf
    let art: Art
    let aktion: @MainActor () -> Void
    let fuss: Fuss

    init(
        titel: String,
        symbol: String,
        verlauf: HauptboxVerlauf,
        art: Art = .knopf,
        aktion: @escaping @MainActor () -> Void,
        @ViewBuilder fuss: () -> Fuss
    ) {
        self.titel = titel
        self.symbol = symbol
        self.verlauf = verlauf
        self.art = art
        self.aktion = aktion
        self.fuss = fuss()
    }

    private var schrift: UIColor { verlauf.schrift }
    private var form: RoundedRectangle { RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous) }
    private var ohneFuss: Bool { Fuss.self == EmptyView.self }

    var body: some View {
        if ohneFuss {
            Button(action: aktion) {
                karte
            }
            .buttonStyle(.plain)
            .frame(minHeight: Mass.tippMin)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(beschreibung)
            .accessibilityAddTraits(.isButton)
        } else {
            // Mit Knopf darin: die Kachel öffnet beim Tippen daneben, der Knopf bleibt ein eigener Knopf.
            karte
                .frame(minHeight: Mass.tippMin)
                .onTapGesture(perform: aktion)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(beschreibung)
                .accessibilityAddTraits(.isButton)
        }
    }

    private var karte: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            HStack(alignment: .center, spacing: Abstand.s8) {
                KachelSymbol(symbol: symbol, verlauf: verlauf)
                Spacer(minLength: 0)
                zahl
            }
            HStack(spacing: Abstand.s4) {
                Text(titel)
                    .schrift(.kopf, schrumpft: 0.8)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .accessibilityHidden(true)
            }
            if !ohneFuss {
                Spacer(minLength: 0)
                fuss
            }
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .farbFlaeche(verlauf, ecke: Ecke.kachel)
        .contentShape(form)
    }

    @ViewBuilder
    private var zahl: some View {
        if case let .zahl(wert, plusWort) = art {
            switch wert.zustand {
            case .wert:
                Text(wert.text ?? "")
                    .schrift(.blattTitel, schrumpft: 0.5)
                    .lineLimit(1)
                    .layoutPriority(1)
            case .leer:
                PlusEingang(wort: plusWort, farbe: schrift)
            case .unbekannt:
                Platzhalter(groesse: Mass.platzhalterZahl, farbe: schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
            }
        }
    }

    private var beschreibung: String {
        guard case let .zahl(wert, plusWort) = art else {
            return titel
        }
        switch wert.zustand {
        case .wert: return "\(titel), \(wert.text ?? "")"
        case .leer: return "\(titel), noch leer, tippen für \(plusWort)"
        case .unbekannt: return "\(titel), lädt"
        }
    }
}

extension Kachel where Fuss == EmptyView {
    init(titel: String, symbol: String, verlauf: HauptboxVerlauf, art: Art = .knopf, aktion: @escaping @MainActor () -> Void) {
        self.init(titel: titel, symbol: symbol, verlauf: verlauf, art: art, aktion: aktion) { EmptyView() }
    }
}

/// Symbol einer Kachel: auf hellem Glas wie die Felder der Hauptbox, in der Schrift des Verlaufs.
private struct KachelSymbol: View {
    let symbol: String
    let verlauf: HauptboxVerlauf

    var body: some View {
        Image(systemName: symbol)
            .schrift(.kleinFett)
            .foregroundStyle(verlauf.schrift.farbe)
            .frame(width: Mass.symbolFeld, height: Mass.symbolFeld)
            .background(verlauf.glas, in: RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Kopf einer Kachel oder Karte: Symbol-Feld in der Farbe des Bereichs, Titel in Textfarbe, bei tieferer Seite „›“.
struct KartenKopf: View {
    let titel: String
    let bereich: BereichFarbe
    let symbol: String
    var pfeil = false

    var body: some View {
        HStack(spacing: Abstand.s8) {
            SymbolFeld(symbol: symbol, bereich: bereich)
            Text(titel)
                .schrift(.kopf, schrumpft: 0.8)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(1)
            Spacer(minLength: 0)
            if pfeil {
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Farbiges Symbol-Feld (VORGABE V2 §7): Grund in der Farbe des Bereichs (`bereichsGrund`), Symbol weiß.
struct SymbolFeld: View {
    let symbol: String
    let bereich: BereichFarbe

    var body: some View {
        Image(systemName: symbol)
            .schrift(.kleinFett)
            .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            .frame(width: Mass.symbolFeld, height: Mass.symbolFeld)
            .bereichsGrund(bereich, ecke: Ecke.symbolFeld)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Grund in der Farbe eines Bereichs (Auftrag D3T Punkt 2) für Symbol-Felder, Firmen-Symbole, Vorschau-Felder und farbige
    /// Knöpfe: der Verlauf des Bereichs (`BereichFarbe.verlauf`) über `farbFlaeche`, also dieselbe Farbe, dieselbe weiße
    /// Schrift und derselbe Schatten wie die Box des Bereichs (Kontrast-Paare „schrift auf <verlauf> <n>“). Zustände ohne
    /// Bereich (Grau) tragen ihren Knopf-Grund. `nativ/werkzeug/vor_push.mjs` Regel 25.
    @ViewBuilder
    func bereichsGrund(_ bereich: BereichFarbe, ecke: CGFloat) -> some View {
        if let verlauf = bereich.verlauf {
            farbFlaeche(verlauf, ecke: ecke)
        } else {
            foregroundStyle(rgb(FesteFarbe.weiss).farbe)
                .background(bereich.knopf.farbe, in: RoundedRectangle(cornerRadius: ecke, style: .continuous))
        }
    }
}

/// Zeit-Chip (DESIGN_START_V2 Punkt 4): kurzer Text in Textfarbe auf dem zarten Grund des Bereichs.
struct ZeitChip: View {
    let text: String
    let bereich: BereichFarbe

    var body: some View {
        Text(text)
            .schrift(.neben)
            .foregroundStyle(Farbe.text.wert)
            .lineLimit(1)
            .padding(.horizontal, Abstand.s8)
            .padding(.vertical, Abstand.s4)
            .background(bereich.zart.farbe, in: Capsule())
    }
}

/// „+“ mit einem Wort („+ Ziel“): der Eingang einer leeren Kachel, eines leeren Felds oder einer leeren Hauptbox.
struct PlusEingang: View {
    let wort: String
    let farbe: UIColor

    var body: some View {
        HStack(spacing: Abstand.s4) {
            Image(systemName: "plus")
                .accessibilityHidden(true)
            Text(wort)
        }
        .schrift(.kopf)
        .foregroundStyle(farbe.farbe)
        .frame(minHeight: Mass.tippMin)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Neu: \(wort)")
    }
}

/// Grauer Platzhalter in der Form des Inhalts (Zustand „lädt“): nie „0“, nie „+“.
struct Platzhalter: View {
    let groesse: CGSize
    let farbe: UIColor

    var body: some View {
        Capsule()
            .fill(farbe.farbe)
            .frame(width: groesse.width, height: groesse.height)
            .accessibilityLabel("Lädt")
    }
}

/// Kapsel-Knopf mit einem Wort, nie ein Symbol (VORGABE §1.5). Höchstens einer je Bildschirm als Hauptknopf.
/// Mit `bereich:` trägt er die Farbe des Bereichs wie dessen Box (Auftrag D3T, `bereichsGrund`); mit `grund:` eine feste Farbe
/// (Stopp, die weiße Pille auf der Zeit-Kachel).
struct KapselKnopf: View {
    let wort: String
    let grund: UIColor
    let bereich: BereichFarbe?
    let schrift: UIColor
    let hoehe: CGFloat
    /// Auftrag N14: die Antwort des Servers fehlt noch. Der Knopf bleibt in seiner Farbe, zeigt ruhig ein Rad statt des
    /// Worts und tut nichts (ein zweiter Tipp schickt nichts doppelt).
    let arbeitet: Bool
    let aktion: @MainActor () -> Void

    init(wort: String, grund: UIColor, schrift: UIColor = rgb(FesteFarbe.weiss), hoehe: CGFloat = Mass.knopfKlein, arbeitet: Bool = false,
         aktion: @escaping @MainActor () -> Void) {
        self.wort = wort
        self.grund = grund
        self.bereich = nil
        self.schrift = schrift
        self.hoehe = hoehe
        self.arbeitet = arbeitet
        self.aktion = aktion
    }

    init(wort: String, bereich: BereichFarbe, hoehe: CGFloat = Mass.knopfKlein, arbeitet: Bool = false,
         aktion: @escaping @MainActor () -> Void) {
        self.wort = wort
        self.grund = bereich.knopf
        self.bereich = bereich
        self.schrift = rgb(FesteFarbe.weiss)
        self.hoehe = hoehe
        self.arbeitet = arbeitet
        self.aktion = aktion
    }

    /// Gesperrt (`.disabled(true)` außen): grau und lesbar wie bei Apple (`Gesperrt`), nie durchscheinend (Auftrag F1).
    @Environment(\.isEnabled) private var aktiv

    var body: some View {
        Button {
            if !arbeitet {
                aktion()
            }
        } label: {
            Text(wort)
                .schrift(.kopf)
                .lineLimit(1)
                .foregroundStyle((aktiv ? schrift : Gesperrt.schrift).farbe)
                .opacity(arbeitet ? 0 : 1)
                .overlay {
                    if arbeitet {
                        ProgressView()
                            .tint((aktiv ? schrift : Gesperrt.schrift).farbe)
                    }
                }
                .padding(.horizontal, Abstand.s16)
                .frame(maxWidth: .infinity, minHeight: hoehe)
                .modifier(KapselGrund(grund: aktiv ? grund : Gesperrt.grund, bereich: aktiv ? bereich : nil, hoehe: hoehe))
                .contentShape(Capsule())
        }
        .buttonStyle(OhneSperrBlasse())
        .accessibilityValue(arbeitet ? "wird gesichert" : "")
    }
}

/// Grund des Kapsel-Knopfs: der Bereich (Verlauf mit Schatten, Ecke = halbe Höhe, also eine Kapsel) oder die feste Farbe.
private struct KapselGrund: ViewModifier {
    let grund: UIColor
    let bereich: BereichFarbe?
    let hoehe: CGFloat

    @ViewBuilder
    func body(content: Content) -> some View {
        if let bereich {
            content.bereichsGrund(bereich, ecke: hoehe / 2)
        } else {
            content.background(grund.farbe, in: Capsule())
        }
    }
}

/// Knopf-Stil für Knöpfe, die ihr Aussehen beim Sperren selbst wählen (`Gesperrt`, Auftrag F1): zeigt das Label, wie es ist,
/// und macht es nur beim Drücken kurz blasser. Anders als Apples Stile legt er über einen gesperrten Knopf keine zweite Blässe,
/// damit die graue Schrift lesbar bleibt (4,5 : 1, Paar „gesperrt schrift auf gesperrt grund“).
struct OhneSperrBlasse: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? Deckung.gedrueckt : 1)
    }
}
