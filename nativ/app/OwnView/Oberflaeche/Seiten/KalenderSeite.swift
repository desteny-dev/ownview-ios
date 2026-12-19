import SwiftUI

/// Kalender (VORGABE §8, Auftrag N8): Hauptbox mit Kalenderblatt („DO 19“), Titel und Zeile des nächsten Termins, oben rechts
/// in der Box die Pille Woche/Monat/Jahr (Auftrag D3S Punkt 5, Apple-Menü an der Pille); darunter die eine kompakte Zeile mit
/// dem Namen des Zeitraums und seinen Pfeilen, dem Personen-Filter und dem Umschalter Liste/Raster; darunter je nach Pille das
/// Monats-Raster, die Woche, das Jahr oder die Liste
/// (`KalenderAnsichten.swift`). Ein Tipp auf einen Termin öffnet die Seite „Termin“ von rechts.
/// Alle Texte kommen fertig aus der Antwort des Servers (`KalenderAnsicht`); gerechnet wird nur das Raster (`KalenderRechnung`).
struct KalenderSeite: View {
    @Bindable var zustand: AppZustand

    private var daten: KalenderAnsicht { zustand.kalender }

    var body: some View {
        SeitenStapel {
            hauptbox
            if leer {
                ZusatzBoxen(bereich: .blau, boxen: zusatz)
            }
            filterZeile
            KalenderInhalt(zustand: zustand)
            if !leer {
                ZusatzBoxen(bereich: .blau, boxen: zusatz)
            }
        }
        .accessibilityIdentifier(Bedienkennung.seiteKalender)
    }

    @ViewBuilder
    private var hauptbox: some View {
        switch daten.hauptbox.naechsterTermin {
        case .keiner:
            LeereHauptbox(verlauf: .kalender, titel: "Als Nächstes", wort: "Erster Termin", aktion: { zustand.blatt = .termin }) {
                zeitraumPille
            }
        case .laedt:
            hauptboxMit(oben: .unbekannt, tag: .unbekannt, titel: .unbekannt, zeile: .unbekannt)
        case .termin(let termin):
            hauptboxMit(oben: .text(termin.blattOben), tag: termin.blattTag, titel: .text(termin.titel), zeile: .text(termin.unter))
        }
    }

    /// Kein Termin vor uns: der Tab gilt als leer (Auftrag D3R Punkt 4), die Zusatz-Boxen stehen direkt unter der Hauptbox.
    private var leer: Bool {
        if case .keiner = daten.hauptbox.naechsterTermin { return true }
        return false
    }

    /// Zusatz-Boxen des Kalenders: nur, was die Web-App kann. Das Abo für den iPhone-Kalender steht im Profil der Web-App,
    /// „Zeit nachtragen“ auf ihrer Startseite; beides hat die App noch nicht.
    private var zusatz: [ZusatzBox] {
        [
            ZusatzBox(symbol: "calendar.badge.plus", name: "Kalender abonnieren", ziel: .web("/profil")),
            ZusatzBox(symbol: "clock.arrow.circlepath", name: "Zeit nachtragen", ziel: .web("/")),
        ]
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
        } filter: {
            zeitraumPille
        }
    }

    /// Der wichtigste Filter oben rechts in der Box: Woche, Monat oder Jahr (Apple-Menü an der Pille).
    private var zeitraumPille: some View {
        ZeitraumPille(auswahl: $zustand.kalenderZeitraum, optionen: [.woche, .monat, .jahr], kennung: Bedienkennung.kalenderPille)
            .fixedSize()
    }

    /// Die eine kompakte Zeile unter der Box (Auftrag D3S Punkt 5): kleine Pfeile um den Namen des Zeitraums („Dezember“);
    /// rechts die Person des Filters und der Umschalter Liste/Raster. Immer eine Zeile: Ist sie zu schmal (kleines iPhone,
    /// langer Zeitraum der Woche), fällt nur der Personen-Kreis weg.
    private var filterZeile: some View {
        FilterZeile {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Abstand.s8) {
                    zeitraumWahl
                    Spacer(minLength: 0)
                    PersonenKreis(person: filterPerson)
                        .frame(width: Mass.tippMin, height: Mass.tippMin)
                    listeSchalter
                }
                HStack(spacing: Abstand.s8) {
                    zeitraumWahl
                    Spacer(minLength: 0)
                    listeSchalter
                }
            }
        }
        .foregroundStyle(Farbe.text.wert)
    }

    private var zeitraumWahl: some View {
        HStack(spacing: 0) {
            KleinerPfeil(symbol: "chevron.left", beschriftung: "Zeitraum zurück") {
                zustand.kalenderBlaettere(-1)
            }
            .accessibilityIdentifier(Bedienkennung.kalenderZurueck)
            Text(zeitraumName)
                .schrift(.kopf, schrumpft: 0.8)
                .lineLimit(1)
                .fixedSize()
                .accessibilityIdentifier(Bedienkennung.kalenderZeitraumName)
            KleinerPfeil(symbol: "chevron.right", beschriftung: "Zeitraum vor") {
                zustand.kalenderBlaettere(1)
            }
            .accessibilityIdentifier(Bedienkennung.kalenderVor)
        }
    }

    /// Name des gezeigten Zeitraums („Dezember“, „7.12.2026 – 13.12.2026“); lädt er noch, das Wort der Pille („Monat“).
    private var zeitraumName: String {
        daten.zeitraumWert.zustand == .wert ? (daten.zeitraumWert.text ?? zustand.kalenderZeitraum.name) : zustand.kalenderZeitraum.name
    }

    /// Die Person im Filter. Die Antwort nennt nur die Kennung („alle“ oder eine Person); bis die Personenliste da ist,
    /// steht hier die angemeldete Person.
    private var filterPerson: PersonAnsicht {
        let nutzer = zustand.firmen.nutzer
        return PersonAnsicht(kennung: daten.person, name: nutzer.name, vorname: nutzer.name, kuerzel: nutzer.kuerzel, da: false)
    }

    private var listeSchalter: some View {
        RundSchalter(symbol: zustand.kalenderListe ? "calendar" : "list.bullet", beschriftung: zustand.kalenderListe ? "Als Raster" : "Als Liste") {
            zustand.kalenderListe.toggle()
        }
        .accessibilityIdentifier(Bedienkennung.kalenderListeSchalter)
    }
}

/// Kalenderblatt in der Hauptbox: oben Wochentag oder Monat klein, Tag groß, auf Glas (VORGABE V2 §3), Schrift weiß.
struct KalenderBlatt: View {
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
