import SwiftUI

/// Team als Seite von rechts (Auftrag D1 Punkt 4, Daten aus N4 `team.schema.json`), geöffnet über die Kachel Team auf Start
/// oder über die Firmen-Seite. Hauptbox tiefes Grün „Heute da 1 von 3“ mit Balken und dem Glas-Feld „wer fehlt“, darunter
/// das Team als Bild (D3R Punkt 7), dann die Personen (ein Tipp öffnet die Seite der Person, N11), die Abteilungen und „Mein Beitrag“ (nur wenn die Antwort
/// einen Beitrag hat, also für Partner und Inhaber).
struct TeamSeite: View {
    let zustand: AppZustand
    /// Von außen gesetzter Zustand (der Katalog öffnet so eine Person schon); sonst der eigene.
    @Environment(\.teamZustand) private var aussen
    @State private var eigener = TeamZustand()

    private var teamZustand: TeamZustand { aussen ?? eigener }

    private var team: TeamAnsicht { zustand.team }

    /// Die offene Person als Ziel der Navigation (der Stapel des Tabs bleibt unberührt).
    private var offen: Binding<String?> {
        Binding(get: { teamZustand.person }, set: { teamZustand.person = $0 })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                TeamHauptboxAnsicht(box: team.hauptbox)
                    .padding(.bottom, Abstand.zwischenBereichen - Abstand.zwischenKacheln)
                if team.hauptbox.text.zustand != .unbekannt, !team.personen.isEmpty {
                    TeamGrafik(personen: TeamRechnung.mitglieder(team))
                }
                PersonenKarte(personen: team.personen, laedt: team.hauptbox.text.zustand == .unbekannt) { kennung in
                    teamZustand.person = kennung
                }
                if !team.abteilungen.isEmpty {
                    AbteilungenKarte(abteilungen: team.abteilungen)
                }
                if zustand.start.beitrag.zustand == .wert {
                    BeitragKarte(beitrag: zustand.start.beitrag)
                }
                ZusatzBoxen(bereich: .smaragd, boxen: TeamZusatz.boxen, amEnde: true)
                    .padding(.top, Abstand.zwischenKacheln - Abstand.zwischenBereichen)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationDestination(item: offen) { kennung in
            PersonSeite(zustand: zustand, kennung: kennung)
        }
        .navigationTitle(Unterseite.team.titel)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(Bedienkennung.seiteTeam)
    }
}

/// Hauptbox „Heute da“: „1 von 3“ groß, Balken (weiß auf Weiß 25 %), darunter wer fehlt als Glas-Feld.
private struct TeamHauptboxAnsicht: View {
    let box: TeamHauptbox

    private var weiss: UIColor { HauptboxVerlauf.team.schrift }

    /// Anteil der Anwesenden 0 bis 1 für den Balken (die Zahlen selbst kommen fertig als Text).
    private var anteil: CGFloat {
        guard let da = box.da.wert, let von = box.von.wert, von > 0 else {
            return 0
        }
        return CGFloat(min(max(da / von, 0), 1))
    }

    var body: some View {
        Hauptbox(verlauf: .team, titel: box.titel) {
            HauptboxZahl(wert: box.text, verlauf: .team, plusWort: box.eingang ?? "Person")
            if box.text.zustand == .wert {
                Capsule()
                    .fill(weiss.withAlphaComponent(Deckung.ringSpurAufFarbe).farbe)
                    .frame(height: Mass.balken)
                    .overlay(alignment: .leading) {
                        GeometryReader { flaeche in
                            Capsule()
                                .fill(weiss.farbe)
                                .frame(width: flaeche.size.width * anteil)
                        }
                    }
                    .accessibilityHidden(true)
            }
            if let text = box.fehlt.gezeigt {
                GlasFeld {
                    Text(text)
                        .schrift(.neben)
                        .lineLimit(2)
                }
            }
            if box.eingang != nil {
                // Allein in der Firma: der Eingang steht schon in der Hauptbox („+ Person“); darunter der nächste Schritt in einem Satz.
                GlasFeld {
                    Text("Du bist hier allein. Lade die erste Person ein.")
                        .schrift(.neben)
                        .lineLimit(3)
                }
            }
        }
    }
}

/// Weiße Karte mit Kopf (Symbol-Feld in der Farbe des Bereichs) und Zeilen mit Haarlinien dazwischen.
struct TeamListenKarte<Inhalt: View>: View {
    let titel: String
    let bereich: BereichFarbe
    let symbol: String
    let inhalt: Inhalt

