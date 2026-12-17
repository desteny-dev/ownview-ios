import SwiftUI

// Die vier Unterseiten von Geld (Auftrag N10, seit D3G nach einem Muster). Sie kommen von rechts aus der Seite Geld (`GeldSeite`).
// Jede: Kopf-Box im Gold der Geld-Box, direkt darunter eine Zeile mit Filtern (Apple-Menüs an Pillen, überall gleich hoch),
// darunter je Gruppe eine weiße Box mit kleinen Unterboxen (keine Trennlinien): Transaktionen je Tag, Fixkosten je Rhythmus,
// Schulden je Person, Abteilungen je Abteilung mit Budget-Balken. Nur eine Abteilung und eine Person öffnen sich (mit „›“);
// alle anderen Unterboxen sind nicht tippbar. Alle Beträge und Texte kommen fertig aus der Antwort (`GeldAnsicht`).

/// Eine gewählte Abteilung oder Person als Ziel der Navigation (der Name ist ihre Kennung in der Antwort).
struct GeldAuswahl: Hashable, Identifiable {
    let name: String

    var id: String { name }
}

/// Das Ziel einer Kachel: die passende Unterseite. Rechnet die Antwort selbst aus dem Zeitraum, damit der Filter „Zeitraum“
/// auf der Unterseite wirkt.
struct GeldUnterseiteZiel: View {
    let unterseite: GeldUnterseite
    @Bindable var zustand: AppZustand
    @Bindable var geld: GeldZustand

    private var ansicht: GeldAnsicht {
        geld.ansicht(zeitraum: zustand.zeitraum, basis: zustand.geld, quelle: zustand.firma?.daten?.geld)
    }

