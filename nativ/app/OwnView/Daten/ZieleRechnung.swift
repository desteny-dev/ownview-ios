import Foundation

// Die Rechenteile der Seite Ziele (Auftrag N9). Nur Foundation, kein SwiftUI: So laufen sie mit den Tests auch am PC (WSL).
// Alle Texte (Prozent, „1 / 3“, Fristen) kommen fertig aus der Antwort (`ZieleAnsicht`). Hier wird nur ausgewählt und gezählt:
// welche Schritte es gibt, wie viel Prozent erledigt sind, was der Filter übrig lässt und welcher Zustand daraus für die Seite folgt.
// Ein Schritt ist ein Blatt des Ziel-Baums (wie in der Web-App und im Server: `schrittZustaende`).

/// Was die Seite unter der Hauptbox zeigt.
enum ZieleInhalt: Sendable, Equatable {
    /// Die Antwort ist noch nicht da: graue Platzhalter, nie „0 %“.
    case laedt
    /// Die Firma hat noch keine Ziele (ohne Filter): Karte mit „+ Ziel“.
    case keineZiele
    /// Der Filter lässt nichts übrig (Person gewählt): Karte mit „Alle zeigen“ und „+ Ziel“.
    case keinTreffer(person: String)
    /// Die Karten der obersten Ebene, in der Reihenfolge der Antwort.
    case karten([ZielKarte])
}

/// Ein Schritt (Blatt) unter einem Ziel, flach, mit dem Unterziel, zu dem er gehört.
struct ZielSchritt: Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    var zustand: ZielZustandsart
    var frist: FristAngabe?
    /// Titel des Unterziels, in dem der Schritt liegt (nil: direkt unter dem Ziel).
    var gruppe: String?

    var id: String { kennung }
}

/// Der Zustand einer Karte als Art (aus „moeglich“, „wartet“, „erledigt“ der Antwort).
enum ZielZustandsart: Sendable, Equatable {
    /// Jetzt möglich: oranger Kreis.
    case offen
    /// Wartet auf einen anderen Schritt: grauer Kreis.
    case wartet
    /// Erledigt: grüner Haken.
    case erledigt
}

/// Ein Eintrag der Kalender-Ansicht: ein Ziel oder ein Schritt an einem Tag.
struct ZielTagesEintrag: Sendable, Equatable, Identifiable {
    var kennung: String
    var titel: String
    /// Kennung und Titel des Ziels der obersten Ebene (ein Tipp öffnet seine Seite).
    var zielKennung: String
    var zielTitel: String
    var istZiel: Bool
    var zustand: ZielZustandsart

    var id: String { kennung }
}

/// Ein Tag der Kalender-Ansicht mit allem, was an ihm fällig ist. `frist` ist nil bei der Gruppe „Ohne Frist“.
struct ZielTag: Sendable, Equatable, Identifiable {
    var frist: FristAngabe?
    var eintraege: [ZielTagesEintrag]

    var id: String { frist?.wert ?? "ohne-frist" }
}

enum ZieleRechnung {
    static func art(_ karte: ZielKarte) -> ZielZustandsart {
        if karte.erledigt || karte.zustand == "erledigt" { return .erledigt }
        if karte.zustand == "wartet" { return .wartet }
        return .offen
    }

    /// Die Schritte unter einem Ziel: alle Blätter des Baums. Ein Ziel ohne Kinder ist selbst ein Schritt.
    /// Ein Unterziel, das die Antwort nur als „N Ziele ›“ zeigt (`unterziele`), hat keine Kinder in der Antwort und zählt als ein Schritt.
    static func schritte(_ karte: ZielKarte) -> [ZielSchritt] {
        var liste: [ZielSchritt] = []
        sammle(karte, gruppe: nil, in: &liste)
        return liste
    }

    private static func sammle(_ karte: ZielKarte, gruppe: String?, in liste: inout [ZielSchritt]) {
        if karte.kinder.isEmpty {
            liste.append(ZielSchritt(kennung: karte.kennung, titel: karte.titel, zustand: art(karte), frist: karte.frist, gruppe: gruppe))
            return
        }
        for kind in karte.kinder {
            // Der Titel des Unterziels, nicht der des Ziels selbst, gilt als Gruppe.
            sammle(kind, gruppe: karte.tiefe == 0 ? nil : karte.titel, in: &liste)
        }
    }

    /// Alle Schritte aller Karten.
    static func schritte(_ karten: [ZielKarte]) -> [ZielSchritt] {
        karten.flatMap { schritte($0) }
    }

    /// Erledigte Schritte in Prozent, gerundet wie der Server (halbe Zahlen nach oben). nil, wenn es keinen Schritt gibt:
    /// Dann gibt es nichts zu rechnen, und die Seite zeigt den leeren Zustand, nie „0 %“.
    static func prozentErledigt(_ karten: [ZielKarte]) -> Int? {
        let alle = schritte(karten)
        guard !alle.isEmpty else { return nil }
        let erledigt = alle.filter { $0.zustand == .erledigt }.count
        return (erledigt * 200 + alle.count) / (alle.count * 2)
    }

