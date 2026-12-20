import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import OwnView

/// Auftrag N6: Anmelden und Sitzung gegen einen nachgestellten Server (eigene URLProtocol-Attrappe, kein echtes Konto,
/// nur erfundene Adressen). Läuft am Mac im Ziel OwnViewTests und am PC unter Linux-Swift (`nativ/werkzeug/swift_sitzung.mjs`).
@MainActor
final class SitzungTests: XCTestCase {
    private let server = URL(string: "https://server.invalid")!
    private let adresse = "lena@beispiel.at"

    // MARK: - Hilfen

    private func dienst() -> AnmeldeDienst {
        AnmeldeDienst(basis: server, sitzung: AnmeldeDienst.neueSitzung(protokolle: [NachgestellterServer.self]))
    }

    private func sitzung(token: String? = nil) -> (SitzungsZustand, SpeicherImSpeicher) {
        NachgestellterServer.zuruecksetzen()
        let speicher = SpeicherImSpeicher(token.map { GespeicherteSitzung(token: $0, email: adresse) })
        return (SitzungsZustand(dienst: dienst(), speicher: speicher), speicher)
    }

    /// Bis zur Code-Eingabe: Adresse eintragen, „Code senden“.
    private func bisZumCode(_ zustand: SitzungsZustand) async {
        NachgestellterServer.setze("/api/auth/email-otp/send-verification-otp", status: 200, inhalt: #"{"success":true}"#)
        zustand.zurEmail()
        zustand.email = adresse
        await zustand.codeAnfordern()
        XCTAssertEqual(zustand.schritt, .code)
        XCTAssertNil(zustand.fehler)
    }

    private func richtigerCode(token: String = "neu.token") {
        NachgestellterServer.setze("/api/auth/sign-in/email-otp", status: 200,
                                   koepfe: ["Set-Auth-Token": token, "Set-Cookie": "better-auth.session_token=keks; Path=/"],
                                   inhalt: #"{"token":"\#(token)","user":{"email":"lena@beispiel.at"}}"#)
    }

    // MARK: - Ohne und mit Sitzung

    func testOhneSitzungZeigtDieAppDieAnmeldeSeite() async {
        let (zustand, _) = sitzung()
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertFalse(zustand.appDa)
        XCTAssertEqual(zustand.schritt, .start)
    }

    func testMitSitzungErscheintStart() async {
        let (zustand, _) = sitzung(token: "alt.token")
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertTrue(zustand.appDa)
    }

    // MARK: - Code

    /// Richtiger Code „123456“ → Sitzung, Token aus `set-auth-token` im Speicher.
    func testRichtigerCodeFuehrtZurSitzung() async throws {
        let (zustand, speicher) = sitzung()
        await bisZumCode(zustand)
        richtigerCode()
        XCTAssertTrue(zustand.codeGeaendert("123456"), "nach der sechsten Ziffer geht der Code los")
        await zustand.mitCode()
        XCTAssertNil(zustand.fehler)
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertTrue(zustand.appDa)
        XCTAssertEqual(speicher.lesen(), GespeicherteSitzung(token: "neu.token", email: adresse))

        let anmelden = try XCTUnwrap(NachgestellterServer.gesehen.last)
        XCTAssertEqual(anmelden.pfad, "/api/auth/sign-in/email-otp")
        XCTAssertEqual(anmelden.methode, "POST")
        XCTAssertEqual(anmelden.kopf("content-type"), "application/json")
        let inhalt = try XCTUnwrap(JSONSerialization.jsonObject(with: anmelden.inhalt) as? [String: String])
        XCTAssertEqual(inhalt, ["email": adresse, "otp": "123456"])
        let senden = try XCTUnwrap(NachgestellterServer.gesehen.first)
        let codeInhalt = try XCTUnwrap(JSONSerialization.jsonObject(with: senden.inhalt) as? [String: String])
        XCTAssertEqual(codeInhalt, ["email": adresse, "type": "sign-in"])
    }

    /// Falscher Code → „Der Code stimmt nicht.“, keine Sitzung, das Feld ist leer.
    func testFalscherCodeFuehrtZurMeldung() async {
        let (zustand, speicher) = sitzung()
        await bisZumCode(zustand)
        NachgestellterServer.setze("/api/auth/sign-in/email-otp", status: 400, inhalt: #"{"code":"INVALID_OTP","message":"Invalid OTP"}"#)
        zustand.codeGeaendert("000000")
        await zustand.mitCode()
        XCTAssertEqual(zustand.fehler, .codeFalsch)
        XCTAssertEqual(zustand.fehler?.text, "Der Code stimmt nicht.")
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertEqual(zustand.code, "")
        XCTAssertNil(speicher.lesen())
    }

    func testZuVieleVersucheUndAbgelaufenerCode() async {
        let (zustand, _) = sitzung()
        await bisZumCode(zustand)
        NachgestellterServer.setze("/api/auth/sign-in/email-otp", status: 403, inhalt: #"{"code":"TOO_MANY_ATTEMPTS"}"#)
        zustand.codeGeaendert("111111")
        await zustand.mitCode()
        XCTAssertEqual(zustand.fehler?.text, "Zu viele falsche Versuche. Lass dir einen neuen Code schicken.")
        NachgestellterServer.setze("/api/auth/sign-in/email-otp", status: 400, inhalt: #"{"code":"OTP_EXPIRED"}"#)
        zustand.codeGeaendert("222222")
        await zustand.mitCode()
        XCTAssertEqual(zustand.fehler?.text, "Der Code ist abgelaufen. Lass dir einen neuen schicken.")
        XCTAssertEqual(zustand.phase, .anmelden)
    }

    /// Kein Netz → „Keine Verbindung. …“
    func testKeinNetzFuehrtZurMeldung() async {
        let (zustand, _) = sitzung()
        NachgestellterServer.setzeKeinNetz("/api/auth/email-otp/send-verification-otp")
        zustand.zurEmail()
        zustand.email = adresse
        await zustand.codeAnfordern()
        XCTAssertEqual(zustand.fehler, .keinNetz)
        XCTAssertEqual(zustand.fehler?.text, "Keine Verbindung. Prüfe dein Netz und versuch es noch einmal.")
        XCTAssertEqual(zustand.schritt, .email)
    }

    func testUngueltigeAdresseFragtDenServerNicht() async {
        let (zustand, _) = sitzung()
        zustand.zurEmail()
        zustand.email = "lena-at-beispiel"
        await zustand.codeAnfordern()
        XCTAssertEqual(zustand.fehler?.text, "Bitte gib eine gültige E-Mail an.")
        XCTAssertTrue(NachgestellterServer.gesehen.isEmpty)
    }

    func testCodeFeldNimmtNurSechsZiffern() async {
        let (zustand, _) = sitzung()
        await bisZumCode(zustand)
        XCTAssertFalse(zustand.codeGeaendert("12 a3"))
        XCTAssertEqual(zustand.code, "123")
        XCTAssertTrue(zustand.codeGeaendert("1234567"))
        XCTAssertEqual(zustand.code, "123456")
    }

    // MARK: - 401

    /// Abgelaufenes Token: 401 → Token weg, Anmelde-Seite über der App, die App bleibt stehen (nichts geht verloren).
    func test401FuehrtZurueckZurAnmeldeSeite() async {
        let (zustand, speicher) = sitzung(token: "alt.token")
        NachgestellterServer.setze("/api/app/v1/firmen", status: 401, inhalt: #"{"error":"Nicht angemeldet."}"#)
        let stand = zustand.datenStand
        await zustand.start()
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertNil(speicher.lesen())
        XCTAssertEqual(zustand.hinweis, SitzungsZustand.hinweisAbgelaufen)
        XCTAssertTrue(zustand.appDa, "die App bleibt unter der Anmelde-Seite stehen")
        XCTAssertEqual(zustand.datenStand, stand)
        XCTAssertEqual(zustand.email, adresse, "die Adresse steht schon im Feld")

        // Dieselbe Person meldet sich wieder an: weiter wie vorher, die Daten bleiben.
        await bisZumCode(zustand)
        richtigerCode(token: "wieder.token")
        zustand.codeGeaendert("123456")
        await zustand.mitCode()
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertEqual(zustand.datenStand, stand)
        XCTAssertEqual(speicher.lesen()?.token, "wieder.token")
    }

    /// Auch eine spätere Anfrage mit 401 führt zur Anmelde-Seite.
    func test401BeiEinerAnfrage() async {
        let (zustand, speicher) = sitzung(token: "alt.token")
        NachgestellterServer.setze("/api/app/v1/firmen", status: 401, inhalt: "{}")
        do {
            _ = try await zustand.schicke("/api/app/v1/firmen")
            XCTFail("401 muss ein Fehler sein")
        } catch {
            XCTAssertEqual(error as? AnmeldeFehler, .abgelaufen)
        }
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertNil(speicher.lesen())
    }

    /// Ohne Netz beim Start bleibt man angemeldet.
    func testOhneNetzBleibtManAngemeldet() async {
        let (zustand, speicher) = sitzung(token: "alt.token")
        NachgestellterServer.setzeKeinNetz("/api/app/v1/firmen")
        await zustand.start()
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertEqual(speicher.lesen()?.token, "alt.token")
    }

    // MARK: - Abmelden

    /// Abmelden löscht das Token, auch wenn der Server nicht antwortet.
    func testAbmeldenLoeschtDasToken() async throws {
        let (zustand, speicher) = sitzung(token: "alt.token")
        NachgestellterServer.setzeKeinNetz("/api/auth/sign-out")
        let stand = zustand.datenStand
        await zustand.abmelden()
        XCTAssertNil(speicher.lesen())
        XCTAssertNil(zustand.token)
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertFalse(zustand.appDa)
        XCTAssertEqual(zustand.datenStand, stand + 1)
        let abmelden = try XCTUnwrap(NachgestellterServer.gesehen.last)
        XCTAssertEqual(abmelden.pfad, "/api/auth/sign-out")
        XCTAssertEqual(abmelden.kopf("authorization"), "Bearer alt.token")
    }

    func testAnderesKontoBekommtFrischeDaten() async {
        let (zustand, _) = sitzung(token: "alt.token")
        zustand.abgelaufen()
        let stand = zustand.datenStand
        await bisZumCode(zustand)
        NachgestellterServer.setze("/api/auth/sign-in/email-otp", status: 200, koepfe: ["set-auth-token": "max.token"],
                                   inhalt: #"{"user":{"email":"max@beispiel.at"}}"#)
        zustand.email = "max@beispiel.at"
        zustand.codeGeaendert("123456")
        await zustand.mitCode()
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertEqual(zustand.datenStand, stand + 1)
    }

    // MARK: - Apple

    func testMitAppleMitNachgestelltemFenster() async throws {
        let (zustand, speicher) = sitzung()
        NachgestellterServer.setze("/api/auth/apple-app/nonce", status: 200, inhalt: #"{"nonce":"abc123"}"#)
        NachgestellterServer.setze("/api/auth/sign-in/apple-app", status: 200, koepfe: ["set-auth-token": "apple.token"],
                                   inhalt: #"{"user":{"email":"lena@beispiel.at"}}"#)
        var gezeigt: String?
        zustand.appleFenster = { nonce in
            gezeigt = nonce
            return AppleAusweis(idToken: "erfundener.ausweis", code: "c1")
        }
        await zustand.mitApple()
        XCTAssertEqual(gezeigt, "abc123", "das Apple-Fenster bekommt die Einmal-Zahl roh")
        XCTAssertEqual(zustand.phase, .angemeldet)
        XCTAssertEqual(speicher.lesen()?.token, "apple.token")
        let anfrage = try XCTUnwrap(NachgestellterServer.gesehen.last)
        let inhalt = try XCTUnwrap(JSONSerialization.jsonObject(with: anfrage.inhalt) as? [String: String])
        XCTAssertEqual(inhalt, ["idToken": "erfundener.ausweis", "nonce": "abc123"])
    }

    func testAppleAbgebrochenZeigtKeineMeldung() async {
        let (zustand, _) = sitzung()
        NachgestellterServer.setze("/api/auth/apple-app/nonce", status: 200, inhalt: #"{"nonce":"abc123"}"#)
        zustand.appleFenster = { _ in throw AppleAbgebrochen() }
        await zustand.mitApple()
        XCTAssertNil(zustand.fehler)
        XCTAssertEqual(zustand.phase, .anmelden)
    }

    // MARK: - Konto löschen

    func testKontoLoeschenGehtZurAnmeldeSeite() async throws {
        let (zustand, speicher) = sitzung(token: "alt.token")
        NachgestellterServer.setze("/api/konto/loeschen", status: 200,
                                   inhalt: #"{"email":"lena@beispiel.at","apple":false,"loeschen":[],"bleiben":[],"sperren":[],"saetze":["Dein Konto wird gelöscht."],"nichtMehr":[]}"#)
        let blatt = KontoLoeschen(sitzung: zustand)
        await blatt.laden()
        XCTAssertEqual(blatt.vorschau?.saetze, ["Dein Konto wird gelöscht."])
        XCTAssertFalse(blatt.hauptGesperrt)
        blatt.weiter()
        blatt.weiter()
        XCTAssertEqual(blatt.schritt, 3)
        await blatt.codeSchicken()
        XCTAssertTrue(blatt.codeGeschickt)
        blatt.wort = " Löschen "
        blatt.codeGeaendert("654321")
        XCTAssertFalse(blatt.hauptGesperrt)
        await blatt.mitCode()
        XCTAssertNil(blatt.fehler)
        XCTAssertNil(speicher.lesen())
        XCTAssertEqual(zustand.phase, .anmelden)
        XCTAssertEqual(zustand.hinweis, "Dein Konto ist gelöscht.")
        let schritte = NachgestellterServer.gesehen.compactMap { anfrage -> String? in
            (try? JSONSerialization.jsonObject(with: anfrage.inhalt) as? [String: Any])?["schritt"] as? String
        }
        XCTAssertEqual(schritte, ["vorschau", "code", "loeschen"])
    }

    func testKontoLoeschenMitSperreGehtNichtWeiter() async {
        let (zustand, _) = sitzung(token: "alt.token")
        let vorschau = KontoLoeschen.Vorschau(sperren: [KontoLoeschen.Sperre(art: "inhaber", firmaId: "f1", name: "Bäckerei Sonnenkorn",
                                                                             text: "Mach dort zuerst jemand anderen zum Inhaber.")])
        let blatt = KontoLoeschen(sitzung: zustand, vorschau: vorschau)
        XCTAssertTrue(blatt.gesperrt)
        XCTAssertTrue(blatt.hauptGesperrt)
        XCTAssertFalse(KontoLoeschen.istWort("loeschen"))
        XCTAssertTrue(KontoLoeschen.istWort("LÖSCHEN"))
    }

    // MARK: - Köpfe: nur Bearer, nie Origin

    /// Jede Anfrage mit Sitzung trägt genau `Authorization: Bearer <token>`; keine Anfrage trägt `Origin`, `Sec-Fetch-*`,
    /// `Cookie` oder `Referer`. Gegenprobe: ein absichtlich gesetzter `Origin` macht diesen Test rot.
    func testJedeAnfrageHatNurBearerUndKeinenOrigin() async throws {
        let (zustand, _) = sitzung()
        // Anmelden (Antwort setzt auch einen Cookie, der nie zurückkommen darf) …
        await bisZumCode(zustand)
        richtigerCode(token: "sitzung.token")
        zustand.codeGeaendert("123456")
        await zustand.mitCode()
        XCTAssertEqual(zustand.phase, .angemeldet)
        let ohneSitzung = NachgestellterServer.gesehen.count

        // … dann mit Sitzung: Daten, Prüfung beim Start, Konto löschen (Vorschau, Code), Abmelden.
        NachgestellterServer.setze("/api/app/v1/firmen", status: 200, inhalt: "[]")
        NachgestellterServer.setze("/api/konto/loeschen", status: 200, inhalt: #"{"saetze":[],"nichtMehr":[],"sperren":[]}"#)
        _ = try await zustand.schicke("/api/app/v1/firmen")
        await zustand.start()
        let blatt = KontoLoeschen(sitzung: zustand)
        await blatt.laden()
        await blatt.codeSchicken()
        await zustand.abmelden()

        let alle = NachgestellterServer.gesehen
        XCTAssertGreaterThanOrEqual(alle.count, ohneSitzung + 5)
        let erlaubt: Set<String> = ["authorization", "x-zeitzone", "content-type",
                                    // setzt das System selbst, wenn überhaupt
                                    "accept", "accept-language", "accept-encoding", "user-agent", "content-length", "connection", "host"]
        for (nummer, anfrage) in alle.enumerated() {
            let namen = Set(anfrage.koepfe.keys)
            XCTAssertNil(anfrage.kopf("origin"), "Origin in \(anfrage.pfad)")
            XCTAssertNil(anfrage.kopf("cookie"), "Cookie in \(anfrage.pfad)")
            XCTAssertNil(anfrage.kopf("referer"), "Referer in \(anfrage.pfad)")
            XCTAssertTrue(namen.filter { $0.hasPrefix("sec-fetch") }.isEmpty, "Sec-Fetch in \(anfrage.pfad)")
            XCTAssertTrue(namen.isSubset(of: erlaubt), "fremde Köpfe in \(anfrage.pfad): \(namen.subtracting(erlaubt).sorted())")
            XCTAssertNotNil(anfrage.kopf("x-zeitzone"), "X-Zeitzone fehlt in \(anfrage.pfad)")
            if nummer < ohneSitzung {
                XCTAssertNil(anfrage.kopf("authorization"), "vor der Anmeldung kein Token: \(anfrage.pfad)")
            } else {
                XCTAssertEqual(anfrage.kopf("authorization"), "Bearer sitzung.token", "genau Bearer in \(anfrage.pfad)")
            }
            if anfrage.methode == "POST" {
                XCTAssertEqual(anfrage.kopf("content-type"), "application/json", anfrage.pfad)
            }
        }

        // Was die App selbst setzt, genau: Bearer, Zeitzone, bei POST der Inhalt-Typ. Nichts sonst.
        let gebaut = dienst().anfrage("/api/konto/loeschen", token: "t", inhalt: ["schritt": "vorschau"])
        XCTAssertEqual(Set((gebaut.allHTTPHeaderFields ?? [:]).keys.map { $0.lowercased() }), ["authorization", "x-zeitzone", "content-type"])
        XCTAssertEqual(gebaut.value(forHTTPHeaderField: "Authorization"), "Bearer t")
        XCTAssertFalse(gebaut.httpShouldHandleCookies)
    }

    /// Die Sitzung hat keinen Cookie-Speicher und nimmt keine Cookies an.
    func testSitzungLiestNieCookies() async {
        let einstellung = dienst().sitzung.configuration
        XCTAssertNil(einstellung.httpCookieStorage)
        XCTAssertFalse(einstellung.httpShouldSetCookies)
        XCTAssertEqual(einstellung.httpCookieAcceptPolicy, .never)
    }
}

/// Nachgestellter Server: antwortet je Pfad, merkt sich jede Anfrage (Methode, Pfad, Köpfe klein geschrieben, Inhalt).
final class NachgestellterServer: URLProtocol, @unchecked Sendable {
    struct Gesehen: Sendable {
        let methode: String
        let pfad: String
        let koepfe: [String: String]
        let inhalt: Data
        /// Teil nach „?“ (N7: Einstellungen einer Ansicht), sonst nil.
        var abfrage: String? = nil

        func kopf(_ name: String) -> String? { koepfe[name.lowercased()] }
    }

    private enum Verhalten {
        case antwort(status: Int, koepfe: [String: String], inhalt: Data)
        case keinNetz
    }

    private static let schloss = NSLock()
    nonisolated(unsafe) private static var verhalten: [String: Verhalten] = [:]
    nonisolated(unsafe) private static var liste: [Gesehen] = []

    static var gesehen: [Gesehen] {
        schloss.lock()
        defer { schloss.unlock() }
        return liste
    }

    static func zuruecksetzen() {
        schloss.lock()
        verhalten = [:]
        liste = []
        schloss.unlock()
    }

    static func setze(_ pfad: String, status: Int, koepfe: [String: String] = [:], inhalt: String) {
        schloss.lock()
        verhalten[pfad] = .antwort(status: status, koepfe: koepfe, inhalt: Data(inhalt.utf8))
        schloss.unlock()
    }

    static func setzeKeinNetz(_ pfad: String) {
        schloss.lock()
        verhalten[pfad] = .keinNetz
        schloss.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let pfad = request.url?.path ?? ""
        var koepfe: [String: String] = [:]
        for (name, wert) in request.allHTTPHeaderFields ?? [:] {
            koepfe[name.lowercased()] = wert
        }
        let gesehen = Gesehen(methode: request.httpMethod ?? "GET", pfad: pfad, koepfe: koepfe, inhalt: Self.inhalt(von: request),
                              abfrage: request.url?.query)
        Self.schloss.lock()
        Self.liste.append(gesehen)
        let was = Self.verhalten[pfad] ?? .antwort(status: 404, koepfe: [:], inhalt: Data(#"{"error":"Nicht da."}"#.utf8))
        Self.schloss.unlock()

        switch was {
        case .keinNetz:
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        case let .antwort(status, antwortKoepfe, inhalt):
            var alle = antwortKoepfe
            alle["Content-Type"] = "application/json"
            let antwort = HTTPURLResponse(url: request.url ?? URL(string: "https://server.invalid")!, statusCode: status,
                                          httpVersion: "HTTP/1.1", headerFields: alle)!
            client?.urlProtocol(self, didReceive: antwort, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: inhalt)
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}

    /// Inhalt einer Anfrage: am Mac oft nur als Strom (`httpBodyStream`), unter Linux als `httpBody`.
    private static func inhalt(von anfrage: URLRequest) -> Data {
        if let inhalt = anfrage.httpBody { return inhalt }
        guard let strom = anfrage.httpBodyStream else { return Data() }
        strom.open()
        defer { strom.close() }
        var daten = Data()
        var puffer = [UInt8](repeating: 0, count: 4096)
        while strom.hasBytesAvailable {
            let gelesen = strom.read(&puffer, maxLength: puffer.count)
            if gelesen <= 0 { break }
            daten.append(puffer, count: gelesen)
        }
        return daten
    }
}
