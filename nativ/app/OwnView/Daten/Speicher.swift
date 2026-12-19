import Foundation

// Auftrag N7: der Speicher. Je Firma ein Speicher für alle Tabs (`SpeicherFirma`); der letzte Stand (nur die Ansichten mit
// Standard-Einstellung und die Firmen-Liste, so wie der Server sie geschickt hat) bleibt auf dem Gerät (`SpeicherAblage`).
// Nur Foundation: dieselbe Datei läuft in den Linux-Tests am PC (`nativ/werkzeug/swift_sitzung.mjs`).

/// Wo der letzte Stand auf dem Gerät liegt.
protocol SpeicherAblage: AnyObject, Sendable {
    func lies(_ name: String) -> Data?
    func schreibe(_ name: String, _ daten: Data)
    /// Alles weg (Abmelden, Konto gelöscht, anderes Konto).
    func leeren()
}

/// Namen der Einträge in der Ablage.
enum SpeicherName {
    static let firmen = "firmen"

    static func ansicht(firma: String, art: AbrufArt) -> String {
        "firma_\(SpeicherDateiAblage.sicher(firma))_\(art.rawValue)"
    }
}

/// Ablage in Dateien: `Application Support/OwnView/Speicher/<name>.json`. Nicht in der Sicherung (iCloud), auf dem iPhone
/// geschützt, bis das Gerät nach dem Start einmal entsperrt wurde.
final class SpeicherDateiAblage: SpeicherAblage, @unchecked Sendable {
    let ordner: URL
    private let sperre = NSLock()

    init(ordner: URL) {
        self.ordner = ordner
    }

    /// Der Ort in der App.
    static func standard() -> SpeicherDateiAblage {
        let basis = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return SpeicherDateiAblage(ordner: basis.appendingPathComponent("OwnView", isDirectory: true)
            .appendingPathComponent("Speicher", isDirectory: true))
    }

    /// Nur Buchstaben, Ziffern, „-“ bleiben; alles andere wird „_“ mit Zeichen-Nummer (keine Pfade aus Kennungen).
    static func sicher(_ text: String) -> String {
        var ergebnis = ""
        for zeichen in text.unicodeScalars {
            if zeichen.isASCII, CharacterSet.alphanumerics.contains(zeichen) || zeichen == "-" {
                ergebnis.unicodeScalars.append(zeichen)
            } else {
                ergebnis += "_\(String(zeichen.value, radix: 16))"
            }
        }
        return ergebnis
    }

    private func ort(_ name: String) -> URL {
        ordner.appendingPathComponent(name + ".json")
    }

    func lies(_ name: String) -> Data? {
        sperre.lock()
        defer { sperre.unlock() }
        return try? Data(contentsOf: ort(name))
    }

    func schreibe(_ name: String, _ daten: Data) {
        sperre.lock()
        defer { sperre.unlock() }
        do {
            try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
            #if os(iOS)
            var werte = URLResourceValues()
            werte.isExcludedFromBackup = true
            var markiert = ordner
            try? markiert.setResourceValues(werte)
            try daten.write(to: ort(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            #else
            try daten.write(to: ort(name), options: [.atomic])
            #endif
        } catch {
            print("OWNVIEW_NATIV_SPEICHER fehler \(name): \(error)")
        }
    }

    func leeren() {
        sperre.lock()
        defer { sperre.unlock() }
        try? FileManager.default.removeItem(at: ordner)
    }
}

/// Ablage nur im Arbeitsspeicher (Tests).
final class SpeicherFluechtig: SpeicherAblage, @unchecked Sendable {
    private var dateien: [String: Data] = [:]
    private let sperre = NSLock()

    init() {}

    func lies(_ name: String) -> Data? {
        sperre.lock()
        defer { sperre.unlock() }
        return dateien[name]
    }

    func schreibe(_ name: String, _ daten: Data) {
        sperre.lock()
        defer { sperre.unlock() }
        dateien[name] = daten
    }

    func leeren() {
        sperre.lock()
        defer { sperre.unlock() }
        dateien = [:]
    }
}

/// Der Speicher einer Firma, für alle Tabs: je Ansicht und Einstellung der letzte Stand. Was die Seiten gerade zeigen, liest
/// `AppZustand` hier heraus; ein Tab-Wechsel ändert daran nichts.
@MainActor
final class SpeicherFirma {
    let kennung: String
    private let ablage: (any SpeicherAblage)?
    private var ansichten: [AbrufAnfrage: AbrufAnsicht] = [:]

    init(kennung: String, ablage: (any SpeicherAblage)?) {
        self.kennung = kennung
        self.ablage = ablage
        // Der letzte Stand vom Gerät (nur Standard-Einstellung).
        guard let ablage else { return }
        for art in AbrufArt.allCases {
            let name = SpeicherName.ansicht(firma: kennung, art: art)
            if let roh = ablage.lies(name), let ansicht = try? AbrufAnsicht.lies(art, roh) {
                ansichten[AbrufAnfrage(firma: kennung, art: art)] = ansicht
            }
        }
    }

    func ansicht(_ anfrage: AbrufAnfrage) -> AbrufAnsicht? {
        ansichten[anfrage]
    }

    /// Merkt sich eine Ansicht; mit JSON und Standard-Einstellung auch auf dem Gerät.
    func merke(_ anfrage: AbrufAnfrage, _ antwort: AbrufAntwort) {
        ansichten[anfrage] = antwort.ansicht
        if anfrage.istStandard, let roh = antwort.roh, !roh.isEmpty, let ablage {
            ablage.schreibe(SpeicherName.ansicht(firma: kennung, art: anfrage.art), roh)
        }
    }
}
