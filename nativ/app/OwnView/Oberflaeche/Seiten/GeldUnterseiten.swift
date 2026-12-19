import SwiftUI

// Die vier Unterseiten von Geld (Auftrag N10, seit D3G nach einem Muster, seit Nachtrag D3R mit Dokumente statt Abteilungen;
// die Kachel „Dokumente“ öffnet seit Auftrag D4B die Seite Dokumente aus D4, `DokumenteSeite`).
// Sie kommen von rechts aus der Seite Geld (`GeldSeite`), mit dem Titel klein neben dem Zurück-Knopf (`detailKopf`). Jede:
// Kopf-Box im Gold der Geld-Box mit dem wichtigsten Filter oben rechts (Auftrag D3S Punkt 5), nur bei mehreren Filtern darunter
// die eine kompakte `FilterZeile` mit den übrigen (Apple-Menüs an Pillen, kurze Wörter), darunter je
// Gruppe eine weiße Box mit kleinen Unterboxen (keine Trennlinien): Transaktionen je Tag, Fixkosten je Rhythmus, Schulden je
// Person. Abteilungen sind ein Filter in Transaktionen (gewählt: die Kopf-Box zeigt ihr Budget); eine Holding hat dort dazu den
// Filter „Unternehmen“. Nur eine Person öffnet sich (mit „›“). Alle Beträge und Texte kommen fertig aus der Antwort.

/// Eine gewählte Person als Ziel der Navigation (der Name ist ihre Kennung in der Antwort).
struct GeldAuswahl: Hashable, Identifiable {
    let name: String

    var id: String { name }
}

/// Das Ziel einer Kachel: die passende Unterseite. Rechnet die Antwort selbst aus dem Zeitraum, damit der Filter „Zeitraum“
/// auf der Unterseite wirkt. Ist in Transaktionen eine Tochter gewählt, gilt deren Antwort.
struct GeldUnterseiteZiel: View {
    let unterseite: GeldUnterseite
    @Bindable var zustand: AppZustand
    @Bindable var geld: GeldZustand
    /// Tipp auf die Büroklammer an einer Buchung (Auftrag D4B): das angehängte Dokument öffnet sich.
    @State private var dokumentZuBuchung: GeldBuchungDokumentZiel?

    private var ansicht: GeldAnsicht {
        geld.ansicht(zeitraum: zustand.zeitraum, basis: zustand.geld, quelle: zustand.firma?.daten?.geld)
    }

    /// Die Töchter der aktiven Firma (leer, wenn sie keine Holding ist).
    private var toechter: [FirmaAnsicht] {
        guard let firma = zustand.firma else { return [] }
        return TeamRechnung.toechter(von: firma, in: zustand.firmen.firmen)
    }

    /// Die Antwort für Transaktionen: die der gewählten Tochter (lädt, bis sie da ist) oder die eigene.
    private var transaktionen: GeldAnsicht {
        guard let firma = geld.unternehmen else { return ansicht }
        return geld.tochter(firma, zustand: zustand) ?? .laedt
    }

    var body: some View {
        switch unterseite {
        case .transaktionen:
            GeldTransaktionenSeite(ansicht: transaktionen, zeitraum: $zustand.zeitraum, geld: geld, toechter: toechter) { buchung in
                dokumentZuBuchung = GeldBuchungDokumentZiel(
                    firma: geld.unternehmen ?? zustand.firmaKennung,
                    buchung: buchung.kennung,
                    titel: buchung.titel
                )
            }
            .task(id: geld.unternehmen) {
                await geld.ladeTochter(zustand: zustand)
            }
            .navigationDestination(item: $dokumentZuBuchung) { ziel in
                GeldBuchungDokument(ziel: ziel, quelle: DokumenteZustand.quelle(fuer: zustand.quelle))
            }
        case .dokumente:
            DokumenteSeite(app: zustand)
                .id(zustand.firmaKennung)
        case .fixkosten:
            GeldFixkostenSeite(ansicht: ansicht, rhythmus: $geld.rhythmus)
        case .schulden:
            GeldSchuldenSeite(ansicht: ansicht, stand: $geld.schuldStand, person: $geld.person)
        }
    }
}

