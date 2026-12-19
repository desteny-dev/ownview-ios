import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Was beim Anmelden schiefgehen kann, mit dem Satz, den die Anmelde-Seite zeigt (dieselben Sätze wie `app/anmelden.tsx`).
enum AnmeldeFehler: Error, Equatable, Sendable {
    /// `INVALID_OTP`
    case codeFalsch
    /// `OTP_EXPIRED`
    case codeAbgelaufen
    /// `TOO_MANY_ATTEMPTS`
    case zuVieleVersuche
    /// Keine Antwort vom Server (kein Netz, Zeit abgelaufen).
    case keinNetz
    /// Die Adresse sieht nicht wie eine E-Mail aus (wird vor dem Senden geprüft).
    case emailUngueltig
    /// Anmelden mit Apple ging nicht (Apple-Fenster oder Server).
    case apple
    /// Das Token gilt nicht mehr (401): ruhig neu anmelden.
    case abgelaufen
    /// Ein anderer Fehler mit dem Satz des Servers.
    case server(String)
    /// Ohne Satz.
    case unbekannt

    var text: String {
        switch self {
        case .codeFalsch: return "Der Code stimmt nicht."
        case .codeAbgelaufen: return "Der Code ist abgelaufen. Lass dir einen neuen schicken."
        case .zuVieleVersuche: return "Zu viele falsche Versuche. Lass dir einen neuen Code schicken."
        case .keinNetz: return "Keine Verbindung. Prüfe dein Netz und versuch es noch einmal."
        case .emailUngueltig: return "Bitte gib eine gültige E-Mail an."
        case .apple: return "Anmelden mit Apple hat nicht geklappt. Versuch es noch einmal oder nimm den E-Mail-Code."
        case .abgelaufen: return "Deine Anmeldung ist abgelaufen. Bitte melde dich wieder an."
        case .server(let satz): return satz
        case .unbekannt: return "Das hat nicht geklappt."
        }
    }
}

/// Was der Server über die Anmeldung sagt (`GET /api/auth/arten`).
struct AnmeldeArten: Equatable, Sendable {
    /// z. B. „email“, „apple-app“. Den Knopf „Mit Apple fortfahren“ gibt es nur mit „apple-app“.
    var arten: [String]
    /// Registrierung „offen“ (jede Adresse bekommt einen Code) oder nur mit Einladung.
    var offen: Bool

    /// Bevor der Server geantwortet hat: nur E-Mail, nur mit Einladung (wie die Web-App).
    static let vorher = AnmeldeArten(arten: ["email"], offen: false)

    var mitApple: Bool { arten.contains("apple-app") }
}

/// Eine gelungene Anmeldung: das Token aus dem Kopf `set-auth-token` und die Adresse des Kontos.
struct Anmeldung: Equatable, Sendable {
    let token: String
    let email: String?
}

/// Antwort des Servers, roh.
struct ServerAntwort: Sendable {
    let status: Int
    let daten: Data
    /// Kopf `set-auth-token` (nur nach dem Anmelden).
    let token: String?

    var ok: Bool { (200..<300).contains(status) }
}

/// Spricht mit dem Server über Better Auth (Bericht N5): **nur** `Authorization: Bearer`, `X-Zeitzone` und bei POST
/// `Content-Type: application/json`. Nie `Origin`, nie `Sec-Fetch-*`, nie ein Cookie: die Sitzung hat keinen
/// Cookie-Speicher, nimmt keine Cookies an und schickt keine (E393).
struct AnmeldeDienst: Sendable {
    let basis: URL
    let sitzung: URLSession

    init(basis: URL = Netz.server, sitzung: URLSession = AnmeldeDienst.neueSitzung()) {
        self.basis = basis
        self.sitzung = sitzung
    }

    /// Eine Sitzung ohne Cookies und ohne Zwischenspeicher. `protokolle`: nur für Tests (nachgestellter Server).
    static func neueSitzung(protokolle: [AnyClass]? = nil) -> URLSession {
        let einstellung = URLSessionConfiguration.ephemeral
        einstellung.httpCookieStorage = nil
        einstellung.httpCookieAcceptPolicy = .never
        einstellung.httpShouldSetCookies = false
        einstellung.urlCache = nil
        einstellung.requestCachePolicy = .reloadIgnoringLocalCacheData
        einstellung.timeoutIntervalForRequest = 20
        if let protokolle {
            einstellung.protocolClasses = protokolle
        }
        return URLSession(configuration: einstellung)
    }

    // MARK: - Anfragen

