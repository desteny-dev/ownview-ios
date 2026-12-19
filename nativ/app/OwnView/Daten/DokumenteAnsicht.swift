import Foundation

// Auftrag D4: die Seite Dokumente (Rechnungen, Belege, Verträge, Sonstiges je Firma). Die Form der Daten steht in
// `nativ/vertrag/dokumente.schema.json`: GET /api/app/v1/firmen/<id>/dokumente liefert die Seite fertig geschrieben, die App
// zeigt `text`. Hier: die Typen, die Wege beim Server, der Inhalt beim Hochladen (multipart/form-data mit `kennung`) und beim
// Ändern, und die Rechnung, mit der die Beispiel-Quelle (Katalog, Vorführung, Tests ohne Sitzung) den Server nachstellt.
// Nur Foundation: dieselbe Datei läuft in den Linux-Tests am PC (`node nativ/werkzeug/swift_sitzung.mjs --dokumente`).

// MARK: - Arten und Filter

/// Die Art eines Dokuments.
enum DokumentArt: String, Codable, CaseIterable, Sendable, Identifiable, Hashable {
    case rechnung, beleg, vertrag, sonstiges

    var id: String { rawValue }

    /// „Rechnung“, „Beleg“, „Vertrag“, „Sonstiges“ (wie `artName` vom Server).
    var name: String {
        switch self {
        case .rechnung: return "Rechnung"
        case .beleg: return "Beleg"
        case .vertrag: return "Vertrag"
        case .sonstiges: return "Sonstiges"
        }
    }

    /// Mehrzahl für den Filter („Rechnungen“).
    var mehrzahl: String {
        switch self {
        case .rechnung: return "Rechnungen"
        case .beleg: return "Belege"
        case .vertrag: return "Verträge"
        case .sonstiges: return "Sonstiges"
        }
    }

    /// Symbol (SF Symbols) im Vorschaufeld, solange es kein Vorschaubild gibt.
    var symbol: String {
        switch self {
        case .rechnung: return "doc.text"
        case .beleg: return "receipt"
        case .vertrag: return "signature"
        case .sonstiges: return "doc"
        }
    }
}

/// Der Filter der Art in der Filterzeile: Alle, Rechnungen, Belege, Verträge (Sonstiges nur, wenn es welche gibt).
enum DokumentFilterArt: String, CaseIterable, Sendable, Identifiable, Hashable {
    case alle, rechnung, beleg, vertrag, sonstiges

    var id: String { rawValue }

    var name: String {
        switch self {
        case .alle: return "Alle"
        case .rechnung: return DokumentArt.rechnung.mehrzahl
        case .beleg: return DokumentArt.beleg.mehrzahl
        case .vertrag: return DokumentArt.vertrag.mehrzahl
        case .sonstiges: return DokumentArt.sonstiges.mehrzahl
        }
    }

    /// Die Art, auf die der Filter einschränkt; `alle`: keine.
    var art: DokumentArt? { DokumentArt(rawValue: rawValue) }

    /// Die Wahl im Menü: immer Alle, Rechnungen, Belege, Verträge; Sonstiges nur mit mindestens einem Dokument dieser Art
    /// (oder wenn es gerade gewählt ist).
    static func angeboten(_ ansicht: DokumenteAnsicht, gewaehlt: DokumentFilterArt) -> [DokumentFilterArt] {
        let sonstige = ansicht.filter.arten.first { $0.art == DokumentFilterArt.sonstiges.rawValue }?.anzahl ?? 0
        return allCases.filter { $0 != .sonstiges || sonstige > 0 || gewaehlt == .sonstiges }
    }
}

/// Der Zeitraum (nach Tag des Hochladens): Immer, Woche, Monat, Jahr.
enum DokumentZeitraum: String, CaseIterable, Sendable, Identifiable, Hashable {
    case alle, woche, monat, jahr

    var id: String { rawValue }

    var name: String {
        switch self {
        case .alle: return "Immer"
        case .woche: return "Woche"
        case .monat: return "Monat"
        case .jahr: return "Jahr"
        }
    }
}

// MARK: - Die Ansicht (dokumente.schema.json)

