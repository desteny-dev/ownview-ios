import SwiftUI

/// Ring (VORGABE §7): Fortschritt 0 bis 100 %, Zahl in der Mitte, Farbe des Bereichs. Leer oder unbekannt: grauer Ring ohne Zahl.
struct Ring: View {
    let wert: Wert
    /// Farbe des Fortschritts (auch die Spur, durchscheinend).
    let farbe: UIColor
    /// Farbe der Zahl in der Mitte.
    let zahlFarbe: UIColor
    let groesse: CGFloat
    let strich: CGFloat
    let zeigeZahl: Bool
    /// Deckung der Spur: auf hellem Grund `Deckung.ringSpur`, auf einer Hauptbox `Deckung.ringSpurAufFarbe` (Weiß 25 %).
    let spurDeckung: CGFloat

    init(
        wert: Wert, farbe: UIColor, zahlFarbe: UIColor, groesse: CGFloat = Mass.ring, strich: CGFloat = Mass.ringStrich,
        zeigeZahl: Bool = true, spurDeckung: CGFloat = Deckung.ringSpur
    ) {
        self.wert = wert
        self.farbe = farbe
        self.zahlFarbe = zahlFarbe
        self.groesse = groesse
        self.strich = strich
        self.zeigeZahl = zeigeZahl
        self.spurDeckung = spurDeckung
    }

    /// Anteil 0 bis 1 zum Zeichnen (die Zahl selbst kommt fertig als Text).
    private var anteil: CGFloat {
        guard wert.zustand == .wert, let prozent = wert.wert else {
            return 0
        }
        return CGFloat(min(max(prozent, 0), 100)) / 100
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(spur.farbe, lineWidth: strich)
            Circle()
                .trim(from: 0, to: anteil)
                .stroke(farbe.farbe, style: StrokeStyle(lineWidth: strich, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if zeigeZahl, let text = wert.gezeigt {
                Text(text)
                    .schrift(.kopf, schrumpft: 0.7)
                    .foregroundStyle(zahlFarbe.farbe)
                    .lineLimit(1)
                    .padding(.horizontal, strich)
            }
        }
        .frame(width: groesse, height: groesse)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wert.gezeigt.map { "Fortschritt \($0)" } ?? "Kein Fortschritt")
    }

    private var spur: UIColor {
        wert.zustand == .wert ? farbe.withAlphaComponent(spurDeckung) : BereichFarbe.grau.flaeche
    }
}

/// Personen-Kreis (VORGABE §7): Initialen; „da“ = grüner Rand, nicht da = grau.
struct PersonenKreis: View {
    let person: PersonAnsicht
    let groesse: CGFloat

    init(person: PersonAnsicht, groesse: CGFloat = Mass.personKreis) {
        self.person = person
        self.groesse = groesse
    }

    var body: some View {
        Text(person.kuerzel)
            .schrift(.kleinFett)
            .foregroundStyle(Farbe.text.wert)
            .frame(width: groesse, height: groesse)
            .background(BereichFarbe.grau.zart.farbe, in: Circle())
            .overlay(
                Circle().strokeBorder((person.da ? BereichFarbe.smaragd.flaeche : BereichFarbe.grau.flaeche).farbe, lineWidth: Mass.personRand)
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(person.da ? "\(person.name), da" : person.name)
    }
}

/// Personen-Kreis mit Live-Punkt (DESIGN_START_V2 Punkt 3): wer gerade da ist; der Punkt grün mit Rand in der Farbe der Karte.
struct LiveKreis: View {
    let person: PersonAnsicht

    var body: some View {
        PersonenKreis(person: person)
            .overlay(alignment: .bottomTrailing) {
                Circle()
                    .fill(BereichFarbe.smaragd.flaeche.farbe)
                    .frame(width: Mass.livePunkt, height: Mass.livePunkt)
                    .overlay(Circle().strokeBorder(Farbe.karte.wert, lineWidth: Mass.livePunktRand))
                    .accessibilityHidden(true)
            }
    }
}

/// Konto-Kreis im Kopf: Initialen der angemeldeten Person.
struct KontoKreis: View {
    let kuerzel: String

    /// Ein Kreis, so breit wie hoch (Auftrag D3R Punkt 1). Im Kopf legt iOS 26 keine Glas-Kapsel darum
    /// (`sharedBackgroundVisibility(.hidden)` in Kopf.swift); vor_push Regel 16 prüft beides.
    var body: some View {
        Text(kuerzel)
            .schrift(.kleinFett)
            .foregroundStyle(Farbe.text.wert)
            .frame(width: Mass.kontoKreis, height: Mass.kontoKreis)
            .background(BereichFarbe.grau.zart.farbe, in: Circle())
            .contentShape(Circle())
    }
}

/// Firmen-Logo: Fläche in der Firmenfarbe (Hex vom Server), Ecke 28 % der Kante, Buchstabe schwarz oder weiß (aus den Daten).
struct FirmenLogo: View {
    let firma: FirmaAnsicht?
    let kante: CGFloat

    var body: some View {
        Text(firma?.logo ?? "")
            .schrift(.neben, schrumpft: 0.5)
            .foregroundStyle(buchstabe.farbe)
            .frame(width: kante, height: kante)
            .background(grund.farbe, in: RoundedRectangle(cornerRadius: kante * Ecke.logoAnteil, style: .continuous))
            .accessibilityHidden(true)
    }

    private var grund: UIColor {
        guard let firma, let ton = FirmenFarbe.ton(hex: firma.farbe) else {
            return BereichFarbe.grau.flaeche
        }
        return rgb(ton)
    }

    private var buchstabe: UIColor {
        firma?.logoSchriftIstWeiss == false ? rgb(FesteFarbe.schwarz) : rgb(FesteFarbe.weiss)
    }
}
