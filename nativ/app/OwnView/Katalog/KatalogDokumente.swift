import SwiftUI

/// Katalog: die Seite Dokumente (Auftrag D4), alles mit `dk_` am Anfang. Aus der erfundenen Beispiel-Welt Sonnenkorn
/// (`dokumente__voll` für die Bäckerei, `dokumente__leer` für Sonnenkorn Online). Die Seite steht so, wie man sie aus Geld
/// öffnet: als Detailseite mit kleinem Titel neben dem runden Zurück-Knopf (der Stapel beginnt mit einer leeren Seite „Geld“;
/// in der App öffnet die Kachel „Dokumente“ auf der Seite Geld dieselbe Seite, Auftrag D4B).
enum KatalogDokumente {
    /// Firma mit Dokumenten (Rechnung Mehl an der Buchung Mehl, Mietvertrag, Beleg ohne Buchung) und Firma ohne.
    static let firmaVoll = "baeckerei"
    static let firmaLeer = "online"

    /// Bereich Dokumente im Katalog (Auftrag L1): Namen `dk_`.
    @MainActor
    static var bereich: KatalogBereich {
        KatalogBereich(name: "Dokumente", anfaenge: ["dk_"], eintraege: eintraege)
    }

    @MainActor
    static var eintraege: [KatalogEintrag] {
        [
            eintrag("dk_voll", zustand: "voll: Hauptbox, eine Filterzeile, drei Dokumente, eines mit Büroklammer", modus: .hell) {
                DokumenteKatalogBild(zustand: zustand(firmaVoll), ziele: [.liste])
            },
            eintrag("dk_voll_dunkel", zustand: "voll, dunkel", modus: .dunkel) {
                DokumenteKatalogBild(zustand: zustand(firmaVoll), ziele: [.liste])
            },
            eintrag("dk_gefiltert", zustand: "Filter Belege: nur der Beleg (Foto, ohne Buchung)", modus: .hell) {
                DokumenteKatalogBild(zustand: zustand(firmaVoll, art: .beleg), ziele: [.liste])
            },
            eintrag("dk_leer", zustand: "leer: leere Hauptbox mit „+“ und „Dokument“, darunter Zusatz-Boxen", modus: .hell) {
                DokumenteKatalogBild(zustand: zustand(firmaLeer), ziele: [.liste])
            },
            eintrag("dk_offen", zustand: "geöffnet: die Rechnung groß, Name, Art, Buchung mit Büroklammer, Löschen", modus: .hell) {
                let dokumente = zustand(firmaVoll)
                var ziele: [DokumenteKatalogZiel] = [.liste]
                if let rechnung = dokumente.ansicht.dokumente.first(where: { $0.buchung != nil }) ?? dokumente.ansicht.dokumente.first {
                    ziele.append(.dokument(rechnung))
                }
                return DokumenteKatalogBild(zustand: dokumente, ziele: ziele)
            },
            eintrag("dk_hochladen", zustand: "Blatt „Neues Dokument“ aus einer Buchung: Scannen, Fotos, Dateien, Buchung vorgewählt", modus: .hell) {
                DokumenteHochladenKatalogBild(zustand: zustand(firmaVoll))
            },
        ]
    }

    @MainActor
    static func zustand(_ firma: String, art: DokumentFilterArt = .alle) -> DokumenteZustand {
        DokumenteZustand(firma: firma, quelle: DokumenteBeispiel(), art: art)
    }

    @MainActor
    private static func eintrag<Inhalt: View>(_ name: String, zustand: String, modus: KatalogEintrag.Modus,
                                              baue: @escaping @MainActor () -> Inhalt) -> KatalogEintrag {
        KatalogEintrag(name: name, seite: "Dokumente", zustand: zustand, modus: modus) {
            AnyView(baue())
        }
    }
}

/// Was im Stapel der Katalog-Bilder offen ist.
enum DokumenteKatalogZiel: Hashable {
    case liste
    case dokument(DokumentEintrag)
}

/// Die Seite Dokumente (und auf Wunsch ein Dokument) als geöffnete Detailseiten, mit dem runden Zurück-Knopf.
struct DokumenteKatalogBild: View {
    let zustand: DokumenteZustand
    @State private var ziele: [DokumenteKatalogZiel]

    init(zustand: DokumenteZustand, ziele: [DokumenteKatalogZiel]) {
        self.zustand = zustand
        _ziele = State(initialValue: ziele)
    }

    var body: some View {
        NavigationStack(path: $ziele) {
            Farbe.hintergrund.wert
                .ignoresSafeArea()
                .detailKopf("Geld")
                .navigationDestination(for: DokumenteKatalogZiel.self) { ziel in
                    switch ziel {
                    case .liste:
                        DokumenteSeite(zustand: zustand)
                    case .dokument(let eintrag):
                        DokumentSeite(zustand: zustand, eintrag: eintrag)
                    }
                }
        }
    }
}

/// Das Blatt „Neues Dokument“ über der abgedunkelten Seite, wie nach „Hochladen“ in der Buchung Mehl: die Buchung ist schon
/// gewählt (Büroklammer), die erfundene Rechnung als gewählte Datei.
struct DokumenteHochladenKatalogBild: View {
    let zustand: DokumenteZustand

    var body: some View {
        let rechnung = zustand.ansicht.dokumente.first { $0.buchung != nil }
        let datei = rechnung.map { DokumentGewaehlt(daten: DokumenteBeispiel.erfunden($0), dateiName: "\($0.name).pdf") }
        ZStack(alignment: .bottom) {
            DokumenteKatalogBild(zustand: zustand, ziele: [.liste])
                .allowsHitTesting(false)
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            DokumentHochladenBlatt(zustand: zustand, vorgewaehlt: rechnung?.buchung?.kennung, datei: datei)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: Ecke.hauptbox, topTrailingRadius: Ecke.hauptbox, style: .continuous))
                .padding(.top, Abstand.s24)
                .ignoresSafeArea(edges: .bottom)
        }
    }
}
