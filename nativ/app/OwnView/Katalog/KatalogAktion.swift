import Foundation

/// Die feste Uhr der Katalog-Bilder, in denen die App handelt (Auftrag N14): Zeit läuft (`ak_zeit_…` in `KatalogStart`) und das
/// Blatt „Neuer Termin“ (`ak_termin_…` in `KatalogKalender`). Die Uhr steht für die Bilder still (`festeZeit`), damit sie immer gleich
/// aussehen. Seit Auftrag L1 stehen die Einträge selbst in den Dateien ihres Bereichs.
enum KatalogAktion {
    /// 17.12.2026, 13:35 UTC (14:35 in Wien); die Zeit läuft seit 12:12 UTC, also 1:23 (dazu 1:30 von heute davor).
    static let jetzt = Date(timeIntervalSince1970: 1_797_514_500)
    static let seit = "2026-12-17T12:12:00Z"
}
