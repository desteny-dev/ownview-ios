import SwiftUI

/// Blatt „Konto“ (VORGABE §9, Nachtrag N1B, Auftrag N12): ein Blatt von unten mit eigener Navigation. Es deckt Kopf und Tab-Leiste zu
/// (nur die große Stufe). Oben stehen Name und Kürzel, darunter „Mein Beitrag“, „Verlauf“, „Firmen-Seite“ und „Einstellungen“;
/// Mein Beitrag, Verlauf und Einstellungen kommen als Seite von rechts im Blatt (`KontoSeiten.swift`), „Firmen-Seite“ schließt das
/// Blatt und öffnet die Seite im Tab. Unten (Auftrag N6) „Abmelden“ (fragt mit Apples Warnung, löscht das Token) und „Konto löschen“
/// (Blatt mit der Bestätigung wie im Web). Beide nur mit Sitzung (`SitzungsZustand` aus der Umgebung).
struct KontoBlatt: View {
    let zustand: AppZustand

    @Environment(SitzungsZustand.self) private var sitzung: SitzungsZustand?
    /// Von außen gesetzt (Katalog); sonst legt das Blatt den Zustand selbst an.
    @Environment(\.kontoZustand) private var von: KontoZustand?
    @State private var eigener = KontoZustand()
    @State private var abmeldenFragen = false
    @State private var loeschenOffen = false

    private var nutzer: NutzerAnsicht { zustand.firmen.nutzer }
    private var konto: KontoZustand { von ?? eigener }

