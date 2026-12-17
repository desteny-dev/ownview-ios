import Foundation
import Observation

/// Die vier Bereiche der Tab-Leiste. (Die Farbe des aktiven Tabs steht in `Geruest/TabFarbe.swift`.)
enum Bereich: String, CaseIterable, Hashable, Sendable {
    case start, kalender, ziele, geld

    var name: String {
        switch self {
        case .start: return "Start"
        case .kalender: return "Kalender"
        case .ziele: return "Ziele"
        case .geld: return "Geld"
        }
    }

    var symbol: String {
        switch self {
        case .start: return "house"
        case .kalender: return "calendar"
        case .ziele: return "flag"
        case .geld: return "wallet.bifold"
        }
    }
}

/// Seiten, die von rechts hereinkommen (in N1 noch leer, nur mit Titel).
enum Unterseite: String, Hashable, Sendable {
    case verlauf, team, firmenSeite, neueFirma, termin

    var titel: String {
        switch self {
        case .verlauf: return "Verlauf"
        case .team: return "Team"
        case .firmenSeite: return "Firmen-Seite"
        case .neueFirma: return "Firma hinzufügen"
        case .termin: return "Termin"
        }
    }
}

/// Blätter von unten.
enum Blatt: String, Identifiable, Sendable {
    case konto, neu, firmen

    var id: String { rawValue }
}

/// Alles, was die Oberfläche gerade zeigt. Der Seiten-Katalog baut sich je Eintrag einen eigenen Zustand.
///
/// Auftrag N7, Netz und Speicher: Die Seiten lesen `start`, `kalender`, `ziele`, `geld`, `team` wie bisher. Dahinter steht je
/// Firma ein Speicher für alle Tabs (`SpeicherFirma`), gefüllt aus einer Quelle (`AbrufNetz` oder `AbrufBeispiele`):
/// - Abruf beim Start, alle 15 s, solange die App vorne ist (`abrufTakt`, gestartet in `Einstieg`), und nach jeder Aktion
///   genau die Ansichten aus `geaendert` (`aktion`). Ein Tab-Wechsel ruft nichts ab.
/// - Vor der ersten Antwort zeigen die Seiten „lädt“ (alles unbekannt, graue Platzhalter); unbekannt wird nie leer.
/// - Der letzte Stand bleibt auf dem Gerät (`SpeicherAblage`) und steht beim nächsten Öffnen sofort da. Ohne Netz bleibt er
///   stehen, `keineVerbindung` zeigt ruhig „Keine Verbindung“.
/// - Ein Firmenwechsel zeigt sofort den gespeicherten Stand dieser Firma, dann kommt der neue.
@MainActor
@Observable
final class AppZustand {
    /// So oft holt die App alles neu, solange sie vorne ist.
    static let taktSekunden: Double = 15

    private(set) var firmen: FirmenDatei

    var tab: Bereich = .start
    /// Die aktive Firma. Ein Wechsel zeigt ihren gespeicherten Stand und holt den neuen.
    var firmaKennung: String {
        didSet {
            if firmaKennung != oldValue {
                firmaGewechselt()
            }
        }
    }

    var start: StartAnsicht = .laedt
    var kalender: KalenderAnsicht = .laedt
    var ziele: ZieleAnsicht = .laedt
    var geld: GeldAnsicht = .laedt
    var team: TeamAnsicht = .laedt
    /// Der Server war nicht erreichbar: der letzte Stand bleibt, unter dem Kopf steht „Keine Verbindung“.
    var keineVerbindung = false

