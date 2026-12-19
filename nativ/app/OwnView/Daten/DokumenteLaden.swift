import Foundation
import Observation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// Auftrag D4: das Laden der Seite Dokumente. Zwei Quellen:
// - `DokumenteNetz`: der Server über die Sitzung (nur `Authorization: Bearer` und `X-Zeitzone`, 401 → Anmelde-Seite),
// - `DokumenteBeispiel`: die erfundene Welt Sonnenkorn aus `beispiele/dokumente__*.json` (Katalog, Vorführung, Tests);
//   Hochladen, Ändern und Löschen wirken dort nur in diesem Lauf.
// `DokumenteZustand` hält, was die Seite zeigt: Filter, Liste, Rückgängig nach dem Löschen (5 s, VORGABE §9 / E6).

// MARK: - Fehler

/// Was beim Laden oder Ändern schiefgehen kann, mit dem ruhigen Satz der Seite.
enum DokumenteFehler: Error, Equatable, Sendable {
    /// Keine Antwort: der letzte Stand bleibt.
    case keinNetz
    /// 401: die Anmelde-Seite liegt schon über der App.
    case abgelaufen
    /// 403: kein Recht auf Geld in dieser Firma, oder über die Holding nur lesen (Satz vom Server).
    case gesperrt(String)
    /// 400, 404, 413, 415, 503 … mit dem Satz des Servers.
    case abgelehnt(status: Int, satz: String)
    /// Die Antwort passt nicht zum Vertrag.
    case unlesbar

    var text: String {
        switch self {
        case .keinNetz: return "Keine Verbindung. Prüfe dein Netz und versuch es noch einmal."
        case .abgelaufen: return "Deine Anmeldung ist abgelaufen. Bitte melde dich wieder an."
        case .gesperrt(let satz): return satz
        case .abgelehnt(_, let satz): return satz
        case .unlesbar: return "Das hat nicht geklappt."
        }
    }

