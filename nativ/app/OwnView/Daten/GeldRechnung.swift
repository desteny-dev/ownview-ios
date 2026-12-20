import Foundation

// Die kleine Rechnung hinter den Unterseiten von Geld (Auftrag N10). Nur Foundation, damit sie am PC in WSL getestet werden kann
// (`node nativ/werkzeug/swift_sitzung.mjs --geld`). Alle Beträge und Texte kommen fertig aus der Antwort; hier steht nur,
// was die Seite daraus macht: Farbe nach Vorzeichen, Tage in der richtigen Reihenfolge, die Quelle „Import“, die Summe der Fixkosten
// zur Probe und was eine leere Liste zeigt.

/// Farbe eines Betrags: Plus grün, Minus rot, sonst die Textfarbe.
enum GeldTon: Sendable, Equatable {
    case plus
    case minus
    case neutral
}

/// Was eine Liste zeigt: graue Platzhalter, den leeren Zustand mit „+“-Eingang oder die Werte.
enum GeldInhalt: Sendable, Equatable {
    case laedt
    case leer
    case werte
}

enum GeldRechnung {
    /// Das Minuszeichen der Texte (U+2212, wie es der Server schreibt).
    static let minusZeichen: Character = "\u{2212}"

    // MARK: Vorzeichen und Farbe

    /// Plus grün, Minus rot. Das Vorzeichen im Text gilt zuerst („−355,00 €“ ist Minus, auch wenn der Server 35500 schickt); ohne Zeichen im Text
    /// zählt die Zahl (Cent, negativ = Minus). Null und unbekannte Werte sind neutral.
    static func ton(_ betrag: Wert) -> GeldTon {
        guard betrag.zustand == .wert else {
            return .neutral
        }
        if let text = betrag.text, let ton = ton(text: text) {
            return ton
        }
        guard let wert = betrag.wert, wert != 0 else {
            return .neutral
        }
        return wert > 0 ? .plus : .minus
    }

    /// Das Zeichen vorn im Text: „+“ = Plus, „−“ oder „-“ = Minus, sonst nil.
    static func ton(text: String) -> GeldTon? {
        guard let erstes = text.trimmingCharacters(in: .whitespaces).first else {
            return nil
        }
        if erstes == "+" {
            return .plus
        }
        if erstes == minusZeichen || erstes == "-" {
            return .minus
        }
        return nil
    }

    /// Das Zeichen für VoiceOver und für Tests: „+“, „−“ oder leer.
    static func vorzeichen(_ betrag: Wert) -> String {
        switch ton(betrag) {
        case .plus: return "+"
        case .minus: return String(minusZeichen)
        case .neutral: return ""
        }
    }

    // MARK: Zeilen

    /// Die Quelle einer Buchung: „Import“ oder nichts („Von Hand“ bleibt leer).
    static func quelle(_ buchung: GeldBuchung) -> String? {
        buchung.herkunft == "Import" ? "Import" : nil
    }

    /// Zweite Zeile einer Buchung: die Kategorie, bei Import dazu „· Import“.
    static func unterzeile(_ buchung: GeldBuchung) -> String {
        guard let quelle = quelle(buchung) else {
            return buchung.art
        }
        return buchung.art.isEmpty ? quelle : "\(buchung.art) · \(quelle)"
    }

    // MARK: Tage

    /// Die Tage in der Reihenfolge der Liste: neuester zuerst, ein Datum nur einmal (gleiche Tage werden zusammengelegt),
    /// Tage ohne Buchung entfallen. Innerhalb eines Tages bleibt die Reihenfolge der Antwort.
    static func tage(_ roh: [GeldTag]) -> [GeldTag] {
        var nachTag: [String: GeldTag] = [:]
        for tag in roh {
            if var vorhanden = nachTag[tag.tag] {
                vorhanden.buchungen.append(contentsOf: tag.buchungen)
                nachTag[tag.tag] = vorhanden
            } else {
                nachTag[tag.tag] = tag
            }
        }
        return nachTag.values
            .filter { !$0.buchungen.isEmpty }
            .sorted { $0.tag > $1.tag }
    }

    /// Wie viele Buchungen in den Tagen stehen.
    static func anzahl(_ tage: [GeldTag]) -> Int {
        tage.reduce(0) { $0 + $1.buchungen.count }
    }

    /// Die neuesten Buchungen für die Kachel (höchstens `hoechstens`), neueste zuerst.
    static func neueste(_ tage: [GeldTag], hoechstens: Int) -> [GeldBuchung] {
        Array(self.tage(tage).flatMap(\.buchungen).prefix(max(hoechstens, 0)))
    }

