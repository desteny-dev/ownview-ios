import SwiftUI
import Observation

// Auftrag N12: der eigene Zustand des Konto-Blatts (nicht im Speicher `AppZustand`): welche Seite im Blatt offen ist, der Stand des
// Verlaufs und das Erscheinungsbild. Das Blatt legt ihn selbst an; der Katalog setzt ihn von außen über `\.kontoZustand`,
// um eine Seite schon offen zu zeigen (wie `GeldZustand`).

/// Die Seiten, die im Konto-Blatt von rechts kommen. („Firmen-Seite“ schließt das Blatt und öffnet die Seite im Tab.)
enum KontoSeite: Hashable, Sendable {
    case beitrag
    case verlauf
    case einstellungen
}

/// Wie weit der Verlauf geladen ist.
enum KontoVerlaufStand: Equatable, Sendable {
    case laedt
    /// Die Einträge (alle bisher geladenen) und `weiter` (nil = nichts Älteres mehr).
    case da([VerlaufEintrag], weiter: Double?)
    case fehler(String)
}

@MainActor
@Observable
final class KontoZustand {
    /// Der Weg im Blatt (leer = die Liste mit Name, Beitrag, Verlauf …).
    var pfad: [KontoSeite]
    var verlauf: KontoVerlaufStand
    /// Nur der Katalog setzt `jetzt` und `zone` fest, damit die Bilder immer gleich aussehen.
    var jetztFest: Double?
    var zone: TimeZone
    /// Läuft gerade „Ältere laden“?
    private(set) var laedtMehr = false

    init(pfad: [KontoSeite] = [], verlauf: KontoVerlaufStand = .laedt, jetztFest: Double? = nil, zone: TimeZone = .current) {
        self.pfad = pfad
        self.verlauf = verlauf
        self.jetztFest = jetztFest
        self.zone = zone
    }

    var jetzt: Double { jetztFest ?? Date().timeIntervalSince1970 * 1000 }

    /// Die Tage des Verlaufs; leer, solange er lädt.
    var tage: [VerlaufTag] {
        guard case .da(let eintraege, _) = verlauf else { return [] }
        return VerlaufRechnung.gruppiere(eintraege, jetzt: jetzt, zone: zone)
    }

    /// Lädt die neueste Seite des Verlaufs. Ohne Server (Vorführung, Tests) kommt der erfundene Beispiel-Verlauf. Ein schon
    /// gezeigter Verlauf bleibt stehen, bis die neue Antwort da ist; scheitert sie, bleibt er (kein Fehler über Daten).
    func ladeVerlauf(firma: String?, sitzung: SitzungsZustand?) async {
        if case .da = verlauf, sitzung == nil || sitzung?.ohneServer == true { return }
        guard let sitzung, !sitzung.ohneServer else {
            // Das Beispiel hat feste Tage: Ohne Server zählt auch „jetzt“ fest, sonst stünde dort „Do., 10. Dez.“ statt „Heute“.
            if jetztFest == nil {
                jetztFest = VerlaufBeispiel.jetzt
                zone = VerlaufBeispiel.zone
            }
            verlauf = .da(VerlaufBeispiel.eintraege, weiter: nil)
            return
        }
        guard let firma else {
            verlauf = .da([], weiter: nil)
            return
        }
        do {
            let antwort = try await sitzung.schicke(VerlaufRechnung.pfad(firma: firma))
            guard antwort.ok else { throw KontoVerlaufFehler.abgelehnt }
            let seite = try VerlaufRechnung.lies(antwort.daten)
            verlauf = .da(seite.eintraege, weiter: seite.weiter)
        } catch {
            if case .da = verlauf { return }
            verlauf = .fehler("Der Verlauf konnte nicht geladen werden.")
        }
    }

    /// Hängt die nächste ältere Seite an.
    func ladeAeltere(firma: String?, sitzung: SitzungsZustand?) async {
        guard case .da(let bisher, let weiter?) = verlauf, let firma, let sitzung, !laedtMehr else { return }
        laedtMehr = true
        defer { laedtMehr = false }
        do {
            let antwort = try await sitzung.schicke(VerlaufRechnung.pfad(firma: firma, vor: weiter))
            guard antwort.ok else { return }
            let seite = try VerlaufRechnung.lies(antwort.daten)
            verlauf = .da(VerlaufRechnung.zusammen(bisher, seite.eintraege), weiter: seite.weiter)
        } catch {
            // Der bisherige Verlauf bleibt; „Ältere laden“ lässt sich noch einmal tippen.
        }
    }
}

private enum KontoVerlaufFehler: Error {
    case abgelehnt
}

extension EnvironmentValues {
    /// Von außen gesetzter Zustand des Konto-Blatts (Katalog); ohne ihn legt das Blatt einen eigenen an.
    @Entry var kontoZustand: KontoZustand? = nil
}

/// Einstellung „Erscheinungsbild“: hell, dunkel oder wie das iPhone. Gilt nur auf diesem Gerät (der Server hat dafür kein Feld,
/// die Web-App merkt es sich ebenso nur im Browser). Gespeichert in den Benutzer-Vorgaben des Geräts.
enum EinstellungErscheinung: String, CaseIterable, Sendable, Identifiable {
    case system
    case hell
    case dunkel

    static let schluessel = "erscheinungsbild"

    var id: String { rawValue }

    var titel: String {
        switch self {
        case .system: return "System"
        case .hell: return "Hell"
        case .dunkel: return "Dunkel"
        }
    }

    /// nil = so wie das iPhone eingestellt ist.
    var farbschema: ColorScheme? {
        switch self {
        case .system: return nil
        case .hell: return .light
        case .dunkel: return .dark
        }
    }

    /// Ein gespeicherter Text; unbekannt oder leer heißt System.
    static func aus(_ text: String) -> EinstellungErscheinung {
        EinstellungErscheinung(rawValue: text) ?? .system
    }
}
