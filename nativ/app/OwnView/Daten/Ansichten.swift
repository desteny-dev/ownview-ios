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
    /// Die eigene Uhr (N14): aus, läuft (seit wann) oder läuft in einer anderen Firma. nil = noch nicht da.
    var uhr: UhrAnsicht?
    var gerade: GeradeDaAnsicht
    var heuteMachbar: MachbarAnsicht
    /// Die Seite Start Version 2 (Auftrag D1, `nativ/DESIGN_START_V2.md`): jede Information genau einmal.
    /// Die Felder oben (N2) bleiben für den Beitrag im Konto-Blatt und auf der Team-Seite.
    var uebersicht: UebersichtAnsicht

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
        uhr: nil,
        gerade: GeradeDaAnsicht(anzahl: .unbekannt, personen: []),
        heuteMachbar: MachbarAnsicht(zustand: .unbekannt, zeilen: []),
        uebersicht: .laedt
    )
}

/// `uhr` aus `start.schema.json`: Zustand und, wenn sie läuft, der Start (ISO 8601). Die App zählt ab `seit` weiter (das ist
/// die einzige Rechnung der App, wie im Web). Ein unbekannter Zustand gilt als „aus“.
struct UhrAnsicht: Codable, Sendable, Equatable {
    enum Zustand: String, Codable, Sendable {
        case aus, laeuft, anderswo
    }

    var zustand: Zustand
    var seit: String?

    init(zustand: Zustand, seit: String? = nil) {
        self.zustand = zustand
        self.seit = seit
    }

    private enum Schluessel: String, CodingKey {
        case zustand, seit
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        zustand = (try behaelter.decodeIfPresent(String.self, forKey: .zustand)).flatMap(Zustand.init(rawValue:)) ?? .aus
        seit = try behaelter.decodeIfPresent(String.self, forKey: .seit)
    }

    func encode(to encoder: any Encoder) throws {
        var behaelter = encoder.container(keyedBy: Schluessel.self)
        try behaelter.encode(zustand, forKey: .zustand)
        try behaelter.encodeIfPresent(seit, forKey: .seit)
    }

    /// Der Start als Zeitpunkt (mit oder ohne Bruchteile der Sekunde); nil, wenn sie nicht läuft.
    var beginn: Date? {
        guard zustand == .laeuft, let seit else { return nil }
        let mitBruch = ISO8601DateFormatter()
        mitBruch.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return mitBruch.date(from: seit) ?? ISO8601DateFormatter().date(from: seit)
    }

    /// Laufende Zeit bis `jetzt` als „H:MM“ (volle Minuten, wie `dauer()` im Web).
    static func dauer(von beginn: Date, bis jetzt: Date) -> String {
        let minuten = max(0, Int((jetzt.timeIntervalSince(beginn) / 60).rounded(.down)))
        return "\(minuten / 60):" + String(format: "%02d", minuten % 60)
    }
}

/// Start Version 2: genau die Form von `uebersicht` aus `nativ/vertrag/start.schema.json`.
struct UebersichtAnsicht: Codable, Sendable, Equatable {
    var hauptziel: UebersichtZiel
    var zeit: UebersichtZeit
    var geld: UebersichtGeld
    var team: UebersichtTeam
    var heute: UebersichtHeute

    /// Alles unbekannt: graue Platzhalter.
    static let laedt = UebersichtAnsicht(
        hauptziel: UebersichtZiel(
            kennung: nil, titel: .unbekannt, fortschritt: .unbekannt, meilensteine: .unbekannt,
            naechster: .unbekannt, naechstesDatum: .unbekannt, naechsterAbstand: .unbekannt
        ),
        zeit: UebersichtZeit(an: true, heute: .unbekannt, woche: .unbekannt),
        geld: UebersichtGeld(an: false, verfuegbar: .unbekannt, veraenderung: .unbekannt, zeitraum: ""),
        team: UebersichtTeam(an: true, da: .unbekannt, gesamt: .unbekannt, text: .unbekannt, personen: []),
        heute: UebersichtHeute(zustand: .unbekannt, termin: nil, aufgaben: [], anzahl: 0)
    )
}

