import Foundation

// Auftrag N7: woher die Daten der Seiten kommen. Eine Quelle liefert die fünf Ansichten einer Firma, die Firmen-Liste und
// führt Aktionen aus. In der App ist das der Server (`AbrufNetz`), ohne Sitzung (Vorführung, Katalog, Tests) die
// Beispiel-Dateien (`AbrufBeispiele`). Beide laufen durch denselben Speicher (`SpeicherFirma`, `AppZustand`).
// Nur Foundation: dieselbe Datei läuft in den Linux-Tests am PC (`nativ/werkzeug/swift_sitzung.mjs`).

/// Die fünf Ansichten einer Firma (`GET /api/app/v1/firmen/<id>/<art>`).
enum AbrufArt: String, CaseIterable, Hashable, Sendable {
    case start, kalender, ziele, geld, team
}

/// Eine Ansicht mit ihren Einstellungen. `werte` enthält nur, was vom Standard abweicht: leer = so, wie der Server ohne
/// Einstellung liefert (nur dieser Stand bleibt auf dem Gerät).
struct AbrufAnfrage: Hashable, Sendable {
    let firma: String
    let art: AbrufArt
    let werte: [String: String]

    init(firma: String, art: AbrufArt, werte: [String: String] = [:]) {
        self.firma = firma
        self.art = art
        self.werte = werte
    }

    var istStandard: Bool { werte.isEmpty }

    /// Pfad beim Server, Einstellungen sortiert: `/api/app/v1/firmen/baeckerei/kalender?start=2026-12-07&zeitraum=woche`.
    var pfad: String {
        let teil = firma.addingPercentEncoding(withAllowedCharacters: Self.erlaubt) ?? firma
        var pfad = "/api/app/v1/firmen/\(teil)/\(art.rawValue)"
        if !werte.isEmpty {
            pfad += "?" + werte.keys.sorted().map { schluessel in
                let wert = werte[schluessel] ?? ""
                return "\(schluessel)=\(wert.addingPercentEncoding(withAllowedCharacters: Self.erlaubt) ?? wert)"
            }.joined(separator: "&")
        }
        return pfad
    }

    private static let erlaubt = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}

/// Eine gelesene Ansicht, schon in ihrem Typ.
enum AbrufAnsicht: Equatable, Sendable {
    case start(StartAnsicht)
    case kalender(KalenderAnsicht)
    case ziele(ZieleAnsicht)
    case geld(GeldAnsicht)
    case team(TeamAnsicht)

    /// Liest JSON (Server oder Datei) als Ansicht der Art.
    static func lies(_ art: AbrufArt, _ daten: Data) throws -> AbrufAnsicht {
        let leser = JSONDecoder()
        switch art {
        case .start: return .start(try leser.decode(StartAnsicht.self, from: daten))
        case .kalender: return .kalender(try leser.decode(KalenderAnsicht.self, from: daten))
        case .ziele: return .ziele(try leser.decode(ZieleAnsicht.self, from: daten))
        case .geld: return .geld(try leser.decode(GeldAnsicht.self, from: daten))
        case .team: return .team(try leser.decode(TeamAnsicht.self, from: daten))
        }
    }
}

/// Was eine Quelle liefert: die Ansicht und, wenn es sie gibt, das JSON dazu (nur das kommt auf das Gerät).
struct AbrufAntwort: Sendable {
    let ansicht: AbrufAnsicht
    let roh: Data?
}

/// Was beim Abrufen schiefgehen kann.
enum AbrufFehler: Error, Equatable, Sendable {
    /// Keine Antwort (kein Netz, Zeit um): der letzte Stand bleibt, ruhiger Hinweis.
    case keinNetz
    /// 401: die Anmelde-Seite liegt schon über der App (`SitzungsZustand.abgelaufen()`); die Daten bleiben stehen.
    case abgelaufen
    /// Andere Antwort des Servers (z. B. 403, 404, 500).
    case server(Int)
    /// Die Antwort passt nicht zum Vertrag.
    case unlesbar
    /// N14, nur bei Aktionen: der Server hat abgelehnt (403, 409, 400, 5xx) mit `grund` aus `{error, feld?, grund?}`.
    case abgelehnt(status: Int, grund: String?)
}

/// Ein JSON-Wert für die `daten` einer Aktion.
enum AbrufJSON: Encodable, Hashable, Sendable {
    case text(String)
    case zahl(Double)
    case wahr(Bool)
    case liste([AbrufJSON])
    case objekt([String: AbrufJSON])
    case nichts

