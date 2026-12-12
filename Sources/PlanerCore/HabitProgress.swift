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

// MARK: - Tageszeit

/// Wann am Tag eine Gewohnheit dran ist.
public enum HabitTime: String, Codable, CaseIterable, Sendable {
    case morning, midday, evening

    public var label: String {
        switch self {
        case .morning: "Morgens"
        case .midday: "Mittags"
        case .evening: "Abends"
        }
    }

    /// Ab wann sie dran ist und ab wann sie als verspaetet gilt.
    ///
    /// Morgens beginnt mit dem Tag - wer um sechs aufsteht, soll nicht erst
    /// auf ein Zeitfenster warten. Abends endet erst um Mitternacht: Danach
    /// ist der Tag vorbei, und die Gewohnheit gilt als ausgelassen.
    var window: (start: ClockTime, end: ClockTime?) {
        switch self {
        case .morning: (ClockTime(hour: 0), ClockTime(hour: 12))
        case .midday: (ClockTime(hour: 12), ClockTime(hour: 17))
        case .evening: (ClockTime(hour: 17), nil)
        }
    }
}

/// Wie dringend eine Gewohnheit heute gerade ist.
///
/// Die Reihenfolge der Faelle ist die Reihenfolge in der Anzeige.
public enum HabitUrgency: Int, Comparable, Sendable {
    /// Ihre Tageszeit ist vorbei, und sie ist noch offen.
    case late
    /// Jetzt dran.
    case due
    /// Ohne Tageszeit, und es ist noch nicht Abend.
    case anytime
    /// Ihre Tageszeit kommt erst noch.
    case upcoming
    case done

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    /// Soll sie hervorgehoben werden?
    public var needsAttention: Bool { self == .late || self == .due }
}

public extension HabitItem {

    /// Ab dieser Uhrzeit werden Gewohnheiten ohne Tageszeit hervorgehoben:
    /// Der Abend ist die letzte Gelegenheit des Tages.
    static let eveningNudge = ClockTime(hour: 18)

    func urgency(isDone: Bool, now: ClockTime) -> HabitUrgency {
        if isDone { return .done }
        guard let time else { return now >= Self.eveningNudge ? .due : .anytime }
        let window = time.window
        if now < window.start { return .upcoming }
        if let end = window.end, now >= end { return .late }
        return .due
    }
}

public extension Array where Element == HabitItem {

    /// Dringendstes zuerst; innerhalb gleicher Dringlichkeit bleibt die
    /// angelegte Reihenfolge.
    func sortedByUrgency(now: ClockTime, isDone: (HabitItem) -> Bool) -> [HabitItem] {
        enumerated()
            .map { (index: $0.offset, habit: $0.element, urgency: $0.element.urgency(isDone: isDone($0.element), now: now)) }
            .sorted { ($0.urgency, $0.index) < ($1.urgency, $1.index) }
            .map(\.habit)
    }
}

public extension DashboardState {

    /// Offene Gewohnheiten, die einen Hinweis verdienen: ueberfaellige
    /// jederzeit, ab dem Abend alle, die noch offen sind.
    ///
    /// Gewohnheiten, deren Tageszeit gerade laeuft, zaehlen tagsueber nicht -
    /// sonst stuende der Hinweis den ganzen Vormittag da und wuerde zur Tapete.
    func habitsNeedingNudge(today: DateKey = .today, now: ClockTime) -> [HabitItem] {
        habits(on: today, today: today).filter { habit in
            guard !completions.isDone(habit.id, on: today) else { return false }
            return now >= HabitItem.eveningNudge
                || habit.urgency(isDone: false, now: now) == .late
        }
    }
}

// MARK: - Erinnerungen

/// Eine geplante Mitteilung fuer eine Gewohnheit an einem bestimmten Tag.
public struct HabitReminder: Hashable, Sendable, Identifiable {
    /// Fest je Gewohnheit und Tag, damit sich eine einzelne Mitteilung gezielt
    /// zuruecknehmen laesst, sobald abgehakt ist.
    public let id: String
    public let habitID: UUID
    public let title: String
    public let day: DateKey
    public let time: ClockTime

    public static func identifier(habitID: UUID, day: DateKey) -> String {
        "gewohnheit-\(habitID.uuidString)-\(day.rawValue)"
    }
}

public extension DashboardState {

    /// Welche Mitteilungen anstehen sollen, fruehste zuerst.
    ///
    /// - Heute nur, wenn die Gewohnheit noch offen ist und die Uhrzeit noch
    ///   kommt. Was erledigt ist, soll nicht mehr klingeln.
    /// - Folgetage im Voraus, damit die Mitteilung auch kommt, wenn der Planer
    ///   an dem Tag nicht geoeffnet wird.
    /// - Nicht im Urlaub und nicht vor dem Startdatum. Ein laufender Urlaub
    ///   ohne Ende pausiert alles - wann er vorbei ist, weiss niemand.
    /// - Hoechstens `limit` Stueck: macOS haelt nur begrenzt viele vor.
    func habitReminders(
        today: DateKey = .today,
        now: ClockTime,
        days: Int = 7,
        limit: Int = 48
    ) -> [HabitReminder] {
        guard !vacation.isActive else { return [] }
        var result: [HabitReminder] = []

        for offset in 0..<max(days, 0) {
            let day = today.adding(days: offset)
            for habit in habits(on: day, today: today) {
                guard let time = habit.reminder else { continue }
                if offset == 0 {
                    guard time > now, !completions.isDone(habit.id, on: day) else { continue }
                }
                result.append(HabitReminder(
                    id: HabitReminder.identifier(habitID: habit.id, day: day),
                    habitID: habit.id, title: habit.title, day: day, time: time
                ))
            }
        }

        return Array(result.sorted { ($0.day, $0.time.minutes) < ($1.day, $1.time.minutes) }.prefix(limit))
    }
}