    /// Zeitraum der Pille auf Geld. Ein Wechsel holt diesen Zeitraum.
    var zeitraum: Zeitraum = .monat {
        didSet {
            if zeitraum != oldValue {
                wunschGeaendert(.geld)
            }
        }
    }
    /// Pille auf Kalender (Woche, Monat oder Jahr). Ein Wechsel rechnet den Start neu und lädt den Zeitraum.
    var kalenderZeitraum: Zeitraum = .monat {
        didSet {
            if kalenderZeitraum != oldValue {
                kalenderWechsle(von: oldValue)
            }
        }
    }
    /// Erster Tag des gezeigten Kalender-Zeitraums; nil = der Zeitraum um „heute“ (so liefert ihn die Beispiel-Datei).
    var kalenderStart: Kalendertag?
    /// Im Monats-Raster gewählter Tag („JJJJ-MM-TT“); leer = heute, sonst der Erste.
    var kalenderTag = ""
    /// Der Termin, den die Seite „Termin“ zeigt (Tag und Kennung aus der Kalender-Antwort).
    var terminDatum = ""
    var terminKennung = ""
    /// Kalender: Liste statt Raster.
    var kalenderListe = false
    /// Ziele: Kalender statt Liste.
    var zieleKalender = false
    /// Ziele: gewählter Personen-Filter (nil = „Alle“). Ein Wechsel holt die Ziele dieser Person.
    var zielePerson: String? {
        didSet {
            if zielePerson != oldValue {
                wunschGeaendert(.ziele)
            }
        }
    }

    var blatt: Blatt?
    /// Breite des Fensters (für die Länge des Firmen-Namens im Kopf). 0 = noch nicht gemessen (gilt als schmal).
    var breite: CGFloat = 0

    var pfadStart: [Unterseite] = []
    var pfadKalender: [Unterseite] = []
    var pfadZiele: [Unterseite] = []
    var pfadGeld: [Unterseite] = []

    // MARK: - Speicher und Quelle (nicht beobachtet: die Seiten sehen nur, was oben steht)

    @ObservationIgnored let quelle: any AbrufQuelle
    @ObservationIgnored let ablage: (any SpeicherAblage)?
    /// Je Firma ein Speicher für alle Tabs.
    @ObservationIgnored private var speicher: [String: SpeicherFirma] = [:]
    /// Je Anfrage die Nummer des letzten Abrufs: eine ältere Antwort überschreibt nie eine neuere.
    @ObservationIgnored private var nummer: [AbrufAnfrage: Int] = [:]
    /// Abrufe, die gerade laufen (Firmenwechsel, Pillen, Filter).
    @ObservationIgnored private var laufend: [UUID: Task<Void, Never>] = [:]
    /// Beim Zurücksetzen nach einem Firmenwechsel: Einstellungen setzen, ohne einzeln abzurufen.
    @ObservationIgnored private var still = false
    /// Abgelöst durch einen frischen Zustand (Abmelden, anderes Konto): schreibt nichts mehr.
    @ObservationIgnored private var abgeloest = false
    /// Warten im Takt (Tests stellen es).
    @ObservationIgnored var schlafen: @Sendable (Double) async throws -> Void = { sekunden in
        try await Task.sleep(nanoseconds: UInt64(sekunden * 1_000_000_000))
    }

    /// Ohne Angabe: die Beispiel-Dateien (Vorführung, Katalog, Tests), sofort da. In der App: `AbrufNetz` und die Ablage.
    init(quelle: any AbrufQuelle = AbrufBeispiele(), ablage: (any SpeicherAblage)? = nil) {
        self.quelle = quelle
        self.ablage = ablage
        let gemerkt = ablage?.lies(SpeicherName.firmen).flatMap { try? JSONDecoder().decode(FirmenDatei.self, from: $0) }
        let liste = quelle.sofortFirmen() ?? gemerkt
            ?? FirmenDatei(nutzer: NutzerAnsicht(name: "", kuerzel: ""), gewaehlt: nil, firmen: [])
        firmen = liste
        firmaKennung = liste.gewaehlt ?? liste.firmen.first?.kennung ?? ""
        zeigeAlles()
        if quelle.liefertSofort {
            holeAlles()
        }
    }

    /// Ein frischer Zustand derselben Art ohne den Stand des alten Kontos (Abmelden, Konto gelöscht, anderes Konto):
    /// die Ablage wird geleert, dieser Zustand schreibt danach nichts mehr.
    func frisch() -> AppZustand {
        abgeloest = true
        for aufgabe in laufend.values {
            aufgabe.cancel()
        }
        ablage?.leeren()
        return AppZustand(quelle: quelle, ablage: ablage)
    }

