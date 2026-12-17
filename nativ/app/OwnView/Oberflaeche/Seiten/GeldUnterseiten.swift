import SwiftUI

// Die vier Unterseiten von Geld (Auftrag N10). Sie kommen von rechts aus der Seite Geld (`GeldSeite`), jede mit einer Kopf-Karte im
// Gold der Geld-Box, darunter die Liste. Ohne Einträge zeigt jede einen leeren Zustand mit einem klaren nächsten Schritt („+ Buchung“).
// Alle Beträge und Texte kommen fertig aus der Antwort (`GeldAnsicht`); die Seiten rechnen nichts außer der Farbe nach dem Vorzeichen.

/// Das Ziel einer Kachel: die passende Unterseite.
struct GeldUnterseiteZiel: View {
    let unterseite: GeldUnterseite
    let ansicht: GeldAnsicht

    var body: some View {
        switch unterseite {
        case .transaktionen: GeldTransaktionenSeite(ansicht: ansicht)
        case .fixkosten: GeldFixkostenSeite(ansicht: ansicht)
        case .schulden: GeldSchuldenSeite(ansicht: ansicht)
        case .abteilungen: GeldAbteilungenSeite(ansicht: ansicht)
        }
    }
}

/// Rahmen jeder Unterseite: Titel groß oben, scrollender Inhalt, Seitenrand wie die anderen Seiten.
struct GeldUnterseiteRahmen<Inhalt: View>: View {
    let titel: String
    let kennung: String
    let inhalt: Inhalt

    init(titel: String, kennung: String, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.kennung = kennung
        self.inhalt = inhalt()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Abstand.zwischenBereichen) {
                inhalt
            }
            .padding(.horizontal, Abstand.seitenRand)
            .padding(.vertical, Abstand.s16)
        }
        .scrollEdgeEffectStyle(.soft, for: .vertical)
        .background(Farbe.hintergrund.wert)
        .navigationTitle(titel)
        .navigationBarTitleDisplayMode(.large)
        .accessibilityIdentifier(kennung)
    }
}

/// Kopf-Karte einer Unterseite im Gold der Geld-Box: Name des Zeitraums, die eine Zahl, ein Hinweis darunter.
struct GeldKopfKarte: View {
    let titel: String
    let zahl: Wert
    var ton: GeldTon = .neutral
    var hinweis: String?