    func encode(to encoder: any Encoder) throws {
        var behaelter = encoder.singleValueContainer()
        switch self {
        case .text(let wert): try behaelter.encode(wert)
        case .zahl(let wert): try behaelter.encode(wert)
        case .wahr(let wert): try behaelter.encode(wert)
        case .liste(let wert): try behaelter.encode(wert)
        case .objekt(let wert): try behaelter.encode(wert)
        case .nichts: try behaelter.encodeNil()
        }
    }
}

/// Inhalt von `POST /api/app/v1/aktion`.
struct AbrufAktion: Encodable, Equatable, Sendable {
    let firma: String
    let aktion: String
    let daten: [String: AbrufJSON]
}

/// Antwort auf eine Aktion: `geaendert` nennt die Ansichten, die neu zu holen sind; `ansicht` bringt eine davon gleich mit.
struct AbrufAktionAntwort: Sendable {
    let aktion: String
    let firma: String
    let kennung: String?
    let geaendert: [AbrufArt]
    /// Die mitgelieferte Ansicht (Art und JSON), wenn es eine gibt.
    let mitgeliefert: (art: AbrufArt, roh: Data)?

    /// Liest die Antwort; unbekannte Arten in `geaendert` zählen nicht.
    static func lies(_ daten: Data) throws -> AbrufAktionAntwort {
        guard let objekt = (try? JSONSerialization.jsonObject(with: daten)) as? [String: Any],
              let aktion = objekt["aktion"] as? String,
              let firma = objekt["firma"] as? String else {
            throw AbrufFehler.unlesbar
        }
        let geaendert = ((objekt["geaendert"] as? [Any]) ?? []).compactMap { ($0 as? String).flatMap(AbrufArt.init(rawValue:)) }
        var mitgeliefert: (art: AbrufArt, roh: Data)?
        if let ansicht = objekt["ansicht"] as? [String: Any],
           let art = (ansicht["art"] as? String).flatMap(AbrufArt.init(rawValue:)),
           let inhalt = ansicht["daten"], JSONSerialization.isValidJSONObject(inhalt),
           let roh = try? JSONSerialization.data(withJSONObject: inhalt) {
            mitgeliefert = (art, roh)
        }
        return AbrufAktionAntwort(aktion: aktion, firma: firma, kennung: objekt["kennung"] as? String,
                                  geaendert: geaendert, mitgeliefert: mitgeliefert)
    }
}

/// Woher die Daten kommen.
@MainActor
protocol AbrufQuelle: AnyObject {
    /// Liefert sofort, ohne zu warten (Beispiel-Dateien)? Dann gilt `sofort…`, und es gibt keinen Takt.
    var liefertSofort: Bool { get }
    func sofortFirmen() -> FirmenDatei?
    func sofort(_ anfrage: AbrufAnfrage) -> AbrufAntwort?

    func firmen() async throws -> (FirmenDatei, Data)
    func hole(_ anfrage: AbrufAnfrage) async throws -> AbrufAntwort
    func aktion(_ aktion: AbrufAktion) async throws -> AbrufAktionAntwort
}

/// Der Server, über die Sitzung: jede Anfrage trägt nur `Authorization: Bearer` (N6). 401 → Anmelde-Seite.
@MainActor
final class AbrufNetz: AbrufQuelle {
    let sitzung: SitzungsZustand

    init(sitzung: SitzungsZustand) {
        self.sitzung = sitzung
    }

    var liefertSofort: Bool { false }
    func sofortFirmen() -> FirmenDatei? { nil }
    func sofort(_ anfrage: AbrufAnfrage) -> AbrufAntwort? { nil }

    func firmen() async throws -> (FirmenDatei, Data) {
        let roh = try await schicke("/api/app/v1/firmen")
        guard let firmen = try? JSONDecoder().decode(FirmenDatei.self, from: roh) else { throw AbrufFehler.unlesbar }
        return (firmen, roh)
    }

    func hole(_ anfrage: AbrufAnfrage) async throws -> AbrufAntwort {
        let roh = try await schicke(anfrage.pfad)
        guard let ansicht = try? AbrufAnsicht.lies(anfrage.art, roh) else { throw AbrufFehler.unlesbar }
        return AbrufAntwort(ansicht: ansicht, roh: roh)
    }

