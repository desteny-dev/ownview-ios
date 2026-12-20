import XCTest
import SwiftUI
import UIKit
@testable import OwnView

/// Bilder-Test (AUFTRAG_N1): jeder Eintrag aus `SeitenKatalog` in drei Größen als PNG `<name>__<groesse>.png`.
/// Ziel-Ordner: Umgebung `BILDER_ORDNER` (beim Aufruf als `TEST_RUNNER_BILDER_ORDNER=…`). Wie gezeichnet wird: `BildHilfe.swift`.
@MainActor
final class BilderTests: XCTestCase {

    func testAlleSeitenInDreiGroessen() throws {
        let ordner = BildHilfe.ordner
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        print("OWNVIEW_BILDER_ORDNER \(ordner.path)")
        let alle = SeitenKatalog.eintraege
        var geschrieben = 0
        var nichtFrei = 0
        // N14: Jedes Bild in einem eigenen autoreleasepool. Ohne ihn blieb alles, was beim Zeichnen und Schreiben
        // „autoreleased“ wird (Seiten-Regler samt Ansichten, Zeichenflächen, PNG-Daten), bis zum Ende dieses einen Tests
        // liegen: der Speicher wuchs mit jedem Bild, bis ein spätes Bild leer blieb.
        // Auftrag L1: jeder Eintrag findet seine Beispiel-Daten, auch die, die erst beim Zeichnen gelesen werden.
        var ohneDaten: [String] = []
        for eintrag in alle {
            BeispielDaten.nichtGelesen = []
            defer { ohneDaten += BeispielDaten.nichtGelesen.map { "\(eintrag.name): \($0)" } }
            for geraet in BildHilfe.geraete {
                try autoreleasepool {
                    let bild = try BildHilfe.bild(von: eintrag.baue(), modus: eintrag.modus, geraet: geraet, name: eintrag.name)
                    let datei = ordner.appendingPathComponent("\(eintrag.name)__\(geraet.name).png")
                    try BildHilfe.pruefenUndSchreiben(bild, geraet: geraet, datei: datei)
                }
                if BildHilfe.letzterRegler != nil {
                    nichtFrei += 1
                }
                geschrieben += 1
                if geschrieben % 30 == 0 {
                    print("OWNVIEW_SPEICHER bilder=\(geschrieben) speicher_mb=\(BildHilfe.speicherMB()) nicht_frei=\(nichtFrei)")
                }
            }
        }
        print("OWNVIEW_SPEICHER bilder=\(geschrieben) speicher_mb=\(BildHilfe.speicherMB()) nicht_frei=\(nichtFrei)")
        print("OWNVIEW_BILDER seiten=\(alle.count) bilder=\(geschrieben)")
        XCTAssertEqual(geschrieben, alle.count * BildHilfe.geraete.count)
        BeispielDaten.nichtGelesen = []
        XCTAssertTrue(ohneDaten.isEmpty, "Beispiel-Daten beim Zeichnen nicht gelesen:\n" + ohneDaten.joined(separator: "\n"))
    }

    /// Maße des Simulators, auf dem der Test läuft (zum Vergleich mit den festen Größen).
    func testGeraetMessen() throws {
        let ordner = BildHilfe.ordner
        try FileManager.default.createDirectory(at: ordner, withIntermediateDirectories: true)
        let szene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let fenster = szene?.windows.first
        let bildschirm = szene?.screen
        let umgebung = ProcessInfo.processInfo.environment
        let zeilen = [
            "geraet: \(umgebung["SIMULATOR_DEVICE_NAME"] ?? UIDevice.current.model)",
            "ios: \(UIDevice.current.systemVersion)",
            "punkte: \(bildschirm.map { "\(Int($0.bounds.width)) x \(Int($0.bounds.height))" } ?? "unbekannt")",
            "skala: \(bildschirm.map { "\($0.scale)" } ?? "unbekannt")",
            "rand_oben: \(fenster.map { "\($0.safeAreaInsets.top)" } ?? "unbekannt")",
            "rand_unten: \(fenster.map { "\($0.safeAreaInsets.bottom)" } ?? "unbekannt")",
        ]
        let text = zeilen.joined(separator: "\n") + "\n"
        print("OWNVIEW_GERAET\n" + text)
        try text.write(to: ordner.appendingPathComponent("_geraet.txt"), atomically: true, encoding: .utf8)
    }

    /// N14, Beleg zur Ursache: das schwerste Bild (Blatt „Neuer Termin“ über der ganzen App, 18 Pro Max) achtmal zeichnen,
    /// erst jedes in einem eigenen autoreleasepool, dann ohne. Im Log `OWNVIEW_POOL`: wie viele Seiten-Regler danach noch
    /// leben und wie weit der Höchststand des Speichers steigt. Läuft nach den Bildern (Reihenfolge nach Namen).
    func testSpeicherJeBildMitUndOhnePool() throws {
        let eintrag = try XCTUnwrap(SeitenKatalog.eintraege.first { $0.name == "ak_termin_ausgefuellt" })
        let geraet = try XCTUnwrap(BildHilfe.geraete.last)
        for mitPool in [true, false] {
            let vorher = BildHilfe.speicherMB()
            var nichtFrei = 0
            for _ in 0..<8 {
                if mitPool {
                    try autoreleasepool {
                        _ = try BildHilfe.bild(von: eintrag.baue(), modus: eintrag.modus, geraet: geraet, name: eintrag.name)
                    }
                } else {
                    _ = try BildHilfe.bild(von: eintrag.baue(), modus: eintrag.modus, geraet: geraet, name: eintrag.name)
                }
                if BildHilfe.letzterRegler != nil {
                    nichtFrei += 1
                }
            }
            print("OWNVIEW_POOL mit_pool=\(mitPool) bilder=8 nicht_frei=\(nichtFrei) speicher_mb=\(vorher)->\(BildHilfe.speicherMB())")
        }
    }
}
