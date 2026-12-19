import SwiftUI

/// Die Anmelde-Seite (Auftrag N6), Wörter und Reihenfolge wie in der Web-App (`app/anmelden.tsx`):
/// 1 Willkommen: Name, „Mit Apple fortfahren“ (wenn der Server es anbietet), Hauptknopf „Loslegen“, klein Datenschutz und Impressum.
/// 2 „Deine E-Mail“: Feld E-Mail, „Code senden“.
/// 3 „Code eingeben“: An <Adresse>, Feld Code (sechs Ziffern, nach der sechsten geht es los), „Weiter“, „Code neu senden“.
/// Eine Meldung steht rot unter dem Feld und wird vorgelesen. Höchstens ein Hauptknopf (VORGABE §1.5).
struct AnmeldeSeite: View {
    @Bindable var sitzung: SitzungsZustand
    /// Feld beim Erscheinen gleich aktiv (im Katalog aus, sonst wäre die Tastatur im Bild).
    var autoFokus = true

    @FocusState private var feld: Fokus?
    @Environment(\.accessibilityReduceMotion) private var wenigBewegung

    private enum Fokus: Hashable {
        case email, code
    }

    static let datenschutz = URL(string: "https://desteny.at/datenschutz")
    static let impressum = URL(string: "https://desteny.at/impressum")

    var body: some View {
        ZStack {
            switch sitzung.schritt {
            case .start:
                willkommen
                    .transition(.opacity)
            case .email:
                emailSchritt
                    .transition(.opacity)
            case .code:
                codeSchritt
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Farbe.hintergrund.wert)
        .animation(.easeInOut(duration: wenigBewegung ? Dauer.reduziert : Dauer.wechseln), value: sitzung.schritt)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Bedienkennung.seiteAnmelden)
        .task {
            await sitzung.artenLaden()
        }
        .onChange(of: sitzung.fehler) { _, neu in
            if let neu {
                AccessibilityNotification.Announcement(neu.text).post()
            }
        }
        .onChange(of: sitzung.schritt) { _, neu in
            guard autoFokus else { return }
            feld = neu == .email ? .email : neu == .code ? .code : nil
        }
    }

    // MARK: - 1 Willkommen

    private var willkommen: some View {
        VStack(spacing: Abstand.s16) {
            Spacer(minLength: Abstand.s24)
            // Das freigegebene Logo als Datei (OwnView-Aufbau/kontext/logo/icon-512.png, REGEL.md: nie nachzeichnen, nie umfärben),
            // mit den runden Ecken eines App-Symbols; kein Satz dazu (D3R Punkt 8).
            Image("OwnViewLogo")
                .resizable()
                .interpolation(.high)
                .scaledToFit()
                .frame(width: Mass.anmeldeLogo, height: Mass.anmeldeLogo)
                .clipShape(RoundedRectangle(cornerRadius: Ecke.anmeldeLogo, style: .continuous))
                .accessibilityLabel("OwnView")
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(Bedienkennung.anmeldenLogo)
            if let hinweis = sitzung.hinweis {
                Text(hinweis)
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
                    .multilineTextAlignment(.center)
            }
            Spacer(minLength: Abstand.s24)
            VStack(spacing: Abstand.s12) {
                if sitzung.appleMoeglich {
                    AppleKnopf(wort: "Mit Apple fortfahren", gesperrt: sitzung.laeuft) {
                        Task { await sitzung.mitApple() }
                    }
                    .accessibilityIdentifier(Bedienkennung.anmeldenApple)
                }
                KapselKnopf(wort: "Loslegen", grund: BereichFarbe.blau.knopf, hoehe: Mass.knopf) {
                    sitzung.zurEmail()
                }
                .disabled(sitzung.laeuft)
                .accessibilityIdentifier(Bedienkennung.anmeldenLoslegen)
            }
            meldung
            HStack(spacing: Abstand.s24) {
                if let datenschutz = Self.datenschutz {
                    Link("Datenschutz", destination: datenschutz)
                        .frame(minHeight: Mass.tippMin)
                }
                if let impressum = Self.impressum {
                    Link("Impressum", destination: impressum)
                        .frame(minHeight: Mass.tippMin)
                }
            }
            .schrift(.klein)
            .foregroundStyle(Farbe.nebentext.wert)
            .tint(Farbe.nebentext.wert)
        }
        .padding(.horizontal, Abstand.seitenRand)
        .padding(.bottom, Abstand.s8)
    }

    // MARK: - 2 Deine E-Mail