    /// Baut eine Anfrage. Mit `token` trägt sie `Authorization: Bearer <token>`; mit `inhalt` ist sie ein POST mit JSON.
    func anfrage(_ pfad: String, token: String? = nil, inhalt: (any Encodable & Sendable)? = nil) -> URLRequest {
        let adresse = URL(string: basis.absoluteString + pfad) ?? basis
        var anfrage = Netz.anfrage(adresse)
        anfrage.httpShouldHandleCookies = false
        anfrage.cachePolicy = .reloadIgnoringLocalCacheData
        if let token {
            anfrage.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let inhalt {
            anfrage.httpMethod = "POST"
            anfrage.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let schreiber = JSONEncoder()
            schreiber.outputFormatting = [.sortedKeys]
            anfrage.httpBody = try? schreiber.encode(inhalt)
        } else {
            anfrage.httpMethod = "GET"
        }
        return anfrage
    }

    /// Schickt eine Anfrage. Keine Antwort (kein Netz, Zeit um): `AnmeldeFehler.keinNetz`.
    func schicke(_ anfrage: URLRequest) async throws -> ServerAntwort {
        let daten: Data
        let antwort: URLResponse
        do {
            (daten, antwort) = try await sitzung.data(for: anfrage)
        } catch {
            throw AnmeldeFehler.keinNetz
        }
        guard let http = antwort as? HTTPURLResponse else { throw AnmeldeFehler.unbekannt }
        let token = http.value(forHTTPHeaderField: "set-auth-token")
        return ServerAntwort(status: http.statusCode, daten: daten, token: token?.isEmpty == false ? token : nil)
    }

    // MARK: - Schritte der Anmeldung

    /// Welche Arten der Server anbietet. Ohne Antwort: `AnmeldeArten.vorher`.
    func arten() async -> AnmeldeArten {
        guard let antwort = try? await schicke(anfrage("/api/auth/arten")), antwort.ok,
              let daten = try? JSONDecoder().decode(ArtenDaten.self, from: antwort.daten) else {
            return .vorher
        }
        return AnmeldeArten(arten: daten.arten ?? ["email"], offen: daten.registrierung == "offen")
    }

    /// Code an die Adresse schicken. Ergebnis `true`: die Prüfer-Adresse mit festem Code (kein Mail, langer Code).
    func codeSchicken(an email: String) async throws -> Bool {
        let antwort = try await schicke(anfrage("/api/auth/email-otp/send-verification-otp",
                                                inhalt: ["email": email, "type": "sign-in"]))
        guard antwort.ok else { throw Self.fehler(aus: antwort) }
        return Self.lies(antwort).codeArt == "fest"
    }

    /// Mit dem Code anmelden. Das Token steht im Kopf `set-auth-token`.
    func mitCode(email: String, code: String) async throws -> Anmeldung {
        let antwort = try await schicke(anfrage("/api/auth/sign-in/email-otp", inhalt: ["email": email, "otp": code]))
        guard antwort.ok else { throw Self.fehler(aus: antwort) }
        guard let token = antwort.token else { throw AnmeldeFehler.unbekannt }
        return Anmeldung(token: token, email: Self.lies(antwort).user?.email ?? email)
    }

    /// Einmal-Zahl (nonce) für Apple holen (10 Minuten gültig, einmal).
    func appleNonce() async throws -> String {
        let antwort = try await schicke(anfrage("/api/auth/apple-app/nonce", inhalt: [String: String]()))
        guard antwort.ok, let nonce = Self.lies(antwort).nonce, !nonce.isEmpty else { throw AnmeldeFehler.apple }
        return nonce
    }

    /// Mit dem Ausweis von Apple anmelden (`idToken` aus dem Apple-Fenster, dieselbe `nonce`).
    func mitApple(idToken: String, nonce: String) async throws -> Anmeldung {
        let antwort = try await schicke(anfrage("/api/auth/sign-in/apple-app", inhalt: ["idToken": idToken, "nonce": nonce]))
        guard antwort.ok else {
            let daten = Self.lies(antwort)
            if let code = daten.code, let satz = Self.appleMeldung[code] { throw AnmeldeFehler.server(satz) }
            throw AnmeldeFehler.apple
        }
        guard let token = antwort.token else { throw AnmeldeFehler.apple }
        return Anmeldung(token: token, email: Self.lies(antwort).user?.email)
    }

    /// Gilt das Token noch? 401: nein (`AnmeldeFehler.abgelaufen`). Kein Netz: `AnmeldeFehler.keinNetz`.
    func pruefe(token: String) async throws {
        let antwort = try await schicke(anfrage("/api/app/v1/firmen", token: token))
        if antwort.status == 401 { throw AnmeldeFehler.abgelaufen }
    }

    /// Beim Server abmelden. Fehler zählen nicht: das Token ist auf dem Gerät ohnehin weg.
    func abmelden(token: String) async {
        _ = try? await schicke(anfrage("/api/auth/sign-out", token: token, inhalt: [String: String]()))
    }

    // MARK: - Antworten lesen

    /// Sätze zu den Fehler-Codes von Better Auth (wie `CODE_MELDUNG` in `app/anmelden.tsx`).
    static let codeFehler: [String: AnmeldeFehler] = [
        "INVALID_OTP": .codeFalsch,
        "OTP_EXPIRED": .codeAbgelaufen,
        "TOO_MANY_ATTEMPTS": .zuVieleVersuche,
    ]

    /// Sätze zu den Fehlern nach Apple (wie `ANBIETER_MELDUNG` in `app/anmelden.tsx`).
    static let appleMeldung: [String: String] = [
        "EINLADUNG_FEHLT": "Melde dich mit der E-Mail an, an die deine Einladung ging.",
        "MEHRERE_KONTEN": "Zu dieser E-Mail gibt es mehrere Konten. Bitte melde dich bei uns.",
    ]

    /// Fehler aus einer Antwort: bekannter Code → fester Satz, sonst der Satz des Servers, sonst „Das hat nicht geklappt.“.
    static func fehler(aus antwort: ServerAntwort) -> AnmeldeFehler {
        let daten = lies(antwort)
        if let code = daten.code, let bekannt = codeFehler[code] { return bekannt }
        if antwort.status == 401 && daten.error == nil { return .abgelaufen }
        if let satz = daten.error, !satz.isEmpty { return .server(satz) }
        return .unbekannt
    }

    static func lies(_ antwort: ServerAntwort) -> AntwortDaten {
        (try? JSONDecoder().decode(AntwortDaten.self, from: antwort.daten)) ?? AntwortDaten()
    }
}

/// Felder, die eine Antwort haben kann (alle wahlweise).
struct AntwortDaten: Decodable, Sendable {
    struct Nutzer: Decodable, Sendable {
        var email: String?
    }

    var error: String?
    var code: String?
    var nonce: String?
    var codeArt: String?
    var user: Nutzer?
}

private struct ArtenDaten: Decodable {
    var arten: [String]?
    var registrierung: String?
}