    /// Leerer Zustand: nicht geladen = Platzhalter, ohne Buchung = „+“-Eingang, sonst Werte.
    static func inhalt(tage: [GeldTag], geladen: Bool) -> GeldInhalt {
        guard geladen else {
            return .laedt
        }
        return anzahl(self.tage(tage)) == 0 ? .leer : .werte
    }

    // MARK: Fixkosten

    /// Alle Fixkosten auf einen Monat gerechnet, in Cent (zur Probe gegen `proMonat`): Woche × 52 ÷ 12, Monat, Quartal ÷ 3, Jahr ÷ 12.
    static func fixkostenProMonat(_ gruppen: [GeldFixGruppe]) -> Int {
        var summe = 0.0
        for gruppe in gruppen {
            let betrag = gruppe.eintraege.reduce(0.0) { $0 + abs($1.betrag.wert ?? 0) }
            switch gruppe.rhythmus {
            case "woche": summe += betrag * 52 / 12
            case "monat": summe += betrag
            case "quartal": summe += betrag / 3
            case "jahr": summe += betrag / 12
            default: break
            }
        }
        return Int(summe.rounded())
    }

    /// Wie viele Posten die Fixkosten haben.
    static func fixkostenPosten(_ gruppen: [GeldFixGruppe]) -> Int {
        gruppen.reduce(0) { $0 + $1.eintraege.count }
    }

    // MARK: Schulden und Abteilungen

    /// „1 Person“ oder „3 Personen“.
    static func personenText(_ anzahl: Int) -> String {
        anzahl == 1 ? "1 Person" : "\(anzahl) Personen"
    }

    /// Gibt es Schulden (Summe über 0)?
    static func hatSchulden(_ ansicht: GeldAnsicht) -> Bool {
        guard let schulden = ansicht.schulden, schulden.summe.zustand == .wert else {
            return false
        }
        return (schulden.summe.wert ?? 0) > 0
    }

    /// Hat die Firma Abteilungen? Nur dann zeigt Transaktionen den Filter „Abteilung“ (Nachtrag D3R Punkt 2).
    static func hatAbteilungen(_ ansicht: GeldAnsicht) -> Bool {
        !(ansicht.abteilungen?.liste.isEmpty ?? true)
    }
}

extension GeldAnsicht {
    /// Ist etwas geladen? Solange der Titel der Box unbekannt ist, zeigt die Seite graue Platzhalter.
    var istGeladen: Bool {
        hauptbox.titel.zustand != .unbekannt || hauptbox.eingang != nil
    }
}

// MARK: - Auftrag D3G: Unterseiten, Filter, Gruppen

/// Die Unterseiten von Geld (Auftrag N10). Sie liegen im Stapel des Tabs „Geld“ und werden von `GeldSeite` selbst geöffnet;
/// `Unterseite` und `AppZustand` bleiben unberührt. Steht hier (nur Foundation), damit die Rechnung der Kacheln in WSL testbar ist.
enum GeldUnterseite: String, Hashable, Identifiable, CaseIterable, Sendable {
    /// Nachtrag D3R Punkt 2: oben die zwei Knöpfe ohne Zahl, unten die zwei mit Zahl. Abteilungen sind ein Filter in Transaktionen.
    case transaktionen, dokumente, fixkosten, schulden

    var id: String { rawValue }

    /// Titel der Seite und der Kachel.
    var titel: String {
        switch self {
        case .transaktionen: return "Transaktionen"
        case .dokumente: return "Dokumente"
        case .fixkosten: return "Fixkosten"
        case .schulden: return "Schulden"
        }
    }

    /// Das Symbol der Kachel.
    var symbol: String {
        switch self {
        case .transaktionen: return "arrow.left.arrow.right"
        case .dokumente: return "doc.text"
        case .fixkosten: return "repeat"
        case .schulden: return "creditcard"
        }
    }

    /// Das Wort des „+“-Eingangs, wenn die Kachel oder Seite leer ist (VORGABE §1.4).
    var plusWort: String {
        switch self {
        case .transaktionen: return "Buchung"
        case .dokumente: return "Dokument"
        case .fixkosten: return "Fixkosten"
        case .schulden: return "Schuld"
        }
    }

    /// Kacheln mit Zahl (Fixkosten, Schulden); die anderen sind Knöpfe ohne Zahl.
    var mitZahl: Bool { self == .fixkosten || self == .schulden }
}

/// Filter der Transaktionen: alle, nur Einnahmen oder nur Ausgaben.
enum GeldRichtung: String, Hashable, Identifiable, CaseIterable, Sendable {
    case alle, einnahmen, ausgaben

    var id: String { rawValue }

