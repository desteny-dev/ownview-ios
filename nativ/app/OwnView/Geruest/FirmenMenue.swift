import SwiftUI

/// Eine Gruppe im Firmen-Menü: eine Holding mit ihren Töchtern (die Holding selbst zuerst) oder die Firmen ohne Holding.
struct FirmenGruppe: Identifiable, Equatable {
    /// Kennung der Gruppe mit den Firmen ohne Holding.
    static let ohneHolding = "ohne-holding"

    let id: String
    let firmen: [FirmaAnsicht]

    /// Eine Holding mit Töchtern (sonst die Firmen ohne Holding).
    var istHolding: Bool { id != FirmenGruppe.ohneHolding }
}

extension FirmenDatei {
    /// Die Firmen fürs Menü: ein Abschnitt je Holding (sie selbst, darunter ihre Töchter), danach ein Abschnitt für alle
    /// Firmen ohne Holding. Eine Tochter, deren Holding nicht in der Liste steht, zählt zu den Firmen ohne Holding.
    var gruppen: [FirmenGruppe] {
        let kennungen = Set(firmen.map(\.kennung))
        var gruppen: [FirmenGruppe] = []
        var einzeln: [FirmaAnsicht] = []
        for firma in firmen {
            if let holding = firma.holding {
                if !kennungen.contains(holding) {
                    einzeln.append(firma)
                }
                continue
            }
            let toechter = firmen.filter { $0.holding == firma.kennung }
            if toechter.isEmpty {
                einzeln.append(firma)
            } else {
                gruppen.append(FirmenGruppe(id: firma.kennung, firmen: [firma] + toechter))
            }
        }
        if !einzeln.isEmpty {
            gruppen.append(FirmenGruppe(id: FirmenGruppe.ohneHolding, firmen: einzeln))
        }
        return gruppen
    }
}

/// Die Firmen-Pille im Kopf öffnet das Firmen-Blatt (Auftrag D2, DESIGN_D2 Punkt 3). Das kleine Apple-Menü kann nicht
/// einrücken, darum ein Blatt. Team, Firmen-Seite und Verlauf stehen nicht hier: Team öffnet die Kachel „Gerade da“,
/// Firmen-Seite und Verlauf stehen im Konto-Blatt.
struct FirmenMenue: View {
    @Bindable var zustand: AppZustand

    var body: some View {
        Button {
            zustand.blatt = .firmen
        } label: {
            FirmenPille(firma: zustand.firma, nameMax: zustand.breite > Mass.schmalBis ? Mass.firmenNameMax : Mass.firmenNameSchmal)
        }
        .accessibilityIdentifier(Bedienkennung.firmenPille)
    }
}

/// Firmen-Menü als Blatt von unten, wie die Ordnerliste in Apple Mail (DESIGN_D2 Punkt 3): eine Apple-Liste mit Abschnitten.
/// Oben „Alle Firmen“ (N11: die Summe über alle eigenen Firmen). Abschnitt „Holding“: die Holding mit Logo und der Zahl ihrer Firmen,
/// die Töchter darunter eingerückt mit einer feinen Linie. Firmen ohne Holding in einem eigenen Abschnitt. Darunter „Team“ und
/// „Firmen-Seite“ der gewählten Firma (N11), „Firma hinzufügen“ ganz unten. Die Ordnung zeigt die Darstellung, nicht der Name.
struct FirmenBlatt: View {
    let zustand: AppZustand
    @Environment(\.teamZustand) private var aussen
    @State private var eigener = TeamZustand()
    /// Das Blatt öffnet hoch, damit „Team“ und „Firmen-Seite“ ohne Ziehen zu sehen sind.
    @State private var hoehe = PresentationDetent.large

    private var teamZustand: TeamZustand { aussen ?? eigener }

