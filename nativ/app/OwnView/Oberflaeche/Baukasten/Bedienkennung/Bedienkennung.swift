import Foundation

/// Alle Kennungen, unter denen die Vorführung (`OwnViewVorfuehrung/`) Knöpfe der App findet.
/// Die Kennungen stehen **nur in diesem Ordner** (`Oberflaeche/Baukasten/Bedienkennung/`): Die App setzt sie mit
/// `.accessibilityIdentifier(Bedienkennung.…)`, die Vorführung sucht mit denselben Namen (der Ordner gehört auch zum Ziel
/// `OwnViewVorfuehrung`, siehe `nativ/app/project.yml`). Nur Foundation, damit die Dateien in beiden Zielen übersetzen.
///
/// Auftrag L1: je Bereich eine Datei (`Bedienkennung<Bereich>.swift` mit `extension Bedienkennung`): Start, Kalender, Ziele,
/// Geld, Team, Konto, Anmelden, Dokumente. Ein Auftrag fasst nur die Datei seines Bereichs an. Hier steht nur, was alle Bereiche
/// teilen (Kopf, Blätter, Hauptbox). Dieselbe Kennung (der Text) zweimal findet `nativ/werkzeug/vor_push.mjs` Regel 4.
enum Bedienkennung {
    /// Firmen-Pille im Kopf (sie öffnet das Firmen-Blatt).
    static let firmenPille = "firmen_pille"
    /// Firmen-Menü als Blatt von unten (Auftrag D2, DESIGN_D2 Punkt 3).
    static let firmenBlatt = "blatt_firmen"
    /// „+“ im Kopf.
    static let neu = "kopf_neu"
    /// Konto-Kreis im Kopf.
    static let konto = "kopf_konto"
    /// ✕ im Kopf eines Blatts.
    static let blattSchliessen = "blatt_schliessen"
    /// Blatt „Neu“ (die Fläche des Blatts).
    static let neuBlatt = "blatt_neu"

    /// Ruhiger Hinweis unter dem Kopf, wenn der Server nicht erreichbar ist (Auftrag N7).
    static let keineVerbindung = "hinweis_keine_verbindung"
    /// Der Satz nach einer abgelehnten oder nicht angekommenen Aktion (unter dem Kopf, Auftrag N14).
    static let aktionMeldung = "hinweis_aktion"

    /// Hauptbox einer Seite.
    static let hauptbox = "hauptbox"
    /// Die leere Hauptbox (ein Tipp startet die Hauptaktion des Tabs) und die Zusatz-Boxen darunter bzw. am Ende (Auftrag D3R).
    static let leereHauptbox = "leere_hauptbox"
    static let zusatzBoxen = "zusatz_boxen"
}
