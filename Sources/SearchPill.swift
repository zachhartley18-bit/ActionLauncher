import ActivityKit
import Foundation

enum SearchPill {
    private static let startedKey = "searchPillStarted"
    private static var busy = false

    /// Starts the search circle if it isn't running, and restarts it after 6 hours
    /// so it never reaches iOS's 8-hour limit. Cheap to call often.
    @MainActor
    static func ensureRunning() {
        guard !busy, ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let running = Activity<SearchAttributes>.activities.contains { $0.activityState == .active }
        if running, let started = UserDefaults.standard.object(forKey: startedKey) as? Date,
           Date().timeIntervalSince(started) < 6 * 3600 { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            for item in Activity<SearchAttributes>.activities {
                await item.end(nil, dismissalPolicy: .immediate)
            }
            if (try? Activity.request(attributes: SearchAttributes(),
                                      content: ActivityContent(state: .init(), staleDate: nil),
                                      pushType: nil)) != nil {
                UserDefaults.standard.set(Date(), forKey: startedKey)
            }
        }
    }
}
