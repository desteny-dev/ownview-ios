import SwiftUI

/// Kalender (VORGABE §8), in N1 nur Hauptbox und Filter-Zeile: Kalenderblatt („DO 19“), Titel und Zeile des nächsten
/// Termins; darunter Monat mit Pfeilen, Personen-Filter, Pille „Monat“, Listen-Umschalter. Das Raster kommt später.
struct KalenderSeite: View {
    @Bindable var zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                Hauptbox(verlauf: .kalender, titel: "Als Nächstes") {
                    HStack(alignment: .center, spacing: Abstand.s16) {
                        KalenderBlatt(wochentag: daten.blattWochentag, tag: daten.blattTag)
                        VStack(alignment: .leading, spacing: Abstand.s4) {
                            HauptboxText(wert: daten.titel, schrift: .kopf, farbe: HauptboxVerlauf.kalender.schrift)
                            HauptboxText(wert: daten.zeile, schrift: .klein, farbe: HauptboxVerlauf.kalender.nebenschrift)
                        }
                    }
                }
                filterZeile
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteKalender)
    }

    /// Eine Zeile; passt sie nicht (kleines iPhone), stehen Monat und Filter in zwei Zeilen.
    private var filterZeile: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Abstand.s8) {
                monatWahl
                Spacer(minLength: 0)
                filter
            }
            VStack(alignment: .leading, spacing: Abstand.s8) {
                monatWahl
                HStack(spacing: Abstand.s8) {
                    filter
                }
            }
        }
        .schrift(.kopf)
        .foregroundStyle(Farbe.text.wert)
        .buttonStyle(.plain)
    }

    private var monatWahl: some View {
        HStack(spacing: Abstand.s4) {
            Button {} label: {
                Image(systemName: "chevron.left")
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Monat zurück")
            TextOderPlatzhalter(wert: daten.monat, schrift: .kopf, farbe: Farbe.text.ui)
                .fixedSize()
            Button {} label: {
                Image(systemName: "chevron.right")
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Monat vor")
        }
    }

    @ViewBuilder
    private var filter: some View {
        PersonenKreis(person: daten.person)
            .frame(width: Mass.tippMin, height: Mass.tippMin)
        ZeitraumPille(auswahl: $zustand.kalenderZeitraum, optionen: [.woche, .monat], kennung: Bedienkennung.kalenderPille)
            .fixedSize()
        RundSchalter(symbol: zustand.kalenderListe ? "calendar" : "list.bullet", beschriftung: zustand.kalenderListe ? "Als Raster" : "Als Liste") {
            zustand.kalenderListe.toggle()
        }
    }
}

/// Kalenderblatt in der Hauptbox: Wochentag klein, Tag groß, auf der Karten-Fläche.
private struct KalenderBlatt: View {
    let wochentag: Wert
    let tag: Wert

    var body: some View {
        VStack(spacing: 0) {
            TextOderPlatzhalter(wert: wochentag, schrift: .kleinFett, farbe: BereichFarbe.blau.schrift)
            TextOderPlatzhalter(wert: tag, schrift: .zahl, farbe: Farbe.text.ui)
        }
        .frame(width: Mass.kalenderBlatt, height: Mass.kalenderBlatt)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Text auf dem Verlauf einer Hauptbox; unbekannt: Platzhalter in der Schrift-Farbe des Verlaufs.
struct HauptboxText: View {
    let wert: Wert
    let schrift: Schrift
    let farbe: UIColor

    var body: some View {
        switch wert.zustand {
        case .wert:
            Text(wert.text ?? "")
                .schrift(schrift)
                .foregroundStyle(farbe.farbe)
                .lineLimit(2)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: farbe.withAlphaComponent(Deckung.platzhalterAufVerlauf))
        case .leer:
            EmptyView()
        }
    }
}