    /// Fehler-Antwort des Servers `{error, feld?, grund?}` als Fehler.
    static func aus(status: Int, daten: Data) -> DokumenteFehler {
        let objekt = (try? JSONSerialization.jsonObject(with: daten)) as? [String: Any]
        let satz = (objekt?["error"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? "Das hat nicht geklappt."
        if status == 401 { return .abgelaufen }
        if status == 403 { return .gesperrt(satz) }
        return .abgelehnt(status: status, satz: satz)
    }
}

// MARK: - Quellen

@MainActor
protocol DokumenteQuelle: AnyObject {
    /// Sofort da (Beispiel-Welt)? Dann zeigt die Seite schon beim ersten Bild alles.
    func sofort(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) -> DokumenteAnsicht?
    func sofortVorschau(firma: String, kennung: String) -> Data?

    func liste(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) async throws -> DokumenteAnsicht
    func hochladen(firma: String, _ dokument: DokumentHochladen) async throws -> DokumentEintrag
    func aendern(firma: String, kennung: String, _ aenderung: DokumentAenderung) async throws -> DokumentAntwort
    func datei(firma: String, kennung: String) async throws -> Data
    /// nil: es gibt kein Vorschaubild (404 `keine-vorschau`).
    func vorschau(firma: String, kennung: String) async throws -> Data?
}

/// Der Server über die Sitzung.
@MainActor
final class DokumenteNetz: DokumenteQuelle {
    let sitzung: SitzungsZustand

    init(sitzung: SitzungsZustand) {
        self.sitzung = sitzung
    }

    func sofort(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) -> DokumenteAnsicht? { nil }
    func sofortVorschau(firma: String, kennung: String) -> Data? { nil }

    func liste(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) async throws -> DokumenteAnsicht {
        let antwort = try await sende(sitzung.anfrage(DokumenteWeg.liste(firma: firma, art: art, zeitraum: zeitraum)))
        return try lies(DokumenteAnsicht.self, antwort)
    }

    func hochladen(firma: String, _ dokument: DokumentHochladen) async throws -> DokumentEintrag {
        guard var anfrage = sitzung.anfrage(DokumenteWeg.basis(firma)) else { return try abgelaufen() }
        let grenze = "ownview-" + UUID().uuidString.lowercased()
        anfrage.httpMethod = "POST"
        anfrage.setValue(DokumentHochladen.inhaltsArt(grenze: grenze), forHTTPHeaderField: "Content-Type")
        anfrage.httpBody = dokument.koerper(grenze: grenze)
        anfrage.timeoutInterval = 120
        return try lies(DokumentAntwort.self, try await sende(anfrage)).dokument
    }

    func aendern(firma: String, kennung: String, _ aenderung: DokumentAenderung) async throws -> DokumentAntwort {
        let antwort = try await sende(sitzung.anfrage(DokumenteWeg.aktion(firma: firma, kennung: kennung), inhalt: aenderung))
        return try lies(DokumentAntwort.self, antwort)
    }

    func datei(firma: String, kennung: String) async throws -> Data {
        guard var anfrage = sitzung.anfrage(DokumenteWeg.datei(firma: firma, kennung: kennung)) else { return try abgelaufen() }
        anfrage.timeoutInterval = 120
        return try await sende(anfrage).daten
    }

    func vorschau(firma: String, kennung: String) async throws -> Data? {
        guard let anfrage = sitzung.anfrage(DokumenteWeg.vorschau(firma: firma, kennung: kennung)) else { return try abgelaufen() }
        let antwort = try await schicke(anfrage)
        if antwort.status == 404 { return nil }
        guard antwort.ok else { throw DokumenteFehler.aus(status: antwort.status, daten: antwort.daten) }
        return antwort.daten
    }

    // MARK: Hilfen

    private func abgelaufen<T>() throws -> T {
        sitzung.abgelaufen()
        throw DokumenteFehler.abgelaufen
    }

    private func schicke(_ anfrage: URLRequest) async throws -> ServerAntwort {
        let antwort: ServerAntwort
        do {
            antwort = try await sitzung.dienst.schicke(anfrage)
        } catch {
            throw DokumenteFehler.keinNetz
        }
        if antwort.status == 401 {
            sitzung.abgelaufen()
            throw DokumenteFehler.abgelaufen
        }
        return antwort
    }

    private func sende(_ anfrage: URLRequest?) async throws -> ServerAntwort {
        guard let anfrage else { return try abgelaufen() }
        let antwort = try await schicke(anfrage)
        guard antwort.ok else { throw DokumenteFehler.aus(status: antwort.status, daten: antwort.daten) }
        return antwort
    }

    private func lies<T: Decodable>(_ typ: T.Type, _ antwort: ServerAntwort) throws -> T {
        do {
            return try JSONDecoder().decode(typ, from: antwort.daten)
        } catch {
            throw DokumenteFehler.unlesbar
        }
    }
}

/// Die erfundene Welt Sonnenkorn: die Bäckerei hat drei Dokumente (Rechnung Mehl an der Buchung Mehl, Mietvertrag Filiale,
/// Beleg Bürobedarf ohne Buchung), die anderen Firmen keines; das Café am Markt (Mitglied ohne Geld-Recht) ist gesperrt.
@MainActor
final class DokumenteBeispiel: DokumenteQuelle {
    static let gesperrtSatz = "Dokumente gibt es nur mit dem Recht auf Geld in dieser Firma."
    static let nurLesenSatz = "Über die Holding kannst du Dokumente nur ansehen."

    let firmen: FirmenDatei
    /// Alle Dokumente je Firma (ohne Filter), wie sie in diesem Lauf sind.
    private var stand: [String: DokumenteAnsicht] = [:]
    /// Gelöschte Dokumente je Kennung (zum Wiederherstellen).
    private var geloescht: [String: (firma: String, eintrag: DokumentEintrag, stelle: Int)] = [:]
    /// Dateien, die in diesem Lauf hochgeladen wurden.
    private var dateien: [String: Data] = [:]
    private var vorschauen: [String: Data] = [:]

    init(firmen: FirmenDatei = BeispielDaten.firmen()) {
        self.firmen = firmen
    }

    /// Welche Beispiel-Datei zur Firma gehört: nach ihrer Geld-Datei (voll → dokumente__voll, ohne Geld-Recht → gesperrt).
    static func dateiName(geld: String?) -> String? {
        switch geld {
        case "geld__voll": return "dokumente__voll"
        case "geld__ohne_geld": return nil
        default: return "dokumente__leer"
        }
    }

    private func firma(_ kennung: String) -> FirmaAnsicht? { firmen.firmen.first { $0.kennung == kennung } }

    private func alle(_ firma: String) throws -> DokumenteAnsicht {
        if let gemerkt = stand[firma] { return gemerkt }
        guard let name = Self.dateiName(geld: self.firma(firma)?.daten?.geld) else { throw DokumenteFehler.gesperrt(Self.gesperrtSatz) }
        let geladen = BeispielDaten.ansicht(DokumenteAnsicht.self, name, sonst: DokumenteAnsicht.laedt)
        let ganz = DokumenteRechnung.ansicht(geladen, art: .alle, zeitraum: .alle)
        stand[firma] = ganz
        return ganz
    }

    private func darfSchreiben(_ firma: String) throws {
        _ = try alle(firma)
        if self.firma(firma)?.nurLesen == true { throw DokumenteFehler.gesperrt(Self.nurLesenSatz) }
    }

    func sofort(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) -> DokumenteAnsicht? {
        guard let ganz = try? alle(firma) else { return nil }
        return DokumenteRechnung.ansicht(ganz, art: art, zeitraum: zeitraum)
    }

    func sofortVorschau(firma: String, kennung: String) -> Data? {
        if let gemerkt = vorschauen[kennung] { return gemerkt }
        guard let eintrag = (try? alle(firma))?.dokumente.first(where: { $0.kennung == kennung }), eintrag.vorschau,
              let datei = try? sofortDatei(firma: firma, kennung: kennung),
              let vorschau = DokumentBilder.vorschau(aus: datei) else { return nil }
        vorschauen[kennung] = vorschau
        return vorschau
    }

    func liste(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) async throws -> DokumenteAnsicht {
        DokumenteRechnung.ansicht(try alle(firma), art: art, zeitraum: zeitraum)
    }

    func hochladen(firma: String, _ dokument: DokumentHochladen) async throws -> DokumentEintrag {
        try darfSchreiben(firma)
        if let fehler = DokumenteRegel.pruefe(dokument.datei) {
            throw DokumenteFehler.abgelehnt(status: dokument.datei.count > DokumenteRegel.hoechstBytes ? 413 : 415, satz: fehler)
        }
        var ganz = try alle(firma)
        // Dieselbe Kennung noch einmal (Wiederholung nach Netzfehler): dieselbe Antwort, nichts doppelt.
        if let schon = ganz.dokumente.first(where: { $0.kennung == "dok-" + dokument.kennung }) { return schon }
        let eintrag = DokumenteRechnung.neuerEintrag(dokument, heute: ganz.heute, buchungen: ganz.buchungen)
        ganz.dokumente.insert(eintrag, at: 0)
        stand[firma] = DokumenteRechnung.ansicht(ganz, art: .alle, zeitraum: .alle)
        dateien[eintrag.kennung] = dokument.datei
        if let vorschau = dokument.vorschau { vorschauen[eintrag.kennung] = vorschau }
        return eintrag
    }

    func aendern(firma: String, kennung: String, _ aenderung: DokumentAenderung) async throws -> DokumentAntwort {
        try darfSchreiben(firma)
        var ganz = try alle(firma)
        switch aenderung {
        case .wiederherstellen:
            guard let weg = geloescht.removeValue(forKey: kennung), weg.firma == firma else {
                throw DokumenteFehler.abgelehnt(status: 404, satz: "Dieses Dokument gibt es nicht mehr.")
            }
            ganz.dokumente.insert(weg.eintrag, at: min(weg.stelle, ganz.dokumente.count))
            stand[firma] = DokumenteRechnung.ansicht(ganz, art: .alle, zeitraum: .alle)
            return DokumentAntwort(dokument: weg.eintrag, aktion: "wiederherstellen", rueckgaengigBis: nil)
        case .loeschen:
            guard let stelle = ganz.dokumente.firstIndex(where: { $0.kennung == kennung }) else {
                throw DokumenteFehler.abgelehnt(status: 404, satz: "Dieses Dokument gibt es nicht.")
            }
            let eintrag = ganz.dokumente.remove(at: stelle)
            geloescht[kennung] = (firma, eintrag, stelle)
            stand[firma] = DokumenteRechnung.ansicht(ganz, art: .alle, zeitraum: .alle)
            let bis = (Date().timeIntervalSince1970 + DokumenteRegel.rueckgaengigSekunden) * 1000
            return DokumentAntwort(dokument: eintrag, aktion: "loeschen", rueckgaengigBis: bis)
        case .name, .art, .buchung:
            guard let stelle = ganz.dokumente.firstIndex(where: { $0.kennung == kennung }) else {
                throw DokumenteFehler.abgelehnt(status: 404, satz: "Dieses Dokument gibt es nicht.")
            }
            if case .buchung(let wert?) = aenderung, !ganz.buchungen.contains(where: { $0.kennung == wert }) {
                throw DokumenteFehler.abgelehnt(status: 400, satz: "buchung: diese Buchung gibt es in der Firma nicht.")
            }
            let neu = DokumenteRechnung.geaendert(ganz.dokumente[stelle], aenderung, buchungen: ganz.buchungen)
            ganz.dokumente[stelle] = neu
            stand[firma] = DokumenteRechnung.ansicht(ganz, art: .alle, zeitraum: .alle)
            return DokumentAntwort(dokument: neu, aktion: "aendern", rueckgaengigBis: nil)
        }
    }

    func datei(firma: String, kennung: String) async throws -> Data { try sofortDatei(firma: firma, kennung: kennung) }

    func vorschau(firma: String, kennung: String) async throws -> Data? { sofortVorschau(firma: firma, kennung: kennung) }

    /// Die Datei sofort: hochgeladen in diesem Lauf, sonst eine erfundene Datei zur Art.
    func sofortDatei(firma: String, kennung: String) throws -> Data {
        if let hochgeladen = dateien[kennung] { return hochgeladen }
        guard let eintrag = try alle(firma).dokumente.first(where: { $0.kennung == kennung }) else {
            throw DokumenteFehler.abgelehnt(status: 404, satz: "Dieses Dokument gibt es nicht.")
        }
        let datei = Self.erfunden(eintrag)
        dateien[kennung] = datei
        return datei
    }

    /// Erfundene Inhalte zu den Dokumenten der Beispiel-Welt.
    static func erfunden(_ eintrag: DokumentEintrag) -> Data {
        switch eintrag.dokumentArt {
        case .rechnung:
            return DokumentBilder.beispielPDF(titel: "Rechnung", zeilen: [
                "Mühle Beispiel GmbH", "Rechnung Nr. 2026-118 · 4. Dez. 2026", "Weizenmehl Type 700, 500 kg   260,00 €",
                "Roggenmehl Type 960, 100 kg   50,00 €", "Summe   310,00 €",
            ])
        case .vertrag:
            return DokumentBilder.beispielPDF(titel: "Mietvertrag", zeilen: [
                "Filiale Hauptplatz 3", "Beginn 1. Jänner 2027", "Miete je Monat   1.450,00 €", "Kaution   4.350,00 €",
            ])
        case .beleg:
            return DokumentBilder.beispielBeleg(titel: "BÜRO BEISPIEL", zeilen: [
                "Druckerpapier       8,90", "Ordner 3 Stk.       7,50", "Kugelschreiber      3,00", "------------------------",
                "SUMME EUR          19,40",
            ])
        case .sonstiges:
            return DokumentBilder.beispielPDF(titel: eintrag.name, zeilen: [])
        }
    }
}

// MARK: - Der Zustand der Seite

/// Ein gelöschtes Dokument, das noch zurückgeholt werden kann.
struct DokumentGeloescht: Equatable, Sendable {
    var eintrag: DokumentEintrag
    var bis: Date
}

@MainActor
@Observable
final class DokumenteZustand {
    let firma: String
    let quelle: any DokumenteQuelle
    private(set) var art: DokumentFilterArt
    private(set) var zeitraum: DokumentZeitraum
    private(set) var ansicht: DokumenteAnsicht
    /// 403 beim Laden: die Seite zeigt nur diesen Satz.
    private(set) var gesperrt: String?
    /// Ruhiger Satz nach einem Fehler (kein Netz, abgelehnt); der letzte Stand bleibt.
    var hinweis: String?
    private(set) var laedt = false
    /// Nach dem Löschen: „Rückgängig“ bis `bis`.
    private(set) var geloescht: DokumentGeloescht?
    /// Geladene Vorschaubilder je Kennung (leere Daten: es gibt keines).
    private(set) var vorschauen: [String: Data] = [:]
    var uhr: @MainActor () -> Date = { Date() }

    init(firma: String, quelle: any DokumenteQuelle, art: DokumentFilterArt = .alle, zeitraum: DokumentZeitraum = .alle) {
        self.firma = firma
        self.quelle = quelle
        self.art = art
        self.zeitraum = zeitraum
        ansicht = quelle.sofort(firma: firma, art: art, zeitraum: zeitraum) ?? .laedt
        if !ansicht.istGeladen, quelle is DokumenteBeispiel, quelle.sofort(firma: firma, art: .alle, zeitraum: .alle) == nil {
            gesperrt = DokumenteBeispiel.gesperrtSatz
        }
    }

    /// Die Quelle zur App: über die Sitzung, oder die Beispiel-Welt (Vorführung, Katalog).
    static func quelle(fuer abruf: any AbrufQuelle) -> any DokumenteQuelle {
        if let netz = abruf as? AbrufNetz { return DokumenteNetz(sitzung: netz.sitzung) }
        if let beispiele = abruf as? AbrufBeispiele { return DokumenteBeispiel(firmen: beispiele.datei) }
        return DokumenteBeispiel()
    }

    /// Die Firma hat noch kein Dokument (leere Hauptbox).
    var istLeer: Bool { ansicht.istGeladen && ansicht.leer }

    /// Die Wahl der Art in der Filterzeile.
    var artWahl: [DokumentFilterArt] { DokumentFilterArt.angeboten(ansicht, gewaehlt: art) }

    /// Die Dokumente, die an einer Buchung hängen (Büroklammer in Transaktionen, Auftrag D4B), in der Reihenfolge der Antwort.
    func dokumente(zuBuchung kennung: String) -> [DokumentEintrag] {
        ansicht.dokumente.filter { $0.buchung?.kennung == kennung }
    }

    func laden() async {
        laedt = true
        defer { laedt = false }
        do {
            ansicht = try await quelle.liste(firma: firma, art: art, zeitraum: zeitraum)
            gesperrt = nil
            hinweis = nil
        } catch let fehler as DokumenteFehler {
            if case .gesperrt(let satz) = fehler { gesperrt = satz } else if fehler != .abgelaufen { hinweis = fehler.text }
        } catch {
            hinweis = DokumenteFehler.unlesbar.text
        }
    }

    func waehle(art neu: DokumentFilterArt) async {
        guard neu != art else { return }
        art = neu
        if let sofort = quelle.sofort(firma: firma, art: art, zeitraum: zeitraum) { ansicht = sofort } else { await laden() }
    }

    func waehle(zeitraum neu: DokumentZeitraum) async {
        guard neu != zeitraum else { return }
        zeitraum = neu
        if let sofort = quelle.sofort(firma: firma, art: art, zeitraum: zeitraum) { ansicht = sofort } else { await laden() }
    }

    /// Lädt ein Dokument hoch und danach die Seite neu. nil: es ging nicht (`hinweis` sagt warum).
    @discardableResult
    func hochladen(_ dokument: DokumentHochladen) async -> DokumentEintrag? {
        if let satz = DokumenteRegel.pruefe(dokument.datei) {
            hinweis = satz
            return nil
        }
        do {
            let eintrag = try await quelle.hochladen(firma: firma, dokument)
            if let vorschau = dokument.vorschau { vorschauen[eintrag.kennung] = vorschau }
            await laden()
            return eintrag
        } catch {
            melde(error)
            return nil
        }
    }

    /// Name, Art oder Buchung ändern. nil: es ging nicht.
    @discardableResult
    func aendern(_ eintrag: DokumentEintrag, _ aenderung: DokumentAenderung) async -> DokumentEintrag? {
        do {
            let antwort = try await quelle.aendern(firma: firma, kennung: eintrag.kennung, aenderung)
            if let stelle = ansicht.dokumente.firstIndex(where: { $0.kennung == eintrag.kennung }) {
                ansicht.dokumente[stelle] = antwort.dokument
            }
            await laden()
            return antwort.dokument
        } catch {
            melde(error)
            return nil
        }
    }

    /// Löschen: sofort weg, 5 s „Rückgängig“ (Löschregel E6).
    @discardableResult
    func loeschen(_ eintrag: DokumentEintrag) async -> Bool {
        do {
            let antwort = try await quelle.aendern(firma: firma, kennung: eintrag.kennung, .loeschen)
            let bis = antwort.rueckgaengigBis.map { Date(timeIntervalSince1970: $0 / 1000) }
                ?? uhr().addingTimeInterval(DokumenteRegel.rueckgaengigSekunden)
            geloescht = DokumentGeloescht(eintrag: eintrag, bis: bis)
            ansicht.dokumente.removeAll { $0.kennung == eintrag.kennung }
            await laden()
            return true
        } catch {
            melde(error)
            return false
        }
    }

    /// Holt das zuletzt gelöschte Dokument zurück (nur innerhalb der 5 s).
    func rueckgaengig() async {
        guard let weg = geloescht else { return }
        geloescht = nil
        guard weg.bis > uhr() else {
            hinweis = "Zu spät: das Dokument ist schon gelöscht."
            return
        }
        do {
            _ = try await quelle.aendern(firma: firma, kennung: weg.eintrag.kennung, .wiederherstellen)
            await laden()
        } catch {
            melde(error)
        }
    }

    /// Nach Ablauf der 5 s: „Rückgängig“ ausblenden.
    func rueckgaengigVorbei() {
        if let weg = geloescht, weg.bis <= uhr() { geloescht = nil }
    }

    func datei(_ eintrag: DokumentEintrag) async -> Data? {
        do {
            return try await quelle.datei(firma: firma, kennung: eintrag.kennung)
        } catch {
            melde(error)
            return nil
        }
    }

    /// Das Vorschaubild sofort (schon geladen oder aus der Beispiel-Welt).
    func vorschauSofort(_ eintrag: DokumentEintrag) -> Data? {
        if let gemerkt = vorschauen[eintrag.kennung] { return gemerkt.isEmpty ? nil : gemerkt }
        guard eintrag.vorschau, let sofort = quelle.sofortVorschau(firma: firma, kennung: eintrag.kennung) else { return nil }
        return sofort
    }

    /// Lädt das Vorschaubild einmal (Fehler sind still: dann bleibt das Symbol der Art).
    func ladeVorschau(_ eintrag: DokumentEintrag) async {
        guard eintrag.vorschau, vorschauen[eintrag.kennung] == nil else { return }
        let daten = (try? await quelle.vorschau(firma: firma, kennung: eintrag.kennung)) ?? nil
        vorschauen[eintrag.kennung] = daten ?? Data()
    }

    private func melde(_ fehler: any Error) {
        let fehler = fehler as? DokumenteFehler ?? .unlesbar
        if fehler != .abgelaufen { hinweis = fehler.text }
    }
}
