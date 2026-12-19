import PhotosUI
import SwiftUI
import UniformTypeIdentifiers
#if canImport(VisionKit)
import VisionKit
#endif

// Auftrag D4: Blatt „Neues Dokument“ aus dem „+“ der Hauptbox (oder aus einer Buchung, dann ist sie schon gewählt).
// Apples Blatt mit Griff, Titel und ✕ (VORGABE §9). Oben drei Wege zur Datei: Scannen (Kamera, mehrere Seiten werden ein PDF),
// Fotos (Apples Fotoauswahl) und Dateien (Apples Dateiauswahl: PDF, JPG, PNG, HEIC). Darunter je Feld eine Zeile: Name,
// Art und Buchung (Art und Buchung je in einem eigenen Blatt). Ein Hauptknopf „Hochladen“; bis die Antwort da ist, dreht sich
// darin ruhig ein Rad. Klappt es nicht, steht der Satz im Blatt und ein neuer Tipp schickt dieselbe `kennung` (nichts doppelt).

/// Eine gewählte Datei mit Namen und Vorschaubild (das Gerät macht die Vorschau selbst).
struct DokumentGewaehlt: Equatable {
    var daten: Data
    var dateiName: String
    var vorschau: Data?

    init(daten: Data, dateiName: String) {
        self.daten = daten
        self.dateiName = dateiName
        vorschau = DokumentBilder.vorschau(aus: daten)
    }

    /// Name aus Art und Tag, wenn die Quelle keinen Dateinamen hat (Scan, Foto): „Scan 19.12.2026.pdf“.
    static func name(_ anfang: String, typ: String) -> String {
        let tag = Date().formatted(.dateTime.day(.twoDigits).month(.twoDigits).year().locale(Locale(identifier: "de_AT")))
        return "\(anfang) \(tag).\(DokumenteRegel.endung(typ))"
    }
}

struct DokumentHochladenBlatt: View {
    let zustand: DokumenteZustand

    @State private var datei: DokumentGewaehlt?
    @State private var name: String
    @State private var art: DokumentArt
    @State private var buchung: String?
    /// Eine Kennung je Vorgang: ein neuer Tipp nach einem Fehler schickt dieselbe (der Server legt nichts doppelt an).
    @State private var kennung = DokumentHochladen.neueKennung()
    @State private var satz: String?
    @State private var arbeitet = false
    @State private var wahl: DokumentWahl?
    @State private var scannerOffen = false
    @State private var fotosOffen = false
    @State private var dateienOffen = false
    @State private var foto: PhotosPickerItem?
    @State private var hochgeladen = 0
    @FocusState private var nameAktiv: Bool
    @Environment(\.dismiss) private var schliessen

    /// `vorgewaehlt`: Hochladen aus einer Buchung heraus. `datei` von außen nur für die Katalog-Bilder.
    init(zustand: DokumenteZustand, vorgewaehlt: String? = nil, datei: DokumentGewaehlt? = nil) {
        self.zustand = zustand
        _buchung = State(initialValue: vorgewaehlt)
        _datei = State(initialValue: datei)
        _name = State(initialValue: datei.map { DokumenteRegel.name(ausDatei: $0.dateiName) } ?? "")
        _art = State(initialValue: datei.map { Self.vermutet($0.daten) } ?? .rechnung)
    }

    private var gewaehlteBuchung: DokumentBuchung? {
        buchung.flatMap { kennung in zustand.ansicht.buchungen.first { $0.kennung == kennung } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            BlattKopf(titel: "Neues Dokument")
            ScrollView {
                VStack(alignment: .leading, spacing: Abstand.s24) {
                    wege
                    if let datei {
                        DokumentGewaehltZeile(datei: datei)
                    }
                    felder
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
                }
                KapselKnopf(wort: "Hochladen", grund: BereichFarbe.gold.knopf, hoehe: Mass.knopf, arbeitet: arbeitet, aktion: hochladen)
                    .disabled(datei == nil)
                    .accessibilityIdentifier(Bedienkennung.dokumentHochladen)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.bottom, Abstand.s16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Farbe.hintergrund.wert)
        .sensoryFeedback(.success, trigger: hochgeladen)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.blattDokumentHochladen)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(arbeitet)
        .sheet(item: $wahl) { wahl in
            switch wahl {
            case .art:
                DokumentAuswahlBlatt.art(gewaehlt: art) { art = $0 }
            case .buchung:
                DokumentAuswahlBlatt.buchung(gewaehlt: buchung, buchungen: zustand.ansicht.buchungen) { buchung = $0 }
            }
        }
        .photosPicker(isPresented: $fotosOffen, selection: $foto, matching: .images)
        .onChange(of: foto) {
            guard let foto else { return }
            Task { await uebernimmFoto(foto) }
        }
        .fileImporter(isPresented: $dateienOffen, allowedContentTypes: [.pdf, .jpeg, .png, .heic]) { ergebnis in
            uebernimmDatei(ergebnis)
        }
        #if canImport(VisionKit)
        .fullScreenCover(isPresented: $scannerOffen) {
            DokumentScanner { bilder in
                scannerOffen = false
                if let pdf = DokumentBilder.pdf(aus: bilder) {
                    setze(DokumentGewaehlt(daten: pdf, dateiName: DokumentGewaehlt.name("Scan", typ: "pdf")))
                }
            } abbrechen: {
                scannerOffen = false
            }
            .ignoresSafeArea()
        }
        #endif
    }

