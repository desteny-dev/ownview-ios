import Foundation

// Auftrag N11: die Rechnung hinter Team, Person, Firmen-Seite und „Alle Firmen“. Nur Foundation und `Ansichten.swift`:
// dieselbe Datei läuft in den Linux-Tests am PC (`node nativ/werkzeug/swift_sitzung.mjs --team`).
// Die App rechnet sonst nichts selbst (jede Zahl kommt fertig vom Server). Gerechnet wird hier nur, was der Vertrag nicht als
// eigene Antwort hat: die Summe über mehrere Firmen (es gibt keine Antwort „Alle Firmen“), und das Auswählen aus Listen.

/// Wie eine Firma bei „Alle Firmen“ in die Summe geht.
enum TeamFirmaStand: Equatable, Sendable {
    /// Die Antwort der Firma ist noch nicht da.
    case laedt
    /// Die Antwort ist da, aber ohne Zahl: kein Recht auf das Team dieser Firma.
    case keinZugang
    /// Die Person ist allein in der Firma (die Hauptbox ist der Eingang „Person“): kein Team, nichts zu zählen.
    case allein
    /// „Heute da“ `da` von `von`.
    case zahl(da: Int, von: Int)
}

/// Die Summe über alle eigenen Firmen.
struct TeamSumme: Equatable, Sendable {
    /// Wie viele Firmen gezählt wurden (ohne die Holding, die nur ihre Töchter zusammenfasst, und ohne Firmen, die man nur über die Holding sieht).
    let firmen: Int
    let da: Int
    let von: Int
    /// Firmen, deren Team man nicht lesen darf: nicht in der Summe.
    let ohneZugang: Int

    /// „3 von 9“.
    var text: String { "\(da) von \(von)" }

    /// „4 Firmen“, „1 Firma“.
    var firmenText: String { firmen == 1 ? "1 Firma" : "\(firmen) Firmen" }
}

/// Das Ergebnis für „Alle Firmen“: noch nicht alle Antworten da (dann keine Summe, auch keine halbe), oder die Summe.
enum TeamAlle: Equatable, Sendable {
    case laedt
    case summe(TeamSumme)
}

/// Eine Zeile der Liste „Alle Firmen“: die Firma und was daneben steht.
struct TeamAlleZeile: Equatable, Identifiable, Sendable {
    let firma: FirmaAnsicht
    let stand: TeamFirmaStand

    var id: String { firma.kennung }

    /// Der Text rechts: „2 von 6“, „Nur du“, „kein Zugang“; leer, solange die Antwort fehlt (dann steht ein grauer Platzhalter da).
    var text: String {
        switch stand {
        case .laedt: return ""
        case .keinZugang: return "kein Zugang"
        case .allein: return "Nur du"
        case .zahl(let da, let von): return "\(da) von \(von)"
        }
    }
}

/// Wo eine Person heute steht.
enum PersonAnwesenheit: Equatable, Sendable {
    case da, nichtDa, abwesend
    /// Die Antwort sagt es nicht (kein Recht, die Zeit der Person zu sehen).
    case unbekannt
}

enum TeamRechnung {

    // MARK: Alle Firmen

    /// Die Firmen, die bei „Alle Firmen“ zählen. Regel wie im Web (`mitgliedFirmen`, app/holding.ts): Firmen, die man nur über die
    /// Holding sieht (`nurLesen`), zählen nie mit. Dazu gilt hier: Eine Holding, deren Töchter in der Liste stehen, zählt nicht selbst,
    /// denn ihre Zahlen sind die ihrer Töchter (die Beispiel-Welt gibt der Holding dieselbe Datei wie der Bäckerei Sonnenkorn, und eine
    /// Summe würde doppelt zählen).
    static func zaehlende(_ firmen: [FirmaAnsicht]) -> [FirmaAnsicht] {
        let kennungen = Set(firmen.map(\.kennung))
        let holdings = Set(firmen.compactMap(\.holding).filter { kennungen.contains($0) })
        return firmen.filter { !$0.nurLesen && !holdings.contains($0.kennung) }
    }

    /// Wie eine einzelne Antwort in die Summe geht.
    static func stand(_ team: TeamAnsicht?) -> TeamFirmaStand {
        guard let team else { return .laedt }
        let box = team.hauptbox
        if box.eingang != nil || (box.text.zustand == .leer && box.da.zustand == .leer) {
            return .allein
        }
        guard box.da.zustand == .wert, box.von.zustand == .wert, let da = box.da.wert, let von = box.von.wert else {
            return .keinZugang
        }
        return .zahl(da: Int(da), von: Int(von))
    }

    /// Die Zeilen der Liste „Alle Firmen“, in der Reihenfolge der Firmen-Liste (ohne die Holding, siehe `zaehlende`).
    static func zeilen(firmen: [FirmaAnsicht], teams: [String: TeamAnsicht]) -> [TeamAlleZeile] {
        zaehlende(firmen).map { TeamAlleZeile(firma: $0, stand: stand(teams[$0.kennung])) }
    }

