import SwiftUI

/// Start (VORGABE §8): Hauptbox „Mein Beitrag“, Kacheln Hauptziel (links hoch), Zeit erfassen und Gerade da (rechts),
/// darunter „Heute machbar“. Zustände: Werte, leer („+“-Eingänge), lädt (graue Platzhalter).
struct StartSeite: View {
    let zustand: AppZustand

    private var daten: StartAnsicht { zustand.start }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                Hauptbox(verlauf: .start, titel: "Mein Beitrag") {
                    HauptboxZahl(wert: daten.beitrag, verlauf: .start)
                    FeldZeile {
                        Feld(beschriftung: zeitBeschriftung, wert: daten.zeitMonat, farbe: BereichFarbe.blau.schrift, plusWort: "Zeit")
                    } rechts: {
                        Feld(beschriftung: "Verfügbar", wert: daten.verfuegbar, farbe: BereichFarbe.gold.schrift, plusWort: "Kontostand")
                    }
                }
                KachelRaster(daten: daten) {
                    zustand.oeffne(.team)
                }
                HeuteMachbar(machbar: daten.heuteMachbar)
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .accessibilityIdentifier(Bedienkennung.seiteStart)
    }

    private var zeitBeschriftung: String {
        if let monat = daten.zeitMonatName.gezeigt {
            return "Zeit \(monat)"
        }
        return "Zeit"
    }
}

