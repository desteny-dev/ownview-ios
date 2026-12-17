import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Observation

/// „Konto löschen“ (Auftrag N6): dieselbe Bestätigung wie im Web (`app/konto-loeschen.tsx`), dieselbe Route
/// `POST /api/konto/loeschen` mit `schritt` „vorschau“, „code“, „loeschen“. Drei Schritte: Was geschieht · Sicherung ·
/// Bestätigen (Wort „löschen“ und Code aus der E-Mail oder Apple). Danach: Token weg, Anmelde-Seite „Dein Konto ist gelöscht.“
@MainActor
@Observable
final class KontoLoeschen {
    struct Firma: Decodable, Equatable, Identifiable, Sendable {
        let id: String
        let name: String
    }

    struct Sperre: Decodable, Equatable, Sendable {
        let art: String?
        let firmaId: String?
        let name: String?
        let text: String
    }

    struct Vorschau: Decodable, Equatable, Sendable {
        var email: String?
        var apple: Bool?
        var loeschen: [Firma]?
        var sperren: [Sperre]?
        var saetze: [String]?
        var nichtMehr: [String]?
        var festerCode: Bool?
    }

    /// Das Wort, das man tippen muss.
    static let wortZiel = "löschen"
    /// Ohne Netz (wie `OHNE_NETZ` im Web-Blatt).
    static let ohneNetz = "Dafür brauchst du Netz."
    static let pfad = "/api/konto/loeschen"

    /// 1 Was geschieht · 2 Sicherung · 3 Bestätigen.
    var schritt = 1
    private(set) var vorschau: Vorschau?
    var wort = ""
    private(set) var code = ""
    private(set) var codeGeschickt = false
    private(set) var fehler: String?
    private(set) var laeuft = false

    let sitzung: SitzungsZustand

    init(sitzung: SitzungsZustand, vorschau: Vorschau? = nil) {
        self.sitzung = sitzung
        self.vorschau = vorschau
    }

    var gesperrt: Bool { !(vorschau?.sperren ?? []).isEmpty }
    var fest: Bool { vorschau?.festerCode == true }
    var wortStimmt: Bool { Self.istWort(wort) }
    var codeStimmt: Bool { fest ? code.count >= 12 : code.count == 6 && code.allSatisfy { $0.isASCII && $0.isNumber } }
    var appleMoeglich: Bool { vorschau?.apple == true && sitzung.appleFenster != nil }

    /// Hauptknopf gesperrt? (Schritt 1: ohne Vorschau oder mit Sperre; Schritt 3: Wort oder Code fehlt.)
    var hauptGesperrt: Bool {
        switch schritt {
        case 1: return vorschau == nil || gesperrt
        case 3: return laeuft || !wortStimmt || !codeStimmt
        default: return false
        }
    }

    /// Wie der Server: NFC, ohne Leerzeichen am Rand, klein.
    static func istWort(_ text: String) -> Bool {
        text.precomposedStringWithCanonicalMapping.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "de_DE")) == wortZiel
    }

    func codeGeaendert(_ wert: String) {
        code = fest ? String(wert.trimmingCharacters(in: .whitespacesAndNewlines).prefix(128))
            : String(wert.filter { $0.isASCII && $0.isNumber }.prefix(6))
    }

    func weiter() {
        fehler = nil
        if schritt < 3 { schritt += 1 }
    }

    func zurueck() {
        guard !laeuft else { return }
        fehler = nil
        if schritt > 1 { schritt -= 1 }
    }

    /// Vorschau laden (Schritt 1).
    func laden() async {
        do {
            let antwort = try await sitzung.schicke(Self.pfad, inhalt: ["schritt": "vorschau"])
            guard antwort.ok else { throw AnmeldeDienst.fehler(aus: antwort) }
            vorschau = try JSONDecoder().decode(Vorschau.self, from: antwort.daten)
        } catch {
            fehler = Self.satz(error)
        }
    }

    /// „Code per E-Mail schicken“ / „Neuen Code schicken“.
    func codeSchicken() async {
        guard !laeuft else { return }
        laeuft = true
        fehler = nil
        defer { laeuft = false }
        do {
            let antwort = try await sitzung.schicke(Self.pfad, inhalt: ["schritt": "code"])
            guard antwort.ok else { throw AnmeldeDienst.fehler(aus: antwort) }
            codeGeschickt = true
        } catch {
            fehler = Self.satz(error)
        }
    }

    /// „Konto endgültig löschen“ mit dem Code.
    func mitCode() async {
        guard !laeuft, wortStimmt, codeStimmt else { return }
        await loeschen(Loeschen(schritt: "loeschen", wort: wort, code: code, apple: nil))
    }

    /// „Mit Apple bestätigen und löschen“.
    func mitApple() async {
        guard !laeuft, wortStimmt, let fenster = sitzung.appleFenster else { return }
        laeuft = true
        fehler = nil
        let nonce: String
        let ausweis: AppleAusweis
        do {
            nonce = try await sitzung.dienst.appleNonce()
            ausweis = try await fenster(nonce)
        } catch is AppleAbgebrochen {
            laeuft = false
            return
        } catch AnmeldeFehler.keinNetz {
            fehler = Self.ohneNetz
            laeuft = false
            return
        } catch {
            fehler = "Bestätigen mit Apple hat nicht geklappt. Nimm den Code per E-Mail."
            laeuft = false
            return
        }
        laeuft = false
        await loeschen(Loeschen(schritt: "loeschen", wort: wort, code: nil,
                                apple: AppleBestaetigung(idToken: ausweis.idToken, nonce: nonce, code: ausweis.code)))
    }

    private func loeschen(_ inhalt: Loeschen) async {
        laeuft = true
        fehler = nil
        defer { laeuft = false }
        do {
            let antwort = try await sitzung.schicke(Self.pfad, inhalt: inhalt)
            guard antwort.ok else { throw AnmeldeDienst.fehler(aus: antwort) }
            sitzung.kontoGeloescht()
        } catch {
            fehler = Self.satz(error)
        }
    }

    private static func satz(_ fehler: any Error) -> String {
        switch fehler as? AnmeldeFehler {
        case .keinNetz: return ohneNetz
        case .some(let bekannt): return bekannt.text
        case .none: return AnmeldeFehler.unbekannt.text
        }
    }

    private struct AppleBestaetigung: Encodable, Sendable {
        let idToken: String
        let nonce: String
        let code: String?
    }

    private struct Loeschen: Encodable, Sendable {
        let schritt: String
        let wort: String
        let code: String?
        let apple: AppleBestaetigung?
    }
}
