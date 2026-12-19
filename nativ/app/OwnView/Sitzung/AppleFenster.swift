import AuthenticationServices
import UIKit

/// „Mit Apple fortfahren“ (Auftrag N6): zeigt Apples Fenster mit der Einmal-Zahl des Servers (`/api/auth/apple-app/nonce`)
/// und liefert den Ausweis (`identityToken`) und den Einmal-Code (`authorizationCode`). Die Einmal-Zahl geht so an Apple,
/// wie der Server sie geschickt hat; der Server vergleicht sie selbst mit dem Ausweis.
/// Abgebrochen: `AppleAbgebrochen` (keine Meldung); sonst `AnmeldeFehler.apple`.
@MainActor
final class AppleFenster: NSObject {
    private let anker: UIWindow
    private var regler: ASAuthorizationController?
    private var warten: CheckedContinuation<AppleAusweis, any Error>?

    private init(anker: UIWindow) {
        self.anker = anker
    }

    /// Für `SitzungsZustand.appleFenster`.
    static func zeigen(_ nonce: String) async throws -> AppleAusweis {
        guard let anker = aktivesFenster() else { throw AnmeldeFehler.apple }
        let fenster = AppleFenster(anker: anker)
        return try await fenster.fragen(nonce)
    }

    private func fragen(_ nonce: String) async throws -> AppleAusweis {
        let anfrage = ASAuthorizationAppleIDProvider().createRequest()
        anfrage.requestedScopes = [.email]
        anfrage.nonce = nonce
        let regler = ASAuthorizationController(authorizationRequests: [anfrage])
        regler.delegate = self
        regler.presentationContextProvider = self
        self.regler = regler
        return try await withCheckedThrowingContinuation { weiter in
            warten = weiter
            regler.performRequests()
        }
    }

    private func fertig(_ ergebnis: Result<AppleAusweis, any Error>) {
        warten?.resume(with: ergebnis)
        warten = nil
        regler = nil
    }

    /// Das Fenster der App, über dem Apples Fenster erscheint.
    private static func aktivesFenster() -> UIWindow? {
        let szenen = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let aktiv = szenen.first { $0.activationState == .foregroundActive } ?? szenen.first
        return aktiv?.keyWindow ?? aktiv?.windows.first
    }
}

extension AppleFenster: @preconcurrency ASAuthorizationControllerDelegate {
    func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        guard let ausweis = authorization.credential as? ASAuthorizationAppleIDCredential,
              let daten = ausweis.identityToken,
              let idToken = String(data: daten, encoding: .utf8) else {
            fertig(.failure(AnmeldeFehler.apple))
            return
        }
        let code = ausweis.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
        fertig(.success(AppleAusweis(idToken: idToken, code: code)))
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        if let apple = error as? ASAuthorizationError, apple.code == .canceled {
            fertig(.failure(AppleAbgebrochen()))
        } else {
            fertig(.failure(AnmeldeFehler.apple))
        }
    }
}

extension AppleFenster: @preconcurrency ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        anker
    }
}
