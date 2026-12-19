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

/// Liste aller Seiten und Zustände (Auftrag D1: 16 Einträge, dazu das Firmen-Menü; Auftrag N6: die Anmelde-Seite). Der erste Eintrag einer Seite zeigt sie so,
/// wie man sie normal sieht (hell). Jeder Eintrag baut sich seinen eigenen `AppZustand`.
enum SeitenKatalog {
    @MainActor
    static var eintraege: [KatalogEintrag] {
        var alle: [KatalogEintrag] = KatalogStart.eintraege
        alle.append(contentsOf: KatalogTabs.eintraege)
        alle.append(contentsOf: KatalogAnmelden.eintraege)
        alle.append(contentsOf: KatalogKalender.eintraege)
        alle.append(contentsOf: KatalogZiele.eintraege)
        alle.append(contentsOf: KatalogGeld.eintraege)
        alle.append(contentsOf: KontoKatalog.eintraege)
        alle.append(contentsOf: KatalogTeam.eintraege)
        alle.append(contentsOf: KatalogAktion.eintraege)
        alle.append(contentsOf: KatalogDokumente.eintraege)
        return alle
    }

    /// So viele Einträge höchstens (mal drei Größen = Bilder). Grund der Grenze ist die Zeit des App-Baus auf GitHub:
    /// der Bilder-Schritt braucht etwa 7 s je Eintrag (68 Einträge = 458 s am 17.12.2026); 120 sind etwa 14 Minuten,
    /// die Grenze des ganzen Laufs sind 45 Minuten. Nicht je Auftrag hochsetzen, sondern nur hier mit neuem Grund.
    /// Auftrag D4 (19.12.2026): 135. Die Seite Dokumente braucht 6 Einträge (voll hell und dunkel, gefiltert, leer, geöffnet,
    /// Blatt „Neues Dokument“), dazu die 9 aus D3R Teil 5 und 7 im Ausgangsstand (zl_ziel_ohne …, ak_termin_ort …).
    /// Gemessen: Lauf 50502432788 mit 135 Einträgen, Bilder-Schritt 501 s, weit unter den 45 Minuten des Laufs.
    /// Auftrag D4B: 124 (Ausgangsstand nativ/z6 125; gd_dokumente_leer hell und dunkel weg, die Kachel öffnet jetzt die Seite
    /// Dokumente mit den dk_-Einträgen; neu gd_transaktionen_bueroklammer). Gemessen: Lauf 50521026748, Bilder-Schritt 418 s.
    /// Grenze bleibt 135.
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