/// GET /api/app/v1/firmen/<id>/dokumente: die Seite fertig zum Anzeigen.
struct DokumenteAnsicht: Decodable, Sendable, Equatable {
    var zugang: String
    /// Gewählter Filter („alle“, „rechnung“ …) und Zeitraum („alle“, „woche“ …), wie der Server sie verstanden hat.
    var art: String
    var zeitraum: String
    /// „2026-12-10“.
    var heute: String
    var von: String?
    var bis: String?
    /// „Dezember 2026“, „Woche 51“ oder „Alle Dokumente“.
    var name: String
    /// true: die Firma hat noch kein einziges Dokument (die Seite zeigt die leere Hauptbox).
    var leer: Bool
    var hauptbox: DokumenteHauptbox
    var filter: DokumenteFilter
    /// Neueste zuerst.
    var dokumente: [DokumentEintrag]
    /// Die neuesten Buchungen der Firma (höchstens 50) zum Anhängen.
    var buchungen: [DokumentBuchung]

    /// Noch nichts geladen: graue Platzhalter.
    static let laedt = DokumenteAnsicht(
        zugang: "voll", art: "alle", zeitraum: "alle", heute: "", von: nil, bis: nil, name: "", leer: false,
        hauptbox: DokumenteHauptbox(titel: "Dokumente", zahl: .unbekannt, unter: .unbekannt),
        filter: DokumenteFilter(arten: [], zeitraeume: []), dokumente: [], buchungen: []
    )

    var istGeladen: Bool { !heute.isEmpty }
}

struct DokumenteHauptbox: Decodable, Sendable, Equatable {
    var titel: String
    /// Zahl der gezeigten Dokumente (nach Filter); leer ohne jedes Dokument.
    var zahl: Wert
    /// „3 Dokumente · 1,2 MB“; leer ohne jedes Dokument.
    var unter: Wert
}

struct DokumenteFilter: Decodable, Sendable, Equatable {
    var arten: [DokumenteArtAnzahl]
    var zeitraeume: [DokumenteZeitraumName]
}

struct DokumenteArtAnzahl: Decodable, Sendable, Equatable {
    var art: String
    var name: String
    var anzahl: Int
}

struct DokumenteZeitraumName: Decodable, Sendable, Equatable {
    var zeitraum: String
    var name: String
}

/// Ein Dokument der Liste.
struct DokumentEintrag: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var kennung: String
    var name: String
    var art: String
    /// „Rechnung“.
    var artName: String
    /// „pdf“, „jpeg“, „png“ oder „heic“ (am Inhalt erkannt).
    var typ: String
    /// Tag des Hochladens („2026-12-10“) und „10. Dez.“.
    var datum: String
    var datumText: String
    /// „340 KB“.
    var groesse: String
    var bytes: Int
    /// true: es gibt ein Vorschaubild unter …/dokumente/<kennung>/vorschau.
    var vorschau: Bool
    /// Die Buchung, an der das Dokument hängt (Büroklammer), oder nil.
    var buchung: DokumentBuchung?

    var id: String { kennung }

    func hash(into hasher: inout Hasher) { hasher.combine(kennung) }

    var dokumentArt: DokumentArt { DokumentArt(rawValue: art) ?? .sonstiges }

    /// Zweite Zeile in der Liste: „Rechnung · 10. Dez. · 193 Byte“.
    var unterzeile: String { [artName, datumText, groesse].filter { !$0.isEmpty }.joined(separator: " · ") }

    /// Ein Bild (JPG, PNG, HEIC) zeigt die App selbst groß; ein PDF über PDFKit.
    var istBild: Bool { typ != "pdf" }
}

/// Eine Buchung in Kurzform (dieselbe Kennung wie in geld.schema.json: „a:…“ Ausgabe, „e:…“ Einnahme, „r:…“ Erstattung).
struct DokumentBuchung: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var kennung: String
    var titel: String
    var datum: String
    /// „23. Nov.“.
    var datumText: String
    /// Mit Vorzeichen: „−310,00 €“.
    var betrag: Wert

    var id: String { kennung }

    func hash(into hasher: inout Hasher) { hasher.combine(kennung) }

    /// „Mehl · 4. Dez. · −310,00 €“.
    var zeile: String { [titel, datumText, betrag.gezeigt ?? ""].filter { !$0.isEmpty }.joined(separator: " · ") }

    /// „Mehl · −310,00 €“: kurz für die Zeile „Buchung“ (passt auch auf das kleine iPhone; Lauf 50505503383 schnitt die lange Form ab).
    var kurz: String { [titel, betrag.gezeigt ?? ""].filter { !$0.isEmpty }.joined(separator: " · ") }
}


