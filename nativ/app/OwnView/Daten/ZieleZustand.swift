import Foundation

/// Zustand der Seite Ziele, der nicht in `AppZustand` steht (Auftrag N9: Speicher und `AppZustand` bleiben unberührt).
/// Gewählte Person und Liste/Kalender liegen schon in `AppZustand` (`zielePerson`, `zieleKalender`). Hier steht nur,
/// welche Ziel-Seite beim ersten Zeigen offen sein soll; das braucht der Seiten-Katalog (Bild „Ziel-Seite“) und sonst niemand.
/// Der Eintrag hängt am `AppZustand` (schwach), so vererbt sich nichts von einem Katalog-Eintrag auf den nächsten.
@MainActor
enum ZieleVorgabe {
    private static let tabelle = NSMapTable<AppZustand, NSString>.weakToStrongObjects()

    /// Die Ziel-Seite mit dieser Kennung soll beim ersten Zeigen der Seite Ziele offen sein.
    static func oeffne(_ kennung: String, fuer zustand: AppZustand) {
        tabelle.setObject(kennung as NSString, forKey: zustand)
    }

    /// Die Kennung, die offen sein soll, oder nil.
    static func ziel(fuer zustand: AppZustand) -> String? {
        tabelle.object(forKey: zustand).map { $0 as String }
    }
}
