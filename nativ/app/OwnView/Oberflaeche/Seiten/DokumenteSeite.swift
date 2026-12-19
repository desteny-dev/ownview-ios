import SwiftUI

// Auftrag D4: die Seite Dokumente einer Firma (Rechnungen, Belege, Verträge, Sonstiges) nach VORGABE §14:
// Kopf mit kleinem Titel neben dem runden Zurück-Knopf, die goldene Hauptbox (Zahl, „3 Dokumente · 1,2 MB“, „+“),
// genau EINE Filterzeile direkt darunter (Art, Zeitraum), dann die Dokumente als Zeilen in der Farbe des Bereichs (nie weiß).
// Leer: die leere Hauptbox mit „+“ und einem Wort, darunter höchstens drei Zusatz-Boxen (nie die Hauptaktion).
// Löschen nach der Löschregel (E6): sofort weg, 5 s „Rückgängig“ unten.
// Eigene Datei (NACHTRAG_D4): GeldSeite, GeldKacheln und die gemeinsamen Bausteine bleiben unberührt; die Kachel
// „Dokumente“ verbindet der Projektleiter beim Zusammenführen mit D3R.

struct DokumenteSeite: View {
    @State private var zustand: DokumenteZustand
    @State private var offen: DokumentEintrag?
    @State private var blattOffen: Bool
    /// Beim Hochladen schon gewählte Buchung (Hochladen aus einer Buchung heraus).
    private let vorgewaehlt: String?

    /// `offen` und `blattOffen` von außen nur für die Katalog-Bilder.
    init(zustand: DokumenteZustand, offen: DokumentEintrag? = nil, blattOffen: Bool = false, vorgewaehlt: String? = nil) {
        _zustand = State(initialValue: zustand)
        _offen = State(initialValue: offen)
        _blattOffen = State(initialValue: blattOffen)
        self.vorgewaehlt = vorgewaehlt
    }

    /// Die Seite zur aktiven Firma der App (über die Sitzung oder die Beispiel-Welt).
    init(app: AppZustand) {
        self.init(zustand: DokumenteZustand(firma: app.firmaKennung, quelle: DokumenteZustand.quelle(fuer: app.quelle)))
    }

