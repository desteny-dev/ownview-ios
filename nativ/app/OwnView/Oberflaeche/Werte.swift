import SwiftUI
import UIKit

// Alle Farben, Schriften, Abstände, Ecken, Maße und Dauern der App aus `nativ/VORGABE.md` (Version 2, Abschnitte 3 bis 5 und 10).
// Nirgends sonst im Code steht eine Farbe oder eine Schriftgröße.
// Die Farbwerte sind aus `app/gestaltung.css` und `app/palette.ts` übernommen; `nativ/werkzeug/farben_gleich.mjs` vergleicht sie.
// Ausnahmen aus Version 2 (Auftrag D1, nur in der App, das Web bleibt bei Version 1): die Verläufe der Hauptboxen und
// Blau-Schrift dunkel #6AA8FF; sie stehen in `NUR_NATIV` in farben_gleich.mjs. Weiter gilt:
// `nativ/werkzeug/kontrast.mjs` rechnet jedes Paar aus `Werte.textPaare`. Deshalb stehen die Töne in einer festen Form:
// `case .name: return (0xRR, 0xGG, 0xBB)` je Zeile. Diese Form nicht ändern, sonst finden die Werkzeuge die Werte nicht.

// MARK: - System-Farben (Grund und Text)

/// Grund und Text sind Systemfarben von Apple (VORGABE §3 „Grund und Text“).
enum Farbe: String, CaseIterable, Sendable {
    /// Hintergrund gruppiert: hell #F2F2F7, dunkel #000000.
    case hintergrund
    /// Karte (zweite Ebene, gruppiert): hell #FFFFFF, dunkel #1C1C1E. Grund jeder Kachel und Karte (Version 2).
    case karte
    /// Text (System label).
    case text
    /// Nebentext. Dunkel: System secondaryLabel. Hell: #3C3C43 mit 80 % statt 60 % Deckung,
    /// weil 60 % auf Weiß nur 3,4 : 1 ergibt (wie in Cutr; steht im Bericht).
    case nebentext
    /// Trennlinie (System separator).
    case trennlinie

    var ui: UIColor {
        switch self {
        case .hintergrund:
            return UIColor.systemGroupedBackground
        case .karte:
            return UIColor.secondarySystemGroupedBackground
        case .text:
            return UIColor.label
        case .nebentext:
            return UIColor { merkmale in
                if merkmale.userInterfaceStyle == .dark {
                    return UIColor.secondaryLabel.resolvedColor(with: merkmale)
                }
                return UIColor(red: 60 / 255, green: 60 / 255, blue: 67 / 255, alpha: 0.8)
            }
        case .trennlinie:
            return UIColor.separator
        }
    }

    var wert: Color { Color(uiColor: ui) }
}

// MARK: - Farben der Bereiche und Zustände

/// Die Grundfarben-Tabelle (Auftrag D3U, VORGABE §14 Punkt 14). Es gibt genau diese Farben, alles Farbige der App nimmt sie:
/// - vier Bereiche: Blau (Kalender), Violett (Ziele), Gold (Geld), Smaragd = Grün (Team);
/// - zwei Zustände: Grün für positiv, erledigt und anwesend ist **dasselbe** Grün wie Team (`.smaragd`, keine eigene Variante),
///   Rot für negativ und überfällig (`.rot`);
/// - neutral: Grau (aus, niemand da) und die System-Farben aus `Farbe` (Weiß, Grautöne, Schwarz für Text).
/// Orange und ein zweites, helles Grün gibt es nicht mehr (vorher `.orange` und `.gruen` #34C759, „neongrün“).
///
/// Jede Stufe (Fläche, Schrift, zart, je hell und dunkel) ist aus ihrer Grundfarbe abgeleitet: gleicher Farbton (OKLCH), nur
/// heller oder dunkler. Der Farbton einer Bereichsfarbe ist der ihres Verlaufs (`verlauf`, Blau 257, Violett 288, Gold 86,
/// Grün 153); Rot hat 29. Die Fläche von Grün ist die mittlere Stufe des Team-Verlaufs selbst (#11924F).
/// `nativ/werkzeug/vor_push.mjs` Regel 26 rechnet nach: höchstens 3 Grad Abweichung vom Farbton der Grundfarbe, Grau ohne Buntheit,
/// keine anderen Fälle. Quelle der Werte, die noch mit dem Web übereinstimmen: `--<name>-flaeche/-schrift/-zart` in
/// `app/gestaltung.css`; was nur die App hat, steht in `NUR_NATIV` in nativ/werkzeug/farben_gleich.mjs.
enum BereichFarbe: String, CaseIterable, Sendable {
    /// Zeit und Kalender.
    case blau
    /// Ziele.
    case violett
    /// Geld.
    case gold
    /// Grün: Team, und als Zustand positiv, erledigt, „da“ (Einnahme, Häkchen, Ring, Balken „Heute da“).
    case smaragd
    /// Rot: negativ, überfällig (Ausgabe, „zu spät“, Fehler).
    case rot
    /// Grau: aus, niemand da.
    case grau

    var flaecheHell: (Int, Int, Int) {
        switch self {
        case .blau: return (0x00, 0x7A, 0xFF)
        case .violett: return (0x7D, 0x5E, 0xEF)
        case .gold: return (0xE3, 0xAE, 0x05)
        case .smaragd: return (0x11, 0x92, 0x4F)
        case .rot: return (0xFF, 0x3B, 0x30)
        case .grau: return (0xA1, 0xA1, 0xA1)
        }
    }

