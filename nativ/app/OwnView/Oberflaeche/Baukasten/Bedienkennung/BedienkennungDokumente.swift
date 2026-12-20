import Foundation

/// Kennungen des Bereichs Dokumente (Auftrag D4; Auftrag L1: nur diese Datei ändern, wenn Dokumente neue Kennungen braucht).
/// Die Kachel „Dokumente“ auf der Seite Geld und die Büroklammer in Transaktionen stehen bei Geld.
extension Bedienkennung {
    /// Die Seite Dokumente, ihr „+“ in der Hauptbox und die Filter (Art, Zeitraum).
    static let seiteDokumente = "seite_dokumente"
    static let dokumentePlus = "dokumente_plus"
    static let dokumenteFilterArt = "dokumente_filter_art"
    static let dokumenteFilterZeitraum = "dokumente_filter_zeitraum"
    /// Eine Zeile der Liste (öffnet das Dokument groß) und die Seite eines Dokuments.
    static let dokumentZeile = "dokument_zeile"
    static let seiteDokument = "seite_dokument"
    /// Auf der Seite eines Dokuments: Name (Umbenennen), Art, Buchung (Büroklammer), Löschen und Rückgängig.
    static let dokumentName = "dokument_name"
    static let dokumentArt = "dokument_art"
    static let dokumentBuchung = "dokument_buchung"
    static let dokumentLoeschen = "dokument_loeschen"
    static let dokumentRueckgaengig = "dokument_rueckgaengig"
    /// Das Blatt „Neues Dokument“: Scannen, Fotos, Dateien, die Zeilen Name/Art/Buchung, „Hochladen“.
    static let blattDokumentHochladen = "blatt_dokument_hochladen"
    static let dokumentScannen = "dokument_scannen"
    static let dokumentFotos = "dokument_fotos"
    static let dokumentDateien = "dokument_dateien"
    static let dokumentHochladen = "dokument_hochladen"
    /// Die Blätter zur Wahl der Art und der Buchung.
    static let blattDokumentArt = "blatt_dokument_art"
    static let blattDokumentBuchung = "blatt_dokument_buchung"
}
