import SwiftUI

/// Blatt „Konto“ (VORGABE §9, Nachtrag N1B): wer angemeldet ist, darunter „Verlauf“ und „Firmen-Seite“. Beide schließen das
/// Blatt und kommen als Seite von rechts.
struct KontoBlatt: View {
    let zustand: AppZustand

    private var nutzer: NutzerAnsicht { zustand.firmen.nutzer }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s24) {
            BlattKopf(titel: "Konto")
            HStack(spacing: Abstand.s12) {
                KontoKreis(kuerzel: nutzer.kuerzel)
                Text(nutzer.name)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
            }
            .padding(.horizontal, Abstand.seitenRand)
            if zustand.start.beitrag.zustand == .wert {
                BeitragZeile(beitrag: zustand.start.beitrag)
                    .padding(.horizontal, Abstand.seitenRand)
            }
            VStack(spacing: Abstand.s8) {
                KontoEintrag(titel: "Verlauf", symbol: "clock.arrow.circlepath") {
                    geheZu(.verlauf)
                }
                KontoEintrag(titel: "Firmen-Seite", symbol: "building.2") {
                    geheZu(.firmenSeite)
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.kontoBlatt)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// Schließt das Blatt und öffnet die Seite von rechts im aktiven Tab.
    private func geheZu(_ seite: Unterseite) {
        zustand.blatt = nil
        zustand.oeffne(seite)
    }
}

/// „Mein Beitrag“ im Konto-Blatt (DESIGN_START_V2 Punkt 5: der Beitrag steht nicht auf Start, sondern hier und auf
/// der Team-Seite). Weiße Zeile, Wert in Textfarbe.
private struct BeitragZeile: View {
    let beitrag: Wert

    var body: some View {
        HStack(spacing: Abstand.s12) {
            SymbolFeld(symbol: "chart.pie", bereich: .violett)
            Text("Mein Beitrag")
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: Abstand.s8)
            Text(beitrag.gezeigt ?? "")
                .schrift(.kopf)
                .foregroundStyle(Farbe.text.wert)
        }
        .padding(.horizontal, Abstand.s16)
        .frame(maxWidth: .infinity, minHeight: Mass.zeile)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(Bedienkennung.kontoBeitrag)
    }
}

/// Eine Zeile im Konto-Blatt: ein echter Knopf (Glas) mit Symbol, Wort und Pfeil.
private struct KontoEintrag: View {
    let titel: String
    let symbol: String
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Image(systemName: symbol)
                    .accessibilityHidden(true)
                Text(titel)
                    .schrift(.text)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Farbe.text.wert)
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.roundedRectangle(radius: Ecke.feld))
    }
}

/// Blatt „Neu“ (VORGABE §9): eine Box je Bereich in dessen Farbe: groß „Zeit“ mit Knopf „Start“,
/// darunter „Termin“, „Ziel“, „Buchung“. In N1 tun die Boxen noch nichts.
struct NeuBlatt: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Neu")
            ScrollView {
                VStack(spacing: Abstand.zwischenKacheln) {
                    NeuBox(titel: "Zeit", bereich: .blau, gross: true)
                    NeuBox(titel: "Termin", bereich: .blau, gross: false)
                    NeuBox(titel: "Ziel", bereich: .violett, gross: false)
                    NeuBox(titel: "Buchung", bereich: .gold, gross: false)
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.bottom, Abstand.s24)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.neuBlatt)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}

/// Eine Box im Blatt „Neu“ (Version 2): weiß wie jede Kachel, die Farbe des Bereichs im Symbol-Feld „+“, Titel in
/// Textfarbe; die große Box „Zeit“ hat den Knopf „Start“.
private struct NeuBox: View {
    let titel: String
    let bereich: BereichFarbe
    let gross: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s12) {
            HStack(spacing: Abstand.s8) {
                SymbolFeld(symbol: "plus", bereich: bereich)
                Text(titel)
                    .schrift(gross ? .blattTitel : .kopf)
                    .foregroundStyle(Farbe.text.wert)
            }
            if gross {
                Spacer(minLength: 0)
                KapselKnopf(wort: "Start", grund: bereich.knopf, hoehe: Mass.knopf) {}
            }
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, minHeight: gross ? Mass.kachelHoch / 2 : Mass.zeile + Abstand.s8, alignment: .topLeading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Neu: \(titel)")
    }
}

/// Tiefere Seite (von rechts), in N1 leer mit Titel.
struct LeereSeite: View {
    let titel: String

    var body: some View {
        ScrollView {
            Color.clear
                .frame(height: Abstand.s8)
        }
        .background(Farbe.hintergrund.wert)
        .navigationTitle(titel)
        .navigationBarTitleDisplayMode(.large)
    }
}
