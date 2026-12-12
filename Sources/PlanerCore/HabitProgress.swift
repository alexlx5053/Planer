import Foundation

/// Wie ein einzelner Tag fuer eine Gewohnheit ausgegangen ist.
public enum HabitDayState: Sendable, Equatable {
    case done
    /// Vergangen und nicht erledigt.
    case missed
    /// Heute und noch nicht erledigt - der Tag laeuft noch.
    case open
    /// Urlaub: die Gewohnheit ruht.
    case paused
    /// Vor dem Startdatum - da galt sie noch nicht.
    case notStarted
}

public extension DashboardState {

    /// Aufeinanderfolgende erledigte Tage dieser einen Gewohnheit.
    ///
    /// Dieselben Regeln wie bei der Gesamtserie: Ist heute noch offen, beginnt
    /// die Zaehlung gestern. Urlaubstage sind neutral. Vor dem Startdatum endet
    /// die Zaehlung.
    ///
    /// Die Gesamtserie verlangt einen perfekten Tag ueber alles. Eine einzelne
    /// ausgelassene Gewohnheit verschwindet darin - hier wird sie sichtbar.
    func habitStreak(_ habit: HabitItem, today: DateKey = .today) -> Int {
        var day = completions.isDone(habit.id, on: today) ? today : today.adding(days: -1)
        let floor = Swift.max(habit.startDate, today.adding(days: -366 * 5))
        var streak = 0

        while day >= floor {
            if isVacationDay(day, today: today) {
                day = day.adding(days: -1)
                continue
            }
            guard completions.isDone(habit.id, on: day) else { break }
            streak += 1
            day = day.adding(days: -1)
        }
        return streak
    }

    /// Die letzten Tage dieser Gewohnheit, aeltester zuerst, heute zuletzt.
    func habitHistory(_ habit: HabitItem, days: Int = 7, today: DateKey = .today) -> [HabitDayState] {
        (0..<days).reversed().map { offset in
            let day = today.adding(days: -offset)
            if day < habit.startDate { return .notStarted }
            if isVacationDay(day, today: today) { return .paused }
            if completions.isDone(habit.id, on: day) { return .done }
            return day == today ? .open : .missed
        }
    }
}
