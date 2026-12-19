import SwiftUI

/// Kachel (VORGABE V2 §7): weißer Grund (dunkel #1C1C1E), die Farbe des Bereichs nur als Akzent: farbiges Symbol-Feld
/// im Kopf, Titel in Textfarbe (bei tieferer Seite „›“). Mindestens eine Raster-Zeile hoch (`Mass.kachelZeile`); wächst,
/// wenn der Inhalt mehr braucht. Eine leere Kachel hat denselben Kopf und zeigt statt Nullwerten ein „+“ mit einem Wort.
struct Kachel<Inhalt: View>: View {
    let titel: String
    let bereich: BereichFarbe
    let symbol: String
    let pfeil: Bool
    let inhalt: Inhalt

    init(titel: String, bereich: BereichFarbe, symbol: String, pfeil: Bool = false, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.bereich = bereich
        self.symbol = symbol
        self.pfeil = pfeil
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            KartenKopf(titel: titel, bereich: bereich, symbol: symbol, pfeil: pfeil)
            inhalt
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, minHeight: Mass.kachelZeile, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .accessibilityElement(children: .contain)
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

/// Farbiges Symbol-Feld (VORGABE V2 §7): Grund wie der Knopf des Bereichs, Symbol weiß (Weiß auf dem Knopf-Grund hält 4,5 : 1).
struct SymbolFeld: View {
    let symbol: String
    let bereich: BereichFarbe

    var body: some View {
        Image(systemName: symbol)
            .schrift(.kleinFett)
            .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            .frame(width: Mass.symbolFeld, height: Mass.symbolFeld)
            .background(bereich.symbolFeld.farbe, in: RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
            .accessibilityHidden(true)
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
struct KapselKnopf: View {
    let wort: String
    let grund: UIColor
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
        self.schrift = schrift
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
                .background((aktiv ? grund : Gesperrt.grund).farbe, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(OhneSperrBlasse())
        .accessibilityValue(arbeitet ? "wird gesichert" : "")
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