/// Antwort auf POST …/dokumente (hochladen) und POST …/dokumente/<kennung> (ändern, löschen, wiederherstellen).
struct DokumentAntwort: Decodable, Sendable, Equatable {
    var dokument: DokumentEintrag
    var aktion: String?
    /// Nach „loeschen“: bis wann (ms seit 1970) der Server das Dokument zurückholt.
    var rueckgaengigBis: Double?
}

// MARK: - Regeln

enum DokumenteRegel {
    /// Höchstens 20 MB je Datei (wie der Server, 413 darüber).
    static let hoechstBytes = 20 * 1024 * 1024
    /// Höchstens 120 Zeichen im Namen.
    static let hoechstName = 120
    /// So lange bietet die App nach dem Löschen „Rückgängig“ (VORGABE §9, E6).
    static let rueckgaengigSekunden: TimeInterval = 5

    /// Erkennt die Art einer Datei am Inhalt (wie `typErkennen` beim Server): PDF, JPEG, PNG, HEIC; sonst nil.
    static func typ(_ daten: Data) -> String? {
        let b = [UInt8](daten.prefix(12))
        func text(_ von: Int, _ bis: Int) -> String { String(decoding: b[von..<bis], as: UTF8.self) }
        if b.count >= 5, text(0, 5) == "%PDF-" { return "pdf" }
        if b.count >= 3, b[0] == 0xFF, b[1] == 0xD8, b[2] == 0xFF { return "jpeg" }
        if b.count >= 8, b[0] == 0x89, text(1, 4) == "PNG", b[4] == 0x0D, b[5] == 0x0A, b[6] == 0x1A, b[7] == 0x0A { return "png" }
        let heic: Set<String> = ["heic", "heix", "hevc", "hevx", "heim", "heis", "mif1", "msf1"]
        if b.count >= 12, text(4, 8) == "ftyp", heic.contains(text(8, 12)) { return "heic" }
        return nil
    }

    /// MIME-Art zum Typ.
    static func mime(_ typ: String) -> String {
        switch typ {
        case "pdf": return "application/pdf"
        case "jpeg": return "image/jpeg"
        case "png": return "image/png"
        default: return "image/heic"
        }
    }

    /// Endung zum Typ.
    static func endung(_ typ: String) -> String {
        switch typ {
        case "pdf": return "pdf"
        case "jpeg": return "jpg"
        case "png": return "png"
        default: return "heic"
        }
    }

    /// Ob eine Datei hochgeladen werden darf; sonst der Satz dazu (wie die Sätze der Website).
    static func pruefe(_ daten: Data) -> String? {
        if daten.isEmpty { return "Die Datei ist leer." }
        if daten.count > hoechstBytes { return "Die Datei ist zu groß. Erlaubt sind höchstens 20 MB." }
        if typ(daten) == nil { return "Diese Datei geht nicht. Erlaubt sind PDF, JPG, PNG und HEIC." }
        return nil
    }

    /// „340 KB“, „1,2 MB“ (wie `groesseText` beim Server: 1 KB = 1000 Byte, deutsche Schreibweise).
    static func groesseText(_ bytes: Int) -> String {
        if bytes < 1000 { return "\(bytes) Byte" }
        if bytes < 1_000_000 { return "\(punkte(max(1, Int((Double(bytes) / 1000).rounded())))) KB" }
        let zehntel = Int((Double(bytes) / 100_000).rounded())
        let ganz = zehntel / 10
        let rest = zehntel % 10
        return rest == 0 ? "\(punkte(ganz)) MB" : "\(punkte(ganz)),\(rest) MB"
    }

    private static func punkte(_ zahl: Int) -> String {
        let ziffern = String(zahl)
        var teile: [String] = []
        var ende = ziffern.endIndex
        while ende > ziffern.startIndex {
            let anfang = ziffern.index(ende, offsetBy: -3, limitedBy: ziffern.startIndex) ?? ziffern.startIndex
            teile.insert(String(ziffern[anfang..<ende]), at: 0)
            ende = anfang
        }
        return teile.joined(separator: ".")
    }

    /// „1 Dokument“, „3 Dokumente“.
    static func anzahlText(_ anzahl: Int) -> String { "\(anzahl) " + (anzahl == 1 ? "Dokument" : "Dokumente") }