    // MARK: Teile

    /// Drei Wege zur Datei, gleich breit nebeneinander.
    private var wege: some View {
        HStack(spacing: Abstand.zwischenKacheln) {
            DokumentWegKnopf(symbol: "doc.viewfinder", wort: "Scannen") {
                nameAktiv = false
                if Self.scannenGeht {
                    scannerOffen = true
                } else {
                    satz = "Scannen geht auf diesem Gerät nicht. Nimm Fotos oder Dateien."
                }
            }
            .accessibilityIdentifier(Bedienkennung.dokumentScannen)
            DokumentWegKnopf(symbol: "photo.on.rectangle", wort: "Fotos") {
                nameAktiv = false
                fotosOffen = true
            }
            .accessibilityIdentifier(Bedienkennung.dokumentFotos)
            DokumentWegKnopf(symbol: "folder", wort: "Dateien") {
                nameAktiv = false
                dateienOffen = true
            }
            .accessibilityIdentifier(Bedienkennung.dokumentDateien)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// Name, Art, Buchung: je eine Zeile.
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
                    .accessibilityLabel("Name")
                    .accessibilityIdentifier(Bedienkennung.dokumentName)
            }
            .foregroundStyle(Farbe.text.wert)
            .padding(.horizontal, Abstand.s16)
            .frame(minHeight: Mass.zeile)
            DokumentTrennlinie()
            DokumentWahlZeile(wort: "Art", wert: art.name, gesetzt: true) {
                nameAktiv = false
                wahl = .art
            }
            .accessibilityIdentifier(Bedienkennung.dokumentArt)
            DokumentTrennlinie()
            DokumentWahlZeile(wort: "Buchung", wert: gewaehlteBuchung?.zeile ?? "Keine", gesetzt: gewaehlteBuchung != nil,
                              symbol: gewaehlteBuchung == nil ? nil : "paperclip") {
                nameAktiv = false
                wahl = .buchung
            }
            .accessibilityIdentifier(Bedienkennung.dokumentBuchung)
        }
        .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }

    // MARK: Datei übernehmen

    private static var scannenGeht: Bool {
        #if canImport(VisionKit)
        return VNDocumentCameraViewController.isSupported
        #else
        return false
        #endif
    }

    /// PDF: meist eine Rechnung oder ein Vertrag (Rechnung vorgewählt); ein Bild ist meist ein Beleg.
    private static func vermutet(_ daten: Data) -> DokumentArt {
        DokumenteRegel.typ(daten) == "pdf" ? .rechnung : .beleg
    }

    private func setze(_ neu: DokumentGewaehlt) {
        if let fehler = DokumenteRegel.pruefe(neu.daten) {
            satz = fehler
            return
        }
        let alterName = datei.map { DokumenteRegel.name(ausDatei: $0.dateiName) }
        if name.trimmingCharacters(in: .whitespaces).isEmpty || name == alterName {
            name = DokumenteRegel.name(ausDatei: neu.dateiName)
        }
        if datei == nil { art = Self.vermutet(neu.daten) }
        datei = neu
        kennung = DokumentHochladen.neueKennung()
        satz = nil
    }

    private func uebernimmFoto(_ auswahl: PhotosPickerItem) async {
        defer { foto = nil }
        guard let daten = try? await auswahl.loadTransferable(type: Data.self) else {
            satz = "Das Foto ließ sich nicht laden."
            return
        }
        guard let typ = DokumenteRegel.typ(daten) else {
            satz = DokumenteRegel.pruefe(daten)
            return
        }
        setze(DokumentGewaehlt(daten: daten, dateiName: DokumentGewaehlt.name("Foto", typ: typ)))
    }

    private func uebernimmDatei(_ ergebnis: Result<URL, any Error>) {
        guard case .success(let adresse) = ergebnis else { return }
        let freigegeben = adresse.startAccessingSecurityScopedResource()
        defer {
            if freigegeben { adresse.stopAccessingSecurityScopedResource() }
        }
        if let groesse = try? adresse.resourceValues(forKeys: [.fileSizeKey]).fileSize, groesse > DokumenteRegel.hoechstBytes {
            satz = "Die Datei ist zu groß. Erlaubt sind höchstens 20 MB."
            return
        }
        guard let daten = try? Data(contentsOf: adresse) else {
            satz = "Die Datei ließ sich nicht lesen."
            return
        }
        setze(DokumentGewaehlt(daten: daten, dateiName: adresse.lastPathComponent))
    }

    // MARK: Hochladen

    private func hochladen() {
        nameAktiv = false
        guard let datei else { return }
        let dokument = DokumentHochladen(datei: datei.daten, dateiName: datei.dateiName, vorschau: datei.vorschau,
                                         name: name, art: art, buchung: buchung, kennung: kennung)
        arbeitet = true
        satz = nil
        Task {
            let eintrag = await zustand.hochladen(dokument)
            arbeitet = false
            if eintrag != nil {
                hochgeladen += 1
                schliessen()
            } else {
                satz = zustand.hinweis ?? "Das hat nicht geklappt."
                zustand.hinweis = nil
            }
        }
    }
}

