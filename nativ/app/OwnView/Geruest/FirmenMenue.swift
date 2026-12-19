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
/// einrücken, darum ein Blatt. Team öffnet die Kachel „Gerade da“ auf Start und die Firmen-Seite; die Firmen-Seite öffnet „›“ im
/// Blatt; Verlauf steht im Konto-Blatt.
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

/// Firmen-Menü als Apple-Blatt von unten (Auftrag D3S Punkt 4): runde Ecken, die Seite dahinter abgedunkelt, öffnet in
/// mittlerer Höhe; nach oben ziehen macht es groß, nach unten wischen schließt es (Griff oben). Eine Liste aus Boxen ohne
/// Trennstriche: ganz oben abgesetzt „Alle Firmen“ als farbige Box mit eigenem Symbol und der Summe (N11), darunter „Holding“
/// je Holding eine Box mit ihren Töchtern eingerückt, dann „Firmen“ je Einzelfirma eine Box, „+ Firma hinzufügen“ zuletzt.
/// Die Ordnung zeigt die Darstellung, nicht der Name.
struct FirmenBlatt: View {
    let zustand: AppZustand
    @Environment(\.teamZustand) private var aussen
    @State private var eigener = TeamZustand()
    /// Das Blatt öffnet in mittlerer Höhe (Apple-Blatt); nach oben ziehen zeigt alle Firmen.
    @State private var hoehe = PresentationDetent.medium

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
        .presentationBackgroundInteraction(.disabled)
        .task {
            await teamZustand.ladeAlle(zustand: zustand)
        }
    }

    private var alleAntworten: [String: TeamAnsicht] { teamZustand.antworten(zustand: zustand) }

    /// Eine aufgeräumte Liste ohne Trennstriche (Auftrag D3S Punkt 4): oben abgesetzt „Alle Firmen“, darunter „Holding“ (je
    /// Holding eine Box, die Töchter eingerückt darin), dann „Firmen“ (je Einzelfirma eine Box), ganz unten „+ Firma hinzufügen“. Team erreicht man über die
    /// Team-Kachel auf Start und über die Firmen-Seite, darum steht hier kein Bereich „Aktive Firma“ mehr.
    private var liste: some View {
        VStack(spacing: 0) {
            BlattKopf(titel: "Firmen")
            ScrollView {
                VStack(spacing: Abstand.zwischenBoxen) {
                    FirmenAlleBox(unter: alleUnter) {
                        teamZustand.alleOffen = true
                    }
                    if !holdings.isEmpty {
                        FirmenAbschnitt(titel: "Holding")
                        ForEach(holdings) { gruppe in
                            FirmenBox {
                                ForEach(Array(gruppe.firmen.enumerated()), id: \.element.id) { index, firma in
                                    zeile(
                                        firma,
                                        unter: index == 0 ? FirmenBlatt.anzahl(gruppe.firmen.count - 1) : nil,
                                        eingerueckt: index > 0
                                    )
                                }
                            }
                        }
                    }
                    if !einzeln.isEmpty {
                        FirmenAbschnitt(titel: "Firmen")
                        ForEach(einzeln) { firma in
                            FirmenBox {
                                zeile(firma, unter: nil, eingerueckt: false)
                            }
                        }
                    }
                    Button {
                        zustand.blatt = nil
                        zustand.oeffne(.neueFirma)
                    } label: {
                        PlusEingang(wort: "Firma hinzufügen", farbe: Farbe.text.ui)
                            .padding(.horizontal, Abstand.innenRand)
                            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier(Bedienkennung.firmaHinzufuegen)
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.vertical, Abstand.s8)
            }
            .scrollEdgeEffectStyle(.soft, for: .vertical)
        }
    }

    /// Eine Firma: Tipp auf den Namen wechselt die Firma (Haken bei der aktiven), Tipp auf „›“ öffnet ihre Firmen-Seite.
    /// Die Firmen-Seite zeigt die Team-Antwort der aktiven Firma, darum wählt „›“ die Firma dabei mit.
    private func zeile(_ firma: FirmaAnsicht, unter: String?, eingerueckt: Bool) -> some View {
        FirmenZeile(
            firma: firma,
            unter: unter,
            eingerueckt: eingerueckt,
            aktiv: firma.kennung == zustand.firma?.kennung
        ) {
            zustand.firmaKennung = firma.kennung
            zustand.blatt = nil
        } oeffne: {
            zustand.firmaKennung = firma.kennung
            zustand.blatt = nil
            zustand.oeffne(.firmenSeite)
        }
    }

    /// Die Holdings (je mit ihren Töchtern), in der Reihenfolge der Firmen-Datei.
    private var holdings: [FirmenGruppe] { zustand.firmen.gruppen.filter(\.istHolding) }

    /// Die Firmen ohne Holding.
    private var einzeln: [FirmaAnsicht] { zustand.firmen.gruppen.filter { !$0.istHolding }.flatMap(\.firmen) }

    /// Unter „Alle Firmen“: „Heute da 3 von 9 · 4 Firmen“; grauer Platzhalter, solange eine Antwort fehlt.
    private var alleUnter: Wert {
        switch TeamRechnung.alle(firmen: zustand.firmen.firmen, teams: alleAntworten) {
        case .laedt: return .unbekannt
        case .summe(let summe): return .text("Heute da \(summe.text) · \(summe.firmenText)")
        }
    }

    /// „1 Firma“, „3 Firmen“: die Zahl der Töchter unter der Holding.
    static func anzahl(_ zahl: Int) -> String {
        zahl == 1 ? "1 Firma" : "\(zahl) Firmen"
    }
}