    init(titel: String, bereich: BereichFarbe, symbol: String, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.bereich = bereich
        self.symbol = symbol
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            KartenKopf(titel: titel, bereich: bereich, symbol: symbol)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.top, Abstand.innenRand)
                .padding(.bottom, Abstand.s8)
            inhalt
        }
        .padding(.bottom, Abstand.s8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

struct TeamTrenner: View {
    var body: some View {
        Rectangle()
            .fill(Farbe.trennlinie.wert)
            .frame(height: Mass.haarlinie)
            .padding(.leading, Abstand.innenRand)
    }
}

/// Personen: Kreis (mit Live-Punkt, wer da ist), Name, Rolle und Abteilung; rechts „seit 10:08 da“ oder die Anwesenheit.
private struct PersonenKarte: View {
    let personen: [TeamPerson]
    let laedt: Bool
    let waehle: @MainActor (String) -> Void

    var body: some View {
        TeamListenKarte(titel: "Personen", bereich: .smaragd, symbol: "person.2") {
            if laedt {
                ForEach(0..<2, id: \.self) { _ in
                    HStack(spacing: Abstand.s12) {
                        Circle()
                            .fill(BereichFarbe.grau.zart.farbe)
                            .frame(width: Mass.personKreis, height: Mass.personKreis)
                        Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Lädt")
            } else if personen.isEmpty {
                PlusEingang(wort: "Person", farbe: Farbe.text.ui)
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
            } else {
                ForEach(Array(personen.enumerated()), id: \.element.id) { nummer, person in
                    if nummer > 0 {
                        TeamTrenner()
                    }
                    TeamPersonZeile(person: person) {
                        waehle(person.kennung)
                    }
                }
            }
        }
    }
}

struct TeamPersonZeile: View {
    let person: TeamPerson
    let waehle: @MainActor () -> Void

    private var rolle: String { TeamRechnung.rolle(person) }

    var body: some View {
        Button {
            waehle()
        } label: {
            inhalt
        }
        .buttonStyle(.plain)
        .frame(minHeight: Mass.tippMin)
        .accessibilityIdentifier(Bedienkennung.teamPerson)
        .accessibilityAddTraits(.isButton)
    }

    private var inhalt: some View {
        HStack(spacing: Abstand.s12) {
            if person.istDa {
                LiveKreis(person: person.ansicht)
            } else {
                PersonenKreis(person: person.ansicht)
            }
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(person.name)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                Text(rolle)
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
            }
            Spacer(minLength: Abstand.s8)
            if let rechts = person.zeit.gezeigt ?? person.anwesenheit.gezeigt {
                Text(rechts)
                    .schrift(.klein)
                    .foregroundStyle(person.istDa ? BereichFarbe.gruen.schrift.farbe : Farbe.nebentext.wert)
                    .lineLimit(1)
            }
            Image(systemName: "chevron.right")
                .schrift(.kleinFett)
                .foregroundStyle(Farbe.nebentext.wert)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .frame(minHeight: Mass.zeile)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Abteilungen: Name und „0 von 2“ da.
private struct AbteilungenKarte: View {
    let abteilungen: [TeamAbteilung]

    var body: some View {
        TeamListenKarte(titel: "Abteilungen", bereich: .smaragd, symbol: "square.grid.2x2") {
            ForEach(Array(abteilungen.enumerated()), id: \.element.id) { nummer, abteilung in
                if nummer > 0 {
                    TeamTrenner()
                }
                HStack(spacing: Abstand.s12) {
                    Text(abteilung.name)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                    Spacer(minLength: Abstand.s8)
                    TextOderPlatzhalter(wert: abteilung.da, schrift: .neben, farbe: Farbe.nebentext.ui)
                }
                .padding(.horizontal, Abstand.innenRand)
                .frame(minHeight: Mass.zeile)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// „Mein Beitrag“ (DESIGN_START_V2 Punkt 5): auf der Team-Seite statt auf Start. Zahl in Textfarbe.
private struct BeitragKarte: View {
    let beitrag: Wert

    var body: some View {
        TeamListenKarte(titel: "Mein Beitrag", bereich: .violett, symbol: "chart.pie") {
            Text(beitrag.gezeigt ?? "")
                .schrift(.zahl)
                .foregroundStyle(Farbe.text.wert)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.vertical, Abstand.s8)
        }
    }
}
