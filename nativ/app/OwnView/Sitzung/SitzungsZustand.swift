import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Observation

/// Was das Apple-Fenster liefert: der Ausweis (`identityToken`) und der Einmal-Code (`authorizationCode`, nur zum Löschen).
struct AppleAusweis: Equatable, Sendable {
    let idToken: String
    let code: String?
}

/// Das Apple-Fenster wurde geschlossen, ohne etwas zu wählen: keine Meldung.
struct AppleAbgebrochen: Error {}

/// Zeigt das Apple-Fenster mit der Einmal-Zahl des Servers. In der App `AppleFenster.zeigen`, in Tests nachgestellt.
typealias AppleFensterAufruf = @MainActor (_ nonce: String) async throws -> AppleAusweis

/// Anmelden und Sitzung (Auftrag N6). Ohne Sitzung zeigt die App die Anmelde-Seite, mit Sitzung Start.
///
/// - Das Token kommt aus dem Kopf `set-auth-token` und liegt im `TokenSpeicher` (in der App: Schlüsselbund).
/// - Danach trägt jede Anfrage nur `Authorization: Bearer <token>` (`anfrage(_:inhalt:)`), nie `Origin`, `Sec-Fetch-*` oder Cookies.
/// - Antwortet der Server mit 401, ist das Token weg und die Anmelde-Seite liegt ruhig über der App; die App darunter bleibt
///   stehen (nichts geht verloren). Meldet sich dieselbe Person wieder an, geht es dort weiter.
/// - Abmelden löscht das Token sofort, auch ohne Netz.
@MainActor
@Observable
final class SitzungsZustand {
    enum Phase: Equatable, Sendable {
        case anmelden
        case angemeldet
    }

    enum Schritt: Equatable, Sendable {
        /// Willkommen: „Mit Apple fortfahren“, „Loslegen“.
        case start
        /// „Deine E-Mail“
        case email
        /// „Code eingeben“
        case code
    }

    /// Nach so vielen Sekunden darf man den Code neu senden (wie `NEU_SENDEN_NACH_S` im Web).
    static let neuSendenNach: TimeInterval = 30
    /// Nach so vielen Sekunden ohne Erfolg steht die Hilfe unter dem Code-Feld (wie `HILFE_NACH_S`).
    static let hilfeNach: TimeInterval = 60
    /// Hinweis nach einem 401.
    static let hinweisAbgelaufen = "Deine Anmeldung ist abgelaufen. Bitte melde dich wieder an."
    /// Hinweis nach dem Löschen des Kontos (wie im Web).
    static let hinweisGeloescht = "Dein Konto ist gelöscht."

    private(set) var phase: Phase
    /// Die App (Tabs) steht. Nach einem 401 bleibt sie stehen, die Anmelde-Seite liegt darüber.
    private(set) var appDa: Bool
    /// Ändert sich, wenn die Daten der App nicht mehr gelten (Abmelden, Konto gelöscht, ein anderes Konto).
    private(set) var datenStand = 0

    var schritt: Schritt = .start
    var email: String
    private(set) var code = ""
    /// Prüfer-Adresse: fester Zugangscode statt sechs Ziffern.
    private(set) var codeFest = false
    private(set) var fehler: AnmeldeFehler?
    private(set) var hinweis: String?
    private(set) var laeuft = false
    private(set) var arten: AnmeldeArten = .vorher
    private(set) var neuAb: Date?
    private(set) var hilfeAb: Date?
    /// Adresse des angemeldeten Kontos.
    private(set) var kontoEmail: String?

    let dienst: AnmeldeDienst
    let speicher: any TokenSpeicher
    /// Beispiel, Katalog, Test-Wirt: `start()` und `artenLaden()` fragen den Server nicht.
    let ohneServer: Bool
    /// Das Apple-Fenster (in der App gesetzt). Ohne: kein Knopf „Mit Apple fortfahren“.
    var appleFenster: AppleFensterAufruf?
    /// Uhr (Tests stellen sie).
    var uhr: @MainActor () -> Date = { Date() }

    @ObservationIgnored private var artenGeladen = false

    init(dienst: AnmeldeDienst = AnmeldeDienst(), speicher: any TokenSpeicher, ohneServer: Bool = false) {
        self.dienst = dienst
        self.speicher = speicher
        self.ohneServer = ohneServer
        let gespeichert = speicher.lesen()
        phase = gespeichert == nil ? .anmelden : .angemeldet
        appDa = gespeichert != nil
        email = gespeichert?.email ?? ""
        kontoEmail = gespeichert?.email
    }