/// Links hoch „Hauptziel“, rechts übereinander „Zeit erfassen“ und „Gerade da“; beide Seiten gleich hoch.
private struct KachelRaster: View {
    let daten: StartAnsicht
    /// „Gerade da“ antippen: das Team (Seite von rechts).
    let oeffneTeam: @MainActor () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Abstand.zwischenKacheln) {
            HauptzielKachel(ziel: daten.hauptziel)
            VStack(spacing: Abstand.zwischenKacheln) {
                ZeitKachel(heute: daten.zeitHeute, heuteText: daten.zeitHeuteText)
                GeradeDaKachel(gerade: daten.gerade, aktion: oeffneTeam)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct HauptzielKachel: View {
    let ziel: HauptzielAnsicht

    var body: some View {
        Kachel(titel: "Hauptziel", bereich: .violett, pfeil: true) {
            if ziel.titel.istLeer {
                Spacer(minLength: 0)
                PlusEingang(wort: "Ziel", farbe: BereichFarbe.violett.schrift)
            } else {
                Ring(wert: ziel.fortschritt, farbe: BereichFarbe.violett.flaeche, zahlFarbe: BereichFarbe.violett.schrift)
                    .frame(maxWidth: .infinity)
                TextOderPlatzhalter(wert: ziel.titel, schrift: .kopf, farbe: Farbe.text.ui)
                Spacer(minLength: 0)
                AlsNaechstes(ziel: ziel)
            }
        }
        .accessibilityIdentifier(Bedienkennung.kachelHauptziel)
    }
}

/// Box „Als Nächstes“ in der Hauptziel-Kachel: Titel, Datum, Abstand.
private struct AlsNaechstes: View {
    let ziel: HauptzielAnsicht

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s2) {
            Text("Als Nächstes")
                .schrift(.klein)
                .foregroundStyle(Farbe.nebentext.wert)
            TextOderPlatzhalter(wert: ziel.naechsterTitel, schrift: .kleinFett, farbe: Farbe.text.ui)
            TextOderPlatzhalter(wert: ziel.naechstesDatum, schrift: .klein, farbe: Farbe.nebentext.ui)
            TextOderPlatzhalter(wert: ziel.naechsterAbstand, schrift: .kleinFett, farbe: BereichFarbe.violett.schrift)
        }
        .padding(Abstand.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct ZeitKachel: View {
    let heute: Wert
    let heuteText: Wert

    var body: some View {
        Kachel(titel: "Zeit erfassen", bereich: .blau, pfeil: true) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                TextOderPlatzhalter(wert: heute, schrift: .zahl, farbe: BereichFarbe.blau.schrift)
                // Nebentext auf zartem Grund hat dunkel nur 4,2 : 1, darum Textfarbe.
                TextOderPlatzhalter(wert: heuteText, schrift: .klein, farbe: Farbe.text.ui)
            }
            Spacer(minLength: 0)
            KapselKnopf(wort: "Start", grund: BereichFarbe.blau.knopf) {}
                .accessibilityIdentifier(Bedienkennung.zeitStart)
                .accessibilityHint("Startet die Zeit")
        }
        .accessibilityIdentifier(Bedienkennung.kachelZeit)
    }
}

private struct GeradeDaKachel: View {
    let gerade: GeradeDaAnsicht
    let aktion: @MainActor () -> Void

    var body: some View {
        Kachel(titel: "Gerade da", bereich: .gruen, pfeil: true) {
            switch gerade.anzahl.zustand {
            case .leer:
                Spacer(minLength: 0)
                PlusEingang(wort: "Person", farbe: BereichFarbe.gruen.schrift)
            case .unbekannt:
                HStack(spacing: -Abstand.s8) {
                    ForEach(0..<2, id: \.self) { _ in
                        Circle()
                            .fill(BereichFarbe.grau.flaeche.farbe)
                            .frame(width: Mass.personKreis, height: Mass.personKreis)
                    }
                }
                .accessibilityLabel("Lädt")
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
            case .wert:
                HStack(alignment: .top, spacing: Abstand.s8) {
                    ForEach(gerade.personen.prefix(3)) { person in
                        VStack(spacing: Abstand.s2) {
                            PersonenKreis(person: person)
                            Text(person.vorname)
                                .schrift(.klein)
                                .foregroundStyle(Farbe.text.wert)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
                Text(gerade.anzahl.text ?? "")
                    .schrift(.kleinFett)
                    .foregroundStyle(BereichFarbe.gruen.schrift.farbe)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: aktion)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(Bedienkennung.kachelGeradeDa)
    }
}

/// Karte „Heute machbar“: Zeilen mit Titel, Ziel und Dauer. Leer: „+ Ziel“.
private struct HeuteMachbar: View {
    let machbar: MachbarAnsicht

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Heute machbar")
                .schrift(.kopf)
                .foregroundStyle(BereichFarbe.orange.schrift.farbe)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Abstand.innenRand)
                .padding(.vertical, Abstand.s12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(BereichFarbe.orange.zart.farbe)
            switch machbar.zustand {
            case .leer:
                PlusEingang(wort: "Ziel", farbe: BereichFarbe.orange.schrift)
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
            case .unbekannt:
                ForEach(0..<2, id: \.self) { _ in
                    HStack {
                        Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.zart)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
                }
            case .wert:
                ForEach(Array(machbar.zeilen.enumerated()), id: \.element.id) { nummer, zeile in
                    if nummer > 0 {
                        Rectangle()
                            .fill(Farbe.trennlinie.wert)
                            .frame(height: Mass.haarlinie)
                            .padding(.leading, Abstand.innenRand)
                    }
                    MachbarZeileAnsicht(zeile: zeile)
                }
            }
        }
        .background(Farbe.karte.wert)
        .clipShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.heuteMachbar)
    }
}

private struct MachbarZeileAnsicht: View {
    let zeile: MachbarZeile

    var body: some View {
        HStack(spacing: Abstand.s12) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(zeile.titel)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                Text(zeile.ziel)
                    .schrift(.klein)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
            Spacer(minLength: Abstand.s8)
            Text(zeile.dauer)
                .schrift(.neben)
                .foregroundStyle(BereichFarbe.orange.schrift.farbe)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .frame(minHeight: Mass.zeile)
        .accessibilityElement(children: .combine)
    }
}

/// Text eines Werts; unbekannt: grauer Platzhalter; leer: nichts.
struct TextOderPlatzhalter: View {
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
                .minimumScaleFactor(0.8)
        case .unbekannt:
            Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
        case .leer:
            EmptyView()
        }
    }
}
