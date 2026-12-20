import SwiftUI

// Team als Bild (Auftrag D3R Punkt 7): auf der Firmen-Seite und der Team-Seite steht zuerst eine Reihe Personen-Kreise (grüner
// Rand: da, grau: nicht da) mit dem Balken „Heute da“; die Liste mit Namen kommt erst darunter. Lieber Grafik als viel Text.

/// Die Karte „Team“: Kreise mit Vornamen, darunter der Balken „Heute da x von y“. Gezählt wird aus denselben Personen wie die
/// Kreise, damit Bild und Zahl zusammenpassen.
struct TeamGrafik: View {
    let personen: [TeamPerson]
    /// Auf der Firmen-Seite: Tipp auf die Karte öffnet die Team-Seite (der Weg über das Firmen-Blatt entfällt seit D3R).
    var oeffneTeam: (@MainActor () -> Void)?

    /// So viele Kreise stehen nebeneinander, bevor die Reihe umbricht (das Raster passt sich der Breite an).
    private var spalten: [GridItem] { [GridItem(.adaptive(minimum: Mass.teamKreisSpalte), spacing: Abstand.s8, alignment: .top)] }

    private var da: Int { personen.filter(\.istDa).count }

    private var anteil: CGFloat {
        personen.isEmpty ? 0 : CGFloat(da) / CGFloat(personen.count)
    }

    var body: some View {
        if let oeffneTeam {
            Button(action: oeffneTeam) {
                karte
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "chevron.right")
                            .schrift(.kleinFett)
                            .foregroundStyle(Farbe.nebentext.wert)
                            .padding(Abstand.innenRand)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: Mass.tippMin)
                    .contentShape(RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Team, heute da \(da) von \(personen.count)")
            .accessibilityIdentifier(Bedienkennung.teamGrafik)
        } else {
            karte
                .accessibilityIdentifier(Bedienkennung.teamGrafik)
        }
    }

    private var karte: some View {
        VStack(alignment: .leading, spacing: Abstand.s16) {
            LazyVGrid(columns: spalten, alignment: .leading, spacing: Abstand.s12) {
                ForEach(personen) { person in
                    VStack(spacing: Abstand.s4) {
                        PersonenKreis(person: person.ansicht, groesse: Mass.teamKreis)
                        Text(person.kurzName.isEmpty ? person.name : person.kurzName)
                            .schrift(.klein)
                            .foregroundStyle((person.istDa ? Farbe.text : Farbe.nebentext).wert)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(person.istDa ? "\(person.name), heute da" : "\(person.name), nicht da")
                }
            }
            VStack(alignment: .leading, spacing: Abstand.s8) {
                HStack {
                    Text("Heute da")
                        .schrift(.neben)
                        .foregroundStyle(Farbe.text.wert)
                    Spacer(minLength: Abstand.s8)
                    Text("\(da) von \(personen.count)")
                        .schrift(.neben)
                        .foregroundStyle(Farbe.text.wert)
                        .monospacedDigit()
                }
                Capsule()
                    .fill(BereichFarbe.grau.zart.farbe)
                    .frame(height: Mass.balken)
                    .overlay(alignment: .leading) {
                        GeometryReader { flaeche in
                            Capsule()
                                .fill(BereichFarbe.smaragd.flaeche.farbe)
                                .frame(width: flaeche.size.width * anteil)
                        }
                    }
                    .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.karte, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// Zusatz-Boxen von Team und Firmen-Seite: Personen einladen und Abteilungen anlegen kann bisher nur die Web-App (dort in den
/// Team-Einstellungen); die Boxen öffnen sie.
enum TeamZusatz {
    static let boxen = [
        ZusatzBox(symbol: "person.badge.plus", name: "Person einladen", ziel: .web("/")),
        ZusatzBox(symbol: "square.grid.2x2", name: "Abteilung anlegen", ziel: .web("/")),
    ]
}
