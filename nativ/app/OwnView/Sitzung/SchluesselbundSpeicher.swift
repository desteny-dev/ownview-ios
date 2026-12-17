import Foundation
import Security

/// Die Sitzung im Schlüsselbund (Auftrag N6): ein Eintrag „Kennwort“ (`kSecClassGenericPassword`) mit Token und Adresse als JSON.
/// Nur auf diesem Gerät (`…ThisDeviceOnly`), lesbar ab dem ersten Entsperren nach dem Start (die App kann so auch im
/// Hintergrund fragen). Gelesen wird einmal, danach aus dem Arbeitsspeicher; Schreiben und Löschen gehen immer in den Schlüsselbund.
@MainActor
final class SchluesselbundSpeicher: TokenSpeicher {
    /// Name des Eintrags (in Tests ein eigener, damit eine echte Sitzung nie berührt wird).
    let dienst: String
    private static let konto = "sitzung"

    private var gelesen = false
    private var sitzung: GespeicherteSitzung?

    init(dienst: String = "at.desteny.ownview.sitzung") {
        self.dienst = dienst
    }

    private var suche: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: dienst,
            kSecAttrAccount as String: Self.konto,
        ]
    }

    func lesen() -> GespeicherteSitzung? {
        if gelesen { return sitzung }
        var abfrage = suche
        abfrage[kSecReturnData as String] = true
        abfrage[kSecMatchLimit as String] = kSecMatchLimitOne
        var ergebnis: CFTypeRef?
        let status = SecItemCopyMatching(abfrage as CFDictionary, &ergebnis)
        switch status {
        case errSecSuccess:
            sitzung = (ergebnis as? Data).flatMap { try? JSONDecoder().decode(GespeicherteSitzung.self, from: $0) }
            gelesen = true
        case errSecItemNotFound:
            sitzung = nil
            gelesen = true
        default:
            // z. B. Gerät seit dem Start noch nie entsperrt: nichts merken, beim nächsten Mal wieder fragen.
            return nil
        }
        return sitzung
    }

    @discardableResult
    func schreiben(_ neu: GespeicherteSitzung) -> Bool {
        guard let daten = try? JSONEncoder().encode(neu) else { return false }
        let werte: [String: Any] = [
            kSecValueData as String: daten,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemUpdate(suche as CFDictionary, werte as CFDictionary)
        if status == errSecItemNotFound {
            let eintrag = suche.merging(werte) { _, neuerWert in neuerWert }
            status = SecItemAdd(eintrag as CFDictionary, nil)
        }
        guard status == errSecSuccess else { return false }
        sitzung = neu
        gelesen = true
        return true
    }

    func loeschen() {
        SecItemDelete(suche as CFDictionary)
        sitzung = nil
        gelesen = true
    }
}
