import SwiftUI

/// Blatt „Konto löschen“ (Auftrag N6): dieselben drei Schritte und Wörter wie das Web-Blatt (`app/konto-loeschen.tsx`),
/// dieselbe Route (`KontoLoeschen`). 1 Was geschieht · 2 Sicherung · 3 Bestätigen (Wort „löschen“, dann Code aus der
/// E-Mail oder Apple). Ein Hauptknopf: „Weiter“, zuletzt rot „Konto endgültig löschen“; davor fragt Apples Warnung (VORGABE §9).
/// Die Sicherung lädt man in der Web-App herunter (die App lädt keine Dateien).
struct KontoLoeschenBlatt: View {
    @State private var loeschen: KontoLoeschen
    @State private var fragen = false
    @Environment(\.dismiss) private var schliessen

    init(sitzung: SitzungsZustand) {
        _loeschen = State(initialValue: KontoLoeschen(sitzung: sitzung))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Konto löschen")
            HStack(spacing: Abstand.s8) {
                if loeschen.schritt > 1 {
                    Button {
                        loeschen.zurueck()
                    } label: {
                        Image(systemName: "chevron.left")
                            .schrift(.kopf)
                            .foregroundStyle(Farbe.text.wert)
                            .frame(width: Mass.tippMin, height: Mass.tippMin)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Zurück")
                }
                SchrittPunkte(schritt: loeschen.schritt)
            }
            .padding(.horizontal, Abstand.seitenRand)
            ScrollView {
                VStack(alignment: .leading, spacing: Abstand.s16) {
                    switch loeschen.schritt {
                    case 1: wasGeschieht
                    case 2: sicherung
                    default: bestaetigen
                    }
                    if let fehler = loeschen.fehler {
                        Text(fehler)
                            .schrift(.neben)
                            .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Abstand.seitenRand)
            }
            .scrollBounceBehavior(.basedOnSize)
            KapselKnopf(
                wort: loeschen.schritt == 3 ? "Konto endgültig löschen" : "Weiter",
                grund: loeschen.schritt == 3 ? rgb(FesteFarbe.stopp) : BereichFarbe.blau.knopf,
                hoehe: Mass.knopf
            ) {
                if loeschen.schritt == 3 { fragen = true } else { loeschen.weiter() }
            }
            .disabled(loeschen.hauptGesperrt)
            .opacity(loeschen.hauptGesperrt ? Deckung.gesperrt : 1)
            .accessibilityIdentifier(Bedienkennung.kontoLoeschenHaupt)
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.bottom, Abstand.s8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.kontoLoeschenBlatt)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(loeschen.laeuft)
        .task {
            await loeschen.laden()
        }
        .alert("Konto endgültig löschen?", isPresented: $fragen) {
            Button("Löschen", role: .destructive) {
                Task { await loeschen.mitCode() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Das lässt sich nicht rückgängig machen.")
        }
    }

    // MARK: - 1 Was geschieht

    @ViewBuilder
    private var wasGeschieht: some View {
        if let vorschau = loeschen.vorschau {
            Abschnitt(titel: "Was geschieht", saetze: vorschau.saetze ?? [])
            if let nichtMehr = vorschau.nichtMehr, !nichtMehr.isEmpty {
                Abschnitt(titel: "Das siehst du danach nicht mehr", saetze: nichtMehr)
            }
            ForEach(Array((vorschau.sperren ?? []).enumerated()), id: \.offset) { _, sperre in
                Text(sperre.text)
                    .schrift(.text)
                    .foregroundStyle(BereichFarbe.rot.schrift.farbe)
            }
        } else if loeschen.fehler == nil {
            Text("Einen Moment …")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
        }
    }

    // MARK: - 2 Sicherung

    @ViewBuilder
    private var sicherung: some View {
        let firmen = loeschen.vorschau?.loeschen ?? []
        if firmen.isEmpty {
            Text("Keine Firma wird ganz gelöscht. Deine Einträge bleiben in den Firmen, in denen andere sind.")
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
        } else {
            Text("Diese Firmen werden ganz gelöscht, auch ihre Sicherungen. Lade sie vorher in der Web-App herunter, wenn du sie behalten willst.")
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            Abschnitt(titel: nil, saetze: firmen.map(\.name))
        }
    }

    // MARK: - 3 Bestätigen

    @ViewBuilder
    private var bestaetigen: some View {
        EingabeFeld(name: "Tippe „löschen“") {
            TextField("löschen", text: $loeschen.wort)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .accessibilityLabel("Tippe „löschen“")
                .accessibilityIdentifier(Bedienkennung.kontoLoeschenWort)
        }
        if loeschen.appleMoeglich {
            AppleKnopf(wort: "Mit Apple bestätigen und löschen", gesperrt: loeschen.laeuft || !loeschen.wortStimmt) {
                Task { await loeschen.mitApple() }
            }
        }
        if loeschen.fest {
            EingabeFeld(name: "Zugangscode") {
                TextField("Zugangscode", text: codeBindung)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        } else {
            Text("Der Code geht an \(loeschen.vorschau?.email ?? "deine Adresse").")
                .schrift(.neben)
                .foregroundStyle(Farbe.nebentext.wert)
            if loeschen.codeGeschickt {
                EingabeFeld(name: "Code aus der E-Mail") {
                    TextField("Code aus der E-Mail", text: codeBindung)
                        .textContentType(.oneTimeCode)
                        .keyboardType(.numberPad)
                        .monospacedDigit()
                }
                HStack(spacing: Abstand.s8) {
                    Text("Der Code gilt 5 Minuten.")
                        .schrift(.klein)
                        .foregroundStyle(Farbe.nebentext.wert)
                    Button("Neuen Code schicken") {
                        Task { await loeschen.codeSchicken() }
                    }
                    .schrift(.kleinFett)
                    .foregroundStyle(BereichFarbe.blau.schrift.farbe)
                    .frame(minHeight: Mass.tippMin)
                    .disabled(loeschen.laeuft)
                }
            } else {
                Button {
                    Task { await loeschen.codeSchicken() }
                } label: {
                    Text("Code per E-Mail schicken")
                        .schrift(.kopf)
                        .foregroundStyle(Farbe.text.wert)
                        .frame(maxWidth: .infinity, minHeight: Mass.knopf)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.capsule)
                .disabled(loeschen.laeuft)
            }
        }
    }

    private var codeBindung: Binding<String> {
        Binding {
            loeschen.code
        } set: { neu in
            loeschen.codeGeaendert(neu)
        }
    }
}

/// Drei Punkte: Schritt 1, 2, 3 (die erreichten in Textfarbe).
private struct SchrittPunkte: View {
    let schritt: Int

    var body: some View {
        HStack(spacing: Abstand.s8) {
            ForEach(1...3, id: \.self) { nummer in
                Capsule()
                    .fill(nummer <= schritt ? Farbe.text.wert : Farbe.trennlinie.wert)
                    .frame(width: Abstand.s24, height: Abstand.s8 / 2)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Schritt \(schritt) von 3")
    }
}

/// Überschrift und Sätze als Liste mit Punkten.
private struct Abschnitt: View {
    let titel: String?
    let saetze: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            if let titel {
                Text(titel)
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .accessibilityAddTraits(.isHeader)
            }
            ForEach(Array(saetze.enumerated()), id: \.offset) { _, satz in
                HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
                    Text("•")
                        .accessibilityHidden(true)
                    Text(satz)
                }
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
            }
        }
    }
}
