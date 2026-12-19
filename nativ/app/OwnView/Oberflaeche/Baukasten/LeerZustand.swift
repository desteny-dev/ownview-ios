import SwiftUI

// Leerer Tab, überall gleich (Auftrag D3R Punkt 4): dieselbe Hauptbox wie sonst, blass in der Farbe des Bereichs, in der Mitte
// das große „+“ im Basis-Plus-Design (das Symbol-Feld aus dem Blatt „Neu“, nur groß) und ein Wort für die Hauptaktion des Tabs.
// Kein zweiter Hinweis mit derselben Aktion darunter. Darunter höchstens drei Zusatz-Boxen für Zusatzfunktionen, nie die
// Hauptaktion: Ist der Tab leer, direkt unter der Hauptbox; hat er Inhalt, ruhig ganz unten am Ende.
// Seit Nachtrag D3R hat auch Geld beides.

/// Die leere Hauptbox eines Tabs. Die ganze Box ist der Knopf für die Hauptaktion. Ohne Aktion (Nachtrag D3R, Seite Dokumente:
/// die App kann noch nichts anlegen) steht dieselbe Box ohne „+“ und ist kein Knopf; `wort` ist dann ein ruhiger Satz.
struct LeereHauptbox: View {
    let bereich: BereichFarbe
    let titel: String
    /// Ein Wort für die Hauptaktion („Erstes Ziel“, „Erster Termin“); ohne Aktion ein kurzer Satz.
    let wort: String
    let aktion: (@MainActor () -> Void)?

    init(bereich: BereichFarbe, titel: String, wort: String, aktion: (@MainActor () -> Void)?) {
        self.bereich = bereich
        self.titel = titel
        self.wort = wort
        self.aktion = aktion
    }

    var body: some View {
        if let aktion {
            Button(action: aktion) {
                box(mitPlus: true)
            }
            .buttonStyle(.plain)
            .frame(minHeight: Mass.tippMin)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(titel): \(wort)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(Bedienkennung.leereHauptbox)
        } else {
            box(mitPlus: false)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(Bedienkennung.leereHauptbox)
        }
    }

    private func box(mitPlus: Bool) -> some View {
        VStack(spacing: Abstand.s12) {
            HStack {
                HauptboxTitel(titel: titel, farbe: Farbe.text.ui)
                Spacer(minLength: 0)
            }
            Spacer(minLength: 0)
            if mitPlus {
                GrossesPlus(bereich: bereich)
            }
            Text(wort)
                .schrift(mitPlus ? .kopf : .text)
                .foregroundStyle(Farbe.text.wert)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, minHeight: Mass.leereHauptbox)
        .background(bereich.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
    }
}

/// Das große „+“: dasselbe Symbol-Feld wie die Boxen im Blatt „Neu“ (Grund wie der Knopf des Bereichs, „+“ weiß), nur groß.
struct GrossesPlus: View {
    let bereich: BereichFarbe

    var body: some View {
        Image(systemName: "plus")
            .schrift(.titel)
            .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            .frame(width: Mass.plusGross, height: Mass.plusGross)
            .background(bereich.symbolFeld.farbe, in: RoundedRectangle(cornerRadius: Ecke.plusGross, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Eine Zusatz-Box: Symbol und kurzer Name. Was sie tut: eine Aktion in der App oder die passende Stelle der Web-App,
/// solange die App die Funktion noch nicht hat (Pfad auf `Netz.server`).
struct ZusatzBox: Identifiable {
    enum Ziel {
        case aktion(@MainActor () -> Void)
        case web(String)
    }

    let symbol: String
    let name: String
    let ziel: Ziel

    var id: String { name }
}

/// Höchstens drei Zusatz-Boxen nebeneinander, gleich breit, in Kachel-Weiß mit dem Symbol-Feld des Bereichs.
/// `amEnde`: Der Tab hat Inhalt, die Boxen stehen ruhig am Ende (mit dem Abstand zwischen Bereichen davor).
struct ZusatzBoxen: View {
    let bereich: BereichFarbe
    let boxen: [ZusatzBox]
    var amEnde = false

    @Environment(\.openURL) private var oeffne

    /// So viele zeigt die Reihe höchstens (Auftrag D3R Punkt 4).
    static let hoechstens = 3

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.zwischenKacheln) {
            ForEach(boxen.prefix(Self.hoechstens)) { box in
                Button {
                    switch box.ziel {
                    case .aktion(let aktion):
                        aktion()
                    case .web(let pfad):
                        oeffne(Netz.server.appending(path: pfad))
                    }
                } label: {
                    VStack(alignment: .leading, spacing: Abstand.s8) {
                        SymbolFeld(symbol: box.symbol, bereich: bereich)
                        Text(box.name)
                            .schrift(.neben)
                            .foregroundStyle(Farbe.text.wert)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(Abstand.s12)
                    .frame(maxWidth: .infinity, minHeight: Mass.zusatzBox, maxHeight: .infinity, alignment: .topLeading)
                    .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.zusatzBox, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: Ecke.zusatzBox, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(box.name)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, amEnde ? Abstand.zwischenBereichen : Abstand.umFilterZeile)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.zusatzBoxen)
    }
}
