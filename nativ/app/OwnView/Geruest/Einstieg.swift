import SwiftUI

/// Weiche am Anfang (Auftrag N6): ohne Sitzung die Anmelde-Seite, mit Sitzung die App (Start).
/// Sagt der Server später 401, liegt die Anmelde-Seite ruhig über der App: die App darunter bleibt mit allem stehen.
/// Abmelden, Konto gelöscht oder ein anderes Konto (`datenStand`): die App beginnt mit frischem Zustand.
struct Einstieg: View {
    let sitzung: SitzungsZustand
    @Binding var zustand: AppZustand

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
            zustand = AppZustand()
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
    }

    /// Nach einem 401: die Anmelde-Seite über der App. Schließen geht nur durch Anmelden.
    private var wiederAnmelden: Binding<Bool> {
        Binding {
            sitzung.phase == .anmelden
        } set: { _ in }
    }
}