    var flaecheDunkel: (Int, Int, Int) {
        switch self {
        case .blau: return (0x0A, 0x84, 0xFF)
        case .violett: return (0x8F, 0x77, 0xFF)
        case .gold: return (0xF1, 0xB8, 0x0B)
        case .smaragd: return (0x11, 0x92, 0x4F)
        case .rot: return (0xFF, 0x45, 0x3A)
        case .grau: return (0x6E, 0x6E, 0x6E)
        }
    }

    var schriftHell: (Int, Int, Int) {
        switch self {
        case .blau: return (0x0A, 0x5A, 0xC0)
        case .violett: return (0x5F, 0x43, 0xBD)
        case .gold: return (0x78, 0x5A, 0x00)
        case .smaragd: return (0x20, 0x6A, 0x3D)
        case .rot: return (0xB2, 0x26, 0x1E)
        case .grau: return (0x5E, 0x5E, 0x5E)
        }
    }

    var schriftDunkel: (Int, Int, Int) {
        switch self {
        case .blau: return (0x6A, 0xA8, 0xFF)
        case .violett: return (0xC4, 0xBF, 0xFF)
        case .gold: return (0xFD, 0xCA, 0x4D)
        case .smaragd: return (0x76, 0xD4, 0x95)
        case .rot: return (0xFF, 0x98, 0x8A)
        case .grau: return (0xB3, 0xB3, 0xB3)
        }
    }

    var zartHell: (Int, Int, Int) {
        switch self {
        case .blau: return (0xC8, 0xE0, 0xFF)
        case .violett: return (0xDD, 0xDB, 0xFF)
        case .gold: return (0xED, 0xDD, 0xB9)
        case .smaragd: return (0xCA, 0xEA, 0xD2)
        case .rot: return (0xFF, 0xD4, 0xCF)
        case .grau: return (0xDE, 0xDE, 0xDE)
        }
    }

    var zartDunkel: (Int, Int, Int) {
        switch self {
        case .blau: return (0x2D, 0x43, 0x5E)
        case .violett: return (0x42, 0x3F, 0x5F)
        case .gold: return (0x4F, 0x40, 0x1D)
        case .smaragd: return (0x28, 0x49, 0x32)
        case .rot: return (0x5E, 0x38, 0x34)
        case .grau: return (0x42, 0x42, 0x42)
        }
    }

    /// Satte Fläche (Ring, Rand „da“, Tab-Farbe).
    var flaeche: UIColor { wechselnd(flaecheHell, flaecheDunkel) }
    /// Schrift in der Farbe des Bereichs (Zahl auf der weißen Kachel; dunkel die helle Variante, VORGABE V2 §3).
    var schrift: UIColor { wechselnd(schriftHell, schriftDunkel) }
    /// Zarter Grund (Zeit-Chip, blasse leere Hauptbox). Kacheln und Karten sind seit Version 2 weiß (`Farbe.karte`).
    var zart: UIColor { wechselnd(zartHell, zartDunkel) }
    /// Grund eines Knopfs mit weißer Schrift: die helle Schrift-Farbe, in hell und dunkel gleich.
    /// Weiß auf der satten Fläche (#007AFF) hielte nur 4,0 : 1 (steht im Bericht). Für Gold gibt es keinen solchen Knopf mehr
    /// (#805500 war braun, Auftrag D3T): goldene Knöpfe und Felder tragen den Verlauf `.geld` über `farbFlaeche`.
    var knopf: UIColor { rgb(schriftHell) }
    /// Der Verlauf eines Bereichs (Auftrag D3T Punkt 2): Blau = Kalender, Violett = Ziele, Gold = Geld, Smaragd = Team.
    /// Symbol-Felder, Firmen-Symbole und farbige Knöpfe eines Bereichs nehmen genau diesen Verlauf (über `farbFlaeche`, also
    /// mit derselben weißen Schrift und demselben Schatten wie die Box). Rot und Grau haben keinen Bereichs-Verlauf (`nil`).
    /// `nativ/werkzeug/vor_push.mjs` Regel 25 lässt Symbol-Felder nur hieraus zu; Regel 26 leitet daraus den Farbton jeder Stufe ab.
    var verlauf: HauptboxVerlauf? {
        switch self {
        case .blau: return .kalender
        case .violett: return .ziele
        case .gold: return .geld
        case .smaragd: return .team
        case .rot, .grau: return nil
        }
    }
}

/// Gesperrter Knopf (Auftrag F1): grau wie bei Apple („aus“, VORGABE §3 Grau), aber lesbar. Grund = zartes Grau,
/// Schrift = Grau-Schrift (Paar „gesperrt schrift auf gesperrt grund“, mindestens 4,5 : 1). Nie durchscheinend machen.
enum Gesperrt {
    static var grund: UIColor { BereichFarbe.grau.zart }
    static var schrift: UIColor { BereichFarbe.grau.schrift }
}

// MARK: - Hauptbox

