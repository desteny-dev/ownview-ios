import Foundation

// Die Datumsrechnung des Kalenders (Auftrag N8). Sie kommt ohne `Calendar`, `Date` und Zeitzone aus: Ein Tag ist hier nur
// Jahr, Monat, Tag (so schreibt ihn auch der Server, „2026-12-01“), damit kein Zeitzonen-Fehler einen Tag verschiebt.
// Die Texte (Monatsnamen, „Dienstag, 1. Dez.“) schreiben sie genau so, wie der Server sie schreibt (de-AT).
// Die Seite rechnet damit nur das Raster (wo der Erste steht) und das Blättern; Zeiten und Zahlen kommen fertig vom Server.

/// Ein Tag ohne Uhrzeit und ohne Zeitzone.
struct Kalendertag: Hashable, Comparable, Sendable {
    let jahr: Int
    let monat: Int
    let tag: Int

    init(jahr: Int, monat: Int, tag: Int) {
        self.jahr = jahr
        self.monat = monat
        self.tag = tag
    }

    /// Liest „JJJJ-MM-TT“. Ein Text, der kein wirklicher Tag ist („2026-02-30“, „“), gibt nil.
    init?(text: String) {
        let teile = text.split(separator: "-", omittingEmptySubsequences: false)
        guard teile.count == 3, teile[0].count == 4, teile[1].count == 2, teile[2].count == 2,
              let jahr = Int(teile[0]), let monat = Int(teile[1]), let tag = Int(teile[2]),
              (1...12).contains(monat), tag >= 1, tag <= Kalendertag.tageImMonat(jahr: jahr, monat: monat)
        else {
            return nil
        }
        self.init(jahr: jahr, monat: monat, tag: tag)
    }

    /// „2026-12-01“.
    var text: String {
        String(format: "%04d-%02d-%02d", jahr, monat, tag)
    }

    /// Schaltjahr nach dem gregorianischen Kalender: durch 4 teilbar, aber nicht durch 100, außer durch 400 (2000 ja, 2100 nein).
    static func istSchaltjahr(_ jahr: Int) -> Bool {
        (jahr % 4 == 0 && jahr % 100 != 0) || jahr % 400 == 0
    }

    static func tageImMonat(jahr: Int, monat: Int) -> Int {
        switch monat {
        case 2: return istSchaltjahr(jahr) ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }

    /// Tage seit dem 1.1.1970 (davor negativ). Rechnung nach Howard Hinnant, „days_from_civil“, ganzzahlig.
    var tageSeit1970: Int {
        let jahrAb1Maerz = monat <= 2 ? jahr - 1 : jahr
        let zeitalter = (jahrAb1Maerz >= 0 ? jahrAb1Maerz : jahrAb1Maerz - 399) / 400
        let jahrImZeitalter = jahrAb1Maerz - zeitalter * 400
        let tagImJahr = (153 * (monat + (monat > 2 ? -3 : 9)) + 2) / 5 + tag - 1
        let tagImZeitalter = jahrImZeitalter * 365 + jahrImZeitalter / 4 - jahrImZeitalter / 100 + tagImJahr
        return zeitalter * 146_097 + tagImZeitalter - 719_468
    }

    /// Der Tag zu einer Zahl „Tage seit dem 1.1.1970“ („civil_from_days“).
    init(tageSeit1970 zahl: Int) {
        let z = zahl + 719_468
        let zeitalter = (z >= 0 ? z : z - 146_096) / 146_097
        let tagImZeitalter = z - zeitalter * 146_097
        let jahrImZeitalter = (tagImZeitalter - tagImZeitalter / 1_460 + tagImZeitalter / 36_524 - tagImZeitalter / 146_096) / 365
        let tagImJahr = tagImZeitalter - (365 * jahrImZeitalter + jahrImZeitalter / 4 - jahrImZeitalter / 100)
        let monatAb1Maerz = (5 * tagImJahr + 2) / 153
        let tag = tagImJahr - (153 * monatAb1Maerz + 2) / 5 + 1
        let monat = monatAb1Maerz < 10 ? monatAb1Maerz + 3 : monatAb1Maerz - 9
        let jahr = jahrImZeitalter + zeitalter * 400 + (monat <= 2 ? 1 : 0)
        self.init(jahr: jahr, monat: monat, tag: tag)
    }

    /// 0 = Montag bis 6 = Sonntag (der 1.1.1970 war ein Donnerstag).
    var wochentag: Int {
        let rest = (tageSeit1970 + 3) % 7
        return rest < 0 ? rest + 7 : rest
    }

    func plusTage(_ anzahl: Int) -> Kalendertag {
        Kalendertag(tageSeit1970: tageSeit1970 + anzahl)
    }

    static func < (links: Kalendertag, rechts: Kalendertag) -> Bool {
        (links.jahr, links.monat, links.tag) < (rechts.jahr, rechts.monat, rechts.tag)
    }
}

/// Raster, Zeitraum-Wechsel, Blättern und die Schreibweise des Servers.
enum KalenderRechnung {
    static let monatsNamen = [
        "Jänner", "Februar", "März", "April", "Mai", "Juni", "Juli", "August", "September", "Oktober", "November", "Dezember",
    ]
    /// Kurz, wie in „Dienstag, 1. Dez.“ und in den Monats-Kacheln des Jahres.
    static let monatsKurz = [
        "Jän.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sep.", "Okt.", "Nov.", "Dez.",
    ]
    static let wochentageKurz = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
    static let wochentageLang = ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"]