    /// Name ohne Endung und ohne Steuerzeichen, höchstens 120 Zeichen; leer: „Dokument“ (wie der Server).
    static func name(ausDatei datei: String) -> String {
        var name = datei
        if let punkt = name.lastIndex(of: "."), punkt > name.startIndex {
            name = String(name[..<punkt])
        }
        return bereinigt(name)
    }

    static func bereinigt(_ text: String) -> String {
        let ohneSteuer = String(text.unicodeScalars.map { CharacterSet.controlCharacters.contains($0) ? " " : Character($0) })
        let gekuerzt = ohneSteuer.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        let name = String(gekuerzt.prefix(hoechstName))
        return name.isEmpty ? "Dokument" : name
    }
}

// MARK: - Wege beim Server

/// Die Wege der Seite Dokumente beim Server (alle unter /api/app/v1/firmen/<id>/dokumente).
enum DokumenteWeg {
    private static let erlaubt = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    private static func teil(_ text: String) -> String { text.addingPercentEncoding(withAllowedCharacters: erlaubt) ?? text }

    static func basis(_ firma: String) -> String { "/api/app/v1/firmen/\(teil(firma))/dokumente" }

    /// Die Seite; ohne Filter ohne Abfrage (so liefert der Server die Vorgabe „alle“/„alle“).
    static func liste(firma: String, art: DokumentFilterArt, zeitraum: DokumentZeitraum) -> String {
        var werte: [String] = []
        if art != .alle { werte.append("art=\(art.rawValue)") }
        if zeitraum != .alle { werte.append("zeitraum=\(zeitraum.rawValue)") }
        return basis(firma) + (werte.isEmpty ? "" : "?" + werte.joined(separator: "&"))
    }

    /// Die Datei selbst (PDF, JPG, PNG, HEIC).
    static func datei(firma: String, kennung: String) -> String { basis(firma) + "/" + teil(kennung) }

    /// Das Vorschaubild (oder 404).
    static func vorschau(firma: String, kennung: String) -> String { datei(firma: firma, kennung: kennung) + "/vorschau" }

    /// Ändern, löschen, wiederherstellen (POST mit JSON).
    static func aktion(firma: String, kennung: String) -> String { datei(firma: firma, kennung: kennung) }
}

// MARK: - Hochladen und Ändern

/// Ein Dokument zum Hochladen: `kennung` (UUID je Vorgang) macht eine Wiederholung nach einem Netzfehler harmlos: der Server
/// legt mit derselben Kennung nichts Neues an und antwortet gleich.
struct DokumentHochladen: Sendable, Equatable {
    var datei: Data
    var dateiName: String
    var vorschau: Data?
    var name: String
    var art: DokumentArt
    var buchung: String?
    var kennung: String

    init(datei: Data, dateiName: String, vorschau: Data? = nil, name: String? = nil, art: DokumentArt, buchung: String? = nil,
         kennung: String = DokumentHochladen.neueKennung()) {
        self.datei = datei
        self.dateiName = dateiName
        self.vorschau = vorschau
        self.name = DokumenteRegel.bereinigt(name ?? DokumenteRegel.name(ausDatei: dateiName))
        self.art = art
        self.buchung = buchung
        self.kennung = kennung
    }

    static func neueKennung() -> String { UUID().uuidString.lowercased() }

    var typ: String { DokumenteRegel.typ(datei) ?? "pdf" }

    /// Kopf `Content-Type` zum Inhalt.
    static func inhaltsArt(grenze: String) -> String { "multipart/form-data; boundary=\(grenze)" }

    /// Der Inhalt als multipart/form-data: datei, vorschau?, name, art, buchung?, kennung (die Felder, die der Server kennt).
    func koerper(grenze: String) -> Data {
        var daten = Data()
        func zeile(_ text: String) { daten.append(Data((text + "\r\n").utf8)) }
        func feld(_ name: String, _ wert: String) {
            zeile("--\(grenze)")
            zeile("Content-Disposition: form-data; name=\"\(name)\"")
            zeile("")
            zeile(wert)
        }
        func datei(_ name: String, _ dateiName: String, _ mime: String, _ inhalt: Data) {
            zeile("--\(grenze)")
            zeile("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(Self.sicher(dateiName))\"")
            zeile("Content-Type: \(mime)")
            zeile("")
            daten.append(inhalt)
            zeile("")
        }
        datei("datei", dateiName, DokumenteRegel.mime(typ), self.datei)
        if let vorschau, let vorschauTyp = DokumenteRegel.typ(vorschau) {
            datei("vorschau", "vorschau." + DokumenteRegel.endung(vorschauTyp), DokumenteRegel.mime(vorschauTyp), vorschau)
        }
        feld("name", name)
        feld("art", art.rawValue)
        if let buchung { feld("buchung", buchung) }
        feld("kennung", kennung)
        zeile("--\(grenze)--")
        return daten
    }