/// Hauptbox: das Hauptziel. Ohne Ziel alles leer (blasse Hauptbox mit Eingang „Ziel“).
struct UebersichtZiel: Codable, Sendable, Equatable {
    var kennung: String?
    var titel: Wert
    /// „31 %“, wert 0 bis 100 (Ring).
    var fortschritt: Wert
    /// „3 von 9 Meilensteinen“.
    var meilensteine: Wert
    var naechster: Wert
    var naechstesDatum: Wert
    var naechsterAbstand: Wert
}

/// Kachel Zeit: der einzige Ort für Stunden.
struct UebersichtZeit: Codable, Sendable, Equatable {
    var an: Bool
    var heute: Wert
    var woche: Wert
}

/// Kachel Geld: der einzige Ort für Euro; `an` nur mit vollem Geld-Recht, sonst nimmt Zeit die ganze Breite.
struct UebersichtGeld: Codable, Sendable, Equatable {
    var an: Bool
    var verfuegbar: Wert
    /// „+1.145,00 €“; das Vorzeichen von `wert` wählt grün oder rot.
    var veraenderung: Wert
    /// „diesen Monat“.
    var zeitraum: String
}

/// Breite Kachel Team.
struct UebersichtTeam: Codable, Sendable, Equatable {
    var an: Bool
    var da: Wert
    var gesamt: Wert
    /// „2 von 6 da“.
    var text: Wert
    /// Nur wer gerade da ist.
    var personen: [UebersichtPerson]
}

struct UebersichtPerson: Codable, Sendable, Equatable, Identifiable {
    var kennung: String
    var name: String
    var vorname: String
    var kuerzel: String
    var ich: Bool
    /// „seit 9:12 da“.
    var seit: Wert

    var id: String { kennung }

    var ansicht: PersonAnsicht {
        PersonAnsicht(kennung: kennung, name: name, vorname: vorname, kuerzel: kuerzel, da: true)
    }
}

/// Karte Heute: der nächste Termin und die Aufgaben von heute.
struct UebersichtHeute: Codable, Sendable, Equatable {
    var zustand: Wert.Zustand
    var termin: TerminBlatt?
    var aufgaben: [UebersichtAufgabe]
    var anzahl: Int
}

struct UebersichtAufgabe: Codable, Sendable, Equatable, Identifiable {
    var kennung: String
    var zielKennung: String
    var titel: String
    /// „45 Min.“
    var dauer: Wert

    var id: String { kennung }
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

struct TerminBlatt: Codable, Sendable, Equatable {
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

/// Geld: die Teile aus `nativ/vertrag/geld.schema.json` (Server, N4), die die App zeigt (Hauptbox, Karte, Knöpfe).
/// Seit D2 liest die App dazu den Namen des Zeitraums (`transaktionen.name`) und die Schulden (Summe, Personen) für die
/// Geld-Box. Seit N10 liest sie auch die Buchungen nach Tagen, die Fixkosten und die Abteilungen für die Unterseiten.
struct GeldAnsicht: Decodable, Sendable, Equatable {
    /// „voll“ oder „teilweise“ (ohne Geld-Recht).
    var zugang: String
    /// „woche“, „monat“ oder „jahr“.
    var zeitraum: String
    var hauptbox: GeldHauptbox
    var karte: GeldKarte
    var knoepfe: GeldKnoepfe
    /// Der gewählte Zeitraum („Dezember 2026“); fehlt er, zeigt das Monatsfeld keinen Namen.
    var transaktionen: GeldZeitraum? = nil
    /// Offene Schulden; fehlen sie oder ist die Summe nicht über 0, zeigt die Box kein Schulden-Feld.
    var schulden: GeldSchulden? = nil
    /// Fixkosten nach Rhythmus (Unterseite „Fixkosten“); fehlen sie, gibt es keine.
    var fixkosten: GeldFixkosten? = nil
    /// Abteilungen mit Budget (Unterseite „Abteilungen“); fehlen sie oder ist die Liste leer, gibt es die Kachel nicht.
    var abteilungen: GeldAbteilungen? = nil
}

/// Aus `transaktionen`: der Name des Zeitraums („Dezember 2026“), die Zahl der Buchungen, der Vergleich und die Tage mit ihren Buchungen.
struct GeldZeitraum: Decodable, Sendable, Equatable {
    var name: String
    /// „6 Buchungen“; leer, solange es keine gibt.
    var anzahl: Wert = .unbekannt
    /// „−1.585,00 € zur Vorwoche“; leer ohne frühere Buchung.
    var vergleich: Wert = .unbekannt
    /// Die Tage, wie sie der Server schickt (neuester zuerst).
    var tage: [GeldTag] = []

