import Foundation

// Auftrag N12: die Rechenteile des Verlaufs (nur Foundation, damit sie am PC unter Linux getestet werden können).
// Der Verlauf kommt in der Form, in der der Server ihn schon für die Web-App liefert (`GET /api/firmen/<id>?bereich=verlauf`,
// app/protokoll.ts `ProtokollEintrag`): ein Eintrag je Änderung mit Zeit in Millisekunden. Die App sortiert nicht um und rechnet
// keine Zahlen, sie ordnet nur nach Tagen (neuester zuerst) und schreibt Tag und Uhrzeit. Tag, Monat und Wochentag stehen
// hier fest auf Deutsch, damit iPhone und Linux dasselbe schreiben (nicht aus der Systemsprache).

/// Eine Änderung: wer hat wann was geändert (Form wie `ProtokollEintrag` der Web-App).
struct VerlaufEintrag: Codable, Sendable, Equatable, Identifiable {
    var id: Int
    /// Zeitpunkt in Millisekunden seit 1970.
    var zeit: Double
    /// Name der Person, bei einer KI-Verbindung „Mara über Claude“.
    var wer: String
    /// „person“, „schluessel“ oder „system“.
    var werArt: String
    var text: String
    /// „zeit“, „geld“, „ziele“, „kalender“, „team“ oder „einstellungen“ (wer ihn sehen darf; die App wählt daran das Symbol).
    var bereich: String
}

/// Die Antwort des Servers: eine Seite Einträge, `weiter` = Zeit, ab der die nächste ältere Seite beginnt (`vor=`), oder nil.
struct VerlaufAntwort: Codable, Sendable, Equatable {
    var eintraege: [VerlaufEintrag]
    var weiter: Double?
}

/// Eine Zeile mit der fertig geschriebenen Uhrzeit.
struct VerlaufZeile: Sendable, Equatable, Identifiable {
    var eintrag: VerlaufEintrag
    /// „gerade eben“ oder „14:02“.
    var wann: String
    var id: Int { eintrag.id }
}

/// Ein Tag mit seinen Zeilen, neueste zuerst.
struct VerlaufTag: Sendable, Equatable, Identifiable {
    /// „2026-12-10“ (eindeutig, auch über Jahre).
    var id: String
    /// „Heute“, „Gestern“ oder „Do., 3. Dez.“ (anderes Jahr: „3. Dez. 2025“).
    var titel: String
    var zeilen: [VerlaufZeile]
}

enum VerlaufRechnung {
    /// Eine Minute: so kurz her heißt „gerade eben“ (wie in der Web-App).
    static let geradeEben: Double = 60_000

    private static let wochentage = ["So.", "Mo.", "Di.", "Mi.", "Do.", "Fr.", "Sa."]
    private static let monate = ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."]

    private static func kalender(_ zone: TimeZone) -> Calendar {
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = zone
        return kalender
    }

    private static func datum(_ millisekunden: Double) -> Date {
        Date(timeIntervalSince1970: millisekunden / 1000)
    }

    /// Die neueste Änderung zuerst; bei gleicher Zeit die mit der größeren Nummer (später gespeichert) zuerst.
    static func neuesteZuerst(_ eintraege: [VerlaufEintrag]) -> [VerlaufEintrag] {
        eintraege.sorted { a, b in a.zeit != b.zeit ? a.zeit > b.zeit : a.id > b.id }
    }

    /// Ordnet nach Tagen (in `zone`), neuester Tag zuerst, darin neueste Zeile zuerst. `jetzt` in Millisekunden.
    static func gruppiere(_ eintraege: [VerlaufEintrag], jetzt: Double, zone: TimeZone) -> [VerlaufTag] {
        let kalender = kalender(zone)
        let heute = kalender.dateComponents([.year, .month, .day], from: datum(jetzt))
        var tage: [VerlaufTag] = []
        for eintrag in neuesteZuerst(eintraege) {
            let teile = kalender.dateComponents([.year, .month, .day], from: datum(eintrag.zeit))
            let schluessel = tagSchluessel(teile)
            let zeile = VerlaufZeile(eintrag: eintrag, wann: wann(eintrag.zeit, jetzt: jetzt, zone: zone))
            if let letzter = tage.indices.last, tage[letzter].id == schluessel {
                tage[letzter].zeilen.append(zeile)
            } else {
                tage.append(VerlaufTag(id: schluessel, titel: tagTitel(teile, heute: heute, kalender: kalender), zeilen: [zeile]))
            }
        }
        return tage
    }

