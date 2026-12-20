import SwiftUI

/// Ein Eintrag der Liste aller Seiten. Der Bilder-Test (`OwnViewBilderTests`) macht aus jedem Eintrag drei Bilder
/// `<name>__<groesse>.png` (klein, 13promax, 18promax).
struct KatalogEintrag {
    enum Modus: String {
        case hell, dunkel
    }

    /// Dateiname der Bilder, eindeutig, nur a–z, 0–9 und `_`.
    let name: String
    /// Welche Seite.
    let seite: String
    /// Welcher Zustand der Seite.
    let zustand: String
    let modus: Modus
    /// Baut die ganze App (Kopf, Seite, Tab-Leiste) mit einem eigenen Zustand aus den Beispiel-Daten.
    let baue: @MainActor () -> AnyView
}

/// Ein Bereich des Katalogs (Auftrag L1): seine Einträge und womit ihre Namen beginnen. Jeder Bereich steht in seiner eigenen
/// Datei (`Katalog<Bereich>.swift`, `static var bereich`). Eine neue Seite oder ein neuer Zustand kommt nur in die Datei ihres
/// Bereichs; diese Sammel-Datei bleibt dabei unverändert. Die Regeln prüft `OwnViewTests/DatenTests.swift` (jeder Name passt
/// zu genau einem Bereich, keiner doppelt, jeder Eintrag findet seine Beispiel-Daten).
struct KatalogBereich {
    /// Name des Bereichs (für den Bericht im Test).
    let name: String
    /// Womit die Namen beginnen: endet ein Anfang auf `_` (z. B. `gd_`), muss der Name so beginnen; sonst (z. B. `geld`) ist der
    /// Name genau der Anfang oder beginnt mit ihm und `_` (`geld`, `geld_dunkel`).
    let anfaenge: [String]
    let eintraege: [KatalogEintrag]

    /// Passt der Name zu einem Anfang dieses Bereichs?
    func passt(_ name: String) -> Bool {
        anfaenge.contains { anfang in
            anfang.hasSuffix("_") ? name.hasPrefix(anfang) : (name == anfang || name.hasPrefix("\(anfang)_"))
        }
    }
}

/// Liste aller Seiten und Zustände, gesammelt aus den Bereichen (Auftrag L1). Der erste Eintrag ist `start`. Der erste Eintrag
/// einer Seite zeigt sie so, wie man sie normal sieht (hell). Jeder Eintrag baut sich seinen eigenen `AppZustand`.
enum SeitenKatalog {
    /// Die acht Bereiche der App, je aus seiner Datei. Nur ein ganz neuer Bereich kommt hier dazu.
    @MainActor
    static var bereiche: [KatalogBereich] {
        [
            KatalogStart.bereich,
            KatalogKalender.bereich,
            KatalogZiele.bereich,
            KatalogGeld.bereich,
            KatalogTeam.bereich,
            KontoKatalog.bereich,
            KatalogAnmelden.bereich,
            KatalogDokumente.bereich,
        ]
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        bereiche.flatMap(\.eintraege)
    }

    /// So viele Einträge höchstens, über alle Bereiche (mal drei Größen = Bilder). Grund ist die Zeit des App-Baus auf GitHub:
    /// gemessen etwa 3 bis 4 s je Eintrag (Lauf 50527318947: 124 Einträge, Bilder-Schritt 354 s), der ganze Lauf darf
    /// 45 Minuten dauern. Seit Auftrag D4 135 (Lauf 50502432788 mit 135 Einträgen: 501 s). Nicht je Auftrag hochsetzen, nur mit
    /// neuem Grund und neuer Messung. Wie viele Einträge jeder Bereich hat, schreibt `DatenTests` als `OWNVIEW_KATALOG` ins Log.
    static let hoechstens = 135

    /// Ein Eintrag: Zustand aus den Beispiel-Daten, `einstellen` setzt Tab, Daten und Varianten.
    @MainActor
    static func eintrag(
        _ name: String,
        seite: String,
        zustand: String,
        modus: KatalogEintrag.Modus,
        einstellen: @escaping @MainActor (AppZustand) -> Void
    ) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: seite, zustand: zustand, modus: modus) {
            let appZustand = AppZustand()
            einstellen(appZustand)
            return AnyView(Wurzel(zustand: appZustand))
        }
    }
}