    init(name: String, anzahl: Wert = .unbekannt, vergleich: Wert = .unbekannt, tage: [GeldTag] = []) {
        self.name = name
        self.anzahl = anzahl
        self.vergleich = vergleich
        self.tage = tage
    }

    private enum Schluessel: String, CodingKey {
        case name, anzahl, vergleich, tage
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        name = try behaelter.decode(String.self, forKey: .name)
        anzahl = try behaelter.decodeIfPresent(Wert.self, forKey: .anzahl) ?? .unbekannt
        vergleich = try behaelter.decodeIfPresent(Wert.self, forKey: .vergleich) ?? .unbekannt
        tage = try behaelter.decodeIfPresent([GeldTag].self, forKey: .tage) ?? []
    }
}

/// Ein Tag mit seinen Buchungen („9. Dez.“).
struct GeldTag: Decodable, Sendable, Equatable, Identifiable {
    /// „2026-12-09“.
    var tag: String
    var titel: String
    var buchungen: [GeldBuchung]

    var id: String { tag }
}

/// Eine Buchung: Name, Kategorie (`art`), Betrag mit Vorzeichen im Text, Quelle („Import“ oder „Von Hand“).
struct GeldBuchung: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    var art: String
    var betrag: Wert
    /// „ein“ oder „aus“.
    var richtung: String
    /// „Import“ (eingelesen) oder „Von Hand“.
    var herkunft: String
    /// Name der Abteilung (Auftrag D3G, Seite einer Abteilung). Noch nicht in `geld.schema.json`: bis der Server ihn schickt, nil.
    var abteilung: String?
    /// Zahl der angehängten Dokumente (Auftrag D4, `geld.schema.json`); ab 1 zeigt Transaktionen die Büroklammer (D4B).
    var dokumente: Int?

    var id: String { kennung }
}

struct GeldFixkosten: Decodable, Sendable, Equatable {
    var proMonat: Wert
    var proWoche: Wert
    var proJahr: Wert
    var gruppen: [GeldFixGruppe]
}

/// Fixkosten eines Rhythmus („Monatlich“).
struct GeldFixGruppe: Decodable, Sendable, Equatable, Identifiable {
    /// „woche“, „monat“, „quartal“ oder „jahr“.
    var rhythmus: String
    var name: String
    var eintraege: [GeldFixEintrag]

    var id: String { rhythmus }
}

struct GeldFixEintrag: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var art: String
    /// „am 28.“.
    var tag: String
    var betrag: Wert
    var vielleichtBeendet: Bool

    var id: String { "\(name)|\(art)|\(tag)" }
}

struct GeldSchulden: Decodable, Sendable, Equatable {
    var summe: Wert
    var personen: [GeldSchuldPerson]
}

/// Eine Person, der die Firma etwas schuldet, mit den Ausgaben dahinter.
struct GeldSchuldPerson: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var betrag: Wert
    var ausgaben: [GeldSchuldAusgabe] = []

    var id: String { name }

    init(name: String, betrag: Wert, ausgaben: [GeldSchuldAusgabe] = []) {
        self.name = name
        self.betrag = betrag
        self.ausgaben = ausgaben
    }

    private enum Schluessel: String, CodingKey {
        case name, betrag, ausgaben
    }

    init(from decoder: any Decoder) throws {
        let behaelter = try decoder.container(keyedBy: Schluessel.self)
        name = try behaelter.decode(String.self, forKey: .name)
        betrag = try behaelter.decode(Wert.self, forKey: .betrag)
        ausgaben = try behaelter.decodeIfPresent([GeldSchuldAusgabe].self, forKey: .ausgaben) ?? []
    }
}