// MARK: - Bausteine des Blatts

/// Ein Weg zur Datei: Symbol-Feld des Bereichs und ein Wort, auf der zarten Farbe (nie weiß).
struct DokumentWegKnopf: View {
    let symbol: String
    let wort: String
    let aktion: @MainActor () -> Void

    var body: some View {
        Button(action: aktion) {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                SymbolFeld(symbol: symbol, bereich: .gold)
                Text(wort)
                    .schrift(.kopf, schrumpft: 0.8)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
            }
            .padding(Abstand.s12)
            .frame(maxWidth: .infinity, minHeight: Mass.zusatzBox, alignment: .topLeading)
            .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.zusatzBox, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Ecke.zusatzBox, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(wort)
    }
}

/// Die gewählte Datei: Vorschau, Dateiname, Typ und Größe.
struct DokumentGewaehltZeile: View {
    let datei: DokumentGewaehlt

    var body: some View {
        HStack(spacing: Abstand.s12) {
            Group {
                if let vorschau = datei.vorschau, let bild = UIImage(data: vorschau) {
                    Image(uiImage: bild)
                        .resizable()
                        .scaledToFill()
                } else {
                    Image(systemName: "doc")
                        .schrift(.kopf)
                        .foregroundStyle(rgb(FesteFarbe.weiss).farbe)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(BereichFarbe.gold.symbolFeld.farbe)
                }
            }
            .frame(width: DokumentVorschauFeld.kante, height: DokumentVorschauFeld.kante)
            .clipShape(RoundedRectangle(cornerRadius: Ecke.symbolFeld, style: .continuous))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(datei.dateiName)
                    .schrift(.text)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(unterzeile)
                    .schrift(.neben)
                    .lineLimit(1)
            }
            .foregroundStyle(Farbe.text.wert)
            Spacer(minLength: 0)
        }
        .padding(Abstand.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BereichFarbe.gold.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var unterzeile: String {
        let typ = DokumenteRegel.typ(datei.daten).map { $0 == "jpeg" ? "JPG" : $0.uppercased() } ?? ""
        return [typ, DokumenteRegel.groesseText(datei.daten.count)].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

#if canImport(VisionKit)
/// Apples Dokument-Kamera (VisionKit): mehrere Seiten scannen, zurück kommen die Bilder der Seiten.
struct DokumentScanner: UIViewControllerRepresentable {
    let fertig: @MainActor ([UIImage]) -> Void
    let abbrechen: @MainActor () -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let kamera = VNDocumentCameraViewController()
        kamera.delegate = context.coordinator
        return kamera
    }

    func updateUIViewController(_ kamera: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> DokumentScannerHelfer {
        DokumentScannerHelfer(fertig: fertig, abbrechen: abbrechen)
    }
}

/// Nimmt die Antworten der Dokument-Kamera entgegen.
@MainActor
final class DokumentScannerHelfer: NSObject, @preconcurrency VNDocumentCameraViewControllerDelegate {
    let fertig: @MainActor ([UIImage]) -> Void
    let abbrechen: @MainActor () -> Void

    init(fertig: @escaping @MainActor ([UIImage]) -> Void, abbrechen: @escaping @MainActor () -> Void) {
        self.fertig = fertig
        self.abbrechen = abbrechen
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
        let bilder = (0..<scan.pageCount).map { scan.imageOfPage(at: $0) }
        fertig(bilder)
    }

    func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
        abbrechen()
    }

    func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error) {
        abbrechen()
    }
}
#endif
