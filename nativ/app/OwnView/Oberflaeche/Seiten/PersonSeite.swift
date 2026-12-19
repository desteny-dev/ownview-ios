import SwiftUI

/// Die Seite einer Person (Auftrag N11): kommt per Tipp auf eine Person in der Team-Seite von rechts herein. Oben die Hauptbox in
/// Smaragd mit „heute da“ oder „nicht da“ und seit wann, darunter Rolle, der Beitrag (nur auf der eigenen Seite und nur, wenn die
/// Antwort von Start ihn schickt, also für Partner und Inhaber) und die Ziele der Person. Fehlt das Recht, die Zeit der Person zu
/// sehen, steht dort ein ruhiger Satz statt einer Zahl; ein Beitrag wird dann gar nicht gezeigt.
struct PersonSeite: View {
    let zustand: AppZustand
    let kennung: String
    @Environment(\.teamZustand) private var aussen
    @State private var eigener = TeamZustand()

    private var teamZustand: TeamZustand { aussen ?? eigener }

    private var person: TeamPerson? {
        TeamRechnung.person(kennung, in: zustand.team)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenKacheln) {
                if let person {
                    PersonHauptbox(person: person)
                        .padding(.bottom, Abstand.zwischenBereichen - Abstand.zwischenKacheln)
                    PersonRolleKarte(person: person, firma: zustand.firma?.name)
                    if let beitrag = TeamRechnung.beitrag(person, meiner: zustand.start.beitrag) {
                        PersonBeitragKarte(beitrag: beitrag)
                    }
                    PersonZieleKarte(zustand: zustand, person: person, teamZustand: teamZustand)
                } else {
                    TeamListenKarte(titel: "Person", bereich: .smaragd, symbol: "person") {
                        Text("Diese Person gibt es in dieser Firma nicht.")
                            .schrift(.text)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .padding(.horizontal, Abstand.innenRand)
                            .padding(.vertical, Abstand.s8)
                    }
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .task(id: kennung) {
            if let person {
                await teamZustand.ladeZiele(person: person, zustand: zustand)
            }
        }
        .navigationTitle(person?.name ?? "Person")
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(Bedienkennung.seitePerson)
    }
}

/// Hauptbox: „Da“ oder „Nicht da“ groß, darunter „seit 9:14 da“. Ohne Recht auf die Zeit der Person: „Nicht sichtbar“.
private struct PersonHauptbox: View {
    let person: TeamPerson

    private var gross: Wert {
        switch TeamRechnung.anwesenheit(person) {
        case .da: return .text("Da")
        case .nichtDa: return .text("Nicht da")
        case .abwesend: return .text("Abwesend")
        case .unbekannt: return .text("Nicht sichtbar")
        }
    }

    private var klein: Wert {
        if !TeamRechnung.zeitSichtbar(person) {
            return .text("Für diese Person darfst du die Zeit nicht sehen.")
        }
        if let seit = TeamRechnung.seit(person) {
            return .text(seit)
        }
        return .text("Heute noch nicht gestartet")
    }

    var body: some View {
        Hauptbox(verlauf: .team, titel: "Heute") {
            HauptboxZahl(wert: gross, verlauf: .team, plusWort: "Person")
            HauptboxText(wert: klein, schrift: .neben, farbe: HauptboxVerlauf.team.nebenschrift)
        }
    }
}

/// Rolle (und Abteilung) der Person in dieser Firma.
private struct PersonRolleKarte: View {
    let person: TeamPerson
    let firma: String?

    var body: some View {
        TeamListenKarte(titel: "In der Firma", bereich: .smaragd, symbol: "person.text.rectangle") {
            PersonDatenZeile(name: "Rolle", wert: TeamRechnung.rolle(person))
            if let firma, !firma.isEmpty {
                TeamTrenner()
                PersonDatenZeile(name: "Firma", wert: firma)
            }
        }
    }
}

private struct PersonDatenZeile: View {
    let name: String
    let wert: String

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Text(name)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: Abstand.s8)
            Text(wert)
                .schrift(.neben)
                .foregroundStyle(Farbe.nebentext.wert)
                .lineLimit(2)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, Abstand.innenRand)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// „Beitrag“: nur auf meiner eigenen Seite und nur, wenn der Vertrag ihn schickt (Partner und Inhaber).
private struct PersonBeitragKarte: View {
    let beitrag: String

    var body: some View {
        TeamListenKarte(titel: "Beitrag", bereich: .violett, symbol: "chart.pie") {
            Text(beitrag)
                .schrift(.zahl)
                .foregroundStyle(Farbe.text.wert)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.vertical, Abstand.s8)
        }
    }
}

/// Die Ziele der Person. Für mich: die Ziele mit `meins` aus der Antwort von Ziele. Für andere: was der Server auf
/// `?person=` geschickt hat; bis dahin ein ruhiger Satz (die Antwort von Ziele kennt nur „meins“).
private struct PersonZieleKarte: View {
    let zustand: AppZustand
    let person: TeamPerson
    let teamZustand: TeamZustand

    private var vorname: String {
        person.name.split(separator: " ").first.map(String.init) ?? person.name
    }

    var body: some View {
        TeamListenKarte(titel: "Ziele", bereich: .violett, symbol: "flag") {
            if person.ich {
                liste(TeamRechnung.ziele(person, karten: zustand.ziele.ziele), leer: "Du hast noch kein Ziel übernommen.")
            } else if let karten = teamZustand.zieleAndere[person.kennung] {
                liste(karten, leer: "\(vorname) hat noch kein Ziel.")
            } else {
                Text("Die Ziele von \(vorname) erscheinen hier, sobald sie geladen sind.")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.innenRand)
                    .padding(.vertical, Abstand.s8)
                    .accessibilityIdentifier(Bedienkennung.personZiele)
            }
        }
    }

    @ViewBuilder
    private func liste(_ karten: [ZielKarte], leer: String) -> some View {
        if karten.isEmpty {
            Text(leer)
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.vertical, Abstand.s8)
                .accessibilityIdentifier(Bedienkennung.personZiele)
        } else {
            ForEach(Array(karten.enumerated()), id: \.element.id) { nummer, karte in
                if nummer > 0 {
                    TeamTrenner()
                }
                HStack(spacing: Abstand.s12) {
                    ZielKreis(zustand: ZieleRechnung.art(karte))
                    Text(karte.titel)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(2)
                    Spacer(minLength: Abstand.s8)
                    if let stand = karte.stand.gezeigt {
                        ZeitChip(text: stand, bereich: .violett)
                    }
                }
                .padding(.horizontal, Abstand.innenRand)
                .frame(minHeight: Mass.zeile)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier(Bedienkennung.personZiele)
            }
        }
    }
}
