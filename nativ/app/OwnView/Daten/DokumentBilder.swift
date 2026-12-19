import Foundation
#if canImport(UIKit)
import UIKit
#endif
#if canImport(PDFKit)
import PDFKit
#endif

// Auftrag D4: Bilder rund um Dokumente, die das Gerät selbst macht:
// - das Vorschaubild beim Hochladen (JPG, höchstens 64 KB, wie der Server es annimmt),
// - ein PDF aus gescannten Seiten (Scannen mit der Kamera),
// - die erfundenen Dateien der Beispiel-Welt (Rechnung Mehl, Mietvertrag, Beleg), damit Katalog und Vorführung etwas zeigen.
// Ohne UIKit (Linux-Tests am PC) gibt es kleine Ersatz-Dateien mit dem richtigen Anfang (PDF, JPEG).

enum DokumentBilder {
    /// Kantenlänge des Vorschaubilds in Pixeln.
    static let vorschauKante: CGFloat = 160
    /// Höchstens so groß darf das Vorschaubild sein (Server: 64 KB).
    static let vorschauHoechst = 64 * 1024

    /// Ein Vorschaubild (JPG) zu einer Datei: erste Seite eines PDF oder das verkleinerte Bild. nil: geht nicht (dann zeigt die
    /// Liste das Symbol der Art).
    static func vorschau(aus daten: Data) -> Data? {
        #if canImport(UIKit)
        guard let bild = bild(aus: daten) else { return nil }
        return jpg(verkleinert(bild, kante: vorschauKante), hoechst: vorschauHoechst)
        #else
        return nil
        #endif
    }

    #if canImport(UIKit)
    /// Ein Bild aus der Datei: bei einem PDF die erste Seite, sonst das Bild selbst (JPG, PNG, HEIC).
    static func bild(aus daten: Data, kante: CGFloat = 1200) -> UIImage? {
        if DokumenteRegel.typ(daten) == "pdf" {
            #if canImport(PDFKit)
            guard let dokument = PDFDocument(data: daten), let seite = dokument.page(at: 0) else { return nil }
            let rahmen = seite.bounds(for: .mediaBox)
            let mass = max(rahmen.width, rahmen.height)
            guard mass > 0 else { return nil }
            let faktor = kante / mass
            return seite.thumbnail(of: CGSize(width: rahmen.width * faktor, height: rahmen.height * faktor), for: .mediaBox)
            #else
            return nil
            #endif
        }
        return UIImage(data: daten)
    }

    /// Alle Seiten zum Zeigen in groß: bei einem PDF jede Seite (höchstens `hoechstens`), sonst das Bild selbst.
    static func seiten(aus daten: Data, hoechstens: Int = 30, kante: CGFloat = 1400) -> [UIImage] {
        if DokumenteRegel.typ(daten) == "pdf" {
            #if canImport(PDFKit)
            guard let dokument = PDFDocument(data: daten) else { return [] }
            return (0..<min(dokument.pageCount, hoechstens)).compactMap { nummer -> UIImage? in
                guard let seite = dokument.page(at: nummer) else { return nil }
                let rahmen = seite.bounds(for: .mediaBox)
                let mass = max(rahmen.width, rahmen.height)
                guard mass > 0 else { return nil }
                let faktor = kante / mass
                return seite.thumbnail(of: CGSize(width: rahmen.width * faktor, height: rahmen.height * faktor), for: .mediaBox)
            }
            #else
            return []
            #endif
        }
        return UIImage(data: daten).map { [$0] } ?? []
    }

    static func verkleinert(_ bild: UIImage, kante: CGFloat) -> UIImage {
        let mass = max(bild.size.width, bild.size.height)
        guard mass > kante, mass > 0 else { return bild }
        let faktor = kante / mass
        let groesse = CGSize(width: (bild.size.width * faktor).rounded(), height: (bild.size.height * faktor).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: groesse, format: format).image { _ in
            bild.draw(in: CGRect(origin: .zero, size: groesse))
        }
    }

    static func jpg(_ bild: UIImage, hoechst: Int) -> Data? {
        for guete in [0.8, 0.6, 0.4, 0.25] {
            if let daten = bild.jpegData(compressionQuality: guete), daten.count <= hoechst { return daten }
        }
        return nil
    }

