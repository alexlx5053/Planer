import Foundation
import Testing
@testable import PlanerCore

/// Welche Mitteilungen fuer Gewohnheiten anstehen sollen.
@Suite("Gewohnheiten: Erinnerungen")
struct HabitReminderTests {

    private let today = DateKey(year: 2026, month: 9, day: 10)
    private func at(_ raw: String) -> ClockTime { ClockTime(raw)! }

    @Test func plansTodayAndTheFollowingDays() {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("20:00"))
        let reminders = DashboardState(habits: [habit]).habitReminders(today: today, now: at("08:00"), days: 3)

        #expect(reminders.map(\.day) == [today, today.adding(days: 1), today.adding(days: 2)])
        #expect(reminders.allSatisfy { $0.time == at("20:00") && $0.habitID == habit.id && $0.title == "Beispiel" })
    }

    /// Der Kern: Was heute erledigt ist, wird nicht mehr erinnert.
    @Test func skipsTodayWhenAlreadyDone() {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("20:00"))
        var state = DashboardState(habits: [habit])
        state.completions.setDone(habit.id, on: today, true)

        #expect(state.habitReminders(today: today, now: at("08:00"), days: 2).map(\.day) == [today.adding(days: 1)])
    }

    @Test func skipsTodayWhenTheTimeHasPassed() {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("07:00"))
        let reminders = DashboardState(habits: [habit]).habitReminders(today: today, now: at("07:00"), days: 2)
        #expect(reminders.map(\.day) == [today.adding(days: 1)])
    }

    @Test func habitsWithoutAReminderAreLeftOut() {
        let habit = HabitItem(title: "Beispiel", startDate: today, time: .evening)
        #expect(DashboardState(habits: [habit]).habitReminders(today: today, now: at("08:00")).isEmpty)
    }

    @Test func noRemindersOnVacationOrBeforeTheStart() {
        let habit = HabitItem(title: "Beispiel", startDate: today.adding(days: 1), reminder: at("20:00"))
        var state = DashboardState(habits: [habit])
        state.vacationRanges = [VacationRange(start: today.adding(days: 2), end: today.adding(days: 2))]

        #expect(state.habitReminders(today: today, now: at("08:00"), days: 4).map(\.day)
                == [today.adding(days: 1), today.adding(days: 3)])
    }

    /// Ein laufender Urlaub ohne Ende pausiert jede Erinnerung - wann er
    /// vorbei ist, weiss niemand.
    @Test func ongoingVacationPausesEverything() {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("20:00"))
        var state = DashboardState(habits: [habit])
        state.vacation = VacationState(isActive: true, since: today)

        #expect(state.habitReminders(today: today, now: at("08:00"), days: 3).isEmpty)
    }

    /// macOS haelt nur begrenzt viele Mitteilungen vor. Die fruehesten
    /// gehen vor.
    @Test func isCappedAndSortedByTime() {
        let late = HabitItem(title: "Spaet", startDate: today, reminder: at("21:00"))
        let early = HabitItem(title: "Frueh", startDate: today, reminder: at("09:00"))
        let reminders = DashboardState(habits: [late, early])
            .habitReminders(today: today, now: at("08:00"), days: 7, limit: 3)

        #expect(reminders.map(\.title) == ["Frueh", "Spaet", "Frueh"])
    }

    /// Die Kennung ist fest je Gewohnheit und Tag - so laesst sich eine
    /// einzelne Erinnerung zuruecknehmen, sobald abgehakt ist.
    @Test func identifierIsStablePerHabitAndDay() {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("20:00"))
        let state = DashboardState(habits: [habit])
        let first = state.habitReminders(today: today, now: at("08:00"), days: 1)
        let second = state.habitReminders(today: today, now: at("09:00"), days: 1)

        #expect(first.map(\.id) == second.map(\.id))
        #expect(first.first?.id == "gewohnheit-\(habit.id.uuidString)-2026-09-10")
    }

    @Test func reminderTimeSurvivesSaving() throws {
        let habit = HabitItem(title: "Beispiel", startDate: today, reminder: at("06:45"))
        let data = try JSONEncoder().encode(habit)
        #expect(String(decoding: data, as: UTF8.self).contains("\"06:45\""))
    }
}
