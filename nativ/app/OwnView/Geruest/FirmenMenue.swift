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
/// mittlerer Höhe; nach oben ziehen macht es groß, nach unten wischen schließt es (Griff oben). Seit D3U: ganz oben ein eigener
/// runder Knopf „Alle Firmen“ (gehört nicht zur Liste), darunter **eine** Box mit allen Firmen von oben nach unten, ohne
/// Abschnitte „Holding“/„Firmen“; Töchter stehen nur eingerückt unter ihrer Holding. „+ Firma hinzufügen“ zuletzt.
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

    /// Eine aufgeräumte Liste ohne Trennstriche (D3S Punkt 4, D3U): oben der Knopf „Alle Firmen“, darunter eine Box mit allen
    /// Firmen (Töchter eingerückt), ganz unten „+ Firma hinzufügen“. Team erreicht man über die
    /// Team-Kachel auf Start und über die Firmen-Seite, darum steht hier kein Bereich „Aktive Firma“ mehr.
    private var liste: some View {
        VStack(spacing: 0) {
            BlattKopf(titel: "Firmen")
            ScrollView {
                VStack(spacing: Abstand.zwischenBoxen) {
                    FirmenAlleKnopf(unter: alleUnter) {
                        teamZustand.alleOffen = true
                    }
                    if !reihe.isEmpty {
                        FirmenBox {
                            ForEach(reihe) { eintrag in
                                zeile(eintrag.firma, unter: eintrag.unter, eingerueckt: eintrag.eingerueckt)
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

    /// Alle Firmen in einer Box von oben nach unten (Auftrag D3U): jede Holding, direkt darunter ihre Töchter eingerückt,
    /// danach die Firmen ohne Holding. Unter der Holding steht die Zahl ihrer Firmen.
    private var reihe: [FirmenEintrag] {
        zustand.firmen.gruppen.flatMap { gruppe in
            gruppe.firmen.enumerated().map { index, firma -> FirmenEintrag in
                let holding = gruppe.istHolding && index == 0
                return FirmenEintrag(
                    firma: firma,
                    unter: holding ? FirmenBlatt.anzahl(gruppe.firmen.count - 1) : nil,
                    eingerueckt: gruppe.istHolding && index > 0
                )
            }
        }
    }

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

/// Eine Zeile der Firmen-Box: die Firma, bei einer Holding die Zahl ihrer Firmen, bei einer Tochter eingerückt.
struct FirmenEintrag: Identifiable {
    let firma: FirmaAnsicht
    let unter: String?
    let eingerueckt: Bool

    var id: String { firma.id }
}

/// „Alle Firmen“ ganz oben im Firmen-Blatt (Auftrag D3U): ein eigener runder Knopf (Kapsel, Höhe wie der Hauptknopf) im Grün
/// des Teams (`farbFlaeche`, Schrift weiß), mit eigenem Symbol und dem Wort. Er ist keine Zeile der Liste und hat kein „›“.
/// Die Summe („Heute da 3 von 9 · 4 Firmen“) liest VoiceOver als Wert; sichtbar steht sie in der Ansicht „Alle Firmen“.
struct FirmenAlleKnopf: View {
    let unter: Wert
    let aktion: @MainActor () -> Void

    private var verlauf: HauptboxVerlauf { .team }

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s8) {
                Image(systemName: "square.stack.3d.up.fill")
                    .schrift(.kopf)
                    .accessibilityHidden(true)
                Text("Alle Firmen")
                    .schrift(.kopf)
                    .lineLimit(1)
            }
            .padding(.horizontal, Abstand.innenRand)
            .frame(maxWidth: .infinity, minHeight: Mass.knopf)
            .farbFlaeche(verlauf, ecke: Mass.knopf / 2)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Alle Firmen")
        .accessibilityValue(unter.gezeigt ?? "")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(Bedienkennung.firmenAlle)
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
/// aktiven; rechts „›“ für die Firmen-Seite. Eine Tochter ist nur eingerückt (Auftrag D3U: kein Strich, keine eigene Gruppe),
/// ihr Logo steht unter dem Namen der Holding.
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
                .padding(.leading, eingerueckt ? Mass.logoMenue + Abstand.s12 : 0)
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