    /// Für Beispiel-Modus, Katalog und Test-Wirt: angemeldet (oder nicht), ohne Server, ohne Schlüsselbund.
    static func ohneServer(angemeldet: Bool) -> SitzungsZustand {
        let speicher = SpeicherImSpeicher(angemeldet ? GespeicherteSitzung(token: "beispiel.token", email: "lena@beispiel.at") : nil)
        return SitzungsZustand(speicher: speicher, ohneServer: true)
    }

    // MARK: - Zustand für die Ansicht

    var token: String? { speicher.lesen()?.token }

    var adresse: String { email.trimmingCharacters(in: .whitespacesAndNewlines) }

    var codeVollstaendig: Bool { codeFest ? code.count >= 12 : code.count == 6 }

    /// Knopf „Mit Apple fortfahren“: nur, wenn der Server „apple-app“ anbietet und das Fenster da ist.
    var appleMoeglich: Bool { arten.mitApple && appleFenster != nil }

    /// Sekunden, bis man den Code neu senden darf (0: jetzt).
    func neuWarten(_ jetzt: Date) -> Int {
        guard let neuAb else { return 0 }
        return max(0, Int((neuAb.timeIntervalSince(jetzt)).rounded(.up)))
    }

    /// Steht die Hilfe („Kein Code? …“) schon da?
    func hilfeDa(_ jetzt: Date) -> Bool {
        guard schritt == .code, !codeFest, let hilfeAb else { return false }
        return jetzt >= hilfeAb
    }

    // MARK: - Start

    /// Beim Start der App: liegt ein Token da, beim Server fragen, ob es noch gilt (401 → neu anmelden).
    /// Ohne Netz bleibt man angemeldet. Die Arten lädt die Anmelde-Seite selbst (`artenLaden()`), nur ohne Sitzung.
    func start() async {
        guard !ohneServer, phase == .angemeldet, let token else { return }
        do {
            try await dienst.pruefe(token: token)
        } catch AnmeldeFehler.abgelaufen {
            abgelaufen()
        } catch {
            // kein Netz: angemeldet bleiben
        }
    }

    /// Lädt einmal, welche Arten der Server anbietet (für den Knopf „Mit Apple fortfahren“ und die Sätze).
    /// Nur ohne Sitzung: mit Sitzung trägt jede Anfrage das Token, diese hier braucht keins.
    func artenLaden() async {
        guard !ohneServer, !artenGeladen, phase == .anmelden else { return }
        let neu = await dienst.arten()
        if neu != .vorher { artenGeladen = true }
        arten = neu
    }

    /// Nur für Katalog und Tests: einen Zustand der Seite zeigen, ohne den Server zu fragen.
    func zeige(schritt: Schritt, email: String = "", fehler: AnmeldeFehler? = nil, arten: AnmeldeArten? = nil, hinweis: String? = nil) {
        self.schritt = schritt
        self.email = email
        self.fehler = fehler
        self.hinweis = hinweis
        if let arten { self.arten = arten }
    }

    // MARK: - Schritte

    /// „Loslegen“
    func zurEmail() {
        fehler = nil
        schritt = .email
    }

    /// „‹“ oben links: eine Stufe zurück.
    func zurueck() {
        fehler = nil
        switch schritt {
        case .code:
            code = ""
            schritt = .email
        case .email, .start:
            schritt = .start
        }
    }

    /// Das Feld E-Mail hat sich geändert: die Meldung verschwindet beim Weitertippen (wie im Web).
    func emailGeaendert() {
        if fehler != nil { fehler = nil }
    }

    /// „Code senden“ (und „Code neu senden“).
    func codeAnfordern() async {
        guard !laeuft else { return }
        guard Self.siehtAusWieEmail(adresse) else {
            fehler = .emailUngueltig
            return
        }
        laeuft = true
        fehler = nil
        defer { laeuft = false }
        do {
            codeFest = try await dienst.codeSchicken(an: adresse)
            code = ""
            let jetzt = uhr()
            neuAb = jetzt.addingTimeInterval(Self.neuSendenNach)
            if schritt != .code {
                hilfeAb = jetzt.addingTimeInterval(Self.hilfeNach)
                schritt = .code
            }
        } catch {
            fehler = Self.alsFehler(error)
        }
    }

    /// Das Code-Feld hat sich geändert. Nur Ziffern, höchstens sechs (fester Code: bis 128 Zeichen).
    /// `true`: der Code ist vollständig, die Ansicht schickt ihn gleich ab (wie im Web nach der sechsten Ziffer).
    @discardableResult
    func codeGeaendert(_ wert: String) -> Bool {
        if codeFest {
            code = String(wert.trimmingCharacters(in: .whitespacesAndNewlines).prefix(128))
            return false
        }
        code = String(wert.filter { $0.isASCII && $0.isNumber }.prefix(6))
        if fehler != nil { fehler = nil }
        return code.count == 6
    }

