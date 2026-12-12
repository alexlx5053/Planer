import Foundation
import Testing
@testable import PlanerCore

/// Tageszeit, Erinnerung und Faelligkeit von Gewohnheiten.
@Suite("Gewohnheiten: Tageszeit")
struct HabitTimeTests {

    private let today = DateKey(year: 2026, month: 9, day: 10)
    private func at(_ raw: String) -> ClockTime { ClockTime(raw)! }

    // MARK: - Datei

    /// Aeltere Dateien kennen weder Tageszeit noch Erinnerung.
    @Test func olderFilesHaveNoTimeAndNoReminder() throws {
        let json = Data(#"{"habits":[{"id":"\#(UUID().uuidString)","title":"Alt","startDate":"2026-09-01"}]}"#.utf8)
        let habit = try #require(try JSONDecoder().decode(DashboardState.self, from: json).habits.first)
        #expect(habit.time == nil)
        #expect(habit.reminder == nil)
    }

    @Test func timeAndReminderSurviveSaving() throws {
        let habit = HabitItem(title: "Beispiel", startDate: today, time: .evening, reminder: at("20:30"))
        let data = try JSONEncoder().encode(DashboardState(habits: [habit]))
        let decoded = try JSONDecoder().decode(DashboardState.self, from: data)
        #expect(decoded.habits == [habit])
    }

    /// Eine unbekannte Tageszeit aus einer spaeteren Fassung darf die Datei
    /// nicht unlesbar machen.
    @Test func unknownTimeIsIgnored() throws {
        let json = Data(#"{"habits":[{"id":"\#(UUID().uuidString)","title":"Neu","time":"nachts"}]}"#.utf8)
        let habit = try #require(try JSONDecoder().decode(DashboardState.self, from: json).habits.first)
        #expect(habit.time == nil)
        #expect(habit.title == "Neu")
    }

    // MARK: - Faelligkeit

    @Test("Mit Tageszeit", arguments: [
        (HabitTime.morning, "07:00", HabitUrgency.due),
        (HabitTime.morning, "12:00", HabitUrgency.late),
        (HabitTime.midday, "11:59", HabitUrgency.upcoming),
        (HabitTime.midday, "12:00", HabitUrgency.due),
        (HabitTime.midday, "17:00", HabitUrgency.late),
        (HabitTime.evening, "16:59", HabitUrgency.upcoming),
        (HabitTime.evening, "17:00", HabitUrgency.due),
        (HabitTime.evening, "23:59", HabitUrgency.due),
    ])
    func urgencyWithTime(time: HabitTime, now: String, expected: HabitUrgency) {
        let habit = HabitItem(title: "Beispiel", startDate: today, time: time)
        #expect(habit.urgency(isDone: false, now: at(now)) == expected)
    }

    /// Ohne Tageszeit: tagsueber unaufdringlich, ab dem Abend ein Hinweis.
    @Test func withoutTimeItBecomesDueInTheEvening() {
        let habit = HabitItem(title: "Beispiel", startDate: today)
        #expect(habit.urgency(isDone: false, now: at("17:59")) == .anytime)
        #expect(habit.urgency(isDone: false, now: at("18:00")) == .due)
    }

    @Test func doneIsDoneAtAnyTime() {
        let habit = HabitItem(title: "Beispiel", startDate: today, time: .morning)
        #expect(habit.urgency(isDone: true, now: at("15:00")) == .done)
    }

    /// Was am dringendsten ist, steht vorne; Erledigtes hinten.
    @Test func sortsByUrgency() {
        let late = HabitItem(title: "Spaet", startDate: today, time: .morning)
        let due = HabitItem(title: "Dran", startDate: today, time: .midday)
        let later = HabitItem(title: "Spaeter", startDate: today, time: .evening)
        let free = HabitItem(title: "Frei", startDate: today)
        let done = HabitItem(title: "Erledigt", startDate: today, time: .morning)

        let sorted = [done, later, free, due, late].sortedByUrgency(now: at("13:00")) { $0.id == done.id }
        #expect(sorted.map(\.title) == ["Spaet", "Dran", "Frei", "Spaeter", "Erledigt"])
    }

    // MARK: - Hinweis in der Menueleiste

    /// Tagsueber nur, was seine Tageszeit verpasst hat; ab dem Abend alles,
    /// was noch offen ist.
    @Test func nudgeCoversLateHabitsAndEverythingOpenInTheEvening() {
        let morning = HabitItem(title: "Frueh", startDate: today, time: .morning)
        let evening = HabitItem(title: "Spaet", startDate: today, time: .evening)
        let free = HabitItem(title: "Frei", startDate: today)
        let state = DashboardState(habits: [morning, evening, free])

        #expect(state.habitsNeedingNudge(today: today, now: at("10:00")).isEmpty)
        #expect(state.habitsNeedingNudge(today: today, now: at("13:00")).map(\.title) == ["Frueh"])
        #expect(state.habitsNeedingNudge(today: today, now: at("17:30")).map(\.title) == ["Frueh"])
        #expect(state.habitsNeedingNudge(today: today, now: at("18:00")).map(\.title) == ["Frueh", "Spaet", "Frei"])
    }

    @Test func nudgeIgnoresDoneHabitsAndVacation() {
        let habit = HabitItem(title: "Frueh", startDate: today, time: .morning)
        var state = DashboardState(habits: [habit])
        state.completions.setDone(habit.id, on: today, true)
        #expect(state.habitsNeedingNudge(today: today, now: at("20:00")).isEmpty)

        state.completions.setDone(habit.id, on: today, false)
        state.vacationRanges = [VacationRange(start: today, end: today)]
        #expect(state.habitsNeedingNudge(today: today, now: at("20:00")).isEmpty)
    }
}
