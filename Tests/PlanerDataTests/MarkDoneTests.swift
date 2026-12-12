import Foundation
import Testing
import PlanerCore
@testable import PlanerData

/// Abhaken aus der Mitteilung: setzt immer, setzt nie zurueck.
@MainActor
@Suite("Abhaken aus der Mitteilung")
struct MarkDoneTests {

    private let today = DateKey(year: 2026, month: 9, day: 10)

    @Test func marksAnOpenHabitAsDone() {
        let habit = HabitItem(title: "Beispiel", startDate: today)
        let store = StateStore(inMemory: DashboardState(habits: [habit]), today: today)
        store.markDone(habit.id, on: today)
        #expect(store.isDone(habit.id, on: today))
    }

    /// Wer in der App schon abgehakt hat und dann in der Mitteilung auf
    /// "Erledigt" klickt, darf sie nicht wieder oeffnen.
    @Test func leavesADoneHabitDone() {
        let habit = HabitItem(title: "Beispiel", startDate: today)
        let store = StateStore(inMemory: DashboardState(habits: [habit]), today: today)
        store.toggleCompletion(habit.id, on: today)
        store.markDone(habit.id, on: today)
        #expect(store.isDone(habit.id, on: today))
    }

    /// Eine Mitteilung fuer eine inzwischen geloeschte Gewohnheit aendert nichts.
    @Test func ignoresUnknownHabits() {
        let store = StateStore(inMemory: DashboardState(), today: today)
        store.markDone(UUID(), on: today)
        #expect(store.state.completions.totalCount == 0)
    }
}
