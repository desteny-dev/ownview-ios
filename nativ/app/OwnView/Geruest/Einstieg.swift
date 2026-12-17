import SwiftUI

/// Weiche am Anfang (Auftrag N6): ohne Sitzung die Anmelde-Seite, mit Sitzung die App (Start).
/// Sagt der Server später 401, liegt die Anmelde-Seite ruhig über der App: die App darunter bleibt mit allem stehen.
/// Abmelden, Konto gelöscht oder ein anderes Konto (`datenStand`): die App beginnt mit frischem Zustand, der gespeicherte
/// Stand auf dem Gerät ist weg.
/// Auftrag N7: Solange die App vorne ist und jemand angemeldet ist, läuft der Abruf (sofort, dann alle 15 s). Nur hier.
struct Einstieg: View {
    let sitzung: SitzungsZustand
    @Binding var zustand: AppZustand
    @Environment(\.scenePhase) private var szene

    var body: some View {
        Group {
            if sitzung.appDa {
                Wurzel(zustand: zustand)
                    .fullScreenCover(isPresented: wiederAnmelden) {
                        AnmeldeSeite(sitzung: sitzung)
                    }
            } else {
                AnmeldeSeite(sitzung: sitzung)
            }
        }
        .environment(sitzung)
        .onChange(of: sitzung.datenStand) {
            zustand = zustand.frisch()
        }
        .onChange(of: sitzung.phase) {
            // 401 bei offenem Blatt: erst das Blatt zu, sonst kann die Anmelde-Seite nicht darüber erscheinen.
            if sitzung.phase == .anmelden {
                zustand.blatt = nil
            }
        }
        .task {
            await sitzung.start()
        }
        .task(id: abrufAn ? ObjectIdentifier(zustand) : nil) {
            guard abrufAn else { return }
            await zustand.abrufTakt()
        }
    }

    /// Abruf nur vorne, angemeldet, mit App und mit Server (Vorführung und Tests haben die Beispiel-Dateien).
    private var abrufAn: Bool {
        szene == .active && sitzung.phase == .angemeldet && sitzung.appDa && !sitzung.ohneServer
    }

    /// Nach einem 401: die Anmelde-Seite über der App. Schließen geht nur durch Anmelden.
    private var wiederAnmelden: Binding<Bool> {
        Binding {
            sitzung.phase == .anmelden
        } set: { _ in }
    }
}