/// Verläufe der Hauptbox (VORGABE V2 §3): kräftig in der Farbe des Bereichs, Schrift weiß, schräg von oben links nach unten
/// rechts. Die eine Stelle für die vier Bereichsfarben (Auftrag D3T); alles Farbige eines Bereichs kommt von hier
/// (`BereichFarbe.verlauf`).
///
/// Die Regel der Farbfamilie (Auftrag D3T Punkt 1, Rechnung im Bericht D3T): Vorbilder sind Violett (Ziele, #6A35E0 bis
/// #5B2BD0) und Blau (Kalender, #0753AC bis #0860C2); sie bleiben, wie sie sind. Gemessen wird die wahrgenommene Helligkeit
/// (OKLCH-Helligkeit mit dem Helmholtz-Kohlrausch-Zuschlag für kräftige Farben, kurz L**): Blau 54 bis 59, Violett 66 bis 69.
/// Jede Farbe liegt in diesem Band, hat einen festen Farbton, die volle Buntheit, die der Bildschirm (sRGB) bei dieser
/// Helligkeit hergibt (97 %), und über den Verlauf höchstens 5 Stufen L** Unterschied. Weiß muss überall 4,5 : 1 halten, auch
/// auf dem Glas-Feld (`Deckung.glas`); wo das nur mit dem dezenten Schatten aus D3S geht (`mitSchatten`), trägt die Schrift ihn.
/// - Team: Grün mit Farbton 153 (weniger türkis als das alte Tannengrün 162), L** 64,7 bis 60,2 (#129953 bis #0F8B4B), mit Schatten.
/// - Geld: Gold mit Farbton 86 (gelber als vorher 81 bis 75), oben an der hellsten Stufe, bei der Weiß mit Schatten auf Glas
///   noch 4,5 : 1 hält (#C69815), darunter flacher als vorher (#B88D13 statt #B27800), L** 70,6 bis 66,6. Heller geht mit
///   weißer Schrift nicht: Gelb ist von Natur aus hell, Weiß darauf braucht Tiefe.
/// Start und Ziele tragen Violett (dunkel tiefer #4B23B8, DESIGN_START_V2 Punkt 1). Plus und Minus stehen seit D3U als grünes
/// bzw. rotes Zeichen auf einer kleinen weißen Marke vor der weißen Zahl (`GeldVorzeichenBetrag` in GeldSeite.swift), weil
/// Grün und Rot direkt auf Gold nicht lesbar wären (etwa 1,3 : 1).
/// `stufenDunkel` hat je Verlauf gleich viele Stufen wie `stufen`.
enum HauptboxVerlauf: String, CaseIterable, Sendable {
    case start
    case kalender
    case ziele
    case geld
    case team

    var stufen: [(Int, Int, Int)] {
        switch self {
        case .start: return [(0x6A, 0x35, 0xE0), (0x5B, 0x2B, 0xD0)]
        case .kalender: return [(0x07, 0x53, 0xAC), (0x07, 0x58, 0xB5), (0x08, 0x60, 0xC2)]
        case .ziele: return [(0x6A, 0x35, 0xE0), (0x5B, 0x2B, 0xD0)]
        case .geld: return [(0xC6, 0x98, 0x15), (0xC0, 0x93, 0x14), (0xB8, 0x8D, 0x13)]
        case .team: return [(0x12, 0x99, 0x53), (0x11, 0x92, 0x4F), (0x0F, 0x8B, 0x4B)]
        }
    }

    var stufenDunkel: [(Int, Int, Int)] {
        switch self {
        case .start: return [(0x4B, 0x23, 0xB8), (0x3F, 0x1D, 0xA0)]
        case .kalender: return [(0x07, 0x53, 0xAC), (0x07, 0x58, 0xB5), (0x08, 0x60, 0xC2)]
        case .ziele: return [(0x4B, 0x23, 0xB8), (0x3F, 0x1D, 0xA0)]
        case .geld: return [(0xC6, 0x98, 0x15), (0xC0, 0x93, 0x14), (0xB8, 0x8D, 0x13)]
        case .team: return [(0x12, 0x99, 0x53), (0x11, 0x92, 0x4F), (0x0F, 0x8B, 0x4B)]
        }
    }

    /// Stellen der Stufen von 0 bis 1.
    var stellen: [CGFloat] {
        switch self {
        case .start, .ziele: return [0, 1]
        case .kalender, .geld, .team: return [0, 0.5, 1]
        }
    }

    /// Verlauf, auf dem die weiße Schrift einen dezenten Schatten trägt (Gold seit D3S, Grün seit D3T: beide hell genug, um zu
    /// Violett und Blau zu passen, Weiß hält darauf nur mit Schatten 4,5 : 1). `nativ/werkzeug/werte_lesen.mjs` liest diese Zeile.
    var mitSchatten: Bool { self == .geld || self == .team }

    /// Schrift auf jedem Verlauf: Weiß (`--auf-tinte`), auch auf Gold und Grün (Auftrag D3S Punkt 2, D3T).
    var schrift: UIColor { rgb(FesteFarbe.aufTinte) }

    /// Nebentext auf dem Verlauf: wie die Schrift. 64 % Weiß hielte auf Glas keine 4,5 : 1 (Bericht D1).
    var nebenschrift: UIColor { schrift }

    /// Deckung des Schattens unter der Schrift (0 = kein Schatten).
    var schattenDeckung: CGFloat { mitSchatten ? Deckung.schriftSchatten : 0 }

    /// Deckung des Glas-Felds: auf jedem Verlauf gleich.
    var glasDeckung: CGFloat { Deckung.glas }

    /// Stufe `nummer` in hell und dunkel.
    func stufe(_ nummer: Int) -> UIColor {
        wechselnd(stufen[nummer], stufenDunkel[nummer])
    }

    /// Grund direkt unter der Schrift auf Stufe `nummer`: die Stufe, mit Schatten abgedunkelt (für die Prüf-Paare).
    func grundUnterSchrift(_ nummer: Int) -> UIColor {
        wechselnd(gemischt(FesteFarbe.schwarz, schattenDeckung, stufen[nummer]),
                  gemischt(FesteFarbe.schwarz, schattenDeckung, stufenDunkel[nummer]))
    }

