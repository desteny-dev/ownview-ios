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
    /// Ein fertiger Text ohne Zahl (für Texte der Antwort, die eine Seite wie einen Wert zeigt). Leerer Text: unbekannt.
    static func text(_ text: String) -> Wert {
        text.isEmpty ? .unbekannt : Wert(zustand: .wert, wert: nil, text: text)
    }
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

/// Kalender: genau die Form aus `nativ/vertrag/kalender.schema.json` (Server, N3). Alles kommt fertig gerechnet und geschrieben.
/// Woche und Monat liefern `tage`, das Jahr liefert `monate`.
struct KalenderAnsicht: Decodable, Sendable, Equatable {
    /// Die Zone, in der der Server gerechnet hat (IANA).
    var zeitzone: String
    var zeitraum: Zeitraum
    /// Erster Tag des Zeitraums („2026-11-01“) und heute, beides als Text vom Server.
    var start: String
    var heute: String
    /// Wessen Zeit: Kennung einer Person oder „alle“.
    var person: String
    /// Der Zeitraum in der Steuerzeile („November“).
    var zeitraumText: String
    var hauptbox: KalenderHauptbox
    var tage: [KalenderTag]?
    var monate: [KalenderMonat]?

    /// Der Zeitraum für die Steuerzeile; vor dem Laden unbekannt.
    var zeitraumWert: Wert { .text(zeitraumText) }
}

struct KalenderHauptbox: Decodable, Sendable, Equatable {
    /// „Dieser Monat“.
    var titel: String
    /// Erfasste Zeit im Zeitraum, fertig als Text („5:30“).
    var zeit: Wert
    var laeuft: Wert
    var kapazitaet: Wert
    var pruefen: Wert
    var schnittTitel: String
    var schnitt: Wert
    var naechsterTermin: NaechsterTermin
}

/// Der nächste Termin: keiner oder ein Termin mit Kalenderblatt. In JSON entweder `{"zustand": "leer"}` oder das Objekt.
enum NaechsterTermin: Decodable, Sendable, Equatable {
    /// Noch nicht geladen (kommt nie aus JSON): die Seite zeigt graue Platzhalter.
    case laedt
    case keiner
    case termin(TerminBlatt)

    private enum Schluessel: String, CodingKey {
        case zustand
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        if try behaelter.decodeIfPresent(String.self, forKey: .zustand) == "leer" {
            self = .keiner
        } else {
            self = .termin(try TerminBlatt(from: decoder))
        }
    }

    var termin: TerminBlatt? {
        if case .termin(let blatt) = self {
            return blatt
        }
        return nil
    }
}

struct TerminBlatt: Decodable, Sendable, Equatable {
    var kennung: String
    var datum: String
    var titel: String
    var ganztag: Bool
    /// Oben auf dem Kalenderblatt: „DO“ oder „DEZ“.
    var blattOben: String
    /// Tag auf dem Kalenderblatt („19“).
    var blattTag: Wert
    /// „18:00 – 20:00 · morgen“.
    var unter: String
    /// „Do 19. · 18:00“.
    var wann: String
}

struct KalenderTag: Decodable, Sendable, Equatable, Identifiable {
    var datum: String
    var tag: Int
    var wochentag: String
    var datumText: String
    var heute: Bool
    var zeit: Wert
    var pruefen: Bool
    var termine: [KalenderTermin]
    var fristen: [KalenderFrist]

    var id: String { datum }
}

struct KalenderTermin: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    /// „18:00 – 20:00“ oder „ganztägig“.
    var zeit: String
    var ganztag: Bool?

    var id: String { kennung }
}

struct KalenderFrist: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    /// „knapp“ oder „zu spät“.
    var wort: String?

    var id: String { kennung }
}

struct KalenderMonat: Decodable, Sendable, Equatable, Identifiable {
    var monat: Int
    var name: String
    var nameLang: String
    var zeit: Wert

    var id: Int { monat }
}

/// Ziele: genau die Form aus `nativ/vertrag/ziele.schema.json` (Server, N3).
struct ZieleAnsicht: Decodable, Sendable, Equatable {
    var zeitzone: String
    /// „firma“ oder „team“.
    var bereich: String
    /// Kennung der gewählten Person oder „alle“.
    var person: String
    var filter: ZieleFilter
    var hauptbox: ZieleHauptbox
    var ziele: [ZielKarte]
}

struct ZieleFilter: Decodable, Sendable, Equatable {
    /// Gibt es die Wahl Firma / Mein Team?
    var bereich: Bool
    /// Leer, wenn die Firma nur eine Person hat.
    var personen: [ZielePerson]
}

struct ZielePerson: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var name: String
    var ich: Bool

    var id: String { kennung }

    /// Die Antwort schickt für den Filter kein Kürzel; die Pille zeigt die Anfangsbuchstaben des Namens (Lücke, siehe BERICHT_N1B).
    var ansicht: PersonAnsicht {
        let worte = name.split(separator: " ")
        let kuerzel = worte.prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        return PersonAnsicht(kennung: kennung, name: name, vorname: worte.first.map(String.init) ?? name, kuerzel: kuerzel, da: false)
    }
}