    /// Die Summe „Heute da x von y“ über alle eigenen Firmen. Fehlt von einer zählenden Firma noch die Antwort, gibt es keine
    /// Summe (`laedt`): nie eine halbe Summe als Ganzes zeigen. Gibt es keine einzige zählende Firma, gibt es auch keine Summe.
    static func alle(firmen: [FirmaAnsicht], teams: [String: TeamAnsicht]) -> TeamAlle {
        let zeilen = zeilen(firmen: firmen, teams: teams)
        guard !zeilen.isEmpty, !zeilen.contains(where: { $0.stand == .laedt }) else { return .laedt }
        var da = 0
        var von = 0
        var ohneZugang = 0
        for zeile in zeilen {
            switch zeile.stand {
            case .zahl(let eine, let alle):
                da += eine
                von += alle
            case .keinZugang:
                ohneZugang += 1
            case .allein, .laedt:
                break
            }
        }
        return .summe(TeamSumme(firmen: zeilen.count, da: da, von: von, ohneZugang: ohneZugang))
    }

    // MARK: Firma

    /// Die Töchter einer Holding, in der Reihenfolge der Liste (leer bei einer Firma, die keine Holding ist).
    static func toechter(von firma: FirmaAnsicht, in firmen: [FirmaAnsicht]) -> [FirmaAnsicht] {
        firmen.filter { $0.holding == firma.kennung }
    }

    /// Hat die Firma Töchter (ist sie eine Holding)?
    static func istHolding(_ firma: FirmaAnsicht, in firmen: [FirmaAnsicht]) -> Bool {
        !toechter(von: firma, in: firmen).isEmpty
    }

    /// Die Holding, zu der die Firma gehört (nur wenn sie in der Liste steht).
    static func holding(von firma: FirmaAnsicht, in firmen: [FirmaAnsicht]) -> FirmaAnsicht? {
        guard let kennung = firma.holding else { return nil }
        return firmen.first { $0.kennung == kennung }
    }

    /// Die Mitglieder („Ich“ zuerst, sonst in der Reihenfolge der Antwort).
    static func mitglieder(_ team: TeamAnsicht) -> [TeamPerson] {
        team.personen.filter(\.ich) + team.personen.filter { !$0.ich }
    }

    /// Meine Rolle in der Firma; nil, wenn die Antwort mich nicht nennt (oder noch nicht da ist).
    static func meineRolle(_ team: TeamAnsicht) -> String? {
        team.personen.first(where: \.ich).map(rolle)
    }

    // MARK: Person

    /// „Inhaber“, „Mitarbeitende · Design“: die Rolle(n) der Person, mehrere Orte mit „, “ getrennt. Ohne Orte steht die Position.
    static func rolle(_ person: TeamPerson) -> String {
        let teile = person.orte.map { ort in
            [ort.rolle, ort.abteilung].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
        }.filter { !$0.isEmpty }
        return teile.isEmpty ? person.position : teile.joined(separator: ", ")
    }

    /// Wo die Person heute steht.
    static func anwesenheit(_ person: TeamPerson) -> PersonAnwesenheit {
        switch person.anwesenheit.gezeigt {
        case "da": return .da
        case "abwesend": return .abwesend
        case "nicht da": return .nichtDa
        default: return .unbekannt
        }
    }

    /// Darf man die Anwesenheit und die Zeit der Person sehen? Nein, wenn die Antwort sie nicht schickt (kein Recht auf ihre Zeit).
    static func zeitSichtbar(_ person: TeamPerson) -> Bool {
        person.anwesenheit.zustand != .unbekannt
    }

    /// „seit 9:14 da“, nur wenn die Person da ist und die Antwort es sagt.
    static func seit(_ person: TeamPerson) -> String? {
        anwesenheit(person) == .da ? person.zeit.gezeigt : nil
    }

    /// Der Beitrag, wenn er auf der Seite der Person stehen darf: nur auf meiner eigenen Seite, und nur wenn die Antwort von Start
    /// ihn schickt (Partner und Inhaber). Für alle anderen Personen schickt der Vertrag keinen Beitrag: dann gar nichts zeigen.
    static func beitrag(_ person: TeamPerson, meiner: Wert) -> String? {
        person.ich ? meiner.gezeigt : nil
    }

    /// Die Person mit dieser Kennung.
    static func person(_ kennung: String, in team: TeamAnsicht) -> TeamPerson? {
        team.personen.first { $0.kennung == kennung }
    }

    /// Die Ziele der Person. Die Antwort sagt je Ziel nur `meins` (für die angemeldete Person); für andere Personen gibt es
    /// ohne eigenen Abruf mit `?person=` nichts (wie `ZieleRechnung.filtern`, N9). `fuerAndere` sind die Karten, die der
    /// Server auf diesen Abruf geschickt hat (leer, solange es keinen gab).
    static func ziele(_ person: TeamPerson, karten: [ZielKarte], fuerAndere: [ZielKarte] = []) -> [ZielKarte] {
        person.ich ? karten.filter { $0.meins == true } : fuerAndere
    }
}
