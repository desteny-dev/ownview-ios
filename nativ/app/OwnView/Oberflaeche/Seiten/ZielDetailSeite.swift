import SwiftUI

/// Die Seite eines Ziels (Auftrag N9): kommt per Tipp auf eine Ziel-Karte von rechts herein, mit Apples Navigation (Zurück-Pfeil
/// und großer Titel). Oben die Hauptbox mit Titel, Stand und Ring, darunter die Karten „Schritte“, „Einzelheiten“ (Frist, Stand)
/// und „Personen“. Gezeigt wird, was die Antwort der Seite Ziele über dieses Ziel sagt; fehlt es dort (anderer Filter, andere
/// Firma), steht ein ruhiger Hinweis statt einer Null.
struct ZielDetailSeite: View {
    let zustand: AppZustand
    let kennung: String

    private var karte: ZielKarte? {
        ZieleRechnung.ziel(kennung, in: zustand.ziele)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                if let karte {
                    hauptbox(karte)
                    schritteKarte(karte)
                    einzelheiten(karte)
                    personen(karte)
                } else {
                    fehlt
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationTitle(karte?.titel ?? "Ziel")
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(Bedienkennung.seiteZiel)
    }

    // MARK: Hauptbox

    private func hauptbox(_ karte: ZielKarte) -> some View {
        let prozent = ZieleRechnung.prozentErledigt([karte])
        let erledigt = prozent.map { Wert(zustand: .wert, wert: Double($0), text: "\($0) %") } ?? .leer
        let offen = ZieleRechnung.offeneSchritte([karte])
        return Hauptbox(verlauf: .ziele, titel: "Ziel") {
            HStack(alignment: .center, spacing: Abstand.s12) {
                VStack(alignment: .leading, spacing: Abstand.s4) {
                    HauptboxZahl(wert: erledigt, verlauf: .ziele, plusWort: "Ziel")
                    HauptboxText(wert: karte.stand.istLeer ? .unbekannt : karte.stand, schrift: .klein, farbe: HauptboxVerlauf.ziele.nebenschrift)
                }
                Spacer(minLength: 0)
                Ring(
                    wert: erledigt,
                    farbe: HauptboxVerlauf.ziele.schrift,
                    zahlFarbe: HauptboxVerlauf.ziele.schrift,
                    groesse: Mass.ringKlein,
                    strich: Mass.ringKleinStrich,
                    zeigeZahl: false,
                    spurDeckung: Deckung.ringSpurAufFarbe
                )
            }
            FeldZeile {
                Feld(beschriftung: "Offene Schritte", wert: Wert(zustand: .wert, wert: Double(offen), text: "\(offen)"), plusWort: "Ziel")
            } rechts: {
                if let frist = karte.frist ?? karte.fristZu {
                    Feld(beschriftung: "Frist", wert: .text(frist.datum), plusWort: "Ziel")
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    // MARK: Karten

    /// Die Schritte; Unterziele stehen als Überschrift mit ihrem Stand, ihre Schritte darunter.
    private func schritteKarte(_ karte: ZielKarte) -> some View {
        KalenderKarte(titel: "Schritte") {
            VStack(spacing: 0) {
                let zeilen = Self.zeilen(karte)
                ForEach(Array(zeilen.enumerated()), id: \.element.id) { nummer, zeile in
                    if nummer > 0 {
                        KalenderTrenner()
                    }
                    switch zeile {
                    case .gruppe(_, let titel, let stand):
                        HStack(spacing: Abstand.s8) {
                            Text(titel)
                                .schrift(.neben)
                                .foregroundStyle(Farbe.nebentext.wert)
                            if let stand {
                                ZeitChip(text: stand, bereich: .violett)
                            }
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, minHeight: Mass.tippMin, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                    case .schritt(let schritt):
                        ZielSchrittZeile(schritt: schritt)
                    }
                }
            }
            .padding(.horizontal, Abstand.innenRand)
        }
    }

    private func einzelheiten(_ karte: ZielKarte) -> some View {
        KalenderKarte(titel: "Einzelheiten") {
            VStack(spacing: 0) {
                if let frist = karte.frist ?? karte.fristZu {
                    ZielZeile(name: "Frist", wert: "\(frist.datum) · \(frist.noch)")
                    KalenderTrenner()
                }
                if let stand = karte.stand.gezeigt {
                    ZielZeile(name: "Stand", wert: stand)
                    KalenderTrenner()
                }
                ZielZeile(name: "Erledigt", wert: erledigtText(karte))
            }
            .padding(.horizontal, Abstand.innenRand)
        }
    }

    /// „1 von 4 Schritten“ aus den Schritten der Karte.
    private func erledigtText(_ karte: ZielKarte) -> String {
        let alle = ZieleRechnung.schritte(karte)
        let fertig = alle.filter { $0.zustand == .erledigt }.count
        return "\(fertig) von \(alle.count) Schritten"
    }

    /// Die Antwort nennt keine Personen je Ziel, nur `meins`: Ist das Ziel meins, steht die angemeldete Person da,
    /// sonst ein ruhiger Satz (kein erfundener Name).
    private func personen(_ karte: ZielKarte) -> some View {
        KalenderKarte(titel: "Personen") {
            if karte.meins == true, !zustand.firmen.nutzer.name.isEmpty {
                let nutzer = zustand.firmen.nutzer
                let person = PersonAnsicht(kennung: "ich", name: nutzer.name, vorname: nutzer.name, kuerzel: nutzer.kuerzel, da: false)
                HStack(spacing: Abstand.s12) {
                    PersonenKreis(person: person)
                    Text(nutzer.name)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                .padding(.horizontal, Abstand.innenRand)
                .accessibilityElement(children: .combine)
            } else {
                Text("Noch niemand eingetragen.")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                    .padding(.horizontal, Abstand.innenRand)
            }
        }
    }

    private var fehlt: some View {
        KalenderKarte {
            Text("Dieses Ziel ist mit dem gewählten Filter nicht mehr zu sehen.")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.vertical, Abstand.s8)
        }
    }

    // MARK: Zeilen

    /// Eine Zeile der Karte „Schritte“: Überschrift eines Unterziels oder ein Schritt.
    enum Zeile: Identifiable {
        case gruppe(kennung: String, titel: String, stand: String?)
        case schritt(ZielSchritt)

        var id: String {
            switch self {
            case .gruppe(let kennung, _, _): return "gruppe-" + kennung
            case .schritt(let schritt): return "schritt-" + schritt.kennung
            }
        }
    }

    /// Die Zeilen in der Reihenfolge der Antwort: Schritte direkt unter dem Ziel, Unterziele mit Überschrift und ihren Schritten.
    static func zeilen(_ karte: ZielKarte) -> [Zeile] {
        var zeilen: [Zeile] = []
        for kind in karte.kinder {
            if kind.kinder.isEmpty {
                zeilen.append(contentsOf: ZieleRechnung.schritte(kind).map { Zeile.schritt($0) })
            } else {
                zeilen.append(.gruppe(kennung: kind.kennung, titel: kind.titel, stand: kind.stand.gezeigt))
                zeilen.append(contentsOf: ZieleRechnung.schritte(kind).map { Zeile.schritt($0) })
            }
        }
        if karte.kinder.isEmpty {
            zeilen.append(contentsOf: ZieleRechnung.schritte(karte).map { Zeile.schritt($0) })
        }
        return zeilen
    }
}

/// Eine Zeile der Karte „Einzelheiten“: links der Name, rechts der Wert.
private struct ZielZeile: View {
    let name: String
    let wert: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s12) {
            Text(name)
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
            Spacer(minLength: Abstand.s8)
            Text(wert)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
