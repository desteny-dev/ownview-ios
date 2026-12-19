import SwiftUI

// Auftrag N12: die Seiten im Konto-Blatt, jede kommt von rechts im Blatt: Mein Beitrag, Verlauf, Einstellungen.
// Das Blatt selbst (Name, Zeilen, Abmelden, Konto löschen) steht in `Blaetter.swift`.

/// Der Rahmen der Seiten im Konto-Blatt: Titel klein in der Leiste (D3R Punkt 3), Fläche in der Farbe des Hintergrunds, Kennung für die Vorführung.
private struct KontoSeitenRahmen<Inhalt: View>: View {
    let titel: String
    let kennung: String
    let inhalt: Inhalt

    init(titel: String, kennung: String, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.kennung = kennung
        self.inhalt = inhalt()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.s24) {
                inhalt
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationTitle(titel)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(kennung)
    }
}

// MARK: - Mein Beitrag

/// „Mein Beitrag“: die Prozent groß, darunter dieselbe Erklärung wie in der Web-App (`BEITRAG_MODELL`, app/beitrag.tsx).
/// Der Vertrag liefert nur den Wert (Start-Antwort `beitrag`); die weiteren Sätze der Web-App („Zeit zählt noch nicht …“) und die
/// drei Teile je Partner liefert die App-Schnittstelle (noch) nicht, darum stehen sie hier nicht.
struct KontoBeitragSeite: View {
    let beitrag: Wert

    /// Wörtlich wie `BEITRAG_MODELL` der Web-App.
    static let erklaerung = "Der Beitrag ist der Durchschnitt aus drei Teilen, die gleich zählen: gebuchte Zeit, erledigte Ziele und eingebrachtes Geld, jeweils dein Teil unter den Partnern. "
        + "Zusammen haben die Partner 100 %, gezählt wird seit Beginn."

    var body: some View {
        KontoSeitenRahmen(titel: "Mein Beitrag", kennung: Bedienkennung.seiteKontoBeitrag) {
            HStack(spacing: Abstand.s12) {
                SymbolFeld(symbol: "chart.pie", bereich: .violett)
                Text(beitrag.gezeigt ?? "0 %")
                    .schrift(.zahl)
                    .foregroundStyle(Farbe.text.wert)
                Spacer(minLength: 0)
            }
            .padding(Abstand.innenRand)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
            .accessibilityElement(children: .combine)
            Text(Self.erklaerung)
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Verlauf

/// „Verlauf“: wer hat wann was geändert, neuester Eintrag zuerst, nach Tagen. Ohne Eintrag ein ruhiger Hinweis.
struct VerlaufSeite: View {
    let zustand: KontoZustand
    /// Kennung der gewählten Firma; nil = keine Firma.
    let firma: String?

    @Environment(SitzungsZustand.self) private var sitzung: SitzungsZustand?

    var body: some View {
        KontoSeitenRahmen(titel: "Verlauf", kennung: Bedienkennung.seiteKontoVerlauf) {
            switch zustand.verlauf {
            case .laedt:
                hinweis("Der Verlauf lädt …")
            case .fehler(let text):
                hinweis(text)
                Button("Noch einmal") {
                    Task { await zustand.ladeVerlauf(firma: firma, sitzung: sitzung) }
                }
                .schrift(.kopf)
                .frame(minHeight: Mass.tippMin)
                .buttonStyle(.glass)
            case .da(_, let weiter):
                let tage = zustand.tage
                if tage.isEmpty {
                    leer
                } else {
                    ForEach(tage) { tag in
                        VerlaufTagBlock(tag: tag)
                    }
                    if weiter != nil {
                        Button {
                            Task { await zustand.ladeAeltere(firma: firma, sitzung: sitzung) }
                        } label: {
                            Text("Ältere laden")
                                .schrift(.kopf)
                                .frame(maxWidth: .infinity, minHeight: Mass.zeile)
                        }
                        .buttonStyle(.glass)
                        .buttonBorderShape(.roundedRectangle(radius: Ecke.feld))
                        .accessibilityIdentifier(Bedienkennung.verlaufAeltere)
                    }
                }
            }
        }
        .task {
            await zustand.ladeVerlauf(firma: firma, sitzung: sitzung)
        }
    }

    private func hinweis(_ text: String) -> some View {
        Text(text)
            .schrift(.text)
            .foregroundStyle(Farbe.nebentext.wert)
    }

    /// Der leere Verlauf: ein ruhiger Satz, kein Fehler.
    private var leer: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            Text("Noch keine Änderungen.")
                .schrift(.kopf)
                .foregroundStyle(Farbe.text.wert)
            Text("Sobald jemand etwas ändert, steht hier, wer es wann getan hat.")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(Bedienkennung.verlaufLeer)
    }
}

/// Ein Tag im Verlauf: der Tag als Überschrift, darunter eine weiße Karte mit den Zeilen.
private struct VerlaufTagBlock: View {
    let tag: VerlaufTag

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            Text(tag.titel)
                .schrift(.neben)
                .foregroundStyle(Farbe.nebentext.wert)
                .accessibilityAddTraits(.isHeader)
                .padding(.leading, Abstand.s4)
            VStack(spacing: 0) {
                ForEach(Array(tag.zeilen.enumerated()), id: \.element.id) { stelle, zeile in
                    VerlaufZeilenAnsicht(zeile: zeile)
                    if stelle < tag.zeilen.count - 1 {
                        Divider()
                            .padding(.leading, Abstand.s16 + Mass.symbolFeld + Abstand.s12)
                    }
                }
            }
            .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        }
    }
}

