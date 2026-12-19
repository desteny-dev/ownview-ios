import SwiftUI

// Auftrag D4: ein Dokument groß (Tipp auf eine Zeile der Seite Dokumente). Oben das Dokument selbst (alle Seiten eines PDF
// oder das Bild), darunter je Feld eine Zeile: Name (Umbenennen), Art und Buchung (je ein eigenes Blatt zur Wahl, VORGABE §14),
// dann Typ, Größe und Tag, und „Löschen“ nach der Löschregel (die Seite Dokumente zeigt danach 5 s „Rückgängig“).

/// Welches Blatt zur Wahl offen ist (Art oder Buchung), auf der Seite eines Dokuments und im Blatt „Neues Dokument“.
enum DokumentWahl: String, Identifiable {
    case art, buchung

    var id: String { rawValue }
}

struct DokumentSeite: View {
    let zustand: DokumenteZustand

    @State private var eintrag: DokumentEintrag
    @State private var name: String
    @State private var seiten: [UIImage]
    @State private var laedt: Bool
    @State private var wahl: DokumentWahl?
    @FocusState private var nameAktiv: Bool
    @Environment(\.dismiss) private var zurueck

    init(zustand: DokumenteZustand, eintrag: DokumentEintrag) {
        self.zustand = zustand
        _eintrag = State(initialValue: eintrag)
        _name = State(initialValue: eintrag.name)
        // Die Beispiel-Welt hat die Datei sofort (Katalog-Bilder ohne Warten); beim Server lädt die Seite sie in `.task`.
        let sofort = (zustand.quelle as? DokumenteBeispiel).flatMap { try? $0.sofortDatei(firma: zustand.firma, kennung: eintrag.kennung) }
        _seiten = State(initialValue: sofort.map { DokumentBilder.seiten(aus: $0) } ?? [])
        _laedt = State(initialValue: sofort == nil)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.s16) {
                grossAnsicht
                felder
                Text(fakten)
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.s4)
                if let hinweis = zustand.hinweis {
                    Text(hinweis)
                        .schrift(.klein)
                        .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, Abstand.s4)
                }
                Button(action: loeschen) {
                    Text("Löschen")
                        .schrift(.kopf)
                        .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                        .frame(maxWidth: .infinity, minHeight: Mass.tippMin)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier(Bedienkennung.dokumentLoeschen)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.top, Abstand.s8)
            .padding(.bottom, Abstand.s32)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Farbe.hintergrund.wert)
        .dokumentKopf(eintrag.name)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.seiteDokument)
        .onChange(of: nameAktiv) {
            if !nameAktiv { umbenennen() }
        }
        .sheet(item: $wahl) { wahl in
            switch wahl {
            case .art:
                DokumentAuswahlBlatt.art(gewaehlt: eintrag.dokumentArt) { art in
                    aendere(.art(art))
                }
            case .buchung:
                DokumentAuswahlBlatt.buchung(gewaehlt: eintrag.buchung?.kennung, buchungen: zustand.ansicht.buchungen) { kennung in
                    aendere(.buchung(kennung))
                }
            }
        }
        .task {
            guard seiten.isEmpty else { return }
            if let daten = await zustand.datei(eintrag) { seiten = DokumentBilder.seiten(aus: daten) }
            laedt = false
        }
    }

    // MARK: Teile

    /// Das Dokument groß: jede Seite volle Breite, wie Papier (weiß) mit runden Ecken.
    @ViewBuilder
    private var grossAnsicht: some View {
        if seiten.isEmpty {
            ZStack {
                RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous)
                    .fill(BereichFarbe.gold.zart.farbe)
                if laedt {
                    ProgressView()
                        .tint(Farbe.text.wert)
                } else {
                    VStack(spacing: Abstand.s8) {
                        Image(systemName: eintrag.dokumentArt.symbol)
                            .schrift(.titel)
                        Text("Das Dokument lässt sich hier nicht zeigen.")
                            .schrift(.neben)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(Farbe.text.wert)
                    .padding(Abstand.s16)
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(0.71, contentMode: .fit)
        } else {
            VStack(spacing: Abstand.s12) {
                ForEach(seiten.indices, id: \.self) { nummer in
                    Image(uiImage: seiten[nummer])
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous)
                                .stroke(Farbe.trennlinie.wert, lineWidth: Mass.haarlinie)
                        )
                        .accessibilityLabel(seiten.count > 1 ? "\(eintrag.name), Seite \(nummer + 1)" : eintrag.name)
                }
            }
        }
    }

    /// Je Feld eine Zeile in der zarten Farbe des Bereichs.
    private var felder: some View {
        VStack(spacing: 0) {
            HStack(spacing: Abstand.s12) {
                Text("Name")
                    .schrift(.text)
                    .accessibilityHidden(true)
                TextField("Name", text: $name)
                    .schrift(.eingabe)
                    .multilineTextAlignment(.trailing)
                    .submitLabel(.done)
                    .focused($nameAktiv)
                    .onSubmit { nameAktiv = false }
                    .accessibilityLabel("Name")
                    .accessibilityIdentifier(Bedienkennung.dokumentName)
            }
            .foregroundStyle(Farbe.text.wert)
            .padding(.horizontal, Abstand.s16)
            .frame(minHeight: Mass.zeile)
            DokumentTrennlinie()
            DokumentWahlZeile(wort: "Art", wert: eintrag.artName, gesetzt: true) {
                nameAktiv = false
                wahl = .art
            }
            .accessibilityIdentifier(Bedienkennung.dokumentArt)
            DokumentTrennlinie()
            DokumentWahlZeile(wort: "Buchung", wert: eintrag.buchung?.zeile ?? "Keine", gesetzt: eintrag.buchung != nil,
                              symbol: eintrag.buchung == nil ? nil : "paperclip") {
                nameAktiv = false
                wahl = .buchung
            }
            .accessibilityIdentifier(Bedienkennung.dokumentBuchung)
        }
        .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }

    /// „PDF · 340 KB · hochgeladen am 10. Dez.“
    private var fakten: String {
        let typ = eintrag.typ == "jpeg" ? "JPG" : eintrag.typ.uppercased()
        return [typ, eintrag.groesse, eintrag.datumText.isEmpty ? "" : "hochgeladen am \(eintrag.datumText)"]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    // MARK: Aktionen

    private func umbenennen() {
        let neu = DokumenteRegel.bereinigt(name)
        guard neu != eintrag.name else {
            name = eintrag.name
            return
        }
        aendere(.name(neu))
    }

    private func aendere(_ aenderung: DokumentAenderung) {
        let vorher = eintrag
        Task {
            if let neu = await zustand.aendern(vorher, aenderung) {
                eintrag = neu
            }
            name = eintrag.name
        }
    }

    private func loeschen() {
        nameAktiv = false
        let weg = eintrag
        Task {
            if await zustand.loeschen(weg) { zurueck() }
        }
    }
}

