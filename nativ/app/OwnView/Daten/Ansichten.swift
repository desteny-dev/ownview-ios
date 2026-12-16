import Foundation

// Die Form der Daten, die der Server später liefert (N2). Heute kommen sie aus `nativ/vertrag/beispiele/*.json`.
// Die App rechnet nichts: Jede Zahl und jeder Text kommt fertig, die App zeigt `text`.

/// Ein Wert einer Ansicht mit drei Zuständen: unbekannt (grauer Platzhalter), leer („+“-Eingang), Wert.
/// Form in JSON: `{"zustand": "wert", "wert": 597750, "text": "5.977,50 €"}` oder `{"zustand": "leer"}`.
/// Fehlt der Zustand oder ist er unbekannt, gilt der Wert als unbekannt.
struct Wert: Codable, Sendable, Equatable {
    enum Zustand: String, Codable, Sendable {
        case unbekannt
        case leer
        case wert
    }

    var zustand: Zustand
    var wert: Double?
    var text: String?

    static let unbekannt = Wert(zustand: .unbekannt, wert: nil, text: nil)
    static let leer = Wert(zustand: .leer, wert: nil, text: nil)

    init(zustand: Zustand, wert: Double?, text: String?) {
        self.zustand = zustand
        self.wert = wert
        self.text = text
    }

    private enum Schluessel: String, CodingKey {
        case zustand, wert, text
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        let roh = try behaelter.decodeIfPresent(String.self, forKey: .zustand)
        zustand = roh.flatMap(Zustand.init(rawValue:)) ?? .unbekannt
        wert = try behaelter.decodeIfPresent(Double.self, forKey: .wert)
        text = try behaelter.decodeIfPresent(String.self, forKey: .text)
    }

    func encode(to encoder: any Encoder) throws {
        var behaelter = encoder.container(keyedBy: Schluessel.self)
        try behaelter.encode(zustand, forKey: .zustand)
        try behaelter.encodeIfPresent(wert, forKey: .wert)
        try behaelter.encodeIfPresent(text, forKey: .text)
    }

    /// Der Text, wenn es einen Wert gibt.
    var gezeigt: String? { zustand == .wert ? text : nil }
    var istLeer: Bool { zustand == .leer }
    var istUnbekannt: Bool { zustand == .unbekannt }
}

/// Eine Person (Kreis mit Initialen; „da“ = grüner Rand).
struct PersonAnsicht: Codable, Sendable, Equatable, Identifiable {
    var kennung: String
    var name: String
    var vorname: String
    var kuerzel: String
    var da: Bool

    var id: String { kennung }
}

// MARK: - Start

struct StartAnsicht: Codable, Sendable, Equatable {
    /// Mein Beitrag in Prozent (die Zahl der Hauptbox).
    var beitrag: Wert
    /// Name des Monats im Feld „Zeit <Monat>“.
    var zeitMonatName: Wert
    var zeitMonat: Wert
    var verfuegbar: Wert
    var hauptziel: HauptzielAnsicht
    var zeitHeute: Wert
    var zeitHeuteText: Wert
    var gerade: GeradeDaAnsicht
    var heuteMachbar: MachbarAnsicht

    /// Alles unbekannt: die Seite „lädt“ (graue Platzhalter, nie „0“ und nie „+“).
    static let laedt = StartAnsicht(
        beitrag: .unbekannt,
        zeitMonatName: .unbekannt,
        zeitMonat: .unbekannt,
        verfuegbar: .unbekannt,
        hauptziel: HauptzielAnsicht(
            titel: .unbekannt, fortschritt: .unbekannt, naechsterTitel: .unbekannt, naechstesDatum: .unbekannt, naechsterAbstand: .unbekannt
        ),
        zeitHeute: .unbekannt,
        zeitHeuteText: .unbekannt,
        gerade: GeradeDaAnsicht(anzahl: .unbekannt, personen: []),
        heuteMachbar: MachbarAnsicht(zustand: .unbekannt, zeilen: [])
    )
}

