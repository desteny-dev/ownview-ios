import SwiftUI

/// Blatt „Neuer Termin“ (Auftrag N14): aus dem „+“ oben über die Box „Termin“. Apples Blatt mit Griff, Titel 22 fett und ✕ im
/// Glaskreis (VORGABE §9). Felder mit den Wörtern der Web-App: Titel, Tag, Von, Bis, Ort, Eingeladen. „Ort“ und „Eingeladen“
/// sind je eine kurze Zeile mit der Wahl rechts („Anna, Mia +1“); ein Tipp öffnet ein Blatt von unten (D3R Punkt 10 und 11,
/// VORGABE „Übersicht“), keine lange Liste im Formular. Ein Hauptknopf „Sichern“
/// schickt `termin-anlegen`; bis die Antwort da ist, dreht sich im Knopf ruhig ein Rad. Danach schließt das Blatt, und
/// Kalender und Start holen nur, was der Server in `geaendert` nennt.
/// Klappt es nicht, steht der Satz im Blatt, die Eingaben bleiben, und ein neuer Tipp schickt denselben Vorgang mit derselben
/// Kennung (nichts doppelt, nichts still verworfen). Wer das Blatt schließt, gibt den Vorgang auf.
struct NeuTerminBlatt: View {
    let zustand: AppZustand

    @State private var eingabe: TerminEingabe
    @State private var satz: String?
    @State private var gesichert = 0
    @State private var wahl: TerminWahl?
    @FocusState private var titelAktiv: Bool
    /// Zuletzt benutzte Orte, nur auf diesem Gerät.
    private let zuletzt: [String]

