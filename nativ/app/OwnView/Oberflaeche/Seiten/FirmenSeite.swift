import SwiftUI

/// Die Seite einer Firma (Auftrag N11): kommt aus dem Firmen-Blatt („›“) von rechts herein. Oben Logo und Name, darunter die
/// Logo-Farbe und meine Rolle in der Firma, das Team als Bild (D3R Punkt 7), die Mitglieder (ein Tipp öffnet die Seite der Person) und bei einer Holding ihre
/// Töchter (ein Tipp wählt die Firma). Allein in der Firma: ein klarer nächster Schritt „+ Person“.
struct FirmenSeite: View {
    let zustand: AppZustand
    @Environment(\.teamZustand) private var aussen
    @State private var eigener = TeamZustand()

    private var teamZustand: TeamZustand { aussen ?? eigener }

    private var offen: Binding<String?> {
        Binding(get: { teamZustand.person }, set: { teamZustand.person = $0 })
    }

    private var alle: [FirmaAnsicht] { zustand.firmen.firmen }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                if let firma = zustand.firma {
                    let toechter = TeamRechnung.toechter(von: firma, in: alle)
                    FirmenKopfKarte(
                        firma: firma,
                        team: zustand.team,
                        holding: TeamRechnung.holding(von: firma, in: alle),
                        untertitel: toechter.isEmpty ? nil : "Holding · \(FirmenBlatt.anzahl(toechter.count))"
                    )
                    if zustand.team != .laedt, !zustand.team.personen.isEmpty {
                        TeamGrafik(personen: TeamRechnung.mitglieder(zustand.team)) {
                            zustand.oeffne(.team)
                        }
                    }
                    FirmenMitgliederKarte(team: zustand.team) { kennung in
                        teamZustand.person = kennung
                    }
                    if !toechter.isEmpty {
                        FirmenToechterKarte(toechter: toechter) { tochter in
                            zustand.firmaKennung = tochter.kennung
                        }
                    }
                    ZusatzBoxen(bereich: .smaragd, boxen: TeamZusatz.boxen, amEnde: true)
                        .padding(.top, Abstand.zwischenKacheln - Abstand.zwischenBereichen)
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationDestination(item: offen) { kennung in
            PersonSeite(zustand: zustand, kennung: kennung)
        }
        .navigationTitle(Unterseite.firmenSeite.titel)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(Bedienkennung.seiteFirma)
    }
}

/// Logo groß, Name, Logo-Farbe, meine Rolle, bei einer Tochter die Holding.
private struct FirmenKopfKarte: View {
    let firma: FirmaAnsicht
    let team: TeamAnsicht
    let holding: FirmaAnsicht?
    /// „Holding · 3 Firmen“ bei einer Holding, sonst nichts.
    let untertitel: String?

    private let logoKante: CGFloat = 56

    private var farbe: UIColor {
        FirmenFarbe.ton(hex: firma.farbe).map(rgb) ?? BereichFarbe.grau.flaeche
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Abstand.s16) {
                FirmenLogo(firma: firma, kante: logoKante)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(firma.name)
                        .schrift(.blattTitel)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(2)
                    if let untertitel {
                        Text(untertitel)
                            .schrift(.neben)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Abstand.innenRand)
            .padding(.vertical, Abstand.s12)
            TeamTrenner()
            zeile(name: "Logo-Farbe") {
                HStack(spacing: Abstand.s8) {
                    Circle()
                        .fill(farbe.farbe)
                        .frame(width: Mass.logoMenue, height: Mass.logoMenue)
                        .overlay(Circle().strokeBorder(Farbe.trennlinie.wert, lineWidth: Mass.haarlinie))
                        .accessibilityHidden(true)
                    Text(firma.farbe.uppercased())
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                }
            }
            TeamTrenner()
            zeile(name: "Deine Rolle") {
                if team == .laedt {
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                } else if let rolle = TeamRechnung.meineRolle(team) {
                    Text(rolle)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(2)
                } else {
                    Text("Nur lesen")
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                }
            }
            if let holding {
                TeamTrenner()
                zeile(name: "Gehört zu") {
                    Text(holding.name)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                }
            }
        }
        .padding(.vertical, Abstand.s8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private func zeile<Rechts: View>(name: String, @ViewBuilder rechts: () -> Rechts) -> some View {
        HStack(spacing: Abstand.s12) {
            Text(name)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: Abstand.s8)
            rechts()
        }
        .padding(.horizontal, Abstand.innenRand)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// Die Mitglieder der Firma, „Ich“ zuerst. Allein: der nächste Schritt „+ Person“.
private struct FirmenMitgliederKarte: View {
    let team: TeamAnsicht
    let waehle: @MainActor (String) -> Void

    private var allein: Bool {
        team != .laedt && team.personen.filter { !$0.ich }.isEmpty
    }

    var body: some View {
        TeamListenKarte(titel: "Mitglieder", bereich: .smaragd, symbol: "person.2") {
            if team == .laedt {
                HStack(spacing: Abstand.s12) {
                    Circle()
                        .fill(BereichFarbe.grau.zart.farbe)
                        .frame(width: Mass.personKreis, height: Mass.personKreis)
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, Abstand.innenRand)
                .frame(minHeight: Mass.zeile)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Lädt")
            } else {
                ForEach(Array(TeamRechnung.mitglieder(team).enumerated()), id: \.element.id) { nummer, person in
                    if nummer > 0 {
                        TeamTrenner()
                    }
                    TeamPersonZeile(person: person) {
                        waehle(person.kennung)
                    }
                }
                if allein {
                    TeamTrenner()
                    VStack(alignment: .leading, spacing: Abstand.s4) {
                        PlusEingang(wort: "Person", farbe: Farbe.text.ui)
                        Text("Du bist hier allein. Lade die erste Person ein.")
                            .schrift(.klein)
                            .foregroundStyle(Farbe.nebentext.wert)
                    }
                    .padding(.horizontal, Abstand.innenRand)
                    .padding(.vertical, Abstand.s8)
                    .frame(minHeight: Mass.zeile, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(Bedienkennung.firmenPersonNeu)
                }
            }
        }
    }
}

/// Die Töchter einer Holding: Logo und Name, ein Tipp wählt die Firma.
private struct FirmenToechterKarte: View {
    let toechter: [FirmaAnsicht]
    let waehle: @MainActor (FirmaAnsicht) -> Void

    var body: some View {
        TeamListenKarte(titel: "Firmen der Holding", bereich: .blau, symbol: "building.2") {
            ForEach(Array(toechter.enumerated()), id: \.element.id) { nummer, tochter in
                if nummer > 0 {
                    TeamTrenner()
                }
                Button {
                    waehle(tochter)
                } label: {
                    HStack(spacing: Abstand.s12) {
                        FirmenLogo(firma: tochter, kante: Mass.logoMenue)
                        Text(tochter.name)
                            .schrift(.text)
                            .foregroundStyle(Farbe.text.wert)
                            .lineLimit(1)
                        Spacer(minLength: Abstand.s8)
                        Image(systemName: "chevron.right")
                            .schrift(.kleinFett)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tochter.name)
                .accessibilityAddTraits(.isButton)
            }
        }
    }
}