    /// Gescannte Seiten als ein PDF (A4-Verhältnis der Seiten bleibt, wie gescannt).
    static func pdf(aus seiten: [UIImage]) -> Data? {
        guard let erste = seiten.first else { return nil }
        let rahmen = CGRect(origin: .zero, size: erste.size)
        return UIGraphicsPDFRenderer(bounds: rahmen).pdfData { kontext in
            for seite in seiten {
                kontext.beginPage(withBounds: CGRect(origin: .zero, size: seite.size), pageInfo: [:])
                seite.draw(in: CGRect(origin: .zero, size: seite.size))
            }
        }
    }
    #endif

    // MARK: - Erfundene Dateien der Beispiel-Welt

    /// Ein PDF-Blatt mit Titel und Zeilen (erfundene Inhalte der Beispiel-Welt Sonnenkorn).
    static func beispielPDF(titel: String, zeilen: [String]) -> Data {
        #if canImport(UIKit)
        let rahmen = CGRect(x: 0, y: 0, width: 595, height: 842)
        return UIGraphicsPDFRenderer(bounds: rahmen).pdfData { kontext in
            kontext.beginPage()
            UIColor.white.setFill()
            UIRectFill(rahmen)
            let gold = UIColor(red: 0.72, green: 0.53, blue: 0.10, alpha: 1)
            gold.setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: rahmen.width, height: 14))
            ("Bäckerei Sonnenkorn" as NSString).draw(at: CGPoint(x: 56, y: 60), withAttributes: [
                .font: UIFont.systemFont(ofSize: 14, weight: .semibold), .foregroundColor: gold,
            ])
            (titel as NSString).draw(at: CGPoint(x: 56, y: 96), withAttributes: [
                .font: UIFont.systemFont(ofSize: 34, weight: .bold), .foregroundColor: UIColor.black,
            ])
            var y: CGFloat = 170
            for zeile in zeilen {
                (zeile as NSString).draw(at: CGPoint(x: 56, y: y), withAttributes: [
                    .font: UIFont.systemFont(ofSize: 18), .foregroundColor: UIColor.darkGray,
                ])
                UIColor(white: 0.88, alpha: 1).setFill()
                UIRectFill(CGRect(x: 56, y: y + 32, width: rahmen.width - 112, height: 1))
                y += 48
            }
            ("Erfundene Beispiel-Daten" as NSString).draw(at: CGPoint(x: 56, y: rahmen.height - 60), withAttributes: [
                .font: UIFont.systemFont(ofSize: 13), .foregroundColor: UIColor.gray,
            ])
        }
        #else
        return Data("%PDF-1.4\n% \(titel)\n%%EOF\n".utf8)
        #endif
    }

    /// Ein Kassenbon als JPG (erfundene Inhalte).
    static func beispielBeleg(titel: String, zeilen: [String]) -> Data {
        #if canImport(UIKit)
        let groesse = CGSize(width: 360, height: 560)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let bild = UIGraphicsImageRenderer(size: groesse, format: format).image { _ in
            UIColor(white: 0.97, alpha: 1).setFill()
            UIRectFill(CGRect(origin: .zero, size: groesse))
            let mitte = NSMutableParagraphStyle()
            mitte.alignment = .center
            (titel as NSString).draw(in: CGRect(x: 20, y: 36, width: groesse.width - 40, height: 40), withAttributes: [
                .font: UIFont.monospacedSystemFont(ofSize: 22, weight: .bold), .foregroundColor: UIColor.black,
                .paragraphStyle: mitte,
            ])
            var y: CGFloat = 110
            for zeile in zeilen {
                (zeile as NSString).draw(at: CGPoint(x: 28, y: y), withAttributes: [
                    .font: UIFont.monospacedSystemFont(ofSize: 16, weight: .regular), .foregroundColor: UIColor.darkGray,
                ])
                y += 34
            }
        }
        return bild.jpegData(compressionQuality: 0.8) ?? Data([0xFF, 0xD8, 0xFF, 0xD9])
        #else
        return Data([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0xFF, 0xD9])
        #endif
    }
}
