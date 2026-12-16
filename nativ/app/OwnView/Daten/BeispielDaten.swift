import Foundation

/// Liest die erfundenen Beispiel-Daten aus dem App-Paket (Ordner „beispiele“, Quelle `nativ/vertrag/beispiele/`).
/// Keine Netz-Anfrage. Der Server liefert später genau diese Form (N2).
enum BeispielDaten {
    /// Alle Dateien, die es geben muss (die Prüfung liest jede).
    static let dateien = [
        "firmen", "start__voll", "start__leer", "kalender__voll", "ziele__voll", "ziele__leer", "geld__voll",
    ]

    enum Fehler: Error, CustomStringConvertible {
        case fehlt(String)

        var description: String {
            switch self {
            case .fehlt(let name): return "Beispiel-Datei fehlt im App-Paket: beispiele/\(name).json"
            }
        }
    }

    /// Ort einer Datei im App-Paket.
    static func ort(_ name: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "beispiele")
    }

    /// Liest eine Datei und wandelt sie in den Typ.
    static func lies<T: Decodable>(_ typ: T.Type, _ name: String) throws -> T {
        guard let ort = ort(name) else {
            throw Fehler.fehlt(name)
        }
        let daten = try Data(contentsOf: ort)
        return try JSONDecoder().decode(typ, from: daten)
    }

    /// Wie `lies`, aber ohne Fehler: Fehlt etwas, bleibt die Seite im Zustand „lädt“ (und die Konsole sagt warum).
    static func ansicht<T: Decodable>(_ typ: T.Type, _ name: String, sonst ersatz: T) -> T {
        do {
            return try lies(typ, name)
        } catch {
            print("OWNVIEW_NATIV_DATEN fehler \(name): \(error)")
            return ersatz
        }
    }

    static func firmen() -> FirmenDatei {
        ansicht(FirmenDatei.self, "firmen", sonst: FirmenDatei(nutzer: NutzerAnsicht(name: "", kuerzel: ""), firmen: []))
    }

    static func start(_ name: String) -> StartAnsicht {
        ansicht(StartAnsicht.self, name, sonst: .laedt)
    }

    static func kalender(_ name: String) -> KalenderAnsicht {
        ansicht(KalenderAnsicht.self, name, sonst: .laedt)
    }

    static func ziele(_ name: String) -> ZieleAnsicht {
        ansicht(ZieleAnsicht.self, name, sonst: .laedt)
    }

    static func geld(_ name: String) -> GeldAnsicht {
        ansicht(GeldAnsicht.self, name, sonst: .laedt)
    }
}

extension PersonAnsicht {
    /// Platzhalter, solange niemand bekannt ist.
    static let niemand = PersonAnsicht(kennung: "niemand", name: "", vorname: "", kuerzel: "", da: false)
}

extension KalenderAnsicht {
    static let laedt = KalenderAnsicht(
        blattWochentag: .unbekannt, blattTag: .unbekannt, titel: .unbekannt, zeile: .unbekannt, monat: .unbekannt, person: .niemand
    )
}

extension ZieleAnsicht {
    static let laedt = ZieleAnsicht(erledigt: .unbekannt, meineOffenen: .unbekannt, personen: [])
}

extension GeldZahlen {
    static let laedt = GeldZahlen(einnahmen: .unbekannt, ausgaben: .unbekannt, differenz: .unbekannt)
}

extension GeldAnsicht {
    static let laedt = GeldAnsicht(
        kapital: .unbekannt, schulden: .unbekannt, zeitraeume: GeldZeitraeume(woche: .laedt, monat: .laedt, jahr: .laedt)
    )
}