/// Rahmen jeder Unterseite, für alle gleich: oben die Kopf-Box (mit dem wichtigsten Filter darin), nur bei weiteren Filtern
/// direkt darunter die eine kompakte `FilterZeile` (`weitere`), darunter der Inhalt. Alle Abstände setzt der `SeitenStapel`.
/// Titel links neben dem Zurück-Knopf (`detailKopf`).
struct GeldUnterseiteRahmen<Kopf: View, Weitere: View, Inhalt: View>: View {
    let titel: String
    let kennung: String
    let kopf: Kopf
    let weitere: Weitere
    let inhalt: Inhalt

    init(
        titel: String,
        kennung: String,
        @ViewBuilder kopf: () -> Kopf,
        @ViewBuilder weitere: () -> Weitere,
        @ViewBuilder inhalt: () -> Inhalt
    ) {
        self.titel = titel
        self.kennung = kennung
        self.kopf = kopf()
        self.weitere = weitere()
        self.inhalt = inhalt()
    }

    var body: some View {
        SeitenStapel {
            kopf
            weitere
            inhalt
        }
        .detailKopf(titel)
        .accessibilityIdentifier(kennung)
    }
}

extension GeldUnterseiteRahmen where Weitere == EmptyView {
    init(titel: String, kennung: String, @ViewBuilder kopf: () -> Kopf, @ViewBuilder inhalt: () -> Inhalt) {
        self.init(titel: titel, kennung: kennung, kopf: kopf, weitere: { EmptyView() }, inhalt: inhalt)
    }
}

/// Budget einer Abteilung in der Kopf-Box: Anteil der Ausgaben am Budget und ob es überschritten ist.
struct GeldBudget: Equatable {
    let anteil: Double
    let ueber: Bool
}

/// Kopf-Box einer Unterseite im Gold der Geld-Box (`farbFlaeche`): oben der Name des Zeitraums und rechts der wichtigste
/// Filter (Auftrag D3S Punkt 5), darunter die eine Zahl und ein Hinweis. Alles weiß, keine helle Pille um die Zahl (D3S
/// Punkt 2): das Vorzeichen steht in der Zahl. Mit Budget (Filter Abteilung) darunter ein Balken: weiß bis zum Anteil auf
/// hellem Grund (`HauptboxVerlauf.balkenSpur`), nie schwarz; über Budget ist er voll.
struct GeldKopfKarte<Filter: View>: View {
    let titel: String
    let zahl: Wert
    let hinweis: String?
    let budget: GeldBudget?
    let filter: Filter

    init(titel: String, zahl: Wert, hinweis: String? = nil, budget: GeldBudget? = nil, @ViewBuilder filter: () -> Filter) {
        self.titel = titel
        self.zahl = zahl
        self.hinweis = hinweis
        self.budget = budget
        self.filter = filter()
    }