/// „Alle Firmen“ ganz oben im Firmen-Blatt, abgesetzt von den Firmen (Auftrag D3S Punkt 4): eine farbige Box im Grün des
/// Teams (`farbFlaeche`, Schrift weiß), links ein eigenes Symbol auf Glas, daneben „Alle Firmen“ und die Summe
/// („Heute da 3 von 9 · 4 Firmen“), rechts „›“. Ein Tipp öffnet die Ansicht „Alle Firmen“.
struct FirmenAlleBox: View {
    let unter: Wert
    let aktion: @MainActor () -> Void

    private var verlauf: HauptboxVerlauf { .team }

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Image(systemName: "square.stack.3d.up.fill")
                    .schrift(.kopf)
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .background(verlauf.glas, in: RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text("Alle Firmen")
                        .schrift(.kopf)
                        .lineLimit(1)
                    switch unter.zustand {
                    case .wert:
                        Text(unter.text ?? "")
                            .schrift(.klein)
                            .lineLimit(1)
                    case .unbekannt:
                        Platzhalter(groesse: Mass.platzhalterText, farbe: verlauf.schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
                    case .leer:
                        EmptyView()
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .accessibilityHidden(true)
            }
            .padding(Abstand.innenRand)
            .frame(maxWidth: .infinity, alignment: .leading)
            .farbFlaeche(verlauf, ecke: Ecke.karte)
            .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Alle Firmen")
        .accessibilityValue(unter.gezeigt ?? "")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(Bedienkennung.firmenAlle)
    }
}

/// Überschrift eines Abschnitts im Firmen-Blatt („Holding“, „Firmen“): klein und grau, bündig mit dem Inhalt der Boxen.
struct FirmenAbschnitt: View {
    let titel: String

    var body: some View {
        Text(titel)
            .schrift(.klein)
            .foregroundStyle(Farbe.nebentext.wert)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Abstand.innenRand)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Eine Box im Firmen-Blatt: Kachel-Weiß, runde Ecken, keine Trennstriche innen.
struct FirmenBox<Inhalt: View>: View {
    @ViewBuilder let inhalt: Inhalt

    var body: some View {
        VStack(spacing: 0) {
            inhalt
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// Eine Firma im Firmen-Blatt: Logo, Name (lang: gekürzt), bei der Holding darunter die Zahl ihrer Firmen, ein Haken bei der
/// aktiven; rechts „›“ für die Firmen-Seite. Eine Tochter steht eingerückt hinter einer feinen senkrechten Linie.
struct FirmenZeile: View {
    let firma: FirmaAnsicht
    let unter: String?
    let eingerueckt: Bool
    let aktiv: Bool
    let waehle: @MainActor () -> Void
    let oeffne: @MainActor () -> Void

    var body: some View {
        HStack(spacing: 0) {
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
            .accessibilityIdentifier(Bedienkennung.firmenName)
            Button {
                oeffne()
            } label: {
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, -Abstand.s12)
            .accessibilityLabel("Firmen-Seite \(firma.name)")
            .accessibilityIdentifier(Bedienkennung.firmenPfeil)
        }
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