private struct VerlaufZeilenAnsicht: View {
    let zeile: VerlaufZeile

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.s12) {
            SymbolFeld(symbol: VerlaufRechnung.symbol(zeile.eintrag.bereich), bereich: Self.farbe(zeile.eintrag.bereich))
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(zeile.eintrag.text)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(zeile.eintrag.wer) · \(zeile.wann)")
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Abstand.s16)
        .padding(.vertical, Abstand.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// Die Farbe des Bereichs wie überall in der App (Zeit und Kalender blau, Ziele violett, Geld gold, Team smaragd).
    private static func farbe(_ bereich: String) -> BereichFarbe {
        switch bereich {
        case "zeit", "kalender": return .blau
        case "ziele": return .violett
        case "geld": return .gold
        case "team": return .smaragd
        case "einstellungen": return .orange
        default: return .grau
        }
    }
}

// MARK: - Einstellungen

/// „Einstellungen“: nur das, was es in der Web-App gibt und am iPhone Sinn ergibt und wofür die Schnittstelle ein Feld hat.
/// Heute ist das das Erscheinungsbild (nur auf diesem Gerät). „Name ändern“ und „Mitteilungen“ stehen nicht da: die
/// App-Schnittstelle hat dafür kein Feld (Bericht N12).
struct EinstellungenSeite: View {
    @AppStorage(EinstellungErscheinung.schluessel) private var gespeichert = EinstellungErscheinung.system.rawValue

    var body: some View {
        KontoSeitenRahmen(titel: "Einstellungen", kennung: Bedienkennung.seiteKontoEinstellungen) {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                Text("Erscheinungsbild")
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.leading, Abstand.s4)
                VStack(spacing: 0) {
                    ForEach(EinstellungErscheinung.allCases) { art in
                        zeile(art)
                        if art != EinstellungErscheinung.allCases.last {
                            Divider().padding(.leading, Abstand.s16)
                        }
                    }
                }
                .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
                Text("Gilt nur auf diesem iPhone. „System“ folgt der Einstellung des iPhones.")
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.leading, Abstand.s4)
            }
        }
    }

    private func zeile(_ art: EinstellungErscheinung) -> some View {
        let gewaehlt = EinstellungErscheinung.aus(gespeichert) == art
        return Button {
            gespeichert = art.rawValue
        } label: {
            HStack(spacing: Abstand.s12) {
                Text(art.titel)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                Spacer(minLength: 0)
                if gewaehlt {
                    Image(systemName: "checkmark")
                        .schrift(.kopf)
                        .foregroundStyle(Farbe.text.wert)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(gewaehlt ? .isSelected : [])
    }
}