    /// `eingabe`, `satz` und `zuletzt` von außen nur für die Katalog-Bilder (ausgefüllt, Fehlersatz, Orte).
    init(zustand: AppZustand, eingabe: TerminEingabe = .neu(), satz: String? = nil, zuletzt: [String]? = nil) {
        self.zustand = zustand
        _eingabe = State(initialValue: eingabe)
        _satz = State(initialValue: satz)
        self.zuletzt = zuletzt ?? TerminOrte().liste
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
                    wahlFelder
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
        .sheet(item: $wahl) { wahl in
            switch wahl {
            case .ort:
                TerminOrtBlatt(ort: $eingabe.ort, zuletzt: zuletzt)
            case .eingeladen:
                TerminEingeladenBlatt(gewaehlt: $eingabe.teilnehmer, personen: personen)
            }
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

    /// Ort und Eingeladen: je eine Zeile mit der Wahl rechts. „Eingeladen“ nur, wenn es im Team jemanden gibt.
    private var wahlFelder: some View {
        TerminKarte(ueberschrift: nil) {
            VStack(spacing: 0) {
                WahlZeile(wort: "Ort", wert: eingabe.ortGekuerzt.isEmpty ? "Kein Ort" : eingabe.ortGekuerzt,
                          gesetzt: !eingabe.ortGekuerzt.isEmpty) {
                    titelAktiv = false
                    wahl = .ort
                }
                .accessibilityIdentifier(Bedienkennung.terminOrt)
                if !personen.isEmpty {
                    Trennlinie()
                    WahlZeile(wort: "Eingeladen", wert: TerminEingabe.eingeladenText(eingabe.teilnehmer, personen: personen),
                              gesetzt: !eingabe.teilnehmer.isEmpty) {
                        titelAktiv = false
                        wahl = .eingeladen
                    }
                    .accessibilityIdentifier(Bedienkennung.terminEingeladen)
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
                TerminOrte().merke(gesendet.ort)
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

/// Welches kleine Blatt über „Neuer Termin“ offen ist.
enum TerminWahl: String, Identifiable {
    case ort, eingeladen

    var id: String { rawValue }
}

/// Eine Zeile „Wort … Wahl ›“: links das Wort, rechts kurz die Wahl (grau, wenn noch nichts gewählt), ganze Zeile tippbar.
private struct WahlZeile: View {
    let wort: String
    let wert: String
    let gesetzt: Bool
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Text(wort)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .layoutPriority(1)
                Spacer(minLength: Abstand.s8)
                Text(wert)
                    .schrift(.text)
                    .foregroundStyle((gesetzt ? Farbe.text : Farbe.nebentext).wert)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(wort)
        .accessibilityValue(wert)
    }
}

/// Blatt „Ort“ (D3R Punkt 11): oben das freie Feld, darunter die zuletzt benutzten Orte (nur auf diesem Gerät). Ein Tipp auf
/// einen Ort setzt ihn und schließt das Blatt; „Fertig“ auf der Tastatur auch.
struct TerminOrtBlatt: View {
    @Binding var ort: String
    let zuletzt: [String]
    @Environment(\.dismiss) private var schliessen
    @FocusState private var aktiv: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Ort")
            ScrollView {
                VStack(alignment: .leading, spacing: Abstand.s24) {
                    TerminKarte(ueberschrift: nil) {
                        HStack(spacing: Abstand.s12) {
                            Image(systemName: "mappin.and.ellipse")
                                .schrift(.text)
                                .foregroundStyle(BereichFarbe.blau.schrift.farbe)
                                .accessibilityHidden(true)
                            TextField("Ort eingeben", text: $ort)
                                .schrift(.eingabe)
                                .foregroundStyle(Farbe.text.wert)
                                .textInputAutocapitalization(.words)
                                .submitLabel(.done)
                                .focused($aktiv)
                                .onSubmit { schliessen() }
                                .accessibilityLabel("Ort")
                            if !ort.isEmpty {
                                Button {
                                    ort = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .schrift(.text)
                                        .foregroundStyle(Farbe.nebentext.wert)
                                        .frame(width: Mass.tippMin, height: Mass.tippMin)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                                .frame(minHeight: Mass.tippMin)
                                .accessibilityLabel("Ort löschen")
                            }
                        }
                        .padding(.leading, Abstand.s16)
                        .frame(minHeight: Mass.zeile)
                    }
                    if !zuletzt.isEmpty {
                        TerminKarte(ueberschrift: "Zuletzt") {
                            VStack(spacing: 0) {
                                ForEach(Array(zuletzt.enumerated()), id: \.element) { nummer, frueher in
                                    if nummer > 0 {
                                        Trennlinie()
                                    }
                                    Button {
                                        ort = frueher
                                        schliessen()
                                    } label: {
                                        HStack(spacing: Abstand.s12) {
                                            Image(systemName: "clock")
                                                .schrift(.text)
                                                .foregroundStyle(Farbe.nebentext.wert)
                                                .accessibilityHidden(true)
                                            Text(frueher)
                                                .schrift(.text)
                                                .foregroundStyle(Farbe.text.wert)
                                                .lineLimit(1)
                                            Spacer(minLength: 0)
                                        }
                                        .padding(.horizontal, Abstand.s16)
                                        .frame(maxWidth: .infinity, minHeight: Mass.zeile)
                                        .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(frueher)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.bottom, Abstand.s24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.terminOrtBlatt)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { aktiv = ort.isEmpty }
    }
}

/// Blatt „Eingeladen“ (D3R Punkt 11): die Personen des Teams zum An- und Abwählen; die Wahl gilt sofort.
struct TerminEingeladenBlatt: View {
    @Binding var gewaehlt: Set<String>
    let personen: [TeamPerson]

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Eingeladen")
            ScrollView {
                TerminKarte(ueberschrift: nil) {
                    VStack(spacing: 0) {
                        ForEach(Array(personen.enumerated()), id: \.element.kennung) { nummer, person in
                            if nummer > 0 {
                                Trennlinie()
                            }
                            PersonWahl(name: person.name, gewaehlt: gewaehlt.contains(person.kennung)) {
                                if gewaehlt.contains(person.kennung) {
                                    gewaehlt.remove(person.kennung)
                                } else {
                                    gewaehlt.insert(person.kennung)
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.bottom, Abstand.s24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .sensoryFeedback(.selection, trigger: gewaehlt)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.terminEingeladenBlatt)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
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
