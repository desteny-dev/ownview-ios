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
        for eintrag in alle {
            for geraet in BildHilfe.geraete {
                let bild = try BildHilfe.bild(von: eintrag.baue(), modus: eintrag.modus, geraet: geraet, name: eintrag.name)
                let datei = ordner.appendingPathComponent("\(eintrag.name)__\(geraet.name).png")
                try BildHilfe.pruefenUndSchreiben(bild, geraet: geraet, datei: datei)
                geschrieben += 1
            }
        }
        print("OWNVIEW_BILDER seiten=\(alle.count) bilder=\(geschrieben)")
        XCTAssertEqual(geschrieben, alle.count * BildHilfe.geraete.count)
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
}