    /// Wort auf der Pille und im Menü.
    var name: String {
        switch self {
        case .alle: return "Alle"
        case .einnahmen: return "Einnahmen"
        case .ausgaben: return "Ausgaben"
        }
    }
}

/// Filter der Fixkosten nach Rhythmus. Die Liste ist fest, damit man auch einen Rhythmus ohne Posten wählen kann.
enum GeldRhythmus: String, Hashable, Identifiable, CaseIterable, Sendable {
    case alle, woche, monat, quartal, jahr

    var id: String { rawValue }

    var name: String {
        switch self {
        case .alle: return "Alle"
        case .woche: return "Wöchentlich"
        case .monat: return "Monatlich"
        case .quartal: return "Vierteljährlich"
        case .jahr: return "Jährlich"
        }
    }
}

/// Filter der Schulden: noch zu zahlen oder schon erledigt.
enum GeldSchuldStand: String, Hashable, Identifiable, CaseIterable, Sendable {
    case offen, erledigt

    var id: String { rawValue }

    var name: String {
        switch self {
        case .offen: return "Offen"
        case .erledigt: return "Erledigt"
        }
    }
}

extension GeldRechnung {
    // MARK: Kacheln

    /// Die eine Zahl einer Kachel mit Zahl (Nachtrag D3R Punkt 2): Fixkosten pro Monat, Schulden als Summe. Leer: Fixkosten „+“,
    /// Schulden ohne Betrag ruhig „Keine“. Lädt: unbekannt. Transaktionen und Dokumente haben keine Zahl (nil).
    static func kachelZahl(_ unterseite: GeldUnterseite, _ ansicht: GeldAnsicht) -> Wert? {
        guard unterseite.mitZahl else {
            return nil
        }
        guard ansicht.istGeladen else {
            return Wert.unbekannt
        }
        switch unterseite {
        case .fixkosten:
            if let text = ansicht.knoepfe.fixkosten.gezeigt {
                return Wert.text(text)
            }
            if fixkostenPosten(ansicht.fixkosten?.gruppen ?? []) > 0, let text = ansicht.fixkosten?.proMonat.gezeigt {
                return Wert.text(text)
            }
            return Wert.leer
        case .schulden:
            guard hatSchulden(ansicht), let text = ansicht.schulden?.summe.gezeigt else {
                return Wert.text("Keine")
            }
            return Wert.text(text)
        case .transaktionen, .dokumente:
            return nil
        }
    }

    /// Die Zahl in der Kopf-Box einer Unterseite (Bilder Runde 2, D3R): geladen und leer heißt null, nicht „lädt“. Nur wenn
    /// wirklich nichts geladen ist, bleibt der Platzhalter (nil).
    static func kopfText(_ wert: Wert) -> String? {
        if let text = wert.gezeigt {
            return text
        }
        return wert.istLeer ? nullEuro : nil
    }

    /// Null Euro in der Schreibweise des Servers (geschütztes Leerzeichen vor €).
    static let nullEuro = "0,00\u{00A0}€"

    /// Ganze Euro für die enge Geld-Kachel auf Start (D3R: „13.924,00 €“ wurde auf dem kleinen iPhone abgeschnitten,
    /// und unter 13 pt darf die Zahl nicht schrumpfen): „13.924,56 €“ → „13.925 €“, kaufmännisch gerundet.
    /// Was nicht nach „Ziffern mit Punkten, Komma, zwei Cent-Ziffern“ aussieht, bleibt unverändert.
    static func ohneCent(_ text: String) -> String {
        guard let komma = text.lastIndex(of: ",") else { return text }
        let vorne = text[..<komma]
        let hinten = text[text.index(after: komma)...]
        let cent = hinten.prefix(while: { $0.isASCII && $0.isNumber })
        let zeichen = vorne.prefix(while: { !($0.isASCII && $0.isNumber) })
        let ziffern = vorne.dropFirst(zeichen.count)
        guard cent.count == 2, let centZahl = Int(cent), !ziffern.isEmpty,
              ziffern.allSatisfy({ ($0.isASCII && $0.isNumber) || $0 == "." }),
              var euro = Int(ziffern.filter({ $0 != "." })) else { return text }
        if centZahl >= 50 { euro += 1 }
        let roh = String(euro)
        var mitPunkt = ""
        for (stelle, ziffer) in roh.enumerated() {
            if stelle > 0, (roh.count - stelle) % 3 == 0 { mitPunkt.append(".") }
            mitPunkt.append(ziffer)
        }
        return String(zeichen) + mitPunkt + String(hinten.dropFirst(2))
    }