struct ZieleHauptbox: Decodable, Sendable, Equatable {
    var titel: String
    /// Erledigte Schritte in Prozent („13 %“).
    var erledigt: Wert
    /// „1 von 8 erledigt“.
    var erklaerung: String
    var zaehler: ZieleZaehler
    /// Feld „Meine offenen“.
    var meineOffenen: Wert
    var frist: ZieleFrist
}

struct ZieleZaehler: Decodable, Sendable, Equatable {
    var moeglich: Int
    var wartet: Int
    var erledigt: Int
}

/// Zweites Feld der Hauptbox: nichts (leer), „Überfällig“ mit Anzahl, „Nächste Frist“ oder „keine“.
/// In JSON steht die Art im Schlüssel `art`; bei „leer“ nur `{"zustand": "leer"}`.
enum ZieleFrist: Decodable, Sendable, Equatable {
    case leer
    case ueberfaellig(titel: String, anzahl: Wert, zuerst: String, frist: FristAngabe)
    case naechsteFrist(titel: String, zuerst: String, frist: FristAngabe)
    case keine(titel: String, text: String)

    private enum Schluessel: String, CodingKey {
        case art, titel, anzahl, zuerst, frist, text
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        let art = try behaelter.decodeIfPresent(String.self, forKey: .art)
        switch art {
        case "ueberfaellig":
            self = .ueberfaellig(
                titel: try behaelter.decode(String.self, forKey: .titel),
                anzahl: try behaelter.decode(Wert.self, forKey: .anzahl),
                zuerst: try behaelter.decode(String.self, forKey: .zuerst),
                frist: try behaelter.decode(FristAngabe.self, forKey: .frist)
            )
        case "naechsteFrist":
            self = .naechsteFrist(
                titel: try behaelter.decode(String.self, forKey: .titel),
                zuerst: try behaelter.decode(String.self, forKey: .zuerst),
                frist: try behaelter.decode(FristAngabe.self, forKey: .frist)
            )
        case "keine":
            self = .keine(
                titel: try behaelter.decode(String.self, forKey: .titel),
                text: try behaelter.decode(String.self, forKey: .text)
            )
        default:
            self = .leer
        }
    }
}

/// Eine Frist, fertig geschrieben: „2026-11-16“, „16. Nov.“, „2 Tage drüber“ und der Ton („kritisch“, „achtung“, „neutral“).
struct FristAngabe: Decodable, Sendable, Equatable {
    var wert: String
    var datum: String
    var noch: String
    var ton: String
}

/// Ein Ziel oder Schritt mit Unterpunkten (höchstens zwei Ebenen ineinander; tiefer steht `unterziele`).
struct ZielKarte: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    var tiefe: Int
    /// „moeglich“, „wartet“ oder „erledigt“.
    var zustand: String
    var erledigt: Bool
    /// „1 / 3“; leer bei einem Schritt ohne Zahl.
    var stand: Wert
    var zaehler: ZielZahl?
    var frist: FristAngabe?
    var fristZu: FristAngabe?
    var wartetAuf: [String]?
    var unterziele: Int?
    var fokus: Bool?
    var meins: Bool?
    var hauptziel: Bool?
    var kinder: [ZielKarte]

    var id: String { kennung }
}

struct ZielZahl: Decodable, Sendable, Equatable {
    var ist: Double
    var soll: Double
    var einheit: String?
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
enum Zeitraum: String, Decodable, CaseIterable, Sendable, Identifiable {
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

/// Genau die Form aus `nativ/vertrag/firmen.schema.json` (Server, N2).
struct FirmenDatei: Codable, Sendable, Equatable {
    var nutzer: NutzerAnsicht
    /// Kennung der zuletzt gewählten Firma (wie im Web); `null` ohne Firma.
    var gewaehlt: String?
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
    /// „initiale“, „initialen“, „symbol“ oder „bild“ (bei „bild“ zeigt die App bis auf Weiteres den Buchstaben).
    var logoArt: String
    /// Nur bei `logoArt` „symbol“: der Name des Symbols.
    var logoSymbol: String?
    /// „weiss“ oder „schwarz“: was auf der Firmenfarbe mehr Kontrast hat (vom Server bestimmt).
    var logoSchrift: String
    /// Firma nur über die Holding sichtbar (nur lesen).
    var nurLesen: Bool
    /// Kennung der Holding, zu der die Firma gehört (nur bei Töchtern). Das Firmen-Menü gruppiert danach.
    var holding: String?
    /// Namen der Beispiel-Dateien je Seite. Nur in den Beispiel-Dateien: Der Server schickt es nicht.
    var daten: DatenQuellen?

    var id: String { kennung }
    var logoSchriftIstWeiss: Bool { logoSchrift == "weiss" }
}

struct DatenQuellen: Codable, Sendable, Equatable {
    var start: String
    var kalender: String
    var ziele: String
    var geld: String
}
