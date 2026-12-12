import AppKit
import PlanerCore
import PlanerData
import UserNotifications

/// Lokale Mitteilungen fuer Gewohnheiten mit Erinnerungszeit.
///
/// Alles bleibt auf dem Mac: macOS stellt die Mitteilung selbst zu, ohne
/// Server und ohne Netzwerk. Die Mitteilung traegt nur den Namen der
/// Gewohnheit.
///
/// Geplant wird in `DashboardState.habitReminders` - hier wird der Plan nur an
/// macOS uebergeben: Was nicht mehr geplant ist, wird entfernt, was neu ist,
/// kommt dazu. Eine abgehakte Gewohnheit faellt aus dem Plan und damit auch
/// aus den anstehenden Mitteilungen.
@MainActor
@Observable
final class HabitNotifier: NSObject {

    static let category = "planer.gewohnheit"
    static let doneAction = "planer.gewohnheit.erledigt"
    private static let prefix = "gewohnheit-"

    /// Hat der Nutzer die Mitteilungen fuer den Planer im System abgeschaltet?
    private(set) var isDenied = false

    @ObservationIgnored private let store: StateStore
    /// `nil` ausserhalb eines echten App-Bundles - etwa bei Snapshots, wo die
    /// Mitteilungszentrale ohne Bundle-ID abstuerzen wuerde.
    @ObservationIgnored private let center: UNUserNotificationCenter?
    @ObservationIgnored private var lastApplied: [HabitReminder]?

    init(store: StateStore) {
        self.store = store
        let isAppBundle = Bundle.main.bundleURL.pathExtension == "app"
            && Bundle.main.bundleIdentifier != nil
        center = isAppBundle ? UNUserNotificationCenter.current() : nil
        super.init()

        guard let center else { return }
        center.delegate = self
        center.setNotificationCategories([
            UNNotificationCategory(
                identifier: Self.category,
                actions: [UNNotificationAction(identifier: Self.doneAction, title: "Erledigt")],
                intentIdentifiers: []
            ),
        ])
    }

    /// Uebergibt den aktuellen Plan an macOS.
    ///
    /// Um Erlaubnis gefragt wird erst, wenn es wirklich eine Erinnerung gibt -
    /// wer nie eine einstellt, soll auch nie nach Mitteilungen gefragt werden.
    func apply(_ planned: [HabitReminder]) async {
        guard let center, planned != lastApplied else { return }

        if !planned.isEmpty {
            let settings = await center.notificationSettings()
            switch settings.authorizationStatus {
            case .notDetermined:
                let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
                isDenied = !granted
                guard granted else { return }
            case .denied:
                isDenied = true
                return
            default:
                isDenied = false
            }
        }

        let wanted = Set(planned.map(\.id))
        let pending = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.prefix) }
        let stale = pending.filter { !wanted.contains($0) }
        if !stale.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: stale)
        }

        for reminder in planned {
            // Gleiche Kennung ersetzt eine vorhandene Mitteilung - eine
            // geaenderte Uhrzeit oder ein neuer Name ueberschreibt die alte.
            try? await center.add(request(for: reminder))
        }
        lastApplied = planned
    }

    private func request(for reminder: HabitReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = "Noch offen für heute."
        content.sound = .default
        content.categoryIdentifier = Self.category
        content.userInfo = ["habit": reminder.habitID.uuidString, "day": reminder.day.rawValue]

        var components = DateComponents()
        components.year = reminder.day.year
        components.month = reminder.day.month
        components.day = reminder.day.day
        components.hour = reminder.time.hour
        components.minute = reminder.time.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger)
    }
}

extension HabitNotifier: UNUserNotificationCenterDelegate {

    /// Auch zeigen, wenn der Planer gerade vorne ist.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    /// "Erledigt" hakt ab, ohne das Fenster zu holen; ein Klick auf die
    /// Mitteilung selbst oeffnet den Planer.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        let action = response.actionIdentifier
        guard let rawID = info["habit"] as? String, let habitID = UUID(uuidString: rawID),
              let rawDay = info["day"] as? String, let day = DateKey(rawDay)
        else { return }

        await MainActor.run {
            if action == Self.doneAction {
                store.markDone(habitID, on: day)
            } else if action == UNNotificationDefaultActionIdentifier {
                NotificationCenter.default.post(name: PlanerApp.reopenRequest, object: nil)
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
}