    /// Dateiname im Kopf ohne Anführungszeichen, Zeilenumbrüche und Rückstriche (nur ASCII-sicher).
    private static func sicher(_ name: String) -> String {
        let ohne = name.unicodeScalars.map { zeichen -> String in
            switch zeichen {
            case "\"", "\r", "\n": return "_"
            case "\u{5C}": return "_"
            default: return zeichen.isASCII ? String(zeichen) : "_"
            }
        }
        return ohne.joined()
    }
}

/// POST …/dokumente/<kennung>: ändern (Name, Art, Buchung oder lösen), löschen, wiederherstellen.
enum DokumentAenderung: Encodable, Sendable, Equatable {
    case name(String)
    case art(DokumentArt)
    /// nil: von der Buchung lösen.
    case buchung(String?)
    case loeschen
    case wiederherstellen

    private enum Schluessel: String, CodingKey { case aktion, name, art, buchung }

    func encode(to encoder: any Encoder) throws {
        var behaelter = encoder.container(keyedBy: Schluessel.self)
        switch self {
        case .name(let name):
            try behaelter.encode("aendern", forKey: .aktion)
            try behaelter.encode(DokumenteRegel.bereinigt(name), forKey: .name)
        case .art(let art):
            try behaelter.encode("aendern", forKey: .aktion)
            try behaelter.encode(art.rawValue, forKey: .art)
        case .buchung(let kennung):
            try behaelter.encode("aendern", forKey: .aktion)
            if let kennung { try behaelter.encode(kennung, forKey: .buchung) } else { try behaelter.encodeNil(forKey: .buchung) }
        case .loeschen:
            try behaelter.encode("loeschen", forKey: .aktion)
        case .wiederherstellen:
            try behaelter.encode("wiederherstellen", forKey: .aktion)
        }
    }
}

// MARK: - Rechnung der Beispiel-Quelle

/// Stellt den Server für die Beispiel-Quelle nach: Filter nach Art und Zeitraum, Zahlen der Hauptbox und der Filter.
enum DokumenteRechnung {
    /// Die Seite aus allen Dokumenten der Firma (`alle`, neueste zuerst) für Art und Zeitraum, gerechnet um `alle.heute`.
    static func ansicht(_ alle: DokumenteAnsicht, art: DokumentFilterArt, zeitraum: DokumentZeitraum) -> DokumenteAnsicht {
        var neu = alle
        let grenzen = zeitraum == .alle ? nil : Self.grenzen(zeitraum, um: alle.heute)
        let imZeitraum = alle.dokumente.filter { eintrag in
            guard let grenzen else { return true }
            return eintrag.datum >= grenzen.von && eintrag.datum <= grenzen.bis
        }
        let gezeigt = imZeitraum.filter { art == .alle || $0.art == art.rawValue }
        let bytes = gezeigt.reduce(0) { $0 + $1.bytes }
        neu.art = art.rawValue
        neu.zeitraum = zeitraum.rawValue
        neu.von = grenzen?.von
        neu.bis = grenzen?.bis
        neu.name = grenzen?.name ?? "Alle Dokumente"
        neu.leer = alle.dokumente.isEmpty
        neu.dokumente = gezeigt
        neu.hauptbox = alle.dokumente.isEmpty
            ? DokumenteHauptbox(titel: "Dokumente", zahl: .leer, unter: .leer)
            : DokumenteHauptbox(
                titel: "Dokumente",
                zahl: Wert(zustand: .wert, wert: Double(gezeigt.count), text: String(gezeigt.count)),
                unter: Wert(zustand: .wert, wert: Double(bytes),
                            text: DokumenteRegel.anzahlText(gezeigt.count) + " · " + DokumenteRegel.groesseText(bytes))
            )
        neu.filter.arten = [DokumenteArtAnzahl(art: "alle", name: "Alle", anzahl: imZeitraum.count)]
            + DokumentArt.allCases.map { art in
                DokumenteArtAnzahl(art: art.rawValue, name: art.mehrzahl, anzahl: imZeitraum.filter { $0.art == art.rawValue }.count)
            }
        neu.filter.zeitraeume = DokumentZeitraum.allCases.map { DokumenteZeitraumName(zeitraum: $0.rawValue, name: $0.name) }
        return neu
    }