    /// Die aktive Firma (oder nil, wenn es keine gibt).
    var firma: FirmaAnsicht? {
        firmen.firmen.first { $0.kennung == firmaKennung } ?? firmen.firmen.first
    }

    /// Öffnet eine Seite von rechts im aktiven Tab.
    func oeffne(_ seite: Unterseite) {
        switch tab {
        case .start: pfadStart.append(seite)
        case .kalender: pfadKalender.append(seite)
        case .ziele: pfadZiele.append(seite)
        case .geld: pfadGeld.append(seite)
        }
    }

    // MARK: - Kalender

    /// Lädt den Kalender der aktiven Firma für den gewählten Zeitraum und Start.
    func ladeKalender() {
        wunschGeaendert(.kalender)
    }

    /// Der Start, der gerade gezeigt wird (gewählt oder von der Antwort geliefert).
    private var kalenderGezeigterStart: Kalendertag? {
        kalenderStart ?? Kalendertag(text: kalender.start)
    }

    private func kalenderWechsle(von alt: Zeitraum) {
        guard let start = kalenderGezeigterStart, let heute = Kalendertag(text: kalender.heute) else {
            // Noch nichts da: den Zeitraum um „heute“ holen.
            kalenderTag = ""
            ladeKalender()
            return
        }
        kalenderStart = KalenderRechnung.wechsle(von: alt, start: start, heute: heute, zu: kalenderZeitraum)
        kalenderTag = ""
        ladeKalender()
    }

    /// Pfeile im Kalender: `schritte` Zeiträume vor (1) oder zurück (-1).
    func kalenderBlaettere(_ schritte: Int) {
        guard let start = kalenderGezeigterStart else {
            return
        }
        kalenderStart = KalenderRechnung.verschiebe(start, zeitraum: kalenderZeitraum, um: schritte)
        kalenderTag = ""
        ladeKalender()
    }

    /// Aus dem Jahr in einen Monat (Tipp auf eine Monats-Kachel).
    func kalenderZeige(_ zeitraum: Zeitraum, start: Kalendertag) {
        kalenderZeitraum = zeitraum
        kalenderStart = start
        kalenderTag = ""
        ladeKalender()
    }

    /// Öffnet die Seite „Termin“ (von rechts) für einen Termin der Kalender-Antwort.
    func oeffneTermin(datum: String, kennung: String) {
        terminDatum = datum
        terminKennung = kennung
        oeffne(.termin)
    }

    // MARK: - Abruf

    /// Die Ansicht, die die Seite der Art gerade zeigen will: aktive Firma, gewählte Pillen und Filter.
    /// Standard-Einstellungen stehen nicht in der Anfrage (so liefert der Server ohne Einstellung).
    func wunsch(_ art: AbrufArt) -> AbrufAnfrage {
        var werte: [String: String] = [:]
        switch art {
        case .start, .team:
            break
        case .kalender:
            if kalenderZeitraum != .monat || kalenderStart != nil {
                werte["zeitraum"] = kalenderZeitraum.rawValue
                if let kalenderStart {
                    werte["start"] = kalenderStart.text
                }
            }
        case .ziele:
            if let zielePerson {
                werte["person"] = zielePerson
            }
        case .geld:
            if zeitraum != .monat {
                werte["zeitraum"] = zeitraum.rawValue
            }
        }
        return AbrufAnfrage(firma: firmaKennung, art: art, werte: werte)
    }

    /// Holt alles neu: die Firmen-Liste und die fünf Ansichten der aktiven Firma (beim Start, im Takt, beim Zurückkommen).
    func aktualisieren() async {
        guard !abgeloest else { return }
        if quelle.liefertSofort {
            holeAlles()
            return
        }
        let liste: FirmenDatei
        do {
            let (neu, roh) = try await quelle.firmen()
            guard !abgeloest else { return }
            verbunden()
            if !roh.isEmpty {
                ablage?.schreibe(SpeicherName.firmen, roh)
            }
            liste = neu
        } catch {
            fehler(error)
            return
        }
        if liste != firmen {
            firmen = liste
        }
        if !liste.firmen.contains(where: { $0.kennung == firmaKennung }) {
            let neueKennung = liste.gewaehlt ?? liste.firmen.first?.kennung ?? ""
            if neueKennung != firmaKennung {
                // Der Wechsel holt die fünf Ansichten der neuen Firma selbst.
                firmaKennung = neueKennung
                return
            }
        }
        await holeZugleich(AbrufArt.allCases.map(wunsch))
    }