    var body: some View {
        switch unterseite {
        case .transaktionen:
            GeldTransaktionenSeite(ansicht: ansicht, zeitraum: $zustand.zeitraum, richtung: $geld.richtung)
        case .fixkosten:
            GeldFixkostenSeite(ansicht: ansicht, rhythmus: $geld.rhythmus)
        case .schulden:
            GeldSchuldenSeite(ansicht: ansicht, stand: $geld.schuldStand, person: $geld.person)
        case .abteilungen:
            GeldAbteilungenSeite(ansicht: ansicht, zeitraum: $zustand.zeitraum, abteilung: $geld.abteilung)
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
            VStack(alignment: .leading, spacing: Abstand.s12) {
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

/// Kopf-Box einer Unterseite im Gold der Geld-Box: Name des Zeitraums, die eine Zahl, ein Hinweis darunter. Eine grüne oder
/// rote Zahl steht auf hellem Glas (wie in der Geld-Box): direkt auf dem Gold hielten Grün und Rot keine 4,5 : 1.
struct GeldKopfKarte: View {
    let titel: String
    let zahl: Wert
    var ton: GeldTon = .neutral
    var hinweis: String?

    private var verlauf: HauptboxVerlauf { .geld }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s4) {
            Text(titel)
                .schrift(.neben)
                .lineLimit(1)
                .truncationMode(.tail)
            if let text = zahl.gezeigt, ton == .neutral {
                Text(text)
                    .schrift(.zahl, schrumpft: 0.6)
                    .lineLimit(1)
            } else if let text = zahl.gezeigt {
                Text(text)
                    .schrift(.zahl, schrumpft: 0.6)
                    .foregroundStyle(ton.farbe(auf: verlauf).farbe)
                    .lineLimit(1)
                    .padding(.horizontal, Abstand.s12)
                    .padding(.vertical, Abstand.s2)
                    .background(verlauf.glas, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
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
        .padding(Abstand.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(verlauf.verlauf, in: RoundedRectangle(cornerRadius: Ecke.hauptbox, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Filter

/// Die Zeile mit den Filtern direkt unter der Kopf-Box: auf allen vier Unterseiten gleich hoch (eine Pille, 44 Tippfläche).
struct GeldFilterZeile<Inhalt: View>: View {
    let inhalt: Inhalt

    init(@ViewBuilder inhalt: () -> Inhalt) {
        self.inhalt = inhalt()
    }

    var body: some View {
        HStack(spacing: Abstand.s8) {
            inhalt
            Spacer(minLength: 0)
        }
        .frame(height: Mass.tippMin)
    }
}

/// Ein Filter als Pille mit Apple-Menü (wie die Pille „Zeitraum“): das Menü zeigt die Wahl als Liste mit Haken.
struct GeldMenuePille<Wahl: Hashable & Identifiable>: View {
    let titel: String
    @Binding var auswahl: Wahl
    let optionen: [Wahl]
    let name: (Wahl) -> String
    let kennung: String

    var body: some View {
        Menu {
            Picker(titel, selection: $auswahl) {
                ForEach(optionen) { wahl in
                    Text(name(wahl)).tag(wahl)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Pille(wort: name(auswahl))
        }
        .accessibilityIdentifier(kennung)
        .accessibilityLabel("\(titel): \(name(auswahl))")
    }
}

// MARK: - Boxen

/// Eine weiße Box je Gruppe (Tag, Rhythmus, Person, Abteilung): Titel oben, rechts eine Zahl, darunter die Unterboxen.
/// Mit `pfeil` steht „›“ rechts (nur Abteilung und Person öffnen sich).
struct GeldGruppe<Inhalt: View>: View {
    let titel: String
    var rechts: String?
    var rechtsFarbe: UIColor = Farbe.text.ui
    var pfeil = false
    let inhalt: Inhalt

    init(
        titel: String,
        rechts: String? = nil,
        rechtsFarbe: UIColor = Farbe.text.ui,
        pfeil: Bool = false,
        @ViewBuilder inhalt: () -> Inhalt
    ) {
        self.titel = titel
        self.rechts = rechts
        self.rechtsFarbe = rechtsFarbe
        self.pfeil = pfeil
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            if !titel.isEmpty || pfeil {
                kopf
            }
            inhalt
        }
        .padding(Abstand.s12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
    }

    private var kopf: some View {
        HStack(alignment: .firstTextBaseline, spacing: Abstand.s8) {
            Text(titel)
                .schrift(.kopf)
                .foregroundStyle(Farbe.text.wert)
                .lineLimit(1)
                .truncationMode(.tail)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Abstand.s8)
            if let rechts, !rechts.isEmpty {
                Text(rechts)
                    .schrift(.kopf)
                    .foregroundStyle(rechtsFarbe.farbe)
                    .lineLimit(1)
                    .layoutPriority(1)
            }
            if pfeil {
                Image(systemName: "chevron.right")
                    .schrift(.kleinFett)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, Abstand.s4)
    }
}

/// Kleine Unterbox in einer Box (statt Trennlinien): Grund wie der Seiten-Hintergrund, Ecken passend zur Box (Ecke der Box
/// minus ihr Innenabstand). Nicht tippbar.
struct GeldUnterbox<Inhalt: View>: View {
    let inhalt: Inhalt

    init(@ViewBuilder inhalt: () -> Inhalt) {
        self.inhalt = inhalt()
    }

    var body: some View {
        inhalt
            .padding(.horizontal, Abstand.s12)
            .padding(.vertical, Abstand.s8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Farbe.hintergrund.wert, in: RoundedRectangle(cornerRadius: Ecke.karte - Abstand.s12, style: .continuous))
    }
}

/// Ein Posten in einer Unterbox: zwei Texte links, Betrag rechts (Fixkosten, Schulden).
struct GeldPostenZeile: View {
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
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([titel, unterzeile, betrag].filter { !$0.isEmpty }.joined(separator: ", "))
    }
}

/// Ein ruhiger Satz in einer Unterbox (z. B. „Noch keine Buchung in dieser Abteilung.“).
struct GeldRuhigerSatz: View {
    let text: String

    var body: some View {
        GeldUnterbox {
            Text(text)
                .schrift(.neben)
                .foregroundStyle(Farbe.nebentext.wert)
        }
    }
}

/// Budget-Balken einer Abteilung: grün bis zum Anteil der Ausgaben, rot, wenn das Budget überschritten ist.
struct GeldBudgetBalken: View {
    let anteil: Double
    let ueber: Bool

    var body: some View {
        Capsule()
            .fill(Farbe.hintergrund.wert)
            .frame(height: Mass.balken)
            .overlay(alignment: .leading) {
                GeometryReader { flaeche in
                    Capsule()
                        .fill((ueber ? BereichFarbe.rot.schrift : BereichFarbe.gruen.schrift).farbe)
                        .frame(width: flaeche.size.width * anteil)
                }
            }
            .accessibilityHidden(true)
    }
}

/// Leerer Zustand einer Unterseite: ein Satz, was hier steht, und (ohne Filter) der „+“-Eingang als nächster Schritt.
struct GeldLeerKarte: View {
    let text: String
    var wort: String?

    var body: some View {
        GeldGruppe(titel: "") {
            VStack(alignment: .leading, spacing: 0) {
                Text(text)
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .padding(.horizontal, Abstand.s4)
                if let wort {
                    PlusEingang(wort: wort, farbe: BereichFarbe.gold.schrift)
                        .padding(.horizontal, Abstand.s4)
                }
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// Graue Platzhalter, solange nichts geladen ist.
struct GeldLaedtKarte: View {
    var body: some View {
        GeldGruppe(titel: "") {
            VStack(alignment: .leading, spacing: Abstand.s12) {
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
                Platzhalter(groesse: Mass.platzhalterText, farbe: BereichFarbe.grau.flaeche)
            }
            .padding(.horizontal, Abstand.s4)
        }
    }
}

// MARK: - Transaktionen

/// Transaktionen: eine Box je Tag, neuester oben, jede Buchung eine Unterbox. Filter: Zeitraum und Einnahmen/Ausgaben.
struct GeldTransaktionenSeite: View {
    let ansicht: GeldAnsicht
    @Binding var zeitraum: Zeitraum
    @Binding var richtung: GeldRichtung

    private var roh: [GeldTag] { ansicht.transaktionen?.tage ?? [] }
    private var tage: [GeldTag] { GeldRechnung.tage(roh, richtung: richtung) }

    /// Die Zahl der Kopf-Box passt zum Filter: Ergebnis, Einnahmen oder Ausgaben.
    private var zahl: Wert {
        switch richtung {
        case .alle: return ansicht.hauptbox.differenz
        case .einnahmen: return ansicht.hauptbox.einnahmen
        case .ausgaben: return ansicht.hauptbox.ausgaben
        }
    }

    private var ton: GeldTon {
        switch richtung {
        case .alle: return GeldRechnung.ton(zahl)
        case .einnahmen: return .plus
        case .ausgaben: return .minus
        }
    }

    private var hinweis: String {
        guard ansicht.istGeladen else {
            return ""
        }
        let anzahl = GeldRechnung.buchungenText(GeldRechnung.anzahl(tage))
        return richtung == .alle ? [anzahl, ansicht.transaktionen?.vergleich.gezeigt].compactMap { $0 }.joined(separator: " · ") : anzahl
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.transaktionen.titel, kennung: Bedienkennung.seiteGeldTransaktionen) {
            GeldKopfKarte(titel: ansicht.transaktionen?.name ?? "Zeitraum", zahl: zahl, ton: ton, hinweis: hinweis)
            GeldFilterZeile {
                ZeitraumPille(auswahl: $zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.geldFilterZeitraum)
                GeldMenuePille(
                    titel: "Buchungen",
                    auswahl: $richtung,
                    optionen: GeldRichtung.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterRichtung
                )
            }
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if GeldRechnung.anzahl(GeldRechnung.tage(roh)) == 0 {
                GeldLeerKarte(text: "In diesem Zeitraum gibt es noch keine Buchung.", wort: "Buchung")
            } else if tage.isEmpty {
                GeldLeerKarte(text: richtung == .einnahmen ? "Keine Einnahmen in diesem Zeitraum." : "Keine Ausgaben in diesem Zeitraum.")
            } else {
                ForEach(tage) { tag in
                    GeldGruppe(titel: tag.titel) {
                        ForEach(tag.buchungen) { buchung in
                            GeldUnterbox {
                                GeldBuchungZeile(buchung: buchung)
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Fixkosten

/// Fixkosten: eine Box je Rhythmus (Wöchentlich bis Jährlich), jeder Posten eine Unterbox. Filter: Rhythmus.
struct GeldFixkostenSeite: View {
    let ansicht: GeldAnsicht
    @Binding var rhythmus: GeldRhythmus

    private var alle: [GeldFixGruppe] { ansicht.fixkosten?.gruppen ?? [] }
    private var gruppen: [GeldFixGruppe] { GeldRechnung.fixGruppen(alle, rhythmus: rhythmus) }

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
            GeldKopfKarte(titel: "Pro Monat", zahl: ansicht.fixkosten?.proMonat ?? Wert.unbekannt, hinweis: hinweis)
            GeldFilterZeile {
                GeldMenuePille(
                    titel: "Rhythmus",
                    auswahl: $rhythmus,
                    optionen: GeldRhythmus.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterRhythmus
                )
            }
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if GeldRechnung.fixkostenPosten(alle) == 0 {
                GeldLeerKarte(text: "Hier stehen die Kosten, die regelmäßig wiederkehren: Miete, Abos, Versicherungen.", wort: "Fixkosten")
            } else if gruppen.isEmpty {
                GeldLeerKarte(text: "Mit diesem Rhythmus gibt es keine Fixkosten.")
            } else {
                ForEach(gruppen) { gruppe in
                    GeldGruppe(titel: gruppe.name) {
                        ForEach(gruppe.eintraege) { eintrag in
                            GeldUnterbox {
                                GeldPostenZeile(titel: eintrag.name, unterzeile: unterzeile(eintrag), betrag: eintrag.betrag.gezeigt ?? "")
                            }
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

/// Schulden: eine Box je Person (öffnet sich mit „›“), jeder offene Posten eine Unterbox. Filter: Offen/Erledigt.
struct GeldSchuldenSeite: View {
    let ansicht: GeldAnsicht
    @Binding var stand: GeldSchuldStand
    @Binding var person: String?

    private var alle: [GeldSchuldPerson] { ansicht.schulden?.personen ?? [] }
    private var personen: [GeldSchuldPerson] { GeldRechnung.schuldenPersonen(alle, stand: stand) }

    private var offen: Binding<GeldAuswahl?> {
        Binding(get: { person.map(GeldAuswahl.init(name:)) }, set: { person = $0?.name })
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.schulden.titel, kennung: Bedienkennung.seiteGeldSchulden) {
            GeldKopfKarte(
                titel: "Die Firma schuldet",
                zahl: ansicht.schulden?.summe ?? Wert.unbekannt,
                ton: GeldRechnung.hatSchulden(ansicht) ? .minus : .neutral,
                hinweis: alle.isEmpty ? nil : GeldRechnung.personenText(alle.count)
            )
            GeldFilterZeile {
                GeldMenuePille(
                    titel: "Schulden",
                    auswahl: $stand,
                    optionen: GeldSchuldStand.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterStand
                )
            }
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if personen.isEmpty, stand == .erledigt {
                GeldLeerKarte(text: "Noch keine erledigten Schulden.")
            } else if personen.isEmpty {
                GeldLeerKarte(text: "Keine Schulden. Hat jemand etwas für die Firma bezahlt, steht es hier.", wort: "Schuld")
            } else {
                ForEach(personen) { eine in
                    Button {
                        person = eine.name
                    } label: {
                        GeldGruppe(
                            titel: eine.name,
                            rechts: eine.betrag.gezeigt,
                            rechtsFarbe: BereichFarbe.rot.schrift,
                            pfeil: true
                        ) {
                            ForEach(eine.ausgaben) { ausgabe in
                                GeldUnterbox {
                                    GeldPostenZeile(titel: ausgabe.titel, unterzeile: ausgabe.datum, betrag: ausgabe.betrag.gezeigt ?? "")
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: Mass.tippMin)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(eine.name), bekommt \(eine.betrag.gezeigt ?? ""), \(eine.ausgaben.count) Posten")
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier(Bedienkennung.geldPersonBox)
                }
            }
        }
        .navigationDestination(item: offen) { auswahl in
            GeldPersonSeite(name: auswahl.name, ansicht: ansicht)
        }
    }
}

/// Eine Person in Schulden: was sie von der Firma bekommt, darunter ihre offenen Posten als Unterboxen.
struct GeldPersonSeite: View {
    let name: String
    let ansicht: GeldAnsicht

    private var person: GeldSchuldPerson? { GeldRechnung.person(name, in: ansicht) }

    var body: some View {
        GeldUnterseiteRahmen(titel: name, kennung: Bedienkennung.seiteGeldPerson) {
            GeldKopfKarte(
                titel: "Bekommt von der Firma",
                zahl: person?.betrag ?? Wert.leer,
                ton: person == nil ? .neutral : .minus,
                hinweis: person.map { $0.ausgaben.count == 1 ? "1 offener Posten" : "\($0.ausgaben.count) offene Posten" }
            )
            if let person, !person.ausgaben.isEmpty {
                GeldGruppe(titel: "Offene Posten") {
                    ForEach(person.ausgaben) { ausgabe in
                        GeldUnterbox {
                            GeldPostenZeile(titel: ausgabe.titel, unterzeile: ausgabe.datum, betrag: ausgabe.betrag.gezeigt ?? "")
                        }
                    }
                }
            } else {
                GeldLeerKarte(text: "Keine offenen Posten.")
            }
        }
    }
}

// MARK: - Abteilungen

/// Abteilungen: eine Box je Abteilung mit Budget-Balken (öffnet sich mit „›“). Filter: Zeitraum.
struct GeldAbteilungenSeite: View {
    let ansicht: GeldAnsicht
    @Binding var zeitraum: Zeitraum
    @Binding var abteilung: String?

    private var liste: [GeldAbteilung] { ansicht.abteilungen?.liste ?? [] }

    private var hinweis: String? {
        ansicht.abteilungen?.ohneAbteilung.gezeigt.map { "\($0) ohne Abteilung" }
    }

    private var offen: Binding<GeldAuswahl?> {
        Binding(get: { abteilung.map(GeldAuswahl.init(name:)) }, set: { abteilung = $0?.name })
    }

    var body: some View {
        GeldUnterseiteRahmen(titel: GeldUnterseite.abteilungen.titel, kennung: Bedienkennung.seiteGeldAbteilungen) {
            GeldKopfKarte(
                titel: ansicht.abteilungen?.monat ?? "Monat",
                zahl: ansicht.istGeladen ? Wert.text(liste.count == 1 ? "1 Abteilung" : "\(liste.count) Abteilungen") : Wert.unbekannt,
                hinweis: hinweis
            )
            GeldFilterZeile {
                ZeitraumPille(auswahl: $zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.geldFilterZeitraum)
            }
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if liste.isEmpty {
                GeldLeerKarte(text: "Mit Abteilungen siehst du, wer wie viel ausgibt, und kannst ein Budget setzen.", wort: "Abteilung")
            } else {
                ForEach(liste) { eine in
                    Button {
                        abteilung = eine.name
                    } label: {
                        GeldAbteilungBox(abteilung: eine, pfeil: true)
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: Mass.tippMin)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(GeldAbteilungBox.beschreibung(eine))
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier(Bedienkennung.geldAbteilungBox)
                }
            }
        }
        .navigationDestination(item: offen) { auswahl in
            GeldAbteilungSeite(name: auswahl.name, ansicht: ansicht)
        }
    }
}

/// Box einer Abteilung: Name, rechts was übrig ist (grün) oder darüber liegt (rot), darunter Budget-Balken und „135,00 € von 500,00 €“.
struct GeldAbteilungBox: View {
    let abteilung: GeldAbteilung
    var pfeil = false

    var body: some View {
        GeldGruppe(
            titel: abteilung.name,
            rechts: abteilung.uebrig.gezeigt,
            rechtsFarbe: abteilung.ueber ? BereichFarbe.rot.schrift : BereichFarbe.gruen.schrift,
            pfeil: pfeil
        ) {
            VStack(alignment: .leading, spacing: Abstand.s8) {
                if let anteil = GeldRechnung.budgetAnteil(abteilung) {
                    GeldBudgetBalken(anteil: anteil, ueber: abteilung.ueber)
                }
                Text(GeldAbteilungBox.verbrauch(abteilung))
                    .schrift(.neben)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .lineLimit(1)
            }
            .padding(.horizontal, Abstand.s4)
        }
    }

    /// „135,00 € von 500,00 €“ oder ohne Budget „135,00 € ausgegeben“.
    static func verbrauch(_ abteilung: GeldAbteilung) -> String {
        guard let ausgaben = abteilung.ausgaben.gezeigt else {
            return ""
        }
        guard let budget = abteilung.budget.gezeigt else {
            return "\(ausgaben) ausgegeben"
        }
        return "\(ausgaben) von \(budget)"
    }

    /// Für VoiceOver: „Entwicklung, 135,00 € von 500,00 €, 365,00 € übrig“.
    static func beschreibung(_ abteilung: GeldAbteilung) -> String {
        [abteilung.name, verbrauch(abteilung), abteilung.uebrig.gezeigt ?? ""].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

/// Eine Abteilung: oben ihre Box mit Budget-Balken, darunter ihre Buchungen und ihre Schulden als Unterboxen.
/// Die Antwort nennt die Abteilung einer Buchung oder Schuld noch nicht (`geld.schema.json`); bis dahin stehen dort ruhige Sätze.
struct GeldAbteilungSeite: View {
    let name: String
    let ansicht: GeldAnsicht

    private var abteilung: GeldAbteilung? { GeldRechnung.abteilung(name, in: ansicht) }
    private var buchungen: [GeldBuchung] {
        GeldRechnung.buchungen(ansicht.transaktionen?.tage ?? [], abteilung: name).flatMap(\.buchungen)
    }
    private var schulden: [GeldSchuldPerson] { GeldRechnung.schulden(ansicht.schulden?.personen ?? [], abteilung: name) }

    var body: some View {
        GeldUnterseiteRahmen(titel: name, kennung: Bedienkennung.seiteGeldAbteilung) {
            if let abteilung {
                GeldAbteilungBox(abteilung: abteilung)
            } else {
                GeldLeerKarte(text: "In diesem Zeitraum hat die Abteilung keine Ausgaben.")
            }
            GeldGruppe(titel: "Buchungen") {
                if buchungen.isEmpty {
                    GeldRuhigerSatz(text: "Noch keine Buchung in dieser Abteilung.")
                } else {
                    ForEach(buchungen) { buchung in
                        GeldUnterbox {
                            GeldBuchungZeile(buchung: buchung)
                        }
                    }
                }
            }
            GeldGruppe(titel: "Schulden") {
                if schulden.isEmpty {
                    GeldRuhigerSatz(text: "Keine Schulden in dieser Abteilung.")
                } else {
                    ForEach(schulden) { person in
                        ForEach(person.ausgaben) { ausgabe in
                            GeldUnterbox {
                                GeldPostenZeile(
                                    titel: ausgabe.titel,
                                    unterzeile: "\(person.name) · \(ausgabe.datum)",
                                    betrag: ausgabe.betrag.gezeigt ?? "",
                                    betragFarbe: BereichFarbe.rot.schrift
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