    /// Erster und letzter Tag des Zeitraums um `tag` („2026-12-10“): Woche ab Montag, Monat, Jahr; dazu sein Name.
    static func grenzen(_ zeitraum: DokumentZeitraum, um tag: String) -> (von: String, bis: String, name: String)? {
        var kalender = Calendar(identifier: .iso8601)
        kalender.timeZone = TimeZone(identifier: "UTC")!
        let teile = tag.split(separator: "-").compactMap { Int($0) }
        guard teile.count == 3,
              let datum = kalender.date(from: DateComponents(year: teile[0], month: teile[1], day: teile[2])) else { return nil }
        let einheit: Calendar.Component
        switch zeitraum {
        case .alle: return nil
        case .woche: einheit = .weekOfYear
        case .monat: einheit = .month
        case .jahr: einheit = .year
        }
        guard let bereich = kalender.dateInterval(of: einheit, for: datum),
              let letzter = kalender.date(byAdding: .day, value: -1, to: bereich.end) else { return nil }
        let name: String
        switch zeitraum {
        case .woche: name = "Woche \(kalender.component(.weekOfYear, from: datum))"
        case .monat: name = "\(monate[kalender.component(.month, from: datum) - 1]) \(kalender.component(.year, from: datum))"
        default: name = String(kalender.component(.year, from: datum))
        }
        return (text(bereich.start, kalender), text(letzter, kalender), name)
    }

    private static let monate = ["Januar", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober",
                                 "November", "Dezember"]
    private static let monateKurz = ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sep.", "Okt.", "Nov.", "Dez."]

    private static func text(_ datum: Date, _ kalender: Calendar) -> String {
        let teile = kalender.dateComponents([.year, .month, .day], from: datum)
        return String(format: "%04d-%02d-%02d", teile.year ?? 0, teile.month ?? 0, teile.day ?? 0)
    }

    /// „10. Dez.“ aus „2026-12-10“ (wie `datum` beim Server im laufenden Jahr).
    static func tagText(_ tag: String) -> String {
        let teile = tag.split(separator: "-").compactMap { Int($0) }
        guard teile.count == 3, (1...12).contains(teile[1]) else { return tag }
        return "\(teile[2]). \(monateKurz[teile[1] - 1])"
    }

    /// Ein neuer Eintrag nach dem Hochladen (nur Beispiel-Quelle; beim Server macht ihn der Server).
    static func neuerEintrag(_ hochladen: DokumentHochladen, heute: String, buchungen: [DokumentBuchung]) -> DokumentEintrag {
        DokumentEintrag(
            kennung: "dok-" + hochladen.kennung, name: hochladen.name, art: hochladen.art.rawValue, artName: hochladen.art.name,
            typ: hochladen.typ, datum: heute, datumText: tagText(heute), groesse: DokumenteRegel.groesseText(hochladen.datei.count),
            bytes: hochladen.datei.count, vorschau: hochladen.vorschau != nil,
            buchung: hochladen.buchung.flatMap { kennung in buchungen.first { $0.kennung == kennung } }
        )
    }

    /// Ein Eintrag nach einer Änderung (nur Beispiel-Quelle).
    static func geaendert(_ eintrag: DokumentEintrag, _ aenderung: DokumentAenderung, buchungen: [DokumentBuchung]) -> DokumentEintrag {
        var neu = eintrag
        switch aenderung {
        case .name(let name): neu.name = DokumenteRegel.bereinigt(name)
        case .art(let art):
            neu.art = art.rawValue
            neu.artName = art.name
        case .buchung(let kennung): neu.buchung = kennung.flatMap { k in buchungen.first { $0.kennung == k } }
        case .loeschen, .wiederherstellen: break
        }
        return neu
    }
}