    /// Solange die App vorne ist und jemand angemeldet ist: sofort, dann alle 15 s (`Einstieg` startet und beendet das).
    func abrufTakt() async {
        guard !quelle.liefertSofort else { return }
        while !Task.isCancelled, !abgeloest {
            await aktualisieren()
            do {
                try await schlafen(Self.taktSekunden)
            } catch {
                return
            }
        }
    }

    /// Eine Aktion beim Server (`POST /api/app/v1/aktion`). Danach gilt die mitgelieferte Ansicht, und genau die Ansichten
    /// aus `geaendert` werden neu geholt (die mitgelieferte nicht noch einmal).
    @discardableResult
    func aktion(_ name: String, daten: [String: AbrufJSON] = [:]) async throws -> AbrufAktionAntwort {
        let antwort: AbrufAktionAntwort
        do {
            antwort = try await quelle.aktion(AbrufAktion(firma: firmaKennung, aktion: name, daten: daten))
            verbunden()
        } catch {
            fehler(error)
            throw error
        }
        guard !abgeloest else { return antwort }
        var schonDa: Set<AbrufArt> = []
        // Mit Standard-Einstellung kommen nur Start, Team und Ziele mit; Kalender (Woche des Termins) und Geld (Monat der
        // Buchung) passen nicht sicher zur gezeigten Einstellung und werden darum neu geholt.
        if let (art, roh) = antwort.mitgeliefert, [AbrufArt.start, .team, .ziele].contains(art),
           let ansicht = try? AbrufAnsicht.lies(art, roh) {
            let anfrage = AbrufAnfrage(firma: antwort.firma, art: art)
            nummer[anfrage, default: 0] += 1
            nimm(anfrage, AbrufAntwort(ansicht: ansicht, roh: roh))
            if anfrage == wunsch(art) {
                schonDa.insert(art)
            }
        }
        let anfragen = antwort.geaendert.filter { !schonDa.contains($0) }.map { art in
            antwort.firma == firmaKennung ? wunsch(art) : AbrufAnfrage(firma: antwort.firma, art: art)
        }
        await holeZugleich(anfragen)
        return antwort
    }

    /// Wartet, bis alle Abrufe aus Firmenwechsel, Pillen und Filtern fertig sind (Tests).
    func abrufFertig() async {
        while let aufgabe = laufend.values.first {
            await aufgabe.value
        }
    }

    // MARK: - Innen

    private func speicherFirma(_ kennung: String) -> SpeicherFirma {
        if let da = speicher[kennung] {
            return da
        }
        let neu = SpeicherFirma(kennung: kennung, ablage: ablage)
        speicher[kennung] = neu
        return neu
    }

    /// Eine Einstellung hat sich geändert (Pille, Filter, Blättern): zeigen, was der Speicher hat, und neu holen.
    private func wunschGeaendert(_ art: AbrufArt) {
        guard !still else { return }
        let pillen = ziele.filter
        zeige(art)
        // Ziele: solange die Ziele der Person noch nicht da sind, bleiben die Personen-Pillen stehen (sonst verschwinden sie).
        if art == .ziele, ziele == .laedt, !pillen.personen.isEmpty {
            ziele.filter = pillen
        }
        lade(wunsch(art))
    }

    private func firmaGewechselt() {
        still = true
        kalenderStart = nil
        kalenderTag = ""
        zielePerson = nil
        still = false
        zeigeAlles()
        holeAlles()
    }

    private func zeigeAlles() {
        for art in AbrufArt.allCases {
            zeige(art)
        }
    }

