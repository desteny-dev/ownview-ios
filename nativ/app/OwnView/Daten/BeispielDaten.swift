import Foundation

/// Liest die erfundenen Beispiel-Daten aus dem App-Paket (Ordner „beispiele“, Quelle `nativ/vertrag/beispiele/`).
/// Keine Netz-Anfrage. Der Server liefert später genau diese Form (N2).
enum BeispielDaten {
    /// Alle Dateien, die es geben muss (die Prüfung liest jede). Seit W1 die erfundene Welt Sonnenkorn: „voll“ ist die Bäckerei Sonnenkorn,
    /// „leer“ Sonnenkorn Online (neu, Anna allein), „ohne_geld“ das Café am Markt (Mitglied ohne Geld-Recht), „allein“ Lena Fotografie
    /// (eine Firma ohne Holding; Saat pruefung/tests/beispielwelt.ts, Server-Prüfung beispiele_d2.spec.ts).
    static let dateien = [
        "firmen",
        "start__voll", "start__leer", "start__ohne_geld", "start__allein",
        "kalender__voll", "kalender__leer", "kalender__ohne_geld", "kalender__allein", "kalender__woche", "kalender__jahr",
        "ziele__voll", "ziele__leer", "ziele__ohne_geld", "ziele__allein",
        "geld__voll", "geld__leer", "geld__ohne_geld", "geld__allein", "geld__posten", "geld__woche", "geld__jahr",
        "team__voll", "team__leer", "team__ohne_geld", "team__allein",
    ]

    enum Fehler: Error, CustomStringConvertible {
        case fehlt(String)

        var description: String {
            switch self {
            case .fehlt(let name): return "Beispiel-Datei fehlt im App-Paket: beispiele/\(name).json"
            }
        }
    }

    /// Nur für die Linux-Tests am PC (dort gibt es kein App-Paket): der Ordner `nativ/vertrag/beispiele`.
    nonisolated(unsafe) static var ordnerFuerTests: URL?

    /// Ort einer Datei im App-Paket.
    static func ort(_ name: String) -> URL? {
        if let ort = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "beispiele") {
            return ort
        }
        guard let ordner = ordnerFuerTests else { return nil }
        let ort = ordner.appendingPathComponent(name + ".json")
        return FileManager.default.fileExists(atPath: ort.path) ? ort : nil
    }

    /// Liest eine Datei und wandelt sie in den Typ.
    static func lies<T: Decodable>(_ typ: T.Type, _ name: String) throws -> T {
        guard let ort = ort(name) else {
            throw Fehler.fehlt(name)
        }
        let daten = try Data(contentsOf: ort)
        return try JSONDecoder().decode(typ, from: daten)
    }

    /// Auftrag L1: welche Beispiel-Dateien `ansicht` nicht lesen konnte („Name: Grund“), in der Reihenfolge der Versuche. Die Tests
    /// (`DatenTests`, `BilderTests`) prüfen damit, dass jeder Katalog-Eintrag seine Beispiel-Daten findet. Für die App ohne Bedeutung.
    nonisolated(unsafe) static var nichtGelesen: [String] = []

    /// Wie `lies`, aber ohne Fehler: Fehlt etwas, bleibt die Seite im Zustand „lädt“ (und die Konsole sagt warum).
    static func ansicht<T: Decodable>(_ typ: T.Type, _ name: String, sonst ersatz: T) -> T {
        do {
            return try lies(typ, name)
        } catch {
            print("OWNVIEW_NATIV_DATEN fehler \(name): \(error)")
            nichtGelesen.append("\(name): \(error)")
            return ersatz
        }
    }

    static func firmen() -> FirmenDatei {
        ansicht(FirmenDatei.self, "firmen", sonst: FirmenDatei(nutzer: NutzerAnsicht(name: "", kuerzel: ""), gewaehlt: nil, firmen: []))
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

    static func team(_ name: String) -> TeamAnsicht {
        ansicht(TeamAnsicht.self, name, sonst: .laedt)
    }
}

extension PersonAnsicht {
    /// Platzhalter, solange niemand bekannt ist.
    static let niemand = PersonAnsicht(kennung: "niemand", name: "", vorname: "", kuerzel: "", da: false)
}

extension KalenderAnsicht {
    /// Noch nichts da: alles unbekannt (graue Platzhalter).
    static let laedt = KalenderAnsicht(
        zeitzone: "",
        zeitraum: .monat,
        start: "",
        heute: "",
        person: "",
        zeitraumText: "",
        hauptbox: KalenderHauptbox(
            titel: "",
            zeit: .unbekannt,
            laeuft: .unbekannt,
            kapazitaet: .unbekannt,
            pruefen: .unbekannt,
            schnittTitel: "",
            schnitt: .unbekannt,
            naechsterTermin: .laedt
        ),
        tage: nil,
        monate: nil
    )
}

extension ZieleAnsicht {
    /// Noch nichts da: alles unbekannt (graue Platzhalter).
    static let laedt = ZieleAnsicht(
        zeitzone: "",
        bereich: "firma",
        person: "alle",
        filter: ZieleFilter(bereich: false, personen: []),
        hauptbox: ZieleHauptbox(
            titel: "Erledigt",
            erledigt: .unbekannt,
            erklaerung: "",
            zaehler: ZieleZaehler(moeglich: 0, wartet: 0, erledigt: 0),
            meineOffenen: .unbekannt,
            frist: .leer
        ),
        ziele: []
    )
}

extension GeldAnsicht {
    /// Noch nichts da: alles unbekannt (graue Platzhalter).
    static let laedt = GeldAnsicht(
        zugang: "voll",
        zeitraum: "monat",
        hauptbox: GeldHauptbox(
            titel: .unbekannt, zahl: .unbekannt, eingang: nil, einnahmen: .unbekannt, ausgaben: .unbekannt,
            differenz: .unbekannt, schulden: .unbekannt, budget: .unbekannt
        ),
        karte: GeldKarte(anzahl: .unbekannt, arten: []),
        knoepfe: GeldKnoepfe(fixkosten: .unbekannt, schulden: .unbekannt, abteilungen: .unbekannt)
    )
}

extension TeamAnsicht {
    /// Noch nichts da: alles unbekannt (graue Platzhalter).
    static let laedt = TeamAnsicht(
        hauptbox: TeamHauptbox(titel: "Heute da", da: .unbekannt, von: .unbekannt, text: .unbekannt, fehlt: .unbekannt, eingang: nil),
        personen: [],
        abteilungen: []
    )
}
