import XCTest
import UIKit
@testable import OwnView

/// Kontrast jedes Paars aus `Werte.textPaare` (mindestens 4,5 : 1) in hell und dunkel.
/// Durchscheinende Schrift wird vorher auf den Grund gelegt. `nativ/werkzeug/kontrast.mjs` rechnet dieselben Regeln am PC.
@MainActor
final class KontrastTests: XCTestCase {

    private func ton(_ farbe: UIColor, _ stil: UIUserInterfaceStyle) -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        let aufgeloest = farbe.resolvedColor(with: UITraitCollection(userInterfaceStyle: stil))
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        aufgeloest.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b, a)
    }

    /// Kanal 0 bis 1 auf 0 bis 255 (gerundet, wie die Töne in `Werte.swift`).
    private func kanal(_ wert: CGFloat) -> Int {
        let begrenzt = min(max(wert, 0), 1)
        return Int((begrenzt * 255).rounded())
    }

    /// Schrift mit Deckung auf den (deckenden) Grund gelegt.
    private func gemischt(_ oben: CGFloat, _ unten: CGFloat, _ deckung: CGFloat) -> CGFloat {
        let teilOben = oben * deckung
        let teilUnten = unten * (1 - deckung)
        return teilOben + teilUnten
    }

    func testAlleTextPaareHabenGenugKontrast() {
        var zuWenig: [String] = []
        var geprueft = 0
        for stil in [UIUserInterfaceStyle.light, UIUserInterfaceStyle.dark] {
            for paar in Werte.textPaare {
                let grund = ton(paar.grund, stil)
                let text = ton(paar.text, stil)
                let grundTon = (kanal(grund.r), kanal(grund.g), kanal(grund.b))
                let rot = kanal(gemischt(text.r, grund.r, text.a))
                let gruen = kanal(gemischt(text.g, grund.g, text.a))
                let blau = kanal(gemischt(text.b, grund.b, text.a))
                let wert = Werte.kontrast((rot, gruen, blau), grundTon)
                geprueft += 1
                if wert < 4.5 {
                    let modus = stil == .dark ? "dunkel" : "hell"
                    zuWenig.append("\(paar.name) (\(modus)): \(String(format: "%.2f", wert))")
                }
            }
        }
        print("OWNVIEW_KONTRAST geprueft=\(geprueft) zu_wenig=\(zuWenig.count)")
        XCTAssertTrue(zuWenig.isEmpty, "Unter 4,5 : 1: \(zuWenig.joined(separator: "; "))")
        XCTAssertGreaterThan(geprueft, 0)
    }

    /// Die Logo-Schrift kommt nur vom Server (Auftrag D2, Punkt 4): jede Beispiel-Firma trägt „weiss“ oder „schwarz“
    /// und eine Farbe aus der Palette. Die App rechnet sie nicht nach.
    func testLogoSchriftKommtAusDenDaten() {
        for firma in BeispielDaten.firmen().firmen {
            XCTAssertNotNil(FirmenFarbe.ton(hex: firma.farbe), "Firmenfarbe nicht in der Palette: \(firma.farbe)")
            XCTAssertTrue(["weiss", "schwarz"].contains(firma.logoSchrift), "Logo-Schrift von \(firma.name): \(firma.logoSchrift)")
        }
    }
}
