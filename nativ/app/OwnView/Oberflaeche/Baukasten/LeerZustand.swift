import SwiftUI

// Leerer Tab, überall gleich (Auftrag D3R Punkt 4, seit D3S in voller Farbe): dieselbe Hauptbox wie sonst, im vollen Verlauf
// des Bereichs (`farbFlaeche`), in der Mitte das große „+“ weiß auf Glas und ein Wort für die Hauptaktion des Tabs. Kein zweiter
// Hinweis mit derselben Aktion darunter. Darunter höchstens drei Zusatz-Boxen für Zusatzfunktionen, nie die Hauptaktion: Ist der
// Tab leer, direkt unter der Hauptbox; hat er Inhalt, ruhig ganz unten am Ende. Seit Nachtrag D3R hat auch Geld beides.

/// Die leere Hauptbox eines Tabs. Die Box ist der Knopf für die Hauptaktion. Ohne Aktion (Nachtrag D3R, Seite Dokumente:
/// die App kann noch nichts anlegen) steht dieselbe Box ohne „+“ und ist kein Knopf; `wort` ist dann ein ruhiger Satz.
/// `filter`: der Filter der Seite oben rechts wie in jeder Hauptbox (Auftrag D3S Punkt 5), z. B. die Zeitraum-Pille auf Geld.
/// Mit Filter ist nur die Mitte (das „+“ und das Wort) der Knopf, damit das Menü der Pille seinen eigenen Tipp behält.
struct LeereHauptbox<Filter: View>: View {
    let verlauf: HauptboxVerlauf
    let titel: String
    /// Ein Wort für die Hauptaktion („Erstes Ziel“, „Erster Termin“); ohne Aktion ein kurzer Satz.
    let wort: String
    let aktion: (@MainActor () -> Void)?
    let filter: Filter

    init(verlauf: HauptboxVerlauf, titel: String, wort: String, aktion: (@MainActor () -> Void)?, @ViewBuilder filter: () -> Filter) {
        self.verlauf = verlauf
        self.titel = titel
        self.wort = wort
        self.aktion = aktion
        self.filter = filter()
    }

    private var ohneFilter: Bool { Filter.self == EmptyView.self }
    private var form: RoundedRectangle { RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous) }

    var body: some View {
        if let aktion, ohneFilter {
            Button(action: aktion) {
                box {
                    mitte(mitPlus: true)
                }
            }
            .buttonStyle(.plain)
            .frame(minHeight: Mass.tippMin)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(titel): \(wort)")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(Bedienkennung.leereHauptbox)
        } else if let aktion {
            box {
                Button(action: aktion) {
                    mitte(mitPlus: true)
                        .frame(maxWidth: .infinity, minHeight: Mass.tippMin, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(titel): \(wort)")
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier(Bedienkennung.leereHauptbox)
            }
            .accessibilityElement(children: .contain)
        } else {
            box {
                mitte(mitPlus: false)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(Bedienkennung.leereHauptbox)
        }
    }

    private func box<Mitte: View>(@ViewBuilder mitte: () -> Mitte) -> some View {
        VStack(spacing: Abstand.s12) {
            BoxKopf(titel: titel) {
                filter
            }
            mitte()
        }
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, minHeight: Mass.leereHauptbox)
        .farbFlaeche(verlauf, ecke: Ecke.hauptbox)
        .contentShape(form)
    }

    private func mitte(mitPlus: Bool) -> some View {
        VStack(spacing: Abstand.s12) {
            Spacer(minLength: 0)
            if mitPlus {
                GrossesPlus(verlauf: verlauf)
            }
            Text(wort)
                .schrift(mitPlus ? .kopf : .text)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
    }
}

extension LeereHauptbox where Filter == EmptyView {
    init(verlauf: HauptboxVerlauf, titel: String, wort: String, aktion: (@MainActor () -> Void)?) {
        self.init(verlauf: verlauf, titel: titel, wort: wort, aktion: aktion) { EmptyView() }
    }

    /// Mit der Farbe eines Bereichs (so ruft die Seite Dokumente die Box, die D4 baut): derselbe volle Verlauf wie der Tab
    /// dieses Bereichs.
    init(bereich: BereichFarbe, titel: String, wort: String, aktion: (@MainActor () -> Void)?) {
        self.init(verlauf: HauptboxVerlauf.zu(bereich), titel: titel, wort: wort, aktion: aktion)
    }
}

extension HauptboxVerlauf {
    /// Der Verlauf zum Bereich: Blau ist der Kalender, Violett die Ziele, Gold das Geld, Smaragd und Grün das Team.
    static func zu(_ bereich: BereichFarbe) -> HauptboxVerlauf {
        switch bereich {
        case .blau: return .kalender
        case .violett: return .ziele
        case .gold: return .geld
        case .smaragd, .gruen: return .team
        default: return .start
        }
    }
}

/// Das große „+“ der leeren Hauptbox: weiß auf Glas, in der Form des Symbol-Felds aus dem Blatt „Neu“, nur groß.
struct GrossesPlus: View {
    let verlauf: HauptboxVerlauf

    var body: some View {
        Image(systemName: "plus")
            .schrift(.titel)
            .foregroundStyle(verlauf.schrift.farbe)
            .frame(width: Mass.plusGross, height: Mass.plusGross)
            .background(verlauf.glas, in: RoundedRectangle(cornerRadius: Ecke.plusGross, style: .continuous))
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
/// Den Abstand davor setzt der `SeitenStapel` (Auftrag D3S Punkt 1), die Reihe selbst keinen.
struct ZusatzBoxen: View {
    let bereich: BereichFarbe
    let boxen: [ZusatzBox]

    @Environment(\.openURL) private var oeffne

    /// So viele zeigt die Reihe höchstens (Auftrag D3R Punkt 4).
    static let hoechstens = 3

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.zwischenBoxen) {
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
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.zusatzBoxen)
    }
}
