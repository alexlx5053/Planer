import Foundation
import Testing
@testable import PlanerCore

/// Serie und Verlauf einer einzelnen Gewohnheit.
@Suite("Gewohnheiten: Serie und Verlauf")
struct HabitProgressTests {

    private let today = DateKey(year: 2026, month: 9, day: 10)

    private func state(_ habit: HabitItem, doneDaysAgo offsets: [Int]) -> DashboardState {
        var state = DashboardState(habits: [habit])
        for offset in offsets {
            state.completions.setDone(habit.id, on: today.adding(days: -offset), true)
        }
        return state
    }

    // MARK: - Serie

    @Test func countsConsecutiveDoneDays() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        #expect(state(habit, doneDaysAgo: [0, 1, 2]).habitStreak(habit, today: today) == 3)
    }

    /// Heute noch offen kappt die Serie nicht - der Tag laeuft ja noch.
    @Test func openTodayDoesNotBreakTheStreak() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        #expect(state(habit, doneDaysAgo: [1, 2, 3, 4]).habitStreak(habit, today: today) == 4)
    }

    @Test func aMissedDayEndsTheStreak() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        #expect(state(habit, doneDaysAgo: [0, 1, 3, 4, 5]).habitStreak(habit, today: today) == 2)
    }

    @Test func noCompletionsMeansZero() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        #expect(state(habit, doneDaysAgo: []).habitStreak(habit, today: today) == 0)
    }

    /// Urlaub pausiert die Gewohnheit: zaehlt nicht mit, bricht aber nichts ab.
    @Test func vacationIsNeutral() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        var state = state(habit, doneDaysAgo: [0, 1, 5, 6])
        state.vacationRanges = [VacationRange(start: today.adding(days: -4), end: today.adding(days: -2))]
        #expect(state.habitStreak(habit, today: today) == 4)
    }

    /// Andere Eintraege spielen keine Rolle - jede Gewohnheit hat ihre eigene Serie.
    @Test func otherHabitsDoNotInterfere() {
        let first = HabitItem(title: "Erste", startDate: today.adding(days: -30))
        let second = HabitItem(title: "Zweite", startDate: today.adding(days: -30))
        var state = DashboardState(habits: [first, second])
        for offset in 0...5 { state.completions.setDone(first.id, on: today.adding(days: -offset), true) }
        state.completions.setDone(second.id, on: today, true)

        #expect(state.habitStreak(first, today: today) == 6)
        #expect(state.habitStreak(second, today: today) == 1)
    }

    /// Vor dem Startdatum gibt es nichts zu zaehlen.
    @Test func stopsAtTheStartDate() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -1))
        var state = state(habit, doneDaysAgo: [0, 1])
        // Eine Markierung vor dem Start (etwa aus einer aelteren Fassung) zaehlt nicht.
        state.completions.setDone(habit.id, on: today.adding(days: -2), true)
        #expect(state.habitStreak(habit, today: today) == 2)
    }

    // MARK: - Verlauf

    @Test func historyCoversTheLastSevenDaysOldestFirst() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -30))
        let history = state(habit, doneDaysAgo: [1, 2, 4, 6]).habitHistory(habit, today: today)

        #expect(history == [.done, .missed, .done, .missed, .done, .done, .open])
    }

    @Test func historyMarksVacationAndDaysBeforeTheStart() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: -2))
        var state = state(habit, doneDaysAgo: [0])
        state.vacationRanges = [VacationRange(start: today.adding(days: -1), end: today.adding(days: -1))]

        #expect(state.habitHistory(habit, today: today)
                == [.notStarted, .notStarted, .notStarted, .notStarted, .missed, .paused, .done])
    }
}