/// Eine Ausgabe, die jemand für die Firma bezahlt hat („Testgeräte privat“, „9. Dez.“, „120,00 €“).
struct GeldSchuldAusgabe: Decodable, Sendable, Equatable, Identifiable {
    var titel: String
    var datum: String
    var betrag: Wert
    /// Name der Abteilung (Auftrag D3G). Noch nicht in `geld.schema.json`: bis der Server ihn schickt, nil.
    var abteilung: String?

    var id: String { "\(titel)|\(datum)" }
}

struct GeldAbteilungen: Decodable, Sendable, Equatable {
    /// „Dezember 2026“.
    var monat: String
    var ohneAbteilung: Wert
    var liste: [GeldAbteilung]
}

/// Eine Abteilung mit Ausgaben, Budget und dem, was übrig ist („365,00 € übrig“ oder „10,00 € über Budget“).
struct GeldAbteilung: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var ausgaben: Wert
    var budget: Wert
    var uebrig: Wert
    var ueber: Bool

    var id: String { name }
}

struct GeldHauptbox: Decodable, Sendable, Equatable {
    /// „Kapital“; leer, solange kein Kontostand da ist.
    var titel: Wert
    var zahl: Wert
    /// „Kontostand“: Eingang statt Zahl; sonst nil.
    var eingang: String?
    var einnahmen: Wert
    var ausgaben: Wert
    var differenz: Wert
    var schulden: Wert
    var budget: Wert
}

struct GeldKarte: Decodable, Sendable, Equatable {
    var anzahl: Wert
    var arten: [GeldArt]
}

struct GeldArt: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var betrag: Wert

    var id: String { name }
}

struct GeldKnoepfe: Decodable, Sendable, Equatable {
    var fixkosten: Wert
    var schulden: Wert
    var abteilungen: Wert
}

// MARK: - Team

/// Team: genau die Form aus `nativ/vertrag/team.schema.json` (Server, N4).
struct TeamAnsicht: Decodable, Sendable, Equatable {
    var hauptbox: TeamHauptbox
    var personen: [TeamPerson]
    var abteilungen: [TeamAbteilung]
}

struct TeamHauptbox: Decodable, Sendable, Equatable {
    /// „Heute da“.
    var titel: String
    var da: Wert
    var von: Wert
    /// „1 von 3“.
    var text: Wert
    /// „1 abwesend · 1 nicht da“.
    var fehlt: Wert
    /// „Person“: Eingang, wenn jemand allein ist; sonst nil.
    var eingang: String?
}

struct TeamPerson: Decodable, Sendable, Equatable, Identifiable {
    var kennung: String
    var name: String
    var kurzName: String
    var position: String
    var orte: [TeamOrt]
    /// „da“, „abwesend“ oder „nicht da“.
    var anwesenheit: Wert
    /// „seit 10:08 da“.
    var zeit: Wert
    var eingeladen: Bool
    var ich: Bool

    var id: String { kennung }
    var istDa: Bool { anwesenheit.gezeigt == "da" }

    /// Kreis mit Initialen (die Antwort schickt kein Kürzel; wie bei den Ziele-Personen aus dem Namen).
    var ansicht: PersonAnsicht {
        let worte = name.split(separator: " ")
        let kuerzel = worte.prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
        return PersonAnsicht(kennung: kennung, name: name, vorname: kurzName, kuerzel: kuerzel, da: istDa)
    }
}

struct TeamOrt: Decodable, Sendable, Equatable {
    var abteilung: String?
    var rolle: String
}

struct TeamAbteilung: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var personen: Int
    /// „0 von 2“.
    var da: Wert

    var id: String { name }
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
    /// Team-Seite (Auftrag D1); fehlt bei Firmen ohne eigene Beispiel-Datei.
    var team: String?
}