    /// Mit dem Code anmelden. Falscher Code: Meldung, das Feld wird leer.
    func mitCode() async {
        guard !laeuft, codeVollstaendig else { return }
        laeuft = true
        fehler = nil
        defer { laeuft = false }
        do {
            angemeldet(try await dienst.mitCode(email: adresse, code: code))
        } catch {
            fehler = Self.alsFehler(error)
            code = ""
        }
    }

    /// „Mit Apple fortfahren“: Einmal-Zahl vom Server, Apple-Fenster, Ausweis an den Server.
    func mitApple() async {
        guard !laeuft, let appleFenster else { return }
        laeuft = true
        fehler = nil
        defer { laeuft = false }
        do {
            let nonce = try await dienst.appleNonce()
            let ausweis = try await appleFenster(nonce)
            angemeldet(try await dienst.mitApple(idToken: ausweis.idToken, nonce: nonce))
        } catch is AppleAbgebrochen {
            // abgebrochen: keine Meldung
        } catch let bekannt as AnmeldeFehler {
            fehler = bekannt == .unbekannt ? .apple : bekannt
        } catch {
            fehler = .apple
        }
    }

    // MARK: - Sitzung

    private func angemeldet(_ anmeldung: Anmeldung) {
        let neueAdresse = anmeldung.email ?? (adresse.isEmpty ? nil : adresse)
        guard speicher.schreiben(GespeicherteSitzung(token: anmeldung.token, email: neueAdresse)) else {
            fehler = .unbekannt
            return
        }
        // Ein anderes Konto als vorher: dessen Daten nicht weiter zeigen.
        if appDa, let alt = kontoEmail, let neu = neueAdresse, alt.lowercased() != neu.lowercased() {
            datenStand += 1
        }
        kontoEmail = neueAdresse
        if let neueAdresse { email = neueAdresse }
        code = ""
        codeFest = false
        fehler = nil
        hinweis = nil
        neuAb = nil
        hilfeAb = nil
        schritt = .start
        appDa = true
        phase = .angemeldet
    }

    /// Der Server hat 401 gesagt: Token löschen, Anmelde-Seite über die App legen. Die App bleibt darunter stehen.
    func abgelaufen() {
        speicher.loeschen()
        guard phase == .angemeldet else { return }
        if let kontoEmail { email = kontoEmail }
        code = ""
        fehler = nil
        schritt = .start
        hinweis = Self.hinweisAbgelaufen
        phase = .anmelden
    }

    /// „Abmelden“: Token sofort löschen (auch ohne Netz), dann beim Server abmelden.
    func abmelden() async {
        let altesToken = token
        speicher.loeschen()
        phase = .anmelden
        appDa = false
        schritt = .start
        code = ""
        fehler = nil
        hinweis = nil
        datenStand += 1
        if let altesToken, !ohneServer {
            await dienst.abmelden(token: altesToken)
        }
    }

    /// Das Konto ist gelöscht (Server hat ja gesagt): Token weg, Anmelde-Seite mit „Dein Konto ist gelöscht.“
    func kontoGeloescht() {
        speicher.loeschen()
        phase = .anmelden
        appDa = false
        schritt = .start
        email = ""
        kontoEmail = nil
        code = ""
        fehler = nil
        hinweis = Self.hinweisGeloescht
        datenStand += 1
    }

    // MARK: - Anfragen mit Sitzung

    /// Anfrage mit `Authorization: Bearer <token>`. Ohne Token: `nil`.
    func anfrage(_ pfad: String, inhalt: (any Encodable & Sendable)? = nil) -> URLRequest? {
        guard let token else { return nil }
        return dienst.anfrage(pfad, token: token, inhalt: inhalt)
    }

    /// Schickt eine Anfrage mit Sitzung. 401 (oder kein Token): Anmelde-Seite, Fehler `abgelaufen`.
    func schicke(_ pfad: String, inhalt: (any Encodable & Sendable)? = nil) async throws -> ServerAntwort {
        guard let anfrage = anfrage(pfad, inhalt: inhalt) else {
            abgelaufen()
            throw AnmeldeFehler.abgelaufen
        }
        let antwort = try await dienst.schicke(anfrage)
        if antwort.status == 401 {
            abgelaufen()
            throw AnmeldeFehler.abgelaufen
        }
        return antwort
    }

    // MARK: - Hilfen

    /// Wie `EINFACHE_EMAIL` im Web: etwas @ etwas . etwas, ohne Leerzeichen.
    static func siehtAusWieEmail(_ text: String) -> Bool {
        text.range(of: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#, options: .regularExpression) != nil
    }

    static func alsFehler(_ fehler: any Error) -> AnmeldeFehler {
        (fehler as? AnmeldeFehler) ?? .unbekannt
    }
}