struct HauptzielAnsicht: Codable, Sendable, Equatable {
    var titel: Wert
    /// Fortschritt 0 bis 100 (Ring).
    var fortschritt: Wert
    var naechsterTitel: Wert
    var naechstesDatum: Wert
    var naechsterAbstand: Wert
}

struct GeradeDaAnsicht: Codable, Sendable, Equatable {
    /// Fertiger Text, zum Beispiel „2 von 6 da“.
    var anzahl: Wert
    /// Nur wer gerade da ist.
    var personen: [PersonAnsicht]
}

struct MachbarAnsicht: Codable, Sendable, Equatable {
    var zustand: Wert.Zustand
    var zeilen: [MachbarZeile]
}

struct MachbarZeile: Codable, Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    var ziel: String
    var dauer: String

    var id: String { kennung }
}

// MARK: - Kalender, Ziele, Geld

struct KalenderAnsicht: Codable, Sendable, Equatable {
    /// Kalenderblatt oben: Wochentag („DO“) und Tag („19“).
    var blattWochentag: Wert
    var blattTag: Wert
    /// Titel und Zeile des nächsten Termins.
    var titel: Wert
    var zeile: Wert
    /// Monat in der Filter-Zeile.
    var monat: Wert
    /// Personen-Filter (angemeldete Person).
    var person: PersonAnsicht
}

struct ZieleAnsicht: Codable, Sendable, Equatable {
    /// Erledigt in Prozent (Zahl und Ring der Hauptbox).
    var erledigt: Wert
    /// Feld „Meine offenen“.
    var meineOffenen: Wert
    /// Personen-Filter.
    var personen: [PersonAnsicht]
}

struct GeldAnsicht: Codable, Sendable, Equatable {
    var kapital: Wert
    var schulden: Wert
    var zeitraeume: GeldZeitraeume

    func zahlen(_ zeitraum: Zeitraum) -> GeldZahlen {
        switch zeitraum {
        case .woche: return zeitraeume.woche
        case .monat: return zeitraeume.monat
        case .jahr: return zeitraeume.jahr
        }
    }
}

struct GeldZeitraeume: Codable, Sendable, Equatable {
    var woche: GeldZahlen
    var monat: GeldZahlen
    var jahr: GeldZahlen
}

struct GeldZahlen: Codable, Sendable, Equatable {
    var einnahmen: Wert
    var ausgaben: Wert
    var differenz: Wert
}

/// Zeitraum der Pille auf Geld.
enum Zeitraum: String, CaseIterable, Sendable, Identifiable {
    case woche, monat, jahr

    var id: String { rawValue }

    var name: String {
        switch self {
        case .woche: return "Woche"
        case .monat: return "Monat"
        case .jahr: return "Jahr"
        }
    }
}

// MARK: - Firmen

struct FirmenDatei: Codable, Sendable, Equatable {
    var nutzer: NutzerAnsicht
    var firmen: [FirmaAnsicht]
}

struct NutzerAnsicht: Codable, Sendable, Equatable {
    var name: String
    var kuerzel: String
}

struct FirmaAnsicht: Codable, Sendable, Equatable, Identifiable {
    var kennung: String
    var name: String
    /// Firmenfarbe als Hex-Wert „#rrggbb“.
    var farbe: String
    /// Buchstabe im Logo.
    var logo: String
    /// „weiss“ oder „schwarz“: was auf der Firmenfarbe mehr Kontrast hat (vom Server bestimmt).
    var logoSchrift: String
    /// Namen der Beispiel-Dateien je Seite.
    var daten: DatenQuellen

    var id: String { kennung }
    var logoSchriftIstWeiss: Bool { logoSchrift == "weiss" }
}

struct DatenQuellen: Codable, Sendable, Equatable {
    var start: String
    var kalender: String
    var ziele: String
    var geld: String
}
