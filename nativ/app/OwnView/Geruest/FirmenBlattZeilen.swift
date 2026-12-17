import SwiftUI

// Auftrag N11: die neuen Teile des Firmen-Blatts. „Alle Firmen“ (die Summe über alle eigenen Firmen, soweit der Vertrag sie hergibt;
// es gibt keine Antwort „Alle Firmen“, darum rechnet `TeamRechnung` aus den Team-Antworten der Firmen), und die Zeilen „Team“
// und „Firmen-Seite“ der gewählten Firma.

/// Ein Symbol im Maß des Firmen-Logos (24), damit die Zeilen mit den Firmen fluchten.
struct FirmenSymbol: View {
    let symbol: String
    let bereich: BereichFarbe

    var body: some View {
        Image(systemName: symbol)
            .schrift(.kleinFett)
            .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
            .frame(width: Mass.logoMenue, height: Mass.logoMenue)
            .background(bereich.symbolFeld.farbe, in: RoundedRectangle(cornerRadius: Mass.logoMenue * Ecke.logoAnteil, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Eine Zeile im Firmen-Blatt mit Symbol, Titel, einem Satz darunter (oder nichts) und „›“.
struct FirmenAktionZeile: View {
    let symbol: String
    let bereich: BereichFarbe
    let titel: String
    let unter: Wert?
    let kennung: String
    let waehle: @MainActor () -> Void

    var body: some View {
        Button {
            waehle()
        } label: {
            HStack(spacing: Abstand.s12) {
                FirmenSymbol(symbol: symbol, bereich: bereich)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(titel)
                        .schrift(.text)
                        .foregroundStyle(Farbe.text.wert)
                        .lineLimit(1)
                    if let unter {
                        switch unter.zustand {
                        case .wert:
                            Text(unter.text ?? "")
                                .schrift(.klein)
                                .foregroundStyle(Farbe.nebentext.wert)
                                .lineLimit(1)
                        case .unbekannt:
                            Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                        case .leer:
                            EmptyView()
                        }
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: Mass.zeile)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(titel)
        .accessibilityValue(unter?.gezeigt ?? "")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(kennung)
    }
}

/// „Alle Firmen“ im Blatt: oben die Summe „Heute da 3 von 9“ über die eigenen Firmen, darunter eine Zeile je Firma mit ihrem
/// Stand („2 von 6“, „Nur du“, „kein Zugang“). Ein Tipp auf eine Firma wählt sie und schließt das Blatt. Solange eine Antwort fehlt,
/// steht eine graue Platzhalter-Zeile statt einer halben Summe.
struct FirmenAlleAnsicht: View {
    let zustand: AppZustand
    let teamZustand: TeamZustand
    @Environment(\.dismiss) private var schliessen

    private var antworten: [String: TeamAnsicht] { teamZustand.antworten(zustand: zustand) }

    private var summe: TeamAlle {
        TeamRechnung.alle(firmen: zustand.firmen.firmen, teams: antworten)
    }

    private var zeilen: [TeamAlleZeile] {
        TeamRechnung.zeilen(firmen: zustand.firmen.firmen, teams: antworten)
    }

    var body: some View {
        VStack(spacing: 0) {
            BlattKopf(titel: "Alle Firmen")
            List {
                Section {
                    Button {
                        teamZustand.alleOffen = false
                    } label: {
                        Label("Firmen", systemImage: "chevron.left")
                            .schrift(.text)
                    }
                    .accessibilityIdentifier(Bedienkennung.firmenAlleZurueck)
                }
                Section {
                    kopfZeile
                }
                Section {
                    ForEach(zeilen) { zeile in
                        FirmenAlleZeile(zeile: zeile, aktiv: zeile.firma.kennung == zustand.firma?.kennung) {
                            zustand.firmaKennung = zeile.firma.kennung
                            zustand.blatt = nil
                            schliessen()
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: Abstand.s16, bottom: 0, trailing: Abstand.s16))
                    }
                } header: {
                    Text("Firmen")
                } footer: {
                    if case .summe(let s) = summe, s.ohneZugang > 0 {
                        Text(s.ohneZugang == 1
                             ? "1 Firma ohne Zugang zum Team ist nicht mitgezählt."
                             : "\(s.ohneZugang) Firmen ohne Zugang zum Team sind nicht mitgezählt.")
                            .schrift(.klein)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.firmenAlleAnsicht)
    }

    /// „Heute da 3 von 9“ und „4 Firmen“ (die Zahl der Firmen, die zählen).
    private var kopfZeile: some View {
        HStack(spacing: Abstand.s12) {
            FirmenSymbol(symbol: "person.2", bereich: .smaragd)
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text("Heute da")
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
                switch summe {
                case .laedt:
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                case .summe(let s):
                    Text(s.text)
                        .schrift(.zahl)
                        .foregroundStyle(Farbe.text.wert)
                }
            }
            Spacer(minLength: 0)
            if case .summe(let s) = summe {
                Text(s.firmenText)
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
        }
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// Eine Firma in „Alle Firmen“: Logo, Name, rechts ihr Stand.
struct FirmenAlleZeile: View {
    let zeile: TeamAlleZeile
    let aktiv: Bool
    let waehle: @MainActor () -> Void

    var body: some View {
        Button {
            waehle()
        } label: {
            HStack(spacing: Abstand.s12) {
                FirmenLogo(firma: zeile.firma, kante: Mass.logoMenue)
                Text(zeile.firma.name)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: Abstand.s8)
                if zeile.stand == .laedt {
                    Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                } else {
                    Text(zeile.text)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                }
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
        .accessibilityLabel(zeile.firma.name)
        .accessibilityValue(zeile.text)
        .accessibilityAddTraits(aktiv ? [.isButton, .isSelected] : .isButton)
    }
}