    var body: some View {
        VStack(spacing: 0) {
            if teamZustand.alleOffen {
                FirmenAlleAnsicht(zustand: zustand, teamZustand: teamZustand)
            } else {
                liste
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.firmenBlatt)
        .presentationDetents([.medium, .large], selection: $hoehe)
        .presentationDragIndicator(.visible)
        .task {
            await teamZustand.ladeAlle(zustand: zustand)
        }
    }

    private var alleAntworten: [String: TeamAnsicht] { teamZustand.antworten(zustand: zustand) }

    private var liste: some View {
        VStack(spacing: 0) {
            BlattKopf(titel: "Firmen")
            List {
                Section {
                    FirmenAktionZeile(
                        symbol: "building.2",
                        bereich: .smaragd,
                        titel: "Alle Firmen",
                        unter: alleUnter,
                        kennung: Bedienkennung.firmenAlle
                    ) {
                        teamZustand.alleOffen = true
                    }
                    .listRowInsets(EdgeInsets(top: 0, leading: Abstand.s16, bottom: 0, trailing: Abstand.s16))
                }
                ForEach(zustand.firmen.gruppen) { gruppe in
                    Section {
                        ForEach(Array(gruppe.firmen.enumerated()), id: \.element.id) { index, firma in
                            FirmenZeile(
                                firma: firma,
                                unter: gruppe.istHolding && index == 0 ? FirmenBlatt.anzahl(gruppe.firmen.count - 1) : nil,
                                eingerueckt: gruppe.istHolding && index > 0,
                                aktiv: firma.kennung == zustand.firma?.kennung
                            ) {
                                zustand.firmaKennung = firma.kennung
                                zustand.blatt = nil
                            }
                            .listRowInsets(EdgeInsets(top: 0, leading: Abstand.s16, bottom: 0, trailing: Abstand.s16))
                        }
                    } header: {
                        if gruppe.istHolding {
                            Text("Holding")
                        }
                    }
                }
                if zustand.firma != nil {
                    Section {
                        FirmenAktionZeile(
                            symbol: "person.2",
                            bereich: .smaragd,
                            titel: "Team",
                            unter: teamUnter,
                            kennung: Bedienkennung.firmenTeam
                        ) {
                            zustand.blatt = nil
                            zustand.oeffne(.team)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: Abstand.s16, bottom: 0, trailing: Abstand.s16))
                        FirmenAktionZeile(
                            symbol: "building",
                            bereich: .blau,
                            titel: "Firmen-Seite",
                            unter: nil,
                            kennung: Bedienkennung.firmenSeiteZeile
                        ) {
                            zustand.blatt = nil
                            zustand.oeffne(.firmenSeite)
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: Abstand.s16, bottom: 0, trailing: Abstand.s16))
                    } header: {
                        Text("Aktive Firma")
                    }
                }
                Section {
                    Button {
                        zustand.blatt = nil
                        zustand.oeffne(.neueFirma)
                    } label: {
                        Label("Firma hinzufügen", systemImage: "plus")
                            .schrift(.text)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
    }

    /// Unter „Alle Firmen“: „Heute da 3 von 9 · 4 Firmen“; grauer Platzhalter, solange eine Antwort fehlt.
    private var alleUnter: Wert {
        switch TeamRechnung.alle(firmen: zustand.firmen.firmen, teams: alleAntworten) {
        case .laedt: return .unbekannt
        case .summe(let summe): return .text("Heute da \(summe.text) · \(summe.firmenText)")
        }
    }

    /// Unter „Team“: „Heute da 2 von 6“ der gewählten Firma; „Nur du“, wenn sie allein ist; nichts ohne Zugang.
    private var teamUnter: Wert {
        switch TeamRechnung.stand(zustand.team == .laedt ? nil : zustand.team) {
        case .laedt: return .unbekannt
        case .keinZugang: return .leer
        case .allein: return .text("Nur du")
        case .zahl(let da, let von): return .text("Heute da \(da) von \(von)")
        }
    }

    /// „1 Firma“, „3 Firmen“: die Zahl der Töchter unter der Holding.
    static func anzahl(_ zahl: Int) -> String {
        zahl == 1 ? "1 Firma" : "\(zahl) Firmen"
    }
}

/// Eine Firma im Firmen-Blatt: Logo, Name (lang: gekürzt), bei der Holding darunter die Zahl ihrer Firmen, rechts ein Haken
/// bei der aktiven. Eine Tochter steht eingerückt hinter einer feinen Linie.
struct FirmenZeile: View {
    let firma: FirmaAnsicht
    let unter: String?
    let eingerueckt: Bool
    let aktiv: Bool
    let waehle: @MainActor () -> Void

    var body: some View {
        Button {
            waehle()
        } label: {
            HStack(spacing: Abstand.s12) {
                if eingerueckt {
                    Rectangle()
                        .fill(Farbe.trennlinie.wert)
                        .frame(width: Mass.einzugLinie, height: Mass.zeile)
                        .padding(.leading, (Mass.logoMenue - Mass.einzugLinie) / 2)
                        .accessibilityHidden(true)
                }
                FirmenLogo(firma: firma, kante: Mass.logoMenue)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(firma.name)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if let unter {
                        Text(unter)
                            .schrift(.klein)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                if aktiv {
                    Image(systemName: "checkmark")
                        .schrift(.kopf)
                        .foregroundStyle(Farbe.text.wert)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: Mass.zeile)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(firma.name)
        .accessibilityValue(unter ?? "")
        .accessibilityAddTraits(aktiv ? [.isButton, .isSelected] : .isButton)
    }
}

/// Firmen-Pille: Logo, Name (lang: gekürzt), kleiner Pfeil nach unten.
struct FirmenPille: View {
    let firma: FirmaAnsicht?
    let nameMax: CGFloat

    var body: some View {
        HStack(spacing: Abstand.s8) {
            FirmenLogo(firma: firma, kante: Mass.logoKopf)
            Text(firma?.name ?? "")
                .schrift(.kopf)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: nameMax, alignment: .leading)
                .fixedSize(horizontal: true, vertical: false)
            Image(systemName: "chevron.down")
                .schrift(.kleinFett)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Farbe.text.wert)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Firma: \(firma?.name ?? "keine")")
    }
}
