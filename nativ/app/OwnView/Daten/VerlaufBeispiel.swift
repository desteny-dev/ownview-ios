import Foundation

/// Der erfundene Verlauf der Beispiel-Welt Bäckerei Sonnenkorn (nur für Vorführung, Katalog und Tests; Form wie der Server sie liefert).
/// Die Zeiten hängen an einem festen „Jetzt“ (10.12.2026, 15:40 in Berlin), damit die Bilder immer gleich sind.
enum VerlaufBeispiel {
    static let zone = TimeZone(identifier: "Europe/Berlin") ?? .current

    /// 10.12.2026, 15:40 in Berlin, in Millisekunden.
    static let jetzt: Double = zeit(tageZurueck: 0, stunde: 15, minute: 40)

    static func zeit(tageZurueck: Int, stunde: Int, minute: Int) -> Double {
        var kalender = Calendar(identifier: .gregorian)
        kalender.timeZone = zone
        let tag = DateComponents(year: 2026, month: 12, day: 10 - tageZurueck, hour: stunde, minute: minute)
        return (kalender.date(from: tag) ?? Date(timeIntervalSince1970: 0)).timeIntervalSince1970 * 1000
    }

    static let eintraege: [VerlaufEintrag] = [
        VerlaufEintrag(id: 17, zeit: zeit(tageZurueck: 0, stunde: 15, minute: 12), wer: "Anna Berger", werArt: "person",
                       text: "Schritt ‚Rezept ausprobieren‘ abgehakt", bereich: "ziele"),
        VerlaufEintrag(id: 16, zeit: zeit(tageZurueck: 0, stunde: 11, minute: 5), wer: "Mia Hofer", werArt: "person",
                       text: "Termin ‚Mehl-Lieferung‘ verschoben", bereich: "kalender"),
        VerlaufEintrag(id: 15, zeit: zeit(tageZurueck: 0, stunde: 9, minute: 30), wer: "Leon Gruber", werArt: "person",
                       text: "2 Std. 15 Min. Zeit gebucht", bereich: "zeit"),
        VerlaufEintrag(id: 14, zeit: zeit(tageZurueck: 1, stunde: 18, minute: 2), wer: "Anna Berger über Claude", werArt: "schluessel",
                       text: "Ziel ‚Neue Torte ins Sortiment‘ angelegt", bereich: "ziele"),
        VerlaufEintrag(id: 13, zeit: zeit(tageZurueck: 1, stunde: 14, minute: 47), wer: "Jana Wolf", werArt: "person",
                       text: "Buchung ‚Mehl‘ erfasst", bereich: "geld"),
        VerlaufEintrag(id: 12, zeit: zeit(tageZurueck: 1, stunde: 8, minute: 15), wer: "Felix Brandt", werArt: "person",
                       text: "Sophie Lang ins Team eingeladen", bereich: "team"),
        VerlaufEintrag(id: 11, zeit: zeit(tageZurueck: 4, stunde: 16, minute: 20), wer: "Anna Berger", werArt: "person",
                       text: "Firmenfarbe geändert", bereich: "einstellungen"),
        VerlaufEintrag(id: 10, zeit: zeit(tageZurueck: 4, stunde: 10, minute: 0), wer: "Mia Hofer", werArt: "person",
                       text: "Schritt ‚Angebote vergleichen‘ abgehakt", bereich: "ziele"),
    ]
}
