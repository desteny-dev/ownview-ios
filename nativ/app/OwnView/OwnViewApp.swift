import SwiftUI

/// Einstieg der App. In N1 kommen alle Daten aus den Beispiel-Dateien (`nativ/vertrag/beispiele`).
/// Startschalter `-beispiel`: die Vorführung startet so; in N1 zeigt die App ohnehin nur Beispiel-Daten.
/// Beim ersten Erscheinen schreibt die App `OWNVIEW_NATIV_START ok` ins Protokoll (der Lauf prüft diese Zeile).
@main
struct OwnViewApp: App {
    @State private var zustand = AppZustand()

    var body: some Scene {
        WindowGroup {
            Wurzel(zustand: zustand)
                .task {
                    let modus = ProcessInfo.processInfo.arguments.contains("-beispiel") ? "beispiel" : "normal"
                    print("OWNVIEW_NATIV_START ok")
                    print("OWNVIEW_NATIV_MODUS \(modus)")
                }
        }
    }
}