    func aktion(_ aktion: AbrufAktion) async throws -> AbrufAktionAntwort {
        let antwort = try await sende("/api/app/v1/aktion", inhalt: aktion)
        guard antwort.ok else {
            // Fehler kommen als {error, feld?, grund?}; der Grund wählt den Satz (z. B. 409 „laeuft“).
            let objekt = (try? JSONSerialization.jsonObject(with: antwort.daten)) as? [String: Any]
            throw AbrufFehler.abgelehnt(status: antwort.status, grund: objekt?["grund"] as? String)
        }
        do {
            return try AbrufAktionAntwort.lies(antwort.daten)
        } catch {
            throw AbrufFehler.unlesbar
        }
    }

    private func schicke(_ pfad: String) async throws -> Data {
        let antwort = try await sende(pfad, inhalt: nil)
        guard antwort.ok else { throw AbrufFehler.server(antwort.status) }
        return antwort.daten
    }

    private func sende(_ pfad: String, inhalt: (any Encodable & Sendable)?) async throws -> ServerAntwort {
        do {
            return try await sitzung.schicke(pfad, inhalt: inhalt)
        } catch AnmeldeFehler.abgelaufen {
            throw AbrufFehler.abgelaufen
        } catch {
            throw AbrufFehler.keinNetz
        }
    }
}

/// Die Beispiel-Dateien als Quelle (Vorführung, Katalog, Tests ohne Sitzung): liefern sofort. Aktionen (N14) ändern nur die
/// Uhr (zeit-starten, zeit-stoppen); die übrigen antworten mit `geaendert` wie der Server, die Dateien bleiben gleich.
@MainActor
final class AbrufBeispiele: AbrufQuelle {
    let datei: FirmenDatei
    /// Die Uhr je Firma nach zeit-starten/zeit-stoppen (nur in diesem Lauf).
    private var uhr: [String: UhrAnsicht] = [:]
    /// Die Uhr dafür (Katalog und Vorführung stellen sie fest).
    var jetzt: @MainActor () -> Date = { Date() }

    init(firmen: FirmenDatei = BeispielDaten.firmen()) {
        datei = firmen
    }

    var liefertSofort: Bool { true }

    func sofortFirmen() -> FirmenDatei? { datei }

    func sofort(_ anfrage: AbrufAnfrage) -> AbrufAntwort? {
        // Welche Datei je Seite gilt, steht nur in den Beispiel-Dateien (`daten`); der Server schickt es nicht.
        guard let quellen = datei.firmen.first(where: { $0.kennung == anfrage.firma })?.daten else { return nil }
        switch anfrage.art {
        case .kalender:
            let zeitraum = anfrage.werte["zeitraum"].flatMap(Zeitraum.init(rawValue:)) ?? .monat
            let start = anfrage.werte["start"].flatMap(Kalendertag.init(text:))
            return AbrufAntwort(ansicht: .kalender(BeispielDaten.kalender(quellen.kalender, zeitraum: zeitraum, start: start)), roh: nil)
        case .start:
            var start = BeispielDaten.start(quellen.start)
            if let gestellt = uhr[anfrage.firma] {
                start.uhr = gestellt
            }
            return AbrufAntwort(ansicht: .start(start), roh: nil)
        case .ziele: return AbrufAntwort(ansicht: .ziele(BeispielDaten.ziele(quellen.ziele)), roh: nil)
        case .geld: return AbrufAntwort(ansicht: .geld(BeispielDaten.geld(quellen.geld)), roh: nil)
        case .team: return AbrufAntwort(ansicht: .team(quellen.team.map(BeispielDaten.team) ?? .laedt), roh: nil)
        }
    }

    func firmen() async throws -> (FirmenDatei, Data) {
        (datei, Data())
    }

    func hole(_ anfrage: AbrufAnfrage) async throws -> AbrufAntwort {
        guard let antwort = sofort(anfrage) else { throw AbrufFehler.server(404) }
        return antwort
    }

    func aktion(_ aktion: AbrufAktion) async throws -> AbrufAktionAntwort {
        let geaendert: [AbrufArt]
        switch aktion.aktion {
        case "zeit-starten":
            uhr[aktion.firma] = UhrAnsicht(zustand: .laeuft, seit: ISO8601DateFormatter().string(from: jetzt()))
            geaendert = [.start, .kalender, .team]
        case "zeit-stoppen":
            uhr[aktion.firma] = UhrAnsicht(zustand: .aus)
            geaendert = [.start, .kalender, .team]
        case "schritt-abhaken": geaendert = [.ziele, .start, .kalender]
        case "termin-anlegen": geaendert = [.kalender, .start, .ziele]
        default: throw AbrufFehler.abgelehnt(status: 400, grund: nil)
        }
        return AbrufAktionAntwort(aktion: aktion.aktion, firma: aktion.firma, kennung: nil, geaendert: geaendert, mitgeliefert: nil)
    }
}
