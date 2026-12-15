import SwiftUI

/// Kalender (VORGABE §8), in N1 nur Hauptbox und Filter-Zeile: Kalenderblatt („DO 19“), Titel und Zeile des nächsten
/// Termins; darunter Zeitraum mit Pfeilen, Personen-Filter, Pille „Monat“, Listen-Umschalter. Das Raster kommt später.
/// Alle Texte kommen fertig aus der Antwort des Servers (`KalenderAnsicht`); die Seite rechnet nichts.
struct KalenderSeite: View {
    @Bindable var zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                hauptbox
                filterZeile
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteKalender)
    }

    @ViewBuilder
    private var hauptbox: some View {
        switch daten.hauptbox.naechsterTermin {
        case .keiner:
            HauptboxBlass(bereich: .blau, titel: "Als Nächstes", plusWort: "Termin")
        case .laedt:
            hauptboxMit(oben: .unbekannt, tag: .unbekannt, titel: .unbekannt, zeile: .unbekannt)
        case .termin(let termin):
            hauptboxMit(oben: .text(termin.blattOben), tag: termin.blattTag, titel: .text(termin.titel), zeile: .text(termin.unter))
        }
    }

    private func hauptboxMit(oben: Wert, tag: Wert, titel: Wert, zeile: Wert) -> some View {
        Hauptbox(verlauf: .kalender, titel: "Als Nächstes") {
            HStack(alignment: .center, spacing: Abstand.s16) {
                KalenderBlatt(oben: oben, tag: tag)
                VStack(alignment: .leading, spacing: Abstand.s4) {
                    HauptboxText(wert: titel, schrift: .kopf, farbe: HauptboxVerlauf.kalender.schrift)
                    HauptboxText(wert: zeile, schrift: .klein, farbe: HauptboxVerlauf.kalender.nebenschrift)
                }
            }
        }
    }

    /// Eine Zeile; passt sie nicht (kleines iPhone), stehen Zeitraum und Filter in zwei Zeilen.
    private var filterZeile: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Abstand.s8) {
                zeitraumWahl
                Spacer(minLength: 0)
                filter
            }
            VStack(alignment: .leading, spacing: Abstand.s8) {
                zeitraumWahl
                HStack(spacing: Abstand.s8) {
                    filter
                }
            }
        }
        .schrift(.kopf)
        .foregroundStyle(Farbe.text.wert)
        .buttonStyle(.plain)
    }

    private var zeitraumWahl: some View {
        HStack(spacing: Abstand.s4) {
            RundSchalter(symbol: "chevron.left", beschriftung: "Zeitraum zurück") {}
            TextOderPlatzhalter(wert: daten.zeitraumWert, schrift: .kopf, farbe: Farbe.text.ui)
                .fixedSize()
            RundSchalter(symbol: "chevron.right", beschriftung: "Zeitraum vor") {}
        }
    }

    /// Die Person im Filter. Die Antwort nennt nur die Kennung („alle“ oder eine Person); bis die Personenliste da ist,
    /// steht hier die angemeldete Person.
    private var filterPerson: PersonAnsicht {
        let nutzer = zustand.firmen.nutzer
        return PersonAnsicht(kennung: daten.person, name: nutzer.name, vorname: nutzer.name, kuerzel: nutzer.kuerzel, da: false)
    }

    @ViewBuilder
    private var filter: some View {
        PersonenKreis(person: filterPerson)
            .frame(width: Mass.tippMin, height: Mass.tippMin)
        ZeitraumPille(auswahl: $zustand.kalenderZeitraum, optionen: [.woche, .monat], kennung: Bedienkennung.kalenderPille)
            .fixedSize()
        RundSchalter(symbol: zustand.kalenderListe ? "calendar" : "list.bullet", beschriftung: zustand.kalenderListe ? "Als Raster" : "Als Liste") {
            zustand.kalenderListe.toggle()
        }
    }
}

/// Kalenderblatt in der Hauptbox: oben Wochentag oder Monat klein, Tag groß, auf Glas (VORGABE V2 §3), Schrift weiß.
private struct KalenderBlatt: View {
    let oben: Wert
    let tag: Wert

    var body: some View {
        VStack(spacing: 0) {
            TextOderPlatzhalter(wert: oben, schrift: .kleinFett, farbe: GlasTon.schrift)
            TextOderPlatzhalter(wert: tag, schrift: .zahl, farbe: GlasTon.schrift)
        }
        .frame(width: Mass.kalenderBlatt, height: Mass.kalenderBlatt)
        .background(
            rgb(FesteFarbe.weiss).withAlphaComponent(Deckung.glas).farbe,
            in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous)
        )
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
