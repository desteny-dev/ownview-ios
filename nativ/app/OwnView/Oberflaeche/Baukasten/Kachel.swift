import SwiftUI

/// Kachel (VORGABE §7): Grund in der zarten Farbe ihres Bereichs, Kopf mit Titel (bei tieferer Seite „›“).
/// Mindestens eine Raster-Zeile hoch (`Mass.kachelZeile`); wächst, wenn der Inhalt mehr braucht (steht im Bericht).
/// Eine leere Kachel hat denselben Kopf und dieselbe Größe und zeigt statt Nullwerten ein „+“ mit einem Wort.
struct Kachel<Inhalt: View>: View {
    let titel: String
    let bereich: BereichFarbe
    let pfeil: Bool
    let inhalt: Inhalt

    init(titel: String, bereich: BereichFarbe, pfeil: Bool = false, @ViewBuilder inhalt: () -> Inhalt) {
        self.titel = titel
        self.bereich = bereich
        self.pfeil = pfeil
        self.inhalt = inhalt()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            HStack(spacing: Abstand.s4) {
                Text(titel)
                    .schrift(.kopf)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if pfeil {
                    Image(systemName: "chevron.right")
                        .schrift(.kleinFett)
                        .accessibilityHidden(true)
                }
            }
            .foregroundStyle(bereich.schrift.farbe)
            .accessibilityAddTraits(.isHeader)
            inhalt
        }
        .padding(Abstand.innenRand)
        .frame(maxWidth: .infinity, minHeight: Mass.kachelZeile, maxHeight: .infinity, alignment: .topLeading)
        .background(bereich.zart.farbe, in: RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: Ecke.kachel, style: .continuous))
        .accessibilityElement(children: .contain)
    }
}

/// „+“ mit einem Wort („+ Ziel“): der Eingang einer leeren Kachel, eines leeren Felds oder einer leeren Hauptbox.
struct PlusEingang: View {
    let wort: String
    let farbe: UIColor

    var body: some View {
        HStack(spacing: Abstand.s4) {
            Image(systemName: "plus")
                .accessibilityHidden(true)
            Text(wort)
        }
        .schrift(.kopf)
        .foregroundStyle(farbe.farbe)
        .frame(minHeight: Mass.tippMin)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Neu: \(wort)")
    }
}

/// Grauer Platzhalter in der Form des Inhalts (Zustand „lädt“): nie „0“, nie „+“.
struct Platzhalter: View {
    let groesse: CGSize
    let farbe: UIColor

    var body: some View {
        Capsule()
            .fill(farbe.farbe)
            .frame(width: groesse.width, height: groesse.height)
            .accessibilityLabel("Lädt")
    }
}

/// Kapsel-Knopf mit einem Wort, nie ein Symbol (VORGABE §1.5). Höchstens einer je Bildschirm als Hauptknopf.
struct KapselKnopf: View {
    let wort: String
    let grund: UIColor
    let schrift: UIColor
    let hoehe: CGFloat
    let aktion: @MainActor () -> Void

    init(wort: String, grund: UIColor, schrift: UIColor = rgb(FesteFarbe.weiss), hoehe: CGFloat = Mass.knopfKlein, aktion: @escaping @MainActor () -> Void) {
        self.wort = wort
        self.grund = grund
        self.schrift = schrift
        self.hoehe = hoehe
        self.aktion = aktion
    }

    var body: some View {
        Button(action: aktion) {
            Text(wort)
                .schrift(.kopf)
                .lineLimit(1)
                .foregroundStyle(schrift.farbe)
                .padding(.horizontal, Abstand.s16)
                .frame(maxWidth: .infinity, minHeight: hoehe)
                .background(grund.farbe, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
