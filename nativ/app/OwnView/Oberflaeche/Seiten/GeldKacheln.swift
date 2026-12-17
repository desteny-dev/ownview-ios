import SwiftUI

// Die vier Kacheln unter der Geld-Box (Auftrag N10): Transaktionen, Fixkosten, Schulden, Abteilungen. Jede zeigt das Wichtigste und
// öffnet beim Tippen ihre eigene Seite (`GeldUnterseiten.swift`). Die Beträge kommen fertig aus der Antwort; die Farbe richtet sich
// nach dem Vorzeichen (`GeldRechnung.ton`). Keine Schrift unter 13 (nur die Stufen aus `Schrift`).

extension GeldTon {
    /// Farbe auf weißem oder dunklem Grund: Plus grün, Minus rot, sonst Textfarbe.
    var farbe: UIColor {
        switch self {
        case .plus: return BereichFarbe.gruen.schrift
        case .minus: return BereichFarbe.rot.schrift
        case .neutral: return Farbe.text.ui
        }
    }

    /// Farbe auf dem Gold-Verlauf der Geld-Box.
    func farbe(auf verlauf: HauptboxVerlauf) -> UIColor {
        switch self {
        case .plus: return verlauf.plus
        case .minus: return verlauf.minus
        case .neutral: return verlauf.schrift
        }
    }
}

/// Eine Buchung als Zeile: links Name und darunter die Kategorie (bei Import mit „· Import“), rechts der Betrag in der Farbe des Vorzeichens.
struct GeldBuchungZeile: View {
    let buchung: GeldBuchung

    var body: some View {
        let ton = GeldRechnung.ton(buchung.betrag)
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(buchung.titel)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                    .truncationMode(.tail)
                let unterzeile = GeldRechnung.unterzeile(buchung)
                if !unterzeile.isEmpty {
                    Text(unterzeile)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: Abstand.s8)
            Text(buchung.betrag.gezeigt ?? "")
                .schrift(.kopf)
                .foregroundStyle(ton.farbe.farbe)
                .lineLimit(1)
                .layoutPriority(1)
        }
        .padding(.vertical, Abstand.s8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(GeldBuchungZeile.beschreibung(buchung))
    }

    /// Für VoiceOver: „Büromiete Hafenstraße, Miete und Wohnen, Import, −950,00 €“.
    static func beschreibung(_ buchung: GeldBuchung) -> String {
        [buchung.titel, buchung.art, GeldRechnung.quelle(buchung) ?? "", buchung.betrag.gezeigt ?? ""]
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
    }
}

/// Der Rahmen einer Kachel: ein Knopf um die Kachel, Kopf mit „›“, darunter der Inhalt.
struct GeldKachelKnopf<Inhalt: View>: View {
    let unterseite: GeldUnterseite
    let kennung: String
    let beschreibung: String
    let aktion: @MainActor () -> Void
    let inhalt: Inhalt

    init(
        unterseite: GeldUnterseite,
        kennung: String,
        beschreibung: String,
        aktion: @escaping @MainActor () -> Void,
        @ViewBuilder inhalt: () -> Inhalt
    ) {
        self.unterseite = unterseite
        self.kennung = kennung
        self.beschreibung = beschreibung
        self.aktion = aktion
        self.inhalt = inhalt()
    }