    private var verlauf: HauptboxVerlauf { .geld }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            Text(titel)
                .schrift(.neben)
                .lineLimit(1)
                .truncationMode(.tail)
            if let text = zahl.gezeigt {
                Text(text)
                    .schrift(.zahl)
                    .foregroundStyle(ton.farbe(auf: verlauf).farbe)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            } else {
                Platzhalter(groesse: Mass.platzhalterZahl, farbe: verlauf.schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
            }
            if let hinweis, !hinweis.isEmpty {
                Text(hinweis)
                    .schrift(.neben)
                    .lineLimit(2)
            }
        }
        .foregroundStyle(verlauf.schrift.farbe)
        .padding(Abstand.s20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(verlauf.verlauf, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Leerer Zustand einer Unterseite: ein Satz, was hier steht, und der „+“-Eingang als nächster Schritt.
struct GeldLeerKarte: View {
    let text: String
    let wort: String

    var body: some View {
        KalenderKarte {
            VStack(alignment: .leading, spacing: 0) {
                Text(text)
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.innenRand)
                    .padding(.vertical, Abstand.s8)
                PlusEingang(wort: wort, farbe: BereichFarbe.gold.schrift)
                    .padding(.horizontal, Abstand.innenRand)
                    .frame(minHeight: Mass.zeile)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Graue Platzhalter, solange nichts geladen ist.
struct GeldLaedtKarte: View {
    var body: some View {
        KalenderKarte {
            VStack(alignment: .leading, spacing: Abstand.s12) {
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
            }
            .padding(.horizontal, Abstand.innenRand)
            .padding(.vertical, Abstand.s8)
        }
    }
}

/// Eine Zeile in einer Karte mit zwei Texten links und einem Betrag rechts (Fixkosten, Schulden, Abteilungen).
struct GeldZeile: View {
    let titel: String
    let unterzeile: String
    let betrag: String
    var betragFarbe: UIColor = Farbe.text.ui

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
            VStack(alignment: .leading, spacing: Abstand.s2) {
                Text(titel)
                    .schrift(.text)
                    .foregroundStyle(Farbe.text.wert)
                    .lineLimit(1)
                    .truncationMode(.tail)
                if !unterzeile.isEmpty {
                    Text(unterzeile)
                        .schrift(.neben)
                        .foregroundStyle(Farbe.nebentext.wert)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: Abstand.s8)
            Text(betrag)
                .schrift(.kopf)
                .foregroundStyle(betragFarbe.farbe)
                .lineLimit(1)
                .layoutPriority(1)
        }
        .padding(.horizontal, Abstand.innenRand)
        .padding(.vertical, Abstand.s8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([titel, unterzeile, betrag].filter { !$0.isEmpty }.joined(separator: ", "))
    }
}

// MARK: - Transaktionen

/// Transaktionen: nach Tagen, neuester Tag oben; je Zeile Name, Kategorie (bei Import „· Import“) und Betrag (+ grün, − rot).
struct GeldTransaktionenSeite: View {
    let ansicht: GeldAnsicht

    private var zeitraum: GeldZeitraum? { ansicht.transaktionen }
    private var tage: [GeldTag] { GeldRechnung.tage(zeitraum?.tage ?? []) }

    private var hinweis: String {
        [zeitraum?.anzahl.gezeigt, zeitraum?.vergleich.gezeigt].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.transaktionen.titel, kennung: Bedienkennung.seiteGeldTransaktionen) {
            GeldKopfKarte(
                titel: zeitraum?.name ?? "Zeitraum",
                zahl: zeitraum?.differenz ?? Wert.unbekannt,
                ton: GeldRechnung.ton(zeitraum?.differenz ?? Wert.unbekannt),
                hinweis: hinweis
            )
            switch GeldRechnung.inhalt(tage: tage, geladen: ansicht.istGeladen) {
            case .laedt:
                GeldLaedtKarte()
            case .leer:
                GeldLeerKarte(text: "In diesem Zeitraum gibt es noch keine Buchung.", wort: "Buchung")
            case .werte:
                ForEach(tage) { tag in
                    KalenderKarte(titel: tag.titel) {
                        ForEach(Array(tag.buchungen.enumerated()), id: \.element.id) { stelle, buchung in
                            if stelle > 0 {
                                KalenderTrenner()
                                    .padding(.horizontal, Abstand.innenRand)
                            }
                            GeldBuchungZeile(buchung: buchung)
                                .padding(.horizontal, Abstand.innenRand)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Fixkosten

/// Fixkosten: nach Rhythmus gruppiert (Monatlich, Jährlich …), oben die Summe pro Monat.
struct GeldFixkostenSeite: View {
    let ansicht: GeldAnsicht

    private var gruppen: [GeldFixGruppe] { (ansicht.fixkosten?.gruppen ?? []).filter { !$0.eintraege.isEmpty } }

    private var hinweis: String {
        guard let fixkosten = ansicht.fixkosten else {
            return ""
        }
        return [fixkosten.proWoche.gezeigt.map { "\($0) pro Woche" }, fixkosten.proJahr.gezeigt.map { "\($0) pro Jahr" }]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.fixkosten.titel, kennung: Bedienkennung.seiteGeldFixkosten) {
            GeldKopfKarte(
                titel: "Pro Monat",
                zahl: ansicht.fixkosten?.proMonat ?? Wert.unbekannt,
                hinweis: hinweis
            )
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if gruppen.isEmpty {
                GeldLeerKarte(text: "Hier stehen die Kosten, die regelmäßig wiederkehren: Miete, Abos, Versicherungen.", wort: "Fixkosten")
            } else {
                ForEach(gruppen) { gruppe in
                    KalenderKarte(titel: gruppe.name) {
                        ForEach(Array(gruppe.eintraege.enumerated()), id: \.element.id) { stelle, eintrag in
                            if stelle > 0 {
                                KalenderTrenner()
                                    .padding(.horizontal, Abstand.innenRand)
                            }
                            GeldZeile(titel: eintrag.name, unterzeile: unterzeile(eintrag), betrag: eintrag.betrag.gezeigt ?? "")
                        }
                    }
                }
            }
        }
    }

    private func unterzeile(_ eintrag: GeldFixEintrag) -> String {
        var teile = [eintrag.art, eintrag.tag].filter { !$0.isEmpty }
        if eintrag.vielleichtBeendet {
            teile.append("vielleicht beendet")
        }
        return teile.joined(separator: " · ")
    }
}

// MARK: - Schulden

/// Schulden: wer wem wie viel. Die Firma schuldet jeder Person, was sie für die Firma bezahlt hat; darunter die einzelnen Ausgaben.
struct GeldSchuldenSeite: View {
    let ansicht: GeldAnsicht

    private var personen: [GeldSchuldPerson] { ansicht.schulden?.personen ?? [] }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.schulden.titel, kennung: Bedienkennung.seiteGeldSchulden) {
            GeldKopfKarte(
                titel: "Die Firma schuldet",
                zahl: ansicht.schulden?.summe ?? Wert.unbekannt,
                ton: GeldRechnung.hatSchulden(ansicht) ? .minus : .neutral,
                hinweis: personen.isEmpty ? nil : GeldRechnung.personenText(personen.count)
            )
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if personen.isEmpty {
                GeldLeerKarte(text: "Keine Schulden. Hat jemand etwas für die Firma bezahlt, steht es hier.", wort: "Schuld")
            } else {
                ForEach(personen) { person in
                    KalenderKarte {
                        GeldZeile(
                            titel: person.name,
                            unterzeile: "bekommt von der Firma",
                            betrag: person.betrag.gezeigt ?? "",
                            betragFarbe: BereichFarbe.rot.schrift
                        )
                        ForEach(person.ausgaben) { ausgabe in
                            KalenderTrenner()
                                .padding(.horizontal, Abstand.innenRand)
                            GeldZeile(titel: ausgabe.titel, unterzeile: ausgabe.datum, betrag: ausgabe.betrag.gezeigt ?? "")
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Abteilungen

/// Abteilungen: je Abteilung die Ausgaben des Monats, das Budget und was übrig ist (grün) oder darüber liegt (rot).
struct GeldAbteilungenSeite: View {
    let ansicht: GeldAnsicht

    private var liste: [GeldAbteilung] { ansicht.abteilungen?.liste ?? [] }

    private var hinweis: String? {
        ansicht.abteilungen?.ohneAbteilung.gezeigt.map { "\($0) ohne Abteilung" }
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.abteilungen.titel, kennung: Bedienkennung.seiteGeldAbteilungen) {
            GeldKopfKarte(
                titel: ansicht.abteilungen?.monat ?? "Monat",
                zahl: Wert.text(liste.count == 1 ? "1 Abteilung" : "\(liste.count) Abteilungen"),
                hinweis: hinweis
            )
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if liste.isEmpty {
                GeldLeerKarte(text: "Mit Abteilungen siehst du, wer wie viel ausgibt, und kannst ein Budget setzen.", wort: "Abteilung")
            } else {
                KalenderKarte {
                    ForEach(Array(liste.enumerated()), id: \.element.id) { stelle, abteilung in
                        if stelle > 0 {
                            KalenderTrenner()
                                .padding(.horizontal, Abstand.innenRand)
                        }
                        GeldZeile(
                            titel: abteilung.name,
                            unterzeile: unterzeile(abteilung),
                            betrag: abteilung.uebrig.gezeigt ?? "",
                            betragFarbe: abteilung.ueber ? BereichFarbe.rot.schrift : BereichFarbe.gruen.schrift
                        )
                    }
                }
            }
        }
    }

    private func unterzeile(_ abteilung: GeldAbteilung) -> String {
        guard let ausgaben = abteilung.ausgaben.gezeigt else {
            return ""
        }
        guard let budget = abteilung.budget.gezeigt else {
            return "\(ausgaben) ausgegeben"
        }
        return "\(ausgaben) von \(budget)"
    }
}