// MARK: - Zeilen und Blätter zur Wahl

/// Eine Zeile „Wort … Wahl ›“ in einer zarten Karte; die ganze Zeile ist tippbar und öffnet ein Blatt zur Wahl.
struct DokumentWahlZeile: View {
    let wort: String
    let wert: String
    let gesetzt: Bool
    var symbol: String?
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                Text(wort)
                    .schrift(.text)
                    .layoutPriority(1)
                Spacer(minLength: Abstand.s8)
                if let symbol {
                    Image(systemName: symbol)
                        .schrift(.kleinFett)
                        .accessibilityHidden(true)
                }
                Text(wert)
                    .schrift(gesetzt ? .text : .neben)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Farbe.text.wert)
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(wort)
        .accessibilityValue(wert)
    }
}

/// Haarlinie zwischen Zeilen einer Karte, eingerückt wie bei Apple.
struct DokumentTrennlinie: View {
    var body: some View {
        Rectangle()
            .fill(Farbe.trennlinie.wert)
            .frame(height: Mass.haarlinie)
            .padding(.leading, Abstand.s16)
            .accessibilityHidden(true)
    }
}

/// Eine Wahl in einem Blatt zur Wahl.
struct DokumentAuswahl: Identifiable, Equatable {
    /// Leer: „keine“ (Buchung lösen).
    let id: String
    let text: String
    var unter: String?
    var symbol: String?
}