    var body: some View {
        Button(action: aktion) {
            Kachel(titel: unterseite.titel, bereich: .gold, symbol: unterseite.symbol, pfeil: true) {
                inhalt
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(unterseite.titel), \(beschreibung)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(kennung)
    }
}

/// Die Kacheln unter der Geld-Box. Transaktionen über die ganze Breite, Fixkosten und Schulden nebeneinander, Abteilungen nur,
/// wenn die Firma welche hat.
struct GeldKachelRaster: View {
    let ansicht: GeldAnsicht
    let oeffnen: @MainActor (GeldUnterseite) -> Void

    var body: some View {
        VStack(spacing: Abstand.s12) {
            GeldTransaktionenKachel(ansicht: ansicht) { oeffnen(.transaktionen) }
            HStack(alignment: .top, spacing: Abstand.s12) {
                GeldFixkostenKachel(ansicht: ansicht) { oeffnen(.fixkosten) }
                GeldSchuldenKachel(ansicht: ansicht) { oeffnen(.schulden) }
            }
            .fixedSize(horizontal: false, vertical: true)
            if GeldRechnung.hatAbteilungen(ansicht) {
                GeldAbteilungenKachel(ansicht: ansicht) { oeffnen(.abteilungen) }
            }
        }
    }
}

// MARK: - Transaktionen

struct GeldTransaktionenKachel: View {
    let ansicht: GeldAnsicht
    let aktion: @MainActor () -> Void

    private var tage: [GeldTag] { ansicht.transaktionen?.tage ?? [] }
    private var inhalt: GeldInhalt { GeldRechnung.inhalt(tage: tage, geladen: ansicht.istGeladen) }
    private var neueste: [GeldBuchung] { GeldRechnung.neueste(tage, hoechstens: 2) }

    var body: some View {
        GeldKachelKnopf(
            unterseite: .transaktionen,
            kennung: Bedienkennung.geldKachelTransaktionen,
            beschreibung: beschreibung,
            aktion: aktion
        ) {
            switch inhalt {
            case .laedt:
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
            case .leer:
                PlusEingang(wort: "Buchung", farbe: BereichFarbe.gold.schrift)
            case .werte:
                VStack(spacing: 0) {
                    ForEach(neueste) { buchung in
                        GeldBuchungZeile(buchung: buchung)
                    }
                }
                if let anzahl = ansicht.transaktionen?.anzahl.gezeigt {
                    Text(anzahl)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                }
            }
        }
    }

    private var beschreibung: String {
        switch inhalt {
        case .laedt: return "lädt"
        case .leer: return "noch keine Buchung, tippen zum Anlegen"
        case .werte: return ansicht.transaktionen?.anzahl.gezeigt ?? "\(GeldRechnung.anzahl(GeldRechnung.tage(tage))) Buchungen"
        }
    }
}

// MARK: - Fixkosten

struct GeldFixkostenKachel: View {
    let ansicht: GeldAnsicht
    let aktion: @MainActor () -> Void

    private var posten: Int { GeldRechnung.fixkostenPosten(ansicht.fixkosten?.gruppen ?? []) }

    var body: some View {
        GeldKachelKnopf(
            unterseite: .fixkosten,
            kennung: Bedienkennung.geldKachelFixkosten,
            beschreibung: beschreibung,
            aktion: aktion
        ) {
            if !ansicht.istGeladen {
                Platzhalter(groesse: Mass.platzhalterZahl, farbe: BereichFarbe.grau.flaeche)
            } else if let fixkosten = ansicht.fixkosten, posten > 0 {
                Text(fixkosten.proMonat.gezeigt ?? "")
                    .schrift(.blattTitel)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("pro Monat · \(posten) Posten")
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                PlusEingang(wort: "Fixkosten", farbe: BereichFarbe.gold.schrift)
            }
        }
    }

    private var beschreibung: String {
        if !ansicht.istGeladen {
            return "lädt"
        }
        if let fixkosten = ansicht.fixkosten, posten > 0 {
            return "\(fixkosten.proMonat.gezeigt ?? "") pro Monat, \(posten) Posten"
        }
        return "noch keine Fixkosten, tippen zum Anlegen"
    }
}

// MARK: - Schulden

struct GeldSchuldenKachel: View {
    let ansicht: GeldAnsicht
    let aktion: @MainActor () -> Void

    var body: some View {
        GeldKachelKnopf(
            unterseite: .schulden,
            kennung: Bedienkennung.geldKachelSchulden,
            beschreibung: beschreibung,
            aktion: aktion
        ) {
            if !ansicht.istGeladen {
                Platzhalter(groesse: Mass.platzhalterZahl, farbe: BereichFarbe.grau.flaeche)
            } else if GeldRechnung.hatSchulden(ansicht), let schulden = ansicht.schulden {
                Text(schulden.summe.gezeigt ?? "")
                    .schrift(.blattTitel)
                    .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(GeldRechnung.personenText(schulden.personen.count))
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
            } else {
                Text("Keine Schulden")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    private var beschreibung: String {
        if !ansicht.istGeladen {
            return "lädt"
        }
        if GeldRechnung.hatSchulden(ansicht), let schulden = ansicht.schulden {
            return "\(schulden.summe.gezeigt ?? ""), \(GeldRechnung.personenText(schulden.personen.count))"
        }
        return "keine Schulden"
    }
}

// MARK: - Abteilungen

struct GeldAbteilungenKachel: View {
    let ansicht: GeldAnsicht
    let aktion: @MainActor () -> Void

    private var liste: [GeldAbteilung] { ansicht.abteilungen?.liste ?? [] }
    private var ueberBudget: Int { liste.filter(\.ueber).count }

    var body: some View {
        GeldKachelKnopf(
            unterseite: .abteilungen,
            kennung: Bedienkennung.geldKachelAbteilungen,
            beschreibung: beschreibung,
            aktion: aktion
        ) {
            Text(liste.count == 1 ? "1 Abteilung" : "\(liste.count) Abteilungen")
                .schrift(.blattTitel)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(1)
            if ueberBudget > 0 {
                Text("\(ueberBudget) über Budget")
                    .schrift(.neben)
                    .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                    .lineLimit(1)
            } else {
                Text(ansicht.abteilungen?.monat ?? "")
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
            }
        }
    }

    private var beschreibung: String {
        let anzahl = liste.count == 1 ? "1 Abteilung" : "\(liste.count) Abteilungen"
        return ueberBudget > 0 ? "\(anzahl), \(ueberBudget) über Budget" : anzahl
    }
}