    var body: some View {
        @Bindable var gebunden = konto
        NavigationStack(path: $gebunden.pfad) {
            VStack(alignment: .leading, spacing: Abstand.s16) {
                BlattKopf(titel: "Konto")
                ScrollView {
                    inhalt
                        .padding(.top, Abstand.s8)
                        .padding(.bottom, Abstand.s24)
                }
                .scrollBounceBehavior(.basedOnSize)
                if sitzung != nil {
                    abmelden
                        .padding(.horizontal, Abstand.seitenRand)
                        .padding(.bottom, Abstand.s16)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Farbe.hintergrund.wert)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(Bedienkennung.kontoBlatt)
            .navigationTitle("Konto")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: KontoSeite.self) { seite in
                switch seite {
                case .beitrag:
                    KontoBeitragSeite(beitrag: zustand.start.beitrag)
                case .verlauf:
                    VerlaufSeite(zustand: konto, firma: zustand.firma?.kennung)
                case .einstellungen:
                    EinstellungenSeite()
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .alert("Abmelden?", isPresented: $abmeldenFragen) {
            Button("Abmelden", role: .destructive) {
                guard let sitzung else { return }
                Task { await sitzung.abmelden() }
            }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Du meldest dich auf diesem iPhone ab. Deine Daten bleiben auf dem Server.")
        }
        .sheet(isPresented: $loeschenOffen) {
            if let sitzung {
                KontoLoeschenBlatt(sitzung: sitzung)
            }
        }
    }

    private var inhalt: some View {
        VStack(alignment: .leading, spacing: Abstand.s24) {
            HStack(spacing: Abstand.s12) {
                KontoKreis(kuerzel: nutzer.kuerzel)
                Text(nutzer.name)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
            }
            .padding(.horizontal, Abstand.seitenRand)
            VStack(spacing: Abstand.s8) {
                if zustand.start.beitrag.zustand == .wert {
                    KontoEintrag(titel: "Mein Beitrag", symbol: "chart.pie", wert: zustand.start.beitrag.gezeigt) {
                        konto.pfad.append(.beitrag)
                    }
                    .accessibilityIdentifier(Bedienkennung.kontoBeitrag)
                }
                KontoEintrag(titel: "Verlauf", symbol: "clock.arrow.circlepath") {
                    konto.pfad.append(.verlauf)
                }
                .accessibilityIdentifier(Bedienkennung.kontoVerlauf)
                KontoEintrag(titel: "Firmen-Seite", symbol: "building.2") {
                    geheZu(.firmenSeite)
                }
                .accessibilityIdentifier(Bedienkennung.kontoFirmenSeite)
                KontoEintrag(titel: "Einstellungen", symbol: "gearshape") {
                    konto.pfad.append(.einstellungen)
                }
                .accessibilityIdentifier(Bedienkennung.kontoEinstellungen)
            }
            .padding(.horizontal, Abstand.seitenRand)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    /// Unten im Blatt (Auftrag N6, unverändert): „Abmelden“ und „Konto löschen“.
    private var abmelden: some View {
        VStack(spacing: Abstand.s8) {
            KontoEintrag(titel: "Abmelden", symbol: "rectangle.portrait.and.arrow.right", pfeil: false) {
                abmeldenFragen = true
            }
            .accessibilityIdentifier(Bedienkennung.kontoAbmelden)
            KontoEintrag(titel: "Konto löschen", symbol: "trash", farbe: BereichFarbe.rot.schrift.farbe) {
                loeschenOffen = true
            }
            .accessibilityIdentifier(Bedienkennung.kontoLoeschen)
        }
    }

    /// Schließt das Blatt und öffnet die Seite von rechts im aktiven Tab.
    private func geheZu(_ seite: Unterseite) {
        zustand.blatt = nil
        zustand.oeffne(seite)
    }
}

/// Eine Zeile im Konto-Blatt: ein echter Knopf (Glas) mit Symbol, Wort, auf Wunsch einem Wert und Pfeil.
private struct KontoEintrag: View {
    let titel: String
    let symbol: String
    /// Der Wert rechts vor dem Pfeil (bei „Mein Beitrag“ die Prozent).
    var wert: String? = nil
    /// Pfeil rechts (führt weiter); „Abmelden“ hat keinen.
    var pfeil = true
    /// Schrift und Symbol (rot bei „Konto löschen“).
    var farbe = Farbe.text.wert
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Image(systemName: symbol)
                    .accessibilityHidden(true)
                Text(titel)
                    .schrift(.text)
                Spacer(minLength: 0)
                if let wert {
                    Text(wert)
                        .schrift(.kopf)
                }
                if pfeil {
                    Image(systemName: "chevron.right")
                        .schrift(.kleinFett)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(farbe)
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.roundedRectangle(radius: Ecke.feld))
    }
}

/// Blatt „Neu“ (VORGABE §9): eine Box je Bereich in dessen Farbe: groß „Zeit“ mit Knopf „Start“,
/// darunter „Termin“, „Ziel“, „Buchung“. Auftrag N14: „Start“/„Stopp“ schaltet die Zeit wie die Kachel auf Start, die Box
/// „Termin“ öffnet das Blatt „Neuer Termin“. „Ziel“ und „Buchung“ tun noch nichts.
struct NeuBlatt: View {
    let zustand: AppZustand

    @State private var tipps = 0

    private var uhr: UhrAnsicht? { zustand.start.uhr }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Neu")
            ScrollView {
                VStack(spacing: Abstand.zwischenKacheln) {
                    NeuBox(titel: "Zeit", bereich: .blau, gross: true) {
                        if uhr?.zustand != .anderswo {
                            KapselKnopf(wort: uhr?.zustand == .laeuft ? "Stopp" : "Start", grund: BereichFarbe.blau.knopf, hoehe: Mass.knopf,
                                        arbeitet: zustand.arbeitet.contains(Vorgang.zeit)) {
                                tipps += 1
                                Task { await zustand.zeitUmschalten() }
                            }
                            .disabled(uhr == nil)
                            .sensoryFeedback(.impact(weight: .medium), trigger: tipps)
                        } else {
                            Text("Läuft in einer anderen Firma")
                                .schrift(.klein)
                                .foregroundStyle(Farbe.nebentext.wert)
                        }
                    }
                    Button {
                        zustand.blatt = .termin
                    } label: {
                        NeuBox(titel: "Termin", bereich: .blau, gross: false)
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: Mass.tippMin)
                    .accessibilityIdentifier(Bedienkennung.neuTermin)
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
private struct NeuBox<Knopf: View>: View {
    let titel: String
    let bereich: BereichFarbe
    let gross: Bool
    let knopf: Knopf

    init(titel: String, bereich: BereichFarbe, gross: Bool, @ViewBuilder knopf: () -> Knopf) {
        self.titel = titel
        self.bereich = bereich
        self.gross = gross
        self.knopf = knopf()
    }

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
                knopf
            }
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, minHeight: gross ? Mass.kachelHoch / 2 : Mass.zeile + Abstand.s8, alignment: .topLeading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Neu: \(titel)")
    }
}

private extension NeuBox where Knopf == EmptyView {
    /// Eine Box ohne Knopf (Termin, Ziel, Buchung).
    init(titel: String, bereich: BereichFarbe, gross: Bool) {
        self.init(titel: titel, bereich: bereich, gross: gross) { EmptyView() }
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
        .navigationBarTitleDisplayMode(.inline)
    }
}