    private var emailSchritt: some View {
        SchrittRahmen(titel: "Deine E-Mail", zurueck: { sitzung.zurueck() }) {
            Text(sitzung.arten.offen ? "Wir schicken dir einen Code." : "Nimm die Adresse aus deiner Einladung.")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
            EingabeFeld(name: "E-Mail") {
                TextField("E-Mail", text: $sitzung.email, prompt: Text("name@beispiel.at"))
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.send)
                    .focused($feld, equals: .email)
                    .onSubmit { Task { await sitzung.codeAnfordern() } }
                    .onChange(of: sitzung.email) { sitzung.emailGeaendert() }
                    .accessibilityIdentifier(Bedienkennung.anmeldenEmail)
            }
            meldung
        } knopf: {
            KapselKnopf(wort: "Code senden", grund: BereichFarbe.blau.knopf, hoehe: Mass.knopf) {
                Task { await sitzung.codeAnfordern() }
            }
            .disabled(sitzung.laeuft || sitzung.adresse.isEmpty)
            .accessibilityIdentifier(Bedienkennung.anmeldenCodeSenden)
        }
        .onAppear {
            if autoFokus { feld = .email }
        }
    }

    // MARK: - 3 Code eingeben

    private var codeSchritt: some View {
        SchrittRahmen(titel: sitzung.codeFest ? "Zugangscode" : "Code eingeben", zurueck: { sitzung.zurueck() }) {
            Text("\(sitzung.codeFest ? "Für" : "An") \(Text(sitzung.adresse).bold())")
                .schrift(.text)
                .foregroundStyle(Farbe.nebentext.wert)
            if !sitzung.codeFest, !sitzung.arten.offen {
                // Ein Satz zum Lesen: Stufe „text“ wie die Zeile darüber (Auftrag F1; 13 war auf dem großen iPhone zu klein).
                Text("Einen Code bekommen nur eingeladene Adressen.")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
            EingabeFeld(name: sitzung.codeFest ? "Zugangscode" : "Code") {
                TextField(sitzung.codeFest ? "Zugangscode" : "Code", text: codeBindung)
                    .textContentType(sitzung.codeFest ? nil : .oneTimeCode)
                    .keyboardType(sitzung.codeFest ? .asciiCapable : .numberPad)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .monospacedDigit()
                    .focused($feld, equals: .code)
                    .onSubmit { Task { await sitzung.mitCode() } }
                    .accessibilityIdentifier(Bedienkennung.anmeldenCode)
            }
            meldung
            if !sitzung.codeFest {
                TimelineView(.periodic(from: .now, by: 1)) { kontext in
                    neuSenden(jetzt: kontext.date)
                }
            }
        } knopf: {
            KapselKnopf(wort: sitzung.codeFest ? "Anmelden" : "Weiter", grund: BereichFarbe.blau.knopf, hoehe: Mass.knopf) {
                Task { await sitzung.mitCode() }
            }
            .disabled(sitzung.laeuft || !sitzung.codeVollstaendig)
            .accessibilityIdentifier(Bedienkennung.anmeldenWeiter)
        }
        .onAppear {
            if autoFokus { feld = .code }
        }
    }

    /// Nach der sechsten Ziffer geht es gleich los (wie im Web).
    private var codeBindung: Binding<String> {
        Binding {
            sitzung.code
        } set: { neu in
            if sitzung.codeGeaendert(neu) {
                Task { await sitzung.mitCode() }
            }
        }
    }

    /// „Code neu senden“; nach 60 s ohne Erfolg „Code erneut senden“ mit Wartezeit und die Hilfe darunter.
    @ViewBuilder
    private func neuSenden(jetzt: Date) -> some View {
        let warten = sitzung.neuWarten(jetzt)
        let hilfe = sitzung.hilfeDa(jetzt)
        let gesperrt = sitzung.laeuft || warten > 0
        VStack(alignment: .leading, spacing: Abstand.s8) {
            Button(hilfe ? "Code erneut senden" : "Code neu senden") {
                Task { await sitzung.codeAnfordern() }
            }
            .schrift(.neben)
            // Gesperrt grau und lesbar (Auftrag F1), nicht blasser.
            .foregroundStyle((gesperrt ? Gesperrt.schrift : BereichFarbe.blau.schrift).farbe)
            .frame(minHeight: Mass.tippMin)
            .buttonStyle(OhneSperrBlasse())
            .disabled(gesperrt)
            .accessibilityHint(warten > 0 ? "Geht in \(warten) Sekunden." : "")
            .accessibilityIdentifier(Bedienkennung.anmeldenNeuSenden)
            if hilfe, warten > 0 {
                Text("Geht in \(warten) Sekunden.")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
            if hilfe {
                Text(sitzung.arten.offen
                    ? "Kein Code? Prüfe die Adresse oben und schau im Spam-Ordner."
                    : "Kein Code? Prüfe die Adresse oben, schau im Spam-Ordner, oder nimm die Adresse, an die deine Einladung ging.")
                    .schrift(.text)
                    .foregroundStyle(Farbe.nebentext.wert)
            }
        }
    }

    // MARK: - Meldung

    @ViewBuilder
    private var meldung: some View {
        if let fehler = sitzung.fehler {
            Text(fehler.text)
                .schrift(.neben)
                .foregroundStyle(BereichFarbe.rot.schrift.farbe)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(Bedienkennung.anmeldenFehler)
        }
    }
}

/// Ein Schritt der Anmeldung: „‹“ oben links, großer Titel, Inhalt, unten der Hauptknopf (er rückt mit der Tastatur hoch).
private struct SchrittRahmen<Inhalt: View, Knopf: View>: View {
    let titel: String
    let zurueck: @MainActor () -> Void
    @ViewBuilder let inhalt: Inhalt
    @ViewBuilder let knopf: Knopf

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: zurueck) {
                Image(systemName: "chevron.left")
                    .schrift(.kopf)
                    .foregroundStyle(Farbe.text.wert)
                    .frame(width: Mass.tippMin, height: Mass.tippMin)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .circle)
            .accessibilityLabel("Zurück")
            .accessibilityIdentifier(Bedienkennung.anmeldenZurueck)
            .padding(.top, Abstand.s8)
            ScrollView {
                VStack(alignment: .leading, spacing: Abstand.s16) {
                    Text(titel)
                        .schrift(.titel)
                        .foregroundStyle(Farbe.text.wert)
                        .accessibilityAddTraits(.isHeader)
                    inhalt
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, Abstand.s16)
            }
            .scrollBounceBehavior(.basedOnSize)
            knopf
                .padding(.vertical, Abstand.s8)
        }
        .padding(.horizontal, Abstand.seitenRand)
    }
}

