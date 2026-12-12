import Combine
import PlanerCore
import PlanerData
import SwiftUI

/// Der Ring in der Menueleiste.
///
/// Als eigene Ansicht, weil sie mehr tut als zeichnen: Da sie im Gegensatz zum
/// Fenster immer lebt, nimmt sie die Bitte auf, das Fenster zurueckzuholen,
/// fuehrt die Uhr nach und haelt die Mitteilungen fuer Gewohnheiten aktuell.
struct MenuBarLabel: View {
    let model: AppModel

    @Environment(\.openWindow) private var openWindow

    private let tick = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        let stats = model.store.stats(for: model.store.today)

        // Der Punkt in der Mitte: Eine Gewohnheit ist ueberfaellig, oder es
        // ist Abend und noch etwas offen.
        let nudge = !model.store.habitsNeedingNudge(now: model.clockNow).isEmpty

        // Was an Mitteilungen anstehen soll. Aendert sich etwas - abgehakt,
        // Uhrzeit geaendert, neuer Tag -, wird der Plan neu uebergeben.
        let planned = model.store.habitReminders(now: model.clockNow)

        Image(nsImage: MenuBarIcon.image(fraction: stats.fraction, isPerfect: stats.isPerfect,
                                         showsNudge: nudge))
            .task(id: planned) { await model.notifier.apply(planned) }
            // Das Symbol ist immer da, das Fenster nicht: Hier laeuft die Uhr
            // weiter, auch wenn das Fenster geschlossen ist.
            .onReceive(tick) { model.tick($0) }
            .onReceive(NotificationCenter.default.publisher(for: PlanerApp.reopenRequest)) { _ in
                openWindow(id: PlanerApp.mainWindowID)
                NSApp.activate(ignoringOtherApps: true)
            }
    }
}