    /// Glas-Feld auf Stufe `nummer`: Weiß mit `glasDeckung` auf den Ton gelegt, darunter der Schatten der Schrift
    /// (deckend gerechnet, für die Prüf-Paare).
    func glasAufStufe(_ nummer: Int) -> UIColor {
        let hell = gemischt(FesteFarbe.schwarz, schattenDeckung, gemischt(FesteFarbe.weiss, glasDeckung, stufen[nummer]))
        let dunkel = gemischt(FesteFarbe.schwarz, schattenDeckung, gemischt(FesteFarbe.weiss, glasDeckung, stufenDunkel[nummer]))
        return wechselnd(hell, dunkel)
    }

    /// Fläche des Glas-Felds (durchscheinend, für die Ansicht).
    var glas: Color { rgb(FesteFarbe.weiss).withAlphaComponent(glasDeckung).farbe }

    /// Spur eines Balkens auf dem Verlauf (Weiß 25 %); der Balken selbst ist `schrift` (weiß).
    var balkenSpur: Color { rgb(FesteFarbe.weiss).withAlphaComponent(Deckung.balkenSpur).farbe }

    var verlauf: LinearGradient {
        let farben = stufen.indices.map { Color(uiColor: stufe($0)) }
        let punkte = zip(farben, stellen).map { Gradient.Stop(color: $0.0, location: $0.1) }
        return LinearGradient(stops: punkte, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Feste Farben

/// Farben ohne Modus (VORGABE §3 und §7).
enum FesteFarbe {
    /// Stopp-Fläche (`--stopp`), Schrift weiß.
    static let stopp = (0xC6, 0x28, 0x28)
    /// Hinweis-Zähler (`--hinweis-rot`), Schrift weiß.
    static let hinweis = (0xD7, 0x00, 0x15)
    /// Blaue Schrift auf der weißen Stopp-Pille (`--blau-auf-weiss`).
    static let blauAufWeiss = (0x0A, 0x5B, 0xC2)
    /// Schrift auf hellem Verlauf (`--auf-hell`).
    static let aufHell = (0x00, 0x00, 0x00)
    /// Schrift auf Tinte und farbigen Verläufen (`--auf-tinte`).
    static let aufTinte = (0xFF, 0xFF, 0xFF)
    /// Deckung des Nebentexts auf Tinte (`--auf-tinte-2`: rgba(255,255,255,.64)).
    static let aufTinte2Deckung: CGFloat = 0.64
    /// Weiß (Schrift auf Knöpfen und Stopp, Grund der Stopp-Pille).
    static let weiss = (0xFF, 0xFF, 0xFF)
    /// Schwarz (Buchstabe im Logo heller Firmenfarben).
    static let schwarz = (0x00, 0x00, 0x00)
}

// MARK: - Firmenfarben

/// Firmenfarben aus `app/palette.ts`, Reihenfolge wie dort. 15 stehen zur Wahl, 5 sind ausgeblendet, werden aber richtig gezeigt.
/// Die Farbe einer Firma kommt als Hex-Wert vom Server (`FirmenFarbe.ton(hex:)`).
enum FirmenFarbe: String, CaseIterable, Sendable {
    case rot, orange, bernstein, gold, gelb, limette, gruen, smaragd, minze, tuerkis
    case cyan, himmel, blau, indigo, lila, magenta, rosa, rubin, braun, grau

    var ton: (Int, Int, Int) {
        switch self {
        case .rot: return (0xF5, 0x2F, 0x39)
        case .orange: return (0xFC, 0x6D, 0x14)
        case .bernstein: return (0xF7, 0x97, 0x18)
        case .gold: return (0xF4, 0xBA, 0x1C)
        case .gelb: return (0xE0, 0xD3, 0x1E)
        case .limette: return (0xA1, 0xD2, 0x1C)
        case .gruen: return (0x1A, 0xC6, 0x3C)
        case .smaragd: return (0x1B, 0xC4, 0x90)
        case .minze: return (0x1C, 0xC4, 0xB5)
        case .tuerkis: return (0x1B, 0xBD, 0xCC)
        case .cyan: return (0x17, 0xA7, 0xD2)
        case .himmel: return (0x12, 0x8D, 0xDA)
        case .blau: return (0x32, 0x66, 0xFB)
        case .indigo: return (0x6C, 0x4C, 0xEF)
        case .lila: return (0x95, 0x3E, 0xDD)
        case .magenta: return (0xC6, 0x42, 0xD0)
        case .rosa: return (0xE1, 0x37, 0xA8)
        case .rubin: return (0xEC, 0x27, 0x73)
        case .braun: return (0x9F, 0x64, 0x3A)
        case .grau: return (0x82, 0x86, 0x8E)
        }
    }

    /// Ausgeblendet (`PALETTE_AUSGEBLENDET`): richtig gezeigt, nicht zur Wahl.
    static let ausgeblendet: [FirmenFarbe] = [.bernstein, .smaragd, .tuerkis, .cyan, .magenta]

    /// Die 15 Farben zur Wahl, in der Reihenfolge von `app/palette.ts`.
    static var angeboten: [FirmenFarbe] { allCases.filter { !ausgeblendet.contains($0) } }

    /// Ton aus einem Hex-Wert „#rrggbb“ (so liefert der Server die Firmenfarbe). Ungültig: nil.
    static func ton(hex: String) -> (Int, Int, Int)? {
        var zeichen = hex.trimmingCharacters(in: .whitespaces)
        if zeichen.hasPrefix("#") {
            zeichen.removeFirst()
        }
        guard zeichen.count == 6, let zahl = Int(zeichen, radix: 16) else {
            return nil
        }
        let rot = (zahl >> 16) & 0xFF
        let gruen = (zahl >> 8) & 0xFF
        let blau = zahl & 0xFF
        return (rot, gruen, blau)
    }
}

// MARK: - Deckung

/// Durchscheinende Flächen (keine Schrift; die Schrift-Paare stehen in `Werte.textPaare`).
enum Deckung {
    /// Glas: Unterfeld in einer farbigen Fläche, Weiß mit dieser Deckung (VORGABE V2 §3: 12 bis 16 %, keine weiße Unterbox).
    static let glas: CGFloat = 0.12
    /// Dezenter Schatten unter weißer Schrift auf Gold und Grün (Auftrag D3S Punkt 2, D3T): Schwarz mit dieser Deckung. Die Kontrast-Regel
    /// rechnet ihn als Grund unter der Schrift mit (Schwarz mit dieser Deckung auf die Stufe gelegt).
    static let schriftSchatten: CGFloat = 0.3
    /// Spur eines Balkens auf einer farbigen Box (Weiß 25 %, der Balken selbst weiß, nie schwarz).
    static let balkenSpur: CGFloat = 0.25
    /// Spur des Rings unter dem Fortschritt (Fläche des Bereichs).
    static let ringSpur: CGFloat = 0.22
    /// Spur des weißen Rings auf einer Hauptbox (DESIGN_START_V2 Punkt 1: „Ring weiß auf Weiß 25 %“).
    static let ringSpurAufFarbe: CGFloat = 0.25
    /// Grauer Platzhalter auf einem Verlauf (Schrift-Farbe des Verlaufs).
    static let platzhalterAufVerlauf: CGFloat = 0.24
    /// Ein gedrückter Knopf im Stil `OhneSperrBlasse` (nur solange der Finger darauf liegt).
    static let gedrueckt: CGFloat = 0.7
    /// Abgedunkelte Seite hinter einem Blatt (Katalog-Abbild des Firmen-Blatts): Schwarz mit dieser Deckung.
    static let hinterBlatt: CGFloat = 0.35
    // Gesperrte Knöpfe werden nicht mehr blasser gemacht (Auftrag F1: Schrift war kaum lesbar), sondern grau: `Gesperrt`.
}

// MARK: - Hilfen

/// Farbe aus einem Ton (0 bis 255 je Kanal).
func rgb(_ ton: (Int, Int, Int)) -> UIColor {
    UIColor(red: CGFloat(ton.0) / 255, green: CGFloat(ton.1) / 255, blue: CGFloat(ton.2) / 255, alpha: 1)
}

extension UIColor {
    /// Dieselbe Farbe für SwiftUI.
    var farbe: Color { Color(uiColor: self) }
}

/// Deckender Ton aus `oben` mit `deckung` auf `unten` gelegt (Glas-Feld für die Prüf-Paare).
func gemischt(_ oben: (Int, Int, Int), _ deckung: CGFloat, _ unten: (Int, Int, Int)) -> (Int, Int, Int) {
    func kanal(_ a: Int, _ b: Int) -> Int {
        Int((CGFloat(a) * deckung + CGFloat(b) * (1 - deckung)).rounded())
    }
    return (kanal(oben.0, unten.0), kanal(oben.1, unten.1), kanal(oben.2, unten.2))
}

/// Farbe, die mit dem Modus wechselt.
func wechselnd(_ hell: (Int, Int, Int), _ dunkel: (Int, Int, Int)) -> UIColor {
    let hellFarbe = rgb(hell)
    let dunkelFarbe = rgb(dunkel)
    return UIColor { merkmale in
        merkmale.userInterfaceStyle == .dark ? dunkelFarbe : hellFarbe
    }
}

// MARK: - Schrift

/// Schrift-Stufen (VORGABE §4). SF Pro, Ziffern gleich breit, wächst mit der Schriftgröße des Nutzers (`.schrift(_:)`).
enum Schrift: String, CaseIterable, Sendable {
    /// Die eine Zahl in der Hauptbox, 50 fett.
    case riesig
    /// Seiten-Titel 34 fett.
    case titel
    /// Blatt-Titel 22 fett.
    case blattTitel
    /// Zahl in einer Kachel, 30 fett.
    case zahl
    /// Kachel-Titel, Zeilen-Titel, Knopf: 17 halbfett.
    case kopf
    /// Fließtext, Zeilen: 17.
    case text
    /// Eingabefelder 16.
    case eingabe
    /// Beschriftung in Feldern, Pillen: 15 halbfett.
    case neben
    /// Nebentext 13 halbfett.
    case kleinFett
    /// Nebentext 13.
    case klein

    /// Kleinste erlaubte Größe (VORGABE §4 „Nichts unter 13“). Keine Stufe ist kleiner, und kein Text schrumpft darunter
    /// (`schrift(_:schrumpft:)`). `nativ/werkzeug/vor_push.mjs` Regel 15 prüft das.
    static let kleinste: CGFloat = 13

    /// Wie weit eine Zeile dieser Stufe höchstens schrumpfen darf, wenn sie nicht passt: der Wunsch, aber nie unter `kleinste`.
    func schrumpfFaktor(_ wunsch: CGFloat) -> CGFloat {
        min(1, max(wunsch, Schrift.kleinste / groesse))
    }

    var groesse: CGFloat {
        switch self {
        case .riesig: return 50
        case .titel: return 34
        case .blattTitel: return 22
        case .zahl: return 30
        case .kopf, .text: return 17
        case .eingabe: return 16
        case .neben: return 15
        case .kleinFett, .klein: return 13
        }
    }

    var gewicht: Font.Weight {
        switch self {
        case .riesig, .titel, .blattTitel, .zahl: return .bold
        case .kopf, .neben, .kleinFett: return .semibold
        case .text, .eingabe, .klein: return .regular
        }
    }

    /// Text-Stil, mit dem die Größe wächst.
    var stil: Font.TextStyle {
        switch self {
        case .riesig, .titel: return .largeTitle
        case .blattTitel: return .title2
        case .zahl: return .title
        case .kopf: return .headline
        case .text: return .body
        case .eingabe: return .callout
        case .neben: return .subheadline
        case .kleinFett, .klein: return .footnote
        }
    }
}

/// Setzt eine Schrift-Stufe; die Größe wächst mit der Schrift-Einstellung des iPhones.
/// `schrumpft` (1 = gar nicht) wird auf `Schrift.kleinste` begrenzt; nur hier steht `minimumScaleFactor`.
struct SchriftStufe: ViewModifier {
    let stufe: Schrift
    let schrumpft: CGFloat
    @ScaledMetric private var groesse: CGFloat

    init(stufe: Schrift, schrumpft: CGFloat) {
        self.stufe = stufe
        self.schrumpft = schrumpft
        _groesse = ScaledMetric(wrappedValue: stufe.groesse, relativeTo: stufe.stil)
    }

    func body(content: Content) -> some View {
        content
            .font(Font.system(size: groesse, weight: stufe.gewicht).monospacedDigit())
            .minimumScaleFactor(stufe.schrumpfFaktor(schrumpft))
    }
}

extension View {
    /// Schrift-Stufe aus `Schrift`. `schrumpft`: so weit darf eine einzeilige Angabe schrumpfen, wenn sie nicht passt
    /// (nie unter 13 pt, `Schrift.kleinste`).
    func schrift(_ stufe: Schrift, schrumpft: CGFloat = 1) -> some View {
        modifier(SchriftStufe(stufe: stufe, schrumpft: schrumpft))
    }
}

// MARK: - Abstände, Ecken, Maße

/// Abstände nur 2 · 4 · 8 · 12 · 16 · 20 · 24 · 32 (VORGABE §5).
/// Auf Seiten-Ebene gibt es seit Auftrag D3S genau zwei Maße: `seitenRand` (rundum zum Bildschirm, oben, unten und an den
/// Seiten gleich) und `zwischenBoxen` (zwischen allen Boxen, Kacheln und Zeilen, waagrecht wie senkrecht). Beide setzt nur
/// der gemeinsame `SeitenStapel` (bzw. ein Raster mit `zwischenBoxen`); `nativ/werkzeug/vor_push.mjs` Regel 21 lehnt eigene
/// Abstands-Zahlen in den Seiten-Dateien ab. Die kleinen Stufen gelten nur innen in einer Box.
enum Abstand {
    static let s2: CGFloat = 2
    static let s4: CGFloat = 4
    static let s8: CGFloat = 8
    static let s12: CGFloat = 12
    /// Innenrand von Kachel und Karte.
    static let s16: CGFloat = 16
    /// Seitenrand.
    static let s20: CGFloat = 20
    static let s24: CGFloat = 24
    static let s32: CGFloat = 32

    /// Rand zum Bildschirm, rundum gleich.
    static let seitenRand: CGFloat = s20
    static let innenRand: CGFloat = s16
    /// Das eine Maß zwischen allen Boxen einer Seite (Auftrag D3S Punkt 1).
    static let zwischenBoxen: CGFloat = s12
    /// Einzug einer Trennlinie in einer Liste mit Symbol-Feldern: bis zum Text hinter dem Symbol (Innenrand, Symbol-Feld, Lücke).
    static var bisTextNachSymbol: CGFloat { innenRand + Mass.symbolFeld + s12 }
}

/// Ecken (VORGABE §5). Pille und Knopf sind rund (Kapsel).
enum Ecke {
    static let hauptbox: CGFloat = 36
    /// Ecke der Vorzeichen-Marke als Anteil ihrer Kante (wie ein kleines Symbol-Feld, kein Kreis).
    static let vorzeichenAnteil: CGFloat = 0.28
    static let kachel: CGFloat = 28
    static let karte: CGFloat = 24
    static let feld: CGFloat = 20
    /// Symbol-Feld im Kopf einer Kachel oder Karte und Datums-Symbol (Version 2).
    static let symbolFeld: CGFloat = 10
    /// Das große „+“ der leeren Hauptbox.
    static let plusGross: CGFloat = 18
    /// Zusatz-Box.
    static let zusatzBox: CGFloat = 20
    /// Runde Ecken des Logos bei der Anmeldung (wie ein App-Symbol: gut ein Fünftel der Kante).
    static let anmeldeLogo: CGFloat = 25
    /// Logo: 28 % der Kante.
    static let logoAnteil: CGFloat = 0.28
    /// Obere Ecken eines Blatts von unten (wie Apple), nur fürs Katalog-Abbild des Firmen-Blatts.
    static let blatt: CGFloat = 38
}

/// Maße (VORGABE §5 und §7).
enum Mass {
    /// Tippfläche mindestens 44 × 44.
    static let tippMin: CGFloat = 44
    /// Platz in der Kopf-Leiste einer geöffneten Seite, der nicht dem Titel gehört: Zurück-Knopf und ein Knopf rechts
    /// (je `tippMin`), die Ränder (je `Abstand.seitenRand`) und die Lücke nach dem Zurück-Knopf (`Abstand.s12`).
    static var kopfReserve: CGFloat { 2 * tippMin + 2 * Abstand.seitenRand + Abstand.s12 }
    /// Zeile mindestens 52 hoch.
    static let zeile: CGFloat = 52
    /// Hauptknopf: Kapsel 50 hoch.
    static let knopf: CGFloat = 50
    /// Kleiner Knopf in einer Kachel: Kapsel 44 hoch.
    static let knopfKlein: CGFloat = 44
    /// Pille (Filter, Zeitraum) 36 hoch, Tippfläche 44.
    /// Mittlere Höhe eines Blatts als Anteil des Bildschirms (Apple `.medium`), fürs Katalog-Abbild des Firmen-Blatts.
    static let blattMittel: CGFloat = 0.55
    static let pille: CGFloat = 36
    /// Eine Zeile des Kachel-Rasters.
    static let kachelZeile: CGFloat = 128
    /// Hohe Kachel: 2 Zeilen und der Abstand dazwischen.
    static let kachelHoch: CGFloat = 268
    /// Runder Knopf mit Wort darunter.
    static let rundKnopf: CGFloat = 56
    /// Haarlinie.
    static let haarlinie: CGFloat = 0.5
    /// Personen-Kreis in einer Kachel.
    static let personKreis: CGFloat = 40
    /// Rand des Personen-Kreises („da“ grün, sonst grau).
    static let personRand: CGFloat = 2.5
    /// Personen-Kreis im Team-Bild (D3R Punkt 7) und die Breite seiner Spalte (Kreis und Vorname darunter).
    static let teamKreis: CGFloat = 48
    static let teamKreisSpalte: CGFloat = 64
    /// Das OwnView-Logo auf dem ersten Bildschirm der Anmeldung (D3R Punkt 8).
    static let anmeldeLogo: CGFloat = 112
    /// Firmen-Logo in der Pille im Kopf.
    static let logoKopf: CGFloat = 26
    /// Längster Firmen-Name in der Pille im Kopf (länger: gekürzt). Auf schmalen iPhones (`schmalBis`) kürzer,
    /// damit Pille, „+“, Verlauf und Konto in eine Zeile passen.
    static let firmenNameMax: CGFloat = 170
    static let firmenNameSchmal: CGFloat = 104
    /// Bis zu dieser Fensterbreite gilt ein iPhone als schmal (375 ja, 428 und 440 nein).
    static let schmalBis: CGFloat = 400
    /// Firmen-Logo im Menü.
    static let logoMenue: CGFloat = 24
    /// Konto-Kreis im Kopf: ein sauberer Kreis, so breit wie hoch und so groß wie die Tippfläche (Auftrag D3R Punkt 1;
    /// mit 32 hat iOS 26 eine Glas-Kapsel darum gelegt, das Profil sah aus wie eine Pille). vor_push Regel 16 prüft das.
    static let kontoKreis: CGFloat = 44
    /// Die eine Filterzeile eines Tabs (Auftrag D3R Punkt 2): überall gleich hoch.
    static let filterZeile: CGFloat = 44
    /// Kleine Pfeile in der Filterzeile des Kalenders: das Symbol klein, die Tippfläche 44.
    static let pfeilKlein: CGFloat = 44
    /// Symbol-Feld im Kopf einer Kachel oder Karte (VORGABE V2 §7), Symbol darin weiß.
    static let symbolFeld: CGFloat = 32
    /// Das große „+“ der leeren Hauptbox (Auftrag D3R Punkt 4): dasselbe Symbol-Feld wie im Blatt „Neu“, nur groß.
    static let plusGross: CGFloat = 64
    /// Leere Hauptbox: so hoch wie eine gefüllte, damit der Tab leer und voll gleich aufgebaut ist.
    static let leereHauptbox: CGFloat = 200
    /// Zusatz-Box: Symbol und kurzer Name, höchstens drei nebeneinander.
    static let zusatzBox: CGFloat = 88
    /// Datums-Symbol eines Termins in der Karte „Heute“ (Tag und Wochentag).
    static let datumSymbol: CGFloat = 44
    /// Live-Punkt am Personen-Kreis (gerade da) und sein Rand in der Farbe der Karte.
    static let livePunkt: CGFloat = 12
    static let livePunktRand: CGFloat = 2
    /// Ring in der Hauptbox „Hauptziel“ (Start).
    static let ring: CGFloat = 88
    /// Strich des Rings.
    static let ringStrich: CGFloat = 10
    /// Kleiner Ring in der Hauptbox „Erledigt“.
    static let ringKlein: CGFloat = 44
    /// Strich des kleinen Rings.
    static let ringKleinStrich: CGFloat = 6
    /// Platzhalter (lädt): die große Zahl, eine Zahl, eine Zeile Text.
    static let platzhalterRiesig = CGSize(width: 140, height: 48)
    static let platzhalterZahl = CGSize(width: 88, height: 28)
    static let platzhalterText = CGSize(width: 96, height: 14)
    /// Kalenderblatt in der Hauptbox.
    static let kalenderBlatt: CGFloat = 64
    /// Balken „Heute da“ in der Hauptbox der Team-Seite (VORGABE §8 Team).
    static let balken: CGFloat = 8
    /// Dezenter Schatten unter weißer Schrift auf den hellen Verläufen (`HauptboxVerlauf.mitSchatten`, Auftrag D3S):
    /// klein und knapp unter der Schrift, damit er wie Vertiefung wirkt und nicht wie ein Rand.
    static let schattenRadius: CGFloat = 2
    static let schattenVersatz: CGFloat = 1
    /// Symbol in der Geld-Box (DESIGN_D2 Punkt 2): ohne Kreis, Strich fett, feste Größe, nie gestaucht.
    static let geldSymbol: CGFloat = 17
    /// Festes Feld um ein Geld-Symbol (Breite und Höhe), damit alle Zeilen gleich ausgerichtet sind.
    static let geldSymbolFeld: CGFloat = 22
    /// Weiße Marke für Plus und Minus auf farbigen Boxen (`GeldVorzeichen`, Auftrag D3U): neben Text in `kopf`/`blattTitel` und
    /// neben der großen Zahl im Kopf der Unterseiten, mit dem Zeichen darin.
    static let vorzeichen: CGFloat = 22
    static let vorzeichenZeichen: CGFloat = 14
    static let vorzeichenGross: CGFloat = 32
    static let vorzeichenZeichenGross: CGFloat = 20
    /// ✕ im Kopf eines Blatts (Glas-Kreis).
    static let blattSchliessen: CGFloat = 44
}

// MARK: - Bewegung

/// Dauern (VORGABE §10). Nichts dauert länger als 0,6 s.
enum Dauer {
    static let tippen: Double = 0.22
    static let wechseln: Double = 0.32
    static let aufklappen: Double = 0.40
    static let ueberlagerung: Double = 0.42
    static let wachsen: Double = 0.60
    /// Mit „Bewegung reduzieren“: nur Überblenden.
    static let reduziert: Double = 0.2
}

// MARK: - Prüf-Paare

enum Werte {
    /// Ein Paar aus Schrift und Grund. Die Schrift darf durchscheinen; sie wird für die Prüfung auf den Grund gemischt.
    struct TextPaar {
        let name: String
        let text: UIColor
        let grund: UIColor
    }

    /// Jedes Paar aus Schrift und Grund, das die App zeigt. Prüfung: mindestens 4,5 : 1 in hell und dunkel
    /// (`OwnViewTests/KontrastTests.swift` und `nativ/werkzeug/kontrast.mjs`, das dieselben Regeln nachbildet).
    static var textPaare: [TextPaar] {
        var paare: [TextPaar] = []
        for grund in [Farbe.hintergrund, Farbe.karte] {
            for text in [Farbe.text, Farbe.nebentext] {
                paare.append(TextPaar(name: "\(text.rawValue) auf \(grund.rawValue)", text: text.ui, grund: grund.ui))
            }
        }
        for bereich in BereichFarbe.allCases {
            let name = bereich.rawValue
            paare.append(TextPaar(name: "text auf \(name) zart", text: Farbe.text.ui, grund: bereich.zart))
            paare.append(TextPaar(name: "\(name) schrift auf karte", text: bereich.schrift, grund: Farbe.karte.ui))
            paare.append(TextPaar(name: "\(name) schrift auf hintergrund", text: bereich.schrift, grund: Farbe.hintergrund.ui))
            paare.append(TextPaar(name: "weiss auf \(name) knopf", text: rgb(FesteFarbe.weiss), grund: bereich.knopf))
        }
        for verlauf in HauptboxVerlauf.allCases {
            for nummer in verlauf.stufen.indices {
                let name = "\(verlauf.rawValue) \(nummer)"
                // Auftrag D3S: Schrift überall weiß; trägt sie einen Schatten, zählt der abgedunkelte Grund darunter.
                paare.append(TextPaar(name: "schrift auf \(name)", text: verlauf.schrift, grund: verlauf.grundUnterSchrift(nummer)))
                paare.append(TextPaar(name: "nebenschrift auf \(name)", text: verlauf.nebenschrift, grund: verlauf.grundUnterSchrift(nummer)))
                paare.append(TextPaar(name: "schrift auf \(name) glas", text: verlauf.schrift, grund: verlauf.glasAufStufe(nummer)))
            }
        }
        paare.append(TextPaar(name: "weiss auf stopp", text: rgb(FesteFarbe.weiss), grund: rgb(FesteFarbe.stopp)))
        paare.append(TextPaar(name: "weiss auf hinweis", text: rgb(FesteFarbe.weiss), grund: rgb(FesteFarbe.hinweis)))
        paare.append(TextPaar(name: "blauAufWeiss auf weiss", text: rgb(FesteFarbe.blauAufWeiss), grund: rgb(FesteFarbe.weiss)))
        // Gesperrte Knöpfe (Auftrag F1): grau, aber lesbar. Ein gesperrter Text-Knopf („Code neu senden“) steht in
        // Grau-Schrift auf dem Hintergrund; das Paar „grau schrift auf hintergrund“ steht schon oben.
        paare.append(TextPaar(name: "gesperrt schrift auf gesperrt grund", text: Gesperrt.schrift, grund: Gesperrt.grund))
        return paare
    }

    /// Relative Helligkeit nach WCAG (Schwelle 0,04045 wie in `kontrast.mjs`).
    static func helligkeit(_ ton: (Int, Int, Int)) -> Double {
        let r = linear(ton.0)
        let g = linear(ton.1)
        let b = linear(ton.2)
        let rot = 0.2126 * r
        let gruen = 0.7152 * g
        let blau = 0.0722 * b
        return rot + gruen + blau
    }

    private static func linear(_ kanal: Int) -> Double {
        let wert = Double(kanal) / 255
        if wert <= 0.04045 {
            return wert / 12.92
        }
        return pow((wert + 0.055) / 1.055, 2.4)
    }

    /// Kontrast zweier Töne (1 bis 21).
    static func kontrast(_ a: (Int, Int, Int), _ b: (Int, Int, Int)) -> Double {
        let hellA = helligkeit(a)
        let hellB = helligkeit(b)
        let oben = max(hellA, hellB) + 0.05
        let unten = min(hellA, hellB) + 0.05
        return oben / unten
    }
}