    private var verlauf: HauptboxVerlauf { .geld }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s4) {
            HStack(alignment: .center, spacing: Abstand.s8) {
                Text(titel)
                    .schrift(.neben)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                filter
            }
            Group {
                if let text = GeldRechnung.kopfText(zahl) {
                    Text(text)
                        .schrift(.zahl, schrumpft: 0.6)
                        .lineLimit(1)
                } else {
                    Platzhalter(groesse: Mass.platzhalterZahl, farbe: verlauf.schrift.withAlphaComponent(Deckung.platzhalterAufVerlauf))
                }
                if let budget {
                    Capsule()
                        .fill(verlauf.balkenSpur)
                        .frame(height: Mass.balken)
                        .overlay(alignment: .leading) {
                            GeometryReader { flaeche in
                                Capsule()
                                    .fill(verlauf.schrift.farbe)
                                    .frame(width: flaeche.size.width * (budget.ueber ? 1 : budget.anteil))
                            }
                        }
                        .padding(.vertical, Abstand.s4)
                        .accessibilityHidden(true)
                }
                if let hinweis, !hinweis.isEmpty {
                    Text(hinweis)
                        .schrift(.neben)
                        .lineLimit(2)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .padding(Abstand.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .farbFlaeche(verlauf, ecke: Ecke.hauptbox)
        .accessibilityElement(children: .contain)
    }
}

extension GeldKopfKarte where Filter == EmptyView {
    init(titel: String, zahl: Wert, hinweis: String? = nil, budget: GeldBudget? = nil) {
        self.init(titel: titel, zahl: zahl, hinweis: hinweis, budget: budget) { EmptyView() }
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

/// Transaktionen: eine Box je Tag, neuester oben, jede Buchung eine Unterbox. Filter: Zeitraum, Einnahmen/Ausgaben, Abteilung
/// (wenn die Firma welche hat) und bei einer Holding Unternehmen (die Holding selbst oder eine Tochter). Mit gewählter Abteilung
/// zeigt die Kopf-Box ihr Budget: was übrig ist oder wie weit darüber, und „495,00 € von 600,00 €“.
struct GeldTransaktionenSeite: View {
    let ansicht: GeldAnsicht
    @Binding var zeitraum: Zeitraum
    @Bindable var geld: GeldZustand
    let toechter: [FirmaAnsicht]
    /// Tipp auf die Büroklammer an einer Buchung mit Dokument (Auftrag D4B).
    var bueroklammer: (@MainActor (GeldBuchung) -> Void)?

    private var richtung: GeldRichtung { geld.richtung }
    private var abteilungen: [GeldAbteilung] { ansicht.abteilungen?.liste ?? [] }
    private var abteilung: GeldAbteilung? { geld.abteilung.flatMap { GeldRechnung.abteilung($0, in: ansicht) } }

    private var roh: [GeldTag] {
        let alle = ansicht.transaktionen?.tage ?? []
        guard let name = geld.abteilung else { return alle }
        return GeldRechnung.buchungen(alle, abteilung: name)
    }
    private var tage: [GeldTag] { GeldRechnung.tage(roh, richtung: richtung) }

    /// Die Zahl der Kopf-Box passt zum Filter: Ergebnis, Einnahmen oder Ausgaben.
    private var zahl: Wert {
        switch richtung {
        case .alle: return ansicht.hauptbox.differenz
        case .einnahmen: return ansicht.hauptbox.einnahmen
        case .ausgaben: return ansicht.hauptbox.ausgaben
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
            kopf
        } weitere: {
            FilterZeile {
                FilterMenuePille(
                    titel: "Buchungen",
                    auswahl: $geld.richtung,
                    optionen: GeldRichtung.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterRichtung
                )
                if !abteilungen.isEmpty {
                    FilterMenuePille(
                        titel: "Abteilung",
                        auswahl: $geld.abteilung,
                        optionen: [nil] + abteilungen.map { Optional($0.name) },
                        name: { $0 ?? "Abteilung" },
                        kennung: Bedienkennung.geldFilterAbteilung
                    )
                }
                if !toechter.isEmpty {
                    FilterMenuePille(
                        titel: "Unternehmen",
                        auswahl: $geld.unternehmen,
                        optionen: [nil] + toechter.map { Optional($0.kennung) },
                        name: unternehmenName,
                        kennung: Bedienkennung.geldFilterUnternehmen
                    )
                }
                Spacer(minLength: 0)
            }
        } inhalt: {
            if !ansicht.istGeladen {
                GeldLaedtKarte()
            } else if geld.abteilung == nil, GeldRechnung.anzahl(GeldRechnung.tage(roh)) == 0 {
                GeldLeerKarte(text: "In diesem Zeitraum gibt es noch keine Buchung.", wort: "Buchung")
            } else if geld.abteilung != nil, GeldRechnung.anzahl(GeldRechnung.tage(roh)) == 0 {
                GeldLeerKarte(text: "Noch keine Buchung in dieser Abteilung.")
            } else if tage.isEmpty {
                GeldLeerKarte(text: richtung == .einnahmen ? "Keine Einnahmen in diesem Zeitraum." : "Keine Ausgaben in diesem Zeitraum.")
            } else {
                ForEach(tage) { tag in
                    GeldGruppe(titel: tag.titel) {
                        ForEach(tag.buchungen) { buchung in
                            GeldUnterbox {
                                GeldBuchungZeile(buchung: buchung, bueroklammer: bueroklammerAktion(buchung))
                            }
                        }
                    }
                }
            }
        }
        .onChange(of: geld.unternehmen) {
            geld.abteilung = nil
        }
    }

    /// Ohne Abteilung die Zahl des Zeitraums; mit Abteilung ihr Budget.
    @ViewBuilder
    private var kopf: some View {
        if let abteilung {
            GeldKopfKarte(
                titel: [abteilung.name, ansicht.abteilungen?.monat].compactMap { $0 }.joined(separator: " · "),
                zahl: abteilung.uebrig,
                hinweis: GeldTransaktionenSeite.verbrauch(abteilung),
                budget: GeldRechnung.budgetAnteil(abteilung).map { GeldBudget(anteil: $0, ueber: abteilung.ueber) }
            ) {
                zeitraumPille
            }
        } else {
            GeldKopfKarte(titel: ansicht.transaktionen?.name ?? "Zeitraum", zahl: zahl, hinweis: hinweis) {
                zeitraumPille
            }
        }
    }

    /// Der wichtigste Filter (Zeitraum) steht oben rechts in der Kopf-Box (Auftrag D3S Punkt 5).
    private var zeitraumPille: some View {
        ZeitraumPille(auswahl: $zeitraum, optionen: Zeitraum.allCases, kennung: Bedienkennung.geldFilterZeitraum)
            .fixedSize()
    }

    /// Die Aktion der Büroklammer für eine Buchung (nil: keine Büroklammer).
    private func bueroklammerAktion(_ buchung: GeldBuchung) -> (@MainActor () -> Void)? {
        guard let bueroklammer else { return nil }
        return { bueroklammer(buchung) }
    }

    /// „Firma“ für die Holding selbst, sonst der Name der Tochter.
    private func unternehmenName(_ kennung: String?) -> String {
        guard let kennung else { return "Firma" }
        return toechter.first { $0.kennung == kennung }?.name ?? kennung
    }

    /// „495,00 € von 600,00 € verbraucht“ oder ohne Budget „495,00 € ausgegeben“.
    static func verbrauch(_ abteilung: GeldAbteilung) -> String {
        guard let ausgaben = abteilung.ausgaben.gezeigt else {
            return ""
        }
        guard let budget = abteilung.budget.gezeigt else {
            return "\(ausgaben) ausgegeben"
        }
        return "\(ausgaben) von \(budget) verbraucht"
    }
}

// MARK: - Dokumente

/// Die Büroklammer an einer Buchung als Ziel der Navigation: Firma (Holding oder gewählte Tochter) und Kennung der Buchung.
struct GeldBuchungDokumentZiel: Hashable, Identifiable {
    let firma: String
    let buchung: String
    let titel: String

    var id: String { "\(firma)|\(buchung)" }
}

/// Das Dokument an einer Buchung (Auftrag D4B): die Seite des Dokuments aus D4 (`DokumentSeite`). Hängen mehrere Dokumente an
/// der Buchung, öffnet sich das erste der Antwort. Solange die Liste lädt, stehen Platzhalter; ist keines (mehr) da, ein Satz.
struct GeldBuchungDokument: View {
    let ziel: GeldBuchungDokumentZiel
    @State private var zustand: DokumenteZustand

    init(ziel: GeldBuchungDokumentZiel, quelle: any DokumenteQuelle) {
        self.ziel = ziel
        _zustand = State(initialValue: DokumenteZustand(firma: ziel.firma, quelle: quelle))
    }

    var body: some View {
        if let eintrag = zustand.dokumente(zuBuchung: ziel.buchung).first {
            DokumentSeite(zustand: zustand, eintrag: eintrag)
                .id(eintrag.kennung)
        } else {
            SeitenStapel {
                if let satz = zustand.gesperrt {
                    DokumenteSatzBox(satz: satz)
                } else if !zustand.ansicht.istGeladen {
                    GeldLaedtKarte()
                } else {
                    DokumenteSatzBox(satz: zustand.hinweis ?? "An „\(ziel.titel)“ hängt kein Dokument.")
                }
            }
            .detailKopf("Dokument")
            .task { await zustand.laden() }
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
            GeldKopfKarte(titel: "Pro Monat", zahl: ansicht.fixkosten?.proMonat ?? Wert.unbekannt, hinweis: hinweis) {
                FilterMenuePille(
                    titel: "Rhythmus",
                    auswahl: $rhythmus,
                    optionen: GeldRhythmus.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterRhythmus
                )
            }
        } inhalt: {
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
                hinweis: alle.isEmpty ? nil : GeldRechnung.personenText(alle.count)
            ) {
                FilterMenuePille(
                    titel: "Schulden",
                    auswahl: $stand,
                    optionen: GeldSchuldStand.allCases,
                    name: \.name,
                    kennung: Bedienkennung.geldFilterStand
                )
            }
        } inhalt: {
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
                hinweis: person.map { $0.ausgaben.count == 1 ? "1 offener Posten" : "\($0.ausgaben.count) offene Posten" }
            )
        } inhalt: {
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