/// Ein Eingabefeld: kleine Beschriftung über dem Feld, Feld auf der Karte (Ecke 20, Zeile 52). Auch im Blatt „Konto löschen“.
struct EingabeFeld<Eingabe: View>: View {
    let name: String
    @ViewBuilder let feld: Eingabe

    var body: some View {
        VStack(alignment: .leading, spacing: Abstand.s8) {
            Text(name)
                .schrift(.neben)
                .foregroundStyle(Farbe.nebentext.wert)
                .accessibilityHidden(true)
            feld
                .schrift(.eingabe)
                .foregroundStyle(Farbe.text.wert)
                .padding(.horizontal, Abstand.s16)
                .frame(maxWidth: .infinity, minHeight: Mass.zeile, alignment: .leading)
                .background(Farbe.karte.wert, in: RoundedRectangle(cornerRadius: Ecke.feld, style: .continuous))
        }
    }
}

/// Knopf „Mit Apple fortfahren“ / „Mit Apple bestätigen und löschen“ (Apples Regel für den Knopf: hell schwarz mit weißer
/// Schrift, dunkel weiß mit schwarzer Schrift; Apfel-Symbol vor dem Wort). Kein Hauptknopf.
struct AppleKnopf: View {
    let wort: String
    let gesperrt: Bool
    let aktion: @MainActor () -> Void

    @Environment(\.colorScheme) private var schema

    var body: some View {
        let dunkel = schema == .dark
        Button(action: aktion) {
            HStack(spacing: Abstand.s8) {
                Image(systemName: "apple.logo")
                    .accessibilityHidden(true)
                Text(wort)
                    .lineLimit(1)
            }
            .schrift(.kopf)
            .foregroundStyle(gesperrt ? Gesperrt.schrift.farbe : rgb(dunkel ? FesteFarbe.schwarz : FesteFarbe.weiss).farbe)
            .padding(.horizontal, Abstand.s16)
            .frame(maxWidth: .infinity, minHeight: Mass.knopf)
            .background(gesperrt ? Gesperrt.grund.farbe : rgb(dunkel ? FesteFarbe.weiss : FesteFarbe.schwarz).farbe, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(OhneSperrBlasse())
        .disabled(gesperrt)
    }
}