    // MARK: Zeitraum

    /// Erster Tag des Zeitraums, der `tag` enthält: Montag der Woche, der 1. des Monats, der 1. Jänner.
    static func start(_ zeitraum: Zeitraum, enthaelt tag: Kalendertag) -> Kalendertag {
        switch zeitraum {
        case .woche: return tag.plusTage(-tag.wochentag)
        case .monat: return Kalendertag(jahr: tag.jahr, monat: tag.monat, tag: 1)
        case .jahr: return Kalendertag(jahr: tag.jahr, monat: 1, tag: 1)
        }
    }

    /// Letzter Tag des Zeitraums, der bei `start` beginnt.
    static func ende(_ zeitraum: Zeitraum, start: Kalendertag) -> Kalendertag {
        switch zeitraum {
        case .woche: return start.plusTage(6)
        case .monat: return Kalendertag(jahr: start.jahr, monat: start.monat, tag: Kalendertag.tageImMonat(jahr: start.jahr, monat: start.monat))
        case .jahr: return Kalendertag(jahr: start.jahr, monat: 12, tag: 31)
        }
    }

    static func enthaelt(_ zeitraum: Zeitraum, start: Kalendertag, tag: Kalendertag) -> Bool {
        tag >= start && tag <= ende(zeitraum, start: start)
    }

    /// Blättern: `schritte` Zeiträume vor (positiv) oder zurück (negativ). Der Start bleibt der erste Tag des Zeitraums.
    static func verschiebe(_ start: Kalendertag, zeitraum: Zeitraum, um schritte: Int) -> Kalendertag {
        switch zeitraum {
        case .woche:
            return start.plusTage(7 * schritte)
        case .monat:
            let nummer = start.jahr * 12 + (start.monat - 1) + schritte
            let jahr = nummer >= 0 ? nummer / 12 : (nummer - 11) / 12
            return Kalendertag(jahr: jahr, monat: nummer - jahr * 12 + 1, tag: 1)
        case .jahr:
            return Kalendertag(jahr: start.jahr + schritte, monat: 1, tag: 1)
        }
    }

    /// Wechsel des Zeitraums über die Pille: Liegt „heute“ im bisherigen Zeitraum, gilt der neue Zeitraum um heute,
    /// sonst um den bisherigen Start (Beispiel: Monat Dezember → Woche ab Montag, 7.12.; Monat Jänner 2027 → Woche ab 28.12.).
    static func wechsle(von alt: Zeitraum, start: Kalendertag, heute: Kalendertag, zu neu: Zeitraum) -> Kalendertag {
        let anker = enthaelt(alt, start: start, tag: heute) ? heute : start
        return KalenderRechnung.start(neu, enthaelt: anker)
    }

    // MARK: Raster

    /// So viele leere Felder stehen im Monats-Raster vor dem Ersten: 0 am Montag bis 6 am Sonntag (die Woche beginnt am Montag).
    static func vorlauf(monatsStart: Kalendertag) -> Int {
        monatsStart.wochentag
    }

    /// Die Felder des Monats-Rasters, jede Zeile eine Woche ab Montag: leere Felder (nil) vor dem Ersten und nach dem Letzten.
    /// Die Zahl der Felder ist immer ein Vielfaches von 7.
    static func rasterFelder(monatsStart: Kalendertag) -> [Kalendertag?] {
        let erster = Kalendertag(jahr: monatsStart.jahr, monat: monatsStart.monat, tag: 1)
        let anzahl = Kalendertag.tageImMonat(jahr: erster.jahr, monat: erster.monat)
        var felder: [Kalendertag?] = Array(repeating: nil, count: vorlauf(monatsStart: erster))
        for nummer in 0..<anzahl {
            felder.append(Kalendertag(jahr: erster.jahr, monat: erster.monat, tag: nummer + 1))
        }
        while felder.count % 7 != 0 {
            felder.append(nil)
        }
        return felder
    }

    // MARK: Texte wie beim Server

    /// „Dienstag, 1. Dez.“
    static func datumText(_ tag: Kalendertag) -> String {
        "\(wochentageLang[tag.wochentag]), \(tag.tag). \(monatsKurz[tag.monat - 1])"
    }

    /// „7.12.2026“
    static func zahlenDatum(_ tag: Kalendertag) -> String {
        "\(tag.tag).\(tag.monat).\(tag.jahr)"
    }

