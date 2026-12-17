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

    /// Die Kachel „Abteilungen“ gibt es nur, wenn die Firma welche hat.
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