    /// Hängt die nächste ältere Seite an; ein Eintrag, den es schon gibt (gleiche Nummer), bleibt einmal.
    static func zusammen(_ alt: [VerlaufEintrag], _ neu: [VerlaufEintrag]) -> [VerlaufEintrag] {
        let vorhanden = Set(alt.map(\.id))
        return alt + neu.filter { !vorhanden.contains($0.id) }
    }

    /// „gerade eben“ in der ersten Minute, sonst die Uhrzeit „14:02“ in `zone`.
    static func wann(_ zeit: Double, jetzt: Double, zone: TimeZone) -> String {
        if jetzt - zeit < geradeEben && jetzt - zeit > -geradeEben { return "gerade eben" }
        return uhrzeit(zeit, zone: zone)
    }

    static func uhrzeit(_ zeit: Double, zone: TimeZone) -> String {
        let teile = kalender(zone).dateComponents([.hour, .minute], from: datum(zeit))
        let stunde = teile.hour ?? 0
        let minute = teile.minute ?? 0
        return (stunde < 10 ? "0" : "") + String(stunde) + ":" + (minute < 10 ? "0" : "") + String(minute)
    }

    private static func tagSchluessel(_ teile: DateComponents) -> String {
        let jahr = teile.year ?? 0
        let monat = teile.month ?? 0
        let tag = teile.day ?? 0
        return String(jahr) + "-" + (monat < 10 ? "0" : "") + String(monat) + "-" + (tag < 10 ? "0" : "") + String(tag)
    }

    private static func tagTitel(_ teile: DateComponents, heute: DateComponents, kalender: Calendar) -> String {
        if tagSchluessel(teile) == tagSchluessel(heute) { return "Heute" }
        if let heuteTag = kalender.date(from: heute), let gestern = kalender.date(byAdding: .day, value: -1, to: heuteTag),
           tagSchluessel(kalender.dateComponents([.year, .month, .day], from: gestern)) == tagSchluessel(teile) {
            return "Gestern"
        }
        guard let tag = kalender.date(from: teile), let jahr = teile.year, let monat = teile.month, let nr = teile.day else { return tagSchluessel(teile) }
        let monatName = monate[max(0, min(11, monat - 1))]
        if jahr != heute.year { return "\(nr). \(monatName) \(jahr)" }
        let wochentag = wochentage[max(0, min(6, kalender.component(.weekday, from: tag) - 1))]
        return "\(wochentag), \(nr). \(monatName)"
    }

    /// Das Symbol zu einem Bereich (SF Symbols); unbekannter Bereich: Stift.
    static func symbol(_ bereich: String) -> String {
        switch bereich {
        case "zeit": return "clock"
        case "geld": return "eurosign"
        case "ziele": return "flag"
        case "kalender": return "calendar"
        case "team": return "person.2"
        case "einstellungen": return "gearshape"
        default: return "pencil"
        }
    }

    /// Der Pfad der Abfrage (wie in der Web-App `abfrage()`): `vor` = `weiter` der letzten Seite.
    static func pfad(firma: String, vor: Double? = nil, anzahl: Int = 30) -> String {
        // Wie `encodeURIComponent`: auch „/“ wird verschlüsselt.
        let erlaubt = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.~")
        let kennung = firma.addingPercentEncoding(withAllowedCharacters: erlaubt) ?? firma
        var pfad = "/api/firmen/\(kennung)?bereich=verlauf&anzahl=\(anzahl)"
        if let vor { pfad += "&vor=\(Int64(vor))" }
        return pfad
    }

    /// Liest die Antwort des Servers.
    static func lies(_ daten: Data) throws -> VerlaufAntwort {
        try JSONDecoder().decode(VerlaufAntwort.self, from: daten)
    }
}