    /// Der Zeitraum in der Steuerzeile: „Dezember“ (im Jahr von heute), „Jänner 2027“, „7.12.2026 – 13.12.2026“, „2026“.
    static func zeitraumText(_ zeitraum: Zeitraum, start: Kalendertag, heute: Kalendertag) -> String {
        switch zeitraum {
        case .jahr:
            return String(start.jahr)
        case .monat:
            let name = monatsNamen[start.monat - 1]
            return start.jahr == heute.jahr ? name : "\(name) \(start.jahr)"
        case .woche:
            return "\(zahlenDatum(start)) – \(zahlenDatum(ende(.woche, start: start)))"
        }
    }

    /// Titel der Hauptbox-Zeile je Zeitraum.
    static func hauptboxTitel(_ zeitraum: Zeitraum) -> String {
        switch zeitraum {
        case .woche: return "Diese Woche"
        case .monat: return "Dieser Monat"
        case .jahr: return "Dieses Jahr"
        }
    }

    /// Die Zeit eines Tages, wie sie im Raster steht: nur wenn Zeit erfasst ist. Ein leerer oder unbekannter Tag gibt nil,
    /// nie „0:00“ (VORGABE: nie eine Null zeigen).
    static func zeitText(_ zeit: Wert) -> String? {
        guard zeit.zustand == .wert, let text = zeit.text, !text.isEmpty, zeit.wert != 0 else {
            return nil
        }
        return text
    }
}

extension KalenderAnsicht {
    /// Ein Zeitraum ohne Einträge (für Zeiträume, zu denen es keine Beispiel-Datei gibt): alle Tage da, nichts erfasst,
    /// nichts geplant. Zone, Person und die Hauptbox (nächster Termin) bleiben die der Basis.
    static func leer(zeitraum: Zeitraum, start: Kalendertag, basis: KalenderAnsicht) -> KalenderAnsicht {
        let heute = Kalendertag(text: basis.heute) ?? start
        var tage: [KalenderTag]?
        var monate: [KalenderMonat]?
        switch zeitraum {
        case .woche, .monat:
            let anzahl = zeitraum == .woche ? 7 : Kalendertag.tageImMonat(jahr: start.jahr, monat: start.monat)
            tage = (0..<anzahl).map { nummer in
                let tag = start.plusTage(nummer)
                return KalenderTag(
                    datum: tag.text,
                    tag: tag.tag,
                    wochentag: KalenderRechnung.wochentageKurz[tag.wochentag],
                    datumText: KalenderRechnung.datumText(tag),
                    heute: tag == heute,
                    zeit: .leer,
                    pruefen: false,
                    termine: [],
                    fristen: []
                )
            }
        case .jahr:
            monate = (1...12).map { nummer in
                KalenderMonat(
                    monat: nummer,
                    name: KalenderRechnung.monatsKurz[nummer - 1],
                    nameLang: "\(KalenderRechnung.monatsNamen[nummer - 1]) \(start.jahr)",
                    zeit: .leer
                )
            }
        }
        var hauptbox = basis.hauptbox
        hauptbox.titel = KalenderRechnung.hauptboxTitel(zeitraum)
        hauptbox.zeit = .leer
        hauptbox.kapazitaet = .leer
        hauptbox.pruefen = .leer
        return KalenderAnsicht(
            zeitzone: basis.zeitzone,
            zeitraum: zeitraum,
            start: start.text,
            heute: basis.heute,
            person: basis.person,
            zeitraumText: KalenderRechnung.zeitraumText(zeitraum, start: start, heute: heute),
            hauptbox: hauptbox,
            tage: tage,
            monate: monate
        )
    }

    /// Noch nicht geladen: weder Tage noch Monate, kein Zeitraum-Text.
    var istGeladen: Bool {
        !zeitraumText.isEmpty && (tage != nil || monate != nil)
    }
}

extension BeispielDaten {
    /// Die Beispiel-Dateien, die zu einer Kalender-Quelle gehören: die Monats-Datei der Firma und, nur in der Welt mit Werten
    /// („voll“, Bäckerei Sonnenkorn), je eine Woche und ein Jahr (`kalender__woche`, `kalender__jahr`).
    static func kalenderDateien(_ quelle: String) -> [String] {
        quelle == "kalender__voll" ? [quelle, "kalender__woche", "kalender__jahr"] : [quelle]
    }

    /// Der Kalender für einen Zeitraum und einen Start (nil = der Zeitraum um „heute“). Gibt es dazu eine Beispiel-Datei,
    /// gilt sie; sonst ein leerer Zeitraum mit den richtigen Tagen. Später liefert das der Server (`?zeitraum=…&start=…`).
    static func kalender(_ quelle: String, zeitraum: Zeitraum, start: Kalendertag?) -> KalenderAnsicht {
        let basis = kalender(quelle)
        guard let heute = Kalendertag(text: basis.heute) else {
            return basis
        }
        let ziel = start ?? KalenderRechnung.start(zeitraum, enthaelt: heute)
        for name in kalenderDateien(quelle) {
            let datei = name == quelle ? basis : kalender(name)
            if datei.zeitraum == zeitraum, Kalendertag(text: datei.start) == ziel {
                return datei
            }
        }
        return KalenderAnsicht.leer(zeitraum: zeitraum, start: ziel, basis: basis)
    }
}
