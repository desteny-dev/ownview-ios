import SwiftUI

/// Blatt „Neuer Termin“ (Auftrag N14): aus dem „+“ oben über die Box „Termin“. Apples Blatt mit Griff, Titel 22 fett und ✕ im
/// Glaskreis (VORGABE §9). Felder mit den Wörtern der Web-App: Titel, Tag, Von, Bis, Eingeladen. Ein Hauptknopf „Sichern“
/// schickt `termin-anlegen`; bis die Antwort da ist, dreht sich im Knopf ruhig ein Rad. Danach schließt das Blatt, und
/// Kalender und Start holen nur, was der Server in `geaendert` nennt.
/// Klappt es nicht, steht der Satz im Blatt, die Eingaben bleiben, und ein neuer Tipp schickt denselben Vorgang mit derselben
/// Kennung (nichts doppelt, nichts still verworfen). Wer das Blatt schließt, gibt den Vorgang auf.
struct NeuTerminBlatt: View {
    let zustand: AppZustand

    @State private var eingabe: TerminEingabe
    @State private var satz: String?
    @State private var gesichert = 0
    @FocusState private var titelAktiv: Bool

    /// `eingabe` und `satz` von außen nur für die Katalog-Bilder (ausgefüllt, Fehlersatz).
    init(zustand: AppZustand, eingabe: TerminEingabe = .neu(), satz: String? = nil) {
        self.zustand = zustand
        _eingabe = State(initialValue: eingabe)
        _satz = State(initialValue: satz)
    }

    private var arbeitet: Bool { zustand.arbeitet.contains(Vorgang.termin) }
    private var personen: [TeamPerson] { zustand.team.personen }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Neuer Termin")
            ScrollView {
                VStack(alignment: .leading, spacing: Abstand.s24) {
                    titelFeld
                    zeitFelder
                    if !personen.isEmpty {
                        eingeladen
                    }
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.top, Abstand.s8)
                .padding(.bottom, Abstand.s24)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            VStack(spacing: Abstand.s8) {
                if let satz {
                    Text(satz)
                        .schrift(.klein)
                        .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier(Bedienkennung.terminMeldung)
                }
                KapselKnopf(wort: "Sichern", grund: BereichFarbe.blau.knopf, hoehe: Mass.knopf, arbeitet: arbeitet, aktion: sichern)
                    .disabled(eingabe.titelGekuerzt.isEmpty)
                    .accessibilityIdentifier(Bedienkennung.terminSichern)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.bottom, Abstand.s16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .sensoryFeedback(.success, trigger: gesichert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.terminBlatt)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(arbeitet)
        .onChange(of: eingabe) {
            if !arbeitet { satz = nil }
        }
        .onDisappear {
            zustand.vergiss(Vorgang.termin)
        }
    }

    private var titelFeld: some View {
        TerminKarte(ueberschrift: "Titel") {
            TextField("Termin", text: $eingabe.titel)
                .schrift(.eingabe)
                .foregroundStyle(Farbe.text.wert)
                .textInputAutocapitalization(.sentences)
                .submitLabel(.done)
                .focused($titelAktiv)
                .padding(.horizontal, Abstand.s16)
                .frame(minHeight: Mass.zeile)
                .accessibilityLabel("Titel")
                .accessibilityIdentifier(Bedienkennung.terminTitel)
        }
    }

    private var zeitFelder: some View {
        TerminKarte(ueberschrift: nil) {
            VStack(spacing: 0) {
                TerminZeile(wort: "Tag") {
                    DatePicker("Tag", selection: $eingabe.tag, displayedComponents: .date)
                }
                Trennlinie()
                TerminZeile(wort: "Von") {
                    DatePicker("Von", selection: $eingabe.von, displayedComponents: .hourAndMinute)
                }
                Trennlinie()
                TerminZeile(wort: "Bis") {
                    DatePicker("Bis", selection: $eingabe.bis, displayedComponents: .hourAndMinute)
                }
            }
        }
    }

    private var eingeladen: some View {
        TerminKarte(ueberschrift: "Eingeladen") {
            VStack(spacing: 0) {
                ForEach(Array(personen.enumerated()), id: \.element.kennung) { nummer, person in
                    if nummer > 0 {
                        Trennlinie()
                    }
                    PersonWahl(name: person.name, gewaehlt: eingabe.teilnehmer.contains(person.kennung)) {
                        if eingabe.teilnehmer.contains(person.kennung) {
                            eingabe.teilnehmer.remove(person.kennung)
                        } else {
                            eingabe.teilnehmer.insert(person.kennung)
                        }
                    }
                }
            }
        }
    }

    private func sichern() {
        titelAktiv = false
        if let fehlt = eingabe.fehlt() {
            satz = fehlt
            return
        }
        let gesendet = eingabe
        Task {
            let antwort = await zustand.terminAnlegen(gesendet)
            if let antwort {
                satz = antwort
            } else {
                gesichert += 1
                zustand.blatt = nil
            }
        }
    }
}

/// Eine weiße Karte im Blatt, darüber auf Wunsch eine kleine Überschrift.
private struct TerminKarte<Inhalt: View>: View {
    let ueberschrift: String?
    @ViewBuilder let inhalt: Inhalt

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            if let ueberschrift {
                Text(ueberschrift)
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.s4)
                    .accessibilityAddTraits(.isHeader)
            }
            inhalt
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        }
    }
}

/// Eine Zeile „Wort … Auswahl“ (Tag, Von, Bis). Apples Datumsfeld rechts, das Wort links in Textschrift.
private struct TerminZeile<Feld: View>: View {
    let wort: String
    @ViewBuilder let feld: Feld

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Text(wort)
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            feld
                .labelsHidden()
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: "de_AT"))
        }
        .padding(.horizontal, Abstand.s16)
        .frame(minHeight: Mass.zeile)
    }
}

/// Eine Person zum Einladen: ganze Zeile tippbar, rechts ein Haken, wenn gewählt.
private struct PersonWahl: View {
    let name: String
    let gewaehlt: Bool
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Text(name)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                Spacer(minLength: 0)
                Image(systemName: gewaehlt ? "checkmark.circle.fill" : "circle")
                    .schrift(.kopf)
                    .foregroundStyle(gewaehlt ? BereichFarbe.blau.schrift.farbe : Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(gewaehlt ? .isSelected : [])
    }
}

/// Haarlinie zwischen Zeilen einer Karte (eingerückt wie bei Apple).
private struct Trennlinie: View {
    var body: some View {
        Rectangle()
            .fill(Farbe.trennlinie.wert)
            .frame(height: Mass.haarlinie)
            .padding(.leading, Abstand.s16)
    }
}