    /// Derselbe Wert mit ganzen Euro im Text (Zustand und Zahl bleiben).
    static func ohneCent(_ wert: Wert) -> Wert {
        var kurz = wert
        if let text = wert.text { kurz.text = ohneCent(text) }
        return kurz
    }

    // MARK: Filter

    /// Passt die Buchung zum Filter? „ein“ = Einnahme, „aus“ = Ausgabe.
    static func passt(_ buchung: GeldBuchung, _ richtung: GeldRichtung) -> Bool {
        switch richtung {
        case .alle: return true
        case .einnahmen: return buchung.richtung == "ein"
        case .ausgaben: return buchung.richtung == "aus"
        }
    }

    /// Die Tage wie `tage(_:)`, nur mit den Buchungen der Richtung; Tage, die dadurch leer werden, entfallen.
    static func tage(_ roh: [GeldTag], richtung: GeldRichtung) -> [GeldTag] {
        tage(roh).compactMap { tag in
            var neu = tag
            neu.buchungen = tag.buchungen.filter { passt($0, richtung) }
            return neu.buchungen.isEmpty ? nil : neu
        }
    }

    /// Fixkosten je Rhythmus: nur der gewählte (oder alle), in der Reihenfolge Woche, Monat, Quartal, Jahr; leere Gruppen entfallen.
    static func fixGruppen(_ gruppen: [GeldFixGruppe], rhythmus: GeldRhythmus) -> [GeldFixGruppe] {
        let reihe = GeldRhythmus.allCases.map(\.rawValue)
        func stelle(_ gruppe: GeldFixGruppe) -> Int {
            reihe.firstIndex(of: gruppe.rhythmus) ?? reihe.count
        }
        return gruppen
            .filter { !$0.eintraege.isEmpty && (rhythmus == .alle || $0.rhythmus == rhythmus.rawValue) }
            .sorted { stelle($0) < stelle($1) }
    }

    /// Personen mit Schulden im gewählten Stand. Die Antwort (`geld.schema.json`) enthält nur, was noch zu zahlen ist;
    /// erledigte Schulden schickt sie nicht, darum ist „Erledigt“ heute immer leer.
    static func schuldenPersonen(_ personen: [GeldSchuldPerson], stand: GeldSchuldStand) -> [GeldSchuldPerson] {
        switch stand {
        case .offen:
            return personen.filter { ($0.betrag.wert ?? 0) != 0 || !$0.ausgaben.isEmpty }
        case .erledigt:
            return []
        }
    }

    // MARK: Abteilung und Person

    /// Anteil der Ausgaben am Budget (0 bis 1) für den Balken; ohne Budget nil. Über dem Budget bleibt der Balken voll.
    static func budgetAnteil(_ abteilung: GeldAbteilung) -> Double? {
        guard abteilung.budget.zustand == .wert, let budget = abteilung.budget.wert, budget > 0 else {
            return nil
        }
        let ausgaben = abs(abteilung.ausgaben.wert ?? 0)
        return min(max(ausgaben / budget, 0), 1)
    }

    /// Die Abteilung mit diesem Namen (nil, wenn es sie im Zeitraum nicht gibt).
    static func abteilung(_ name: String, in ansicht: GeldAnsicht) -> GeldAbteilung? {
        ansicht.abteilungen?.liste.first { $0.name == name }
    }

    /// Die Buchungen einer Abteilung, nach Tagen. Nur Buchungen, die ihre Abteilung nennen (`abteilung`).
    static func buchungen(_ roh: [GeldTag], abteilung: String) -> [GeldTag] {
        tage(roh).compactMap { tag in
            var neu = tag
            neu.buchungen = tag.buchungen.filter { $0.abteilung == abteilung }
            return neu.buchungen.isEmpty ? nil : neu
        }
    }

    /// Die Schulden einer Abteilung: je Person nur die Ausgaben dieser Abteilung; Personen ohne solche entfallen.
    static func schulden(_ personen: [GeldSchuldPerson], abteilung: String) -> [GeldSchuldPerson] {
        personen.compactMap { person in
            var neu = person
            neu.ausgaben = person.ausgaben.filter { $0.abteilung == abteilung }
            return neu.ausgaben.isEmpty ? nil : neu
        }
    }

    /// Die Person mit diesem Namen unter den Schulden (nil, wenn sie nichts mehr bekommt).
    static func person(_ name: String, in ansicht: GeldAnsicht) -> GeldSchuldPerson? {
        ansicht.schulden?.personen.first { $0.name == name }
    }

    /// „1 Buchung“ oder „6 Buchungen“.
    static func buchungenText(_ anzahl: Int) -> String {
        anzahl == 1 ? "1 Buchung" : "\(anzahl) Buchungen"
    }
}