/// Blatt zur Wahl (Art oder Buchung): eine Zeile je Wahl mit Haken, ein Tipp wählt und schließt das Blatt.
struct DokumentAuswahlBlatt: View {
    let titel: String
    let kennung: String
    let zeilen: [DokumentAuswahl]
    let gewaehlt: String
    let waehle: @MainActor (String) -> Void
    @Environment(\.dismiss) private var schliessen

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: titel)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(zeilen.enumerated()), id: \.element.id) { nummer, zeile in
                        if nummer > 0 { DokumentTrennlinie() }
                        Button {
                            if zeile.id != gewaehlt { waehle(zeile.id) }
                            schliessen()
                        } label: {
                            HStack(spacing: Abstand.s12) {
                                if let symbol = zeile.symbol {
                                    SymbolFeld(symbol: symbol, bereich: .gold)
                                }
                                VStack(alignment: .leading, spacing: Abstand.s2) {
                                    Text(zeile.text)
                                        .schrift(.text)
                                        .lineLimit(1)
                                    if let unter = zeile.unter {
                                        Text(unter)
                                            .schrift(.neben)
                                            .lineLimit(1)
                                    }
                                }
                                Spacer(minLength: Abstand.s8)
                                if zeile.id == gewaehlt {
                                    Image(systemName: "checkmark")
                                        .schrift(.kleinFett)
                                        .accessibilityHidden(true)
                                }
                            }
                            .foregroundStyle(Farbe.text.wert)
                            .padding(.horizontal, Abstand.s16)
                            .padding(.vertical, Abstand.s4)
                            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel([zeile.text, zeile.unter].compactMap { $0 }.joined(separator: ", "))
                        .accessibilityAddTraits(zeile.id == gewaehlt ? .isSelected : [])
                    }
                }
                .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.bottom, Abstand.s24)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(kennung)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    /// Die Wahl der Art: Rechnung, Beleg, Vertrag, Sonstiges.
    static func art(gewaehlt: DokumentArt, waehle: @escaping @MainActor (DokumentArt) -> Void) -> DokumentAuswahlBlatt {
        DokumentAuswahlBlatt(
            titel: "Art",
            kennung: Bedienkennung.blattDokumentArt,
            zeilen: DokumentArt.allCases.map { DokumentAuswahl(id: $0.rawValue, text: $0.name, symbol: $0.symbol) },
            gewaehlt: gewaehlt.rawValue
        ) { wert in
            if let art = DokumentArt(rawValue: wert) { waehle(art) }
        }
    }

    /// Die Wahl der Buchung: „Keine Buchung“ und die neuesten Buchungen der Firma (Titel, Tag, Betrag).
    static func buchung(gewaehlt: String?, buchungen: [DokumentBuchung],
                        waehle: @escaping @MainActor (String?) -> Void) -> DokumentAuswahlBlatt {
        DokumentAuswahlBlatt(
            titel: "Buchung",
            kennung: Bedienkennung.blattDokumentBuchung,
            zeilen: [DokumentAuswahl(id: "", text: "Keine Buchung", symbol: "minus")]
                + buchungen.map { buchung in
                    DokumentAuswahl(id: buchung.kennung, text: buchung.titel,
                                    unter: [buchung.datumText, buchung.betrag.gezeigt ?? ""].filter { !$0.isEmpty }.joined(separator: " · "),
                                    symbol: "paperclip")
                },
            gewaehlt: gewaehlt ?? ""
        ) { wert in
            waehle(wert.isEmpty ? nil : wert)
        }
    }
}
