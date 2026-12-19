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
    /// N14: „Neuer Termin“ (aus dem Blatt „Neu“).
    case termin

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
    /// N14: Vorgänge, deren Antwort noch fehlt (Schlüssel wie `Vorgang.zeit`); ihr Knopf zeigt ruhig, dass er arbeitet.
    var arbeitet: Set<String> = []
    /// N14: der Satz nach einer abgelehnten oder nicht angekommenen Aktion (ruhig unter dem Kopf); nil = nichts.
    var meldung: String?
    /// Feste Uhr für Katalog-Bilder (die laufende Zeit steht dann still); nil = die echte Uhr.
    @ObservationIgnored var festeZeit: Date?
    /// N14: heute erfasste Zeit vor „Start“ (nur im Speicher); die laufende Uhr zählt ab hier weiter.
    var zeitBasis: ZeitBasis?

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
    /// N14: offene Vorgänge je Schlüssel (Antwort fehlt noch oder kam nicht an).
    @ObservationIgnored private var offen: [String: Vorgang] = [:]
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

    // MARK: - Vorgänge (N14)

    /// Führt eine Aktion als Vorgang aus. Der Vorgang bekommt eine Kennung (UUID); kam die Antwort nicht an (kein Netz,
    /// Anmeldung abgelaufen, Server-Fehler, unlesbar), bleibt er offen, und der nächste Tipp mit denselben Daten schickt
    /// dieselbe Kennung (der Server legt dann nichts doppelt an). Ein zweiter Tipp, solange die Antwort fehlt, tut nichts.
    /// Ergebnis: nil, wenn es geklappt hat, sonst der Satz für die Person (`zeigen`: auch unter dem Kopf, sonst nur zurück,
    /// z. B. für das Termin-Blatt). Nach der Antwort holt `aktion` genau die Ansichten aus `geaendert`.
    @discardableResult
    func vorgang(_ schluessel: String, _ name: String, daten: [String: AbrufJSON] = [:], zeigen: Bool = true) async -> String? {
        guard !arbeitet.contains(schluessel) else { return nil }
        let vorgang: Vorgang
        if let alt = offen[schluessel], alt.aktion == name, alt.daten == daten {
            vorgang = alt
        } else {
            vorgang = Vorgang(kennung: UUID(), aktion: name, daten: daten)
            offen[schluessel] = vorgang
        }
        arbeitet.insert(schluessel)
        if meldung != nil { meldung = nil }
        defer { arbeitet.remove(schluessel) }
        do {
            try await aktion(name, daten: vorgang.gesendet)
            offen[schluessel] = nil
            return nil
        } catch {
            guard !abgeloest else { return nil }
            if !Vorgang.bleibtOffen(error) {
                offen[schluessel] = nil
            }
            // 409 bei der Uhr: der gezeigte Stand ist alt, Start neu holen.
            if case .abgelehnt(409, let grund)? = error as? AbrufFehler, ["laeuft", "aus", "anderswo"].contains(grund ?? "") {
                await holeZugleich([wunsch(.start)])
            }
            let satz = Vorgang.satz(error)
            if zeigen, let satz {
                meldung = satz
            }
            return satz
        }
    }

    /// Die Kennung des offenen Vorgangs (Tests, Termin-Blatt).
    func offeneKennung(_ schluessel: String) -> UUID? {
        offen[schluessel]?.kennung
    }

    /// Die Person schließt das Blatt oder verwirft die Eingabe: der Vorgang ist vorbei.
    func vergiss(_ schluessel: String) {
        offen[schluessel] = nil
    }

    /// Kachel Zeit: läuft die eigene Uhr, `zeit-stoppen`, sonst `zeit-starten`. Läuft sie in einer anderen Firma oder ist
    /// noch nichts da, geschieht nichts (der Server würde 409 antworten).
    /// Beim Start merkt sich die App die heute schon erfasste Zeit (Basis), bevor die Antwort kommt: der Server liefert danach
    /// nur die Zeit seit Start, die Kachel soll aber nicht auf 0 springen (sie zählt ab der Basis weiter).
    @discardableResult
    func zeitUmschalten(jetzt: Date = Date()) async -> String? {
        switch start.uhr?.zustand {
        case .laeuft?:
            let satz = await vorgang(Vorgang.zeit, "zeit-stoppen")
            if satz == nil { zeitBasis = nil }
            return satz
        case .aus?:
            let alt = zeitBasis
            if let firma = firma?.kennung, start.uebersicht.zeit.heute.zustand == .wert, let sekunden = start.uebersicht.zeit.heute.wert {
                zeitBasis = ZeitBasis(firma: firma, gemerkt: jetzt, sekunden: sekunden)
            }
            let satz = await vorgang(Vorgang.zeit, "zeit-starten")
            if satz != nil { zeitBasis = alt }
            return satz
        case .anderswo?, nil: return nil
        }
    }

    /// Sekunden, ab denen die laufende Uhr in der Kachel zählt: die gemerkte Basis, wenn sie zu dieser Firma und diesem Lauf
    /// gehört (gemerkt am selben Tag, kurz vor `beginn`); sonst 0 (die Uhr lief schon, z. B. im Web gestartet).
    func zeitBasisSekunden(beginn: Date, jetzt: Date, kalender: Calendar = .current) -> Double {
        guard let basis = zeitBasis, basis.firma == firma?.kennung,
              kalender.isDate(basis.gemerkt, inSameDayAs: jetzt),
              beginn >= basis.gemerkt.addingTimeInterval(-ZeitBasis.spielraum) else { return 0 }
        return basis.sekunden
    }

    /// Kreis eines Schritts: abhaken (oder, wenn er erledigt ist, wieder öffnen).
    @discardableResult
    func schrittAbhaken(_ schritt: String, erledigt: Bool = true) async -> String? {
        await vorgang(Vorgang.schritt(schritt), "schritt-abhaken", daten: ["schritt": .text(schritt), "erledigt": .wahr(erledigt)])
    }

    /// „Sichern“ im Blatt Termin. Der Satz kommt zurück (das Blatt zeigt ihn selbst, es liegt über dem Kopf).
    func terminAnlegen(_ eingabe: TerminEingabe, kalender: Calendar = .current) async -> String? {
        await vorgang(Vorgang.termin, "termin-anlegen", daten: eingabe.daten(kalender: kalender), zeigen: false)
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
        offen = [:]
        meldung = nil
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

/// Ein Vorgang (N14): eine Aktion mit ihrer Kennung. Dieselbe Kennung gilt, bis der Server geantwortet hat.
struct Vorgang: Equatable, Sendable {
    // Schlüssel der Knöpfe (je Schlüssel höchstens ein Vorgang zugleich).
    static let zeit = "zeit"
    static let termin = "termin"
    static func schritt(_ kennung: String) -> String { "schritt:\(kennung)" }

    let kennung: UUID
    let aktion: String
    let daten: [String: AbrufJSON]

    /// Aktionen, die etwas anlegen: nur sie schicken die Kennung mit, als `daten.kennung` (Vertrag N13B). Bei Zeit und
    /// Abhaken kennt der Server das Feld nicht (400); doppelt gesendet antwortet er dort 409 bzw. dasselbe Ergebnis.
    static let mitKennung: Set<String> = ["ziel-anlegen", "termin-anlegen", "buchung-erfassen", "person-einladen"]

    /// Die `daten`, wie sie zum Server gehen.
    var gesendet: [String: AbrufJSON] {
        guard Self.mitKennung.contains(aktion) else { return daten }
        var mit = daten
        mit["kennung"] = .text(kennung.uuidString.lowercased())
        return mit
    }

    /// Bleibt der Vorgang nach diesem Fehler offen (Antwort fehlt, nichts sicher geschehen, oder „in-arbeit“)?
    static func bleibtOffen(_ fehler: any Error) -> Bool {
        switch fehler as? AbrufFehler {
        case .keinNetz, .abgelaufen, .unlesbar, .server: return true
        case .abgelehnt(let status, let grund): return status >= 500 || grund == "in-arbeit"
        case nil: return true
        }
    }

    /// Der Satz für die Person; nil bei 401 (dann liegt schon die Anmelde-Seite über der App).
    static func satz(_ fehler: any Error) -> String? {
        switch fehler as? AbrufFehler {
        case .keinNetz: return "Keine Verbindung. Nichts gesichert, bitte noch einmal tippen."
        case .abgelaufen: return nil
        case .abgelehnt(403, _): return "Das darfst du in dieser Firma nicht."
        case .abgelehnt(409, "laeuft"): return "Die Zeit läuft schon."
        case .abgelehnt(409, "aus"): return "Die Zeit läuft gerade nicht."
        case .abgelehnt(409, "anderswo"): return "Die Zeit läuft in einer anderen Firma."
        case .abgelehnt(409, "in-arbeit"): return "Wird noch gesichert. Gleich noch einmal tippen."
        case .abgelehnt(409, "kennung-vergeben"): return "Das ist schon gesichert."
        case .abgelehnt(400, _): return "Das nimmt der Server so nicht an. Bitte die Angaben prüfen."
        default: return "Das hat nicht geklappt. Bitte noch einmal tippen."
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

// Auftrag N14: die Eingabe des Blatts „Termin“ (Titel, Tag, Von, Bis, Eingeladen, die Wörter der Web-App) und daraus die
// `daten` von `termin-anlegen`. Beginn und Ende gehen als ISO 8601 mit dem Versatz der Gerätezone (z. B.
// „2026-12-18T09:00:00+01:00“): so liest sie der Server eindeutig, mit und ohne `X-Zeitzone`.
// Steht hier (nicht in einer eigenen Datei), weil `AppZustand` sie braucht und jeder Linux-Lauf (`swift_sitzung.mjs`) AppZustand.swift mitnimmt.

struct TerminEingabe: Equatable, Sendable {
    var titel: String
    /// Der Tag (nur Jahr, Monat, Tag zählen).
    var tag: Date
    /// Uhrzeiten (nur Stunde und Minute zählen).
    var von: Date
    var bis: Date
    /// Kennungen der eingeladenen Personen (aus der Team-Ansicht).
    var teilnehmer: Set<String>
    /// D3R Punkt 11: der Ort, frei eingegeben oder aus den zuletzt benutzten Orten (leer = keiner).
    var ort: String = ""

    /// Leeres Blatt: heute, von der nächsten vollen Stunde eine Stunde lang.
    static func neu(jetzt: Date = Date(), kalender: Calendar = .current) -> TerminEingabe {
        let stunde = kalender.dateInterval(of: .hour, for: jetzt)?.start ?? jetzt
        let von = kalender.date(byAdding: .hour, value: 1, to: stunde) ?? jetzt
        let bis = kalender.date(byAdding: .hour, value: 1, to: von) ?? von
        return TerminEingabe(titel: "", tag: von, von: von, bis: bis, teilnehmer: [])
    }

    /// Der Zeitpunkt aus Tag und Uhrzeit.
    func zeitpunkt(_ uhrzeit: Date, kalender: Calendar = .current) -> Date {
        let tagTeile = kalender.dateComponents([.year, .month, .day], from: tag)
        let zeitTeile = kalender.dateComponents([.hour, .minute], from: uhrzeit)
        var teile = DateComponents()
        teile.year = tagTeile.year
        teile.month = tagTeile.month
        teile.day = tagTeile.day
        teile.hour = zeitTeile.hour
        teile.minute = zeitTeile.minute
        return kalender.date(from: teile) ?? tag
    }

    var titelGekuerzt: String {
        titel.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Was am Blatt noch fehlt (ein Satz); nil = „Sichern“ geht.
    func fehlt(kalender: Calendar = .current) -> String? {
        if titelGekuerzt.isEmpty { return "Bitte einen Titel eingeben." }
        if zeitpunkt(bis, kalender: kalender) <= zeitpunkt(von, kalender: kalender) { return "„Bis“ muss nach „Von“ liegen." }
        return nil
    }

    /// Die `daten` für `termin-anlegen` (die Kennung des Vorgangs kommt in `Vorgang.gesendet` dazu).
    func daten(kalender: Calendar = .current) -> [String: AbrufJSON] {
        var daten: [String: AbrufJSON] = [
            "titel": .text(titelGekuerzt),
            "beginn": .text(Self.iso(zeitpunkt(von, kalender: kalender), zone: kalender.timeZone)),
            "ende": .text(Self.iso(zeitpunkt(bis, kalender: kalender), zone: kalender.timeZone)),
        ]
        if !teilnehmer.isEmpty {
            daten["teilnehmer"] = .liste(teilnehmer.sorted().map { .text($0) })
        }
        if !ortGekuerzt.isEmpty {
            daten["ort"] = .text(ortGekuerzt)
        }
        return daten
    }

    var ortGekuerzt: String {
        ort.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Die Zeile „Eingeladen“ zeigt die Wahl kurz (D3R Punkt 10): „Anna, Mia +1“; zwei Vornamen in der Reihenfolge des
    /// Teams, der Rest als Zahl. Niemand gewählt: „Niemand“.
    static func eingeladenText(_ gewaehlt: Set<String>, personen: [TeamPerson]) -> String {
        let namen = personen.filter { gewaehlt.contains($0.kennung) }.map { $0.kurzName.isEmpty ? $0.name : $0.kurzName }
        guard !namen.isEmpty else { return "Niemand" }
        let gezeigt = namen.prefix(2).joined(separator: ", ")
        return namen.count > 2 ? "\(gezeigt) +\(namen.count - 2)" : gezeigt
    }

    /// „2026-12-18T09:00:00+01:00“ (in UTC: „…Z“).
    static func iso(_ zeitpunkt: Date, zone: TimeZone) -> String {
        let schreiber = ISO8601DateFormatter()
        schreiber.formatOptions = [.withInternetDateTime]
        schreiber.timeZone = zone
        return schreiber.string(from: zeitpunkt)
    }
}

/// Die zuletzt benutzten Orte für „Neuer Termin“ (D3R Punkt 11): nur auf diesem Gerät (`UserDefaults`), neuester zuerst,
/// ohne Doppelte (gleich ohne Groß-/Kleinschreibung), höchstens fünf. Der Server kennt noch keine Liste (SERVER_WUNSCH_D3).
struct TerminOrte {
    static let schluessel = "termin.orte.zuletzt"
    static let hoechstens = 5

    let ablage: UserDefaults

    init(ablage: UserDefaults = .standard) {
        self.ablage = ablage
    }

    var liste: [String] {
        ablage.stringArray(forKey: Self.schluessel) ?? []
    }

    func merke(_ ort: String) {
        let ort = ort.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !ort.isEmpty else { return }
        let rest = liste.filter { $0.compare(ort, options: .caseInsensitive) != .orderedSame }
        ablage.set(Array(([ort] + rest).prefix(Self.hoechstens)), forKey: Self.schluessel)
    }
}

/// N14: die heute schon erfasste Zeit beim Tipp auf „Start“. Solange die Uhr läuft, liefert der Server nur die Zeit seit Start;
/// die Kachel zeigt Basis plus laufende Zeit, damit die Zahl nach „Start“ nicht auf 0 springt und nach „Stopp“ stimmt.
struct ZeitBasis: Equatable, Sendable {
    /// Der Server stempelt den Start mit seiner Uhr; so viel darf sie vor der Uhr des Geräts liegen.
    static let spielraum: TimeInterval = 120

    var firma: String
    var gemerkt: Date
    var sekunden: Double
}