    /// Wie viele Schritte noch offen sind (jetzt möglich oder wartend).
    static func offeneSchritte(_ karten: [ZielKarte]) -> Int {
        schritte(karten).filter { $0.zustand != .erledigt }.count
    }

    /// Die Person aus der Auswahl (nil = „Alle“ oder eine Kennung, die es nicht gibt).
    static func person(_ kennung: String?, in daten: ZieleAnsicht) -> ZielePerson? {
        guard let kennung else { return nil }
        return daten.filter.personen.first { $0.kennung == kennung }
    }

    /// Was der Filter von den Karten übrig lässt. „Alle“: alles. Ich: die Ziele mit `meins` (so rechnet der Server schon in der Antwort).
    /// Eine andere Person: Die Antwort sagt nur, was meins ist; für andere Personen lässt die App nichts übrig,
    /// bis die Seite die Antwort mit `?person=` neu abruft (siehe BERICHT_N9).
    static func filtern(_ karten: [ZielKarte], person: ZielePerson?) -> [ZielKarte] {
        guard let person else { return karten }
        guard person.ich else { return [] }
        return karten.filter { $0.meins == true }
    }

    /// Der Inhalt der Seite: aus der Antwort und dem Filter. Der leere Zustand hängt an den Karten, nicht an der Hauptbox:
    /// Auch wenn die Hauptbox „0 %“ sagt und der Filter nichts übrig lässt, steht der leere Zustand da.
    static func inhalt(_ daten: ZieleAnsicht, person kennung: String?) -> ZieleInhalt {
        guard daten.istGeladen else { return .laedt }
        let wahl = person(kennung, in: daten)
        let karten = filtern(daten.ziele, person: wahl)
        if !karten.isEmpty { return .karten(karten) }
        if let wahl { return .keinTreffer(person: wahl.name) }
        return .keineZiele
    }

    /// Die Zahl der Hauptbox. Ohne Filter gilt der fertige Text der Antwort, solange es Karten gibt. Mit Filter wird aus den
    /// Karten gerechnet. Ohne Karten (oder ohne Schritt) „leer“, damit die Hauptbox blass mit „+ Ziel“ steht und nie „0 %“ zeigt.
    static func erledigt(_ daten: ZieleAnsicht, person kennung: String?) -> Wert {
        guard daten.istGeladen else { return .unbekannt }
        let wahl = person(kennung, in: daten)
        let karten = filtern(daten.ziele, person: wahl)
        guard !karten.isEmpty, let prozent = prozentErledigt(karten) else { return .leer }
        if wahl == nil, daten.hauptbox.erledigt.zustand == .wert { return daten.hauptbox.erledigt }
        return Wert(zustand: .wert, wert: Double(prozent), text: "\(prozent) %")
    }

    /// Die Kalender-Ansicht: Tage nach Frist (frühester zuerst), dann „Ohne Frist“. Erledigtes steht nicht darin.
    /// Ein Eintrag ist jeder offene Schritt oder jedes offene Ziel mit eigener oder aus den Schritten abgeleiteter Frist.
    static func tage(_ karten: [ZielKarte]) -> [ZielTag] {
        var mitFrist: [String: (frist: FristAngabe, eintraege: [ZielTagesEintrag])] = [:]
        var ohneFrist: [ZielTagesEintrag] = []
        for ziel in karten where art(ziel) != .erledigt {
            var gefunden = false
            func besuche(_ karte: ZielKarte) {
                if art(karte) == .erledigt { return }
                if let frist = karte.frist ?? karte.fristZu {
                    let eintrag = ZielTagesEintrag(
                        kennung: karte.kennung, titel: karte.titel, zielKennung: ziel.kennung, zielTitel: ziel.titel,
                        istZiel: karte.tiefe == 0, zustand: art(karte)
                    )
                    mitFrist[frist.wert, default: (frist, [])].eintraege.append(eintrag)
                    gefunden = true
                }
                for kind in karte.kinder { besuche(kind) }
            }
            besuche(ziel)
            if !gefunden {
                ohneFrist.append(ZielTagesEintrag(
                    kennung: ziel.kennung, titel: ziel.titel, zielKennung: ziel.kennung, zielTitel: ziel.titel,
                    istZiel: true, zustand: art(ziel)
                ))
            }
        }
        var tage = mitFrist.values
            .sorted { $0.frist.wert < $1.frist.wert }
            .map { ZielTag(frist: $0.frist, eintraege: $0.eintraege) }
        if !ohneFrist.isEmpty { tage.append(ZielTag(frist: nil, eintraege: ohneFrist)) }
        return tage
    }

    /// Das Ziel der obersten Ebene mit dieser Kennung.
    static func ziel(_ kennung: String, in daten: ZieleAnsicht) -> ZielKarte? {
        daten.ziele.first { $0.kennung == kennung }
    }
}

extension ZieleAnsicht {
    /// Die Antwort ist da (der Platzhalter `laedt` hat keine Zeitzone).
    var istGeladen: Bool { !zeitzone.isEmpty }
}
