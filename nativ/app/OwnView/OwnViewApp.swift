import SwiftUI

/// Einstieg der App. In N1 kommen alle Daten aus den Beispiel-Dateien (`nativ/vertrag/beispiele`).
/// Startschalter `-beispiel`: die Vorführung startet so; dann ist man ohne Server und ohne Schlüsselbund angemeldet (erfundene
/// Sitzung). Ebenso, wenn die App nur Wirt der Tests ist. Sonst liegt die Sitzung im Schlüsselbund (Auftrag N6, `Einstieg`).
/// Beim ersten Erscheinen schreibt die App `OWNVIEW_NATIV_START ok` ins Protokoll (der Lauf prüft diese Zeile).
@main
struct OwnViewApp: App {
    @State private var sitzung = OwnViewApp.neueSitzung()
    @State private var zustand = AppZustand()

    var body: some Scene {
        WindowGroup {
            Einstieg(sitzung: sitzung, zustand: $zustand)
                .task {
                    print("OWNVIEW_NATIV_START ok")
                    let modus = ProcessInfo.processInfo.arguments.contains("-beispiel") ? "beispiel" : "normal"
                    print("OWNVIEW_NATIV_MODUS \(modus)")
                }
        }
    }

    /// Vorführung (`-beispiel`) oder Wirt der Tests: ohne Server.
    private static var ohneServer: Bool {
        let prozess = ProcessInfo.processInfo
        return prozess.arguments.contains("-beispiel") || prozess.environment["XCTestConfigurationFilePath"] != nil
    }

    @MainActor
    private static func neueSitzung() -> SitzungsZustand {
        if ohneServer {
            return SitzungsZustand.ohneServer(angemeldet: true)
        }
        let sitzung = SitzungsZustand(speicher: SchluesselbundSpeicher())
        sitzung.appleFenster = { nonce in
            try await AppleFenster.zeigen(nonce)
        }
        return sitzung
    }
}
