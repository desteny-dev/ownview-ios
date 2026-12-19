import SwiftUI

/// Die Seite eines Ziels (Auftrag N9, neu in D3R Punkt 3 und 5): kommt per Tipp auf eine Ziel-Karte von rechts herein, mit
/// Apples Navigation (Zurück-Pfeil, Titel klein in der Leiste). Oben die Hauptbox mit Prozent und „x / y“ der direkten
/// Unterziele (wie überall gezählt), links „Als Nächstes“ (das nächste offene Unterziel), rechts „Fällig“ (sein Datum);
/// darunter die Karten „Schritte“, „Einzelheiten“ und „Personen“.
/// Ein Ziel ohne Unterziele: Hauptbox 0 % oder 100 % mit „Wer“ und „Fällig“, darunter der große Knopf „Als erledigt abhaken“
/// (`schritt-abhaken`, N14), die Notiz und „Unterziel hinzufügen“. Fehlt das Ziel in der Antwort (anderer Filter, andere
/// Firma), steht ein ruhiger Hinweis statt einer Null.
struct ZielDetailSeite: View {
    let zustand: AppZustand
    let kennung: String

    @State private var geschafft = 0

    private var karte: ZielKarte? {
        ZieleRechnung.ziel(kennung, in: zustand.ziele)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                if let karte {
                    if Self.ohneUnterziele(karte) {
                        ohneUnterziele(karte)
                    } else {
                        hauptbox(karte)
                        schritteKarte(karte)
                        einzelheiten(karte)
                        personen(karte)
                    }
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
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: geschafft)
        .accessibilityIdentifier(Bedienkennung.seiteZiel)
    }

    /// Kein Unterziel in der Antwort und keines nur als Zahl: das Ziel ist selbst ein Schritt.
    static func ohneUnterziele(_ karte: ZielKarte) -> Bool {
        karte.kinder.isEmpty && (karte.unterziele ?? 0) == 0
    }

    // MARK: Hauptbox

    private func hauptbox(_ karte: ZielKarte) -> some View {
        let teile = ZieleRechnung.teile(karte)
        let naechstes = ZieleRechnung.naechstes(karte)
        return Hauptbox(verlauf: .ziele, titel: "Ziel") {
            prozentZeile(
                prozent: teile?.wert ?? .unbekannt,
                stand: teile?.stand.map { .text("\($0) Unterziele erledigt") } ?? .unbekannt
            )
            FeldZeile {
                Feld(beschriftung: "Als Nächstes", wert: naechstes.map { .text($0.titel) } ?? .text("Alles erledigt"), plusWort: "Ziel")
            } rechts: {
                if let frist = naechstes?.frist {
                    Feld(beschriftung: "Fällig", wert: .text(frist.datum), plusWort: "Ziel")
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// Prozent groß, darunter der Stand („1 / 3 Unterziele erledigt“), rechts der kleine Ring.
    private func prozentZeile(prozent: Wert, stand: Wert) -> some View {
        HStack(alignment: .center, spacing: Abstand.s12) {
            VStack(alignment: .leading, spacing: Abstand.s4) {
                HauptboxZahl(wert: prozent, verlauf: .ziele, plusWort: "Ziel")
                HauptboxText(wert: stand, schrift: .klein, farbe: HauptboxVerlauf.ziele.nebenschrift)
            }
            Spacer(minLength: 0)
            Ring(
                wert: prozent,
                farbe: HauptboxVerlauf.ziele.schrift,
                zahlFarbe: HauptboxVerlauf.ziele.schrift,
                groesse: Mass.ringKlein,
                strich: Mass.ringKleinStrich,
                zeigeZahl: false,
                spurDeckung: Deckung.ringSpurAufFarbe
            )
        }
    }

    // MARK: Ziel ohne Unterziele

    @ViewBuilder
    private func ohneUnterziele(_ karte: ZielKarte) -> some View {
        let erledigt = ZieleRechnung.art(karte) == .erledigt
        let arbeitet = zustand.arbeitet.contains(Vorgang.schritt(karte.kennung))
        Hauptbox(verlauf: .ziele, titel: "Ziel") {
            prozentZeile(prozent: ZieleRechnung.teile(karte)?.wert ?? .unbekannt, stand: .text(erledigt ? "Erledigt" : "Noch offen"))
            FeldZeile {
                Feld(beschriftung: "Wer", wert: wer(karte), plusWort: "Person")
            } rechts: {
                if let frist = karte.frist ?? karte.fristZu {
                    Feld(beschriftung: "Fällig", wert: .text(frist.datum), plusWort: "Ziel")
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
        }
        KapselKnopf(
            wort: erledigt ? "Wieder öffnen" : "Als erledigt abhaken",
            grund: BereichFarbe.violett.knopf,
            hoehe: Mass.knopf,
            arbeitet: arbeitet
        ) {
            Task {
                if await zustand.schrittAbhaken(karte.kennung, erledigt: !erledigt) == nil, !erledigt {
                    geschafft += 1
                }
            }
        }
        .accessibilityIdentifier(Bedienkennung.zielAbhaken)
        // Die Antwort hat noch keine Notiz je Ziel (SERVER_WUNSCH_D3): ruhig leer, nichts erfunden.
        KalenderKarte(titel: "Notiz") {
            Text("Noch keine Notiz.")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
                .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                .padding(.horizontal, Abstand.innenRand)
        }
        // Unterziele anlegen kann die App noch nicht: die Box öffnet die Web-App (dort „Unterziel“ im Ziel).
        ZusatzBoxen(
            bereich: .violett,
            boxen: [ZusatzBox(symbol: "plus", name: "Unterziel hinzufügen", ziel: .web("/"))],
            amEnde: false
        )
        .padding(.top, -Abstand.umFilterZeile)
    }

    /// „Wer“: Die Antwort nennt nur `meins`. Ist das Ziel meins, steht die angemeldete Person da, sonst „Noch niemand“.
    private func wer(_ karte: ZielKarte) -> Wert {
        if karte.meins == true, !zustand.firmen.nutzer.name.isEmpty {
            return .text(zustand.firmen.nutzer.name)
        }
        return .text("Noch niemand")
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
                        ZielSchrittZeile(schritt: schritt, zustand: zustand)
                    }
                }
            }
            .padding(.horizontal, Abstand.innenRand)
        }
    }

    /// Jede Angabe genau einmal (Nachtrag F1, Punkt 2): Stand und Prozent stehen schon in der Hauptbox, „Fällig“ dort ist das
    /// Datum des nächsten Unterziels. Hier steht die Frist des Ziels selbst. Ohne Frist keine Karte.
    @ViewBuilder
    private func einzelheiten(_ karte: ZielKarte) -> some View {
        if let frist = karte.frist ?? karte.fristZu {
            KalenderKarte(titel: "Einzelheiten") {
                ZielZeile(name: "Frist", wert: frist.noch.isEmpty ? frist.datum : "\(frist.datum) · \(frist.noch)")
                    .padding(.horizontal, Abstand.innenRand)
            }
        }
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
                zeilen.append(.gruppe(kennung: kind.kennung, titel: kind.titel, stand: ZieleRechnung.teile(kind)?.stand))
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