    private func holeAlles() {
        for art in AbrufArt.allCases {
            lade(wunsch(art))
        }
    }

    /// Zeigt, was der Speicher zur gewünschten Ansicht hat; sonst „lädt“ (graue Platzhalter, nie leer).
    private func zeige(_ art: AbrufArt) {
        let anfrage = wunsch(art)
        setze(speicherFirma(anfrage.firma).ansicht(anfrage), art: art)
    }

    /// Setzt eine Ansicht nur, wenn sie anders ist (kein Flackern, keine unnötige Neuzeichnung).
    private func setze(_ ansicht: AbrufAnsicht?, art: AbrufArt) {
        switch art {
        case .start:
            let neu = ansicht?.alsStart ?? .laedt
            if start != neu { start = neu }
        case .kalender:
            let neu = ansicht?.alsKalender ?? .laedt
            if kalender != neu { kalender = neu }
        case .ziele:
            let neu = ansicht?.alsZiele ?? .laedt
            if ziele != neu { ziele = neu }
        case .geld:
            let neu = ansicht?.alsGeld ?? .laedt
            if geld != neu { geld = neu }
        case .team:
            let neu = ansicht?.alsTeam ?? .laedt
            if team != neu { team = neu }
        }
    }

    /// Beispiel-Dateien sofort, Server im Hintergrund.
    private func lade(_ anfrage: AbrufAnfrage) {
        if let antwort = quelle.sofort(anfrage) {
            nimm(anfrage, antwort)
            return
        }
        guard !quelle.liefertSofort else { return }
        let kennung = UUID()
        let aufgabe = Task { [weak self] in
            guard let self else { return }
            await self.hole(anfrage)
            self.laufend[kennung] = nil
        }
        laufend[kennung] = aufgabe
    }

    private func holeZugleich(_ anfragen: [AbrufAnfrage]) async {
        await withTaskGroup(of: Void.self) { gruppe in
            for anfrage in anfragen {
                gruppe.addTask {
                    await self.hole(anfrage)
                }
            }
        }
    }

    private func hole(_ anfrage: AbrufAnfrage) async {
        guard !abgeloest else { return }
        let meine = (nummer[anfrage] ?? 0) + 1
        nummer[anfrage] = meine
        do {
            let antwort = try await quelle.hole(anfrage)
            guard !abgeloest, nummer[anfrage] == meine else { return }
            verbunden()
            nimm(anfrage, antwort)
        } catch {
            fehler(error)
        }
    }

    /// In den Speicher der Firma; gezeigt nur, wenn die Seite gerade genau diese Ansicht will.
    private func nimm(_ anfrage: AbrufAnfrage, _ antwort: AbrufAntwort) {
        guard !abgeloest else { return }
        speicherFirma(anfrage.firma).merke(anfrage, antwort)
        if anfrage == wunsch(anfrage.art) {
            setze(antwort.ansicht, art: anfrage.art)
        }
    }

    private func verbunden() {
        if keineVerbindung {
            keineVerbindung = false
        }
    }

    /// Kein Netz: Hinweis, der letzte Stand bleibt. 401: die Sitzung legt die Anmelde-Seite darüber, die Daten bleiben.
    /// Andere Fehler: der letzte Stand bleibt.
    private func fehler(_ fehler: any Error) {
        guard !abgeloest else { return }
        if (fehler as? AbrufFehler) == .keinNetz, !keineVerbindung {
            keineVerbindung = true
        }
    }
}

extension AbrufAnsicht {
    var alsStart: StartAnsicht? { if case .start(let ansicht) = self { return ansicht } else { return nil } }
    var alsKalender: KalenderAnsicht? { if case .kalender(let ansicht) = self { return ansicht } else { return nil } }
    var alsZiele: ZieleAnsicht? { if case .ziele(let ansicht) = self { return ansicht } else { return nil } }
    var alsGeld: GeldAnsicht? { if case .geld(let ansicht) = self { return ansicht } else { return nil } }
    var alsTeam: TeamAnsicht? { if case .team(let ansicht) = self { return ansicht } else { return nil } }
}