    private var ansicht: DokumenteAnsicht { zustand.ansicht }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let satz = zustand.gesperrt {
                    DokumenteSatzBox(satz: satz)
                } else if zustand.istLeer {
                    LeereHauptbox(bereich: .gold, titel: "Dokumente", wort: "Dokument") {
                        blattOffen = true
                    }
                    ZusatzBoxen(bereich: .gold, boxen: zusatzBoxen)
                } else {
                    hauptbox
                    filterZeile
                    liste
                }
                if let hinweis = zustand.hinweis {
                    Text(hinweis)
                        .schrift(.klein)
                        .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, Abstand.s12)
                }
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.top, Abstand.s8)
            .padding(.bottom, Abstand.s32)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(Farbe.hintergrund.wert)
        .dokumentKopf("Dokumente")
        .safeAreaInset(edge: .bottom) {
            if let weg = zustand.geloescht {
                DokumentRueckgaengig(name: weg.eintrag.name) {
                    Task { await zustand.rueckgaengig() }
                }
                .padding(.horizontal, Abstand.seitenRand)
                .padding(.bottom, Abstand.s8)
                .task(id: weg.eintrag.kennung) {
                    let rest = max(0, weg.bis.timeIntervalSince(zustand.uhr()))
                    try? await Task.sleep(for: .seconds(rest))
                    zustand.rueckgaengigVorbei()
                }
            }
        }
        .animation(.default, value: zustand.geloescht)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.seiteDokumente)
        .navigationDestination(item: $offen) { eintrag in
            DokumentSeite(zustand: zustand, eintrag: eintrag)
        }
        .sheet(isPresented: $blattOffen) {
            DokumentHochladenBlatt(zustand: zustand, vorgewaehlt: vorgewaehlt)
        }
        .task {
            if !ansicht.istGeladen || zustand.quelle is DokumenteNetz { await zustand.laden() }
        }
        .refreshable {
            await zustand.laden()
        }
    }

    // MARK: Hauptbox und Filter

    private var hauptbox: some View {
        Hauptbox(verlauf: .geld, titel: ansicht.hauptbox.titel) {
            HStack(alignment: .center, spacing: Abstand.s12) {
                VStack(alignment: .leading, spacing: Abstand.s4) {
                    HauptboxZahl(wert: ansicht.hauptbox.zahl, verlauf: .geld, plusWort: "Dokument")
                    if ansicht.hauptbox.unter.zustand == .wert {
                        Text(ansicht.hauptbox.unter.text ?? "")
                            .schrift(.neben)
                            .foregroundStyle(HauptboxVerlauf.geld.nebenschrift.farbe)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                Button {
                    blattOffen = true
                } label: {
                    Image(systemName: "plus")
                        .schrift(.kopf)
                        .foregroundStyle(HauptboxVerlauf.geld.schrift.farbe)
                        .frame(width: Mass.tippMin, height: Mass.tippMin)
                        .background(HauptboxVerlauf.geld.glas, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Neues Dokument")
                .accessibilityIdentifier(Bedienkennung.dokumentePlus)
            }
        }
    }

    private var filterZeile: some View {
        FilterZeile {
            GeldMenuePille(
                titel: "Art",
                auswahl: Binding(get: { zustand.art }, set: { neu in Task { await zustand.waehle(art: neu) } }),
                optionen: zustand.artWahl,
                name: { $0.name },
                kennung: Bedienkennung.dokumenteFilterArt
            )
            GeldMenuePille(
                titel: "Zeitraum",
                auswahl: Binding(get: { zustand.zeitraum }, set: { neu in Task { await zustand.waehle(zeitraum: neu) } }),
                optionen: DokumentZeitraum.allCases,
                name: { $0.name },
                kennung: Bedienkennung.dokumenteFilterZeitraum
            )
            Spacer(minLength: 0)
        }
    }

    // MARK: Liste

    @ViewBuilder
    private var liste: some View {
        if ansicht.istGeladen && ansicht.dokumente.isEmpty {
            DokumenteSatzBox(satz: "Keine Dokumente für diese Wahl.")
        } else {
            LazyVStack(spacing: Abstand.s8) {
                ForEach(ansicht.dokumente) { eintrag in
                    DokumentZeile(eintrag: eintrag, vorschau: zustand.vorschauSofort(eintrag)) {
                        offen = eintrag
                    }
                    .task(id: eintrag.kennung) {
                        await zustand.ladeVorschau(eintrag)
                    }
                }
            }
        }
    }

    /// Zusatz-Boxen der leeren Seite: Funktionen neben der Hauptaktion, die die Web-App schon hat.
    private var zusatzBoxen: [ZusatzBox] {
        [
            // Die Web-App öffnet die Seite über Geld › „Dokumente“ (kein eigener Pfad), darum die Startseite.
            ZusatzBox(symbol: "globe", name: "Im Web ansehen", ziel: .web("/")),
            ZusatzBox(symbol: "arrow.clockwise", name: "Neu laden", ziel: .aktion {
                Task { await zustand.laden() }
            }),
        ]
    }
}

// MARK: - Bausteine der Seite

/// Eine Zeile der Liste: Vorschau (oder Symbol der Art), Name, „Rechnung · 10. Dez. · 340 KB“, Büroklammer mit der Buchung.
/// Grund in der zarten Farbe des Bereichs (nie weiß), Schrift in Textfarbe (Paar „text auf gold zart“).
struct DokumentZeile: View {
    let eintrag: DokumentEintrag
    let vorschau: Data?
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            HStack(spacing: Abstand.s12) {
                DokumentVorschauFeld(eintrag: eintrag, vorschau: vorschau)
                VStack(alignment: .leading, spacing: Abstand.s2) {
                    Text(eintrag.name)
                        .schrift(.text)
                        .lineLimit(1)
                    // zwei Zeilen erlaubt: auf dem kleinen iPhone passt „Rechnung · 10. Dez. · 22 KB“ nicht in eine (Lauf 50505503383)
                    Text(eintrag.unterzeile)
                        .schrift(.neben)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    if let buchung = eintrag.buchung {
                        DokumentBueroklammer(text: buchung.titel)
                    }
                }
                .foregroundStyle(Farbe.text.wert)
                Spacer(minLength: Abstand.s8)
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.text.wert)
                    .accessibilityHidden(true)
            }
            .padding(Abstand.s12)
            .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
            .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel([eintrag.name, eintrag.unterzeile, eintrag.buchung.map { "an Buchung \($0.titel)" }]
            .compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier(Bedienkennung.dokumentZeile)
    }
}

/// Das kleine Vorschaubild einer Zeile; ohne Vorschau das Symbol der Art im Symbol-Feld des Bereichs.
struct DokumentVorschauFeld: View {
    let eintrag: DokumentEintrag
    let vorschau: Data?

    /// Kantenlänge des Felds (das Bild ist so hoch wie zwei Zeilen Text und die Büroklammer).
    static let kante: CGFloat = 56

    var body: some View {
        Group {
            if let vorschau, let bild = UIImage(data: vorschau) {
                Image(uiImage: bild)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: eintrag.dokumentArt.symbol)
                    .schrift(.kopf)
                    .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BereichFarbe.gold.symbolFeld.farbe)
            }
        }
        .frame(width: Self.kante, height: Self.kante)
        .clipShape(RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// Büroklammer mit dem Titel der Buchung („📎 Mehl“): das Dokument hängt an dieser Buchung.
struct DokumentBueroklammer: View {
    let text: String

    var body: some View {
        HStack(spacing: Abstand.s4) {
            Image(systemName: "paperclip")
                .schrift(.kleinFett)
                .accessibilityHidden(true)
            Text(text)
                .schrift(.neben)
                .lineLimit(1)
        }
        .foregroundStyle(Farbe.text.wert)
    }
}

/// Ein ruhiger Satz in der zarten Farbe des Bereichs (gesperrt, nichts für diese Wahl).
struct DokumenteSatzBox: View {
    let satz: String

    var body: some View {
        Text(satz)
            .schrift(.text)
            .foregroundStyle(Farbe.text.wert)
            .fixedSize(horizontal: false, vertical: true)
            .padding(Abstand.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }
}

/// Unten nach dem Löschen: „„Rechnung Mehl“ gelöscht“ und „Rückgängig“ (5 s, Löschregel E6).
struct DokumentRueckgaengig: View {
    let name: String
    let aktion: @MainActor () -> Void

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Text("„\(name)“ gelöscht")
                .schrift(.text)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(1)
            Spacer(minLength: Abstand.s8)
            Button(action: aktion) {
                Text("Rückgängig")
                    .schrift(.kopf)
                    .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
                    .padding(.horizontal, Abstand.s16)
                    .frame(minHeight: Mass.tippMin)
                    .background(BereichFarbe.gold.knopf.farbe, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(Bedienkennung.dokumentRueckgaengig)
        }
        .padding(.leading, Abstand.s16)
        .padding(.trailing, Abstand.s8)
        .padding(.vertical, Abstand.s8)
        .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }
}

extension View {
    /// Kopf einer Detailseite: kleiner Titel in der Zeile neben dem runden Zurück-Knopf (VORGABE §14).
    /// Beim Zusammenführen mit D3R durch `.detailKopf(_:)` aus DetailKopf.swift ersetzen (Regel 19 dort).
    func dokumentKopf(_ titel: String) -> some View {
        navigationTitle(titel)
            .navigationBarTitleDisplayMode(.inline)
    }
}
